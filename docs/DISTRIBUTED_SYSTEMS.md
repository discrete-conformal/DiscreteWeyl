# Field Guide: Distributed Systems & Asynchronous Consensus

**Relevant Files:**
* **Simulations & Verification:** [`python/unified_substrate_demo.py`](../python/unified_substrate_demo.py) | [`python/verify_spacetime_extension.py`](../python/verify_spacetime_extension.py)
* **Formal Proofs:** [`DiscreteWeyl/ProjectiveFiber.lean`](../DiscreteWeyl/ProjectiveFiber.lean) | [`DiscreteWeyl/SimplicialGauge.lean`](../DiscreteWeyl/SimplicialGauge.lean) | [`DiscreteWeyl/GaugeToMetric.lean`](../DiscreteWeyl/GaugeToMetric.lean) | [`DiscreteWeyl/KAMActionAngle.lean`](../DiscreteWeyl/KAMActionAngle.lean) | [`DiscreteWeyl/CoherenceGate.lean`](../DiscreteWeyl/CoherenceGate.lean) | [`DiscreteWeyl/LorentzSpinorUnfolding.lean`](../DiscreteWeyl/LorentzSpinorUnfolding.lean)

---

## 1. The Problem Addressed

When local traffic, telemetry, or state load spikes unexpectedly, systems that couple throughput metrics directly to logical clocks or consensus logs risk ordering failures, timestamp drift, and state desynchronization. Conversely, traditional Byzantine consensus protocols stall or require heavy central coordination when a majority of nodes turn noisy or adversarial.

---

## 2. How DiscreteWeyl Solves It

1. **Projective Fiber-Base Separation ($\mathbb{Z} \times \mathbb{R}/\mathbb{Z}$):** Local node state factors into an unbounded integer load fiber ($\mathbb{Z}$) and a compact circle clock ($\mathbb{Z}/N\mathbb{Z}$ or irrational $\mathbb{R}/\mathbb{Z}$ advancing by golden-ratio winding $\varphi^{-1} = \frac{\sqrt{5}-1}{2}$). Arbitrary integer load surges (`+15,000,000`) leave clocks and novelty journals bit-for-bit untouched.
2. **Edge-Triggered Append-Only Journals:** Nodes compute circular chord distances between defect rays. When novelty exceeds $\delta_{\text{nov}}$, the node appends `(tick, defect_ray)` to an immutable log without halting execution.
3. **Lock-Free Entropy Quarantine ($\Delta = \alpha_{\text{imp}} \cdot R \cdot e^{-S}$):** Nodes fuse state into a shared $\mathbb{S}^3$ conformal world-model weighted by inner-product directional coherence $R(A, G) \in [0, 1]$ and exponential surprise/frustration damping $e^{-S}$ ($S = \beta_{\text{gauge}}\chi + \beta_{\text{surp}}\varepsilon$). Corrupted or chaotic nodes drop to $e^{-S} \approx 0.00$ immediately on onset—automatically isolating them without voting rounds or central locks.
4. **Subluminal Conformal Horizons & $4\pi$ Cycle Parity (`LorentzSpinorUnfolding.lean`):** Comparing conformal vertex scales $r_i = (v_0 + \rho_i)^{-1/2}$ between idle ($\rho_1 = 0$) and heavily committed ($\rho_2 = 1$) nodes via rapidity $\eta = \log(r_1/r_2)$ enforces a strict causal propagation bound ($\|\eta\| < \log 4$, maximum boost speed $\beta < \frac{15}{17}c$) whenever $v_0 > 1/15$. Meanwhile, the 24 order-10 decagonal generators of $2I \subset \mathbb{S}^3$ ($g^5 = -1, g^{10} = +1$) provide built-in $\mathbb{Z}_2$ double-cover parity tracking across full $2\pi$ observable $SO(3)$ cycles without extra counter overhead.

---

## 3. Verified 3-Node Stress-Test Benchmark (`python/unified_substrate_demo.py`)

