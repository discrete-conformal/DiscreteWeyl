"""
4D S^3 600-Cell Quaternion-Weyl Binary Soliton & Regge Curvature Simulation
Coupled via DiscreteWeyl.CoherenceGate (L = alpha_imp * R * exp(-S)).
License: CC0 1.0 Universal (Public Domain)
"""

import itertools
import math
import numpy as np

def build_600_cell():
    """
    Constructs the 120-vertex, 720-edge, 600-tetrahedron 600-cell on S^3 (SU(2))
    using golden-ratio coordinates, and precomputes vectorized incidence tables.
    """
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

    dist = np.linalg.norm(V[:, None, :] - V[None, :, :], axis=-1)
    adj = np.abs(dist - inv_phi) < 1e-5
    edges = np.array([(i, j) for i in range(120) for j in range(i + 1, 120) if adj[i, j]], dtype=np.int32)
    edge_map = {(int(u), int(v)): idx for idx, (u, v) in enumerate(edges)}

    tets = []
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
                        tets.append((i, j, k, l))
    T = np.array(tets, dtype=np.int32)

    nbr_idx = np.zeros((120, 12), dtype=np.int32)
    dir_vecs = np.zeros((120, 12, 4), dtype=np.float64)
    for i in range(120):
        ns = np.where(adj[i])[0]
        nbr_idx[i] = ns
        diff = V[ns] - (V[ns] @ V[i])[:, None] * V[i]
        dir_vecs[i] = diff / np.linalg.norm(diff, axis=-1, keepdims=True)

    tet_edges = np.zeros((len(T), 6), dtype=np.int32)
    pair_defs = [(0, 1, 2, 3), (0, 2, 1, 3), (0, 3, 1, 2), (1, 2, 0, 3), (1, 3, 0, 2), (2, 3, 0, 1)]
    for ti, tet in enumerate(T):
        for ei, (a, b, _, _) in enumerate(pair_defs):
            u, v = int(tet[a]), int(tet[b])
            tet_edges[ti, ei] = edge_map[(min(u, v), max(u, v))]

    return V, edges, T, nbr_idx, dir_vecs, tet_edges, pair_defs

def parallel_transport_s3(v: np.ndarray, p_old: np.ndarray, p_new: np.ndarray) -> np.ndarray:
    """
    Cross-product-free Levi-Civita geodesic parallel transport on S^3 (DiscreteWeyl.Quaternion4D).
    Preserves exact L2 norm and tangency (<v_new, p_new> = 0).
    """
    denom = 1.0 + float(np.dot(p_old, p_new))
    if denom < 1e-12:
        v_proj = v - np.dot(v, p_new) * p_new
        return v_proj * (np.linalg.norm(v) / max(np.linalg.norm(v_proj), 1e-12))
    v_new = v - (np.dot(v, p_new) / denom) * (p_old + p_new)
    n_old, n_new = np.linalg.norm(v), np.linalg.norm(v_new)
    return v_new * (n_old / n_new) if n_new > 1e-12 else v_new

def su2_exp(omega_vec: np.ndarray) -> np.ndarray:
    """Maps su(2) 3-vector to 2x2 unitary matrix in SU(2)."""
    theta = np.linalg.norm(omega_vec, axis=-1, keepdims=True)
    half_t = 0.5 * theta
    c = np.cos(half_t)[..., 0]
    s = np.where(theta > 1e-12, np.sin(half_t) / np.maximum(theta, 1e-12), 0.5)[..., 0]
    ox, oy, oz = omega_vec[..., 0], omega_vec[..., 1], omega_vec[..., 2]
    U = np.zeros(omega_vec.shape[:-1] + (2, 2), dtype=np.complex128)
    U[..., 0, 0] = c - 1j * s * oz
    U[..., 0, 1] = -s * oy - 1j * s * ox
    U[..., 1, 0] = s * oy - 1j * s * ox
    U[..., 1, 1] = c + 1j * s * oz
    return U

