# AI & Deep Learning Guide: Non-Dissipative Activation Stabilization

**Relevant Files:** [`pytorch/kam_stabilizer.py`](../pytorch/kam_stabilizer.py) | [`pytorch/benchmark.py`](../pytorch/benchmark.py) | [`DiscreteWeyl/SpectralFeedback.lean`](../DiscreteWeyl/SpectralFeedback.lean)

---

## 1. The Bottleneck: Destructive Normalization

In deep neural architectures—especially deep transformer stacks, recurrent state-space models, and low-precision (FP16/INT8) inference pipelines—activations frequently develop **extreme single-channel outliers** (often called activation spikes or attention sinks).

Standard normalization layers (`LayerNorm`, `RMSNorm`) prevent numerical overflow by dividing the entire activation vector by its root-mean-square magnitude:

\[\hat{x} = \frac{x}{\text{RMS}(x)}\]

While division keeps numbers bounded, it creates three structural bottlenecks:
1. **Signal Crushing:** When a single channel spikes to `500.0`, dividing the whole vector down squashes every other active feature channel near zero, destroying relative feature contrast.
2. **Dissipative Energy Loss:** Rescaling throws away the true magnitude of the hidden state at every layer, forcing subsequent weights to re-amplify lost signal.
3. **Gradient Degradation Across Depth:** Repeatedly projecting onto a fixed hypersphere without preserving phase structure causes gradients to either vanish or distort across ultra-deep stacks.

---

## 2. How `HybridKAMStabilizer` Solves It

Instead of dividing spikes down, **`HybridKAMStabilizer` folds spikes sideways** into neighboring channels while locking the exact L₂ norm of the vector. It operates in **O(d) time and memory** (linear in hidden dimension d).

Under the hood, each forward pass executes four geometric operations:

### Step 1: Oscillator Pairing & Golden-Ratio Phase Shear
The d-dimensional vector (where d is even) is grouped into d/2 complex-like 2D pairs \((x_{2k}, x_{2k+1})\) with local energy \(r_k^2 = x_{2k}^2 + x_{2k+1}^2\). Each pair undergoes a twist-map rotation:

\[\theta_k = \omega_k + \alpha \ln(1 + r_k^2)\]

* **Incommensurate Frequencies (\(\omega_k\)):** Driven by the golden ratio \(\phi^{-1} = \frac{\sqrt{5}-1}{2}\) across channels and layer depth (`layer_index`), preventing periodic resonance or mode-locking across deep stacks.
* **Amplitude-Dependent Twist (\(\alpha \ln(1 + r_k^2)\)):** High-energy pairs rotate at a slightly different rate than low-energy pairs, breaking phase alignment before mixing.

### Step 2: Energy-Imbalance Flux Mixing
Each pair k is coupled to a coprime-strided partner pair p(k). The stabilizer computes the normalized energy difference between the two pairs:

\[\text{imbalance}_k = \tanh\left(\frac{r_k^2 - r_{p(k)}^2}{\tau_0}\right)\]

It then applies an orthogonal 2D rotation by angle \(\phi_{\text{mix}} = \gamma \cdot \text{imbalance}_k\). 
* When two paired channels have equal energy, \(\text{imbalance}_k = 0\) and no mixing occurs.
* When one channel contains a massive spike and its partner does not, the rotation smoothly transfers energy from the spiking pair into the quieter partner pair.

### Step 3: Exact L₂ Norm Lock
An explicit radial projection (`scale = x_norm / out_norm`) restores the exact Euclidean norm of the input vector x. Up to this step, the transformation is **strictly non-dissipative**: zero energy is lost, and a sharp single-channel spike is dispersed across the representation without shrinking the vector.

### Step 4: Coherence-Gated Entropy Venting (Safety Valve)
If an input genuinely carries runaway energy *and* lacks directional structure, pure rotation is not enough. The layer computes two scalar diagnostics per token:
1. **Excess RMS Energy:** \(\max(0, \text{RMS}(x) - E_{\text{ceiling}})\)
2. **Phase Disorder:** 1 - coherence, where coherence measures how aligned the 2D oscillator vectors are across the hidden dimension.

Damping is applied only when **both** conditions occur simultaneously:

\[\text{damping} = \exp\Big(-\text{ReLU}(\beta) \cdot \text{excess\_energy} \cdot (0.1 + \text{disorder})\Big)\]

Structured, high-energy signals pass through unattenuated; incoherent numerical blow-ups are smoothly vented.

---

## 3. Connection to the Lean 4 Proofs

The PyTorch module is the continuous neural realization of the spectral steering mechanics verified in [`DiscreteWeyl/SpectralFeedback.lean`](../DiscreteWeyl/SpectralFeedback.lean):
* **`curvature_modulated_kernel_commutes`:** Proves that modulating a transition kernel by local curvature/imbalance preserves underlying symmetry commutation.
* **`curvature_rate_in_semigroup_band`:** Guarantees the mixing rate stays strictly inside (1/16, 1), preventing both frozen dynamics (rate → 0) and oscillatory sign-flipping (rate ≥ 1).

---

## 4. Quick Integration & Benchmarks

`HybridKAMStabilizer` is a drop-in `torch.nn.Module` requiring no extra dependencies beyond PyTorch:

```python
import torch
from pytorch.kam_stabilizer import HybridKAMStabilizer

# Drop into any even-dimensional residual stream or pre-attention block
stabilizer = HybridKAMStabilizer(
    dim=512,
    tau_0=1.0,              # Energy sensitivity scale (learnable)
    coupling_strength=0.5,  # Max sideways folding angle (learnable)
    entropy_vent_rate=0.05, # Damping rate for incoherent spikes (learnable)
    energy_ceiling=4.0,     # RMS threshold before entropy venting activates
    layer_index=0,          # Offsets golden-ratio frequencies across depth
)

x = torch.randn(8, 128, 512)
y = stabilizer(x)  # Preserves shape, dtype, and L2 norm (below energy_ceiling)
```

### Running the Included Benchmark
Run `python pytorch/benchmark.py` to reproduce two diagnostic tests:
1. **Single-Layer Spike Folding:** Injects a `+500.0` outlier into a 64-dimensional vector (`energy_ceiling=100.0`). Verifies exact $L_2$ conservation (`diff ~ 1e-5`) while dispersing peak channel magnitude sideways and maintaining clean backward gradients.
2. **48-Layer Deep Orthogonal Stack:** Passes vectors with a `+25.0` outlier through 48 sequential linear layers comparing `LayerNorm`, `RMSNorm`, and `HybridKAMStabilizer` on output/input energy ratio, peak activation, and input gradient norm.

---

## 5. Practical Boundaries & When Not to Use It

* **Even Dimensions Only:** `dim` must be an even integer $\ge 2$ because channels are paired into 2D oscillators.
* **Not an Affine Projection:** `HybridKAMStabilizer` contains only 3 scalar learnable parameters (`log_tau`, `gamma`, `vent_beta`). It redistributes energy geometrically; it does not replace linear projections (`nn.Linear`) or learned per-channel gain/bias weights when feature re-weighting is needed.
* **FP32 Internal Math:** For numerical stability during `log1p` and trigonometric rotations, the forward pass casts inputs to `float32` internally and casts back to the original `dtype` (`fp16`/`bf16`) on return.
