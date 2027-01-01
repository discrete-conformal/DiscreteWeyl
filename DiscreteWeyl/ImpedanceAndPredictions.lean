import Mathlib.Analysis.SpecialFunctions.Exp
import Mathlib.Analysis.SpecialFunctions.Log.Basic
import Mathlib.Analysis.SpecialFunctions.Sqrt
import Mathlib.Data.Real.Basic
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Ring
import DiscreteWeyl.ConformalMetric
import DiscreteWeyl.CoherenceGate

/-!
# DiscreteWeyl.ImpedanceAndPredictions
Formalizes:
1. Refractive Index / Impedance Matching: Defines the effective logarithmic refractive
   index `effectiveRefractiveIndex α r_sq = 1 + α * log(1 + r_sq)` and proves strict
   sub-linear dispersion growth (`1 ≤ n(r²) ≤ 1 + α * r²`).
2. Falsifiable Horizon Redshift Cap (`z_max < 3`): Proves that `v₀ > 1/15` caps the
   gravitational redshift factor `z = (r_max / r_min) - 1` strictly below `3`
   (`1 + z < 4`), forbidding infinite event-horizon redshift and predicting
   reflective ringdown echoes.

Zero placeholders, zero custom axioms (`-DautoImplicit=false`).
-/

set_option autoImplicit false

namespace DiscreteWeyl.ImpedanceAndPredictions

open DiscreteWeyl.ConformalMetric
open DiscreteWeyl.CoherenceGate

-- ============================================================================
-- 1. EFFECTIVE REFRACTIVE INDEX & LOGARITHMIC DISPERSION BOUND
-- ============================================================================

/-- Effective optical/phase refractive index induced by amplitude `r²` and
    impedance coupling `α`: `n(r²) = 1 + α * log(1 + r²)`. -/
noncomputable def effectiveRefractiveIndex (α r_sq : ℝ) : ℝ :=
  1 + α * Real.log (1 + r_sq)

/-- **Theorem 1 (Sub-Linear Refractive Dispersion Bound):**
    For `α > 0` and `r² ≥ 0`, the effective refractive index stays bounded inside
    `[1, 1 + α * r²]`, scaling high-energy bursts logarithmically without blow-up. -/
theorem refractiveIndex_sublinear_bound
    {α r_sq : ℝ} (hα : 0 < α) (hr : 0 ≤ r_sq) :
    1 ≤ effectiveRefractiveIndex α r_sq ∧
    effectiveRefractiveIndex α r_sq ≤ 1 + α * r_sq := by
  unfold effectiveRefractiveIndex
  have h1 : 1 ≤ 1 + r_sq := by linarith
  have hlog_nonneg : 0 ≤ Real.log (1 + r_sq) := Real.log_nonneg h1
  have hlog_le : Real.log (1 + r_sq) ≤ r_sq := by
    have h := Real.log_le_sub_one_of_pos (by linarith : 0 < 1 + r_sq)
    linarith
  constructor
  · have : 0 ≤ α * Real.log (1 + r_sq) := mul_nonneg hα.le hlog_nonneg
    linarith
  · have : α * Real.log (1 + r_sq) ≤ α * r_sq :=
      mul_le_mul_of_nonneg_left hlog_le hα.le
    linarith

-- ============================================================================
-- 2. FALSIFIABLE PREDICTION: FINITE HORIZON REDSHIFT CAP (`z < 3`)
-- ============================================================================

/-- Gravitational redshift `1 + z = r_unexcited / r_saturated` between flat vacuum
    (`ρ = 0`) and a maximally committed core (`ρ = 1`). -/
noncomputable def maxGravitationalRedshift (v₀ : ℝ) : ℝ :=
  (normalizedVertexScale v₀ 0 / normalizedVertexScale v₀ 1) - 1

/-- **Theorem 2 (No-Horizon Redshift Ceiling `z < 3`):**
    Unlike classical General Relativity (`z → ∞` at an event horizon), any `v₀ > 1/15`
    caps the maximum gravitational redshift strictly below `3` (`1 + z < 4`),
    guaranteeing a reflective conformal core rather than a one-way null horizon. -/
theorem horizon_redshift_strictly_bounded
    {v₀ : ℝ} (hv₀ : (1 : ℝ) / 15 < v₀) :
    0 < maxGravitationalRedshift v₀ ∧ maxGravitationalRedshift v₀ < 3 := by
  unfold maxGravitationalRedshift normalizedVertexScale
  rw [add_zero]
  have hv₀_pos : 0 < v₀ := by linarith
  have h1_pos : 0 < v₀ + 1 := by linarith
  have hs0 : 0 < Real.sqrt v₀ := Real.sqrt_pos.mpr hv₀_pos
  have hs1 : 0 < Real.sqrt (v₀ + 1) := Real.sqrt_pos.mpr h1_pos
  have h_eq : (1 / Real.sqrt v₀) / (1 / Real.sqrt (v₀ + 1)) =
      Real.sqrt (v₀ + 1) / Real.sqrt v₀ := by
    field_simp
  rw [h_eq]
  constructor
  · have h_lt : Real.sqrt v₀ < Real.sqrt (v₀ + 1) :=
      Real.sqrt_lt_sqrt hv₀_pos.le (by linarith)
    have h_gt1 : 1 < Real.sqrt (v₀ + 1) / Real.sqrt v₀ :=
      (one_lt_div hs0).mpr h_lt
    linarith
  · have h_lt4 : Real.sqrt (v₀ + 1) / Real.sqrt v₀ < 4 := by
      rw [div_lt_iff₀ hs0,
          show (4 : ℝ) * Real.sqrt v₀ = Real.sqrt (16 * v₀) by
            rw [show (16 : ℝ) * v₀ = 4 ^ 2 * v₀ by norm_num,
                Real.sqrt_mul (by norm_num),
                Real.sqrt_sq (by norm_num)]]
      apply Real.sqrt_lt_sqrt h1_pos.le
      linarith
    linarith

end DiscreteWeyl.ImpedanceAndPredictions

