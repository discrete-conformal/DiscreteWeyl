import DiscreteWeyl.SpectralFeedback
import DiscreteWeyl.SolitonScaling
import Mathlib.Analysis.SpecialFunctions.Pow.Real
import Mathlib.Data.Real.Basic
import Mathlib.Algebra.BigOperators.Group.Finset
import Mathlib.Tactic

open Real BigOperators DiscreteWeyl.SpectralFeedback DiscreteWeyl.SolitonScaling

namespace DiscreteWeyl.AdvectionSimplex

def advectStep {F : ℕ} (nbr : Fin F → Fin 3 → Fin F)
    (w : Fin F → Fin 3 → ℝ) (s p : Fin F → ℝ) (k : Fin F) : ℝ :=
  s k * p k + ∑ h : Fin F, ∑ slot : Fin 3,
    if nbr h slot = k then (1 - s h) * p h * w h slot else 0

lemma advectStep_nonneg {F : ℕ} (nbr : Fin F → Fin 3 → Fin F)
    {w : Fin F → Fin 3 → ℝ} {s p : Fin F → ℝ}
    (hw : ∀ h slot, 0 ≤ w h slot)
    (hs₀ : ∀ h, 0 ≤ s h) (hs₁ : ∀ h, s h ≤ 1)
    (hp : ∀ h, 0 ≤ p h) (k : Fin F) :
    0 ≤ advectStep nbr w s p k := by
  unfold advectStep
  have h_stay : 0 ≤ s k * p k := mul_nonneg (hs₀ k) (hp k)
  have h_inflow : 0 ≤ ∑ h : Fin F, ∑ slot : Fin 3,
      if nbr h slot = k then (1 - s h) * p h * w h slot else 0 := by
    refine Finset.sum_nonneg fun h _ => Finset.sum_nonneg fun slot _ => ?_
    split_ifs
    · have h1s : 0 ≤ 1 - s h := sub_nonneg.mpr (hs₁ h)
      exact mul_nonneg (mul_nonneg h1s (hp h)) (hw h slot)
    · exact le_refl 0
  linarith

theorem advectStep_conserves_mass {F : ℕ} (nbr : Fin F → Fin 3 → Fin F)
    {w : Fin F → Fin 3 → ℝ} (hw_sum : ∀ h : Fin F, ∑ slot : Fin 3, w h slot = 1)
    (s p : Fin F → ℝ) :
    ∑ k : Fin F, advectStep nbr w s p k = ∑ h : Fin F, p h := by
  unfold advectStep
  rw [Finset.sum_add_distrib]
  have h_swap :
      (∑ k : Fin F, ∑ h : Fin F, ∑ slot : Fin 3,
        if nbr h slot = k then (1 - s h) * p h * w h slot else 0) =
      ∑ h : Fin F, (1 - s h) * p h := by
    calc (∑ k : Fin F, ∑ h : Fin F, ∑ slot : Fin 3,
            if nbr h slot = k then (1 - s h) * p h * w h slot else 0)
        = (∑ h : Fin F, ∑ k : Fin F, ∑ slot : Fin 3,
            if nbr h slot = k then (1 - s h) * p h * w h slot else 0) := Finset.sum_comm
      _ = (∑ h : Fin F, ∑ slot : Fin 3, ∑ k : Fin F,
            if nbr h slot = k then (1 - s h) * p h * w h slot else 0) := by
            refine Finset.sum_congr rfl fun h _ => Finset.sum_comm
      _ = (∑ h : Fin F, ∑ slot : Fin 3, (1 - s h) * p h * w h slot) := by
            refine Finset.sum_congr rfl fun h _ => Finset.sum_congr rfl fun slot _ => ?_
            simp
      _ = (∑ h : Fin F, (1 - s h) * p h * (∑ slot : Fin 3, w h slot)) := by
            refine Finset.sum_congr rfl fun h _ => ?_
            rw [← Finset.mul_sum]
      _ = ∑ h : Fin F, (1 - s h) * p h := by
            refine Finset.sum_congr rfl fun h _ => ?_
            rw [hw_sum h, mul_one]
  rw [h_swap, ← Finset.sum_add_distrib]
  refine Finset.sum_congr rfl fun h _ => ?_
  ring

noncomputable def sharpenSimplex {F : ℕ} (η : ℝ) (p : Fin F → ℝ) (k : Fin F) : ℝ :=
  (p k) ^ η / ∑ j : Fin F, (p j) ^ η

