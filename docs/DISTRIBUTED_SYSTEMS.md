# Distributed Systems & Consensus Guide: Surge-Proof Causal State & Gauge Holonomy

**Relevant Files:** [`DiscreteWeyl/ProjectiveFiber.lean`](../DiscreteWeyl/ProjectiveFiber.lean) | [`DiscreteWeyl/SimplicialGauge.lean`](../DiscreteWeyl/SimplicialGauge.lean) | [`DiscreteWeyl/UnifiedEngine.lean`](../DiscreteWeyl/UnifiedEngine.lean)

---

## 1. The Bottleneck: Coupling Throughput to Causality

In distributed databases, edge meshes, and asynchronous state machines, nodes track two fundamentally different kinds of quantities:
1. **Extensive Magnitude (Load / Volume):** Queue depth, memory pressure, token throughput, or transaction volume—quantities that can spike arbitrarily by orders of magnitude (`+10x` or `+1000x` bursts).
2. **Relational Phase & Causality (Ordering / Consensus):** Logical clock ticks, causal event logs, and agreement checks across neighboring nodes.

When a system couples these two quantities—for example, by letting local queue pressure or backpressure dynamically skew clock steps, or by evaluating node agreement in raw un-quotiented coordinates—two failure modes emerge:
* **Surge-Induced Clock Drift:** Sudden traffic bursts distort local logical clocks or trigger spurious journal commits, breaking causal ordering across partitions.
* **Gauge Ambiguity in Mesh Consensus:** Neighboring nodes using different local reference frames (gauge choices) disagree on state transitions even when the underlying global transition is consistent.

---

## 2. Part I: Surge-Proof Clocks & Append-Only Journals (`ProjectiveFiber.lean`)

[`DiscreteWeyl/ProjectiveFiber.lean`](../DiscreteWeyl/ProjectiveFiber.lean) solves the load-coupling problem by factoring each node's local state (`CellState N`) into an **unbounded integer scale fiber** ($\mathbb{Z}$) and a **compact cyclic projective base** ($\mathbb{Z}/N\mathbb{Z}$):

```lean
structure CellState (N : ℕ) where
  load       : ℤ          -- Extensive scale fiber (unbounded load/resource counter)
  vel        : ℤ          -- Extensive flux velocity
  clockPhase : ZMod N     -- Compact relational phase clock
  defectRay  : ZMod N     -- Projective direction of current state
  journal    : List (ZMod N) -- Append-only causal event log
```

### What Is Formally Proven
1. **Definitional Surge Invariance (`clock_surge_invariance` & `journal_surge_invariance`):**
   Applying an arbitrary radial load surge `fiberSurge δr s` (adding any positive or negative integer `δr : ℤ` to `load`) leaves the next `clockPhase` and `journal` **identically equal (`rfl`)** to the unperturbed step:
   * No matter how violent a traffic spike hits a node, relational timekeeping and causal log entries cannot be corrupted or delayed by fiber magnitude.
2. **Strict Append-Only History (`journal_append_only`):**
   Every transition `localStep` either leaves `journal` unchanged or prepends `defectRay` when the modular chord distance (`modChordDist`) from the previous entry exceeds a novelty threshold `δ_nov`. History is never overwritten or reordered.
3. **Conservative Seam Flux (`skew_seam_conservation`):**
   When two adjacent nodes exchange flux (`v_i' = v_i - flux`, `v_j' = v_j + flux`), total extensive load across the seam is conserved identically over $\mathbb{Z}$ with zero rounding drift.

### Engineering Takeaway
If you need a node scheduler or rate-limiter that tracks exact integer resource accounting *while simultaneously* maintaining a deterministic, tamper-proof causal log, separate your state representation into a $\mathbb{Z} \times (\mathbb{Z}/N\mathbb{Z})$ quotient structure. You get exact integer conservation on the fiber and zero-jitter relational ordering on the base.

---

## 3. Part II: Gauge-Invariant Mesh Consensus (`SimplicialGauge.lean`)

When nodes are arranged in a triangulated network (2-simplices for local triads, 3-simplices for volumetric clusters), each node often maintains its own local coordinate frame or signing key. [`DiscreteWeyl/SimplicialGauge.lean`](../DiscreteWeyl/SimplicialGauge.lean) formalizes parallel transport across edges so that consensus depends only on **topological curvature (holonomy)**, never on local frame choices.

