import Mathlib.Data.Fin.Basic
import Mathlib.Data.Real.Basic
import Mathlib.Tactic.Ring
import DiscreteWeyl.Quaternion4D
import DiscreteWeyl.LatentTo600Cell

/-!
# DiscreteWeyl.DimensionalReduction
Formalizes the `24D → 4D` Kaluza–Klein / projective decomposition
`ℝ²⁴ = ker(poolQuat) [20D Internal Fiber] ⊕ ℍ [4D Macroscopic Base]`
and proves left `SU(2) / 2I` closure and `600`-cell projection invariance.

Zero placeholders, zero custom axioms (`-DautoImplicit=false`).
-/

set_option autoImplicit false

namespace DiscreteWeyl.DimensionalReduction

open DiscreteWeyl.Quaternion4D
open DiscreteWeyl.LatentTo600Cell

/-- Componentwise addition on `Latent24 = Fin 6 → Quat4`. -/
noncomputable def addLatent24 (y₁ y₂ : Latent24) : Latent24 :=
  fun k => ⟨(y₁ k).w + (y₂ k).w, (y₁ k).x + (y₂ k).x,
            (y₁ k).y + (y₂ k).y, (y₁ k).z + (y₂ k).z⟩

/-- Internal 20D gauge/matter excitation fiber: perturbations `δy ∈ ℝ²⁴`
    whose weighted 4D macroscopic projection vanishes (`poolQuat w δy = 0`). -/
def IsInternalFiber (w : Fin 6 → ℝ) (δy : Latent24) : Prop :=
  poolQuat w δy = ⟨0, 0, 0, 0⟩

/-- **Theorem 1 (20D Internal Fiber Invariance under 4D Projection):**
    Adding any internal 20D gauge/matter excitation `δy ∈ ker(poolQuat)` leaves
    the 4D `S³` state ray and 600-cell simplex projection `Π_F` invariant. -/
theorem internalFiber_leaves_600cell_invariant
    (C : Cell600Vertices) (w : Fin 6 → ℝ) (tau : ℝ)
    (y δy : Latent24) (h_ker : IsInternalFiber w δy) :
    projectTo600Cell C w tau (addLatent24 y δy) = projectTo600Cell C w tau y := by
  have h_pool : poolQuat w (addLatent24 y δy) = poolQuat w y := by
    unfold IsInternalFiber at h_ker
    unfold poolQuat at h_ker ⊢
    unfold addLatent24
    simp only [Quat4.mk.injEq] at h_ker ⊢
    rcases h_ker with ⟨hw, hx, hy, hz⟩
    refine ⟨?_, ?_, ?_, ?_⟩
    · calc ∑ k : Fin 6, w k * ((y k).w + (δy k).w)
          = (∑ k : Fin 6, w k * (y k).w) + ∑ k : Fin 6, w k * (δy k).w := by
            simp only [mul_add, Finset.sum_add_distrib]
        _ = ∑ k : Fin 6, w k * (y k).w := by rw [hw, add_zero]
    · calc ∑ k : Fin 6, w k * ((y k).x + (δy k).x)
          = (∑ k : Fin 6, w k * (y k).x) + ∑ k : Fin 6, w k * (δy k).x := by
            simp only [mul_add, Finset.sum_add_distrib]
        _ = ∑ k : Fin 6, w k * (y k).x := by rw [hx, add_zero]
    · calc ∑ k : Fin 6, w k * ((y k).y + (δy k).y)
          = (∑ k : Fin 6, w k * (y k).y) + ∑ k : Fin 6, w k * (δy k).y := by
            simp only [mul_add, Finset.sum_add_distrib]
        _ = ∑ k : Fin 6, w k * (y k).y := by rw [hy, add_zero]
    · calc ∑ k : Fin 6, w k * ((y k).z + (δy k).z)
          = (∑ k : Fin 6, w k * (y k).z) + ∑ k : Fin 6, w k * (δy k).z := by
            simp only [mul_add, Finset.sum_add_distrib]
        _ = ∑ k : Fin 6, w k * (y k).z := by rw [hz, add_zero]
  unfold projectTo600Cell
  simp only [h_pool]

/-- **Theorem 2 (Internal Fiber Preserves `2I` Gauge Symmetry):**
    Left `SU(2) / 2I` rotation preserves the 20D internal fiber subspace. -/
theorem internalFiber_su2_invariant
    (u : Quat4) (w : Fin 6 → ℝ) (δy : Latent24) (h_ker : IsInternalFiber w δy) :
    IsInternalFiber w (actLatent24 u δy) := by
  unfold IsInternalFiber at h_ker ⊢
  rw [poolQuat_left_equivariant, h_ker]
  cases u
  simp [quatMul]

end DiscreteWeyl.DimensionalReduction
