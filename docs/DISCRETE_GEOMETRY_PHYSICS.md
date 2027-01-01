# Field Guide: Discrete Conformal Geometry & 4D Gauge-Gravity Simulation

**Relevant Files:**
* **Core Simulations:** [`python/singularity_pinch_test.py`](../python/singularity_pinch_test.py) | [`python/kepler_weyl_soliton_4d.py`](../python/kepler_weyl_soliton_4d.py)
* **Spacetime, Impedance & Interference Sims:** [`python/test_ringdown_echoes.py`](../python/test_ringdown_echoes.py) | [`python/vacuum_dispersion_600cell.py`](../python/vacuum_dispersion_600cell.py) | [`python/cosmological_bounce_600cell.py`](../python/cosmological_bounce_600cell.py) | [`python/spinor_interference_600cell.py`](../python/spinor_interference_600cell.py)
* **Core Formal Proofs:** [`DiscreteWeyl/ConformalMetric.lean`](../DiscreteWeyl/ConformalMetric.lean) | [`DiscreteWeyl/SimplicialGauge.lean`](../DiscreteWeyl/SimplicialGauge.lean) | [`DiscreteWeyl/GaugeToMetric.lean`](../DiscreteWeyl/GaugeToMetric.lean) | [`DiscreteWeyl/Quaternion4D.lean`](../DiscreteWeyl/Quaternion4D.lean) | [`DiscreteWeyl/AdvectionSimplex.lean`](../DiscreteWeyl/AdvectionSimplex.lean) | [`DiscreteWeyl/SolitonScaling.lean`](../DiscreteWeyl/SolitonScaling.lean) | [`DiscreteWeyl/OrbitalInvariants.lean`](../DiscreteWeyl/OrbitalInvariants.lean)
* **Extension Formal Proofs:** [`DiscreteWeyl/LorentzSpinorUnfolding.lean`](../DiscreteWeyl/LorentzSpinorUnfolding.lean) | [`DiscreteWeyl/ImpedanceAndPredictions.lean`](../DiscreteWeyl/ImpedanceAndPredictions.lean) | [`DiscreteWeyl/ContinuumConvergence.lean`](../DiscreteWeyl/ContinuumConvergence.lean) | [`DiscreteWeyl/SpacetimeExtension.lean`](../DiscreteWeyl/SpacetimeExtension.lean)

---

## 1. The Problem Addressed

In adaptive triangulated meshes and discrete Regge/gauge simulations, sharp curvature or density gradients collapse local conformal factors ($r_v \to 0$). That blow-up in aspect ratio ($r_{\max}/r_{\min} \to \infty$) ill-conditions the discrete Laplace–Beltrami stiffness matrix, violates triangle inequalities ($a + b \le c$), and crashes numerical PDE/Regge solvers. Meanwhile, extending Levi-Civita parallel transport from $\mathbb{S}^2$ to 4D ($\mathbb{S}^3$) breaks 3D cross-product formulas.

---

## 2. How DiscreteWeyl Solves It

1. **Unconditional Conformal Triangle & Conditioning Bounds ($v_0 > 1/15$):** Gauge holonomy frustration $\chi(W) = 1 - \frac{1}{2}\text{Re}(\text{Tr}(W))$ and surprise entropy $\varepsilon$ map via the **Participatory Render Law** ($\Delta = \alpha_{\text{imp}} R e^{-S}$) into EMA-smoothed vertex commit rates $\rho_v \in [0, 1]$, defining conformal vertex scales $r_v = (v_0 + \rho_v)^{-1/2}$ and discrete Weyl edge lengths $\ell_{uv} = \sqrt{r_u^2 + r_v^2 + r_u r_v}$. Choosing any $v_0 > 1/15$ guarantees $r_{\max} < 4 r_{\min}$ across all time, preserving strict triangle inequalities and discrete Gauss–Bonnet curvature ($\sum K_v = 4\pi$).
2. **Cross-Product-Free Transport on $\mathbb{S}^3 \cong SU(2)$ (`Quaternion4D.lean`):** Replaces 3D cross products with dimension-agnostic inner-product projection ($v_\perp = v - \langle v, x \rangle x$) and Hamilton quaternion geodesics, conserving tangent norms and $SO(4)$ Hopf bivector invariants across the 120-vertex, 720-edge 600-cell.
3. **Unfolded Lorentzian Boosts, Finite Horizon Redshift ($z < 3$), & Continuum Limit (`SpacetimeExtension.lean`):**
   * Unfolding conformal scale ratios $\eta = \log(r_1/r_2)$ into $SL(2,\mathbb{C})$ boosts caps rapidity strictly inside $\|\eta\| < \log 4$ while $2I \subset \mathbb{S}^3$ decagonal cycles exhibit $4\pi$ fermionic spinor monodromy ($g^5 = -1, g^{10} = +1$).
   * Capping core redshift at $0 < z < 3$ (`ImpedanceAndPredictions.lean`) replaces infinite event-horizon trapping with reflective ringdown boundaries and non-singular bounce floors ($a_{\min} > (v_0 + 1)^{-1/2}$).
   * Uniform quasi-conformality ($v_0 > 1/15$) coupled with UV-capped soliton scaling ($\eta_l \le 1 + \varepsilon_{\text{uv}}$) yields explicit $O(N_l^{-1/2})$ Cheeger–Müller–Schrader convergence to the continuum 4D Einstein–Hilbert action (`ContinuumConvergence.lean`).

