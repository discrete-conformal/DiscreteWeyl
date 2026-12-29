import DiscreteWeyl.SpectralFeedback
import Mathlib.Analysis.InnerProductSpace.PiL2
import Mathlib.Tactic

namespace DiscreteWeyl.OrbitalInvariants

open DiscreteWeyl.SpectralFeedback InnerProductSpace

noncomputable def effBend (g₀ s_bar : ℝ) : ℝ := g₀ * (1 - s_bar)

theorem effBend_deep_well_throttle {g₀ s₁ s₂ : ℝ} (hg : 0 < g₀) (hs : s₁ ≤ s₂) :
    effBend g₀ s₂ ≤ effBend g₀ s₁ := by
  unfold effBend
  nlinarith

theorem effBend_bounds {g₀ α ΔK : ℝ} (hg : 0 < g₀) (hα : 0 ≤ α) (hΔK : 0 ≤ ΔK) :
    0 < effBend g₀ (curvatureRate α ΔK) ∧
    effBend g₀ (curvatureRate α ΔK) ≤ ((5 : ℝ) / 6) * g₀ := by
  have hpos : 0 ≤ α * ΔK := mul_nonneg hα hΔK
  have hrate : curvatureRate α ΔK = curvatureRate 1 (α * ΔK) := by
    unfold curvatureRate; ring_nf
  rw [hrate]
  have hb := curvature_rate_in_semigroup_band hpos
  have hlo : (1 : ℝ) / 6 ≤ curvatureRate 1 (α * ΔK) := by
    unfold curvatureRate
    rw [one_mul, Real.tanh_eq_sinh_div_cosh]
    have hsinh : 0 ≤ Real.sinh (α * ΔK) := by
      rw [Real.sinh_eq]
      have hexp : Real.exp (-(α * ΔK)) ≤ Real.exp (α * ΔK) :=
        Real.exp_le_exp.mpr (by linarith)
      linarith
    have hdiv : 0 ≤ Real.sinh (α * ΔK) / Real.cosh (α * ΔK) :=
      div_nonneg hsinh (Real.cosh_pos _).le
    linarith
  unfold effBend
  constructor <;> nlinarith

abbrev Vec3 := EuclideanSpace ℝ (Fin 3)

noncomputable def tangentGradient (g c : Vec3) : Vec3 :=
  g - (⟪g, c⟫_ℝ / ⟪c, c⟫_ℝ) • c

theorem tangentGradient_orth_pos (g c : Vec3) (hc : c ≠ 0) :
    ⟪tangentGradient g c, c⟫_ℝ = 0 := by
  unfold tangentGradient
  rw [inner_sub_left, inner_smul_left, RCLike.conj_to_real]
  have hcc : ⟪c, c⟫_ℝ ≠ 0 := inner_self_ne_zero.mpr hc
  rw [div_mul_cancel₀ _ hcc, sub_self]

theorem tangent_accel_preserves_tangency (v_par g c : Vec3) (eff_b : ℝ)
    (hc : c ≠ 0) (hv : ⟪v_par, c⟫_ℝ = 0) :
    ⟪v_par + eff_b • tangentGradient g c, c⟫_ℝ = 0 := by
  rw [inner_add_left, inner_smul_left, RCLike.conj_to_real, hv,
      tangentGradient_orth_pos g c hc]
  ring

end DiscreteWeyl.OrbitalInvariants
