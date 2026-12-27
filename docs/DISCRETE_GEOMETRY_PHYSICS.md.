# Discrete Geometry & Computational Physics Guide: Unconditional Conformal Metrics & Non-Dissipative Soliton Transport

**Relevant Files:** [`DiscreteWeyl/ConformalMetric.lean`](../DiscreteWeyl/ConformalMetric.lean) | [`DiscreteWeyl/SpectralFeedback.lean`](../DiscreteWeyl/SpectralFeedback.lean) | [`DiscreteWeyl/OrbitalInvariants.lean`](../DiscreteWeyl/OrbitalInvariants.lean) | [`DiscreteWeyl/SolitonScaling.lean`](../DiscreteWeyl/SolitonScaling.lean) | [`python/discrete_weyl_kepler_orbit.py`](../python/discrete_weyl_kepler_orbit.py)

---

## 1. The Bottleneck: Triangle Inversion & Numerical Dissipation on Curved Meshes

Dynamic simulations on triangulated surfaces—whether in discrete differential geometry, numerical relativity toy models, fluid/wavepacket transport, or adaptive mesh refinement—routinely hit two failure modes:

1. **Degenerate or Inverted Triangles:** When local field density or curvature spikes, vertex weights diverge. Once edge lengths on a triangle violate the strict Euclidean triangle inequality ($\ell_{uv} + \ell_{vw} \le \ell_{uw}$), `acos` calls in angle-deficit curvature formulas hit `NaN`, Cotangent-Laplace weights flip sign, and the simulation crashes.
2. **Numerical Dissipation vs. Blow-Up:** Standard upwind advection schemes smear localized wavepackets out over time (artificial viscosity), while naive anti-diffusive sharpening causes grid-scale Peierls–Nabarro lattice pinning or runaway amplitude blow-up.

**DiscreteWeyl** eliminates both failure modes by coupling a bounded discrete conformal Weyl metric to a symmetry-commuting, UV-capped transport operator.

---

## 2. Unconditional Weyl Metric & $4\pi$ Gauss–Bonnet Conservation (`ConformalMetric.lean`)

Following Luo's discrete conformal geometry, every vertex $v \in V$ carries a positive conformal scale factor $r(v) > 0$, and the length of edge $(i, j) \in E$ is defined as the geometric mean:

\[\ell_{ij} = \sqrt{r_i r_j}\]

### Why $v_0 > 1/15$ Guarantees Valid Triangles Forever
In [`DiscreteWeyl/ConformalMetric.lean`](../DiscreteWeyl/ConformalMetric.lean), vertex scales are generated from bounded exponential moving commit rates $\rho_t(v) \in [0, 1]$ via:

\[r(v) = \frac{1}{\sqrt{v_0 + \rho_t(v)}}\]

1. **Strict Ratio Bound ($r_{\max} < 4r_{\min}$):** Because $\rho_t(v) \in [0, 1]$, vertex scales are strictly bounded between $r_{\min} = (v_0 + 1)^{-1/2}$ and $r_{\max} = v_0^{-1/2}$. Choosing any baseline $v_0 > \frac{1}{15}$ ensures:
   \[\frac{r_{\max}}{r_{\min}} = \sqrt{\frac{v_0 + 1}{v_0}} < \sqrt{16} = 4\]
2. **All-Time Triangle Inequality (`all_time_commit_rate_preserves_weyl_metric`):** Lean 4 proves that whenever $r_{\max} < 4r_{\min}$, every triangle $(u, v, w)$ strictly satisfies all three Euclidean triangle inequalities ($\ell_{uw} < \ell_{uv} + \ell_{vw}$, etc.) for all $t \to \infty$. Triangles can never invert or collapse to zero area, regardless of how sharply field density fluctuates.
3. **Exact Discrete Gauss–Bonnet (`sphere_gauss_bonnet_4pi`):** Defining discrete Yamabe vertex curvature via angle deficit $K(v) = 2\pi - \sum_{f \ni v} \theta_f(v)$, the theorem proves that on any closed triangulated sphere ($\chi(M) = V - E + F = 2$), total curvature is conserved identically:
   \[\sum_{v \in V} K(v) = 4\pi\]

---

## 3. Non-Resonant Spectral Steering & Orbital Invariants

Once vertex curvatures $K(v)$ are computed from the Weyl edge lengths, curvature anomalies $\Delta K_f = \overline{K}_f - \overline{K}_{\text{flat}}$ steer wavepacket transport across faces without introducing artificial viscosity or instability:

### Bounded Semigroup Steering (`SpectralFeedback.lean`)
* **Curvature-Modulated Rate:** Local retention/steering rate is mapped through a smooth hyperbolic tangent band:
  \[s(\Delta K) = \frac{1}{6} + \frac{5}{6}\tanh(\alpha \Delta K)\]
