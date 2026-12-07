# Propagation Logic in Lean 4

`PropagationLogic.lean`: one file, Lean 4.36 core only (no Mathlib, no Lake). Run:

```
lean PropagationLogic.lean
```

Every `#print axioms` line at the end should print **"does not depend on any axioms"**. That's the kernel's report,
so this README is not the evidence.

It holds:
- the three-letter alphabet (AND as min vs as product; LEM and LNC fail only at 1/2);
- readings with θ;
- named refusals;
- anchored ratios ("10× faster than zero" cannot be written);
- the load rules (AND = + along, OR = min across);
- the diary's five rules (isolate, mix, rate, chain, mix as a 2×2 product);
- Lean's junk values beside them, for contrast.

The full build lives in the LEAN repository: the zero-axiom foundation, backpropagation proved equal to forward
rates, an axiom-free ring procedure whose normal forms stay labels, division by rule 4 with per-node refusal, and a C
version checked against Lean and Python.

Notes on Lean itself, found while building this:
- Core lemmas such as `Int.mul_comm`, `Nat.mul_assoc` and `List.getD` carry propext through their proofs or
  compiled matches. Here those laws are re-proved by induction or by sign cases.
- A wildcard pattern over constructors compiles through a binary AND on the constructor index, and its termination
  proof costs propext. Every case is therefore written out.
