import math
import torch
import torch.nn as nn


class HybridKAMStabilizer(nn.Module):
    """O(d) non-dissipative geometric stabilizer for PyTorch."""

    def __init__(
        self,
        dim: int,
        tau_0: float = 1.0,
        coupling_strength: float = 0.5,
        entropy_vent_rate: float = 0.05,
        energy_ceiling: float = 4.0,
        layer_index: int = 0,
    ):
        super().__init__()
        if dim % 2 != 0 or dim < 2:
            raise ValueError(f"dim must be an even integer >= 2, got {dim}")
        if tau_0 <= 0.0:
            raise ValueError(f"tau_0 must be > 0, got {tau_0}")
        self.dim = dim
        self.num_pairs = dim // 2
        self.energy_ceiling = float(energy_ceiling)
        self.layer_index = int(layer_index)

        phi_inv = (math.sqrt(5.0) - 1.0) / 2.0
        alpha = 1.0 / 137.035999
        k = torch.arange(self.num_pairs, dtype=torch.float32) + (
            self.layer_index * self.num_pairs
        )
        omega_k = 2.0 * math.pi * torch.frac(k * phi_inv)
        self.register_buffer("omega_k", omega_k)
        self.register_buffer("alpha", torch.tensor(alpha, dtype=torch.float32))

        stride = max(1, int(round(self.num_pairs * phi_inv)))
        while math.gcd(stride, self.num_pairs) != 1 and self.num_pairs > 1:
            stride += 1
        perm_idx = (torch.arange(self.num_pairs) + stride) % self.num_pairs
        self.register_buffer("perm_idx", perm_idx)

        self.log_tau = nn.Parameter(torch.tensor(math.log(tau_0), dtype=torch.float32))
        self.gamma = nn.Parameter(torch.tensor(float(coupling_strength), dtype=torch.float32))
        self.vent_beta = nn.Parameter(torch.tensor(float(entropy_vent_rate), dtype=torch.float32))

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        if x.shape[-1] != self.dim:
            raise ValueError(f"Expected last dimension to be {self.dim}, got {x.shape[-1]}")
        orig_dtype = x.dtype
        orig_shape = x.shape

        x_fp32 = x.to(torch.float32)
        pairs = x_fp32.reshape(*orig_shape[:-1], self.num_pairs, 2)
        x_even, x_odd = pairs.unbind(dim=-1)
        r_sq = x_even.detach().pow(2) + x_odd.detach().pow(2)


        theta = self.omega_k + self.alpha * torch.log1p(r_sq)
        cos_t, sin_t = torch.cos(theta), torch.sin(theta)
        z_real = x_even * cos_t - x_odd * sin_t
        z_imag = x_even * sin_t + x_odd * cos_t

        r_sq_partner = r_sq[..., self.perm_idx]
        tau_0 = torch.exp(self.log_tau).clamp(min=1e-6, max=1e6)
        imbalance = torch.tanh((r_sq - r_sq_partner) / tau_0)

        effective_gamma = self.gamma.clamp(-0.5 * math.pi, 0.5 * math.pi)
        phi_mix = effective_gamma * imbalance
        cos_m, sin_m = torch.cos(phi_mix), torch.sin(phi_mix)

        z_real_p = z_real[..., self.perm_idx]
        z_imag_p = z_imag[..., self.perm_idx]
        rot_real = z_real * cos_m - z_real_p * sin_m
        rot_imag = z_imag * cos_m - z_imag_p * sin_m

        out = torch.stack((rot_real, rot_imag), dim=-1).reshape_as(x_fp32)

        x_norm = torch.linalg.vector_norm(x_fp32, dim=-1, keepdim=True)
        out_norm = torch.linalg.vector_norm(out, dim=-1, keepdim=True).clamp_min(1e-12)
        scale = x_norm / out_norm
        out = out * scale

        u_real = rot_real * scale
        u_imag = rot_imag * scale

        rms_energy = x_norm / math.sqrt(self.dim)
        excess_energy = torch.relu(rms_energy - self.energy_ceiling)

        mean_vec_mag = torch.hypot(
            u_real.mean(dim=-1, keepdim=True),
            u_imag.mean(dim=-1, keepdim=True),
        )
        mean_r = torch.hypot(u_real, u_imag).mean(dim=-1, keepdim=True)
        coherence = (mean_vec_mag / (mean_r + 1e-8)).clamp(0.0, 1.0)
        disorder = 1.0 - coherence

        S = excess_energy * (0.1 + disorder)
        damping = torch.exp(-torch.relu(self.vent_beta) * S)

        return (out * damping).reshape(orig_shape).to(orig_dtype)
