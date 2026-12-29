import Mathlib.Analysis.SpecialFunctions.Trigonometric.Basic
import Mathlib.Tactic

namespace DiscreteWeyl.SpectralFeedback

structure SpectralAlgebra (M : Type*) [Ring M] [Algebra ℝ M] where
  U : M
  V : M
  W : M
  partition : U + V + W = 1
  idemU : U * U = U
  idemV : V * V = V
  idemW : W * W = W
  orthUV : U * V = 0
  orthVU : V * U = 0
  orthUW : U * W = 0
  orthWU : W * U = 0
  orthVW : V * W = 0
  orthWV : W * V = 0

noncomputable def transitionKernel {M : Type*} [Ring M] [Algebra ℝ M]
    (A : SpectralAlgebra M) (s : ℝ) : M :=
  A.U + s • A.V + ((1 - s) / 2) • A.W

theorem spectral_kernel_semigroup_exact {M : Type*} [Ring M] [Algebra ℝ M]
    (A : SpectralAlgebra M) (s₁ s₂ : ℝ) :
    transitionKernel A s₁ * transitionKernel A s₂ =
    A.U + (s₁ * s₂) • A.V + (((1 - s₁) / 2) * ((1 - s₂) / 2)) • A.W := by
  unfold transitionKernel
  have h1 : (A.U + s₁ • A.V + ((1 - s₁) / 2) • A.W) *
            (A.U + s₂ • A.V + ((1 - s₂) / 2) • A.W) =
            (A.U * A.U) + (s₁ * s₂) • (A.V * A.V) +
            (((1 - s₁) / 2) * ((1 - s₂) / 2)) • (A.W * A.W) +
            s₂ • (A.U * A.V) + ((1 - s₂) / 2) • (A.U * A.W) +
            s₁ • (A.V * A.U) + (s₁ * ((1 - s₂) / 2)) • (A.V * A.W) +
            ((1 - s₁) / 2) • (A.W * A.U) + (((1 - s₁) / 2) * s₂) • (A.W * A.V) := by
    simp only [add_mul, mul_add, smul_mul_assoc, mul_smul_comm, smul_smul]
    module
  rw [h1, A.idemU, A.idemV, A.idemW,
      A.orthUV, A.orthUW, A.orthVU, A.orthVW, A.orthWU, A.orthWV]
  simp only [smul_zero, add_zero]

noncomputable def curvatureRate (α ΔK : ℝ) : ℝ :=
  (1 / 6 : ℝ) + (5 / 6 : ℝ) * Real.tanh (α * ΔK)

theorem curvature_rate_in_semigroup_band {x : ℝ} (hx : 0 ≤ x) :
    (1 : ℝ) / 16 < curvatureRate 1 x ∧ curvatureRate 1 x < 1 := by
  unfold curvatureRate
  rw [one_mul, Real.tanh_eq_sinh_div_cosh]
  have h_cosh_pos : 0 < Real.cosh x := Real.cosh_pos x
  have h_sinh_nonneg : 0 ≤ Real.sinh x := by
    rw [Real.sinh_eq]
    have hexp : Real.exp (-x) ≤ Real.exp x := Real.exp_le_exp.mpr (by linarith)
    linarith
  have h_tanh_lo : 0 ≤ Real.sinh x / Real.cosh x :=
    div_nonneg h_sinh_nonneg h_cosh_pos.le
  have h_tanh_hi : Real.sinh x / Real.cosh x < 1 :=
    (div_lt_one h_cosh_pos).mpr (Real.sinh_lt_cosh x)
  constructor <;> linarith

theorem curvature_modulated_kernel_commutes {M : Type*} [Ring M] [Algebra ℝ M]
    (A : SpectralAlgebra M) (G : M)
    (hGU : Commute G A.U) (hGV : Commute G A.V) (s : ℝ) :
    Commute G (transitionKernel A s) := by
  have hW : A.W = 1 - A.U - A.V := by
    have hp := A.partition
    calc A.W = (A.U + A.V + A.W) - A.U - A.V := by abel
      _ = 1 - A.U - A.V := by rw [hp]
  have hGW : Commute G A.W := by
    rw [hW]
    exact ((Commute.one_right G).sub_right hGU).sub_right hGV
  unfold transitionKernel
  exact (hGU.add_right (hGV.smul_right s)).add_right (hGW.smul_right ((1 - s) / 2))

end DiscreteWeyl.SpectralFeedback
