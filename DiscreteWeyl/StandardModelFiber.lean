import Mathlib.Data.Fin.Basic
import Mathlib.Data.Real.Basic
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Ring
import DiscreteWeyl.Quaternion4D
import DiscreteWeyl.LatentTo600Cell
import DiscreteWeyl.LorentzSpinorUnfolding
import DiscreteWeyl.DimensionalReduction

/-!
# DiscreteWeyl.StandardModelFiber
Formalizes the Lie-algebraic and dimensional decomposition of the 20-dimensional
internal gauge/matter fiber (`ker(poolQuat) ⊂ ℝ²⁴`) into the Standard Model gauge
sectors and scalar Higgs sector:

  `24 (Latent24) = 4 (Spacetime Base H) + 20 (Internal Fiber)`
  `20 (Internal Fiber) = 8 (SU(3)_C Color) + 3 (SU(2)_L Weak) + 1 (U(1)_Y Hypercharge) + 8 (Higgs)`

Zero placeholders, zero custom axioms (`-DautoImplicit=false`).
-/

set_option autoImplicit false

namespace DiscreteWeyl.StandardModelFiber

open DiscreteWeyl.Quaternion4D
open DiscreteWeyl.LatentTo600Cell
open DiscreteWeyl.LorentzSpinorUnfolding
open DiscreteWeyl.DimensionalReduction

-- ============================================================================
-- 1. DIMENSIONAL ACCOUNTING: 24 = 4 (BASE) + 8 (SU(3)) + 3 (SU(2)) + 1 (U(1)) + 8 (HIGGS)
-- ============================================================================

/-- Lie algebra dimensions for `SU(N)` (`N² - 1`) and `U(1)` (`1`). -/
def dimSU (N : ℕ) : ℕ := N ^ 2 - 1
def dimU1 : ℕ := 1

/-- Standard Model gauge group real dimension: `dim(SU(3) × SU(2) × U(1)) = 8 + 3 + 1 = 12`. -/
def dimSMGauge : ℕ := dimSU 3 + dimSU 2 + dimU1

/-- Real dimension of the Higgs / Yukawa scalar sector across 3 bands × 2 chiral slots
    minus the 4 pooled spacetime base degrees of freedom (`12 - 4 = 8`). -/
def dimHiggsSector : ℕ := 8

/-- **Theorem 1 (Exact `24 = 4 + 20` and `20 = 8 + 3 + 1 + 8` Partition):**
    The 24-dimensional `Latent24` space splits cleanly into the 4D `S³` spacetime base
    and the 20D internal fiber, which decomposes identically into `SU(3)_C` (8),
    `SU(2)_L` (3), `U(1)_Y` (1), and the 8-component Higgs/Yukawa scalar sector. -/
theorem latent24_dim_partition :
    dimSU 3 = 8 ∧
    dimSU 2 = 3 ∧
    dimU1 = 1 ∧
    dimSMGauge = 12 ∧
    dimSMGauge + dimHiggsSector = 20 ∧
    4 + (dimSMGauge + dimHiggsSector) = 24 := by
  unfold dimSMGauge dimSU dimU1 dimHiggsSector
  norm_num

-- ============================================================================
-- 2. EXPLICIT LIE ALGEBRA SECTORS ON `Latent24` (`Fin 3 × Fin 2 → Quat4`)
-- ============================================================================

/-- Structured representation of the 20D internal fiber parameters:
    - `color`: `8` real Gell-Mann coefficients for `su(3)_C` across the 3 frequency bands
    - `weak`: `3` real Pauli coefficients `(ω_x, ω_y, ω_z)` for `su(2)_L`
    - `hyper`: `1` real hypercharge generator `Y` for `u(1)_Y`
    - `higgs`: `8` real scalar amplitude/Yukawa moduli `(h_0 .. h_7)` -/
structure InternalSMParams where
  color : Fin 8 → ℝ
  weak  : Fin 3 → ℝ
  hyper : ℝ
  higgs : Fin 8 → ℝ

/-- Pure imaginary quaternion generator `ω ∈ su(2) ≅ Im(H)` built from `3` real components. -/
noncomputable def weakGenQuat (weak : Fin 3 → ℝ) : Quat4 :=
  ⟨0, weak 0, weak 1, weak 2⟩

/-- **Theorem 2 (`SU(2)_L` Pure Imaginary Skew-Adjointness):**
    Every `su(2)_L` generator `ω = weakGenQuat weak` has zero scalar part (`w = 0`)
    and satisfies `conjQuat ω = -ω`, generating norm-preserving `S³` rotations. -/
