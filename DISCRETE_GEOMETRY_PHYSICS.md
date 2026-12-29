# Field Guide: Discrete Conformal Geometry & 4D Gauge-Gravity Simulation

**Relevant Files:**
* **Simulations:** [`python/singularity_pinch_test.py`](../python/singularity_pinch_test.py) | [`python/kepler_weyl_soliton_4d.py`](../python/kepler_weyl_soliton_4d.py)
* **Formal Proofs:** [`DiscreteWeyl/ConformalMetric.lean`](../DiscreteWeyl/ConformalMetric.lean) | [`DiscreteWeyl/SimplicialGauge.lean`](../DiscreteWeyl/SimplicialGauge.lean) | [`DiscreteWeyl/GaugeToMetric.lean`](../DiscreteWeyl/GaugeToMetric.lean) | [`DiscreteWeyl/Quaternion4D.lean`](../DiscreteWeyl/Quaternion4D.lean) | [`DiscreteWeyl/AdvectionSimplex.lean`](../DiscreteWeyl/AdvectionSimplex.lean) | [`DiscreteWeyl/SolitonScaling.lean`](../DiscreteWeyl/SolitonScaling.lean) | [`DiscreteWeyl/OrbitalInvariants.lean`](../DiscreteWeyl/OrbitalInvariants.lean)

---

## 1. The Problem Addressed

In adaptive triangulated meshes and discrete Regge/gauge simulations, sharp curvature or density gradients collapse local conformal factors ($r_v \to 0$). That blow-up in aspect ratio ($r_{\max}/r_{\min} \to \infty$) ill-conditions the discrete Laplace–Beltrami stiffness matrix, violates triangle inequalities ($a + b \le c$), and crashes numerical PDE/Regge solvers. Meanwhile, extending Levi-Civita parallel transport from $\mathbb{S}^2$ to 4D ($\mathbb{S}^3$) breaks 3D cross-product formulas.

---

## 2. How DiscreteWeyl 2.0 Solves It

1. **Unconditional Conformal Triangle & Conditioning Bounds ($v_0 > 1/15$):** Gauge holonomy frustration $\chi(W) = 1 - \frac{1}{2}\text{Re}(\text{Tr}(W))$ and surprise entropy $\varepsilon$ map via the **Participatory Render Law** ($\Delta = \alpha_{\text{imp}} R e^{-S}$) into EMA-smoothed vertex commit rates $\rho_v \in [0, 1]$, defining conformal vertex scales $r_v = (v_0 + \rho_v)^{-1/2}$ and discrete Weyl edge lengths $\ell_{uv} = \sqrt{r_u^2 + r_v^2 + r_u r_v}$. Choosing any $v_0 > 1/15$ guarantees $r_{\max}  1/15$)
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

---

## 4. Formally Verified Guarantees (Lean 4)

* `DiscreteWeyl.ConformalMetric.all_time_commit_rate_preserves_weyl_metric` & `DiscreteWeyl.GaugeToMetric.participatory_bridge_preserves_weyl_metric`: Proves strict Feng Luo triangle inequalities for all $\rho \in [0, 1]$ whenever $v_0 > 1/15$.
* `DiscreteWeyl.ConformalMetric.sphere_gauss_bonnet_4pi`: Proves discrete Yamabe curvature on topological spheres sums identically to $4\pi$.
* `DiscreteWeyl.SimplicialGauge.nonabelian_bianchi_3d_simplex`: Proves the 3D simplicial Bianchi identity for arbitrary non-Abelian groups $G$.
* `DiscreteWeyl.Quaternion4D.geodesicParallelTransport_tangent`, `geodesicParallelTransport_preserves_norm_sq`, & `hopf_bivector_norm_conserved`: Proves cross-product-free parallel transport orthogonality, energy conservation, and $SO(4)$ Hopf bivector invariance on $\mathbb{S}^{d-1}$.
* `DiscreteWeyl.AdvectionSimplex.advectStep_conserves_mass` & `advectStep_deep_well_trapping`: Proves exact mass conservation and $L^1$ deep-well trapping ($\le 2\varepsilon$).

---

## 5. Run Both Physics Benchmarks

```bash
python python/singularity_pinch_test.py
python python/kepler_weyl_soliton_4d.py
```

---

## 6. Explicit Boundaries (What This Is Not)

* **Riemannian / Spherical Signature Only:** All formal proofs and numerical simulations operate on closed Riemannian/spherical complexes ($\mathbb{S}^2$, $\mathbb{S}^3$, $\mathbb{S}^{d-1}$). Lorentzian spacetime signatures, continuum Einstein field equations, and quantum Born-rule measurement collapse are explicitly out of scope.
* **Semiclassical Wavepacket Centroids:** Soliton centroids evolve via Levi-Civita transport coupled to Yamabe/Regge curvature gradients rather than microscopic multi-particle Hilbert-space interference.