* **`curvature_rate_in_semigroup_band`:** Proves that for all $\alpha \Delta K \ge 0$, $s(\Delta K)$ remains strictly inside $(\frac{1}{16}, 1)$. In flat regions ($\Delta K = 0$), the rate settles cleanly to $\frac{1}{6}$.
* **`curvature_modulated_kernel_commutes`:** Decomposing the transition operator over an orthogonal partition of unity ($U + V + W = 1$), Lean proves that modulating the kernel by $s(\Delta K)$ preserves commutation with every symmetry generator $G$ that commutes with the base projectors.

### Geodesic Bending & $S^2$ Tangent Orthogonality (`OrbitalInvariants.lean`)
For wavepackets moving across a curved spherical manifold $S^2$:
* **Intrinsic Tangent Projection (`tangentGradient_orth_pos` & `tangent_accel_preserves_tangency`):** Proves that projecting curvature gradients onto the local tangent plane $T_c S^2$ keeps velocity vectors strictly orthogonal to the sphere normal ($\langle v, c \rangle = 0$), preventing radial drift off the manifold.
* **Deep-Well Geodesic Throttling (`effBend_bounds` & `effBend_deep_well_throttle`):** Effective geodesic bending scales as $g_{\text{eff}} = g_0 (1 - s(\Delta K))$, naturally throttling acceleration inside deep curvature wells ($s \to 1 \implies g_{\text{eff}} \to 0$) so orbiting bodies do not suffer singular slingshot instabilities.

### UV-Capped Soliton Renormalization (`SolitonScaling.lean`)
To counteract discrete mesh dispersion without causing grid-scale pinning on coarse triangulations, advected densities are sharpened by a resolution-dependent exponent:

\[\eta^*(\ell) = 1 + \min\left(\varepsilon_{\max},\; \frac{C}{4^\ell}\right)\]

* **`cappedSolitonExponent_gt_one` & `cappedSolitonExponent_le_uv_cap`:** Proves $1 < \eta^*(\ell) \le 1 + \varepsilon_{\max}$ across all subdivision levels $\ell$.
* At coarse mesh resolutions (e.g., icosahedral level $\ell = 2$, 320 faces), the UV cap ($\varepsilon_{\max} = 0.022$) prevents wavepackets from collapsing onto single triangles (Peierls–Nabarro lattice pinning). As the mesh refines ($\ell = 3$, 1,280 faces, $\eta^* = 1.015$), the exponent scales down smoothly toward the continuum limit ($\eta^* \to 1$).

---

## 4. Running the $\mathfrak{su}(2)$ Conformal Orbital Simulation

[`python/discrete_weyl_kepler_orbit.py`](../python/discrete_weyl_kepler_orbit.py) executes the complete closed loop in self-consistent form on a subdivided icosahedral sphere:

1. **Non-Abelian Link Updates:** Two wavepackets ($\rho_A, \rho_B$) source $\mathfrak{su}(2)$ edge connections $U_{ij} = \exp(i \vec{g}_{ij} \cdot \vec{\sigma}) \in SU(2)$ including a non-abelian $\sigma_z$ interaction term.
2. **Wilson Holonomy & Conformal Metric:** Face Wilson loops $W_f = U_{ij} U_{jk} U_{ki}$ yield gauge-invariant frustration $\chi_f = 1 - \frac{1}{2}\text{Re}\,\text{Tr}(W_f)$, updating $\rho_v$ and Weyl edge lengths $\ell_{ij} = \sqrt{r_i r_j}$.
3. **Semiclassical Geodesic Orbit:** Wavepacket centroids evolve via exact Levi-Civita parallel transport on $S^2$ plus throttled Yamabe curvature gradients.

Run the simulation:
```bash
python python/discrete_weyl_kepler_orbit.py
```

Across 1,200+ ticks, the simulation outputs live diagnostics confirming:
* **Topological Invariance:** `GB/pi = 4.000000000000` at every tick.
* **Geometric Validity:** `r_max/r_min < 4` at every tick.
* **Co-Moving Orbital Dynamics:** Geodesic separation, cumulative intrinsic orbital phase $\Psi$, co-moving angular momentum $L_{\text{int}}$, and non-abelian $\sum |W_z|$ holonomy flux.

---

## 5. Explicit Boundaries & Scope

* **Riemannian Spherical Topology:** Formal proofs and simulations assume closed triangulated surfaces with Euler characteristic $\chi = 2$ ($S^2$). Lorentzian $(-,+,+,+)$ spacetime signatures and full continuum Einstein field equations are out of scope.
* **Semiclassical Centroid Dynamics:** Wavepacket trajectories follow Levi-Civita parallel transport on $S^2$ steered by macroscopic Yamabe curvature gradients rather than full microscopic Hilbert-space phase interference.
