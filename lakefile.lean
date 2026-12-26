lakefile.lean
import Lake
open Lake DSL
package «DiscreteWeyl» where
leanOptions := #[
⟨`autoImplicit, false⟩
]
require mathlib from git
"https://github.com" @ "v4.14.0"
@[default_target]
lean_lib «DiscreteWeyl»
