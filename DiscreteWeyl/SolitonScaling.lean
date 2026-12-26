import Mathlib.Data.Real.Basic
import Mathlib.Tactic
namespace DiscreteWeyl.SolitonScaling
noncomputable def cappedSolitonExponent (C ε_max : ℝ) (ℓ : ℕ) : ℝ :=
1 + min ε_max (C / ((4 : ℝ) ^ ℓ))
theorem cappedSolitonExponent_gt_one {C ε_max : ℝ} (hC : 0 < C) (hε : 0 < ε_max) (ℓ : ℕ) :
1 < cappedSolitonExponent C ε_max ℓ := by
unfold cappedSolitonExponent
have h4 : (0 : ℝ) < (4 : ℝ) ^ ℓ := pow_pos (by norm_num) ℓ
have hdiv : 0 < C / ((4 : ℝ) ^ ℓ) := div_pos hC h4
have hmin : 0 < min ε_max (C / ((4 : ℝ) ^ ℓ)) := lt_min hε hdiv
linarith
theorem cappedSolitonExponent_le_uv_cap (C ε_max : ℝ) (ℓ : ℕ) :
cappedSolitonExponent C ε_max ℓ ≤ 1 + ε_max := by
unfold cappedSolitonExponent
have hmin : min ε_max (C / ((4 : ℝ) ^ ℓ)) ≤ ε_max := min_le_left _ _
linarith
theorem level3_continuum_regime :
cappedSolitonExponent (96 / 100) (22 / 1000) 3 = 1015 / 1000 := by
unfold cappedSolitonExponent
norm_num
theorem level2_uv_capped_regime :
cappedSolitonExponent (96 / 100) (22 / 1000) 2 = 1022 / 1000 := by
unfold cappedSolitonExponent
norm_num
end DiscreteWeyl.SolitonScaling
