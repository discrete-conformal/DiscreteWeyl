import Mathlib.Data.Real.Basic
import Mathlib.Tactic

namespace DiscreteWeyl.SolitonScaling

noncomputable def rawSolitonExponent (C : ℝ) (ℓ : ℕ) : ℝ :=
  1 + C * ((1 / 4 : ℝ) ^ ℓ)

noncomputable def cappedSolitonExponent (C ε_max : ℝ) (ℓ : ℕ) : ℝ :=
  1 + min ε_max (C * ((1 / 4 : ℝ) ^ ℓ))

theorem rawSolitonExponent_gt_one {C : ℝ} (hC : 0 < C) (ℓ : ℕ) :
    1 < rawSolitonExponent C ℓ := by
  unfold rawSolitonExponent
  have hpow : (0 : ℝ) < (1 / 4 : ℝ) ^ ℓ := pow_pos (by norm_num) ℓ
  linarith [mul_pos hC hpow]

theorem cappedSolitonExponent_gt_one {C ε_max : ℝ}
    (hC : 0 < C) (hε : 0 < ε_max) (ℓ : ℕ) :
    1 < cappedSolitonExponent C ε_max ℓ := by
  unfold cappedSolitonExponent
  have hpow : (0 : ℝ) < (1 / 4 : ℝ) ^ ℓ := pow_pos (by norm_num) ℓ
  have hmin : 0 < min ε_max (C * ((1 / 4 : ℝ) ^ ℓ)) := lt_min hε (mul_pos hC hpow)
  linarith

theorem cappedSolitonExponent_le_uv_cap (C ε_max : ℝ) (ℓ : ℕ) :
    cappedSolitonExponent C ε_max ℓ ≤ 1 + ε_max := by
  unfold cappedSolitonExponent
  linarith [min_le_left ε_max (C * ((1 / 4 : ℝ) ^ ℓ))]

end DiscreteWeyl.SolitonScaling
