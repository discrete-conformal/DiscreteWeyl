# DiscreteWeyl

[![DOI](https://zenodo.org)](https://doi.org)
[![License: CC0-1.0](https://shields.io)](http://creativecommons.org)

**Zero-axiom Lean 4 formalizations and Python / PyTorch implementations for non-dissipative stabilization, surge-proof causal state tracking, and unconditionally valid discrete conformal geometry.**

---

## Why This Exists

Across deep learning, distributed consensus, and physical simulation, systems fail in similar ways when pushed to extremes:

1. **Activation & Gradient Collapse (AI / ML):** Standard normalization layers (`LayerNorm`, `RMSNorm`) handle massive activation spikes by dividing the entire vector down. While this prevents numerical overflow, it flattens signal variance, erases directional energy, and degrades gradients in deep stacks.
2. **State & Clock Corruption Under Load (Distributed Systems):** When local traffic or state load spikes unexpectedly, systems that couple throughput metrics directly to logical clocks or consensus logs risk ordering failures and state desynchronization.
3. **Mesh Inversion & Numerical Blow-Up (Simulation & Geometry):** In adaptive triangulated meshes, sharp local density gradients often cause edge lengths to violate the triangle inequality (a + b ≤ c), inverting triangles and crashing solvers.

**DiscreteWeyl** addresses these bottlenecks using a unified geometric feedback loop. Every core mathematical claim is formally verified in **Lean 4** with zero custom axioms, accompanied by standalone, runnable **PyTorch** and **NumPy** reference implementations.

---

## Which Part Do You Need?

You do not need to read the entire repository to use a single component. Choose the entry point closest to the problem you are working on:

| Your Domain | Problem Addressed | Start Here |
| :--- | :--- | :--- |
| **AI & Deep Learning** | Fold extreme activation outliers sideways while preserving exact L₂ energy and gradient flow in O(d) time. | `pytorch/kam_stabilizer.py`<br>[Guide: AI & Deep Learning](docs/AI_AND_DEEP_LEARNING.md) |
| **Distributed Systems** | Isolate append-only causal logs and relational clocks from arbitrary radial load surges; enforce gauge-invariant mesh commits. | `DiscreteWeyl/ProjectiveFiber.lean`<br>[Guide: Distributed Systems](docs/DISTRIBUTED_SYSTEMS.md) |
| **Discrete Geometry & Physics** | Guarantee strict triangle inequalities (\(r_{\max} < 4r_{\min}\)) for all t → ∞ while conserving global curvature (\(\sum K = 4\pi\)). | `python/discrete_weyl_kepler_orbit.py`<br>[Guide: Geometry & Physics](docs/DISCRETE_GEOMETRY_PHYSICS.md) |

---

## How the Core Loop Works

On a closed triangulated surface (V, E, F), the mathematical framework closes a four-stage feedback loop:

\[\text{Holonomy } (\chi) \xrightarrow{\text{gate}} \text{Proper Time } (\rho_t) \xrightarrow{\text{conformal map}} \text{Weyl Metric } (\ell_{ij} = \sqrt{r_i r_j}) \xrightarrow{\text{Yamabe } K(v)} \text{Spectral Steering } (T(s(\Delta K)))\]

In plain terms, each stage performs a specific stabilizing job:

1. **Separate Scale from Phase (`ProjectiveFiber.lean`):** Local cell state is factored into an unbounded integer scale fiber (\(\mathbb{Z}\)) and a compact cyclic base (\(\mathbb{Z}/N\mathbb{Z}\)). Arbitrary surges in load or magnitude leave relational clocks and causal journals completely untouched.
2. **Measure Topological Frustration (`SimplicialGauge.lean`):** Parallel transport across 2- and 3-simplices (for both \(\mathbb{Z}_2\) and non-abelian groups G) computes gauge-invariant curvature (χ) and enforces exact 3D Bianchi conservation.
3. **Lock In Valid Geometry (`ConformalMetric.lean`):** Bounded commit rates \(\rho_t \in [0, 1]\) map to conformal vertex scales \(r(v) = (v_0 + \rho_t(v))^{-1/2}\). Choosing any baseline v₀ > 1/15 mathematically guarantees \(r_{\max} < 4r_{\min}\) forever—meaning triangles can never invert or degenerate, while total curvature on S² stays locked at 4π.
4. **Steer Without Dissipation (`SpectralFeedback.lean`, `OrbitalInvariants.lean`, `SolitonScaling.lean`):** Curvature gradients modulate a symmetry-commuting transition kernel inside a strictly stable spectral band s(Δ K) ∈ (1/16, 1), preventing runaway resonance while preserving tangent orthogonality and UV-capped soliton coherence.

---

## Quickstart & Verification

### 1. Verify All Lean 4 Proofs
Requires Lean 4 and Mathlib. Compiles all 7 modules (`ProjectiveFiber`, `SimplicialGauge`, `ConformalMetric`, `SpectralFeedback`, `OrbitalInvariants`, `SolitonScaling`, and `UnifiedEngine`) with zero custom axioms:
```bash
lake update && lake build
```

### 2. Run the PyTorch Outlier & Deep-Stack Benchmark
Tests `HybridKAMStabilizer` against `LayerNorm` and `RMSNorm` on a 48-layer orthogonal stack with injected `+25.0` channel spikes, as well as single-layer `+500.0` spike folding:
```bash
python pytorch/benchmark.py
```

### 3. Run the \(\mathfrak{su}(2)\) Conformal Orbital Simulation
Simulates two coupled wavepackets on a subdivided icosahedral sphere (L₂: 320 faces, L₃: 1,280 faces) over 1,200+ ticks, verifying GB/π = 4.000000000000 and \(r_{\max}/r_{\min} < 4\):
```bash
python python/discrete_weyl_kepler_orbit.py
```

---

## Repository Structure

```text
DiscreteWeyl/
├── ProjectiveFiber.lean     # Fiber-base quotient invariance for surge-proof clocks & journals
├── SimplicialGauge.lean     # Abelian (Z_2) & non-abelian (G) holonomy, Wilson trace, 3D Bianchi
├── ConformalMetric.lean     # Unconditional Weyl triangle inequalities (v_0 > 1/15) & 4pi Gauss-Bonnet
├── SpectralFeedback.lean    # Symmetry-commuting transition kernels & semigroup band bounds
├── OrbitalInvariants.lean   # Geodesic bending throttles & intrinsic S^2 tangent orthogonality
├── SolitonScaling.lean      # UV-capped renormalization bounds across mesh refinement levels
└── UnifiedEngine.lean       # Master theorem coupling all subsystems into a single invariant

python/
└── discrete_weyl_kepler_orbit.py  # Self-consistent SU(2) two-body simulation on S^2

pytorch/
├── kam_stabilizer.py        # Standalone O(d) HybridKAMStabilizer nn.Module
└── benchmark.py             # Spike dispersion & 48-layer gradient preservation benchmark
```

---

## Explicit Boundaries & Scope

To prevent misapplication, the boundaries of this work are stated explicitly:

* **Signature & Topology:** All formal proofs and numerical tests operate on closed, triangulated Riemannian/spherical complexes ($S^2$). Lorentzian spacetime signatures, continuum Einstein field equations, and quantum Born-rule measurement dynamics are out of scope.
* **Semiclassical Transport:** In `python/discrete_weyl_kepler_orbit.py`, wavepacket centroids evolve via Levi-Civita parallel transport on $S^2$ coupled with Yamabe curvature gradients, rather than full microscopic Hilbert-space interference.
* **Neural Layer Scope:** `HybridKAMStabilizer` is a geometric activation stabilizer and energy-preserving mixer; it is not a replacement for learned affine feature projections or attention mechanisms.

---

## License & Citation

Released into the public domain under **CC0 1.0 Universal**. You may copy, modify, distribute, and implement this work—including in commercial or proprietary architectures—without permission or attribution requirements.

If you wish to reference the immutable archive for provenance or prior-art documentation:
* **DOI:** `10.5281/zenodo.25665444`
