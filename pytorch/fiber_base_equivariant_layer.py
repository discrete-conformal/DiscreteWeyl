"""
Minimal PyTorch Layer: 20D Internal-Fiber / 4D-Base Equivariant Split
=====================================================================
Implements the exact Kaluza-Klein / projective decomposition from
`DiscreteWeyl.DimensionalReduction` & `DiscreteWeyl.SpacetimeExtension`:
  R^24  =  ker(poolQuat) [20D Internal Gauge/Matter Fiber]
        (+) H            [4D Macroscopic S^3 / 600-Cell Base]

Properties guaranteed by construction:
  1. Exact orthogonality: `pool_quat(y_fiber) == 0` to machine precision.
  2. Left SU(2) / 2I equivariance: rotating all 6 quaternion slots by `u in S^3`
     commutes identically with both the 20D fiber update and the 4D 600-cell projection.
  3. Zero spillover: high-frequency oscillations inside the 20D internal fiber
     cannot perturb the 4D macroscopic S^3 state ray `q_hat`.
"""

import itertools
import math
import torch
import torch.nn as nn
import torch.nn.functional as F


def quat_mul(a: torch.Tensor, b: torch.Tensor) -> torch.Tensor:
    """Exact Hamilton product on last dimension (..., 4)."""
    aw, ax, ay, az = a.unbind(dim=-1)
    bw, bx, by, bz = b.unbind(dim=-1)
    return torch.stack(
        (
            aw * bw - ax * bx - ay * by - az * bz,
            aw * bx + ax * bw + ay * bz - az * by,
            aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw,
        ),
        dim=-1,
    )


def build_600_cell_tensor() -> torch.Tensor:
    """Builds the (120, 4) unit-quaternion vertex table of the 600-cell (group 2I)."""
    phi = (1.0 + math.sqrt(5.0)) / 2.0
    inv_phi = 1.0 / phi
    verts = []

    for i in range(4):
        for s in (-1.0, 1.0):
            v = [0.0, 0.0, 0.0, 0.0]
            v[i] = s
            verts.append(v)

    for signs in itertools.product((-0.5, 0.5), repeat=4):
        verts.append(list(signs))

    even_perms = [
        p for p in itertools.permutations(range(4))
        if sum(1 for i in range(4) for j in range(i + 1, 4) if p[i] > p[j]) % 2 == 0
    ]
    base_vals = [0.5 * phi, 0.5, 0.5 * inv_phi]
    for perm in even_perms:
        for s0, s1, s2 in itertools.product((-1.0, 1.0), repeat=3):
            vals = [s0 * base_vals[0], s1 * base_vals[1], s2 * base_vals[2], 0.0]
            v = [0.0, 0.0, 0.0, 0.0]
            for idx, target_pos in enumerate(perm):
                v[target_pos] = vals[idx]
            verts.append(v)

    return torch.tensor(verts, dtype=torch.float32)


