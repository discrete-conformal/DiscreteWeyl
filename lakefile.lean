import Lake
open Lake DSL

package «DiscreteWeyl» where
  leanOptions := #[
    ⟨`autoImplicit, false⟩
  ]

require mathlib from git
  "https://github.com/leanprover-community/mathlib4.git" @ "v4.14.0"

@[default_target]
lean_lib «DiscreteWeyl» where
  roots := #[
    `DiscreteWeyl.ProjectiveFiber,
    `DiscreteWeyl.SimplicialGauge,
    `DiscreteWeyl.GaugeToMetric,
    `DiscreteWeyl.ConformalMetric,
    `DiscreteWeyl.SpectralFeedback,
    `DiscreteWeyl.OrbitalInvariants,
    `DiscreteWeyl.SolitonScaling,
    `DiscreteWeyl.AdvectionSimplex,
    `DiscreteWeyl.KAMActionAngle,
    `DiscreteWeyl.Lyapunov,
    `DiscreteWeyl.MultiScale,
    `DiscreteWeyl.Quaternion4D,
    `DiscreteWeyl.CoherenceGate,
    `DiscreteWeyl.LatentTo600Cell,
    `DiscreteWeyl.ReggeToWeyl,
    `DiscreteWeyl.LorentzSpinorUnfolding,
    `DiscreteWeyl.DimensionalReduction,
    `DiscreteWeyl.StandardModelFiber,
    `DiscreteWeyl.AnomalyAndBreaking,
    `DiscreteWeyl.ImpedanceAndPredictions,
    `DiscreteWeyl.ContinuumConvergence,
    `DiscreteWeyl.SpacetimeExtension,
    `DiscreteWeyl.UnifiedEngine

  ]
