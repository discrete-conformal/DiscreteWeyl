# DiscreteWeyl Assumption Ledger

This ledger documents the exact mathematical hypotheses required by the **23 Lean 4 modules** in `DiscreteWeyl`, confirms zero custom axioms, and records what fails numerically when key invariants are violated.

---

## 1. Axiom & Compiler Hygiene Audit

Every `.lean` file in `DiscreteWeyl/` is verified in CI (`.github/workflows/verify.yml`) under strict compiler rules:

* **Compiler Flag:** `-DautoImplicit=false` (no accidental implicit universe or type variables).
* **Placeholder Check:** Zero `sorry` or `admit` terms anywhere in `DiscreteWeyl/`.
* **Foundational Axioms Only:** Every theorem depends strictly on standard Lean 4 / Mathlib foundations (`propext`, `Classical.choice`, `Quot.sound`)—zero custom axioms, physical postulates, or empirical magic numbers are assumed in any proof.

You can verify the axiom footprint of both master theorems directly in Lean 4:
```lean
#print axioms DiscreteWeyl.UnifiedEngine.discrete_weyl_co_emergence
#print axioms DiscreteWeyl.SpacetimeExtension.discrete_weyl_spacetime_unfolding
```

---

## 2. Parameter & Structural Assumptions (`EngineConfig` & Extension Bounds)

Every dynamical guarantee holds conditionally on explicit, checkable algebraic hypotheses:

| Hypothesis / Bound | Where Required | What It Guarantees | Failure Mode When Violated |
| :--- | :--- | :--- | :--- |
| **`v₀ > 1 / 15`**<br>*(Conformal vertex scale floor)* | `ConformalMetric`<br>`UnifiedEngine`<br>`LorentzSpinorUnfolding`<br>`ImpedanceAndPredictions`<br>`ContinuumConvergence` | Locks $r_{\max}/r_{\min} < 4$ for all $\rho_v \in [0, 1]$; guarantees strict triangle inequalities ($\ell_{uv} = \sqrt{r_u^2 + r_v^2 + r_u r_v}$), subluminal boost rapidity ($\|\eta\| < \log 4$), finite core redshift ($0 < z < 3$), and uniform quasi-conformality in $l \to \infty$ refinement. | At $v_0 = 0$, local frustration lockout ($\rho_0 \to 0$) collapses $r_0 \to 0$, blowing up $r_{\max}/r_{\min}$ to `128,843.85`, ill-conditioning the discrete Laplacian by $>10^{10}$, and producing infinite redshift trapping (`singularity_pinch_test.py`, `test_ringdown_echoes.py`). |
| **`ρ_v ∈ [0, 1]`**<br>*(Bounded EMA commit rate)* | `GaugeToMetric`<br>`ConformalMetric`<br>`LorentzSpinorUnfolding` | Ensures $v_0 + \rho_v \in [v_0, v_0 + 1]$, keeping vertex scale factors $r_v = (v_0 + \rho_v)^{-1/2}$ strictly positive and bounded inside $[(v_0 + 1)^{-1/2}, v_0^{-1/2}]$. | If $\rho_v < -v_0$, $v_0 + \rho_v \le 0$ causes division by zero or imaginary square roots; if $\rho_v$ is unbounded above, $r_{\min} \to 0$ and the ratio $r_{\max}/r_{\min} < 4$ breaks. |
| **`0 < α_imp`**<br>*(Positive impedance coupling)* | `CoherenceGate`<br>`KAMActionAngle`<br>`LatentTo600Cell`<br>`ImpedanceAndPredictions` | Guarantees strictly monotonic nonlinear KAM detuning ($\theta(r^2) = \omega + \alpha_{\text{imp}}\log(1+r^2)$), Lipschitz adiabatic frequency drift ($\|\Delta\theta\| \le \alpha_{\text{imp}}\|\Delta r^2\|$), and sub-linear dispersion ($1 \le n(r^2) \le 1 + \alpha_{\text{imp}} r^2$). | At $\alpha_{\text{imp}} = 0$, nonlinear amplitude-to-phase detuning vanishes, allowing coherent amplitude spikes to phase-lock onto resonant carrier frequencies. |
| **`0 < ε_uv` & `0 ≤ C_sol`**<br>*(UV soliton sharpening cap)* | `SolitonScaling`<br>`UnifiedEngine`<br>`ContinuumConvergence` | Caps the discrete sharpening exponent $\eta_l \le 1 + \varepsilon_{\text{uv}}$, preventing grid-scale ultraviolet blow-up and preserving the $O(N_l^{-1/2})$ Cheeger–Müller–Schrader convergence envelope. | Unbounded $\eta_l \to \infty$ collapses wavepackets onto single-vertex delta spikes, breaking discrete smoothness and continuum Regge convergence. |
| **`ω = φ⁻¹` (Irrational Winding)**<br>*(Golden-ratio clock & Hopf axes)* | `ProjectiveFiber`<br>`KAMActionAngle` | Guarantees non-closing trajectories on $\mathbb{R}/\mathbb{Z}$ ($n \cdot \varphi^{-1} \notin \mathbb{Z}$ for all $n \neq 0$) and maximal Diophantine anti-resonance across frequency bands. | Rational frequencies $\omega = p/q$ close periodically after $q$ ticks, creating harmonic lockstep and vulnerability to periodic adversarial resonance. |
| **`w 5 ≠ 0` & `poolQuat w δy = 0`**<br>*(20D internal fiber projection)* | `DimensionalReduction`<br>`StandardModelFiber` | Ensures `embedSMToLatent24` solves cleanly for the 6th quaternion slot so $\delta y \in \ker(\text{poolQuat}_w)$, guaranteeing zero drift on the 4D $S^3$ ray and 600-cell simplex $\Delta^{119}$. | If $w_5 = 0$, slot 5 cannot absorb the weighted sum of slots `0..4`; if $\text{poolQuat}_w(\delta y) \neq 0$, internal fiber oscillations leak into macroscopic $S^3$ orientation. |
| **`κ_c, κ_w, κ_y > 0`**<br>*(Positive defect stiffness)* | `AnomalyAndBreaking` | Guarantees `symmetryBreakingPotential ≥ 0` and unique global minimum $V = 0 \iff \delta_{\text{band}} = \delta_{\text{right}} = \delta_{\text{phase}} = 0$. | If any stiffness $\kappa_i \le 0$, non-zero symmetry-breaking defects incur zero or negative energy penalty, destabilizing the vacuum selection. |

