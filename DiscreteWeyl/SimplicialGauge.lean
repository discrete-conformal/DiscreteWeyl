import Mathlib.Algebra.Group.Basic
import Mathlib.LinearAlgebra.Matrix.Trace
import Mathlib.Tactic

namespace DiscreteWeyl.SimplicialGauge

structure Z2Simplex2 where
  φ₀ : Bool
  φ₁ : Bool
  φ₂ : Bool
  σ₀₁ : Bool
  σ₁₂ : Bool
  σ₂₀ : Bool
  deriving DecidableEq, Repr

def d0_01 (s : Z2Simplex2) : Bool := xor s.φ₀ s.φ₁
def d0_12 (s : Z2Simplex2) : Bool := xor s.φ₁ s.φ₂
def d0_20 (s : Z2Simplex2) : Bool := xor s.φ₂ s.φ₀

def z2Curvature (s : Z2Simplex2) : Bool :=
  xor s.σ₀₁ (xor s.σ₁₂ s.σ₂₀)

def z2GaugeTransformedCurv (s : Z2Simplex2) : Bool :=
  xor (xor s.σ₀₁ (d0_01 s)) (xor (xor s.σ₁₂ (d0_12 s)) (xor s.σ₂₀ (d0_20 s)))

def stepCounter (agree chi : Bool) (v : Nat) : Nat :=
  if agree && !chi then v + 1 else v

theorem d1_d0_nilpotent (s : Z2Simplex2) :
    xor (d0_01 s) (xor (d0_12 s) (d0_20 s)) = false := by
  cases s with | mk p₀ p₁ p₂ _ _ _ => cases p₀ <;> cases p₁ <;> cases p₂ <;> rfl

theorem z2_gauge_orbit_commit_invariance (agree : Bool) (s : Z2Simplex2) (v : Nat) :
    stepCounter agree (z2GaugeTransformedCurv s) v =
    stepCounter agree (z2Curvature s) v := by
  have hcurv : z2GaugeTransformedCurv s = z2Curvature s := by
    cases s with
    | mk p₀ p₁ p₂ e₀₁ e₁₂ e₂₀ =>
      cases p₀ <;> cases p₁ <;> cases p₂ <;> cases e₀₁ <;> cases e₁₂ <;> cases e₂₀ <;> rfl
  rw [hcurv]

structure Z2Simplex3 where
  e₀₁ : Bool
  e₀₂ : Bool
  e₀₃ : Bool
  e₁₂ : Bool
  e₁₃ : Bool
  e₂₃ : Bool
  deriving DecidableEq, Repr

def z2Face₀ (t : Z2Simplex3) : Bool := xor t.e₁₂ (xor t.e₂₃ t.e₁₃)
def z2Face₁ (t : Z2Simplex3) : Bool := xor t.e₀₂ (xor t.e₂₃ t.e₀₃)
def z2Face₂ (t : Z2Simplex3) : Bool := xor t.e₀₁ (xor t.e₁₃ t.e₀₃)
def z2Face₃ (t : Z2Simplex3) : Bool := xor t.e₀₁ (xor t.e₁₂ t.e₀₂)

theorem z2_bianchi_3d_simplex (t : Z2Simplex3) :
    xor (z2Face₀ t) (xor (z2Face₁ t) (xor (z2Face₂ t) (z2Face₃ t))) = false := by
  cases t with
  | mk a b c d e f =>
    cases a <;> cases b <;> cases c <;> cases d <;> cases e <;> cases f <;> rfl

structure NonAbelianSimplex2 (G : Type*) [Group G] where
  U₀₁ : G
  U₁₂ : G
  U₂₀ : G

def gaugeTransform2 {G : Type*} [Group G] (g₀ g₁ g₂ : G) (s : NonAbelianSimplex2 G) :
    NonAbelianSimplex2 G where
  U₀₁ := g₀ * s.U₀₁ * g₁⁻¹
  U₁₂ := g₁ * s.U₁₂ * g₂⁻¹
  U₂₀ := g₂ * s.U₂₀ * g₀⁻¹

def wilsonLoop {G : Type*} [Group G] (s : NonAbelianSimplex2 G) : G :=
  s.U₀₁ * s.U₁₂ * s.U₂₀