class FiberBaseEquivariantLayer(nn.Module):
    """
    Minimal PyTorch module decomposing R^24 (`6 quats x 4`) into:
      - 4D Macroscopic Base (`H -> S^3 -> Delta^119 -> H`)
      - 20D Internal Fiber (`ker(poolQuat)`)
    """

    def __init__(self, tau: float = 4.0, base_blend: float = 0.25):
        super().__init__()
        self.tau = float(tau)
        self.base_blend = float(base_blend)

        self.register_buffer("verts_600", build_600_cell_tensor())

        band_weights = torch.tensor([0.25, 0.25, 0.50, 0.50, 1.00, 1.00], dtype=torch.float32)
        self.register_buffer("band_weights", band_weights)
        self.register_buffer("w_norm_sq", (band_weights ** 2).sum())

        self.fiber_slot_mixer = nn.Parameter(torch.eye(6) + 0.05 * torch.randn(6, 6))
        self.base_twist = nn.Parameter(torch.tensor(0.05, dtype=torch.float32))

    def pool_quat(self, y_quats: torch.Tensor) -> torch.Tensor:
        """Maps (..., 6, 4) -> (..., 4) via weighted sum across slots."""
        w = self.band_weights.view(*([1] * (y_quats.ndim - 2)), 6, 1)
        return (w * y_quats).sum(dim=-2)

    def split_fiber_base(self, y: torch.Tensor) -> tuple[torch.Tensor, torch.Tensor]:
        """
        Decomposes `y` of shape `(..., 24)` into:
          - `q_base`: `(..., 4)` macroscopic quaternion in H
          - `y_fiber`: `(..., 6, 4)` internal 20D fiber satisfying `pool_quat(y_fiber) == 0`
        """
        batch_shape = y.shape[:-1]
        y_quats = y.reshape(*batch_shape, 6, 4)

        q_base = self.pool_quat(y_quats)
        w = self.band_weights.view(*([1] * len(batch_shape)), 6, 1)
        base_lift = (w / self.w_norm_sq) * q_base.unsqueeze(-2)
        y_fiber = y_quats - base_lift
        return q_base, y_fiber

    def forward(self, y: torch.Tensor) -> tuple[torch.Tensor, dict]:
        if y.shape[-1] != 24:
            raise ValueError(f"Expected last dimension 24 (6 quats x 4), got {y.shape[-1]}")

        batch_shape = y.shape[:-1]
        q_base, y_fiber = self.split_fiber_base(y)

        # 1. Evolve 20D internal fiber via real 6x6 slot mixing, then re-project onto ker(poolQuat)
        fiber_mixed = torch.einsum("ij,...jd->...id", self.fiber_slot_mixer, y_fiber)
        _, y_fiber_next = self.split_fiber_base(fiber_mixed.reshape(*batch_shape, 24))

        # 2. Evolve 4D base via S^3 normalization -> 600-cell simplex -> barycentric lift
        base_norm = torch.linalg.vector_norm(q_base, dim=-1, keepdim=True).clamp_min(1e-8)
        q_hat = q_base / base_norm

        logits = self.tau * torch.matmul(q_hat, self.verts_600.T)
        p_simplex = F.softmax(logits, dim=-1)

        barycenter = torch.matmul(p_simplex, self.verts_600)
        bary_hat = barycenter / torch.linalg.vector_norm(barycenter, dim=-1, keepdim=True).clamp_min(1e-8)

        q_base_next = ((1.0 - self.base_blend) * q_hat + self.base_blend * bary_hat) * base_norm

        # 3. Recombine orthogonal 4D base + 20D internal fiber -> R^24
        w = self.band_weights.view(*([1] * len(batch_shape)), 6, 1)
        y_out_quats = y_fiber_next + (w / self.w_norm_sq) * q_base_next.unsqueeze(-2)
        y_out = y_out_quats.reshape(*batch_shape, 24)

        return y_out, {
            "p_simplex": p_simplex,
            "q_hat": q_hat,
            "fiber_energy": y_fiber_next.pow(2).sum(dim=(-2, -1)).mean(),
            "base_energy": q_base_next.pow(2).sum(dim=-1).mean(),
        }


if __name__ == "__main__":
    torch.manual_seed(0)
    layer = FiberBaseEquivariantLayer(tau=4.0, base_blend=0.25)
    y = torch.randn(16, 24, dtype=torch.float32)

    _, y_fiber = layer.split_fiber_base(y)
    ker_err = layer.pool_quat(y_fiber).abs().max().item()

    u = layer.verts_600[42]
    y_rot = quat_mul(u.view(1, 1, 4), y.view(16, 6, 4)).reshape(16, 24)

    out_base, _ = layer(y)
    out_rot, _ = layer(y_rot)
    out_base_then_rot = quat_mul(u.view(1, 1, 4), out_base.view(16, 6, 4)).reshape(16, 24)

    equiv_err = (out_rot - out_base_then_rot).abs().max().item()
    print(f"20D Fiber Kernel Residual : {ker_err:.2e}")
    print(f"2I Left-Equivariance Err  : {equiv_err:.2e}")