---

## 3. Explicit Scope Boundaries (What Is Proven vs. What Is Model-Dependent)

To avoid over-claiming or conflating algebraic proofs with empirical modeling choices:

1. **Fixed-Potential vs. Driven Lyapunov Stability (`Lyapunov.lean`):**
   * *Proven:* On any **fixed** differentiable potential $F$ with Lipschitz gradient, a conformal gradient step followed by an isometric KAM rotation decreases $F$ monotonically.
   * *Driven Regime:* When external inputs $x_t$ vary arbitrarily over time, strict monotonic decay of a static $F$ is replaced by **bounded $O(d)$ norm conservation**, **coherence-gated entropy venting** (`HybridKAMStabilizer`), and **conformal metric clamping** ($r_{\max}/r_{\min} < 4$).
2. **Coordinate Embedding vs. Full Non-Abelian $\mathfrak{su}(3)$ Bracket (`StandardModelFiber.lean`, `AnomalyAndBreaking.lean`):**
   * *Proven:* Exact dimensional partition $24 = 4 + (8 + 3 + 1 + 8)$, explicit embedding of all 20 parameters into $\ker(\text{poolQuat}_w)$, skew-adjointness of $\mathfrak{su}(2)_L \cong \operatorname{Im}(\mathbb{H})$, commutativity of $\mathfrak{u}(1)_Y$ with $\mathfrak{su}(2)_L$, and exact 3-generation perturbative anomaly cancellation ($\text{Tr}(Y) = \text{Tr}(T^2 Y) = \text{Tr}(\tau^2 Y) = \text{Tr}(Y^3) = 0$).
   * *Boundary:* The 8 color parameters (`Fin 8 → ℝ`) and hypercharge assignments (`Y_Q, Y_u, ...`) are formalized as explicit coordinate charts and rational hypercharge definitions rather than derived dynamically from a non-Abelian $3 \times 3$ Gell-Mann Lie bracket action on $\mathbb{H}^6$.
3. **Continuum Convergence Hypothesis (`ContinuumConvergence.lean`):**
   * *Proven:* Given any discrete Regge sequence satisfying the Cheeger–Müller–Schrader (CMS) curvature error bound scaled by `cmsGeometricConstant` and `cappedSolitonExponent`, convergence to $S_{\text{EH}}$ holds unconditionally at rate $O(N_l^{-1/2})$ whenever $v_0 > 1/15$.
   * *Boundary:* The CMS bound itself (`h_cms_bound`) is encapsulated as a structural hypothesis on `ReggeToEinsteinSequence` rather than re-proving smooth Riemannian manifold triangulation theory from scratch in Mathlib.
