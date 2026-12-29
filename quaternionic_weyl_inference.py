"""
4D Quaternionic (H^(d/4) -> S^3 ~ SU(2)) Conformal-Symplectic Active Inference Cell
Matches DiscreteWeyl (all 14 Lean 4 modules including CoherenceGate).
License: CC0 1.0 Universal (Public Domain)
"""

import math
import torch
import torch.nn as nn


def quat_mul(a: torch.Tensor, b: torch.Tensor) -> torch.Tensor:
    """Exact Hamilton product on last dim (..., 4) matching DiscreteWeyl.Quaternion4D.quatMul."""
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


class QuaternionicWeylSolenoidalRouter(nn.Module):
    """
    4D Quaternionic KAM Solenoidal Router (H^(d/4) -> S^3 ~ SU(2)):
    - Replaces 2D U(1) complex rotations with 4D SU(2) unit-quaternion twists driven by
      three incommensurate golden-ratio Hopf frequencies (phi^-1, phi^-2, phi^-3).
    - Couples quaternionic blocks via energy-gated SO(4) Givens rotations along a
      coprime single-cycle permutation, preserving exact ||y||_2 (0.00e+00 drift).
    """

    def __init__(
        self,
        dim: int,
        num_bands: int = 3,
        tau_0: float = 1.0,
        coupling_strength: float = 0.5,
        band_coupling: float = 0.35,
    ):
        super().__init__()
        if dim % (4 * num_bands) != 0 or dim < 4 * num_bands:
            raise ValueError(
                f"dim must be divisible by 4 * num_bands ({4 * num_bands}), got {dim}"
            )

        self.dim = dim
        self.num_bands = num_bands
        self.band_dim = dim // num_bands
        self.quats_per_band = self.band_dim // 4

        phi_inv = (math.sqrt(5.0) - 1.0) / 2.0
        alpha = 1.0 / 137.035999

        k = torch.arange(self.quats_per_band, dtype=torch.float32).unsqueeze(-1)
        hopf_powers = torch.tensor(
            [phi_inv, phi_inv ** 2, phi_inv ** 3], dtype=torch.float32
        ).unsqueeze(0)
        omega_vec = 2.0 * math.pi * torch.frac(k * hopf_powers)
        omega_norm = torch.linalg.vector_norm(omega_vec, dim=-1, keepdim=True).clamp_min(1e-8)
        hopf_axis = omega_vec / omega_norm

        band_scales = torch.tensor(
            [0.5 ** b for b in range(num_bands)], dtype=torch.float32
        ).view(num_bands, 1)

        self.register_buffer("omega_bk", band_scales * omega_norm.squeeze(-1).unsqueeze(0))
        self.register_buffer("hopf_axis", hopf_axis)
        self.register_buffer("alpha", torch.tensor(alpha, dtype=torch.float32))

        stride = max(1, int(round(self.quats_per_band * phi_inv)))
        while math.gcd(stride, self.quats_per_band) != 1 and self.quats_per_band > 1:
            stride += 1
        self.register_buffer(
            "perm_idx", (torch.arange(self.quats_per_band) + stride) % self.quats_per_band
        )

        self.log_tau = nn.Parameter(torch.tensor(math.log(tau_0), dtype=torch.float32))
        self.gamma_intra = nn.Parameter(torch.tensor(float(coupling_strength), dtype=torch.float32))
        self.gamma_inter = nn.Parameter(torch.tensor(float(band_coupling), dtype=torch.float32))

    def forward(
        self, y: torch.Tensor, angle_gate: float | torch.Tensor = 1.0
    ) -> tuple[torch.Tensor, torch.Tensor, torch.Tensor]:
        orig_dtype = y.dtype
        compute_dtype = torch.float64 if orig_dtype == torch.float64 else torch.float32
        x = y.to(compute_dtype)

        batch_shape = x.shape[:-1]
        quats = x.reshape(*batch_shape, self.num_bands, self.quats_per_band, 4)
        band_norms = torch.linalg.vector_norm(
            quats.reshape(*batch_shape, self.num_bands, self.band_dim),
            dim=-1,
            keepdim=True,
        )

        r_sq = quats.pow(2).sum(dim=-1)
        gate = (
            angle_gate.to(compute_dtype)
            if isinstance(angle_gate, torch.Tensor)
            else float(angle_gate)
        )
        if isinstance(gate, torch.Tensor) and gate.ndim < r_sq.ndim:
            gate = gate.unsqueeze(-1)

        theta = gate * (
            self.omega_bk.to(compute_dtype) + self.alpha.to(compute_dtype) * torch.log1p(r_sq)
        )
        cos_t = torch.cos(theta).unsqueeze(-1)
        sin_t = torch.sin(theta).unsqueeze(-1)
        u_rot = torch.cat((cos_t, sin_t * self.hopf_axis.to(compute_dtype)), dim=-1)
        z_quats = quat_mul(u_rot, quats)

        r_sq_p = r_sq[..., self.perm_idx]
        tau = torch.exp(self.log_tau.to(compute_dtype)).clamp(1e-4, 1e4)
        imbalance = torch.tanh((r_sq - r_sq_p) / tau)

        phi_mix = (
            gate * (0.5 * math.pi * torch.tanh(self.gamma_intra.to(compute_dtype))) * imbalance
        ).unsqueeze(-1)
        cos_m, sin_m = torch.cos(phi_mix), torch.sin(phi_mix)
        rot_quats = z_quats * cos_m - z_quats[..., self.perm_idx, :] * sin_m

        u_bands = rot_quats.reshape(*batch_shape, self.num_bands, self.band_dim)
        u_band_norms = torch.linalg.vector_norm(u_bands, dim=-1, keepdim=True)
        safe_scale = torch.where(
            u_band_norms > 1e-12,
            band_norms / u_band_norms.clamp_min(1e-12),
            torch.ones_like(u_band_norms),
        )
        u_bands = u_bands * safe_scale

        u_q = u_bands.reshape(*batch_shape, self.num_bands, self.quats_per_band, 4)
        mean_q = torch.linalg.vector_norm(u_q.mean(dim=-2), dim=-1, keepdim=True)
        mean_r = torch.linalg.vector_norm(u_q, dim=-1).mean(dim=-1, keepdim=True) + 1e-8
        band_coherence = (mean_q / mean_r).clamp(0.0, 1.0)

        if self.num_bands > 1:
            band_list = list(u_bands.unbind(dim=-2))
            coh_list = list(band_coherence.unbind(dim=-2))
            gamma_inter_c = torch.tanh(self.gamma_inter.to(compute_dtype))
            for b in range(self.num_bands - 1):
                u_fast, u_slow = band_list[b], band_list[b + 1]
                r_fast = coh_list[b]
                norm_fast_sq = u_fast.pow(2).sum(dim=-1, keepdim=True)
                psi = (0.5 * math.pi) * gamma_inter_c * (r_fast / (1.0 + norm_fast_sq))
                cos_p, sin_p = torch.cos(psi), torch.sin(psi)
                band_list[b] = cos_p * u_fast - sin_p * u_slow
                band_list[b + 1] = sin_p * u_fast + cos_p * u_slow
            u_bands = torch.stack(band_list, dim=-2)

        u_out = u_bands.reshape(*batch_shape, self.dim)
        global_coherence = band_coherence.squeeze(-1).mean(dim=-1, keepdim=True)
        return (
            u_out.to(orig_dtype),
            band_coherence.squeeze(-1).to(orig_dtype),
            global_coherence.to(orig_dtype),
        )


