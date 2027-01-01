# DiscreteWeyl Proof Path & Dependency Map

This document maps the directed acyclic graph (DAG) of all **23 Lean 4 modules** in `DiscreteWeyl`, showing how foundational algebraic primitives compose into the two master certificates:
1. **`DiscreteWeyl.UnifiedEngine.discrete_weyl_co_emergence`** (16-module Core Engine)
2. **`DiscreteWeyl.SpacetimeExtension.discrete_weyl_spacetime_unfolding`** (7-module Spacetime & Internal-Fiber Extension)

---

## 1. Module Dependency DAG (23 Modules)

```text
[Foundational Primitives]
 ├── ProjectiveFiber.lean          (Z x R/Z separation, golden clock omega = phi^-1)
 ├── SimplicialGauge.lean          (Z2 & non-Abelian Bianchi identities, Wilson frustration)
 ├── Quaternion4D.lean             (S^3 ~ SU(2) Hamilton product, Levi-Civita parallel transport)
 ├── KAMActionAngle.lean           (Diophantine anti-resonance, nonlinear KAM twist)
 ├── MultiScale.lean               (Orthogonal Givens inter-band shock shield)
 ├── SolitonScaling.lean           (UV-capped soliton exponent <= 1 + eps_uv)
 ├── AdvectionSimplex.lean         (Mass-conserving scatter-gather simplex advection)
 ├── SpectralFeedback.lean         (Curvature-driven spectral retention weights)
 └── OrbitalInvariants.lean        (Geodesic angular momentum conservation)
          │
          ▼
[Coupled Metric & Gating Layer]
 ├── GaugeToMetric.lean            (Wilson frustration chi -> EMA commit rates rho_v in)
 ├── ConformalMetric.lean          (Feng Luo edge metric, v0 > 1/15 => r_max / r_min < 4)
 ├── CoherenceGate.lean            (Participatory Render Law Delta = alpha_imp * R * e^-S)
 └── Lyapunov.lean                 (Conformal gradient descent + isometric KAM splitting)
          │
          ▼
[Polytope Functor Bridge]
 ├── LatentTo600Cell.lean          (Bidirectional 2I-equivariant bridge R^24 <-> S^3 <-> Delta^119)
 └── ReggeToWeyl.lean              (Curvature dispersion braking & adiabatic drift cap)
          │
          ▼
[Tier 1 Master Core Certificate]
 └── UnifiedEngine.lean            ==> `discrete_weyl_co_emergence` (19 coupled core invariants)
          │
          ├───────────────────────────────────────────────────────────────────────────┐
          ▼                                                                           ▼
[Tier 2 Leaf Extensions]                                                    [Tier 2 Fiber Stack]
 ├── LorentzSpinorUnfolding.lean   (SL(2, C) boost rapidity & 4pi spinor)   ├── DimensionalReduction.lean
 ├── ImpedanceAndPredictions.lean  (Sub-linear dispersion & z < 3 cap)      │     └── StandardModelFiber.lean
 └── ContinuumConvergence.lean     (O(N_l^(-1/2)) CMS convergence)          │           └── AnomalyAndBreaking.lean
          │                                                                           │
          └─────────────────────────────────────┬─────────────────────────────────────┘
                                                ▼
[Tier 2 Master Extension Certificate]
 └── SpacetimeExtension.lean       ==> `discrete_weyl_spacetime_unfolding` (13 coupled extension invariants)
```

---

## 2. Headline Theorems vs. Internal Helper Lemmas

When inspecting or building on the library, use the tables below to separate **public contract theorems** from **internal algebraic helper lemmas**.

### Tier 1: Core Engine (`DiscreteWeyl/UnifiedEngine.lean`)

