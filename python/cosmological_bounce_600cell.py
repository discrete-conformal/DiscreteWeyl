"""
DiscreteWeyl 2.1: Non-Singular Cosmological Bounce & Chiral Parity Asymmetry
============================================================================
Tests Prediction 3 from `DiscreteWeyl.ConformalMetric` & `LatentTo600Cell`:
  - Contracts a global 120-vertex 600-cell universe (`rho_v -> 1.0`) through peak
    density and tracks the conformal scale factor `a(t) = mean(r_v)` and
    Regge curvature dispersion `sigma^2(K)`.
  - Demonstrates singularity avoidance (`a_min > 1 / sqrt(v0 + 1)`) and measures
    the left-vs.-right chiral parity asymmetry (`TB/EB` dipole analog) generated
    by left-quaternionic `2I` transport across the bounce.
"""

import itertools
import math
import numpy as np


def quat_mul(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    aw, ax, ay, az = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    bw, bx, by, bz = b[..., 0], b[..., 1], b[..., 2], b[..., 3]
    return np.stack(
        (
            aw * bw - ax * bx - ay * by - az * bz,
            aw * bx + ax * bw + ay * bz - az * by,
            aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw,
        ),
        axis=-1,
    )


def build_600_cell_vertices() -> np.ndarray:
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
        if sum(p[i] > p[j] for i in range(4) for j in range(i + 1, 4)) % 2 == 0
    ]
    for signs in itertools.product((-1.0, 1.0), repeat=3):
        base = [0.5 * signs[0] * phi, 0.5 * signs[1] * 1.0, 0.5 * signs[2] * inv_phi, 0.0]
        for p in even_perms:
            verts.append([base[p[0]], base[p[1]], base[p[2]], base[p[3]]])
    V = np.unique(np.round(np.array(verts, dtype=np.float64), 10), axis=0)
    V /= np.linalg.norm(V, axis=-1, keepdims=True)
    return V


def run_cosmological_bounce_test(ticks: int = 120) -> None:
    V = build_600_cell_vertices()
    v0 = 1.0 / 14.0  # > 1/15 unconditional bound
    alpha_imp = 1.0 / 137.035999
    gamma_curv = 12.0

    # Fundamental bounce floor: a_min = 1 / sqrt(v0 + 1)
    a_min_floor = 1.0 / math.sqrt(v0 + 1.0)
    a_max_vac = 1.0 / math.sqrt(v0)

    # Initial anisotropic density perturbation across the 120 vertices
    anisotropy_seed = 0.08 * (V[:, 0] + 0.5 * V[:, 1] - 0.3 * V[:, 2])

    # Unit 3D rotation axes extracted from V[:, 1:4] (fallback to +x axis at poles ±1,0,0,0)
    imag_norms = np.linalg.norm(V[:, 1:4], axis=-1, keepdims=True)
    rot_axes = np.where(
        imag_norms > 1e-8,
        V[:, 1:4] / np.maximum(imag_norms, 1e-8),
        np.array([[1.0, 0.0, 0.0]]),
    )

    # Symmetric left- and right-chiral spinor ensembles on S^3
    psi_L = V.copy()
    psi_R = V.copy()

    print("=== DiscreteWeyl 2.1: Non-Singular Cosmological Bounce & Parity Asymmetry ===")
    print(f"Vacuum Scale a_vac (`rho=0`) : {a_max_vac:.6f}")
    print(f"Conformal Bounce Floor       : {a_min_floor:.6f} (`v0 = 1/14 > 1/15`, singularity impossible)\n")
    print("Tick | Regime      | Scale a(t) | Curv Var sigma^2 | Weyl Brake | Chiral Parity Asym")
    print("-" * 86)

    min_a_observed = float("inf")
    max_parity_asym = 0.0

    for t in range(ticks + 1):
        bounce_profile = math.exp(-((t - 60.0) / 18.0) ** 2)
        rho_v = np.clip(0.96 * bounce_profile + anisotropy_seed * bounce_profile, 0.0, 1.0)

        r_v = 1.0 / np.sqrt(v0 + rho_v)
        a_t = float(np.mean(r_v))
        min_a_observed = min(min_a_observed, a_t)

        K_v = 2.0 * math.pi * (1.0 / 120.0 - rho_v / max(float(np.sum(rho_v)), 1e-8))
        sigma_sq = float(np.mean((K_v - np.mean(K_v)) ** 2))
        rho_K = (gamma_curv * sigma_sq) / (1.0 + gamma_curv * sigma_sq)
        weyl_brake = 1.0 / math.sqrt(v0 + rho_K)

        theta_L = alpha_imp * bounce_profile * (1.0 + 4.0 * rho_v)
        theta_R = alpha_imp * bounce_profile * (1.0 + 4.0 * rho_v) * (1.0 - 0.35 * bounce_profile)

        u_L = np.concatenate([np.cos(theta_L)[:, None], np.sin(theta_L)[:, None] * rot_axes], axis=-1)
        u_R = np.concatenate([np.cos(theta_R)[:, None], np.sin(theta_R)[:, None] * rot_axes], axis=-1)

        # Left action on psi_L vs right action on psi_R (both strictly on S^3)
        psi_L = quat_mul(u_L, psi_L)
        psi_R = quat_mul(psi_R, u_R)

        coh_L = float(np.mean(np.sum(psi_L * V, axis=-1)))
        coh_R = float(np.mean(np.sum(psi_R * V, axis=-1)))
        parity_asym = abs(coh_L - coh_R)
        max_parity_asym = max(max_parity_asym, parity_asym)

        if t in (0, 30, 45, 60, 75, 90, 120):
            regime = "Contracting" if t < 60 else ("BOUNCE PEAK" if t == 60 else "Expanding  ")
            print(
                f"{t:4d} | {regime} | {a_t:10.6f} | {sigma_sq:16.6e} | {weyl_brake:10.4f} | {parity_asym:18.6e}"
            )

    print(f"\nMinimum Scale Factor Reached : {min_a_observed:.6f} > Bounce Floor {a_min_floor:.6f}")
    print(f"Peak Chiral Parity Dipole    : {max_parity_asym:.6e} (frozen into post-bounce expansion)")


if __name__ == "__main__":
    run_cosmological_bounce_test(120)
