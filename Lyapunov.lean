import DiscreteWeyl.ConformalMetric
import Mathlib.Analysis.InnerProductSpace.PiL2
import Mathlib.Data.Matrix.Basic
import Mathlib.Data.Nat.GCD.Basic
import Mathlib.Data.ZMod.Basic
import Mathlib.Tactic

open Real Matrix InnerProductSpace DiscreteWeyl.ConformalMetric

namespace DiscreteWeyl.Lyapunov

lemma skew_adjoint_inner_self_eq_zero {d : ℕ} (J : Matrix (Fin d) (Fin d) ℝ)
    (hJ : Jᵀ = -J) (y : EuclideanSpace ℝ (Fin d)) :
    ⟪y, toEuclideanLin J y⟫_ℝ = 0 := by
  simp only [PiLp.inner_apply, toEuclideanLin_apply, mulVec, dotProduct,
    RCLike.inner_apply, conj_trivial]
  change (∑ i : Fin d, y i * ∑ j : Fin d, J i j * y j) = 0
  have h_symm : ∑ i : Fin d, y i * ∑ j : Fin d, J i j * y j =
                -(∑ i : Fin d, y i * ∑ j : Fin d, J i j * y j) := by
    calc ∑ i : Fin d, y i * ∑ j : Fin d, J i j * y j
        = ∑ i : Fin d, ∑ j : Fin d, y i * (J i j * y j) := by simp_rw [Finset.mul_sum]
      _ = ∑ j : Fin d, ∑ i : Fin d, y i * (J i j * y j) := Finset.sum_comm
      _ = ∑ j : Fin d, ∑ i : Fin d, y j * (Jᵀ j i * y i) := by
            refine Finset.sum_congr rfl fun j _ => Finset.sum_congr rfl fun i _ => ?_
            simp only [transpose_apply]
            ring
      _ = ∑ j : Fin d, ∑ i : Fin d, y j * ((-J) j i * y i) := by rw [hJ]
      _ = -(∑ j : Fin d, y j * ∑ i : Fin d, J j i * y i) := by
            simp only [neg_apply, neg_mul, mul_neg, Finset.sum_neg_distrib, Finset.mul_sum]
  linarith

