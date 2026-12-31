import Mathlib.Analysis.SpecialFunctions.Exp
import Mathlib.Analysis.SpecialFunctions.Log.Basic
import Mathlib.Analysis.SpecialFunctions.Sqrt
import Mathlib.Data.Fin.Basic
import Mathlib.Data.Real.Basic
import Mathlib.Logic.Equiv.Defs
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Ring
import DiscreteWeyl.Quaternion4D

/-!
# DiscreteWeyl.LatentTo600Cell
Formalizes the bidirectional equivariant functor loop bridging the `R^24` latent
Active Inference space (`Fin 6 → Quat4`, corresponding to `3 bands × 2 quats/band`)
and the 120-vertex 600-cell probability simplex `Δ^119` (`Fin 120 → ℝ`) on `S^3`.

## Core Results
1. `poolQuat_left_equivariant`: Left `SU(2)` quaternion action commutes with `R^24 → H` pooling.
2. `normalizeQuat_scale_invariant` & `normalizeQuat_on_s3`: Projective scale invariance & `S^3` landing.
3. `projectTo600Cell_mem_simplex`: Forward projection `Π_F : R^24 → Δ^119` lands in the simplex.
4. `projectTo600Cell_group_equivariant`: Binary icosahedral (`2I`) equivariance of `Π_F`.
5. `barycenterQuat_left_equivariant`: Inverse lift `Π⁻¹ : Δ^119 → H` is `2I`-equivariant.
6. `kamTwist_step_drift_bound`: Adiabatic Lipschitz bound `|θ(r₂²) - θ(r₁²)| ≤ α_imp · |r₂² - r₁²|`.
-/

set_option autoImplicit false

namespace DiscreteWeyl.LatentTo600Cell

open DiscreteWeyl.Quaternion4D

/-- 24-dimensional latent vector decomposed into 6 quaternionic slots (`3 bands × 2 quats`). -/
abbrev Latent24 := Fin 6 → Quat4

/-- Scalar multiplication on a quaternion. -/
noncomputable def smulQuat (c : ℝ) (q : Quat4) : Quat4 :=
  ⟨c * q.w, c * q.x, c * q.y, c * q.z⟩

/-- Quaternion conjugate `q* = (w, -x, -y, -z)`. -/
noncomputable def conjQuat (q : Quat4) : Quat4 :=
  ⟨q.w, -q.x, -q.y, -q.z⟩

/-- Left `SU(2)` action on `R^24`: rotates all 6 quaternionic slots simultaneously. -/
noncomputable def actLatent24 (u : Quat4) (y : Latent24) : Latent24 :=
  fun k => quatMul u (y k)

/-- Radial scaling on `R^24`. -/
noncomputable def scaleLatent24 (c : ℝ) (y : Latent24) : Latent24 :=
  fun k => smulQuat c (y k)

/-- `SU(2)`-equivariant componentwise pooling `R^24 → H` with weights `w : Fin 6 → ℝ`. -/
noncomputable def poolQuat (w : Fin 6 → ℝ) (y : Latent24) : Quat4 :=
  ⟨∑ k : Fin 6, w k * (y k).w,
   ∑ k : Fin 6, w k * (y k).x,
   ∑ k : Fin 6, w k * (y k).y,
   ∑ k : Fin 6, w k * (y k).z⟩

/-- **Theorem 1 (`SU(2)` Pooling Equivariance):**
    Rotating every slot of `y ∈ R^24` by `u` rotates the pooled quaternion identically. -/
theorem poolQuat_left_equivariant (u : Quat4) (w : Fin 6 → ℝ) (y : Latent24) :
    poolQuat w (actLatent24 u y) = quatMul u (poolQuat w y) := by
  unfold poolQuat actLatent24 quatMul
  simp only [Quat4.mk.injEq, Finset.mul_sum, ← Finset.sum_add_distrib, ← Finset.sum_sub_distrib]
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
    (apply Finset.sum_congr rfl; intro k _; ring)

