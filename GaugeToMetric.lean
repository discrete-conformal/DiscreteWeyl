import DiscreteWeyl.SimplicialGauge
import DiscreteWeyl.ConformalMetric
import Mathlib.Data.Complex.Basic
import Mathlib.LinearAlgebra.Matrix.Trace
import Mathlib.Tactic

open Matrix DiscreteWeyl.SimplicialGauge DiscreteWeyl.ConformalMetric

namespace DiscreteWeyl.GaugeToMetric

noncomputable def wilsonFrustration (W : Matrix (Fin 2) (Fin 2) ℂ) : ℝ :=
  1 - (1 / 2 : ℝ) * (Matrix.trace W).re

noncomputable def commitRateFromFrustration (β χ : ℝ) : ℝ :=
  1 / (1 + β * χ)

theorem wilsonFrustration_gauge_invariant
    (g₀ W : Matrix (Fin 2) (Fin 2) ℂ) (hg₀ : IsUnit g₀) :
    wilsonFrustration (g₀ * W * (↑hg₀.unit⁻¹ : Matrix (Fin 2) (Fin 2) ℂ)) =
    wilsonFrustration W := by
  unfold wilsonFrustration
  rw [wilsonTrace_gauge_invariant g₀ W hg₀]

lemma wilsonFrustration_nonneg {W : Matrix (Fin 2) (Fin 2) ℂ}
    (htr : (Matrix.trace W).re ≤ 2) :
    0 ≤ wilsonFrustration W := by
  unfold wilsonFrustration
  linarith

theorem commitRate_in_unit_interval {β χ : ℝ} (hβ : 0 ≤ β) (hχ : 0 ≤ χ) :
    0 ≤ commitRateFromFrustration β χ ∧ commitRateFromFrustration β χ ≤ 1 := by
  unfold commitRateFromFrustration
  have h_prod : 0 ≤ β * χ := mul_nonneg hβ hχ
  have h_denom : 0 < 1 + β * χ := by linarith
  refine ⟨one_div_nonneg.mpr h_denom.le, ?_⟩
  rw [div_le_one h_denom]
  linarith

theorem gauge_loop_preserves_weyl_metric
    {v₀ β ρu ρv ρw : ℝ} (hv₀ : (1 : ℝ) / 15 < v₀) (hβ : 0 ≤ β)
    (hu₀ : 0 ≤ ρu) (hu₁ : ρu ≤ 1)
    (hv₀' : 0 ≤ ρv) (hv₁ : ρv ≤ 1)
    (hw₀ : 0 ≤ ρw) (hw₁ : ρw ≤ 1)
    (Wu Wv Ww : Matrix (Fin 2) (Fin 2) ℂ)
    (htu : (Matrix.trace Wu).re ≤ 2)
    (htv : (Matrix.trace Wv).re ≤ 2)
    (htw : (Matrix.trace Ww).re ≤ 2)
    {γ : ℝ} (hγ₀ : 0 ≤ γ) (hγ₁ : γ ≤ 1) :
    let Δu := commitRateFromFrustration β (wilsonFrustration Wu)
    let Δv := commitRateFromFrustration β (wilsonFrustration Wv)
    let Δw := commitRateFromFrustration β (wilsonFrustration Ww)
    let ρu' := (1 - γ) * ρu + γ * Δu
    let ρv' := (1 - γ) * ρv + γ * Δv
    let ρw' := (1 - γ) * ρw + γ * Δw
    let ru := normalizedVertexScale v₀ ρu'
    let rv := normalizedVertexScale v₀ ρv'
    let rw := normalizedVertexScale v₀ ρw'
    weylEdge ru rw < weylEdge ru rv + weylEdge rv rw ∧
    weylEdge ru rv < weylEdge ru rw + weylEdge rw rv ∧
    weylEdge rv rw < weylEdge rv ru + weylEdge ru rw := by
  intro Δu Δv Δw ρu' ρv' ρw' ru rv rw
  have hΔu := commitRate_in_unit_interval hβ (wilsonFrustration_nonneg htu)
  have hΔv := commitRate_in_unit_interval hβ (wilsonFrustration_nonneg htv)
  have hΔw := commitRate_in_unit_interval hβ (wilsonFrustration_nonneg htw)
  have hρu' := ema_commit_rate_in_unit_interval hγ₀ hγ₁ hu₀ hu₁ hΔu.1 hΔu.2
  have hρv' := ema_commit_rate_in_unit_interval hγ₀ hγ₁ hv₀' hv₁ hΔv.1 hΔv.2
  have hρw' := ema_commit_rate_in_unit_interval hγ₀ hγ₁ hw₀ hw₁ hΔw.1 hΔw.2
  exact all_time_commit_rate_preserves_weyl_metric hv₀
    hρu'.1 hρu'.2 hρv'.1 hρv'.2 hρw'.1 hρw'.2

end DiscreteWeyl.GaugeToMetric
