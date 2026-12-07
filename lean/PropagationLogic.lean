/-!
# Propagation Logic in Lean 4, core only, no axioms

One file. Run it with `lean PropagationLogic.lean` (Lean 4.36, no Mathlib, no Lake). The `#print axioms` lines at
the end print "does not depend on any axioms" for every result: the kernel's own report, not this comment's.

What is here (James Pugmire's framework):
- the three-letter alphabet {0, 1/2, 1}: AND as min stays in V; AND as product leaves V only at (1/2, 1/2);
  LEM and non-contradiction fail only at 1/2; double negation holds;
- readings (value, rate) mixed by Leibniz; `rate` is theta when the bottom's rate is 0; the book's hole at x = 1
  resolves by the rate channels;
- named refusals: a still bottom and a missing quotient are different answers;
- anchored ratios: a bottom carries a proof it is not zero ("10 times faster than zero" cannot be written); `same`
  is transitive;
- load rules: AND = + along a route, OR = min across routes (the tropical law), no route is theta;
- the diary's five rules: isolate, mix, rate, chain (the middle cancels only as a nonzero common factor), mix as a
  2x2 upper-triangular product in all four entries; the bathtub `when`;
- beside them, Lean's own junk values (10/0 = 0) for contrast.

The full build (zero-axiom foundation, backpropagation proved equal to forward rates, an axiom-free ring procedure,
division by rule 4, a C version checked against Lean) lives in the LEAN repository. MIT: math should not be gated.
-/

-- ===== from PL/Alphabet.lean =====
/-! The three-letter alphabet {0, 1/2, 1}. Logical laws as arithmetic consequences of V, checked by enumeration.
AND read two ways: as min (stays in V) and as product (can leave V: theta, written `none`). -/
namespace PL

inductive V3 where
  | o | h | i            -- 0, 1/2, 1
  deriving DecidableEq, Repr

namespace V3

/-- a letter as halves: 0, 1, 2 -/
def halves : V3 → Nat
  | o => 0 | h => 1 | i => 2

def neg : V3 → V3
  | o => i | h => h | i => o

/-- all nine cells written out: a wildcard pattern here compiles through a binary AND on the constructor index,
whose termination proof costs propext (ledger event 3) -/
def min : V3 → V3 → V3
  | o, o => o | o, h => o | o, i => o
  | h, o => o | h, h => h | h, i => h
  | i, o => o | i, h => h | i, i => i

def max (a b : V3) : V3 := neg (min (neg a) (neg b))

/-- quarters back to a letter, if the value is in V; otherwise theta (`none`) -/
def ofQuarters : Nat → Option V3
  | 0 => some o | 2 => some h | 4 => some i | _ => none

/-- AND as product: (a/2)(b/2) = ab/4 -/
def mul (a b : V3) : Option V3 := ofQuarters (halves a * halves b)

def all3 (p : V3 → Bool) : Bool := p o && p h && p i
def all9 (p : V3 → V3 → Bool) : Bool := all3 fun a => all3 fun b => p a b

-- L5: the product leaves V at exactly (1/2, 1/2)
theorem mul_leaves (a b : V3) : (mul a b).isNone = (a == h && b == h) := by
  cases a <;> cases b <;> rfl

-- min never leaves V: it is a total operation into V3 by its type; on the binary letters the two ANDs agree
theorem and_agree_binary : mul o o = some (min o o) ∧ mul o i = some (min o i) ∧
    mul i o = some (min i o) ∧ mul i i = some (min i i) := ⟨rfl, rfl, rfl, rfl⟩

theorem dn (a : V3) : neg (neg a) = a := by cases a <;> rfl

theorem lem_holds_binary : max o (neg o) = i ∧ max i (neg i) = i := ⟨rfl, rfl⟩
theorem lem_fails_half : max h (neg h) ≠ i := fun e => V3.noConfusion e
theorem lnc_fails_half : min h (neg h) ≠ o := fun e => V3.noConfusion e

/-- count of cells where a law fails, by enumeration -/
def fails9 (p : V3 → V3 → Bool) : Nat :=
  [o, h, i].foldl (fun n a => [o, h, i].foldl (fun m b => if p a b then m else m + 1) n) 0

theorem mul_theta_cells : fails9 (fun a b => (mul a b).isSome) = 1 := rfl
theorem min_theta_cells : fails9 (fun a b => (some (min a b) : Option V3).isSome) = 0 := rfl

end V3
end PL

-- ===== from PL/Reading.lean =====
/-! Readings (v, r): a value with its rate channel, mixed by Leibniz. No independent variable: X is a reading whose
rate channel is 1, a pattern, not a variable that something is a function of. Rate of top against bottom is the ratio
of rate channels; a 0 below is theta (`none`), and 0/0 in the value channel resolves by the next channel down. -/
namespace PL

structure Reading where
  v : Int
  r : Int
  deriving DecidableEq

namespace Reading

def add (p q : Reading) : Reading := ⟨p.v + q.v, p.r + q.r⟩
def mix (p q : Reading) : Reading := ⟨p.v * q.v, p.r * q.v + p.v * q.r⟩
def const (c : Int) : Reading := ⟨c, 0⟩
def X (c : Int) : Reading := ⟨c, 1⟩

/-- a fraction kept as a pair, unreduced; theta when the bottom is 0 -/
def rate (top bot : Reading) : Option (Int × Int) :=
  if bot.r = 0 then none else some (top.r, bot.r)

/-- a quotient top/bot at one reading: the value channel if the bottom is not 0; at 0/0, the rate channels; else theta -/
def quot (top bot : Reading) : Option (Int × Int) :=
  if bot.v ≠ 0 then some (top.v, bot.v)
  else if top.v = 0 then rate top bot
  else none

-- "At x = 3 the rate of x*x is 6": a run, checked by the kernel
theorem sq_at_3 : mix (X 3) (X 3) = ⟨9, 6⟩ := rfl

-- the book's hole: (x*x - 1)/(x - 1) at x = 1 is 0/0 in the value channel; the rate channels give 2/1
theorem hole_at_1 :
    quot (add (mix (X 1) (X 1)) (const (-1))) (add (X 1) (const (-1))) = some (2, 1) := rfl

-- the same rule away from the hole, at x = 4: 15/3
theorem hole_at_4 :
    quot (add (mix (X 4) (X 4)) (const (-1))) (add (X 4) (const (-1))) = some (15, 3) := rfl

-- a constant below: theta, not an infinity
theorem const_below_theta : rate (X 5) (const 7) = none := rfl

end Reading
end PL

-- ===== from PL/Said.lean =====
/-! Named refusals. The old `rate` and `quot` answer `none` for two different reasons (G-a review, G-b): a still
bottom (no anchor in the rate slot) and a zero value below a nonzero value (no quotient in the value slot). -/
namespace PL.Said
open PL.Reading

inductive Said where
  | ok (p : Int × Int)
  | still            -- the bottom's rate is 0: nothing to compare against
  | noQuotient       -- a nonzero value over a zero value

def rateN (t b : Reading) : Said := if b.r = 0 then .still else .ok (t.r, b.r)

def quotN (t b : Reading) : Said :=
  if b.v ≠ 0 then .ok (t.v, b.v) else if t.v = 0 then rateN t b else .noQuotient

theorem rateN_agrees (t b : Reading) (p : Int × Int) (h : rate t b = some p) : rateN t b = .ok p := by
  unfold rate at h; unfold rateN
  exact if hb : b.r = 0 then by rw [if_pos hb] at h; exact nomatch h
    else by rw [if_neg hb] at h; rw [if_neg hb]; exact congrArg Said.ok (Option.some.inj h)

theorem names_kept : rateN (X 5) (const 7) = .still ∧ quotN (X 5) (const 0) = .noQuotient ∧
    Said.still ≠ Said.noQuotient := ⟨rfl, rfl, fun e => Said.noConfusion e⟩

theorem hole_still_resolves :
    quotN (add (mix (X 1) (X 1)) (const (-1))) (add (X 1) (const (-1))) = .ok (2, 1) := rfl
end PL.Said

-- ===== from PL/Ratio.lean =====
/-! A ratio of reconfiguration: how many times faster or more. The bottom carries a proof that it is not zero (a
ratio to zero has no anchor: theta, so it is not a ratio). `same` weighs two ratios by cross-multiplying. It is
reflexive, symmetric and transitive, with no axioms. Direction is a separate letter, not handled here.
(The Int-pair `weigh` in PL.Diary relates every pair to (0,0), so it is not a scale: ledger event 9, G-a.) -/
namespace PL.Ratio

-- associativity by induction: core Nat.mul_assoc costs propext (probe, ledger event 11)
theorem add_assoc' (a b : Nat) : ∀ c, a + b + c = a + (b + c)
  | 0 => rfl
  | c + 1 => congrArg Nat.succ (add_assoc' a b c)

theorem left_distrib' (a b : Nat) : ∀ c, a * (b + c) = a * b + a * c
  | 0 => rfl
  | c + 1 => by
    show a * (b + c) + a = a * b + (a * c + a)
    rw [left_distrib' a b c, add_assoc']

theorem mul_assoc' (a b : Nat) : ∀ c, a * b * c = a * (b * c)
  | 0 => rfl
  | c + 1 => by
    show a * b * c + a * b = a * (b * c + b)
    rw [left_distrib', mul_assoc' a b c]

structure Q where
  top : Nat
  bot : Nat
  anchored : 0 < bot

def same (p q : Q) : Prop := p.top * q.bot = q.top * p.bot

theorem same_refl (p : Q) : same p p := rfl
theorem same_symm {p q : Q} (h : same p q) : same q p := h.symm

theorem same_trans {p q s : Q} (h1 : same p q) (h2 : same q s) : same p s := by
  -- d (a f) = d (e b), then cancel the anchored middle bottom d
  apply Nat.eq_of_mul_eq_mul_left q.anchored
  show q.bot * (p.top * s.bot) = q.bot * (s.top * p.bot)
  calc q.bot * (p.top * s.bot) = (p.top * q.bot) * s.bot := by
        rw [← mul_assoc', Nat.mul_comm q.bot p.top]
    _ = (q.top * p.bot) * s.bot := by rw [h1]
    _ = (q.top * s.bot) * p.bot := by
        rw [mul_assoc', Nat.mul_comm p.bot s.bot, ← mul_assoc']
    _ = (s.top * q.bot) * p.bot := by rw [h2]
    _ = q.bot * (s.top * p.bot) := by
        rw [Nat.mul_comm s.top q.bot, mul_assoc']

/-- "10 times faster than zero" cannot be written: no Q has bottom 0 -/
theorem no_ratio_to_zero (p : Q) : p.bot ≠ 0 := fun h => Nat.lt_irrefl 0 (h ▸ p.anchored)
end PL.Ratio

-- ===== from PL/Load.lean =====
/-! Load rules: AND = + along a route, OR = min across routes. The tropical law: a shared leg distributes over the
choice. -/
namespace PL

/-- cancellation, by hand: the core lemma goes through a simp lemma that costs propext (ledger event 3) -/
theorem cancel_left : ∀ (a : Nat) {b c : Nat}, a + b ≤ a + c → b ≤ c
  | 0, b, c, h => by rw [Nat.zero_add, Nat.zero_add] at h; exact h
  | a + 1, b, c, h => by
    rw [Nat.succ_add, Nat.succ_add] at h
    exact cancel_left a (Nat.le_of_succ_le_succ h)

theorem and_along_or_across (a b c : Nat) : a + min b c = min (a + b) (a + c) := by
  rw [Nat.min_def, Nat.min_def]
  exact if h : b ≤ c then by
    rw [if_pos h, if_pos (Nat.add_le_add_left h a)]
  else by
    rw [if_neg h, if_neg (fun h' => h (cancel_left a h'))]

/-- routes as lists of leg loads; a route costs its sum (AND), a choice costs its cheapest (OR) -/
def along : List Nat → Nat := List.foldl (· + ·) 0
def across : List (List Nat) → Option Nat
  | [] => none                       -- no route: theta, not infinity
  | r :: rs => some ((rs.map along).foldl min (along r))

theorem two_routes : across [[3, 4], [2, 2, 2]] = some 6 := rfl
theorem no_route : across [] = none := rfl

end PL

-- ===== from PL/Diary.lean =====
/-! The diary's five rules (James Pugmire), in Lean core:
  1. Reading = (value, rate)      2. isolate v = (v, 1)      3. (a,b) x (c,d) = (ac, ad + bc)
  4. rate(top, bottom) = top.rate / bottom.rate, theta when bottom.rate = 0
  5. chain: rate(w,x) = rate(w,y) x rate(y,x), the middle cancels
A ratio is kept as a pair and weighed by cross-multiplication: = between ratios is a scale, not identity of pairs. -/
namespace PL.Diary
open PL.Reading

def isolate (v : Int) : Reading := ⟨v, 1⟩

/-- two ratios weigh the same: a/b ~ c/d when a * d = c * b -/
def weigh (p q : Int × Int) : Prop := p.1 * q.2 = q.1 * p.2

def rmul (p q : Int × Int) : Int × Int := (p.1 * q.1, p.2 * q.2)

/-- the same factor on top and bottom -/
def scale (k : Int) (p : Int × Int) : Int × Int := (k * p.1, k * p.2)

/-- the order of mixing, by cases on sign down to Nat: core Int.mul_comm is proved through eq_self, which costs
propext (ledger event 7) -/
theorem mul_comm' : ∀ a b : Int, a * b = b * a
  | .ofNat m, .ofNat n => congrArg Int.ofNat (Nat.mul_comm m n)
  | .ofNat m, .negSucc n => congrArg Int.negOfNat (Nat.mul_comm m n.succ)
  | .negSucc m, .ofNat n => congrArg Int.negOfNat (Nat.mul_comm m.succ n)
  | .negSucc m, .negSucc n => congrArg Int.ofNat (Nat.mul_comm m.succ n.succ)

-- D4
def pow : Reading → Nat → Reading
  | _, 0 => ⟨1, 0⟩
  | p, n + 1 => mix (pow p n) p

theorem x5_at_4 : pow (isolate 4) 5 = ⟨1024, 1280⟩ := rfl
theorem five_groups : mix (const 5) (isolate 4) = ⟨20, 5⟩ := rfl
theorem rate_of_x5 : rate (pow (isolate 4) 5) (isolate 4) = some (1280, 1) := rfl

theorem rate_some (t b : Reading) (h : b.r ≠ 0) : rate t b = some (t.r, b.r) := by
  show (if b.r = 0 then none else some (t.r, b.r)) = some (t.r, b.r)
  rw [if_neg h]

/-- D2: routed through y, the ratio is the direct ratio with y's rate on top and bottom: the middle cancels only
because it is a nonzero common factor -/
theorem chain (w y x : Reading) (hy : y.r ≠ 0) (hx : x.r ≠ 0) :
    rate w y = some (w.r, y.r) ∧ rate y x = some (y.r, x.r) ∧ rate w x = some (w.r, x.r) ∧
    rmul (w.r, y.r) (y.r, x.r) = scale y.r (w.r, x.r) :=
  ⟨rate_some w y hy, rate_some y x hx, rate_some w x hx,
   show (w.r * y.r, y.r * x.r) = (y.r * w.r, y.r * x.r) by rw [mul_comm' w.r y.r]⟩

/-- G-a in Lean: weigh is not a scale once a bottom may be 0 -/
theorem weigh_through_zero : weigh (1, 1) (0, 0) ∧ weigh (0, 0) (2, 1) ∧ ¬ weigh (1, 1) (2, 1) :=
  ⟨show (1 : Int) * 0 = 0 * 1 by decide, show (0 : Int) * 1 = 2 * 0 by decide,
   show ¬ ((1 : Int) * 1 = 2 * 1) by decide⟩

/-- an unanchored middle: the direct ratio exists, the route through the middle is theta -/
theorem chain_middle_theta :
    rate (isolate 3) (isolate 2) = some (1, 1) ∧ rate (isolate 3) (const 7) = none := ⟨rfl, rfl⟩

-- D3: mix is a product of 2x2 upper-triangular matrices; the rate entry sums two paths
structure M2 where
  a : Int
  b : Int
  c : Int
  d : Int

def toM (p : Reading) : M2 := ⟨p.v, p.r, 0, p.v⟩
def mm (x y : M2) : M2 := ⟨x.a * y.a + x.b * y.c, x.a * y.b + x.b * y.d, x.c * y.a + x.d * y.c, x.c * y.b + x.d * y.d⟩

-- own sign-case lemmas: core Int.zero_mul, zero_add, add_comm cost propext (G-d review, ledger event 9)
theorem zero_mul' : ∀ a : Int, 0 * a = 0
  | .ofNat n => congrArg Int.ofNat (Nat.zero_mul n)
  | .negSucc n => show Int.negOfNat (0 * n.succ) = 0 by rw [Nat.zero_mul]; rfl

theorem zero_add' : ∀ a : Int, 0 + a = a
  | .ofNat n => congrArg Int.ofNat (Nat.zero_add n)
  | .negSucc _ => rfl

theorem add_comm' : ∀ a b : Int, a + b = b + a
  | .ofNat m, .ofNat n => congrArg Int.ofNat (Nat.add_comm m n)
  | .ofNat _, .negSucc _ => rfl
  | .negSucc _, .ofNat _ => rfl
  | .negSucc m, .negSucc n => congrArg Int.negSucc (congrArg Nat.succ (Nat.add_comm m n))

/-- all four entries: the 0 below the diagonal is proved, not only commented: no route back from rate to value -/
theorem mix_matrix_full (p q : Reading) : toM (mix p q) = mm (toM p) (toM q) := by
  have h1 : p.v * q.v + p.r * 0 = p.v * q.v := by rw [Int.mul_zero, Int.add_zero]
  have h2 : p.v * q.r + p.r * q.v = p.r * q.v + p.v * q.r := add_comm' _ _
  have h3 : 0 * q.v + p.v * 0 = 0 := by rw [zero_mul', Int.mul_zero, Int.add_zero]
  have h4 : 0 * q.r + p.v * q.v = p.v * q.v := by rw [zero_mul', zero_add']
  show M2.mk (p.v * q.v) (p.r * q.v + p.v * q.r) 0 (p.v * q.v) =
    M2.mk (p.v * q.v + p.r * 0) (p.v * q.r + p.r * q.v) (0 * q.v + p.v * 0) (0 * q.r + p.v * q.v)
  rw [h1, h2, h3, h4]

/-- the 2-of-4 statement the review found (G-d), kept as it was -/
theorem mix_is_matrix_product (p q : Reading) :
    (mm (toM p) (toM q)).a = (mix p q).v ∧ (mm (toM p) (toM q)).b = q.r * p.v + p.r * q.v := by
  refine ⟨?_, ?_⟩
  · show p.v * q.v + p.r * 0 = p.v * q.v
    rw [Int.mul_zero, Int.add_zero]
  · show p.v * q.r + p.r * q.v = q.r * p.v + p.r * q.v
    rw [mul_comm' p.v q.r]

-- D5: when = the reading at which a gap's value is used up: -v / r, theta when r = 0
def when (g : Reading) : Option (Int × Int) := if g.r = 0 then none else some (-g.v, g.r)

theorem room_runs_out : when ⟨32, -2⟩ = some (-32, -2) ∧ weigh (-32, -2) (16, 1) ∧ 32 + 16 * (-2) = (0 : Int) :=
  ⟨rfl, show (-32 : Int) * 1 = 16 * (-2) by decide, by decide⟩
theorem still_tub : when ⟨8, 0⟩ = none := rfl
end PL.Diary

-- ===== from PL/Junk.lean =====
/-! Lean core answers a ratio slot with a value. A ratio to zero has no anchor (theta), yet `/` returns 0, so two
different ratios to zero are provably equal. Truncated subtraction does the same for leaving Nat. -/
namespace PL.Junk
theorem ratio_to_zero : (10 : Nat) / 0 = 0 := rfl
theorem two_ratios_equal : (1 : Nat) / 0 = (2 : Nat) / 0 := rfl
theorem int_ratio_to_zero : (-7 : Int) / 0 = 0 := by decide
theorem ratio_law_breaks : (1 : Nat) / 0 * 0 ≠ 1 := by decide
theorem leaving_nat : (2 : Nat) - 5 = (3 : Nat) - 7 := rfl
/-- the PL reading answers the same slot with theta -/
theorem pl_ratio_to_zero : PL.Reading.rate (PL.Reading.X 10) (PL.Reading.const 0) = none := rfl
end PL.Junk

-- ===== the kernel's report =====
#print axioms PL.V3.mul_leaves
#print axioms PL.V3.lem_fails_half
#print axioms PL.V3.dn
#print axioms PL.Reading.hole_at_1
#print axioms PL.Said.rateN_agrees
#print axioms PL.Said.names_kept
#print axioms PL.Ratio.same_trans
#print axioms PL.Ratio.no_ratio_to_zero
#print axioms PL.and_along_or_across
#print axioms PL.Diary.rate_of_x5
#print axioms PL.Diary.chain
#print axioms PL.Diary.mix_matrix_full
#print axioms PL.Diary.room_runs_out
#print axioms PL.Junk.two_ratios_equal
