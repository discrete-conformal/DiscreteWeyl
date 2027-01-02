# DiscreteWeyl Architecture Overview

`DiscreteWeyl` is a formally verified dynamical substrate and numerical library built in **Lean 4** (23 modules, zero custom axioms, `-DautoImplicit=false`) with matching **NumPy** and **PyTorch** implementations (15 scripts).

Its central design principle is **structural invariance over dissipative suppression**: instead of stabilizing dynamical systems by dividing down activations, clipping gradients, or imposing global synchronization locks, DiscreteWeyl separates unbounded scale shocks from compact phase geometry and bounds discrete metric ratios algebraically.

---

## 1. Two-Tier Modular Architecture

The codebase is intentionally partitioned into two additive tiers so users can adopt only what they need:

### Tier 1: Core Engine (`DiscreteWeyl/UnifiedEngine.lean`, 16 Modules)
The core engine formalizes a self-contained, non-dissipative dynamical system on Euclidean and spherical manifolds ($S^2$, $S^3 \cong SU(2)$, $\Delta^{119}$):
* **Causal Fiber-Base Separation (`ProjectiveFiber`):** Factors local node state into an unbounded integer load fiber ($\mathbb{Z}$) and a compact golden-ratio irrational circle clock ($\mathbb{R}/\mathbb{Z}$, $\omega = \varphi^{-1}$). Unbounded load surges leave clock phase and append-only journals invariant.
* **Simplicial Lattice Gauge & Conformal Metric (`SimplicialGauge`, `GaugeToMetric`, `ConformalMetric`):** Enforces discrete Abelian and non-Abelian Bianchi identities, maps Wilson loop frustration $\chi$ to EMA commit rates $\rho_v \in [0, 1]$, and defines discrete Weyl conformal edge lengths $\ell_{uv} = \sqrt{r_u^2 + r_v^2 + r_u r_v}$ with $r_v = (v_0 + \rho_v)^{-1/2}$. Enforcing $v_0 > 1/15$ bounds global scale ratios by $r_{\max}/r_{\min} < 4$ for all time.
* **Isometric Routing & Lyapunov Splitting (`KAMActionAngle`, `MultiScale`, `Lyapunov`, `Quaternion4D`, `CoherenceGate`):** Evolves latent vectors via nonlinear amplitude-to-phase KAM twists ($\theta(r^2) = \omega + \alpha_{\text{imp}}\log(1+r^2)$), coprime symplectic pair mixing, cross-product-free Levi-Civita transport on $S^3$, and energy-normalized Givens rotations whose coupling self-attenuates as $O(\|u_{\text{fast}}\|^{-2})$ under high-frequency spikes.
* **Bidirectional $2I$-Equivariant Polytope Loop (`LatentTo600Cell`, `ReggeToWeyl`, `AdvectionSimplex`, `SolitonScaling`, `SpectralFeedback`, `OrbitalInvariants`):** Projects $\mathbb{R}^{24}$ states onto the 120-vertex 600-cell simplex $\Delta^{119}$ and lifts distributions back via barycentric summation, commuting identically with the binary icosahedral group $2I \subset SU(2)$ while compressing Regge curvature variance $\sigma^2(K)$ into bounded conformal step braking.

### Tier 2: Spacetime & Internal-Fiber Extension (`DiscreteWeyl/SpacetimeExtension.lean`, 7 Modules)
The extension layer imports `UnifiedEngine.EngineConfig` without modifying any Tier 1 module, unfolding three additional structural regimes:

