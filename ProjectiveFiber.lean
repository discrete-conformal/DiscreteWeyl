import Mathlib.Data.ZMod.Basic
import Mathlib.Data.List.Basic
import Mathlib.Data.Real.Basic
import Mathlib.Data.Real.Irrational
import Mathlib.Tactic

namespace DiscreteWeyl.ProjectiveFiber

-- ============================================================================
-- 1. FINITE CYCLIC PROJECTIVE FIBER (`Z × ZMod N`)
-- ============================================================================

def modChordDist {N : ℕ} [NeZero N] (a b : ZMod N) : ℕ :=
  let diff := (a - b).val
  min diff (N - diff)

structure CellState (N : ℕ) where
  load : ℤ
  vel : ℤ
  clockPhase : ZMod N
  defectRay : ZMod N
  journal : List (ZMod N)
  deriving DecidableEq, Repr

def fiberSurge {N : ℕ} (δr : ℤ) (s : CellState N) : CellState N :=
  { s with load := s.load + δr }

def localStep {N : ℕ} [NeZero N] (ω : ZMod N) (δ_nov : ℕ) (netFlux : ℤ) (s : CellState N) :
    CellState N :=
  let vel' := s.vel + netFlux
  let load' := s.load + vel'
  let clock' := s.clockPhase + ω
  let headRay := s.journal.headD s.defectRay
  let journal' :=
    if modChordDist s.defectRay headRay > δ_nov then
      s.defectRay :: s.journal
    else
      s.journal
  { load := load'
    vel := vel'
    clockPhase := clock'
    defectRay := s.defectRay
    journal := journal' }

theorem modChordDist_symm {N : ℕ} [NeZero N] (a b : ZMod N) :
    modChordDist a b = modChordDist b a := by
  unfold modChordDist
  by_cases h : a = b
  · subst h; simp
  · have hsub : (b - a).val = N - (a - b).val := by
      have hne : a - b ≠ 0 := sub_ne_zero.mpr h
      rw [← neg_sub a b, ZMod.neg_val]
      simp [hne]
    rw [hsub]
    have hlt : (a - b).val < N := ZMod.val_lt (a - b)
    dsimp only
    omega

theorem skew_seam_conservation (r_i r_j v_i v_j flux : ℤ) :
    let v_i' := v_i - flux
    let v_j' := v_j + flux
    (r_i + v_i') + (r_j + v_j') = (r_i + v_i) + (r_j + v_j) := by
  dsimp only
  ring

theorem clock_surge_invariance {N : ℕ} [NeZero N] (ω : ZMod N) (δ_nov : ℕ)
    (netFlux δr : ℤ) (s : CellState N) :
    (localStep ω δ_nov netFlux (fiberSurge δr s)).clockPhase =
    (localStep ω δ_nov netFlux s).clockPhase := by
  rfl

theorem journal_surge_invariance {N : ℕ} [NeZero N] (ω : ZMod N) (δ_nov : ℕ)
    (netFlux δr : ℤ) (s : CellState N) :
    (localStep ω δ_nov netFlux (fiberSurge δr s)).journal =
    (localStep ω δ_nov netFlux s).journal := by
  rfl

theorem journal_append_only {N : ℕ} [NeZero N] (ω : ZMod N) (δ_nov : ℕ)
    (netFlux : ℤ) (s : CellState N) :
    (localStep ω δ_nov netFlux s).journal = s.journal ∨
    (localStep ω δ_nov netFlux s).journal = s.defectRay :: s.journal := by
  unfold localStep
  dsimp only
  split_ifs
  · exact Or.inr rfl
  · exact Or.inl rfl

-- ============================================================================
-- 2. CONTINUOUS IRRATIONAL CIRCLE FIBER (`Z × ℝ/ℤ`)
--    Matches `CausalNodeFiber` in `python/unified_substrate_demo.py`
-- ============================================================================

/-- Circular chord distance on the unit circle `ℝ / ℤ` for representatives in `[0, 1)`. -/
noncomputable def circleChordDist (a b : ℝ) : ℝ :=
  let diff := |a - b|
  min diff (1 - diff)

theorem circleChordDist_symm (a b : ℝ) :
    circleChordDist a b = circleChordDist b a := by
  unfold circleChordDist
  rw [abs_sub_comm]

/-- Continuous irrational projective fiber state matching `CausalNodeFiber`.
`load : ℤ` absorbs arbitrary amplitude surges while `clockPhase : ℝ` advances
by an irrational rotation `ω` modulo `1`. -/
structure IrrationalFiberState where
  load : ℤ
  vel : ℤ
  clockPhase : ℝ
  defectRay : ℝ
  journal : List ℝ

def irrFiberSurge (δr : ℤ) (s : IrrationalFiberState) : IrrationalFiberState :=
  { s with load := s.load + δr }

noncomputable def irrLocalStep (ω δ_nov : ℝ) (netFlux : ℤ) (newRay : ℝ)
    (s : IrrationalFiberState) : IrrationalFiberState :=
  let vel' := s.vel + netFlux
  let load' := s.load + vel'
  let clock' := Int.fract (s.clockPhase + ω)
  let headRay := s.journal.headD s.defectRay
  let journal' :=
    if circleChordDist newRay headRay > δ_nov then
      newRay :: s.journal
    else
      s.journal
  { load := load'
    vel := vel'
    clockPhase := clock'
    defectRay := newRay
    journal := journal' }

/-- Exact surge invariance of the continuous circle clock under unbounded `ℤ` load shocks. -/
theorem irr_clock_surge_invariance (ω δ_nov : ℝ) (netFlux δr : ℤ) (newRay : ℝ)
    (s : IrrationalFiberState) :
    (irrLocalStep ω δ_nov netFlux newRay (irrFiberSurge δr s)).clockPhase =
    (irrLocalStep ω δ_nov netFlux newRay s).clockPhase := by
  rfl

/-- Exact surge invariance of the append-only novelty journal under unbounded `ℤ` load shocks. -/
theorem irr_journal_surge_invariance (ω δ_nov : ℝ) (netFlux δr : ℤ) (newRay : ℝ)
    (s : IrrationalFiberState) :
    (irrLocalStep ω δ_nov netFlux newRay (irrFiberSurge δr s)).journal =
    (irrLocalStep ω δ_nov netFlux newRay s).journal := by
  rfl

/-- Append-only monotonicity of the continuous novelty journal. -/
theorem irr_journal_append_only (ω δ_nov : ℝ) (netFlux : ℤ) (newRay : ℝ)
    (s : IrrationalFiberState) :
    (irrLocalStep ω δ_nov netFlux newRay s).journal = s.journal ∨
    (irrLocalStep ω δ_nov netFlux newRay s).journal = newRay :: s.journal := by
  unfold irrLocalStep
  dsimp only
  split_ifs
  · exact Or.inr rfl
  · exact Or.inl rfl

/-- Irrational Non-Closure Theorem ("The 137-Gap" / Anti-Locking):
For any irrational winding frequency `ω` (`Irrational ω`) and any positive step
count `n > 0`, the accumulated phase advance `n * ω` is never an integer `m : ℤ`.
Consequently, `clockPhase + n * ω` never closes back onto `clockPhase` modulo `1`. -/
theorem irr_clock_never_locks {ω : ℝ} (hω : Irrational ω) {n : ℕ} (hn : 0 < n) (m : ℤ) :
    (n : ℝ) * ω ≠ (m : ℝ) := by
  intro h_eq
  have hn_ne : (n : ℝ) ≠ 0 := Nat.cast_ne_zero.mpr (Nat.ne_of_gt hn)
  apply hω
  refine ⟨(m : ℚ) / (n : ℚ), ?_⟩
  push_cast
  rw [div_eq_iff hn_ne, mul_comm, h_eq]

/-- Corollary: `Int.fract (θ + n * ω) ≠ Int.fract θ` for all `n > 0` when `Irrational ω`. -/
theorem irr_fract_orbit_injective {ω : ℝ} (hω : Irrational ω) (θ : ℝ) {n : ℕ} (hn : 0 < n) :
    Int.fract (θ + (n : ℝ) * ω) ≠ Int.fract θ := by
  intro h_fract
  rw [Int.fract_eq_fract] at h_fract
  obtain ⟨m, hm⟩ := h_fract
  have h_diff : (n : ℝ) * ω = (m : ℝ) := by linarith
  exact irr_clock_never_locks hω hn m h_diff

end DiscreteWeyl.ProjectiveFiber