theorem sharpenSimplex_mem_simplex {F : ℕ} [NeZero F]
    {C ε_max : ℝ} (hC : 0 < C) (hε : 0 < ε_max) (ℓ : ℕ)
    {p : Fin F → ℝ} (hp_pos : ∀ h : Fin F, 0 < p h) :
    let η := cappedSolitonExponent C ε_max ℓ
    (∀ k : Fin F, 0 < sharpenSimplex η p k) ∧
    ∑ k : Fin F, sharpenSimplex η p k = 1 := by
  intro η
  have hη_pos : 0 < η := lt_trans zero_lt_one (cappedSolitonExponent_gt_one hC hε ℓ)
  have h_term_pos : ∀ j : Fin F, 0 < (p j) ^ η := fun j => Real.rpow_pos_of_pos (hp_pos j) η
  have h_denom_pos : 0 < ∑ j : Fin F, (p j) ^ η :=
    Finset.sum_pos (fun j _ => h_term_pos j) Finset.univ_nonempty
  refine ⟨fun k => div_pos (h_term_pos k) h_denom_pos, ?_⟩
  unfold sharpenSimplex
  rw [← Finset.sum_div, div_self h_denom_pos.ne']

theorem advectStep_deep_well_trapping {F : ℕ} (nbr : Fin F → Fin 3 → Fin F)
    {w : Fin F → Fin 3 → ℝ} (hw : ∀ h slot, 0 ≤ w h slot)
    (hw_sum : ∀ h : Fin F, ∑ slot : Fin 3, w h slot = 1)
    {s p : Fin F → ℝ} {ε : ℝ}
    (hε₀ : 0 ≤ ε) (hε₁ : ε ≤ 1)
    (hs_lo : ∀ h, 1 - ε ≤ s h) (hs_hi : ∀ h, s h ≤ 1)
    (hp : ∀ h, 0 ≤ p h) :
    (∀ k : Fin F, (1 - ε) * p k ≤ advectStep nbr w s p k) ∧
    ∑ k : Fin F, |advectStep nbr w s p k - p k| ≤ 2 * ε * ∑ h : Fin F, p h := by
  have hs₀ : ∀ h, 0 ≤ s h := fun h => by linarith [hs_lo h]
  have h_retain : ∀ k : Fin F, (1 - ε) * p k ≤ advectStep nbr w s p k := by
    intro k
    unfold advectStep
    have h_inflow_nonneg : 0 ≤ ∑ h : Fin F, ∑ slot : Fin 3,
        if nbr h slot = k then (1 - s h) * p h * w h slot else 0 := by
      refine Finset.sum_nonneg fun h _ => Finset.sum_nonneg fun slot _ => ?_
      split_ifs
      · exact mul_nonneg (mul_nonneg (sub_nonneg.mpr (hs_hi h)) (hp h)) (hw h slot)
      · exact le_refl 0
    have h_stay_ge : (1 - ε) * p k ≤ s k * p k :=
      mul_le_mul_of_nonneg_right (hs_lo k) (hp k)
    linarith
  refine ⟨h_retain, ?_⟩
  have h_pointwise : ∀ k : Fin F,

      |advectStep nbr w s p k - p k| ≤
      (advectStep nbr w s p k - (1 - ε) * p k) + ε * p k := by
    intro k
    have h_split : advectStep nbr w s p k - p k =
        (advectStep nbr w s p k - (1 - ε) * p k) - ε * p k := by ring
    rw [h_split]
    have h1 : 0 ≤ advectStep nbr w s p k - (1 - ε) * p k := sub_nonneg.mpr (h_retain k)
    have h2 : 0 ≤ ε * p k := mul_nonneg hε₀ (hp k)
    calc |(advectStep nbr w s p k - (1 - ε) * p k) - ε * p k|
        ≤ |advectStep nbr w s p k - (1 - ε) * p k| + |ε * p k| := abs_sub _ _
      _ = (advectStep nbr w s p k - (1 - ε) * p k) + ε * p k := by
            rw [abs_of_nonneg h1, abs_of_nonneg h2]
  calc ∑ k : Fin F, |advectStep nbr w s p k - p k|
      ≤ ∑ k : Fin F, ((advectStep nbr w s p k - (1 - ε) * p k) + ε * p k) :=
          Finset.sum_le_sum fun k _ => h_pointwise k
    _ = (∑ k : Fin F, advectStep nbr w s p k) -
        (1 - ε) * (∑ k : Fin F, p k) + ε * (∑ k : Fin F, p k) := by
          rw [Finset.sum_add_distrib, Finset.sum_sub_distrib,
              ← Finset.mul_sum, ← Finset.mul_sum]
    _ = (∑ h : Fin F, p h) - (1 - ε) * (∑ h : Fin F, p h) + ε * (∑ h : Fin F, p h) := by
          rw [advectStep_conserves_mass nbr hw_sum s p]
    _ = 2 * ε * ∑ h : Fin F, p h := by ring

end DiscreteWeyl.AdvectionSimplex

