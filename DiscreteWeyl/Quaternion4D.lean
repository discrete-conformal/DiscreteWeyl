import Mathlib.Analysis.InnerProductSpace.PiL2
import Mathlib.Analysis.SpecialFunctions.Trigonometric.Basic
import Mathlib.Data.Real.Basic
import Mathlib.Tactic

open Real InnerProductSpace

namespace DiscreteWeyl.Quaternion4D

noncomputable def geodesicParallelTransport {d : ℕ}
    (v p₀ p₁ : EuclideanSpace ℝ (Fin d)) : EuclideanSpace ℝ (Fin d) :=
  v - (⟪v, p₁⟫_ℝ / (1 + ⟪p₀, p₁⟫_ℝ)) • (p₀ + p₁)

theorem geodesicParallelTransport_tangent {d : ℕ}
    (v p₀ p₁ : EuclideanSpace ℝ (Fin d))
    (hp₀ : ⟪p₀, p₀⟫_ℝ = 1) (hp₁ : ⟪p₁, p₁⟫_ℝ = 1)
    (h_non_anti : 1 + ⟪p₀, p₁⟫_ℝ ≠ 0)
    (hv_tang : ⟪v, p₀⟫_ℝ = 0) :
    ⟪geodesicParallelTransport v p₀ p₁, p₁⟫_ℝ = 0 := by
  have _ := hp₀
  have _ := hv_tang
  unfold geodesicParallelTransport
  rw [inner_sub_left, inner_smul_left, inner_add_left,
      hp₁, RCLike.conj_to_real]
  have h_comm : ⟪p₀, p₁⟫_ℝ + 1 = 1 + ⟪p₀, p₁⟫_ℝ := by ring
  rw [h_comm, div_mul_cancel₀ _ h_non_anti, sub_self]

theorem geodesicParallelTransport_preserves_norm_sq {d : ℕ}
    (v p₀ p₁ : EuclideanSpace ℝ (Fin d))
    (hp₀ : ⟪p₀, p₀⟫_ℝ = 1) (hp₁ : ⟪p₁, p₁⟫_ℝ = 1)
    (h_non_anti : 1 + ⟪p₀, p₁⟫_ℝ ≠ 0)
    (hv_tang : ⟪v, p₀⟫_ℝ = 0) :
    ‖geodesicParallelTransport v p₀ p₁‖ ^ 2 = ‖v‖ ^ 2 := by
  unfold geodesicParallelTransport
  rw [← real_inner_self_eq_norm_sq, ← real_inner_self_eq_norm_sq]
  set c : ℝ := ⟪v, p₁⟫_ℝ / (1 + ⟪p₀, p₁⟫_ℝ)
  have h_sum_norm : ⟪p₀ + p₁, p₀ + p₁⟫_ℝ = 2 * (1 + ⟪p₀, p₁⟫_ℝ) := by
    rw [inner_add_left, inner_add_right, inner_add_right,
        hp₀, hp₁, real_inner_comm p₁ p₀]
    ring
  have h_v_sum : ⟪v, p₀ + p₁⟫_ℝ = ⟪v, p₁⟫_ℝ := by
    rw [inner_add_right, hv_tang, zero_add]
  calc ⟪v - c • (p₀ + p₁), v - c • (p₀ + p₁)⟫_ℝ
      = ⟪v, v⟫_ℝ - 2 * c * ⟪v, p₀ + p₁⟫_ℝ + c ^ 2 * ⟪p₀ + p₁, p₀ + p₁⟫_ℝ := by
          rw [inner_sub_left, inner_sub_right, inner_sub_right,
              inner_smul_left, inner_smul_right, inner_smul_left, inner_smul_right,
              RCLike.conj_to_real, real_inner_comm (p₀ + p₁) v]
          ring
    _ = ⟪v, v⟫_ℝ - 2 * c * ⟪v, p₁⟫_ℝ + c ^ 2 * (2 * (1 + ⟪p₀, p₁⟫_ℝ)) := by
          rw [h_v_sum, h_sum_norm]
    _ = ⟪v, v⟫_ℝ := by
          have hc_mul : c * (1 + ⟪p₀, p₁⟫_ℝ) = ⟪v, p₁⟫_ℝ :=
            div_mul_cancel₀ _ h_non_anti
          calc ⟪v, v⟫_ℝ - 2 * c * ⟪v, p₁⟫_ℝ + c ^ 2 * (2 * (1 + ⟪p₀, p₁⟫_ℝ))
              = ⟪v, v⟫_ℝ - 2 * c * ⟪v, p₁⟫_ℝ + 2 * c * (c * (1 + ⟪p₀, p₁⟫_ℝ)) := by ring
            _ = ⟪v, v⟫_ℝ - 2 * c * ⟪v, p₁⟫_ℝ + 2 * c * ⟪v, p₁⟫_ℝ := by rw [hc_mul]
            _ = ⟪v, v⟫_ℝ := by ring

structure Quat4 where
  w : ℝ
  x : ℝ
  y : ℝ
  z : ℝ

def quatMul (a b : Quat4) : Quat4 where
  w := a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z
  x := a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y
  y := a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x
  z := a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w

def quatNormSq (q : Quat4) : ℝ :=
  q.w ^ 2 + q.x ^ 2 + q.y ^ 2 + q.z ^ 2

theorem quatMul_normSq (a b : Quat4) :
    quatNormSq (quatMul a b) = quatNormSq a * quatNormSq b := by
  unfold quatNormSq quatMul
  ring

theorem unit_quat_action_preserves_s3 {u p : Quat4}
    (hu : quatNormSq u = 1) (hp : quatNormSq p = 1) :
    quatNormSq (quatMul u p) = 1 := by
  rw [quatMul_normSq, hu, hp, mul_one]

theorem hopf_bivector_norm_conserved (L_xy L_zw θ : ℝ) :
    let L_xy' := Real.cos θ * L_xy - Real.sin θ * L_zw
    let L_zw' := Real.sin θ * L_xy + Real.cos θ * L_zw
    L_xy' ^ 2 + L_zw' ^ 2 = L_xy ^ 2 + L_zw ^ 2 := by
  intro L_xy' L_zw'
  have h_trig : Real.cos θ ^ 2 + Real.sin θ ^ 2 = 1 := Real.cos_sq_add_sin_sq θ
  calc L_xy' ^ 2 + L_zw' ^ 2
      = (L_xy ^ 2 + L_zw ^ 2) * (Real.cos θ ^ 2 + Real.sin θ ^ 2) := by
          dsimp [L_xy', L_zw']
          ring
    _ = (L_xy ^ 2 + L_zw ^ 2) * 1 := by rw [h_trig]
    _ = L_xy ^ 2 + L_zw ^ 2 := mul_one _

end DiscreteWeyl.Quaternion4D
