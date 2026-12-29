import Mathlib.Analysis.InnerProductSpace.PiL2
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Basic
import Mathlib.Data.Matrix.Basic
import Mathlib.Data.Real.Irrational
import Mathlib.Tactic

open Real Matrix InnerProductSpace

namespace DiscreteWeyl.KAMActionAngle

noncomputable def phiInv : ℝ := (Real.sqrt 5 - 1) / 2

theorem golden_winding_irrational {k : ℤ} (hk : k ≠ 0) :
    Irrational ((k : ℝ) * phiInv) := by
  have h_sqrt5 : Irrational (Real.sqrt 5) :=
    Nat.Prime.irrational_sqrt (by norm_num : Nat.Prime 5)
  intro ⟨q, hq⟩
  have hk_ne : (k : ℝ) ≠ 0 := Int.cast_ne_zero.mpr hk
  apply h_sqrt5
  refine ⟨(2 * q + (k : ℚ)) / (k : ℚ), ?_⟩
  push_cast
  rw [div_eq_iff hk_ne]
  unfold phiInv at hq
  linarith

noncomputable def twistPair (θ : ℝ) (p : ℝ × ℝ) : ℝ × ℝ :=
  (p.1 * Real.cos θ - p.2 * Real.sin θ, p.1 * Real.sin θ + p.2 * Real.cos θ)

theorem twistPair_preserves_action (θ : ℝ) (p : ℝ × ℝ) :
    (twistPair θ p).1 ^ 2 + (twistPair θ p).2 ^ 2 = p.1 ^ 2 + p.2 ^ 2 := by
  unfold twistPair
  have h_trig : Real.cos θ ^ 2 + Real.sin θ ^ 2 = 1 := Real.cos_sq_add_sin_sq θ
  calc (p.1 * Real.cos θ - p.2 * Real.sin θ) ^ 2 +
       (p.1 * Real.sin θ + p.2 * Real.cos θ) ^ 2
      = (p.1 ^ 2 + p.2 ^ 2) * (Real.cos θ ^ 2 + Real.sin θ ^ 2) := by ring
    _ = (p.1 ^ 2 + p.2 ^ 2) * 1 := by rw [h_trig]
    _ = p.1 ^ 2 + p.2 ^ 2 := mul_one _

def rotGen2 (ω : ℝ) : Matrix (Fin 2) (Fin 2) ℝ :=
  !![0, -ω; ω, 0]

theorem rotGen2_isSkewAdjoint (ω : ℝ) :
    (rotGen2 ω)ᵀ = -(rotGen2 ω) := by
  ext i j
  fin_cases i <;> fin_cases j <;> simp [rotGen2]

end DiscreteWeyl.KAMActionAngle