/-- Helper: scalar multiplication commutes with `poolQuat`. -/
theorem poolQuat_scale (c : ℝ) (w : Fin 6 → ℝ) (y : Latent24) :
    poolQuat w (scaleLatent24 c y) = smulQuat c (poolQuat w y) := by
  unfold poolQuat scaleLatent24 smulQuat
  simp only [Quat4.mk.injEq, Finset.mul_sum]
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
    (apply Finset.sum_congr rfl; intro k _; ring)

/-- Projective radial normalization `H \ {0} → S^3`. -/
noncomputable def normalizeQuat (q : Quat4) : Quat4 :=
  smulQuat (1 / Real.sqrt (quatNormSq q)) q

/-- **Theorem 2 (Projective Scale Invariance):**
    Rescaling a non-zero quaternion by `λ > 0` leaves its `S^3` projection invariant. -/
theorem normalizeQuat_scale_invariant {c : ℝ} (hc : 0 < c) (q : Quat4) :
    normalizeQuat (smulQuat c q) = normalizeQuat q := by
  unfold normalizeQuat smulQuat
  have h_norm_sq : quatNormSq ⟨c * q.w, c * q.x, c * q.y, c * q.z⟩ = c ^ 2 * quatNormSq q := by
    simp only [quatNormSq]
    ring
  have h_sqrt : Real.sqrt (c ^ 2 * quatNormSq q) = c * Real.sqrt (quatNormSq q) := by
    rw [Real.sqrt_mul (by positivity), Real.sqrt_sq hc.le]
  rw [h_norm_sq, h_sqrt]
  simp only [Quat4.mk.injEq, one_div, mul_inv_rev]
  refine ⟨?_, ?_, ?_, ?_⟩
  · calc (Real.sqrt (quatNormSq q))⁻¹ * c⁻¹ * (c * q.w)
        = (Real.sqrt (quatNormSq q))⁻¹ * (c⁻¹ * (c * q.w)) := by ring
      _ = (Real.sqrt (quatNormSq q))⁻¹ * q.w := by rw [inv_mul_cancel_left₀ hc.ne']
  · calc (Real.sqrt (quatNormSq q))⁻¹ * c⁻¹ * (c * q.x)
        = (Real.sqrt (quatNormSq q))⁻¹ * (c⁻¹ * (c * q.x)) := by ring
      _ = (Real.sqrt (quatNormSq q))⁻¹ * q.x := by rw [inv_mul_cancel_left₀ hc.ne']
  · calc (Real.sqrt (quatNormSq q))⁻¹ * c⁻¹ * (c * q.y)
        = (Real.sqrt (quatNormSq q))⁻¹ * (c⁻¹ * (c * q.y)) := by ring
      _ = (Real.sqrt (quatNormSq q))⁻¹ * q.y := by rw [inv_mul_cancel_left₀ hc.ne']
  · calc (Real.sqrt (quatNormSq q))⁻¹ * c⁻¹ * (c * q.z)
        = (Real.sqrt (quatNormSq q))⁻¹ * (c⁻¹ * (c * q.z)) := by ring
      _ = (Real.sqrt (quatNormSq q))⁻¹ * q.z := by rw [inv_mul_cancel_left₀ hc.ne']

/-- **Theorem 3 (`S^3` Unit-Sphere Membership):**
    Every quaternion with strictly positive norm square projects onto the unit 3-sphere. -/
theorem normalizeQuat_on_s3 {q : Quat4} (hq : 0 < quatNormSq q) :
    quatNormSq (normalizeQuat q) = 1 := by
  unfold normalizeQuat smulQuat
  have h_sq : (Real.sqrt (quatNormSq q)) ^ 2 = quatNormSq q := Real.sq_sqrt hq.le
  simp only [quatNormSq]
  calc
    (1 / Real.sqrt (quatNormSq q) * q.w) ^ 2 +
        (1 / Real.sqrt (quatNormSq q) * q.x) ^ 2 +
        (1 / Real.sqrt (quatNormSq q) * q.y) ^ 2 +
        (1 / Real.sqrt (quatNormSq q) * q.z) ^ 2
      = (q.w ^ 2 + q.x ^ 2 + q.y ^ 2 + q.z ^ 2) / (Real.sqrt (quatNormSq q)) ^ 2 := by ring_nf
    _ = quatNormSq q / (Real.sqrt (quatNormSq q)) ^ 2 := by simp only [quatNormSq]
    _ = quatNormSq q / quatNormSq q := by rw [h_sq]
    _ = 1 := div_self hq.ne'


/-- Multiplicativity of `quatNormSq` under Hamilton product. -/
theorem quatNormSq_mul_eq (u q : Quat4) :
    quatNormSq (quatMul u q) = quatNormSq u * quatNormSq q := by
  simp only [quatNormSq, quatMul]
  ring

/-- Left unit-quaternion multiplication commutes with `normalizeQuat`. -/
theorem normalizeQuat_left_unit_mul {u : Quat4} (hu : quatNormSq u = 1) (q : Quat4) :
    normalizeQuat (quatMul u q) = quatMul u (normalizeQuat q) := by
  unfold normalizeQuat
  rw [quatNormSq_mul_eq, hu, one_mul]
  unfold smulQuat quatMul
  simp only [Quat4.mk.injEq]
  refine ⟨?_, ?_, ?_, ?_⟩ <;> ring

/-- Euclidean inner product on `R^4 ≅ H`. -/
noncomputable def quatDot (p q : Quat4) : ℝ :=
  p.w * q.w + p.x * q.x + p.y * q.y + p.z * q.z

/-- Adjoint identity `⟨u * p, q⟩ = ⟨p, u* * q⟩` for Hamilton multiplication. -/
theorem quatDot_mul_adj (u p q : Quat4) :
    quatDot (quatMul u p) q = quatDot p (quatMul (conjQuat u) q) := by
  simp only [quatDot, quatMul, conjQuat]
  ring

/-- The 120 vertices of the 600-cell on `S^3`. -/
structure Cell600Vertices where
  verts : Fin 120 → Quat4
  unit_norm : ∀ i, quatNormSq (verts i) = 1

/-- Canonical forward projection functor `Π_F : R^24 → Δ^119`
    (softmax barycentric coordinates on the 600-cell). -/
noncomputable def projectTo600Cell
    (C : Cell600Vertices) (w : Fin 6 → ℝ) (tau : ℝ) (y : Latent24) : Fin 120 → ℝ :=
  let q_hat := normalizeQuat (poolQuat w y)
  let weights := fun i => Real.exp (tau * quatDot q_hat (C.verts i))
  let Z := ∑ j : Fin 120, weights j
  fun i => weights i / Z

/-- **Theorem 4 (Simplex Membership `Δ^119`):**
    The projected barycentric weights over the 120-vertex 600-cell are non-negative
    and sum to `1`, feeding directly into `AdvectionSimplex`. -/
theorem projectTo600Cell_mem_simplex
    (C : Cell600Vertices) (w : Fin 6 → ℝ) (tau : ℝ) (y : Latent24) :
    (∀ i : Fin 120, 0 ≤ projectTo600Cell C w tau y i) ∧
      (∑ i : Fin 120, projectTo600Cell C w tau y i) = 1 := by
  unfold projectTo600Cell
  dsimp only
  have h_pos : ∀ j : Fin 120,
      0 < Real.exp (tau * quatDot (normalizeQuat (poolQuat w y)) (C.verts j)) :=
    fun _ => Real.exp_pos _
  have hZ_pos : 0 < ∑ j : Fin 120,
      Real.exp (tau * quatDot (normalizeQuat (poolQuat w y)) (C.verts j)) :=
    Finset.sum_pos (fun j _ => h_pos j) Finset.univ_nonempty
  constructor
  · intro i
    exact div_nonneg (h_pos i).le hZ_pos.le
  · rw [← Finset.sum_div, div_self hZ_pos.ne']

/-- **Theorem 5 (Binary Icosahedral `2I` Forward Equivariance):**
    If `g ∈ 2I` (`quatNormSq g = 1`) permutes the 600-cell vertices via `g * v_i = v_(σ i)`,
    then rotating `y ∈ R^24` by `g⁻¹ = conjQuat g` permutes the barycentric simplex
    coordinates identically: `Π_F(g⁻¹ • y) i = Π_F(y) (σ i)`. -/
theorem projectTo600Cell_group_equivariant
    (C : Cell600Vertices) (w : Fin 6 → ℝ) (tau : ℝ)
    {g : Quat4} (hg : quatNormSq g = 1) (σ : Equiv.Perm (Fin 120))
    (h_action : ∀ i, quatMul g (C.verts i) = C.verts (σ i))
    (y : Latent24) (i : Fin 120) :
    projectTo600Cell C w tau (actLatent24 (conjQuat g) y) i =
      projectTo600Cell C w tau y (σ i) := by
  unfold projectTo600Cell
  dsimp only
  have h_conj_norm : quatNormSq (conjQuat g) = 1 := by
    simp only [quatNormSq, conjQuat] at hg ⊢
    linarith
  have h_qhat : normalizeQuat (poolQuat w (actLatent24 (conjQuat g) y)) =
      quatMul (conjQuat g) (normalizeQuat (poolQuat w y)) := by
    rw [poolQuat_left_equivariant, normalizeQuat_left_unit_mul h_conj_norm]
  have h_dot : ∀ j : Fin 120,
      quatDot (normalizeQuat (poolQuat w (actLatent24 (conjQuat g) y))) (C.verts j) =
        quatDot (normalizeQuat (poolQuat w y)) (C.verts (σ j)) := by
    intro j
    rw [h_qhat]
    have h_adj := quatDot_mul_adj (conjQuat g) (normalizeQuat (poolQuat w y)) (C.verts j)
    have h_conj_conj : conjQuat (conjQuat g) = g := by
      simp only [conjQuat, neg_neg]
    rw [h_adj, h_conj_conj, h_action j]
  simp only [h_dot]
  congr 1
  exact Equiv.sum_comp σ
    (fun k => Real.exp (tau * quatDot (normalizeQuat (poolQuat w y)) (C.verts k)))

/-- Inverse barycentric lift `Π⁻¹ : Δ^119 → H`: computes the 600-cell center of mass
    `∑_i p_i · v_i ∈ H` (which normalizes onto `S^3` to steer the `R^24` latent state). -/
noncomputable def barycenterQuat (C : Cell600Vertices) (p : Fin 120 → ℝ) : Quat4 :=
  ⟨∑ i : Fin 120, p i * (C.verts i).w,
   ∑ i : Fin 120, p i * (C.verts i).x,
   ∑ i : Fin 120, p i * (C.verts i).y,
   ∑ i : Fin 120, p i * (C.verts i).z⟩

/-- **Theorem 6 (Binary Icosahedral `2I` Equivariance of Inverse Lift `Π⁻¹`):**
    Permuting simplex weights by `σ⁻¹` (`p' (σ i) = p i`) rotates the 600-cell center
    of mass by `g`: `barycenterQuat C p' = g * barycenterQuat C p`. -/
theorem barycenterQuat_left_equivariant
    (C : Cell600Vertices) (g : Quat4) (σ : Equiv.Perm (Fin 120))
    (h_action : ∀ i, quatMul g (C.verts i) = C.verts (σ i))
    (p p' : Fin 120 → ℝ) (hp : ∀ i, p' (σ i) = p i) :
    barycenterQuat C p' = quatMul g (barycenterQuat C p) := by
  have h_sum_comp : ∀ (f : Fin 120 → ℝ),
      (∑ i : Fin 120, p' i * f i) = ∑ i : Fin 120, p i * f (σ i) := by
    intro f
    rw [← Equiv.sum_comp σ (fun i => p' i * f i)]
    apply Finset.sum_congr rfl
    intro i _
    rw [hp i]
  unfold barycenterQuat quatMul
  rw [h_sum_comp (fun i => (C.verts i).w),
      h_sum_comp (fun i => (C.verts i).x),
      h_sum_comp (fun i => (C.verts i).y),
      h_sum_comp (fun i => (C.verts i).z)]
  have h_w : ∀ i, (C.verts (σ i)).w =
      g.w * (C.verts i).w - g.x * (C.verts i).x - g.y * (C.verts i).y - g.z * (C.verts i).z := by
    intro i; have h := congrArg Quat4.w (h_action i); simpa [quatMul] using h.symm
  have h_x : ∀ i, (C.verts (σ i)).x =
      g.w * (C.verts i).x + g.x * (C.verts i).w + g.y * (C.verts i).z - g.z * (C.verts i).y := by
    intro i; have h := congrArg Quat4.x (h_action i); simpa [quatMul] using h.symm
  have h_y : ∀ i, (C.verts (σ i)).y =
      g.w * (C.verts i).y - g.x * (C.verts i).z + g.y * (C.verts i).w + g.z * (C.verts i).x := by
    intro i; have h := congrArg Quat4.y (h_action i); simpa [quatMul] using h.symm
  have h_z : ∀ i, (C.verts (σ i)).z =
      g.w * (C.verts i).z + g.x * (C.verts i).y - g.y * (C.verts i).x + g.z * (C.verts i).w := by
    intro i; have h := congrArg Quat4.z (h_action i); simpa [quatMul] using h.symm
  simp only [h_w, h_x, h_y, h_z, Quat4.mk.injEq, Finset.mul_sum,
    ← Finset.sum_add_distrib, ← Finset.sum_sub_distrib]
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
    (apply Finset.sum_congr rfl; intro i _; ring)

/-- Nonlinear KAM twist angle `θ(r²) = ω + α_imp · log(1 + r²)`. -/
noncomputable def kamTwistAngle (ω α_imp r_sq : ℝ) : ℝ :=
  ω + α_imp * Real.log (1 + r_sq)

/-- **Theorem 7 (Adiabatic Non-Autonomous KAM Drift Bound):**
    When radial action `r² ≥ 0` drifts during time-varying learning (`r₁² → r₂²`),
    the per-step KAM frequency shift is strictly bounded by `α_imp · |r₂² - r₁²|`,
    preventing single-step resonance capture. -/
theorem kamTwist_step_drift_bound {ω α_imp r₁_sq r₂_sq : ℝ}
    (hα : 0 ≤ α_imp) (hr₁ : 0 ≤ r₁_sq) (hr₂ : 0 ≤ r₂_sq) :
    abs (kamTwistAngle ω α_imp r₂_sq - kamTwistAngle ω α_imp r₁_sq) ≤
      α_imp * abs (r₂_sq - r₁_sq) := by
  unfold kamTwistAngle
  have h_diff : ω + α_imp * Real.log (1 + r₂_sq) - (ω + α_imp * Real.log (1 + r₁_sq)) =
      α_imp * (Real.log (1 + r₂_sq) - Real.log (1 + r₁_sq)) := by ring
  rw [h_diff, abs_mul, abs_of_nonneg hα]
  apply mul_le_mul_of_nonneg_left _ hα
  have h_log_bound : ∀ a b : ℝ, 0 ≤ a → 0 ≤ b →
      Real.log (1 + b) - Real.log (1 + a) ≤ abs (b - a) := by
    intro a b ha hb
    have h1a : 0 < 1 + a := by linarith
    have h1b : 0 < 1 + b := by linarith
    by_cases hab : a ≤ b
    · rw [← Real.log_div h1b.ne' h1a.ne']
      have h_step := Real.log_le_sub_one_of_pos (div_pos h1b h1a)
      have h_frac : (1 + b) / (1 + a) - 1 ≤ b - a := by
        rw [div_sub_one h1a.ne']
        have h_num : 1 + b - (1 + a) = b - a := by ring
        rw [h_num]
        exact div_le_self (by linarith) (by linarith)
      have habs : b - a ≤ abs (b - a) := le_abs_self _
      linarith
    · push_neg at hab
      have h_neg : Real.log (1 + b) - Real.log (1 + a) ≤ 0 := by
        linarith [Real.log_le_log h1b (show 1 + b ≤ 1 + a by linarith)]
      have habs : 0 ≤ abs (b - a) := abs_nonneg _
      linarith
  rw [abs_le]
  constructor
  · have h := h_log_bound r₂_sq r₁_sq hr₂ hr₁
    rw [abs_sub_comm] at h
    linarith
  · exact h_log_bound r₁_sq r₂_sq hr₁ hr₂

end DiscreteWeyl.LatentTo600Cell

