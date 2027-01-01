# Field Guide: Tokenomics & Mechanism Design

**Relevant Files:**
* **Simulations & Benchmarks:** [`python/unified_substrate_demo.py`](../python/unified_substrate_demo.py) | [`python/singularity_pinch_test.py`](../python/singularity_pinch_test.py) | [`pytorch/fiber_base_equivariant_layer.py`](../pytorch/fiber_base_equivariant_layer.py) | [`python/verify_spacetime_extension.py`](../python/verify_spacetime_extension.py)
* **Formal Proofs:** [`DiscreteWeyl/ProjectiveFiber.lean`](../DiscreteWeyl/ProjectiveFiber.lean) | [`DiscreteWeyl/ConformalMetric.lean`](../DiscreteWeyl/ConformalMetric.lean) | [`DiscreteWeyl/CoherenceGate.lean`](../DiscreteWeyl/CoherenceGate.lean) | [`DiscreteWeyl/KAMActionAngle.lean`](../DiscreteWeyl/KAMActionAngle.lean) | [`DiscreteWeyl/MultiScale.lean`](../DiscreteWeyl/MultiScale.lean) | [`DiscreteWeyl/DimensionalReduction.lean`](../DiscreteWeyl/DimensionalReduction.lean)

---

## 1. The Bottleneck: Structural Coupling Failures in Protocol Design

Tokenomics and mechanism-design engineers routinely face four structural failure modes where local market shocks propagate into systemic insolvency:

1. **Unlock Cliffs & Volume Surges Corrupting Epoch State:** Large vesting unlocks, flash-loan spikes, or sudden liquidity inflows distort epoch pacing, governance ordering, or accounting checkpoints when volume metrics are coupled directly to protocol clocks.
2. **Reflexive Synthetic Demand & Liquidity Death Spirals:** Circular mint/burn loops and panic redemptions drive conversion ratios toward $0$ or $\infty$ (FDV/liquidity collapse), ill-conditioning automated market maker (AMM) curves and wiping out reserve backing.
3. **High-Frequency Churn Bleeding into Macro Reserves:** Speculative arbitrage, MEV extraction, and short-term pool turbulence leak directly into long-term treasury anchors and peg stability.
4. **Periodic Vesting Resonance & Front-Running:** Fixed rational unlock schedules create predictable harmonic cycles that enable coordinated mercenary farming and front-running around cliff timestamps.

---

## 2. How DiscreteWeyl Maps Directly to Protocol Primitives

Every core invariant in `DiscreteWeyl` translates directly into a composable mechanism-design primitive without ad-hoc circuit breakers:

1. **Surge-Invariant Epoch Clocks (`ProjectiveFiber.lean`):**
   * *Mechanism:* Factor protocol state into an unbounded integer volume/supply fiber ($\mathbb{Z}$) and a compact irrational circle clock ($\mathbb{R}/\mathbb{Z}$, advancing by golden-ratio winding $\omega = \varphi^{-1} \approx 0.618034$).
   * *Guarantee:* Arbitrary supply or transaction spikes (`+15,000,000` units) leave epoch phase and append-only governance/novelty journals bit-for-bit invariant (`irr_clock_surge_invariance`).
2. **Unconditional Dilution & Conversion Ratio Guardrail ($v_0 > 1/15$, `ConformalMetric.lean`):**
   * *Mechanism:* Parameterize minting/redemption scaling by the conformal vertex scale $r_v = (v_0 + \rho_v)^{-1/2}$ where $\rho_v \in [0, 1]$ is the EMA-smoothed utilization/commit rate and $v_0 > 1/15$ is an immutable protocol floor.
   * *Guarantee:* Even under full utilization panic ($\rho \to 1$) versus idle liquidity ($\rho \to 0$), conversion/dilution ratios stay strictly bounded inside $r_{\max}/r_{\min} < 4$ (log-rapidity $\lVert\eta\rVert < \log 4$), mathematically forbidding $v_0 = 0$ reflexive death spirals.
$r_{\max}/r_{\min} < 4$ (log-rapidity $\|\eta\| < \log 4$), mathematically forbidding $v_0 = 0$ reflexive death spirals.
3. **Exponential Frustration & Panic Throttling (`CoherenceGate.lean`):**
   * *Mechanism:* Gate emission and minting velocity by the Participatory Render Law $\Delta = \alpha_{\text{imp}} \cdot R(A, G) \cdot e^{-S}$, where $R \in [0, 1]$ measures alignment between actualizer reserves $A$ and demand flow $G$, and $S$ tracks systemic frustration/volatility.
   * *Guarantee:* During synthetic demand loops or adversarial noise bursts, $e^{-S} \to 0$ automatically throttles reflexive minting without halting healthy neighboring pools.