| Module | Headline Theorem(s) | Key Internal Lemmas / Definitions |
| :--- | :--- | :--- |
| **`ProjectiveFiber`** | `fiber_surge_preserves_clock_and_journal`<br>`golden_clock_never_closes` | `ProjectiveState`, `fiberSurge`, `stepClock`, `phiInv` |
| **`SimplicialGauge`** | `abelian_bianchi_identity`<br>`nonabelian_bianchi_identity` | `wilsonLoop`, `gaugeFrustration` |
| **`GaugeToMetric`** | `ema_commit_rate_stays_in_unit_interval` | `updateCommitRate` ($\rho_{t+1} = (1-\gamma)\rho_t + \gamma c_t \in [0, 1]$) |
| **`ConformalMetric`** | `all_time_commit_rate_preserves_weyl_metric` | `normalizedVertexScale` ($r_v = (v_0 + \rho_v)^{-1/2}$), `weylEdge` ($\sqrt{r_u r_v}$) |
| **`Quaternion4D`** | `parallel_transport_preserves_norm`<br>`parallel_transport_preserves_tangency` | `quatMul`, `conjQuat`, `geodesicParallelTransportS3` |
| **`KAMActionAngle`** | `kamNonlinearTwist_strict_mono` | `kamNonlinearTwist` ($\omega + \alpha_{\text{imp}}\log(1+r^2)$) |
| **`MultiScale`** | `givens_shock_shield_preserves_energy`<br>`givens_slow_band_leakage_bounded` | `givensCouplingAngle` ($\psi \propto R / (1 + \|u_{\text{fast}}\|^2)$) |
| **`Lyapunov`** | `discrete_sequential_lyapunov_decay` | `skewAdjoint_orthogonal_to_state` ($\langle y, Jy \rangle = 0$) |
| **`CoherenceGate`** | `participatory_render_law_bounded` | `directionalCoherence` ($R(A,G) \in [0, 1]$), `participatoryGate` |
| **`LatentTo600Cell`** | `projectTo600Cell_scale_invariant`<br>`projectTo600Cell_2I_equivariant`<br>`liftFrom600Cell_2I_equivariant` | `poolQuat`, `actLatent24`, `Cell600Vertices` |
| **`ReggeToWeyl`** | `curvature_braking_bounded`<br>`adiabatic_kam_drift_bounded` | `curvatureDispersion`, `weylScale` |
| **`UnifiedEngine`** | **`discrete_weyl_co_emergence`** | Bundles all 16 core modules under `EngineConfig` |

---

### Tier 2: Spacetime & Internal-Fiber Extension (`DiscreteWeyl/SpacetimeExtension.lean`)

| Module | Headline Theorem(s) | Key Internal Lemmas / Definitions |
| :--- | :--- | :--- |
| **`LorentzSpinorUnfolding`** | `lorentzBoost_preserves_interval`<br>`conformalRapidity_lightcone_bound` ($\|\eta\| < \log 4$)<br>`spatialRotSO3_antipodal_invariant`<br>`spinor_2pi_sign_flip` ($g^5 = -1$)<br>`spinor_4pi_identity` ($g^{10} = +1$) | `four_mul_sqrt`, `conformalScale_ratio_bounds`, `quatMul_assoc`, `quatPow_add`, `lorentzBoostX`, `adjointActionSO3` |
| **`DimensionalReduction`** | `internalFiber_leaves_600cell_invariant`<br>`internalFiber_su2_invariant` | `addLatent24`, `IsInternalFiber` ($\text{poolQuat}_w(\delta y) = 0$) |
| **`StandardModelFiber`** | `latent24_dim_partition` ($24 = 4 + (8+3+1+8)$)<br>`weakGenQuat_is_pure_imag`<br>`u1_hypercharge_commutes_with_su2`<br>`sm_params_in_internal_fiber`<br>`sm_excitation_preserves_600cell` | `dimSU`, `dimU1`, `dimSMGauge`, `dimHiggsSector`, `InternalSMParams`, `weakGenQuat`, `embedSMToLatent24` |
| **`AnomalyAndBreaking`** | `sm_vacuum_uniquely_selected`<br>`single_gen_anomalies_vanish`<br>`three_band_anomalies_vanish` | `BreakingDefects`, `symmetryBreakingPotential`, `anomalyGravHyper`, `anomalyColorHyper`, `anomalyWeakHyper`, `anomalyCubicHyper` |
| **`ImpedanceAndPredictions`** | `refractiveIndex_sublinear_bound`<br>`horizon_redshift_strictly_bounded` ($0 < z < 3$) | `effectiveRefractiveIndex` ($1 + \alpha\log(1+r^2)$), `maxGravitationalRedshift` |
| **`ContinuumConvergence`** | **`regge_converges_to_einstein_hilbert_O_inv_sqrt_N`** | `refinedVertexCount` ($120 \cdot 16^l$), `latticeSpacing` ($(1/2)^l$), `latticeSpacing_sq_eq_inv_sqrt_N`, `cmsGeometricConstant_pos`, `ReggeToEinsteinSequence` |
| **`SpacetimeExtension`** | **`discrete_weyl_spacetime_unfolding`** | Bundles all 7 extension modules (`[E1]`–`[E7]`) under `UnifiedEngine.EngineConfig` |

---

## 3. How to Extend Safely Without Breaking Existing Proofs

If you add new modules or domain-specific theorems on top of `DiscreteWeyl`:
1. **Parameterize over `UnifiedEngine.EngineConfig`:** Accepting `(cfg : EngineConfig)` gives your theorems immediate access to `cfg.hv₀ : 1/15 < cfg.v₀`, `cfg.hα_imp_pos : 0 < cfg.α_imp`, and `cfg.hε_uv : 0 < cfg.ε_uv` without re-declaring bounds.
2. **Keep Core Files Immutable:** Import `UnifiedEngine` or `SpacetimeExtension` into a new downstream file rather than editing the 23 verified modules.
3. **Verify Axiom Hygiene:** Run `lake build` with `-DautoImplicit=false` and check `#print axioms` on any new theorem before merging.
