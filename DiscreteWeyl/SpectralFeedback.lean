import Mathlib.Data.Real.Basic
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Basic
import Mathlib.Tactic
namespace DiscreteWeyl.SpectralFeedback
structure SpectralAlgebra (M : Type*) [Ring M] [Algebra ℝ M] where
U : M
V : M
W : M
partition_of_unity : U + V + W = 1
U_idem : U * U = U
V_idem : V * V = V
W_idem : W * W = W
UV_orth : U * V = 0
VU_orth : V * U = 0
UW_orth : U * W = 0
WU_orth : W * U = 0
VW_orth : V * W = 0
WV_orth : W * V = 0
noncomputable def obliqueOp {M : Type*} [Ring M] [Algebra ℝ M] (A : SpectralAlgebra M) : M :=
A.U + ((1 : ℝ) / 5) • A.V - ((1 : ℝ) / 5) • A.W
noncomputable def transitionKernel {M : Type*} [Ring M] [Algebra ℝ M]
(A : SpectralAlgebra M) (s : ℝ) : M :=
s • (1 : M) + (1 - s) • obliqueOp A
theorem modulated_kernel_spectral_form {M : Type*} [Ring M] [Algebra ℝ M]
(A : SpectralAlgebra M) (s : ℝ) :
transitionKernel A s =
A.U + ((1 + 4 * s) / 5) • A.V + ((6 * s - 1) / 5) • A.W := by
unfold transitionKernel obliqueOp
have h1 : (1 : M) = A.U + A.V + A.W := A.partition_of_unity.symm
rw [h1]
simp only [smul_add, smul_sub, smul_smul]
abel_nf
congr 1
· congr 1
· rw [← add_smul]; congr 1; ring
· rw [← add_smul]; congr 1; ring
· rw [← add_smul]; congr 1; ring
theorem curvature_modulated_kernel_commutes {M : Type*} [Ring M] [Algebra ℝ M]
(A : SpectralAlgebra M) (G : M)
(hGU : Commute G A.U) (hGV : Commute G A.V) (s : ℝ) :
Commute G (transitionKernel A s) := by
have hGW : Commute G A.W := by
have hsum : Commute G (A.U + A.V + A.W) := by
rw [A.partition_of_unity]
exact Commute.one_right G
have hUV : Commute G (A.U + A.V) := hGU.add_right hGV
have hsub : Commute G ((A.U + A.V + A.W) - (A.U + A.V)) := hsum.sub_right hUV
have hw_eq : (A.U + A.V + A.W) - (A.U + A.V) = A.W := by abel
rwa [hw_eq] at hsub
rw [modulated_kernel_spectral_form]
exact ((hGU.add_right (hGV.smul_right ((1 + 4 * s) / 5))).add_right
(hGW.smul_right ((6 * s - 1) / 5)))
noncomputable def curvatureRate (α ΔK : ℝ) : ℝ :=
(1 : ℝ) / 6 + ((5 : ℝ) / 6) * Real.tanh (α * ΔK)
theorem flat_curvature_rate (α : ℝ) :
curvatureRate α 0 = (1 : ℝ) / 6 := by
unfold curvatureRate
simp [Real.tanh_zero]
theorem curvature_rate_in_semigroup_band {α ΔK : ℝ} (hpos : 0 ≤ α * ΔK) :
(1 : ℝ) / 16 < curvatureRate α ΔK ∧ curvatureRate α ΔK < 1 := by
unfold curvatureRate
have h_tanh_ge : 0 ≤ Real.tanh (α * ΔK) := Real.tanh_nonneg.mpr hpos
have h_tanh_lt : Real.tanh (α * ΔK) < 1 := Real.tanh_lt_one (α * ΔK)
constructor <;> linarith
end DiscreteWeyl.SpectralFeedback
