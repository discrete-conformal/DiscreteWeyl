import Mathlib.Analysis.SpecialFunctions.Sqrt
import Mathlib.Data.Fin.Basic
import Mathlib.Data.Real.Basic
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Ring
import DiscreteWeyl.ConformalMetric

/-!
# DiscreteWeyl.ReggeToWeyl
Formalizes the backward projection bridge `Π_B : (Fin 120 → ℝ) → ℝ` mapping 120-vertex
Regge deficit curvature `K_v` through the `[0, 1)` firewall into the bounded Feng-Luo
conformal learning-rate scale `weylScale = 1 / √(v₀ + ρ_K)`.
-/

set_option autoImplicit false

namespace DiscreteWeyl.ReggeToWeyl

open DiscreteWeyl.ConformalMetric

/-- Mean vertex curvature over the 120 vertices of the 600-cell. -/
noncomputable def meanCurv (K : Fin 120 → ℝ) : ℝ :=
  (∑ v : Fin 120, K v) / 120

/-- Curvature anisotropy (variance `σ²(K)`) over the 120 vertices. -/
noncomputable def curvAnisotropy (K : Fin 120 → ℝ) : ℝ :=
  (∑ v : Fin 120, (K v - meanCurv K) ^ 2) / 120

/-- **Theorem 1a (Non-Negativity of Curvature Anisotropy):** `σ²(K) ≥ 0`. -/
theorem curvAnisotropy_nonneg (K : Fin 120 → ℝ) : 0 ≤ curvAnisotropy K := by
  unfold curvAnisotropy
  apply div_nonneg
  · exact Finset.sum_nonneg (fun v _ => sq_nonneg _)
  · norm_num

/-- **Theorem 1b (Shift Invariance under Total Topological Curvature):**
    Adding a uniform constant `c` to every vertex curvature leaves `curvAnisotropy`
    invariant (`K ↦ K + c` cancels in `K_v - meanCurv K`). -/
theorem curvAnisotropy_shift_invariant (K : Fin 120 → ℝ) (c : ℝ) :
    curvAnisotropy (fun v => K v + c) = curvAnisotropy K := by
  unfold curvAnisotropy meanCurv
  have h_mean : (∑ v : Fin 120, (K v + c)) / 120 = (∑ v : Fin 120, K v) / 120 + c := by
    rw [Finset.sum_add_distrib, Finset.sum_const, Finset.card_fin]
    simp only [nsmul_eq_mul, Nat.cast_ofNat]
    ring
  simp only [h_mean]
  congr 1
  apply Finset.sum_congr rfl
  intro v _
  ring

/-- Algebraic `[0, 1)` firewall contraction mapping non-negative curvature dispersion
    into `[0, 1)` with sensitivity gain `γ > 0`: `ρ_K = (γ · σ²(K)) / (1 + γ · σ²(K))`. -/
noncomputable def curvToRho (γ : ℝ) (K : Fin 120 → ℝ) : ℝ :=
  let x := γ * curvAnisotropy K
  x / (1 + x)

/-- **Theorem 2 (`[0, 1)` Firewall Membership):**
    For any `γ ≥ 0` and any curvature vector `K : Fin 120 → ℝ`, `ρ_K ∈ [0, 1)`. -/
theorem curvToRho_mem_unit {γ : ℝ} (hγ : 0 ≤ γ) (K : Fin 120 → ℝ) :
    0 ≤ curvToRho γ K ∧ curvToRho γ K < 1 := by
  unfold curvToRho
  dsimp only
  have hx : 0 ≤ γ * curvAnisotropy K := mul_nonneg hγ (curvAnisotropy_nonneg K)
  have hden : 0 < 1 + γ * curvAnisotropy K := by linarith
  constructor
  · exact div_nonneg hx hden.le
  · rw [div_lt_one hden]
    linarith

/-- Backward projection bridge `Π_B`: maps 120-vertex Regge curvature `K` to the
    conformal learning-rate scale `weylScale = 1 / √(v₀ + ρ_K)`. -/
noncomputable def reggeToWeylScale (v0 γ : ℝ) (K : Fin 120 → ℝ) : ℝ :=
  1 / Real.sqrt (v0 + curvToRho γ K)

/-- **Theorem 3 (Unconditional Boundedness of `weylScale`):**
    For `v₀ > 0` and `γ ≥ 0`, `weylScale` is strictly positive and bounded inside
    `(1 / √(v₀ + 1), 1 / √v₀]` for all curvature configurations. -/
theorem reggeToWeylScale_bounds {v0 γ : ℝ} (hv0 : 0 < v0) (hγ : 0 ≤ γ) (K : Fin 120 → ℝ) :
    1 / Real.sqrt (v0 + 1) < reggeToWeylScale v0 γ K ∧
      reggeToWeylScale v0 γ K ≤ 1 / Real.sqrt v0 := by
  unfold reggeToWeylScale
  obtain ⟨hρ_lo, hρ_hi⟩ := curvToRho_mem_unit hγ K
  have hv0_sqrt_pos : 0 < Real.sqrt v0 := Real.sqrt_pos.mpr hv0
  have hv0_ρ_pos : 0 < Real.sqrt (v0 + curvToRho γ K) :=
    Real.sqrt_pos.mpr (by linarith)
  constructor
  · apply div_lt_div_of_pos_left one_pos hv0_ρ_pos
    exact Real.sqrt_lt_sqrt (by linarith) (by linarith)
  · apply div_le_div_of_nonneg_left zero_le_one hv0_sqrt_pos
    exact Real.sqrt_le_sqrt (by linarith)

/-- **Theorem 4 (Curvature Braking / Anti-Monotonicity):**
    Higher curvature dispersion strictly decreases `weylScale`, proving that Regge
    curvature spikes automatically damp the Active Inference step size. -/
theorem reggeToWeylScale_anti_mono {v0 γ : ℝ} (hv0 : 0 < v0) (hγ : 0 < γ)
    {K₁ K₂ : Fin 120 → ℝ} (h_curv : curvAnisotropy K₁ < curvAnisotropy K₂) :
    reggeToWeylScale v0 γ K₂ < reggeToWeylScale v0 γ K₁ := by
  unfold reggeToWeylScale curvToRho
  dsimp only
  set x₁ := γ * curvAnisotropy K₁
  set x₂ := γ * curvAnisotropy K₂
  have hx₁_nonneg : 0 ≤ x₁ := mul_nonneg hγ.le (curvAnisotropy_nonneg K₁)
  have hx_lt : x₁ < x₂ := mul_lt_mul_of_pos_left h_curv hγ
  have hden₁ : 0 < 1 + x₁ := by linarith
  have hden₂ : 0 < 1 + x₂ := by linarith
  have hρ_lt : x₁ / (1 + x₁) < x₂ / (1 + x₂) := by
    rw [div_lt_div_iff₀ hden₁ hden₂]
    nlinarith
  have hsqrt_pos : 0 < Real.sqrt (v0 + x₁ / (1 + x₁)) :=
    Real.sqrt_pos.mpr (by linarith [div_nonneg hx₁_nonneg hden₁.le])
  apply div_lt_div_of_pos_left one_pos hsqrt_pos
  exact Real.sqrt_lt_sqrt (by linarith [div_nonneg hx₁_nonneg hden₁.le]) (by linarith)

end DiscreteWeyl.ReggeToWeyl