---

## 3. Verified Simulations & Benchmarks

### Benchmark 1: The Singularity Pinch Test ($v_0 = 0$ vs. $v_0 = 1/14 > 1/15$)
Simulates an icosahedral triangulated sphere ($V=12, E=30, F=20, \chi=2$) subjected to an adversarial $SU(2)$ Wilson frustration lockout ($\chi_0 \to 2.0$) at Vertex 0 (`python/singularity_pinch_test.py`):
* **Unregularized ($v_0 = 0$):** Vertex scale $r_0 \to 0$, driving $r_{\max}/r_{\min}$ to `128,843.85` by Step 80 and ill-conditioning the discrete Laplacian by $> 10^{10}$.
* **DiscreteWeyl ($v_0 = 1/14 > 1/15$):** Ratio $r_{\max}/r_{\min}$ saturates cleanly at `3.5711 < 4` (below $\sqrt{15} \approx 3.8730$), keeping all triangles uniformly quasi-conformal and Gauss–Bonnet total curvature $\sum K_v = 4\pi$ exact to `~1e-14`.

| Step | Unreg $r_{\max}/r_{\min}$ ($v_0=0$) | Unreg GB Error | DiscreteWeyl $r_{\max}/r_{\min}$ ($v_0=1/14$) | DiscreteWeyl GB Error |
| :---: | :---: | :---: | :---: | :---: |
| **1** | `1.25` | `8.88e-15` | `1.2125` (bounded) | `1.42e-14` |
| **10** | `5.40` | `8.88e-15` | `2.9925` (bounded) | `1.07e-14` |
| **20** | `22.99` | `1.42e-14` | `3.5300` (bounded) | `1.07e-14` |
| **40** | `408.59` | `7.11e-15` | `3.5709` (bounded) | `1.07e-14` |
| **80** | `128,843.85` | `7.11e-15` | **`3.5711`** (bounded) | **`1.07e-14`** |

### Benchmark 2: 4D $\mathbb{S}^3$ Quaternion-Weyl Binary Orbit (`python/kepler_weyl_soliton_4d.py`)
Simulates two coupled wavepackets on the 120-vertex, 720-edge $\mathbb{S}^3$ 600-cell over 300 ticks. Across full orbital cycles (`Sep` oscillating between `1.76 rad` and `0.27 rad`), $r_{\max}/r_{\min}$ remains bounded in `[1.40, 2.19] < 4` while $SO(4)$ angular momentum precesses smoothly between $L_{xy}$ and $L_{zw}$ with bounded bivector norm $\|L_{\text{biv}}\|$:

| Tick | Sep (rad) | $L_{xy}$ | $L_{zw}$ | $\|L_{\text{biv}}\|$ | $r_{\max}/r_{\min}$ | 4D Regge Action |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **1** | `1.1113` | `-0.2149` | `+0.1566` | `0.2659` | `1.3968` (bounded) | `153.0207` |
| **90** | `1.0884` | `-0.3491` | `+0.0908` | `0.3607` | `2.1501` (bounded) | `191.6848` |
| **180** | `1.1134` | `-0.3945` | `+0.0146` | `0.3947` | `2.1818` (bounded) | `219.2847` |
| **300** | `0.2716` | `-0.3142` | `-0.0497` | `0.3181` | `2.1733` (bounded) | `184.0602` |