theorem discrete_sequential_lyapunov_decay {d : ℕ}
    (F : EuclideanSpace ℝ (Fin d) → ℝ)
    (R_kam : EuclideanSpace ℝ (Fin d) →ₗᵢ[ℝ] EuclideanSpace ℝ (Fin d))
    (y gradF : EuclideanSpace ℝ (Fin d))
    {L v₀ ρ Δt : ℝ}
    (hL : 0 < L) (hv₀ : (1 : ℝ) / 15 < v₀)
    (hρ₀ : 0 ≤ ρ) (hρ₁ : ρ ≤ 1)
    (hΔt_pos : 0 < Δt)
    (hΔt_bound : Δt < 2 / (L * normalizedVertexScale v₀ 0))
    (h_smooth : ∀ α : ℝ,
      F (y - α • gradF) ≤ F y - α * (1 - (L * α) / 2) * ‖gradF‖ ^ 2)
    (h_iso_rot : ∀ z : EuclideanSpace ℝ (Fin d), F (R_kam z) = F z) :
    let α := Δt * normalizedVertexScale v₀ ρ
    let y_diss := y - α • gradF
    let y_next := R_kam y_diss
    F y_next ≤ F y - (Δt * normalizedVertexScale v₀ 1) *
      (1 - (L * Δt * normalizedVertexScale v₀ 0) / 2) * ‖gradF‖ ^ 2 ∧
    F y_next ≤ F y := by
  intro α y_diss y_next
  have hv₀_pos : 0 < v₀ := by linarith
  have hs_0 : 0 < Real.sqrt (v₀ + 0) := Real.sqrt_pos.mpr (by linarith)
  have hs_1 : 0 < Real.sqrt (v₀ + 1) := Real.sqrt_pos.mpr (by linarith)
  have hs_ρ : 0 < Real.sqrt (v₀ + ρ) := Real.sqrt_pos.mpr (by linarith)
  have hΓ_max_pos : 0 < normalizedVertexScale v₀ 0 := by
    dsimp [normalizedVertexScale]; exact one_div_pos.mpr hs_0
  have hΓ_min_pos : 0 < normalizedVertexScale v₀ 1 := by
    dsimp [normalizedVertexScale]; exact one_div_pos.mpr hs_1
  have hΓ_ρ_pos : 0 < normalizedVertexScale v₀ ρ := by
    dsimp [normalizedVertexScale]; exact one_div_pos.mpr hs_ρ
  have hΓ_lo : normalizedVertexScale v₀ 1 ≤ normalizedVertexScale v₀ ρ := by
    dsimp [normalizedVertexScale]
    exact one_div_le_one_div_of_le hs_ρ (Real.sqrt_le_sqrt (by linarith))
  have hΓ_hi : normalizedVertexScale v₀ ρ ≤ normalizedVertexScale v₀ 0 := by
    dsimp [normalizedVertexScale]
    exact one_div_le_one_div_of_le hs_0 (Real.sqrt_le_sqrt (by linarith))
  have hα_pos : 0 < α := mul_pos hΔt_pos hΓ_ρ_pos
  have hα_le_max : α ≤ Δt * normalizedVertexScale v₀ 0 :=
    mul_le_mul_of_nonneg_left hΓ_hi hΔt_pos.le
  have hα_ge_min : Δt * normalizedVertexScale v₀ 1 ≤ α :=
    mul_le_mul_of_nonneg_left hΓ_lo hΔt_pos.le
  have h_prod_lt : L * (Δt * normalizedVertexScale v₀ 0) < 2 := by
    have h1 : Δt * (L * normalizedVertexScale v₀ 0) < 2 :=
      (lt_div_iff₀ (mul_pos hL hΓ_max_pos)).mp hΔt_bound
    linarith
  have h_coeff_max_pos : 0 < 1 - (L * Δt * normalizedVertexScale v₀ 0) / 2 := by linarith
  have h_coeff_α_ge :
      1 - (L * Δt * normalizedVertexScale v₀ 0) / 2 ≤ 1 - (L * α) / 2 := by nlinarith
  have h_norm_sq : 0 ≤ ‖gradF‖ ^ 2 := sq_nonneg _
  have h_decay_step :
      (Δt * normalizedVertexScale v₀ 1) * (1 - (L * Δt * normalizedVertexScale v₀ 0) / 2) * ‖gradF‖ ^ 2 ≤
      α * (1 - (L * α) / 2) * ‖gradF‖ ^ 2 := by
    have h12 :
        (Δt * normalizedVertexScale v₀ 1) * (1 - (L * Δt * normalizedVertexScale v₀ 0) / 2) ≤
        α * (1 - (L * α) / 2) :=
      mul_le_mul hα_ge_min h_coeff_α_ge h_coeff_max_pos.le hα_pos.le
    exact mul_le_mul_of_nonneg_right h12 h_norm_sq
  have h_main :
      F y_next ≤ F y - (Δt * normalizedVertexScale v₀ 1) *
        (1 - (L * Δt * normalizedVertexScale v₀ 0) / 2) * ‖gradF‖ ^ 2 := by
    calc F y_next
        = F y_diss := h_iso_rot y_diss
      _ ≤ F y - α * (1 - (L * α) / 2) * ‖gradF‖ ^ 2 := h_smooth α
      _ ≤ F y - (Δt * normalizedVertexScale v₀ 1) *
            (1 - (L * Δt * normalizedVertexScale v₀ 0) / 2) * ‖gradF‖ ^ 2 := by linarith
  refine ⟨h_main, ?_⟩
  have h_nonneg_drop :
      0 ≤ (Δt * normalizedVertexScale v₀ 1) *
        (1 - (L * Δt * normalizedVertexScale v₀ 0) / 2) * ‖gradF‖ ^ 2 := by positivity
  linarith

theorem coprime_perm_reaches_all {N stride : ℕ} [NeZero N]
    (h_coprime : Nat.Coprime stride N) (a b : ZMod N) :
    ∃ k : ℕ, k < N ∧ a + (k : ZMod N) * (stride : ZMod N) = b := by
  have h_unit : IsUnit (stride : ZMod N) := (ZMod.isUnit_iff_coprime stride N).mpr h_coprime
  let target : ZMod N := (b - a) * (h_unit.unit⁻¹ : (ZMod N)ˣ)
  refine ⟨target.val, ZMod.val_lt target, ?_⟩
  rw [ZMod.natCast_zmod_val]
  dsimp [target]
  calc a + (b - a) * ↑(h_unit.unit⁻¹) * (stride : ZMod N)
      = a + (b - a) * (↑(h_unit.unit⁻¹) * ↑h_unit.unit) := by
          simp only [IsUnit.unit_spec]; ring
    _ = a + (b - a) * 1 := by
          rw [← Units.val_mul, inv_mul_cancel, Units.val_one]
    _ = b := by ring

end DiscreteWeyl.Lyapunov
