import DiscreteWeyl.GaugeToMetric
import DiscreteWeyl.ConformalMetric
import DiscreteWeyl.SpectralFeedback
import DiscreteWeyl.KAMActionAngle
import DiscreteWeyl.MultiScale
import DiscreteWeyl.Quaternion4D
import Mathlib.Analysis.InnerProductSpace.PiL2
import Mathlib.Analysis.SpecialFunctions.Exp
import Mathlib.Analysis.SpecialFunctions.Log.Basic
import Mathlib.Data.Real.Irrational
import Mathlib.Tactic

open Real Matrix InnerProductSpace
open DiscreteWeyl.GaugeToMetric
open DiscreteWeyl.ConformalMetric
open DiscreteWeyl.SpectralFeedback
open DiscreteWeyl.KAMActionAngle
open DiscreteWeyl.MultiScale
open DiscreteWeyl.Quaternion4D

namespace DiscreteWeyl.CoherenceGate

-- ============================================================================
-- 1. DIRECTIONAL COHERENCE (GROUNDING `R ∈ [0, 1]` FOR `MultiScale.lean`)
-- ============================================================================

noncomputable def directionalCoherence {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    (A G : E) : ℝ :=

  |⟪A, G⟫_ℝ| / (‖A‖ * ‖G‖)

theorem directionalCoherence_in_unit_interval
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    (A G : E) (hA : A ≠ 0) (hG : G ≠ 0) :
    0 ≤ directionalCoherence A G ∧ directionalCoherence A G ≤ 1 := by
  unfold directionalCoherence
  have h_denom : 0 < ‖A‖ * ‖G‖ := mul_pos (norm_pos_iff.mpr hA) (norm_pos_iff.mpr hG)
  refine ⟨div_nonneg (abs_nonneg _) h_denom.le, ?_⟩
  rw [div_le_one h_denom]
  exact abs_real_inner_le_norm A G

noncomputable def quatEnsembleCoherence {K : ℕ} [NeZero K]
    (q : Fin K → EuclideanSpace ℝ (Fin 4)) : ℝ :=
  ‖(∑ i : Fin K, q i)‖ / (∑ i : Fin K, ‖q i‖)

theorem quatEnsembleCoherence_in_unit_interval {K : ℕ} [NeZero K]
    (q : Fin K → EuclideanSpace ℝ (Fin 4))
    (hq_nonzero : 0 < ∑ i : Fin K, ‖q i‖) :
    0 ≤ quatEnsembleCoherence q ∧ quatEnsembleCoherence q ≤ 1 := by
  unfold quatEnsembleCoherence
  refine ⟨div_nonneg (norm_nonneg _) hq_nonzero.le, ?_⟩
  rw [div_le_one hq_nonzero]
  exact norm_sum_le (Finset.univ : Finset (Fin K)) q

-- ============================================================================
-- 2. EXPONENTIAL ENTROPY / FRUSTRATION GATE (`exp(-S)`)
-- ============================================================================

def combinedEntropy (β_gauge β_surp χ ε_surp : ℝ) : ℝ :=
  β_gauge * χ + β_surp * ε_surp

lemma combinedEntropy_nonneg {β_gauge β_surp χ ε_surp : ℝ}
    (hβg : 0 ≤ β_gauge) (hβs : 0 ≤ β_surp) (hχ : 0 ≤ χ) (hε : 0 ≤ ε_surp) :
    0 ≤ combinedEntropy β_gauge β_surp χ ε_surp := by
  unfold combinedEntropy
  exact add_nonneg (mul_nonneg hβg hχ) (mul_nonneg hβs hε)

noncomputable def entropyGate (S : ℝ) : ℝ :=
  Real.exp (-S)

theorem entropyGate_in_unit_interval {S : ℝ} (hS : 0 ≤ S) :
    0 < entropyGate S ∧ entropyGate S ≤ 1 := by
  unfold entropyGate
  exact ⟨Real.exp_pos (-S), Real.exp_le_one_iff.mpr (by linarith)⟩

noncomputable def participatoryRender (α_imp R S : ℝ) : ℝ :=
  α_imp * R * entropyGate S

theorem participatoryRender_bounds {α_imp R S : ℝ}
    (hα₀ : 0 ≤ α_imp) (hα₁ : α_imp ≤ 1)
    (hR₀ : 0 ≤ R) (hR₁ : R ≤ 1)
    (hS : 0 ≤ S) :
    0 ≤ participatoryRender α_imp R S ∧ participatoryRender α_imp R S ≤ 1 := by
  unfold participatoryRender
  have hg := entropyGate_in_unit_interval hS
  have h1 : 0 ≤ α_imp * R := mul_nonneg hα₀ hR₀
  have h2 : α_imp * R ≤ 1 := by nlinarith
  refine ⟨mul_nonneg h1 hg.1.le, ?_⟩
  calc (α_imp * R) * entropyGate S
      ≤ 1 * 1 := mul_le_mul h2 hg.2 hg.1.le zero_le_one
    _ = 1 := mul_one 1

-- ============================================================================
-- 3. TRACK A <-> TRACK B UNIFIED BRIDGE THEOREMS
-- ============================================================================

theorem participatory_bridge_preserves_weyl_metric
    {v₀ α_imp β_g β_s γ ρu ρv ρw : ℝ}
    (hv₀ : (1 : ℝ) / 15 < v₀)
    (hα₀ : 0 ≤ α_imp) (hα₁ : α_imp ≤ 1)
    (hβg : 0 ≤ β_g) (hβs : 0 ≤ β_s)
    (hγ₀ : 0 ≤ γ) (hγ₁ : γ ≤ 1)
    (hu₀ : 0 ≤ ρu) (hu₁ : ρu ≤ 1)
    (hv₀' : 0 ≤ ρv) (hv₁ : ρv ≤ 1)
    (hw₀ : 0 ≤ ρw) (hw₁ : ρw ≤ 1)
    (Ru Rv Rw εu εv εw : ℝ)
    (hRu₀ : 0 ≤ Ru) (hRu₁ : Ru ≤ 1)
    (hRv₀ : 0 ≤ Rv) (hRv₁ : Rv ≤ 1)
    (hRw₀ : 0 ≤ Rw) (hRw₁ : Rw ≤ 1)
    (hεu : 0 ≤ εu) (hεv : 0 ≤ εv) (hεw : 0 ≤ εw)
    (Wu Wv Ww : Matrix (Fin 2) (Fin 2) ℂ)
    (htu : (Matrix.trace Wu).re ≤ 2)
    (htv : (Matrix.trace Wv).re ≤ 2)
    (htw : (Matrix.trace Ww).re ≤ 2) :
    let Su := combinedEntropy β_g β_s (wilsonFrustration Wu) εu
    let Sv := combinedEntropy β_g β_s (wilsonFrustration Wv) εv
    let Sw := combinedEntropy β_g β_s (wilsonFrustration Ww) εw
    let Δu := participatoryRender α_imp Ru Su
    let Δv := participatoryRender α_imp Rv Sv
    let Δw := participatoryRender α_imp Rw Sw
    let ru := normalizedVertexScale v₀ ((1 - γ) * ρu + γ * Δu)
    let rv := normalizedVertexScale v₀ ((1 - γ) * ρv + γ * Δv)
    let rw := normalizedVertexScale v₀ ((1 - γ) * ρw + γ * Δw)
    weylEdge ru rw < weylEdge ru rv + weylEdge rv rw ∧
    weylEdge ru rv < weylEdge ru rw + weylEdge rw rv ∧
    weylEdge rv rw < weylEdge rv ru + weylEdge ru rw := by
  intro Su Sv Sw Δu Δv Δw ru rv rw
  have hSu : 0 ≤ Su := combinedEntropy_nonneg hβg hβs (wilsonFrustration_nonneg htu) hεu
  have hSv : 0 ≤ Sv := combinedEntropy_nonneg hβg hβs (wilsonFrustration_nonneg htv) hεv
  have hSw : 0 ≤ Sw := combinedEntropy_nonneg hβg hβs (wilsonFrustration_nonneg htw) hεw
  have hΔu := participatoryRender_bounds hα₀ hα₁ hRu₀ hRu₁ hSu
  have hΔv := participatoryRender_bounds hα₀ hα₁ hRv₀ hRv₁ hSv
  have hΔw := participatoryRender_bounds hα₀ hα₁ hRw₀ hRw₁ hSw
  have hρu' := ema_commit_rate_in_unit_interval hγ₀ hγ₁ hu₀ hu₁ hΔu.1 hΔu.2
  have hρv' := ema_commit_rate_in_unit_interval hγ₀ hγ₁ hv₀' hv₁ hΔv.1 hΔv.2
  have hρw' := ema_commit_rate_in_unit_interval hγ₀ hγ₁ hw₀ hw₁ hΔw.1 hΔw.2
  exact all_time_commit_rate_preserves_weyl_metric hv₀
    hρu'.1 hρu'.2 hρv'.1 hρv'.2 hρw'.1 hρw'.2

theorem coherence_gated_multiscale_shield
    {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
    (A_vec G_vec : E) (hA : A_vec ≠ 0) (hG : G_vec ≠ 0)
    {d : ℕ} (u_fast u_slow : EuclideanSpace ℝ (Fin d))
    {γ : ℝ} (hγ : |γ| ≤ 1) :
    let R := directionalCoherence A_vec G_vec
    let ψ := normalizedBandAngle γ R ‖u_fast‖
    let u_slow' := Real.sin ψ • u_fast + Real.cos ψ • u_slow

    |ψ| * (1 + ‖u_fast‖ ^ 2) ≤ Real.pi / 2 ∧
    |(1 / 2 : ℝ) * ‖u_slow'‖ ^ 2 - (1 / 2 : ℝ) * ‖u_slow‖ ^ 2| ≤
      (Real.pi / 2) * (‖u_fast‖ / (1 + ‖u_fast‖ ^ 2)) * ‖u_slow‖ +
      (Real.pi ^ 2 / 8) * ((‖u_fast‖ ^ 2 + ‖u_slow‖ ^ 2) / (1 + ‖u_fast‖ ^ 2) ^ 2) := by
  intro R ψ u_slow'
  have hR := directionalCoherence_in_unit_interval A_vec G_vec hA hG
  have h_flux := normalized_band_flux_bound u_fast u_slow hγ hR.1 hR.2
  exact ⟨h_flux.2.1, h_flux.2.2⟩

-- ============================================================================
-- 4. NONLINEAR KAM TWIST NON-DEGENERACY ("THE 137-GAP" ANTI-LOCKING)
-- ============================================================================

noncomputable def kamNonlinearTwist (ω₀ α_imp r_sq : ℝ) : ℝ :=
  ω₀ + α_imp * Real.log (1 + r_sq)

theorem kamNonlinearTwist_strict_mono {ω₀ α_imp r₁_sq r₂_sq : ℝ}
    (hα : 0 < α_imp) (hr₁ : 0 ≤ r₁_sq) (h_lt : r₁_sq < r₂_sq) :
    kamNonlinearTwist ω₀ α_imp r₁_sq < kamNonlinearTwist ω₀ α_imp r₂_sq := by
  unfold kamNonlinearTwist
  have h1 : 0 < 1 + r₁_sq := by linarith
  have h2 : 1 + r₁_sq < 1 + r₂_sq := by linarith
  have hlog : Real.log (1 + r₁_sq) < Real.log (1 + r₂_sq) := Real.log_lt_log h1 h2
  have hmul : α_imp * Real.log (1 + r₁_sq) < α_imp * Real.log (1 + r₂_sq) :=
    mul_lt_mul_of_pos_left hlog hα
  linarith

theorem quat_nonlinear_twist_preserves_s3 (q axis : Quat4) (ω₀ α_imp : ℝ)
    (hq : quatNormSq q = 1)
    (h_axis : axis.w = 0 ∧ axis.x ^ 2 + axis.y ^ 2 + axis.z ^ 2 = 1) :
    let θ := kamNonlinearTwist ω₀ α_imp (quatNormSq q)
    let u : Quat4 := {
      w := Real.cos θ,
      x := Real.sin θ * axis.x,
      y := Real.sin θ * axis.y,
      z := Real.sin θ * axis.z
    }
    quatNormSq (quatMul u q) = 1 := by
  intro θ u
  have hu : quatNormSq u = 1 := by
    unfold quatNormSq
    dsimp [u]
    have h_trig : Real.cos θ ^ 2 + Real.sin θ ^ 2 = 1 := Real.cos_sq_add_sin_sq θ
    calc Real.cos θ ^ 2 + (Real.sin θ * axis.x) ^ 2 +
         (Real.sin θ * axis.y) ^ 2 + (Real.sin θ * axis.z) ^ 2
        = Real.cos θ ^ 2 + Real.sin θ ^ 2 * (axis.x ^ 2 + axis.y ^ 2 + axis.z ^ 2) := by ring
      _ = Real.cos θ ^ 2 + Real.sin θ ^ 2 * 1 := by rw [h_axis.2]
      _ = Real.cos θ ^ 2 + Real.sin θ ^ 2 := by ring
      _ = 1 := h_trig
  exact unit_quat_action_preserves_s3 hu hq

end DiscreteWeyl.CoherenceGate
