import Mathlib.Data.Real.Sqrt
import Mathlib.Tactic

namespace DiscreteWeyl.ConformalMetric

noncomputable def weylEdge (ra rb : ℝ) : ℝ := Real.sqrt (ra * rb)

theorem weyl_cross_ratio_real {ra rb rc rd : ℝ}
    (ha : 0 ≤ ra) (hb : 0 ≤ rb) (hc : 0 ≤ rc) (hd : 0 ≤ rd) :
    weylEdge ra rb * weylEdge rc rd = weylEdge ra rc * weylEdge rb rd := by
  have _ := hd
  unfold weylEdge
  rw [← Real.sqrt_mul (mul_nonneg ha hb), ← Real.sqrt_mul (mul_nonneg ha hc)]
  congr 1; ring

lemma sqrt_lt_two_sqrt {x y : ℝ} (hx : 0 ≤ x) (hy : 0 < y) (hxy : x < 4 * y) :
    Real.sqrt x < 2 * Real.sqrt y := by
  have _ := hy
  have hsq : Real.sqrt x < Real.sqrt (4 * y) := Real.sqrt_lt_sqrt hx hxy
  have h4 : Real.sqrt (4 * y) = 2 * Real.sqrt y := by
    rw [show (4 : ℝ) * y = 2 ^ 2 * y by norm_num, Real.sqrt_mul (by norm_num),
      Real.sqrt_sq (by norm_num)]
  linarith

theorem luo_weyl_triangle_inequality {ru rv rw : ℝ}
    (hu : 0 < ru) (hv : 0 < rv) (hw : 0 < rw)
    (hgrad_u : ru < 4 * rv) (hgrad_w : rw < 4 * rv) :
    weylEdge ru rw < weylEdge ru rv + weylEdge rv rw := by
  unfold weylEdge
  rw [Real.sqrt_mul hu.le rw, Real.sqrt_mul hu.le rv, Real.sqrt_mul hv.le rw]
  have hsu : 0 < Real.sqrt ru := Real.sqrt_pos.mpr hu
  have hsv : 0 < Real.sqrt rv := Real.sqrt_pos.mpr hv
  have hsw : 0 < Real.sqrt rw := Real.sqrt_pos.mpr hw
  have h1 : Real.sqrt ru < 2 * Real.sqrt rv := sqrt_lt_two_sqrt hu.le hv hgrad_u
  have h2 : Real.sqrt rw < 2 * Real.sqrt rv := sqrt_lt_two_sqrt hw.le hv hgrad_w
  have m1 : Real.sqrt ru * Real.sqrt rw < (2 * Real.sqrt rv) * Real.sqrt rw :=
    mul_lt_mul_of_pos_right h1 hsw
  have m2 : Real.sqrt rw * Real.sqrt ru < (2 * Real.sqrt rv) * Real.sqrt ru :=
    mul_lt_mul_of_pos_right h2 hsu
  nlinarith

theorem luo_weyl_full_metric_triangle {r_min r_max ru rv rw : ℝ}
    (hpos : 0 < r_min)
    (hmin_u : r_min ≤ ru) (hmin_v : r_min ≤ rv) (hmin_w : r_min ≤ rw)
    (hmax_u : ru ≤ r_max) (hmax_v : rv ≤ r_max) (hmax_w : rw ≤ r_max)
    (hgrad : r_max < 4 * r_min) :
    weylEdge ru rw < weylEdge ru rv + weylEdge rv rw ∧
    weylEdge ru rv < weylEdge ru rw + weylEdge rw rv ∧
    weylEdge rv rw < weylEdge rv ru + weylEdge ru rw := by
  have hu : 0 < ru := lt_of_lt_of_le hpos hmin_u
  have hv : 0 < rv := lt_of_lt_of_le hpos hmin_v
  have hw : 0 < rw := lt_of_lt_of_le hpos hmin_w
  exact ⟨luo_weyl_triangle_inequality hu hv hw (by linarith) (by linarith),
         luo_weyl_triangle_inequality hu hw hv (by linarith) (by linarith),
         luo_weyl_triangle_inequality hv hu hw (by linarith) (by linarith)⟩

noncomputable def normalizedVertexScale (v₀ rate : ℝ) : ℝ :=
  1 / Real.sqrt (v₀ + rate)

theorem ema_commit_rate_in_unit_interval
    {γ ρ_prev ΔV : ℝ}
    (hγ₀ : 0 ≤ γ) (hγ₁ : γ ≤ 1)
    (hρ₀ : 0 ≤ ρ_prev) (hρ₁ : ρ_prev ≤ 1)
    (hΔ₀ : 0 ≤ ΔV) (hΔ₁ : ΔV ≤ 1) :
    let ρ_next := (1 - γ) * ρ_prev + γ * ΔV
    0 ≤ ρ_next ∧ ρ_next ≤ 1 := by
  intro ρ_next
  have h1m : 0 ≤ 1 - γ := by linarith
  constructor
  · dsimp [ρ_next]; nlinarith
  · dsimp [ρ_next]; nlinarith