theorem wilsonLoop_gauge_transform {G : Type*} [Group G]
    (g₀ g₁ g₂ : G) (s : NonAbelianSimplex2 G) :
    wilsonLoop (gaugeTransform2 g₀ g₁ g₂ s) = g₀ * wilsonLoop s * g₀⁻¹ := by
  unfold wilsonLoop gaugeTransform2
  group

theorem wilsonTrace_gauge_invariant {n : Type*} [Fintype n] [DecidableEq n]
    {R : Type*} [CommRing R]
    (g₀ W : Matrix n n R) (hg₀ : IsUnit g₀) :
    Matrix.trace (g₀ * W * (↑hg₀.unit⁻¹ : Matrix n n R)) = Matrix.trace W := by
  have hinv : (↑hg₀.unit⁻¹ : Matrix n n R) * g₀ = 1 :=
    Units.inv_mul_of_eq hg₀.unit_spec.symm
  rw [Matrix.trace_mul_cycle, hinv, Matrix.one_mul]

theorem center_cocycle_invariance {G : Type*} [Group G] (s : NonAbelianSimplex2 G)
    (z₀₁ z₁₂ z₂₀ : G)
    (hz₁₂ : Commute z₁₂ s.U₀₁)
    (hz₂₀ : Commute z₂₀ (s.U₀₁ * s.U₁₂))
    (hprod : z₀₁ * z₁₂ * z₂₀ = 1) :
    (z₀₁ * s.U₀₁) * (z₁₂ * s.U₁₂) * (z₂₀ * s.U₂₀) = wilsonLoop s := by
  unfold wilsonLoop
  calc
    (z₀₁ * s.U₀₁) * (z₁₂ * s.U₁₂) * (z₂₀ * s.U₂₀)
      = z₀₁ * (s.U₀₁ * z₁₂) * s.U₁₂ * z₂₀ * s.U₂₀ := by group
    _ = z₀₁ * (z₁₂ * s.U₀₁) * s.U₁₂ * z₂₀ * s.U₂₀ := by rw [hz₁₂.eq]
    _ = (z₀₁ * z₁₂) * ((s.U₀₁ * s.U₁₂) * z₂₀) * s.U₂₀ := by group
    _ = (z₀₁ * z₁₂) * (z₂₀ * (s.U₀₁ * s.U₁₂)) * s.U₂₀ := by rw [hz₂₀.eq]
    _ = (z₀₁ * z₁₂ * z₂₀) * (s.U₀₁ * s.U₁₂ * s.U₂₀) := by group
    _ = 1 * (s.U₀₁ * s.U₁₂ * s.U₂₀) := by rw [hprod]
    _ = s.U₀₁ * s.U₁₂ * s.U₂₀ := one_mul _

structure NonAbelianSimplex3 (G : Type*) [Group G] where
  U₀₁ : G
  U₀₂ : G
  U₀₃ : G
  U₁₂ : G
  U₁₃ : G
  U₂₃ : G

def loop₁₂₃ {G : Type*} [Group G] (t : NonAbelianSimplex3 G) : G := t.U₁₂ * t.U₂₃ * t.U₁₃⁻¹
def loop₀₁₃ {G : Type*} [Group G] (t : NonAbelianSimplex3 G) : G := t.U₀₁ * t.U₁₃ * t.U₀₃⁻¹
def loop₀₃₂ {G : Type*} [Group G] (t : NonAbelianSimplex3 G) : G := t.U₀₃ * t.U₂₃⁻¹ * t.U₀₂⁻¹
def loop₀₂₁ {G : Type*} [Group G] (t : NonAbelianSimplex3 G) : G := t.U₀₂ * t.U₁₂⁻¹ * t.U₀₁⁻¹

theorem nonabelian_bianchi_3d_simplex {G : Type*} [Group G] (t : NonAbelianSimplex3 G) :
    (t.U₀₁ * loop₁₂₃ t * t.U₀₁⁻¹) * loop₀₁₃ t * loop₀₃₂ t * loop₀₂₁ t = 1 := by
  unfold loop₁₂₃ loop₀₁₃ loop₀₃₂ loop₀₂₁
  group

end DiscreteWeyl.SimplicialGauge