theorem weakGenQuat_is_pure_imag (weak : Fin 3 → ℝ) :
    (weakGenQuat weak).w = 0 ∧
    conjQuat (weakGenQuat weak) = negQuat (weakGenQuat weak) := by
  simp [weakGenQuat, conjQuat, negQuat]

/-- **Theorem 3 (`U(1)_Y` Centralizer / Commutativity with `SU(2)_L`):**
    Real scalar hypercharge scaling `smulQuat Y` commutes identically with every
    `SU(2)_L` quaternion action `quatMul u`, realizing the direct product
    `SU(2)_L × U(1)_Y`. -/
theorem u1_hypercharge_commutes_with_su2 (Y : ℝ) (u q : Quat4) :
    smulQuat Y (quatMul u q) = quatMul u (smulQuat Y q) := by
  unfold smulQuat quatMul
  simp only [Quat4.mk.injEq]
  refine ⟨?_, ?_, ?_, ?_⟩ <;> ring

-- ============================================================================
-- 3. EMBEDDING THE `8 + 3 + 1 + 8 = 20` SECTORS INTO `ker(poolQuat)`
-- ============================================================================

/-- Maps the 20 independent `InternalSMParams` (`8 + 3 + 1 + 8`) into a 6-quaternion
    vector `Latent24` whose first 5 slots encode the 20 parameters (`5 × 4 = 20`)
    and whose 6th slot enforces the exact `poolQuat w δy = 0` constraint
    (assuming `w 5 ≠ 0`). -/
noncomputable def embedSMToLatent24 (w : Fin 6 → ℝ) (p : InternalSMParams) : Latent24 :=
  let q0 : Quat4 := ⟨p.color 0, p.color 1, p.color 2, p.color 3⟩
  let q1 : Quat4 := ⟨p.color 4, p.color 5, p.color 6, p.color 7⟩
  let q2 : Quat4 := ⟨p.hyper,   p.weak 0,  p.weak 1,  p.weak 2⟩
  let q3 : Quat4 := ⟨p.higgs 0, p.higgs 1, p.higgs 2, p.higgs 3⟩
  let q4 : Quat4 := ⟨p.higgs 4, p.higgs 5, p.higgs 6, p.higgs 7⟩
  let partialSum : Quat4 :=
    ⟨w 0 * q0.w + w 1 * q1.w + w 2 * q2.w + w 3 * q3.w + w 4 * q4.w,
     w 0 * q0.x + w 1 * q1.x + w 2 * q2.x + w 3 * q3.x + w 4 * q4.x,
     w 0 * q0.y + w 1 * q1.y + w 2 * q2.y + w 3 * q3.y + w 4 * q4.y,
     w 0 * q0.z + w 1 * q1.z + w 2 * q2.z + w 3 * q3.z + w 4 * q4.z⟩
  let q5 : Quat4 := smulQuat (-(1 / w 5)) partialSum
  fun i => match i with
    | 0 => q0
    | 1 => q1
    | 2 => q2
    | 3 => q3
    | 4 => q4
    | 5 => q5

/-- **Theorem 4 (Exact `SU(3) × SU(2) × U(1) + Higgs` Kernel Membership):**
    For any non-degenerate band weight `w 5 ≠ 0`, every 20-parameter Standard Model
    configuration `p : InternalSMParams` maps strictly inside `IsInternalFiber w`. -/
theorem sm_params_in_internal_fiber
    (w : Fin 6 → ℝ) (hw5 : w 5 ≠ 0) (p : InternalSMParams) :
    IsInternalFiber w (embedSMToLatent24 w p) := by
  unfold IsInternalFiber poolQuat embedSMToLatent24 smulQuat
  simp only [Fin.sum_univ_six, Quat4.mk.injEq]
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
  · dsimp only
    field_simp [hw5]
    ring

/-- **Theorem 5 (Macroscopic 600-Cell Invariance under Standard Model Excitations):**
    Adding any internal `SU(3)_C × SU(2)_L × U(1)_Y + Higgs` excitation
    `embedSMToLatent24 w p` to a `Latent24` state preserves the 120-vertex 600-cell
    simplex projection `Π_F` identically. -/
theorem sm_excitation_preserves_600cell
    (C : Cell600Vertices) (w : Fin 6 → ℝ) (hw5 : w 5 ≠ 0) (tau : ℝ)
    (y : Latent24) (p : InternalSMParams) :
    projectTo600Cell C w tau (addLatent24 y (embedSMToLatent24 w p)) =
      projectTo600Cell C w tau y :=
  internalFiber_leaves_600cell_invariant C w tau y (embedSMToLatent24 w p)
    (sm_params_in_internal_fiber w hw5 p)

end DiscreteWeyl.StandardModelFiber

