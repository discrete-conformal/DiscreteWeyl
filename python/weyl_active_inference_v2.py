"""
Multi-Scale Sequential O(d) Conformal-Symplectic Active Inference Cell — Complex C^(d/2) Version
Matches DiscreteWeyl.KAMActionAngle, DiscreteWeyl.Lyapunov, and DiscreteWeyl.MultiScale.
License: CC0 1.0 Universal (Public Domain)
"""

import math
import torch
import torch.nn as nn


class MultiScaleWeylSolenoidalRouter(nn.Module):
    """
    Formally verified O(d) solenoidal flow operator matching:
    - DiscreteWeyl.KAMActionAngle (golden-ratio anti-resonance + action-preserving twist)
    - DiscreteWeyl.Lyapunov (coprime single-cycle ergodicity + exact L2 preservation)
    - DiscreteWeyl.MultiScale (energy-normalized inter-band Givens coupling)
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
        if dim % (2 * num_bands) != 0 or dim < 2 * num_bands:
            raise ValueError(
                f"dim must be divisible by 2 * num_bands ({2 * num_bands}), got {dim}"
            )

        self.dim = dim
        self.num_bands = num_bands
        self.band_dim = dim // num_bands
        self.pairs_per_band = self.band_dim // 2

        phi_inv = (math.sqrt(5.0) - 1.0) / 2.0
        alpha = 1.0 / 137.035999

        k = torch.arange(self.pairs_per_band, dtype=torch.float32)
        base_omega = 2.0 * math.pi * torch.frac(k * phi_inv)
        band_scales = torch.tensor(
            [0.5 ** b for b in range(num_bands)], dtype=torch.float32
        ).unsqueeze(-1)
        self.register_buffer("omega_bk", band_scales * base_omega.unsqueeze(0))
        self.register_buffer("alpha", torch.tensor(alpha, dtype=torch.float32))

        stride = max(1, int(round(self.pairs_per_band * phi_inv)))
        while math.gcd(stride, self.pairs_per_band) != 1 and self.pairs_per_band > 1:
            stride += 1
        self.register_buffer(
            "perm_idx", (torch.arange(self.pairs_per_band) + stride) % self.pairs_per_band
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
        bands = x.reshape(*batch_shape, self.num_bands, self.pairs_per_band, 2)
        band_norms = torch.linalg.vector_norm(
            bands.reshape(*batch_shape, self.num_bands, self.band_dim),
            dim=-1,
            keepdim=True,
        )

        x_even, x_odd = bands.unbind(dim=-1)
        r_sq = x_even.pow(2) + x_odd.pow(2)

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
        cos_t, sin_t = torch.cos(theta), torch.sin(theta)
        z_real = x_even * cos_t - x_odd * sin_t
        z_imag = x_even * sin_t + x_odd * cos_t

        r_sq_p = r_sq[..., self.perm_idx]
        tau = torch.exp(self.log_tau.to(compute_dtype)).clamp(1e-4, 1e4)
        imbalance = torch.tanh((r_sq - r_sq_p) / tau)

        phi_mix = gate * (0.5 * math.pi * torch.tanh(self.gamma_intra.to(compute_dtype))) * imbalance
        cos_m, sin_m = torch.cos(phi_mix), torch.sin(phi_mix)

        rot_real = z_real * cos_m - z_real[..., self.perm_idx] * sin_m
        rot_imag = z_imag * cos_m - z_imag[..., self.perm_idx] * sin_m

        u_bands = torch.stack((rot_real, rot_imag), dim=-1).reshape(
            *batch_shape, self.num_bands, self.band_dim
        )
        u_band_norms = torch.linalg.vector_norm(u_bands, dim=-1, keepdim=True)
        safe_scale = torch.where(
            u_band_norms > 1e-12,
            band_norms / u_band_norms.clamp_min(1e-12),
            torch.ones_like(u_band_norms),
        )
        u_bands = u_bands * safe_scale

        u_pairs = u_bands.reshape(*batch_shape, self.num_bands, self.pairs_per_band, 2)
        u_r, u_i = u_pairs.unbind(dim=-1)
        mean_vec = torch.hypot(u_r.mean(dim=-1, keepdim=True), u_i.mean(dim=-1, keepdim=True))
        mean_rad = torch.hypot(u_r, u_i).mean(dim=-1, keepdim=True) + 1e-8
        band_coherence = (mean_vec / mean_rad).clamp(0.0, 1.0)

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


class WeylActiveInferenceCellV2(nn.Module):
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
        self.solenoidal_router = MultiScaleWeylSolenoidalRouter(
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
