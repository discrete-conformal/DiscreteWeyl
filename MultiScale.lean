import Mathlib.Analysis.InnerProductSpace.PiL2
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Basic
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Bounds
import Mathlib.Tactic

open Real InnerProductSpace

namespace DiscreteWeyl.MultiScale

theorem givens_band_energy_conserved {d : ℕ}
    (u_fast u_slow : EuclideanSpace ℝ (Fin d)) (ψ : ℝ) :
    let u_fast' := Real.cos ψ • u_fast - Real.sin ψ • u_slow
    let u_slow' := Real.sin ψ • u_fast + Real.cos ψ • u_slow
    (1 / 2 : ℝ) * (‖u_fast'‖ ^ 2 + ‖u_slow'‖ ^ 2) =
    (1 / 2 : ℝ) * (‖u_fast‖ ^ 2 + ‖u_slow‖ ^ 2) := by
  intro u_fast' u_slow'
  rw [← real_inner_self_eq_norm_sq u_fast', ← real_inner_self_eq_norm_sq u_slow',
      ← real_inner_self_eq_norm_sq u_fast, ← real_inner_self_eq_norm_sq u_slow]
  have h_f : ⟪u_fast', u_fast'⟫_ℝ =
      Real.cos ψ ^ 2 * ⟪u_fast, u_fast⟫_ℝ -
      2 * Real.cos ψ * Real.sin ψ * ⟪u_fast, u_slow⟫_ℝ +
      Real.sin ψ ^ 2 * ⟪u_slow, u_slow⟫_ℝ := by
    dsimp only [u_fast']
    rw [inner_sub_left, inner_sub_right, inner_sub_right,
        inner_smul_left, inner_smul_right, inner_smul_left, inner_smul_right,
        inner_smul_left, inner_smul_right, inner_smul_left, inner_smul_right,
        real_inner_comm u_slow u_fast]
    simp only [RCLike.conj_to_real]
    ring
  have h_s : ⟪u_slow', u_slow'⟫_ℝ =
      Real.sin ψ ^ 2 * ⟪u_fast, u_fast⟫_ℝ +
      2 * Real.sin ψ * Real.cos ψ * ⟪u_fast, u_slow⟫_ℝ +
      Real.cos ψ ^ 2 * ⟪u_slow, u_slow⟫_ℝ := by
    dsimp only [u_slow']
    rw [inner_add_left, inner_add_right, inner_add_right,
        inner_smul_left, inner_smul_right, inner_smul_left, inner_smul_right,
        inner_smul_left, inner_smul_right, inner_smul_left, inner_smul_right,
        real_inner_comm u_slow u_fast]
    simp only [RCLike.conj_to_real]
    ring
  have h_trig : Real.cos ψ ^ 2 + Real.sin ψ ^ 2 = 1 := Real.cos_sq_add_sin_sq ψ
  calc (1 / 2 : ℝ) * (⟪u_fast', u_fast'⟫_ℝ + ⟪u_slow', u_slow'⟫_ℝ)
      = (1 / 2 : ℝ) * ((Real.cos ψ ^ 2 + Real.sin ψ ^ 2) *
          (⟪u_fast, u_fast⟫_ℝ + ⟪u_slow, u_slow⟫_ℝ)) := by
          rw [h_f, h_s]; ring
    _ = (1 / 2 : ℝ) * (1 * (⟪u_fast, u_fast⟫_ℝ + ⟪u_slow, u_slow⟫_ℝ)) := by
          rw [h_trig]
    _ = (1 / 2 : ℝ) * (⟪u_fast, u_fast⟫_ℝ + ⟪u_slow, u_slow⟫_ℝ) := by ring

noncomputable def normalizedBandAngle (γ R norm_fast : ℝ) : ℝ :=
  (Real.pi / 2) * γ * (R / (1 + norm_fast ^ 2))

theorem normalized_band_flux_bound {d : ℕ}
    (u_fast u_slow : EuclideanSpace ℝ (Fin d))
    {γ R : ℝ} (hγ : |γ| ≤ 1) (hR₀ : 0 ≤ R) (hR₁ : R ≤ 1) :
    let ψ := normalizedBandAngle γ R ‖u_fast‖
    let u_slow' := Real.sin ψ • u_fast + Real.cos ψ • u_slow

    |ψ| ≤ (Real.pi / 2) / (1 + ‖u_fast‖ ^ 2) ∧
    |ψ| * (1 + ‖u_fast‖ ^ 2) ≤ Real.pi / 2 ∧
    |(1 / 2 : ℝ) * ‖u_slow'‖ ^ 2 - (1 / 2 : ℝ) * ‖u_slow‖ ^ 2| ≤
      (Real.pi / 2) * (‖u_fast‖ / (1 + ‖u_fast‖ ^ 2)) * ‖u_slow‖ +
      (Real.pi ^ 2 / 8) * ((‖u_fast‖ ^ 2 + ‖u_slow‖ ^ 2) / (1 + ‖u_fast‖ ^ 2) ^ 2) := by
  intro ψ u_slow'
  have h_denom_pos : 0 < 1 + ‖u_fast‖ ^ 2 := by positivity
  have h_R_abs : |R| ≤ 1 := by rw [abs_of_nonneg hR₀]; exact hR₁
  have h_abs_ψ : |ψ| ≤ (Real.pi / 2) / (1 + ‖u_fast‖ ^ 2) := by
    dsimp only [ψ, normalizedBandAngle]
    rw [abs_mul, abs_mul, abs_of_pos Real.pi_div_two_pos,
        abs_div, abs_of_pos h_denom_pos]
    have h1 : |γ| * |R| ≤ 1 * 1 := mul_le_mul hγ h_R_abs (abs_nonneg _) zero_le_one
    have h2 : (Real.pi / 2) * (|γ| * |R|) ≤ (Real.pi / 2) * 1 :=
      mul_le_mul_of_nonneg_left (by linarith) Real.pi_div_two_pos.le
    calc (Real.pi / 2) * |γ| * (|R| / (1 + ‖u_fast‖ ^ 2))
        = ((Real.pi / 2) * (|γ| * |R|)) / (1 + ‖u_fast‖ ^ 2) := by ring
      _ ≤ ((Real.pi / 2) * 1) / (1 + ‖u_fast‖ ^ 2) :=
          div_le_div_of_nonneg_right h2 h_denom_pos.le
      _ = (Real.pi / 2) / (1 + ‖u_fast‖ ^ 2) := by ring
  have h_prod_bound : |ψ| * (1 + ‖u_fast‖ ^ 2) ≤ Real.pi / 2 :=
    (le_div_iff₀ h_denom_pos).mp h_abs_ψ
  refine ⟨h_abs_ψ, h_prod_bound, ?_⟩
  rw [← real_inner_self_eq_norm_sq u_slow', ← real_inner_self_eq_norm_sq u_slow]
  have h_expand : ⟪u_slow', u_slow'⟫_ℝ - ⟪u_slow, u_slow⟫_ℝ =
      2 * Real.sin ψ * Real.cos ψ * ⟪u_fast, u_slow⟫_ℝ +
      Real.sin ψ ^ 2 * (⟪u_fast, u_fast⟫_ℝ - ⟪u_slow, u_slow⟫_ℝ) := by
    dsimp only [u_slow']
    rw [inner_add_left, inner_add_right, inner_add_right,
        inner_smul_left, inner_smul_right, inner_smul_left, inner_smul_right,
        inner_smul_left, inner_smul_right, inner_smul_left, inner_smul_right]
    simp only [RCLike.conj_to_real]
    rw [real_inner_comm u_slow u_fast]
    linear_combination ⟪u_slow, u_slow⟫_ℝ * Real.cos_sq_add_sin_sq ψ
  have h_sin_le : |Real.sin ψ| ≤ |ψ| := Real.abs_sin_le_abs
  have h_cos_le : |Real.cos ψ| ≤ 1 := Real.abs_cos_le_one ψ
  have h_cs : |⟪u_fast, u_slow⟫_ℝ| ≤ ‖u_fast‖ * ‖u_slow‖ := abs_real_inner_le_norm _ _
  have h_diff_norms : |⟪u_fast, u_fast⟫_ℝ - ⟪u_slow, u_slow⟫_ℝ| ≤ ‖u_fast‖ ^ 2 + ‖u_slow‖ ^ 2 := by
    rw [real_inner_self_eq_norm_sq, real_inner_self_eq_norm_sq]
    have h1 : 0 ≤ ‖u_fast‖ ^ 2 := sq_nonneg _
    have h2 : 0 ≤ ‖u_slow‖ ^ 2 := sq_nonneg _
    calc |‖u_fast‖ ^ 2 - ‖u_slow‖ ^ 2|
        ≤ |‖u_fast‖ ^ 2| + |‖u_slow‖ ^ 2| := abs_sub _ _
      _ = ‖u_fast‖ ^ 2 + ‖u_slow‖ ^ 2 := by rw [abs_of_nonneg h1, abs_of_nonneg h2]
  have h_sin_sq_le : Real.sin ψ ^ 2 ≤ |ψ| ^ 2 := by
    rw [← sq_abs (Real.sin ψ)]
    exact sq_le_sq.mpr (by simpa using h_sin_le)
  have h_bound_nonneg : 0 ≤ (Real.pi / 2) / (1 + ‖u_fast‖ ^ 2) := by positivity
  have h_psi_sq_le : |ψ| ^ 2 ≤ ((Real.pi / 2) / (1 + ‖u_fast‖ ^ 2)) ^ 2 :=
    sq_le_sq.mpr (by rw [abs_abs, abs_of_nonneg h_bound_nonneg]; exact h_abs_ψ)
  have h_term1 :

      |Real.sin ψ * Real.cos ψ * ⟪u_fast, u_slow⟫_ℝ| ≤
      (Real.pi / 2) * (‖u_fast‖ / (1 + ‖u_fast‖ ^ 2)) * ‖u_slow‖ := by
    rw [abs_mul, abs_mul]
    have h_sc : |Real.sin ψ| * |Real.cos ψ| ≤ |ψ| * 1 :=
      mul_le_mul h_sin_le h_cos_le (abs_nonneg _) (abs_nonneg _)
    have h_prod1 : (|Real.sin ψ| * |Real.cos ψ|) * |⟪u_fast, u_slow⟫_ℝ| ≤

        |ψ| * (‖u_fast‖ * ‖u_slow‖) := by
      calc (|Real.sin ψ| * |Real.cos ψ|) * |⟪u_fast, u_slow⟫_ℝ|
          ≤ (|ψ| * 1) * (‖u_fast‖ * ‖u_slow‖) :=
              mul_le_mul h_sc h_cs (abs_nonneg _) (by positivity)
        _ = |ψ| * (‖u_fast‖ * ‖u_slow‖) := by ring
    have h_prod2 : |ψ| * (‖u_fast‖ * ‖u_slow‖) ≤
        ((Real.pi / 2) / (1 + ‖u_fast‖ ^ 2)) * (‖u_fast‖ * ‖u_slow‖) :=
      mul_le_mul_of_nonneg_right h_abs_ψ (by positivity)
    calc |Real.sin ψ| * |Real.cos ψ| * |⟪u_fast, u_slow⟫_ℝ|
        ≤ ((Real.pi / 2) / (1 + ‖u_fast‖ ^ 2)) * (‖u_fast‖ * ‖u_slow‖) := le_trans h_prod1 h_prod2
      _ = (Real.pi / 2) * (‖u_fast‖ / (1 + ‖u_fast‖ ^ 2)) * ‖u_slow‖ := by ring
  have h_term2 :
      (1 / 2 : ℝ) * |Real.sin ψ ^ 2 * (⟪u_fast, u_fast⟫_ℝ - ⟪u_slow, u_slow⟫_ℝ)| ≤
      (Real.pi ^ 2 / 8) * ((‖u_fast‖ ^ 2 + ‖u_slow‖ ^ 2) / (1 + ‖u_fast‖ ^ 2) ^ 2) := by
    rw [abs_mul, abs_of_nonneg (sq_nonneg _)]
    have h_s2 : Real.sin ψ ^ 2 ≤ ((Real.pi / 2) / (1 + ‖u_fast‖ ^ 2)) ^ 2 :=
      le_trans h_sin_sq_le h_psi_sq_le
    calc (1 / 2 : ℝ) * (Real.sin ψ ^ 2 * |⟪u_fast, u_fast⟫_ℝ - ⟪u_slow, u_slow⟫_ℝ|)
        ≤ (1 / 2 : ℝ) * (((Real.pi / 2) / (1 + ‖u_fast‖ ^ 2)) ^ 2 * (‖u_fast‖ ^ 2 + ‖u_slow‖ ^ 2)) :=
            mul_le_mul_of_nonneg_left
              (mul_le_mul h_s2 h_diff_norms (abs_nonneg _) (by positivity))
              (by norm_num)
      _ = (Real.pi ^ 2 / 8) * ((‖u_fast‖ ^ 2 + ‖u_slow‖ ^ 2) / (1 + ‖u_fast‖ ^ 2) ^ 2) := by
          rw [div_pow]
          ring
  calc |(1 / 2 : ℝ) * ⟪u_slow', u_slow'⟫_ℝ - (1 / 2 : ℝ) * ⟪u_slow, u_slow⟫_ℝ|
      = (1 / 2 : ℝ) * |⟪u_slow', u_slow'⟫_ℝ - ⟪u_slow, u_slow⟫_ℝ| := by
          rw [← mul_sub, abs_mul, abs_of_pos (by norm_num : (0 : ℝ) < 1 / 2)]
    _ = (1 / 2 : ℝ) * |2 * Real.sin ψ * Real.cos ψ * ⟪u_fast, u_slow⟫_ℝ +
          Real.sin ψ ^ 2 * (⟪u_fast, u_fast⟫_ℝ - ⟪u_slow, u_slow⟫_ℝ)| := by rw [h_expand]
    _ ≤ (1 / 2 : ℝ) * (|2 * (Real.sin ψ * Real.cos ψ * ⟪u_fast, u_slow⟫_ℝ)| +

          |Real.sin ψ ^ 2 * (⟪u_fast, u_fast⟫_ℝ - ⟪u_slow, u_slow⟫_ℝ)|) := by
          refine mul_le_mul_of_nonneg_left ?_ (by norm_num)
          have h_assoc : 2 * Real.sin ψ * Real.cos ψ * ⟪u_fast, u_slow⟫_ℝ =
              2 * (Real.sin ψ * Real.cos ψ * ⟪u_fast, u_slow⟫_ℝ) := by ring
          rw [h_assoc]
          exact abs_add_le _ _
    _ = |Real.sin ψ * Real.cos ψ * ⟪u_fast, u_slow⟫_ℝ| +
        (1 / 2 : ℝ) * |Real.sin ψ ^ 2 * (⟪u_fast, u_fast⟫_ℝ - ⟪u_slow, u_slow⟫_ℝ)| := by
          rw [abs_mul, abs_of_pos (by norm_num : (0 : ℝ) < 2)]
          ring
    _ ≤ (Real.pi / 2) * (‖u_fast‖ / (1 + ‖u_fast‖ ^ 2)) * ‖u_slow‖ +
        (Real.pi ^ 2 / 8) * ((‖u_fast‖ ^ 2 + ‖u_slow‖ ^ 2) / (1 + ‖u_fast‖ ^ 2) ^ 2) :=
        add_le_add h_term1 h_term2
    _ = (Real.pi / 2) * (‖u_fast‖ / (1 + ‖u_fast‖ ^ 2)) * ‖u_slow‖ +
        (Real.pi ^ 2 / 8) * ((‖u_fast‖ ^ 2 + ⟪u_slow, u_slow⟫_ℝ) / (1 + ‖u_fast‖ ^ 2) ^ 2) := by
        rw [real_inner_self_eq_norm_sq u_slow]

end DiscreteWeyl.MultiScale