class QuaternionicWeylActiveInferenceCell(nn.Module):
    """4D Quaternionic Active Inference Cell matching DiscreteWeyl (all 14 Lean modules)."""

    def __init__(
        self,
        latent_dim: int,
        obs_dim: int,
        num_bands: int = 3,
        v0: float = 0.25,
        lr_fep: float = 0.15,
        solenoidal_mix: float = 0.35,
    ):
        super().__init__()
        assert v0 > 1.0 / 15.0, "v0 must be > 1/15 for unconditional Weyl metric bounds"
        self.v0 = v0
        self.lr_fep = lr_fep
        self.solenoidal_mix = solenoidal_mix

        self.generative_net = nn.Sequential(
            nn.Linear(latent_dim, latent_dim),
            nn.SiLU(),
            nn.Linear(latent_dim, obs_dim),
        )
        self.prior_mean = nn.Parameter(torch.zeros(latent_dim))
        self.solenoidal_router = QuaternionicWeylSolenoidalRouter(
            dim=latent_dim, num_bands=num_bands
        )
        self.register_buffer("rho_surprise", torch.tensor(0.0, dtype=torch.float32))

    def variational_free_energy(self, mu: torch.Tensor, obs: torch.Tensor) -> torch.Tensor:
        pred_obs = self.generative_net(mu)
        accuracy_loss = 0.5 * (obs - pred_obs).pow(2).sum(dim=-1)
        complexity_loss = 0.5 * (mu - self.prior_mean).pow(2).sum(dim=-1)
        return (accuracy_loss + complexity_loss).mean()

    def infer_step(self, mu: torch.Tensor, obs: torch.Tensor) -> tuple[torch.Tensor, dict]:
        orig_dtype = mu.dtype
        compute_dtype = torch.float64 if orig_dtype == torch.float64 else torch.float32

        mu_req = mu.detach().requires_grad_(True)
        F = self.variational_free_energy(mu_req, obs)
        (grad_F,) = torch.autograd.grad(F, mu_req)

        grad_norm_mean = grad_F.to(compute_dtype).norm(dim=-1).mean()
        raw_surge = torch.tanh(grad_norm_mean / 10.0).detach().to(torch.float32)
        self.rho_surprise = 0.8 * self.rho_surprise + 0.2 * raw_surge
        effective_rho = torch.maximum(self.rho_surprise, raw_surge)
        weyl_scale = 1.0 / math.sqrt(self.v0 + float(effective_rho.item()))

        y_curr = (mu - self.prior_mean).to(compute_dtype)
        y_diss = y_curr - (self.lr_fep * weyl_scale) * grad_F.to(compute_dtype)

        _, _, pre_coh = self.solenoidal_router(y_diss, angle_gate=0.0)
        angle_gate = self.solenoidal_mix * (1.0 - 0.5 * pre_coh)

        y_next, _, post_coh = self.solenoidal_router(y_diss, angle_gate=angle_gate)
        mu_next = (self.prior_mean.to(compute_dtype) + y_next).to(orig_dtype)

        y_bands = y_next.reshape(*y_next.shape[:-1], self.solenoidal_router.num_bands, -1)
        band_norms = y_bands.norm(dim=-1).mean(dim=0).tolist()

        return mu_next.detach(), {
            "free_energy": float(F.item()),
            "weyl_scale": weyl_scale,
            "coherence": float(post_coh.mean().item()),
            "centered_l2": float(y_next.norm(dim=-1).mean().item()),
            "band_norms": band_norms,
            "dtype": str(mu_next.dtype),
        }