def run_kepler_weyl_4d(ticks: int = 300):
    V, edges, T, nbr_idx, dir_vecs, tet_edges, pair_defs = build_600_cell()
    v0 = 0.25
    alpha_spec = 5.0
    beta_gauge = 1.5
    beta_surp = 0.85
    alpha_imp = 1.0 / 137.035999
    gamma_ema = 0.25
    g0_bend = 0.045
    eta = 1.0 + min(0.35, 0.25 * (4.0 ** (-2)))

    c_A = V[0].copy()
    c_B = V[15].copy()
    v_A = np.array([0.0, 0.32, 0.0, 0.22])
    v_A -= np.dot(v_A, c_A) * c_A
    v_A = 0.38 * v_A / np.linalg.norm(v_A)

    v_B = np.array([0.0, -0.22, 0.32, 0.0])
    v_B -= np.dot(v_B, c_B) * c_B
    v_B = 0.38 * v_B / np.linalg.norm(v_B)

    pkt_A = np.exp(-((np.arccos(np.clip(V @ c_A, -1.0, 1.0)) / 0.45) ** 2))
    pkt_A /= pkt_A.sum()
    pkt_B = np.exp(-((np.arccos(np.clip(V @ c_B, -1.0, 1.0)) / 0.45) ** 2))
    pkt_B /= pkt_B.sum()

    rho_v = np.zeros(len(V), dtype=np.float64)
    K_v_prev = np.zeros(len(V), dtype=np.float64)
    flat_deficit = 2.0 * math.pi - 5.0 * math.acos(1.0 / 3.0)

    print("=== 4D S^3 Quaternion-Weyl Binary Orbit + CoherenceGate (V=120, E=720, T=600) ===")
    print("Tick | Sep(rad) |   L_xy  |   L_zw  | ||L_biv|| | Mean R | Mean e^-S | r_max/r_min | 4D Regge Action")
    print("-" * 102)

    for tick in range(1, ticks + 1):
        u_edges, v_edges = edges[:, 0], edges[:, 1]
        edge_dens = 0.5 * ((pkt_A[u_edges] + pkt_B[u_edges]) + (pkt_A[v_edges] + pkt_B[v_edges]))
        edge_dir = V[v_edges] - V[u_edges]
        kam_twist = 2.2 * edge_dens + alpha_imp * np.log1p(edge_dens ** 2)
        omega_e = kam_twist[:, None] * edge_dir[:, 1:4]
        U_e = su2_exp(omega_e)

        U_01 = U_e[tet_edges[:, 0]]
        U_12 = U_e[tet_edges[:, 3]]
        U_02 = U_e[tet_edges[:, 1]]
        W_face = U_01 @ U_12 @ np.conj(np.swapaxes(U_02, -1, -2))
        chi_t = np.maximum(0.0, 1.0 - 0.5 * np.real(np.trace(W_face, axis1=-2, axis2=-1)))

        chi_v = np.zeros(len(V), dtype=np.float64)
        np.add.at(chi_v, T[:, 0], chi_t)
        chi_v /= np.maximum(1.0, np.bincount(T[:, 0], minlength=len(V)))

        vA_tan = v_A[None, :] - (V @ v_A)[:, None] * V
        vB_tan = v_B[None, :] - (V @ v_B)[:, None] * V
        norm_A = np.linalg.norm(vA_tan, axis=-1)
        norm_B = np.linalg.norm(vB_tan, axis=-1)
        denom_coh = norm_A * norm_B
        R_v = np.where(
            denom_coh > 1e-12,
            np.abs(np.sum(vA_tan * vB_tan, axis=-1)) / np.maximum(denom_coh, 1e-12),
            1.0,
        )
        R_v = np.clip(R_v, 0.0, 1.0)

        eps_surp = np.abs(K_v_prev)
        S_v = beta_gauge * chi_v + beta_surp * eps_surp
        exp_neg_S = np.exp(-S_v)

        delta_commit = (alpha_imp * R_v * exp_neg_S) / alpha_imp
        rho_v = (1.0 - gamma_ema) * rho_v + gamma_ema * delta_commit
        r_v = 1.0 / np.sqrt(v0 + rho_v)
        l_e = np.sqrt(r_v[u_edges] * r_v[v_edges])

        l_tet = l_e[tet_edges]
        dihedral = np.zeros_like(l_tet)
        mean_l = l_tet.mean(axis=-1)
        for ei in range(6):
            l_ab = l_tet[:, ei]
            dihedral[:, ei] = np.clip(
                math.acos(1.0 / 3.0) - 0.65 * ((l_ab - mean_l) / np.maximum(mean_l, 1e-8)),
                0.05,
                math.pi - 0.05,
            )

        K_e = np.full(len(edges), 2.0 * math.pi)
        np.subtract.at(K_e, tet_edges.ravel(), dihedral.ravel())
        delta_K = np.maximum(0.0, K_e - flat_deficit)
        regge_action = float(np.sum(l_e * K_e))

        K_v = np.zeros(len(V), dtype=np.float64)
        np.add.at(K_v, u_edges, delta_K)
        np.add.at(K_v, v_edges, delta_K)
        K_v_prev = K_v.copy()

        s_v = np.clip((1.0 / 6.0) + (5.0 / 6.0) * np.tanh(alpha_spec * K_v), 1.0 / 16.0, 0.95)

        def advect(pkt, vel):
            align = np.maximum(0.0, np.einsum("ijd,d->ij", dir_vecs, vel))
            w = align + 0.08
            w /= w.sum(axis=-1, keepdims=True)
            stay = s_v * pkt
            outflow = (1.0 - s_v) * pkt
            p_next = stay.copy()
            np.add.at(p_next, nbr_idx.ravel(), (outflow[:, None] * w).ravel())
            p_sharp = np.power(np.maximum(p_next, 1e-15), eta)
            return p_sharp / p_sharp.sum()

        pkt_A = advect(pkt_A, v_A)
        pkt_B = advect(pkt_B, v_B)

        c_A_new = (pkt_A[:, None] * V).sum(axis=0)
        c_A_new /= np.linalg.norm(c_A_new)
        c_B_new = (pkt_B[:, None] * V).sum(axis=0)
        c_B_new /= np.linalg.norm(c_B_new)

        v_A = parallel_transport_s3(v_A, c_A, c_A_new)
        v_B = parallel_transport_s3(v_B, c_B, c_B_new)
        c_A, c_B = c_A_new, c_B_new

        sep = math.acos(float(np.clip(np.dot(c_A, c_B), -1.0, 1.0)))
        s_bar = float(np.dot(pkt_A + pkt_B, s_v) * 0.5)
        eff_g = g0_bend * (1.0 - s_bar)

        dir_AB = c_B - np.dot(c_B, c_A) * c_A
        dir_AB /= max(np.linalg.norm(dir_AB), 1e-12)
        dir_BA = c_A - np.dot(c_A, c_B) * c_B
        dir_BA /= max(np.linalg.norm(dir_BA), 1e-12)

        v_A = v_A + eff_g * dir_AB
        v_A -= np.dot(v_A, c_A) * c_A
        v_A = 0.38 * v_A / np.linalg.norm(v_A)

        v_B = v_B + eff_g * dir_BA
        v_B -= np.dot(v_B, c_B) * c_B
        v_B = 0.38 * v_B / np.linalg.norm(v_B)

        if tick == 1 or tick % 30 == 0:
            L_xy = float(
                (c_A[0] * v_A[1] - c_A[1] * v_A[0]) + (c_B[0] * v_B[1] - c_B[1] * v_B[0])
            )
            L_zw = float(
                (c_A[2] * v_A[3] - c_A[3] * v_A[2]) + (c_B[2] * v_B[3] - c_B[3] * v_B[2])
            )
            L_biv = math.hypot(L_xy, L_zw)
            r_ratio = float(r_v.max() / r_v.min())
            print(
                f"{tick:4d} | {sep:8.4f} | {L_xy:+7.4f} | {L_zw:+7.4f} | "
                f"{L_biv:9.4f} | {R_v.mean():6.4f} | {exp_neg_S.mean():9.4f} | {r_ratio:7.4f}<4 | {regge_action:15.4f}"
            )

if __name__ == "__main__":

    run_kepler_weyl_4d(300)
