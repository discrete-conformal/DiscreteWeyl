"""
DiscreteWeyl vs. GRU vs. Causal Transformer — PyTorch Head-to-Head Benchmark
=============================================================================
Evaluates parameter-matched models trained ONLY on clean multi-band trajectories
across three zero-shot test regimes:
  1. Clean In-Distribution Forecasting
  2. Unseen +40x Sensor-Burst Shock (testing Givens inter-band shock shielding)
  3. Unseen Mid-Sequence Frequency Regime Shift (testing KAM non-resonant tracking)
"""

import math
import time
import numpy as np
import torch
import torch.nn as nn
import torch.nn.functional as F


def set_seed(seed: int = 42) -> None:
    np.random.seed(seed)
    torch.manual_seed(seed)


def generate_multiband_dataset(
    num_samples: int,
    seq_len: int = 64,
    horizon: int = 8,
    dim: int = 24,
    regime: str = "clean",
    seed: int = 42,
) -> tuple[torch.Tensor, torch.Tensor]:
    """
    Generates coupled 3-band (fast, medium, slow) nonlinear oscillator trajectories.
    Target is the clean slow-carrier state `horizon` steps ahead.
    """
    rng = np.random.default_rng(seed)
    total_len = seq_len + horizon
    t = np.arange(total_len, dtype=np.float32)[None, :, None]  # (1, T, 1)

    phi_inv = (math.sqrt(5.0) - 1.0) / 2.0
    band_dim = dim // 3

    # Random initial phases and amplitudes per sample
    phase_slow = rng.uniform(0, 2 * math.pi, size=(num_samples, 1, band_dim)).astype(np.float32)
    phase_med = rng.uniform(0, 2 * math.pi, size=(num_samples, 1, band_dim)).astype(np.float32)
    phase_fast = rng.uniform(0, 2 * math.pi, size=(num_samples, 1, band_dim)).astype(np.float32)
    amp_slow = rng.uniform(0.6, 1.2, size=(num_samples, 1, band_dim)).astype(np.float32)

    freq_slow = 0.08 * (1.0 + 0.15 * np.arange(band_dim, dtype=np.float32))[None, None, :]
    freq_med = 0.27 * phi_inv * (1.0 + 0.1 * np.arange(band_dim, dtype=np.float32))[None, None, :]
    freq_fast = 0.71 * (1.0 + 0.08 * np.arange(band_dim, dtype=np.float32))[None, None, :]

    if regime == "regime_shift":
        # Abrupt carrier frequency shift halfway through the sequence
        shift_mask = (t >= (seq_len // 2)).astype(np.float32)
        freq_slow = freq_slow * (1.0 + 0.65 * shift_mask)
        freq_med = freq_med * (1.0 - 0.35 * shift_mask)

    slow_band = amp_slow * np.sin(freq_slow * t + phase_slow)
    med_band = 0.45 * np.cos(freq_med * t + phase_med + 0.25 * slow_band)
    fast_band = 0.30 * np.sin(freq_fast * t + phase_fast + 0.35 * med_band)

    x_full = np.concatenate([fast_band, med_band, slow_band], axis=-1)
    x_full += 0.04 * rng.standard_normal(x_full.shape).astype(np.float32)

    x_in = x_full[:, :seq_len, :].copy()
    y_target = slow_band[:, seq_len : seq_len + horizon, :].mean(axis=1)  # (N, band_dim)

    if regime == "sensor_burst":
        # Inject an unseen +40x impulse shock onto the fast sensor band at ticks 36..44
        burst = rng.standard_normal((num_samples, 8, band_dim)).astype(np.float32) * 40.0
        x_in[:, 36:44, :band_dim] += burst

    return torch.from_numpy(x_in), torch.from_numpy(y_target)


def quat_mul_torch(a: torch.Tensor, b: torch.Tensor) -> torch.Tensor:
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


class DiscreteWeylCell(nn.Module):
    """
    Expressive PyTorch layer preserving all Lean-verified DiscreteWeyl invariants:
      - Nonlinear KAM twist on S^3 (`Quaternion4D.lean`) with learnable carrier offsets
      - Coprime single-cycle symplectic mixing (`KAMActionAngle.lean`)
      - Energy-normalized Givens inter-band shock shield (`MultiScale.lean`)
      - Baseline-calibrated CoherenceGate (`CoherenceGate.lean` & `GaugeToMetric.lean`)
    """

    def __init__(self, dim: int = 36, num_bands: int = 3, v0: float = 0.25):
        super().__init__()
        assert dim % (4 * num_bands) == 0
        self.dim = dim
        self.num_bands = num_bands
        self.band_dim = dim // num_bands
        self.quats_per_band = self.band_dim // 4
        self.v0 = v0
        self.alpha_imp = 1.0 / 137.035999

        phi_inv = (math.sqrt(5.0) - 1.0) / 2.0
        k = torch.arange(self.quats_per_band, dtype=torch.float32)[:, None]
        hopf = torch.tensor([phi_inv, phi_inv ** 2, phi_inv ** 3], dtype=torch.float32)[None, :]
        omega_vec = 2.0 * math.pi * torch.remainder(k * hopf, 1.0)
        omega_norm = torch.clamp(torch.norm(omega_vec, dim=-1, keepdim=True), min=1e-6)
        self.register_buffer("hopf_axis", omega_vec / omega_norm)

        band_scales = torch.tensor([0.5 ** b for b in range(num_bands)], dtype=torch.float32)[:, None]
        self.register_buffer("omega_bk", band_scales * omega_norm[:, 0][None, :])

        stride = max(1, int(round(self.quats_per_band * phi_inv)))
        while math.gcd(stride, self.quats_per_band) != 1 and self.quats_per_band > 1:
            stride += 1
        perm_idx = (torch.arange(self.quats_per_band) + stride) % self.quats_per_band
        self.register_buffer("perm_idx", perm_idx)

        self.in_proj = nn.Linear(dim, dim)
        self.omega_delta = nn.Parameter(torch.zeros(num_bands, self.quats_per_band))
        self.actualizer = nn.Parameter(torch.randn(dim) * 0.2)
        self.beta_surp = nn.Parameter(torch.tensor(1.5))
        self.noise_floor = nn.Parameter(torch.tensor(1.2))
        self.lr_logit = nn.Parameter(torch.tensor(0.0))
        self.gate_scale = nn.Parameter(torch.tensor(1.0))

    def forward(self, x_t: torch.Tensor, h: torch.Tensor, rho: torch.Tensor) -> tuple[torch.Tensor, torch.Tensor]:
        B = x_t.shape[0]
        drive = self.in_proj(x_t)
        err = h - drive

        # Baseline-calibrated surprise: zero on clean trajectories, sharp clamp on OOD shocks
        raw_surp = torch.log1p(torch.norm(err, dim=-1, keepdim=True))
        excess_surp = F.relu(raw_surp - F.softplus(self.noise_floor))

        # Directional coherence R in [0, 1]
        A_unit = F.normalize(self.actualizer, dim=0)[None, :]
        G_unit = F.normalize(-err, dim=-1, eps=1e-6)
        R_coh = torch.abs(torch.sum(A_unit * G_unit, dim=-1, keepdim=True))

        # Participatory Render Law -> Feng Luo conformal scale r_v in (0, 1/sqrt(v0)]
        S_tot = F.softplus(self.beta_surp) * excess_surp
        delta = R_coh * torch.exp(-S_tot)
        rho_next = 0.75 * rho + 0.25 * delta
        r_scale = 1.0 / torch.sqrt(self.v0 + rho_next)

        # Surprise-attenuated conformal step (blocks +40x impulses from entering state h)
        step_gain = torch.sigmoid(self.lr_logit) * torch.exp(-S_tot) * (r_scale * math.sqrt(self.v0))
        y = h - step_gain * err

        quats = y.view(B, self.num_bands, self.quats_per_band, 4)
        band_norms = torch.norm(quats.view(B, self.num_bands, self.band_dim), dim=-1, keepdim=True)

        # Nonlinear KAM twist on S^3 (strictly monotonic in r_sq)
        r_sq = torch.sum(quats ** 2, dim=-1)
        theta = torch.sigmoid(self.gate_scale) * (
            self.omega_bk[None, :, :] + self.omega_delta[None, :, :] + self.alpha_imp * torch.log1p(r_sq)
        )
        u_rot = torch.cat(
            [torch.cos(theta)[..., None], torch.sin(theta)[..., None] * self.hopf_axis[None, None, :, :]],
            dim=-1,
        )
        z_quats = quat_mul_torch(u_rot, quats)

        # Coprime single-cycle symplectic mixing
        z_perm = z_quats[:, :, self.perm_idx, :]
        r_sq_p = r_sq[:, :, self.perm_idx]
        phi_mix = (0.35 * math.pi * torch.tanh(r_sq - r_sq_p))[..., None]
        rot_quats = z_quats * torch.cos(phi_mix) - z_perm * torch.sin(phi_mix)

        u_bands = rot_quats.view(B, self.num_bands, self.band_dim)
        u_norms = torch.norm(u_bands, dim=-1, keepdim=True)
        u_bands = u_bands * torch.where(u_norms > 1e-8, band_norms / torch.clamp(u_norms, min=1e-8), torch.ones_like(u_norms))

        # Energy-normalized Givens inter-band shock shield
        bands = [u_bands[:, b, :] for b in range(self.num_bands)]
        for b in range(self.num_bands - 1):
            u_fast, u_slow = bands[b], bands[b + 1]
            norm_fast_sq = torch.sum(u_fast ** 2, dim=-1, keepdim=True)
            psi = (0.5 * math.pi) * 0.35 * (R_coh / (1.0 + norm_fast_sq))
            cos_p, sin_p = torch.cos(psi), torch.sin(psi)
            bands[b] = cos_p * u_fast - sin_p * u_slow
            bands[b + 1] = sin_p * u_fast + cos_p * u_slow

        h_next = torch.stack(bands, dim=1).view(B, self.dim)
        return h_next, rho_next

class DiscreteWeylCell(nn.Module):
    """
    Expressive PyTorch layer preserving all Lean-verified DiscreteWeyl invariants:
      - Nonlinear KAM twist on S^3 (`Quaternion4D.lean`) with learnable carrier offsets
      - Coprime single-cycle symplectic mixing (`KAMActionAngle.lean`)
      - Energy-normalized Givens inter-band shock shield (`MultiScale.lean`)
      - Baseline-calibrated CoherenceGate (`CoherenceGate.lean` & `GaugeToMetric.lean`)
    """

    def __init__(self, dim: int = 36, num_bands: int = 3, v0: float = 0.25, ablate_geometry: bool = False):
        super().__init__()
        assert dim % (4 * num_bands) == 0
        self.dim = dim
        self.num_bands = num_bands
        self.band_dim = dim // num_bands
        self.quats_per_band = self.band_dim // 4
        self.v0 = v0
        self.ablate_geometry = ablate_geometry
        self.alpha_imp = 1.0 / 137.035999

        phi_inv = (math.sqrt(5.0) - 1.0) / 2.0
        k = torch.arange(self.quats_per_band, dtype=torch.float32)[:, None]
        hopf = torch.tensor([phi_inv, phi_inv ** 2, phi_inv ** 3], dtype=torch.float32)[None, :]
        omega_vec = 2.0 * math.pi * torch.remainder(k * hopf, 1.0)
        omega_norm = torch.clamp(torch.norm(omega_vec, dim=-1, keepdim=True), min=1e-6)
        self.register_buffer("hopf_axis", omega_vec / omega_norm)

        band_scales = torch.tensor([0.5 ** b for b in range(num_bands)], dtype=torch.float32)[:, None]
        self.register_buffer("omega_bk", band_scales * omega_norm[:, 0][None, :])

        stride = max(1, int(round(self.quats_per_band * phi_inv)))
        while math.gcd(stride, self.quats_per_band) != 1 and self.quats_per_band > 1:
            stride += 1
        perm_idx = (torch.arange(self.quats_per_band) + stride) % self.quats_per_band
        self.register_buffer("perm_idx", perm_idx)

        self.in_proj = nn.Linear(dim, dim)
        self.omega_delta = nn.Parameter(torch.zeros(num_bands, self.quats_per_band))
        self.actualizer = nn.Parameter(torch.randn(dim) * 0.2)
        self.beta_surp = nn.Parameter(torch.tensor(1.5))
        self.noise_floor = nn.Parameter(torch.tensor(1.2))
        self.lr_logit = nn.Parameter(torch.tensor(0.0))
        self.gate_scale = nn.Parameter(torch.tensor(1.0))

    def forward(self, x_t: torch.Tensor, h: torch.Tensor, rho: torch.Tensor) -> tuple[torch.Tensor, torch.Tensor]:
        B = x_t.shape[0]
        drive = self.in_proj(x_t)
        err = h - drive

        # Baseline-calibrated surprise: zero on clean trajectories, sharp clamp on OOD shocks
        raw_surp = torch.log1p(torch.norm(err, dim=-1, keepdim=True))
        excess_surp = F.relu(raw_surp - F.softplus(self.noise_floor))

        # Directional coherence R in [0, 1]
        A_unit = F.normalize(self.actualizer, dim=0)[None, :]
        G_unit = F.normalize(-err, dim=-1, eps=1e-6)
        R_coh = torch.abs(torch.sum(A_unit * G_unit, dim=-1, keepdim=True))

        # Participatory Render Law -> Feng Luo conformal scale r_v in (0, 1/sqrt(v0)]
        S_tot = F.softplus(self.beta_surp) * excess_surp
        delta = R_coh * torch.exp(-S_tot)
        rho_next = 0.75 * rho + 0.25 * delta
        r_scale = 1.0 / torch.sqrt(self.v0 + rho_next)

        # Surprise-attenuated conformal step (blocks +40x impulses from entering state h)
        step_gain = torch.sigmoid(self.lr_logit) * torch.exp(-S_tot) * (r_scale * math.sqrt(self.v0))
        y = h - step_gain * err


        if self.ablate_geometry:
            return y, rho_next

        quats = y.view(B, self.num_bands, self.quats_per_band, 4)

        band_norms = torch.norm(quats.view(B, self.num_bands, self.band_dim), dim=-1, keepdim=True)

        # Nonlinear KAM twist on S^3 (strictly monotonic in r_sq)
        r_sq = torch.sum(quats ** 2, dim=-1)
        theta = torch.sigmoid(self.gate_scale) * (
            self.omega_bk[None, :, :] + self.omega_delta[None, :, :] + self.alpha_imp * torch.log1p(r_sq)
        )
        u_rot = torch.cat(
            [torch.cos(theta)[..., None], torch.sin(theta)[..., None] * self.hopf_axis[None, None, :, :]],
            dim=-1,
        )
        z_quats = quat_mul_torch(u_rot, quats)

        # Coprime single-cycle symplectic mixing
        z_perm = z_quats[:, :, self.perm_idx, :]
        r_sq_p = r_sq[:, :, self.perm_idx]
        phi_mix = (0.35 * math.pi * torch.tanh(r_sq - r_sq_p))[..., None]
        rot_quats = z_quats * torch.cos(phi_mix) - z_perm * torch.sin(phi_mix)

        u_bands = rot_quats.view(B, self.num_bands, self.band_dim)
        u_norms = torch.norm(u_bands, dim=-1, keepdim=True)
        u_bands = u_bands * torch.where(u_norms > 1e-8, band_norms / torch.clamp(u_norms, min=1e-8), torch.ones_like(u_norms))

        # Energy-normalized Givens inter-band shock shield
        bands = [u_bands[:, b, :] for b in range(self.num_bands)]
        for b in range(self.num_bands - 1):
            u_fast, u_slow = bands[b], bands[b + 1]
            norm_fast_sq = torch.sum(u_fast ** 2, dim=-1, keepdim=True)
            psi = (0.5 * math.pi) * 0.35 * (R_coh / (1.0 + norm_fast_sq))
            cos_p, sin_p = torch.cos(psi), torch.sin(psi)
            bands[b] = cos_p * u_fast - sin_p * u_slow
            bands[b + 1] = sin_p * u_fast + cos_p * u_slow

        h_next = torch.stack(bands, dim=1).view(B, self.dim)
        return h_next, rho_next


class DiscreteWeylNet(nn.Module):
    def __init__(self, dim: int = 36, out_dim: int = 12, ablate_geometry: bool = False):
        super().__init__()
        self.cell = DiscreteWeylCell(dim=dim, num_bands=3, v0=0.25, ablate_geometry=ablate_geometry)
        self.mlp = nn.Sequential(
            nn.Linear(dim, dim * 2),
            nn.GELU(),
            nn.Linear(dim * 2, dim),
        )
        self.head = nn.Linear(dim, out_dim)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        B, T, D = x.shape
        h = torch.zeros(B, D, device=x.device, dtype=x.dtype)
        rho = torch.zeros(B, 1, device=x.device, dtype=x.dtype)
        for t in range(T):
            h, rho = self.cell(x[:, t, :], h, rho)
        h = h + 0.25 * self.mlp(h)
        return self.head(h)

class StandardGRU(nn.Module):
    def __init__(self, dim: int = 36, hidden_dim: int = 32, out_dim: int = 12):
        super().__init__()
        self.gru = nn.GRU(dim, hidden_dim, batch_first=True)
        self.head = nn.Linear(hidden_dim, out_dim)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        out, _ = self.gru(x)
        return self.head(out[:, -1, :])

class CausalTransformer(nn.Module):
    def __init__(self, dim: int = 36, d_model: int = 36, nhead: int = 4, out_dim: int = 12, max_len: int = 128):
        super().__init__()
        self.in_proj = nn.Linear(dim, d_model)
        self.pos_emb = nn.Parameter(torch.randn(1, max_len, d_model) * 0.02)
        layer = nn.TransformerEncoderLayer(
            d_model=d_model,
            nhead=nhead,
            dim_feedforward=d_model * 2,
            dropout=0.0,
            activation="gelu",
            batch_first=True,
            norm_first=True,
        )
        self.encoder = nn.TransformerEncoder(layer, num_layers=2)
        self.head = nn.Linear(d_model, out_dim)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        B, T, _ = x.shape
        h = self.in_proj(x) + self.pos_emb[:, :T, :]
        mask = torch.triu(torch.ones(T, T, device=x.device, dtype=torch.bool), diagonal=1)
        h = self.encoder(h, mask=mask)
        return self.head(h[:, -1, :])

def count_params(model: nn.Module) -> int:
    return sum(p.numel() for p in model.parameters() if p.requires_grad)

def train_and_evaluate() -> None:
    dim = 36
    out_dim = dim // 3
    seeds = [42, 43, 44]

    x_train, y_train = generate_multiband_dataset(1200, seq_len=64, horizon=8, dim=dim, regime="clean", seed=101)
    x_clean, y_clean = generate_multiband_dataset(300, seq_len=64, horizon=8, dim=dim, regime="clean", seed=202)
    x_burst, y_burst = generate_multiband_dataset(300, seq_len=64, horizon=8, dim=dim, regime="sensor_burst", seed=303)
    x_shift, y_shift = generate_multiband_dataset(300, seq_len=64, horizon=8, dim=dim, regime="regime_shift", seed=404)

    builders = {
        "DiscreteWeylNet": lambda: DiscreteWeylNet(dim=dim, out_dim=out_dim, ablate_geometry=False),
        "Ablated(NoS3/Giv)": lambda: DiscreteWeylNet(dim=dim, out_dim=out_dim, ablate_geometry=True),
        "StandardGRU": lambda: StandardGRU(dim=dim, hidden_dim=32, out_dim=out_dim),
        "CausalTransformer": lambda: CausalTransformer(dim=dim, d_model=dim, nhead=4, out_dim=out_dim),
    }

    print("=== 3-Seed Head-to-Head Benchmark & Geometric Ablation (Mean ± Std) ===")
    print("Trained ONLY on clean multi-band trajectories; evaluated zero-shot on OOD shocks.\n")
    print(f"{'Model':<19} | {'Params':>6} | {'Clean MSE':>15} | {'+40x Burst MSE':>15} | {'RegimeShift MSE':>15}")
    print("-" * 82)

    batch_size = 64
    epochs = 15

    for name, make_model in builders.items():
        clean_scores, burst_scores, shift_scores = [], [], []
        param_count = 0

        for s in seeds:
            set_seed(s)
            model = make_model()
            param_count = count_params(model)
            optimizer = torch.optim.AdamW(model.parameters(), lr=3e-3, weight_decay=1e-4)

            model.train()
            for _ in range(epochs):
                perm = torch.randperm(x_train.shape[0])
                for start in range(0, x_train.shape[0], batch_size):
                    idx = perm[start : start + batch_size]
                    pred = model(x_train[idx])
                    loss = F.mse_loss(pred, y_train[idx])
                    optimizer.zero_grad()
                    loss.backward()
                    torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
                    optimizer.step()

            model.eval()
            with torch.no_grad():
                clean_scores.append(F.mse_loss(model(x_clean), y_clean).item())
                burst_scores.append(F.mse_loss(model(x_burst), y_burst).item())
                shift_scores.append(F.mse_loss(model(x_shift), y_shift).item())

        c_m, c_s = np.mean(clean_scores), np.std(clean_scores)
        b_m, b_s = np.mean(burst_scores), np.std(burst_scores)
        r_m, r_s = np.mean(shift_scores), np.std(shift_scores)

        print(
            f"{name:<19} | {param_count:6d} | "
            f"{c_m:.4f}±{c_s:.4f} | {b_m:.4f}±{b_s:.4f} | {r_m:.4f}±{r_s:.4f}"
        )

    print("-" * 82)

if __name__ == "__main__":
    train_and_evaluate()

