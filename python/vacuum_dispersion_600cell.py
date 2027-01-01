"""
DiscreteWeyl 2.1: Anisotropic 600-Cell Vacuum Dispersion Test
=============================================================
Tests Prediction 2 from `DiscreteWeyl.ImpedanceAndPredictions`:
  - Computes the exact 120 vertices and 600 tetrahedral cell centers of the 600-cell on S^3.
  - Evaluates the logarithmic refractive profile `n(r^2) = 1 + alpha_imp * log(1 + r^2)`
    modulated by local 2I Voronoi alignment across 1,000 random propagation directions.
  - Compares arrival-time delays between 2I vertex-aligned rays and interstitial
    tetrahedral cell-center rays across energy scales (`r^2 = 1e-4` to `r^2 = 1600`).
"""

import itertools
import math
import numpy as np


def build_600_cell_vertices_and_cells() -> tuple[np.ndarray, np.ndarray]:
    """Returns the 120 vertices and 600 normalized tetrahedral centroids of the 600-cell."""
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
    assert V.shape == (120, 4)

    dist = np.linalg.norm(V[:, None, :] - V[None, :, :], axis=-1)
    adj = np.abs(dist - inv_phi) < 1e-5

    cell_centers = []
    for i in range(120):
        nbrs = [int(j) for j in np.where(adj[i])[0] if j > i]
        for idx_j, j in enumerate(nbrs):
            for idx_k in range(idx_j + 1, len(nbrs)):
                k = nbrs[idx_k]
                if not adj[j, k]:
                    continue
                for idx_l in range(idx_k + 1, len(nbrs)):
                    l = nbrs[idx_l]
                    if adj[j, l] and adj[k, l]:
                        c = V[i] + V[j] + V[k] + V[l]
                        cell_centers.append(c / np.linalg.norm(c))

    C = np.array(cell_centers, dtype=np.float64)
    assert C.shape == (600, 4)
    return V, C


def voronoi_geometric_weight(dirs: np.ndarray, V: np.ndarray, tau: float = 8.0) -> np.ndarray:
    """
    Computes the 2I-invariant Voronoi concentration factor Phi_2I(u) = sum_i p_i(u)^2
    (inverse participation ratio on the 600-cell simplex Delta^119).
    """
    logits = tau * (dirs @ V.T)
    logits -= np.max(logits, axis=-1, keepdims=True)
    p = np.exp(logits)
    p /= np.sum(p, axis=-1, keepdims=True)
    return np.sum(p ** 2, axis=-1)


def run_vacuum_dispersion_test() -> None:
    V, C = build_600_cell_vertices_and_cells()
    alpha_imp = 1.0 / 137.035999
    rng = np.random.default_rng(42)

    iso_dirs = rng.standard_normal((1000, 4))
    iso_dirs /= np.linalg.norm(iso_dirs, axis=-1, keepdims=True)

    ipr_iso = voronoi_geometric_weight(iso_dirs, V, tau=8.0)
    mean_ipr = float(np.mean(ipr_iso))

    phi_vertex = float(np.mean(voronoi_geometric_weight(V, V, tau=8.0))) / mean_ipr
    phi_cell = float(np.mean(voronoi_geometric_weight(C, V, tau=8.0))) / mean_ipr
    anisotropy_contrast = (phi_vertex - phi_cell) / ((phi_vertex + phi_cell) * 0.5)

    print("=== DiscreteWeyl 2.1: Anisotropic 600-Cell Vacuum Dispersion ===")
    print("600-Cell Geometry           : 120 Vertices (2I) | 600 Tetrahedral Cell Centers")
    print(f"Vertex Voronoi Factor Phi_V : {phi_vertex:.6f} (maximal 2I alignment)")
    print(f"Cell-Center Factor Phi_C    : {phi_cell:.6f} (interstitial void alignment)")
    print(f"H4 Directional Contrast     : {100.0 * anisotropy_contrast:.2f}% peak-to-valley anisotropy\n")

    print("Energy Scale (r^2) | Isotropic n(r^2) | Vertex Delay dt/t0 | Cell Delay dt/t0 | Anisotropic Split |dt_V - dt_C|/t0")
    print("-" * 108)
    for label, r_sq in [
        ("Low (1e-4)", 1e-4),
        ("Unit (1.0)", 1.0),
        ("+4x Burst (16.0)", 16.0),
        ("+40x Burst (1600.0)", 1600.0),
    ]:
        log_term = alpha_imp * math.log1p(r_sq)
        n_iso = 1.0 + log_term
        dt_vert = log_term * phi_vertex
        dt_cell = log_term * phi_cell
        split = abs(dt_vert - dt_cell)
        print(
            f"{label:18s} | {n_iso:16.8f} | {dt_vert:18.6e} | {dt_cell:16.6e} | {split:26.6e}"
        )


if __name__ == "__main__":
    run_vacuum_dispersion_test()