### Abelian Parity Consensus ($\mathbb{Z}_2$)
For lightweight binary agreement protocols (`Z2Simplex2`):
* Each vertex holds a local gauge bit ($\phi_0, \phi_1, \phi_2 \in \text{Bool}$) and each edge holds a link state ($\sigma_{01}, \sigma_{12}, \sigma_{20}$).
* **Nilpotent Coboundary (`d1_d0_nilpotent`):** Proves $d_1(d_0 \phi) = \text{false}$ around any closed triangle.
* **Gauge-Invariant Commits (`z2_gauge_orbit_commit_invariance`):** Proves that flipping local vertex gauges arbitrarily does not change the triangle's frustration curvature (`z2Curvature`) or the resulting state commit counter (`stepCounter`).

### Non-Abelian Matrix & Group Transport ($G$)
For richer state spaces—such as orthogonal rotations, unitary embeddings, or non-commuting state transitions (`NonAbelianSimplex2 G` and `NonAbelianSimplex3 G`):
* **Wilson Loop Covariance (`wilsonLoop_gauge_transform`):** Under arbitrary local vertex re-framings $g_0, g_1, g_2 \in G$, the closed loop holonomy $W = U_{01} U_{12} U_{20}$ transforms purely by conjugation ($W \mapsto g_0 W g_0^{-1}$).
* **Trace Invariance (`wilsonTrace_gauge_invariant`):** For any matrix representation over a commutative ring, $\text{Tr}(g_0 W g_0^{-1}) = \text{Tr}(W)$, giving every node in the triad an identical, coordinate-free scalar frustration metric $\chi$.
* **Center Cocycle Invariance (`center_cocycle_invariance`):** Proves that central phase twists $z_{01}, z_{12}, z_{20}$ satisfying $z_{01} z_{12} z_{20} = 1$ cancel identically around a loop—useful for systems with global phase offsets or modular clock wraps.
* **Exact 3D Bianchi Identity (`nonabelian_bianchi_3d_simplex`):** Across any 4-node tetrahedron (`NonAbelianSimplex3`), the conjugated product of all four boundary face holonomies equals the identity element `1` identically. In distributed monitoring, a violation of this identity immediately isolates corrupted or Byzantine link reports within a 4-node cluster without needing a global coordinator.

---

## 4. Closing the Loop: Holonomy-Gated Proper Time

In [`DiscreteWeyl/ConformalMetric.lean`](../DiscreteWeyl/ConformalMetric.lean) and [`python/discrete_weyl_kepler_orbit.py`](../python/discrete_weyl_kepler_orbit.py), topological frustration $\chi \in [0, 2]$ gates each node's effective commit rate via an exponential moving average (EMA):

\[\Delta V(v) = \frac{1}{1 + \beta \chi(v)}, \qquad \rho_{t+1}(v) = (1 - \gamma)\rho_t(v) + \gamma \Delta V(v)\]

* **`ema_commit_rate_in_unit_interval`:** Formally proves that as long as $\gamma \in [0, 1]$, the smoothed commit rate $\rho_t(v)$ remains strictly trapped inside $[0, 1]$ for all $t \to \infty$.
* High topological disagreement ($\chi > 0$) automatically throttles local proper-time progression ($\Delta V \to 0$), while consistent consensus ($\chi = 0$) allows full commit throughput ($\Delta V = 1$).

---

## 5. Practical Boundaries & Scope

* **Static Simplicial Topology:** The proofs assume a fixed combinatorial triangulation $(V, E, F)$ during holonomy evaluation; dynamic node joins/leaves require re-triangulating the affected neighborhood before evaluating 3D Bianchi identities.
* **Deterministic Algebraic Identities:** All proofs in `ProjectiveFiber.lean` and `SimplicialGauge.lean` are exact algebraic identities over $\mathbb{Z}$, $\mathbb{Z}/N\mathbb{Z}$, $\mathbb{Z}_2$, and arbitrary groups $G$. Stochastic network packet loss and Byzantine fault thresholds are not modeled probabilistically here.
