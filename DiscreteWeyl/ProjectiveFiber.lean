import Mathlib.Data.ZMod.Basic
import Mathlib.Data.List.Basic
import Mathlib.Tactic
namespace DiscreteWeyl.ProjectiveFiber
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
end DiscreteWeyl.ProjectiveFiber