Evaluates 3 asynchronous nodes (`NodeA_Spatial`, `NodeB_Symbolic`, `NodeC_Sensor`) across 120 ticks spanning four adversarial regimes:
* **Ticks 1–30 (Baseline):** Normal multimodal tracking; nodes synchronize coherence ($R \approx 0.83$) with $r_{\max}/r_{\min} \approx 1.004 < 4$.
* **Ticks 31–60 (`NodeA` +500x Surge / +15M Load):** Node A absorbs `15,000,000` integer load units (`+500,000/tick`) and a `+500x` sensory spike; its gate clamps immediately to $e^{-S} = 0.00$ and drains fast-band shock energy (`SlowMem E_A`: `0.10799 -> 0.00134`), leaving Nodes B and C undisturbed ($R = 0.84, 0.85$).
* **Ticks 61–90 (`NodeC` 85x Noise Chaos):** Node C receives pure `85x` Gaussian noise (`+300,000` load); its gate locks at $e^{-S} = 0.01$ while Node A recovers cleanly ($e^{-S}: 0.00 \to 0.25$).
* **Ticks 91–120 (Global Regime Shift):** When the shared target shifts globally at Tick 91, all three nodes briefly drop coherence ($R \approx 0.58$) and then autonomously re-converge by Tick 120 ($R = 0.77, 0.75, 0.80$, $r_{\max}/r_{\min} = 1.0150 < 4$).

| Tick | Regime | $R(A, B, C)$ | $e^{-S}(A, B, C)$ | $r_{\max}/r_{\min}$ | `SlowMem E_A` |
| :---: | :--- | :---: | :---: | :---: | :---: |
| **30** | `1.Baseline` | `0.81, 0.84, 0.83` | `0.14, 0.14, 0.14` | `1.0040` (bounded) | `0.10799` |
| **60** | `2.NodeA_Surge` | `0.74, 0.85, 0.84` | `0.00, 0.15, 0.15` | `1.2182` (bounded) | `0.00134` |
| **90** | `3.NodeC_Chaos` | `0.83, 0.85, 0.43` | `0.25, 0.25, 0.01` | `1.3262` (bounded) | `0.11786` |
| **120** | `4.RegimeShift` | `0.77, 0.75, 0.80` | `0.39, 0.39, 0.39` | `1.0150` (bounded) | `0.10315` |

* **Final Fiber Loads ($\mathbb{Z}$):** `15,000,000 | 0 | 300,000`
* **Final Irrational Clocks ($\mathbb{R}/\mathbb{Z}$):** `0.164079 | 0.328157 | 0.492236` (exact golden multiples, zero clock drift)

---

## 4. Formally Verified Guarantees (Lean 4)

* `DiscreteWeyl.ProjectiveFiber.clock_surge_invariance` & `irr_clock_surge_invariance`: Proves `load + δr` has zero effect on discrete (`ZMod N`) or continuous ($\mathbb{R}/\mathbb{Z}$) clocks.
* `DiscreteWeyl.ProjectiveFiber.journal_surge_invariance` & `irr_journal_surge_invariance`: Guarantees novelty logs are invariant under arbitrary integer load spikes.
* `DiscreteWeyl.ProjectiveFiber.irr_fract_orbit_injective` & `DiscreteWeyl.KAMActionAngle.golden_winding_irrational`: Proves irrational golden winding never repeats modulo $1$ ($n \cdot \omega \notin \mathbb{Z}$ for $n > 0$), preventing periodic phase-locking deadlocks.
* `DiscreteWeyl.SimplicialGauge.nonabelian_bianchi_3d_simplex` & `wilsonTrace_gauge_invariant`: Enforces gauge-invariant holonomy closure across distributed simplex topologies.
* `DiscreteWeyl.GaugeToMetric.participatory_bridge_preserves_weyl_metric`: Proves that coupling gauge frustration, surprise entropy, and directional coherence preserves strict Feng Luo triangle bounds for all time.
* `DiscreteWeyl.LorentzSpinorUnfolding.conformalRapidity_lightcone_bound` & `spinor_4pi_identity`: Proves subluminal conformal rapidity ($\|\eta\| < \log 4$) across asynchronous commit rates and $4\pi$ double-cover periodicity ($g^5 = -1, g^{10} = +1$).

---

## 5. Try It in 30 Seconds

```bash
python python/unified_substrate_demo.py
python python/verify_spacetime_extension.py
```

---

## 6. Explicit Boundaries (What This Is Not)

* **Not a disk-persisted Raft/Paxos database:** `ProjectiveFiber` provides the mathematical state-transition kernel and surge-invariant causal clock; network transport, disk serialization, and cryptographic signatures are out of scope.
* **Eventual geometric consensus:** Nodes converge via continuous conformal-coherence coupling rather than discrete-slot commit barriers.