theorem all_time_commit_rate_preserves_weyl_metric
    {v₀ ρu ρv ρw : ℝ} (hv₀ : (1 : ℝ) / 15 < v₀)
    (hu₀ : 0 ≤ ρu) (hu₁ : ρu ≤ 1)
    (hv₀' : 0 ≤ ρv) (hv₁ : ρv ≤ 1)
    (hw₀ : 0 ≤ ρw) (hw₁ : ρw ≤ 1) :
    let ru := normalizedVertexScale v₀ ρu
    let rv := normalizedVertexScale v₀ ρv
    let rw := normalizedVertexScale v₀ ρw
    weylEdge ru rw < weylEdge ru rv + weylEdge rv rw ∧
    weylEdge ru rv < weylEdge ru rw + weylEdge rw rv ∧
    weylEdge rv rw < weylEdge rv ru + weylEdge ru rw := by
  intro ru rv rw
  have hv₀_pos : 0 < v₀ := by linarith
  have hden_max : 0 < v₀ + 1 := by linarith
  set r_min := normalizedVertexScale v₀ 1
  set r_max := normalizedVertexScale v₀ 0
  have hs_min : 0 < Real.sqrt (v₀ + 0) := Real.sqrt_pos.mpr (by linarith)
  have hs_max : 0 < Real.sqrt (v₀ + 1) := Real.sqrt_pos.mpr hden_max
  have hr_pos : 0 < r_min := by
    dsimp [r_min, normalizedVertexScale]; exact one_div_pos.mpr hs_max
  have hbound : ∀ {ρ : ℝ}, 0 ≤ ρ → ρ ≤ 1 →
      r_min ≤ normalizedVertexScale v₀ ρ ∧ normalizedVertexScale v₀ ρ ≤ r_max := by
    intro ρ hlo hhi
    have hden_ρ : 0 < v₀ + ρ := by linarith
    dsimp [r_min, r_max, normalizedVertexScale]
    exact ⟨one_div_le_one_div_of_le (Real.sqrt_pos.mpr hden_ρ) (Real.sqrt_le_sqrt (by linarith)),
           one_div_le_one_div_of_le hs_min (Real.sqrt_le_sqrt (by linarith))⟩
  have hgrad : r_max < 4 * r_min := by
    dsimp [r_max, r_min, normalizedVertexScale]
    have hsq : Real.sqrt (v₀ + 1) < 4 * Real.sqrt (v₀ + 0) := by
      have h4 : 4 * Real.sqrt (v₀ + 0) = Real.sqrt (16 * (v₀ + 0)) := by
        rw [show (16 : ℝ) = 4 ^ 2 by norm_num, Real.sqrt_mul (by norm_num),
          Real.sqrt_sq (by norm_num)]
      rw [h4]; exact Real.sqrt_lt_sqrt (by linarith) (by linarith)
    have hprod : 1 < (4 * (1 / Real.sqrt (v₀ + 1))) * Real.sqrt (v₀ + 0) := by
      have hmul : (4 * (1 / Real.sqrt (v₀ + 1))) * Real.sqrt (v₀ + 0) =
          (4 * Real.sqrt (v₀ + 0)) / Real.sqrt (v₀ + 1) := by ring
      rw [hmul, one_lt_div hs_max]; exact hsq
    calc
      1 / Real.sqrt (v₀ + 0)
        < ((4 * (1 / Real.sqrt (v₀ + 1))) * Real.sqrt (v₀ + 0)) / Real.sqrt (v₀ + 0) :=
          div_lt_div_of_pos_right hprod hs_min
      _ = 4 * (1 / Real.sqrt (v₀ + 1)) := mul_div_cancel_right₀ _ hs_min.ne'
  exact luo_weyl_full_metric_triangle hr_pos
    (hbound hu₀ hu₁).1 (hbound hv₀' hv₁).1 (hbound hw₀ hw₁).1
    (hbound hu₀ hu₁).2 (hbound hv₀' hv₁).2 (hbound hw₀ hw₁).2 hgrad

structure ClosedTriangulatedSurface where
  V : Nat
  E : Nat
  faces : List Unit
  closed : 3 * faces.length = 2 * E

def eulerChar (M : ClosedTriangulatedSurface) : Int :=
  (M.V : Int) - (M.E : Int) + (M.faces.length : Int)

def totalYamabeCurvature (M : ClosedTriangulatedSurface) : Int :=
  2 * (M.V : Int) - (M.faces.length : Int)

theorem discrete_gauss_bonnet (M : ClosedTriangulatedSurface) :
    totalYamabeCurvature M = 2 * eulerChar M := by
  unfold totalYamabeCurvature eulerChar
  have hclosed : (3 * M.faces.length : Int) = (2 * M.E : Int) := by exact_mod_cast M.closed
  omega

theorem sphere_gauss_bonnet_4pi (M : ClosedTriangulatedSurface) (hsphere : eulerChar M = 2) :
    totalYamabeCurvature M = 4 := by
  rw [discrete_gauss_bonnet M, hsphere]; rfl

end DiscreteWeyl.ConformalMetric