* **Lorentzian Boosts & $4\pi$ Spinor Monodromy (`LorentzSpinorUnfolding`):** Maps conformal scale ratios $\eta = \log(r_1/r_2)$ to hyperbolic $SL(2,\mathbb{C})$ boosts bounded inside the light-cone rapidity cap $\lvert\eta\rvert < \log 4$, and proves $4\pi$ double-cover periodicity ($g^5 = -1$, $g^{10} = +1$) along the 24 primitive order-10 decagonal generators of $2I \subset S^3$.
* **24D $\to$ 4D Fiber Bundle Decomposition (`DimensionalReduction`, `StandardModelFiber`, `AnomalyAndBreaking`):** Decomposes $\mathbb{R}^{24} \cong \mathbb{H}^6$ orthogonally into a 4D macroscopic base ($\mathbb{H} \to S^3 \to \Delta^{119}$) and a 20D internal kernel ($\ker(\mathrm{poolQuat}_w)$) closed under left $SU(2)/2I$ actions, accommodating an $8 + 3 + 1 + 8 = 20$ parameter chart with 3-band anomaly cancellation and quadratic vacuum selection.
* **Finite-Impedance Bounds & Continuum Limit (`ImpedanceAndPredictions`, `ContinuumConvergence`):** Proves sub-linear refractive dispersion ($1 \le n(r^2) \le 1 + \alpha r^2$), caps core gravitational redshift at $0 < z < 3$ (replacing infinite event-horizon trapping with reflective ringdown boundaries), and proves $O(N_l^{-1/2})$ Cheeger–Müller–Schrader convergence of refined 600-cell Regge actions to the continuum 4D Einstein–Hilbert action.

---

## 2. Stability & Verification Tiers

| Component | Formal Status | Numerical Verification | Stability Class |
| :--- | :--- | :--- | :--- |
| **Core Algebra & Bounds (`Core 01–16`)** | 100% proven in Lean 4 (`UnifiedEngine.lean`) | Machine-precision verified (`~1e-14` to `1e-17`) | Unconditional algebraic invariance ($r_{\mathrm{max}}/r_{\mathrm{min}} < 4$) & discrete Lyapunov descent on fixed potentials |
| **Extension Theorems (`Ext 17–23`)** | 100% proven in Lean 4 (`SpacetimeExtension.lean`) | Machine-precision verified (`verify_spacetime_extension.py`) | Subluminal boost horizon ($\lvert\eta\rvert < \log 4$), exact 20D kernel isolation, $z < 3$, and $O(N_l^{-1/2})$ asymptotic convergence |
| **PyTorch Trainable Layers** | Exact forward symmetries (`O(d)` / `2I` equivariance) | Tested on OOD bursts (`+40x`), regime shifts, and 48-layer stacks | Non-dissipative norm preservation with coherence-gated entropy venting above `energy_ceiling` |
| **Physical & Phenomenological Sims** | Coupled discrete PDE/ODE realizations of proved bounds | Verified in `python/*.py` (`kepler_weyl`, `ringdown`, `bounce`, `interference`) | Reference dynamical realizations; quantitative parameters (`tau`, `gamma_ema`, `dt`) are tunable per domain |

---

## 3. Cross-Domain Translation Guide

Because the proofs are stated over pure algebraic structures (`Quat4`, `Fin 6 → Quat4`, `ℝ`), the same invariants apply directly across engineering domains:

1. **Machine Learning & Neural Architectures:** Use `HybridKAMStabilizer` (`pytorch/kam_stabilizer.py`) to disperse single-channel activation spikes without shrinking vector norms, or `FiberBaseEquivariantLayer` (`pytorch/fiber_base_equivariant_layer.py`) to separate 20D internal feature mixing from 4D $S^3$ orientation representations.
2. **Distributed Systems & Asynchronous Consensus:** Use `ProjectiveFiber` (`python/unified_substrate_demo.py`) to decouple unbounded traffic/load counters ($\mathbb{Z}$) from irrational local clocks ($\mathbb{R}/\mathbb{Z}$), and `conformalRapidity` to enforce subluminal propagation horizons across nodes with heterogeneous commit rates.
3. **Tokenomics & Mechanism Design:** Map unlock cliffs and volume spikes onto the $\mathbb{Z}$ fiber (leaving epoch clocks and state journals invariant), enforce $v_0 > 1/15$ on bonding/dilution curves to prevent reflexive death spirals ($r_{\max}/r_{\min} < 4$), throttle minting rates via `CoherenceGate` ($e^{-S}$) during liquidity stress, and isolate internal AMM/MEV churn inside the 20D kernel (`ker(poolQuat)`) away from macroscopic reserve anchors.
4. **Discrete Geometry & Numerical Relativity:** Use the $v_0 > 1/15$ vertex scale floor (`python/singularity_pinch_test.py`) to prevent simplex collapse and preserve discrete Gauss–Bonnet curvature ($\sum K_v = 4\pi$) and uniform quasi-conformality under mesh refinement (`ContinuumConvergence.lean`).
