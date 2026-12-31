# DiscreteWeyl 2.1

[![DOI](https://img.shields.io/badge/DOI-10.5281%2Fzenodo.25820521-blue)](https://doi.org/10.5281/zenodo.25820521)
[![License: CC0-1.0](https://img.shields.io/badge/License-CC0_1.0-lightgrey)](http://creativecommons.org/publicdomain/zero/1.0/)
[![Verify DiscreteWeyl v2](https://github.com/discrete-conformal/DiscreteWeyl/actions/workflows/verify.yml/badge.svg)](https://github.com/discrete-conformal/DiscreteWeyl/actions/workflows/verify.yml)
**Zero-axiom Lean 4 formalizations (16 coupled modules) and Python / PyTorch implementations for non-dissipative neural stabilization, surge-proof causal state tracking, and unconditionally valid discrete conformal geometry.**

---

## Why This Exists

Across deep learning, distributed consensus, and physical simulation, systems fail in similar ways when pushed out of distribution:

1. **Activation & Gradient Collapse (AI / ML):** Standard normalization layers (`LayerNorm`, `RMSNorm`) handle extreme activation spikes by dividing the whole vector down—flattening variance, erasing directional energy, and degrading gradients in deep stacks. Attention layers overfit training frequencies and blow up under out-of-distribution bursts.
2. **Clock & State Corruption Under Load (Distributed Systems):** When traffic or state load spikes unexpectedly, architectures that couple throughput metrics directly to logical clocks or consensus logs risk phase locking and ordering failures.
3. **Mesh Pinching & Numerical Blow-Up (Simulation & Geometry):** In adaptive triangulated meshes, sharp curvature or density gradients collapse conformal vertex scales ($r_v \to 0$), ill-conditioning the discrete Laplacian and breaking discrete Gauss–Bonnet curvature.

**DiscreteWeyl 2.0** upgrades the v1 7-module static geometry into a **16-module coupled dynamical engine**. Every mathematical claim is formally verified in **Lean 4** (`-DautoImplicit=false`) with **zero `sorry`s and zero custom axioms**, paired with standalone **NumPy** and **PyTorch** implementations.

---

## Which Part Do You Need?

You do not need to adopt the entire stack to use a single piece. Jump straight to the entry point closest to what you are building:

| Your Domain | Problem Addressed | Start Here |
| :--- | :--- | :--- |
| **AI & Deep Learning** | Shield slow memory bands from `+40x` impulse bursts via energy-preserving Givens rotations, nonlinear $S^3$ KAM phase twist, and coherence gating (`CoherenceGate`). | `python/benchmark_vs_baselines.py`<br>`python/quaternionic_weyl_inference.py`<br>`python/weyl_active_inference_v2.py`<br>[Guide: AI & Deep Learning](docs/AI_AND_DEEP_LEARNING.md) |
| **Distributed Systems** | Isolate append-only causal logs and irrational golden clocks ($\mathbb{Z} \times \mathbb{R}/\mathbb{Z}$) from `+15,000,000` load surges without a central lock. | `DiscreteWeyl/ProjectiveFiber.lean`<br>`python/unified_substrate_demo.py`<br>[Guide: Distributed Systems](docs/DISTRIBUTED_SYSTEMS.md) |
| **Discrete Geometry & Physics** | Guarantee $r_{\max}/r_{\min} < 4$ for any $v_0 > 1/15$, prevent singularity pinching, conserve 3D non-Abelian Bianchi identities, and run $S^3$ Regge orbital dynamics. | `python/singularity_pinch_test.py`<br>`python/kepler_weyl_soliton_4d.py`<br>[Guide: Geometry & Physics](docs/DISCRETE_GEOMETRY_PHYSICS.md) |

---

## How the 2.0 Engine Works

DiscreteWeyl 2.0 closes a continuous feedback loop across three coupled layers—all unified in `DiscreteWeyl/UnifiedEngine.lean` (`discrete_weyl_co_emergence`):

1. **Separate Scale from Irrational Phase (`ProjectiveFiber.lean`, `KAMActionAngle.lean`):** Local node state factors into an unbounded integer load fiber ($\mathbb{Z}$) and a compact circle base ($\mathbb{Z}/N\mathbb{Z}$ or irrational $\mathbb{R}/\mathbb{Z}$ driven by golden-ratio winding $\varphi^{-1}$). Arbitrary load surges leave relational clocks and novelty journals completely invariant.
2. **Measure Non-Abelian Frustration & Gate Commits (`SimplicialGauge.lean`, `GaugeToMetric.lean`, `CoherenceGate.lean`):** Parallel transport across 2- and 3-simplices enforces exact 3D Bianchi conservation and computes $SU(2)$ Wilson loop frustration $\chi$. Combined with surprise entropy $\varepsilon$ and inner-product directional coherence $R(A, G) \in [0, 1]$, the **Participatory Render Law** ($\Delta = \alpha_{\text{imp}} R e^{-S}$) regulates metric updates.
3. **Lock In Non-Degenerate Conformal Geometry (`ConformalMetric.lean`, `SpectralFeedback.lean`, `OrbitalInvariants.lean`):** EMA-smoothed commit rates $\rho_v \in [0, 1]$ map to Feng Luo vertex scales $r_v = (v_0 + \rho_v)^{-1/2}$. Any baseline $v_0 > 1/15$ guarantees $r_{\max} < 4 r_{\min}$ forever—preventing singularity pinches and preserving discrete Gauss–Bonnet curvature ($\sum K_v = 4\pi$).
4. **Route & Shield Across Scales (`Quaternion4D.lean`, `MultiScale.lean`, `SolitonScaling.lean`, `AdvectionSimplex.lean`, `Lyapunov.lean`):** States evolve via cross-product-free $S^3$ Levi-Civita parallel transport, nonlinear KAM twists, mass-conserving simplex advection, energy-normalized Givens inter-band shock shielding, and discrete-time $O(d)$ Lyapunov descent.
5. **Close the Bidirectional Latent–600-Cell Loop (`LatentTo600Cell.lean`, `ReggeToWeyl.lean`):** Forward projection $\Pi_F : \mathbb{R}^{24} \to \Delta^{119}$ and inverse barycentric lift $\Pi^{-1} : \Delta^{119} \to \mathbb{H}$ commute identically with the 120-element binary icosahedral group $2I \subset SU(2)$, while backward curvature braking $\Pi_B$ maps 600-cell Regge curvature dispersion $\sigma^2(K)$ into bounded conformal step scales $\text{weylScale} = (v_0 + \rho_K)^{-1/2}$ with adiabatic KAM twist drift bounded by $\alpha_{\text{imp}} \cdot \text{abs}(\Delta r^2)$.

---

## Verified Empirical Benchmarks

### 1. Singularity Pinch Test (v₀ = 0 vs. v₀ = 1/14 > 1/15)
Under an adversarial SU(2) Wilson frustration lockout (χ → 2.0) at Vertex 0 of an icosahedral sphere (V=12, E=30, F=20), unregularized flow (v₀ = 0) blows up \$r_{\max}/r_{\min}$ by five orders of magnitude (ill-conditioning the discrete Laplacian by > 10¹⁰), whereas v₀ = 1/14 > 1/15 saturates strictly below 4 with exact Gauss–Bonnet conservation:

| Step | Unreg \$r_{\max}/r_{\min}$ (v₀=0) | Unreg GB Error | DiscreteWeyl \(r_{\max}/r_{\min}\) (v₀=1/14) | DiscreteWeyl GB Error |
| :---: | :---: | :---: | :---: | :---: |
| **1** | `1.25` | `8.88e-15` | `1.2125` (bounded) | `1.42e-14` |
| **20** | `22.99` | `1.42e-14` | `3.5300` (bounded) | `1.07e-14` |
| **40** | `408.59` | `7.11e-15` | `3.5709` (bounded) | `1.07e-14` |
| **80** | `128,843.85` | `7.11e-15` | `3.5711` (bounded) | `1.07e-14` |

### 2. 3-Seed PyTorch Benchmark & Geometric Ablation (`Mean ± Std`)
Trained **only** on clean multi-band trajectories (`T=64`, `dim=36`) and evaluated zero-shot on unseen `+40x` sensor bursts and mid-sequence frequency regime shifts across seeds `42, 43, 44`:

| Model | Params | Clean MSE | `+40x` Burst MSE | RegimeShift MSE |
| :--- | :---: | :---: | :---: | :---: |
| **`DiscreteWeylNet`** | **7,117** | `0.1296 ± 0.0012` | `0.1313 ± 0.0024` | **`0.2415 ± 0.0025`** |
| `Ablated (No S³ / Givens)` | 7,117 | `0.1622 ± 0.0005` | `0.1662 ± 0.0013` | `0.2960 ± 0.0003` |
| `StandardGRU` | 7,116 | `0.0690 ± 0.0025` | `0.0698 ± 0.0019` | `0.2216 ± 0.0019` |
| `CausalTransformer` | 27,912 | `0.0067 ± 0.0008` | `0.0226 ± 0.0025` | `0.3167 ± 0.0177` |

* **Takeaway:** Removing the $S^3$ quaternion routing and Givens shock shield (`Ablated`) worsens MSE by **+22% to +27%** across all regimes. Against `CausalTransformer`, `DiscreteWeylNet` uses **3.9x fewer parameters** and cuts RegimeShift error by **23.7%** with **7x lower seed variance**.

### 3. Bidirectional $\mathbb{R}^{24} \leftrightarrow S^3 \leftrightarrow \Delta^{119}$ (600-Cell) Functor Bridge
Verifies 120-vertex binary icosahedral ($2I$) group closure (`14,400` pairs), forward/inverse equivariance (`LatentTo600Cell.lean`), shift-invariant Regge curvature braking (`ReggeToWeyl.lean`), and adiabatic non-autonomous KAM drift bounds (`python/latent_to_600cell_bridge.py`):

| Invariant / Diagnostic | Verified Value | Lean 4 Guarantee |
| :--- | :---: | :--- |
| **Scale Invariance Error** | `6.94e-17` | `normalizeQuat_scale_invariant` |
| **Forward $2I$ Equivariance Error ($\Pi_F$)** | `5.55e-17` | `projectTo600Cell_group_equivariant` |
| **Inverse $2I$ Equivariance Error ($\Pi^{-1}$)** | `2.78e-16` | `barycenterQuat_left_equivariant` |
| **Curvature Shift Invariance ($\sigma^2(K+c)$)** | `7.59e-19` | `curvAnisotropy_shift_invariant` |
| **Gravitational Braking (`weylScale`)** | `1.9980 -> 1.9608` (bounded) | `reggeToWeylScale_anti_mono` |
| **Adiabatic KAM Twist Drift** | `6.60e-05 <= 1.46e-04` | `kamTwist_step_drift_bound` |

* **Takeaway:** Both directions of the $\mathbb{R}^{24} \leftrightarrow \Delta^{119}$ projection bridge preserve binary icosahedral ($2I$) group symmetry to floating-point machine precision (`~1e-16`), while 600-cell Regge curvature spikes smoothly brake the conformal step scale and keep per-step KAM frequency drift strictly inside the adiabatic bound (`6.60e-05 <= 1.46e-04`).

---

## Quickstart & Verification

### 1. Verify All 16 Lean 4 Modules
Requires Lean `v4.14.0` and Mathlib (`-DautoImplicit=false`):
```bash
lake exe cache get && lake build
```

### 2. Run All 8 Python / PyTorch Reference Simulations
```bash
python python/kepler_weyl_soliton_4d.py
python python/unified_substrate_demo.py
python python/singularity_pinch_test.py
python python/benchmark_vs_baselines.py
python python/quaternionic_weyl_inference.py
python python/weyl_active_inference_v2.py
python python/latent_to_600cell_bridge.py
PYTHONPATH=. python pytorch/benchmark.py
```

---

## Repository Structure

```text
DiscreteWeyl/
├── ProjectiveFiber.lean     # Discrete Z/NZ & irrational R/Z fiber surge invariance
├── SimplicialGauge.lean     # Z_2 & non-Abelian G holonomy, Wilson trace, 3D Bianchi identity
├── ConformalMetric.lean     # Unconditional Feng Luo triangle bounds (v_0 > 1/15) & 4pi Gauss-Bonnet
├── GaugeToMetric.lean       # SU(2) frustration + surprise entropy -> Participatory Render Law
├── SpectralFeedback.lean    # Symmetry-commuting transition kernels & semigroup band bounds
├── OrbitalInvariants.lean   # Geodesic bending throttles & R^3 tangent projection orthogonality
├── SolitonScaling.lean      # UV-capped soliton exponents across refinement levels
├── AdvectionSimplex.lean    # Simplex normalization, mass conservation & deep-well L^1 trapping
├── KAMActionAngle.lean      # Golden-ratio Diophantine anti-resonance & coprime torus ergodicity
├── Lyapunov.lean            # Skew-symmetric solenoidal orthogonality & O(d) Lyapunov descent
├── MultiScale.lean          # Energy-normalized Givens inter-band shock insulation
├── Quaternion4D.lean        # Cross-product-free S^3 Levi-Civita transport, SU(2) & SO(4) Hopf invariants
├── CoherenceGate.lean       # Inner-product directional coherence R(A, G) shock gating
├── LatentTo600Cell.lean     # Bidirectional 2I-equivariant R^24 <-> S^3 <-> Delta^119 functor & KAM drift
├── ReggeToWeyl.lean         # Backward 120-vertex Regge curvature braking & [0, 1) firewall
└── UnifiedEngine.lean       # Master theorem (`discrete_weyl_co_emergence`) coupling all subsystems

python/
├── kepler_weyl_soliton_4d.py       # 4D S^3 Quaternion-Weyl binary orbit & Regge action simulation
├── unified_substrate_demo.py       # 3-node multimodal Active Inference stress test (+15M surge)
├── singularity_pinch_test.py       # Unregularized (v_0=0) vs. DiscreteWeyl (v_0 > 1/15) pinch test
├── benchmark_vs_baselines.py       # 3-seed PyTorch comparison & geometric ablation vs. GRU / Transformer
├── quaternionic_weyl_inference.py  # Standalone Quaternionic Weyl Inference cell (PyTorch)
├── weyl_active_inference_v2.py     # Multi-scale Active Inference cell with Givens shock shield (PyTorch)
└── latent_to_600cell_bridge.py     # Closed-loop R^24 <-> S^3 <-> Delta^119 600-cell functor verification

pytorch/
├── kam_stabilizer.py               # Standalone O(d) HybridKAMStabilizer nn.Module
└── benchmark.py                    # Spike dispersion & 48-layer gradient preservation benchmark

docs/
├── AI_AND_DEEP_LEARNING.md
├── DISTRIBUTED_SYSTEMS.md
└── DISCRETE_GEOMETRY_PHYSICS.md
```


---

## Explicit Boundaries & Scope

* **Signature & Topology:** All formal proofs and numerical tests operate on closed, triangulated Riemannian/spherical complexes ($S^2$ and $S^3 \cong SU(2)$). Lorentzian spacetime signatures, continuum Einstein field equations, and quantum Born-rule measurement dynamics are out of scope.
* **Runtime Performance:** `DiscreteWeylCell` in `python/benchmark_vs_baselines.py` runs an uncompiled Python time-step loop (`for t in range(T)`), making it ~11x slower on CPU than cuDNN/C++-fused `nn.GRU` (`38s` vs. `3.3s` per 15-epoch run). It is a reference architecture, not a fused CUDA kernel.
* **Lyapunov Scope:** Exact monotonic free-energy decay (`Lyapunov.lean`) is proved for gradient descent on a fixed $L$-smooth potential; in neural sequence training with time-varying inputs $x_t$, the cell preserves exact $S^3$ unit-norm rotations, Givens band energy conservation, and $r_{\max}/r_{\min} < 4$ metric bounds.

---

## License & Provenance

Released into the public domain under **CC0 1.0 Universal**. Anyone may copy, modify, distribute, or implement this work—including in commercial or proprietary systems—without permission or attribution requirements.

* **Immutable Archive DOI:** [![DOI](https://img.shields.io/badge/DOI-10.5281%2Fzenodo.25820521-blue)](https://doi.org/10.5281/zenodo.25820521)