### Benchmark 3: Reflective Ringdown Echoes, Anisotropic Dispersion & Non-Singular Bounce
* **Horizon Redshift Cap & Ringdown Echoes (`python/test_ringdown_echoes.py`):** Contrasts the GR horizon limit (`v0 = 1e-6`, `1 + z = 1000.0`, absorbing core) against DiscreteWeyl (`v0 = 1/14`, `1 + z = 3.8730 < 4`, core reflection `R = 0.5896`), emitting delayed post-merger echoes (`t >= 90`).
* **600-Cell Voronoi Vacuum Dispersion (`python/vacuum_dispersion_600cell.py`):** Evaluates $n(r^2) = 1 + \alpha_{\text{imp}} \log(1 + r^2)$ modulated by $H_4 / 2I$ Voronoi concentration across the 120 vertices vs. 600 tetrahedral cell centers (`9.50%` directional contrast).
* **Non-Singular Bounce & Coherent Spinor Lift (`python/cosmological_bounce_600cell.py`, `python/spinor_interference_600cell.py`):** Demonstrates bounce avoidance at `a_min = 0.987561 > 0.966092` with a frozen chiral parity dipole (`1.61e-1`), alongside constructive/destructive interference (`visibility = 1.0000`) when lifting simplex weights to $\Psi_i = \sqrt{p_i}\,q_i$.

---

## 4. Formally Verified Guarantees (Lean 4)

* `DiscreteWeyl.ConformalMetric.all_time_commit_rate_preserves_weyl_metric` & `sphere_gauss_bonnet_4pi`: Proves strict Feng Luo triangle inequalities ($r_{\max}/r_{\min} < 4$) for all $\rho \in [0, 1]$ whenever $v_0 > 1/15$ and discrete Gauss–Bonnet conservation ($\sum K_v = 4\pi$).
* `DiscreteWeyl.SimplicialGauge.nonabelian_bianchi_3d_simplex`: Proves the 3D simplicial Bianchi identity for arbitrary non-Abelian groups $G$.
* `DiscreteWeyl.Quaternion4D.geodesicParallelTransport_tangent`, `geodesicParallelTransport_preserves_norm_sq`, & `hopf_bivector_norm_conserved`: Proves cross-product-free parallel transport orthogonality, energy conservation, and $SO(4)$ Hopf bivector invariance on $\mathbb{S}^{d-1}$.
* `DiscreteWeyl.AdvectionSimplex.advectStep_conserves_mass` & `advectStep_deep_well_trapping`: Proves exact mass conservation and $L^1$ deep-well trapping ($\le 2\varepsilon$).
* `DiscreteWeyl.LorentzSpinorUnfolding.lorentzBoost_preserves_interval`, `conformalRapidity_lightcone_bound`, & `spinor_4pi_identity`: Proves Minkowski interval invariance, subluminal rapidity ($\|\eta\| < \log 4$), and $4\pi$ spinor double-cover periodicity ($g^5 = -1, g^{10} = +1$).
* `DiscreteWeyl.ImpedanceAndPredictions.refractiveIndex_sublinear_bound` & `horizon_redshift_strictly_bounded`: Proves sub-linear dispersion ($1 \le n(r^2) \le 1 + \alpha r^2$) and finite horizon redshift ($0 < z < 3$).
* `DiscreteWeyl.ContinuumConvergence.regge_converges_to_einstein_hilbert_O_inv_sqrt_N`: Proves explicit $O(N_l^{-1/2})$ convergence of refined 600-cell Regge actions to the continuum 4D Einstein–Hilbert action.

---

## 5. Run the Physics & Geometry Simulations

```bash
python python/singularity_pinch_test.py
python python/kepler_weyl_soliton_4d.py
python python/test_ringdown_echoes.py
python python/vacuum_dispersion_600cell.py
python python/cosmological_bounce_600cell.py
python python/spinor_interference_600cell.py
```

---

## 6. Explicit Boundaries (What This Is Not)

* **Structural Scaling Bounds vs. Full Continuum Triangulation Proofs:** `ContinuumConvergence.lean` proves $O(N_l^{-1/2})$ convergence given any discrete Regge sequence satisfying the Cheeger–Müller–Schrader curvature error bound; it does not re-prove smooth Riemannian manifold triangulation theory from scratch in Mathlib.
* **Single-Particle / Semiclassical Wavepacket Regime:** The spinor amplitude lift ($\Psi_i = \sqrt{p_i}\,q_i$) and centroid transport capture single-wavepacket $SU(2)$ interference and curvature gradients rather than multi-particle second-quantized Fock spaces.