4. **20D Internal Churn / 4D Macro Reserve Isolation (`DimensionalReduction.lean`, `MultiScale.lean`):**
   * *Mechanism:* Represent multi-pool protocol state in $\mathbb{R}^{24} \cong \mathbb{H}^6$, evolving high-frequency market churn inside the 20D internal kernel $\ker(\mathrm{poolQuat}_w)$ while anchoring macroscopic peg/treasury state in the 4D base $\mathbb{H} \to \mathbb{S}^3$, backed by energy-normalized Givens shock shields:

     $$\psi \propto \frac{R}{1 + \lVert u_{\mathrm{fast}}\rVert^2}$$

   * *Guarantee:* High-frequency internal pool oscillations (`pool_quat(y_fiber) == 0`) have **identically zero spillover** onto the macroscopic reserve ray (`internalFiber_leaves_600cell_invariant`).

5. **Anti-Resonant Vesting & Fee Detuning (`KAMActionAngle.lean`):**
   * *Mechanism:* Replace periodic rational schedules with golden-ratio frequencies ($\varphi^{-1}$) and nonlinear amplitude-to-phase detuning $\theta(r^2) = \omega + \alpha_{\text{imp}}\log(1 + r^2)$, breaking periodic mercenary front-running cycles (`golden_winding_irrational`).

---

## 3. Empirical Stress-Test Mapping (Runnable Scripts)

You can test each mechanism-design invariant directly using the existing verification suite:

| Tokenomics Stress Scenario | DiscreteWeyl Analog | Runnable Verification Script | Verified Quantitative Result |
| :--- | :--- | :--- | :--- |
| **+15M Unlock / Flash-Loan Surge** | `NodeA` +15,000,000 integer load & +500x burst (`ticks 31..60`) | `python python/unified_substrate_demo.py` | Gate clamps to $e^{-S} = 0.00$, slow reserve memory shielded (`0.10799 -> 0.00134`), neighbor pools undisturbed ($R \approx 0.85$), zero clock drift. |
| **Reflexive Liquidity Death Spiral** | Adversarial frustration lockout ($\chi_0 \to 2.0$, $v_0 = 0$ vs. $v_0 = 1/14 > 1/15$) | `python python/singularity_pinch_test.py` | At $v_0 = 0$, scale ratio explodes to `128,843.85` (insolvency/ill-conditioning); at $v_0 = 1/14$, ratio saturates at `3.5711 < 4`. |
| **AMM / MEV Churn vs. Treasury Peg** | 20D internal fiber mixing vs. 4D macroscopic $S^3$ / 600-cell base | `python python/verify_spacetime_extension.py`<br>`PYTHONPATH=. python pytorch/fiber_base_equivariant_layer.py` | Macroscopic 600-cell projection drift = `8.33e-17` (exact zero spillover under arbitrary internal kernel perturbations). |

---

## 4. Formally Verified Guarantees (Lean 4)

* `DiscreteWeyl.ProjectiveFiber.irr_clock_surge_invariance` & `irr_journal_surge_invariance`: Proves unbounded $\mathbb{Z}$ volume/unlock surges leave epoch clocks and state journals invariant.
* `DiscreteWeyl.ConformalMetric.all_time_commit_rate_preserves_weyl_metric`: Proves $v_0 > 1/15 \implies r_{\max}/r_{\min} < 4$ for all $\rho_v \in [0, 1]$, preventing dilution/conversion blow-up.
* `DiscreteWeyl.CoherenceGate.participatory_render_law_bounded`: Proves emission/commitment gating stays bounded inside $[0, \alpha_{\text{imp}}]$ and decays exponentially under surprise/frustration.
* `DiscreteWeyl.MultiScale.givens_slow_band_leakage_bounded`: Proves fast-band volatility transfers at most $O(\|u_{\text{fast}}\|^{-1})$ flux into slow reserve bands.
* `DiscreteWeyl.DimensionalReduction.internalFiber_leaves_600cell_invariant`: Proves internal 20D kernel excitations cannot perturb the 4D macroscopic orientation state.
* `DiscreteWeyl.KAMActionAngle.golden_winding_irrational` & `kamNonlinearTwist_strict_mono`: Proves non-closing golden orbits and strictly monotonic amplitude detuning.

---

## 5. Explicit Boundaries (What This Is Not)

* **Not a Solidity/Rust Smart Contract Suite:** `DiscreteWeyl` provides the formally verified mathematical state-transition kernel and Python/PyTorch simulation primitives; EVM/SVM execution, gas optimization, and oracle signature verification are out of scope.
* **Mechanism Invariants vs. Market Price Discovery:** The proofs guarantee structural boundedness ($r_{\max}/r_{\min} < 4$), reserve isolation, and shock damping—they do not predict external fiat exchange rates or exogenous demand curves.
