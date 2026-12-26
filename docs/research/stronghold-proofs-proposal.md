# Proofs as a library: Cornerstone, contracts and a provable Stronghold

Proposed on 2026-12-13. As of 2026-12-15 the [progress log](#15-progress-log)
records passing checks for all eight [roadmap steps](#12-roadmap), with
the supported fragments and trust assumptions for each. Syntax marked
"proposed" is not accepted Tower source. Statements about current Tower cite
files at `84d5b03d`. Statements about other systems are summarized under
[Research notes](#13-research-notes) with their sources. This builds on the
journal's two Stronghold entries of 2026-11-21 (journal lines 32186–32657)
and does not replace their decisions.

## Short answer

Yes. Tower is already a language written as a library:
- every file starts from the 61-line Bedrock grammar seed;
- Foundation's syntax and standard types are ordinary source;
- `tower.tower` calls itself "an ordinary source module supplying Tower's
  surface language", and `import tower;` resolves that file, not the
  compiler.

The proposal carries that structure past grammar. A whole language, with
its meaning, safety rules and proofs, becomes something you write as
modules:

| Part of a language | Today | Proposed |
| --- | --- | --- |
| Grammar | modules over the Bedrock seed | unchanged |
| Meaning of surface constructs | the compiler's checker (about 28,000 lines of `semantic_*.tower`) decides what `while`, `match` or `foreach` mean, by rule name | modules, through `run` and `check` blocks ([section 5.1](#51-replace-run-and-check), [section 6](#6-audit-compiler-features-that-could-move-to-userland)) |
| Logic | none | a module, such as `hol.tower`, over a second seed |
| Proofs | none | modules for proof syntax, tactics and solvers |
| Safety | none; Foundation is raw by design | Stronghold: one importable module of grammar, checkers and proofs |

Tower is half a library today: its grammar is a module, but its meaning is
compiled into the checker. The proposal makes it a whole library.

What stays in the compiler is Foundation (its operations, checker,
interpreter and backends) and two small seeds:
- **Bedrock** declares grammar rules and checks that text fits them.
- **Cornerstone**, new here, declares inference rules and checks that a
  proof fits them.

Everything else is ordinary modules: theorem syntax, contracts, tactics,
solver integration, the borrow checker, ECS scheduling rules, shader rules
and the wording of every diagnostic. A language built straight on Bedrock
can use both seeds to get grammar, logic, meaning and machine-checked proofs
without Tower ([example 3.6](#36-declaring-a-logic-from-bedrock)).

At the scale of a single feature, this is the move that gave Tower
`decltype`: the compiler answers one narrow question, and a module chooses
the spelling.

| Spelling (module) | Rewrites to | The question the compiler answers |
| --- | --- | --- |
| `decltype(e)` | `inspect_operand(e).static_type` | What type is this? |
| `comptime(e)` | `inspect_operand(e).staged_value` | What value is this? |
| `sizeof e` | `operand_layout(e).size` | How big is this on the target? |
| `prove claim;` (proposed) | `inspect_operand(claim).proof` | Has someone shown this is true, in steps Cornerstone accepts? |

Three design rules follow from that:

1. **Untrusted search, trusted check.** Anything clever (grammar, macros,
   tactics, SMT solvers, borrow inference, an LLM writing proofs) can be
   wrong without making a wrong claim pass. It must hand Cornerstone
   something small to check. Lean, HOL Light and Isabelle are built this
   way, and Tower's grammar already is: a `replace` expansion is re-checked
   as ordinary code, so a bad rule cannot break type checking.
2. **Proofs are about Foundation's meaning, not about a backend.**
   Foundation's 39 operation kinds get one formal meaning, written as an
   ordinary Tower definition. Bytecode, LLVM, Wasm, C and SPIR-V output are
   checked against that meaning (see [assurance levels](#8-bytecode-backends-and-assurance-levels)).
   A bug in a backend is then a backend bug. It does not weaken the proof.
3. **Words, not sigils.** Proofs state what is now known, errors show
   concrete values and timelines, and every keyword is a grammar rule a
   team can rename. The kernel never sees spelling.

**How this relates to Lean.** Lean is built the same way. A small kernel
checks proofs. Nearly everything else a Lean user sees, including `match`,
`do` notation, tactics and `simp`, is Lean code outside the kernel, using
the same extension mechanism users have, and the kernel re-checks what it
produces. `replace`, `run` and `check` are Tower's version of that outer
part. They make proof syntax and proof automation importable, but they
prove nothing themselves. Proofs come from Cornerstone, a logic module and
a formal meaning for Foundation.
[Section 2.1](#21-where-proofs-come-from) follows one memory-safety proof
through every layer.

**On Lean's tests:** we can match Lean exactly at the level where exactness
matters, the kernel. Lean's surface tests check Lean's own syntax,
elaborator and error text, so a different syntax cannot pass them by
definition. The plan in [section 7](#7-lean-what-same-behavior-can-mean) is a
Lean-compatible checker module, tested on the Lean Kernel Arena (238 cases
to accept or reject) and Mathlib's export. It also uses Lean as an
independent auditor of Tower proofs.

## 1. The pattern Tower already has

The whole language is already source:
- `bedrock.tower` (61 lines) declares the grammar of grammar declarations.
- `foundation_syntax.tower` and `types.tower` declare Foundation's syntax
  and its standard types.
- `tower.tower:3–6` describes itself as "an ordinary source module
  supplying Tower's surface language". An existing compiler reads those
  rules while compiling its successor.

Individual features follow the same pattern. `scaffolding/tower.tower:117–128` defines `decltype` and `comptime` as
one-line replacement rules over two compiler queries. `sizeof`, `alignof`,
`countof`, `offsetof`, `default`, `bytesof`, the ranged `for`, `is null`
and `implicit` are also replacement rules. Implicit numeric conversions are
ordinary functions tagged with an attribute (`types.tower:24–58`). `assert`
itself is a replacement rule in `library/testing.tower:6–9`:

```tower
parse Statement |= 'assert' '(' $condition:TowerExpression ')' ';'
    => replace { if !($condition) { trap("Assertion failed", source_offset()); } };
```

`examples/increment.tower` adds `x++` and `++x` with two rules and two
ordinary functions. `syntax(Rule)` values (`docs/tower.md:297–560`) let
compile-time code receive, walk and return parse trees, as Lean's `Syntax`
does. Attributes are typed staged values on declarations
(`docs/attributes.md`), which is how Lean's `@[simp]` and `@[instance]`
register things too.

The limit is just as visible. `semantic_statements.tower:758–775`
dispatches on rule names, and about 28,000 lines of `semantic_*.tower`
know what `TowerMatch`, `TowerWhile`, `TowerFor`, `TowerForeach`,
`TowerDefer` and the others mean. `semantic_source_bindings.tower:96–98`
says it directly: *"Extension statements need an explicit binding/effect
contract before they can establish early immutability."* A user's statement
can be spelled in userland, but it cannot yet take part in the compiler's
checks. That gap is what the hooks in [section 5](#5-what-the-compiler-must-add-and-nothing-more)
close.

## 2. Layers and what you trust

```text
Bedrock       grammar seed      text   -> trees       exists, 61 lines
Cornerstone   logic seed        trees  -> facts       new, trusted, target under 2,000 lines
Foundation    typed operations  + one formal meaning  exists; the meaning is new
Tower         surface language                        exists (tower.tower, 236 lines)
Stronghold    safety profile    checkers + proofs     library
```

Bedrock stays grammar-only. The repository rules keep Bedrock and Foundation
small, and a language that never proves anything should not pay for a proof
checker. Cornerstone is the second seed. A language built straight on
Bedrock can import Cornerstone, declare its own logic and its own meaning,
and get machine-checked proofs without Foundation or Tower. That is the
"build your own verified language from Bedrock" path
([example 3.6](#36-declaring-a-logic-from-bedrock)).

What each kind of claim trusts:

| Claim | You trust | Can be wrong without breaking the claim |
| --- | --- | --- |
| "This theorem holds" | Cornerstone; the logic's declared rules; the toolchain running Cornerstone | tactics, solvers, macros, LLMs, the IDE |
| "This function meets its contract" | the above, Foundation's meaning, and the verification-condition generator until its soundness theorem is proven | the generator, once that theorem is proven |
| "This program never reaches undefined behavior" | the above plus build-approved trusted modules, each listed in the trust report | Stronghold's checkers, once they produce checked evidence |
| "The executable does the same" | the backend at level 1, a per-build validator at level 2, only the proven translation at level 3 ([section 8](#8-bytecode-backends-and-assurance-levels)) | the backend itself, from level 2 up |

As the journal already decided, trust is assigned by build or module policy
and never by an annotation a user can forge (journal 32226–32233). Proofs
make that enforceable. A fact is a checked handle, not a boolean a function
can return.

### 2.1 Where proofs come from

`replace`, `run` and `check` prove nothing. They decide how code is
written, what it turns into and which problems are reported. A proof needs
three other pieces:

- a logic to state claims in, declared as a module such as `hol.tower`;
- a formal meaning for Foundation, written in that logic, saying what each
  of its 39 operation kinds does;
- Cornerstone, which accepts a proof only when every step follows a rule of
  the logic.

Lean divides the work the same way:

| Job | Lean | Tower (proposed) | Trusted? |
| --- | --- | --- | --- |
| How code and proofs are written | `syntax`, `notation`, `macro` | `parse` rules with `replace` | no |
| What a construct turns into | macros and elaborators, written in Lean | `run` blocks | no |
| Finding proofs | tactics such as `simp`, `omega` and `bv_decide` | ordinary functions and recorded solver calls, used from `check` blocks | no |
| Checking proofs | the kernel | Cornerstone | yes |
| What claims are made of | Lean's type theory | a logic module, HOL by default | yes, its rules |
| What a program does | nothing extra: a Lean program is a term of the logic | Foundation's formal meaning | yes; it is the specification |

The last row is the real difference. A Lean program is already a term of
Lean's logic, so proofs can reason about it directly. A Tower program is
imperative Foundation code, so the logic needs a definition of what that
code does. Writing it is the largest new piece of this proposal (roadmap
step 4).

A proof is about the code after every `replace` and `run` has finished,
which is Foundation. No expansion, in the compiler or in a module, has to be
trusted for the proof to hold. A wrong expansion produces different code,
and the proof is then about that code. If the proof succeeds, the code that
runs meets the claim, whatever the expansion did. That is what makes it safe
to let users write their own `run` blocks and checkers. Moving `match` or
`foreach` out of the compiler serves the goal of a whole language written as
modules; proofs would hold either way.

**One memory-safety proof, step by step.**

```tower
fn first(items: read list(u32)): u32
    requires items.length > 0
{
    return items[0];
}
```

1. *Spelling (untrusted).* The contracts module records the `requires`
   clause and removes it from the code. The module that defines `list`
   turns `items[0]` into Foundation code that checks the index first, with
   `if 0 >= items.length { trap; }`, and then loads the element.
2. *The claim.* In Foundation's meaning, whenever `items.length > 0` holds
   on entry, no step reads memory the function may not read, and the trap
   is never reached.
3. *Search (untrusted).* Stronghold's `check` block turns the claim into
   goals such as "`0 >= items.length` is false". A tactic or a recorded
   solver answer returns a derivation for each goal.
4. *Check (trusted).* Cornerstone checks each derivation step by step
   against the logic and Foundation's meaning, and returns a `Fact`.
5. *Use.* The fact says the trap never fires, so the compiler may delete
   the bounds check. The trust report lists what the fact relied on.

Without the `requires` clause, step 3 fails, and the module reports the
counterexample: `items[0]` reads past the end when `items.length == 0`.

**Making every program safe, not just one.** There are two routes:

- *Once for the language.* Prove that every program Stronghold's checker
  accepts is memory safe. RustBelt did this for a core of Rust, in Coq.
  Afterward a program only has to pass the checker. The proof is large.
  When a rule changes, the parts of the proof that use that rule must be
  updated, and the proof checker points at each step that no longer holds.
- *Per program.* The checker emits evidence for each program, and
  Cornerstone checks it. The checker can have bugs without making a false
  claim pass, and no large theorem is needed. Section 4.5 starts here.

Rules that are still changing are not a reason to wait. Most changes never
reach a proof:
- New syntax and `run` rules change only which Foundation code is produced,
  and proofs are about that code.
- Better borrow inference changes only how evidence is found.
- New diagnostics change only wording.

What a proof does depend on is Foundation's meaning and the permission
rules that evidence is checked against: who owns, reads or writes what, and
which accesses must not overlap. Section 4.5 keeps those rules in a small
checker, separate from the large inference. So the per-program route can
start while the language changes. The once-for-the-language proof can then
target only that small checker, after its rules stop moving. Rust followed
the same order: 1.0 shipped in 2015, and RustBelt was published in 2018.

Type safety takes the same two routes. Raw Foundation is unsafe by design,
since `bits` and `copy` can write any byte, so the claim is about programs
that pass Stronghold's checks.

## 3. What it would look like

All syntax in this section is proposed. Every keyword below is an ordinary
`parse`/`token` rule in an importable module.

### 3.1 Contracts that explain themselves

Try the [sum](../../scaffolding/examples/sum_contract.tower) and
[sort](../../scaffolding/examples/sort_contract.tower) examples.
The [guide](../../scaffolding/stronghold/README.md) describes the two
supported contract forms, offline checks, trust assumptions and
intentional failure cases. This section describes the intended design.

**Who proves the arithmetic?** The logic library would define natural
numbers and establish the basic arithmetic laws once. A caller could
write `2` directly. For example, if the library defines `2` as the
successor of `1`, unfolding that definition settles the equality.
An identity such as `n + 0 == n` can use a shared lemma. Any automation
that relies on a lemma must still provide a derivation the checker accepts.

The interesting question for a programmer is whether the operation in
the program agrees with the one in the claim. The mathematical successor
of 255 is 256. A wrapping byte increment gives 0. To justify using the
mathematical result for a byte `x`, we need evidence that `x < 255`.
A guard, a caller's contract or a loop invariant might provide it.
The runnable [byte successor example](../../scaffolding/examples/checked_successor.tower)
uses today's grammar hooks to check a known input at compile time.
Proving the bound for a variable is a later roadmap check.

```tower
import tower;
import stronghold.contracts;

fn triangle(n: nat): nat {              // nat: a math-only whole number, never wraps
    if n == 0 { return 0; }
    return n + triangle(n - 1);
}

fn sum_to(count: u32): u64
    ensures result == triangle(count)
{
    var total: u64 = 0;
    for (var i: u32 = 1; i <= count; i++)
        keeps total == triangle(i - 1)  // "this stays true every time around"
    {
        total += i;
    }
    return total;
}
```

In claims (`ensures`, `keeps`, `requires`), numbers are mathematical. In
code, numbers keep Tower's wrapping machine semantics. Every place where the
two can differ becomes a question for the checker. SPARK takes the same
approach. The checker answers:

```text
sum.tower:13: this loop may never finish
    for (var i: u32 = 1; i <= count; i++)
                         ^^^^^^^^^^
  when count = 4_294_967_295, `i <= count` is true for every u32,
  so `i++` wraps from 4_294_967_295 to 0 and the loop starts over.
  help: count in a wider type:  for (var i: u64 = 1; i <= count; i++)
```

With the counter widened, it proves the rest automatically: `total += i`
never exceeds u64, `keeps` holds on entry and after each pass, and at exit
`i == count + 1`, so `ensures` follows. No proof text is written. Most
contract checking should look like this.

Your sort note from `todo.txt` becomes:

```tower
fn sort(items: write list(i32))
    ensures sorted(items)
    ensures same_items(items, before(items))

fn sorted(items: read list(i32)): bool {
    return for every i in 1 .. items.length: items[i - 1] <= items[i];
}
```

After `sort(a);` the caller knows `sorted(a)`, so `a[1] >= a[0]` (when
`a.length >= 2`) is known without a runtime check. That is the "code truth
attached" idea from the note. Writing the note's strict `>` instead
(`items[i - 1] < items[i]`) gets a concrete answer: *cannot show
`sorted(items)` after sorting: for items = [1, 1], `items[0] < items[1]`
is false. Equal items end up next to each other.*

### 3.2 Proofs that read like an explanation

When automation cannot finish, you write the idea. Each step states what is
now known and why.

```tower
theorem triangle_formula(n: nat)
    shows 2 * triangle(n) == n * (n + 1)
proof by induction on n {
    when n == 0:
        both sides are 0, by computing;
    when n == k + 1, knowing 2 * triangle(k) == k * (k + 1):
        2 * triangle(k + 1)
            == 2 * (k + 1) + 2 * triangle(k)   because triangle unfolds once
            == 2 * (k + 1) + k * (k + 1)       because of what we know about k
            == (k + 1) * (k + 2)               by algebra;
}
```

The same proof in Lean 4 with Mathlib:

```lean
theorem triangle_formula (n : Nat) : 2 * triangle n = n * (n + 1) := by
  induction n with
  | zero => rfl
  | succ k ih => rw [triangle, Nat.mul_add, ih]; ring
```

The Lean version is shorter, but a reader has to replay it in their head to
learn what `ih` says or what `rw` left behind. The Tower version says what is
known at every line, as Isabelle's Isar does. A short form such as
`proof by induction on n, algebra;` is still allowed. It is a different
grammar rule over the same tactics. The IDE can show the facts known at each
line as inline hints, like Lean's infoview but placed in the text.

### 3.3 Borrowing with words

Stronghold uses three words for parameters and the same three words
everywhere else: `read` (shared, temporary), `write` (exclusive, temporary)
and `own` (moves in). A returned view says where it comes from with `from`.
There are no lifetime parameters. Struct fields cannot hold temporary views;
lasting references are handles, as the journal's four-concept design
specifies (handle, borrow, scope, access capability).

```tower
import stronghold;

fn first(items: read list(u32)): read u32 from items
    requires items.length > 0
{
    return items[0];
}

fn add_bonus(scores: write list(u32))
    requires scores.length > 0
{
    var best = first(scores);
    scores.push(99);
    print(best);
}
```

```text
bonus.tower:13: `scores` changes while `best` still reads from it
   12 |     var best = first(scores);   `best` reads from `scores` from here
   13 |     scores.push(99);            `scores` changes here (push can move its storage)
   14 |     print(best);                `best` is still used here
  help: keep a copy instead of a view:   var best: u32 = first(scores);
```

This is where proofs make borrow checking less strict than Rust. Rust
rejects two mutable element borrows and sends you to `split_at_mut`.
Stronghold asks whether the two can overlap:

```tower
fn swap_items(items: write list(u32), i: usize, j: usize)
    requires i < items.length and j < items.length
{
    if i != j {
        swap(write items[i], write items[j]);   // i != j is known here, so they never overlap
    }
}
```

Without the `if`, the message is *"`items[i]` and `items[j]` are the same
element when i == j; two `write` views of one element at once are not
allowed. help: check `i != j` first, or add `requires i != j`."* Per the
journal, the default checker stays small and predictable (owned regions,
scoped borrows, access sets and disjoint splits). The prover is used only
where a fact like `i != j` is needed, and an unproven fact never becomes
unchecked access.

### 3.4 ECS systems and Burst-style parallel loops

```tower
import stronghold.ecs;

struct Position { x: f32; y: f32; }
struct Velocity { x: f32; y: f32; }

system integrate(rows: each(write Position, read Velocity), clock: read FrameClock) {
    parallel foreach (var row in rows) {
        row.position.x += row.velocity.x * clock.delta;
        row.position.y += row.velocity.y * clock.delta;
    }
}

system bounce(rows: each(read Position, write Velocity)) { ... }
```

The scheduler reads the access sets. `integrate` and `bounce` touch both
components and one of them writes each, so they run in order, not at the
same time. Inside `integrate`, each row is visited once and writes only its
own `Position`. That is a fact about the query, proven once in the library.
With it, the backend can mark the column pointers as non-aliasing. This is
the repository rule "use proven alias/access information for Burst-style
vectorization; never invent `noalias`" (`AGENTS.md:257–258`) with the
proof supplied. Unity applies the same own-index rule to `IJobParallelFor`,
but checks it when a job is scheduled, and only in checked builds. Bevy
proves two queries disjoint with `With`/`Without` filters. Stronghold checks
before the program runs. A write to another row is caught:

```text
move.tower:9: this loop runs in parallel, but it writes Position of `target`,
  which another iteration may also write.
  help: write only `row`, or queue the change: commands.set(target, ...)
```

The same check applies to the compiler's own jobs. Today `work_access(...,
begin, length, WorkAccessMode.Write)` ranges are checked at run time
(`library/work_graph.tower:434–519`). Proving that a coordinator's write
ranges are disjoint, for example the relocation copies in
`backend/wasm_link_jobs.tower`, would remove the check and justify
`noalias`.

### 3.5 Shaders

```tower
[compute(64)]               // workgroup size
fn blur(input: read storage(f32), output: write storage(f32), id: invocation)
    requires output.length == input.length
{
    var i = id.global.x;
    if i == 0 || i + 1 >= input.length { return; }
    output[i] = (input[i - 1] + input[i] + input[i + 1]) / 3.0;
}
```

Bounds are proven from the guard, so no robust-access clamping is needed.
Delete the guard and the error is *"`input[i - 1]` reads before the start
when i = 0."* A `barrier()` inside `if i == 0 { }` gets *"every invocation in
the workgroup must reach this barrier, but only those with i == 0 do."* That
check is WGSL's uniformity analysis, a small dataflow rule that fits in a
userland checker.

### 3.6 Declaring a logic from Bedrock

For people building their own language, an inference rule is declared like a
grammar rule:

```tower
import bedrock;
import cornerstone;

parse Formula = $atom:Identifier;
[precedence(20, left)] parse Formula |= $left:Formula 'and' $right:Formula;
[precedence(10, right)] parse Formula |= $left:Formula 'implies' $right:Formula;
judgment Holds = $claim:Formula 'holds';

rule both(A, B):        A holds, B holds              gives A and B holds;
rule left_part(A, B):   A and B holds                 gives A holds;
rule right_part(A, B):  A and B holds                 gives B holds;
rule use(A, B):         A implies B holds, A holds    gives B holds;

proof swap(P, Q): P and Q holds gives Q and P holds {
    Q holds            by right_part;
    P holds            by left_part;
    Q and P holds      by both;
}
```

Cornerstone checks a proof the way the parser checks a tree. Every step must
match a declared rule, with each premise matching a known fact. The `parse`
rules give the formulas their syntax, the `rule` declarations give them
logic, and nothing about Tower or Foundation is involved. A language author
can then define their language's meaning in the same file and prove things
about programs in it.

### 3.7 The trust report

Illustrative output; every name, version and count is invented:

```text
$ towerc --trust sort.tower
sort                 meets its contract
  relies on  Cornerstone 1 (kernel), logic hol 1 (13 rules),
             Foundation meaning 7, stronghold verification conditions 2 (proven sound)
  solver     cvc5 1.2 answer recorded 2026-12-13, certificate checked (1,204 steps)
  executable LLVM backend: differential tests only (assurance level 1)
sorted_prefix        proven
  relies on  Cornerstone 1, logic hol 1, axiom choice
unproven             1 obligation turned into a run-time check (stronghold profile: allowed)
```

This is Lean's `#print axioms` in plain words. A build profile can require,
for example, "no unchecked solver answers" or "assurance level 2". Lean 4.35's
`lake check` does the same job: it checks a proof against a trusted
statement file and an allow-list of axioms. Tower's existing provenance and
cache identity already carry what is needed.

## 4. How the examples are built in userland

All of this section is proposed.

### 4.1 Contracts: a rule, a replacement and a checker

```tower
// library/stronghold/contracts.tower
import tower;
import cornerstone;

[contextual][keyword] token Requires = /requires/;
[contextual][keyword] token Ensures = /ensures/;
parse ContractClause = Requires $claim:TowerExpression | Ensures $claim:TowerExpression;

parse ContractFunction = 'fn' $name:Identifier '(' $params:CoreParameters? ')' ':' $type:CoreType
                         $clauses:ContractClause+ $body:CoreBlock
    => replace { fn $name($params): $type $body }
       check { verify_contract(clauses, checked_output()); };
parse Statement |= ContractFunction;

// Ordinary Tower, called from the check block after the replacement is checked.
fn verify_contract(clauses: syntax(ContractClause+), code: checked_function): void {
    var goals = verification_conditions(code, clauses);              // walks checked Foundation
    foreach (var goal in goals) {
        var fact = prove_automatically(goal);                        // tactics: ordinary Tower
        if fact is null { report(goal.site, explain(goal)); }        // counterexample text
    }
}
```

The replacement gives the compiler an ordinary function, so code generation
never sees the clauses. The `check` block runs after the replacement has
been type-checked. It sees the captures as syntax values, as a `run` block
does, and `checked_output()` gives it a read-only view of the checked
Foundation graph. This is the "register a tree handler" and "register our
own passes with dependencies" idea from `todo.txt:106–128`, scheduled as a
query like `decltype`.

### 4.2 `prove` is one line

```tower
parse Statement |= 'prove' $claim:TowerExpression ';'
    => replace { inspect_operand($claim).proof; };
```

`inspect_operand(e).proof` collects what is known at that point, asks the
registered automation for a proof, and passes it to Cornerstone. The
statement disappears from the program, as `decltype` does.

### 4.3 Tactics are ordinary functions

```tower
// library/proof/tactics.tower: nothing here is trusted
fn by_induction(goal: Goal, on: Variable): Derivation* { ... }
fn by_algebra(goal: Goal): Derivation* { ... }       // ring normalization, emits rewrite steps
fn by_cases(goal: Goal, split: Term): Derivation* { ... }
```

A tactic returns a derivation, which is plain data: a tree of rule
applications. `cornerstone_check(d)` returns a `Fact` handle or a
diagnostic. A buggy tactic produces a derivation that fails the check, never
a false fact. Lean tactics and kernel terms divide the work the same way.
Because derivations are data, they can be stored, formatted, exported and
re-checked by an independent tool, which the de Bruijn criterion asks for.

### 4.4 SMT solvers as recorded inputs

```tower
fn by_solver(goal: Goal, solver: SolverCapability): Derivation* {
    var answer = solver.ask(smtlib_of(goal), with_proof: true);  // a recorded compile-time input
    return reconstruct(answer.proof, goal);                      // replayed as Cornerstone steps
}
```

The compile-time I/O design already says external acquisition goes through a
capability, with recorded request identity and response bytes, and offline
replay (`docs/tower-language-plan.md:729–742`). So a solver is called once,
its answer and certificate are recorded, and later builds, CI and other
hosts replay the record without the solver installed. Results stay
deterministic, and the solver is never trusted, because its certificate is
re-checked step by step. For wrapping machine arithmetic the better fit is
bit-blasting to SAT with an LRAT certificate. LRAT checking takes linear time
and is simple enough that verified checkers exist. Lean's `bv_decide` takes
this route with a checker proven sound in Lean.

**Computing versus running.** Some steps are settled by evaluation, such as
`both sides are 0, by computing`. `by computing` unfolds definitions inside
Cornerstone. It is slow, but it trusts only the kernel. `by running`
executes the step with Tower's interpreter. It is fast, but the interpreter
then appears in that fact's trust report, named for that one use. Lean
draws the same line. Since v4.29, each `native_decide` (and each
`bv_decide`, whose proven checker runs as compiled code) creates its own
named axiom that can be audited.

### 4.5 The borrow checker as a certifying checker

The borrow checker infers loans, live ranges and access sets, which is the
hard and heuristic part, and stays userland. For each access it records the
permission that allows it. A small permission checker, a linear-capability
check that never infers anything, re-validates the record. The first
version can trust the inference and list it in the trust report. The second
version either proves the inference sound against Foundation's meaning once
or relies on the small checker. Either way, user code cannot fabricate a
permission, which the journal requires (journal 32562–32564). Verus uses
the same split, with linear ghost permissions that Rust's own borrow checker
enforces. Austral's entire linear-type checker is about 600 lines, which
indicates how small the trusted part can be.

## 5. What the compiler must add, and nothing more

| Primitive | What userland gets | Trusted? | Today |
| --- | --- | --- | --- |
| `parse … => replace { … }` | a new spelling for existing meaning | no; the output is re-checked | exists |
| `=> run { … }` blocks, `$` holes in `syntax(Rule, …)`, and hygiene | computed rewrites, like Lean's macros and elaborators | no; the output is re-checked | `syntax(Rule, …)` values, `syntax_info` and compile-time execution exist; `run`, holes and hygiene do not |
| `check { … }` blocks on a rule, or `[checks(T)]` on a function | analysis over checked Foundation; `report(site, text)` | no for compilation; its claims need evidence | no; user validation is `trap` inside `comptime` today |
| Cornerstone: `Fact`, `Derivation`, `cornerstone_check`, `rule`/`judgment` declarations, `.proof` | facts that cannot be forged | **yes**: this is the kernel | no |
| ghost code and math types (`nat`, `int`, `seq`, `set`) | specifications that never reach a backend | erasure is checked | partly; compile-time-only values exist |
| trust report: `trust_of(fact)` | what a claim relies on | reported, not trusted | provenance and cache identity exist |

`Fact` must be a compiler-owned handle like `syntax()`, not a struct in
guest memory. Foundation code can write any byte it can address. A fact
stored in guest memory could therefore be forged with `bits` or `copy`.
Compiler-owned handles are out of reach, as syntax handles already are
(`docs/tower.md:318`).

### 5.1 `replace`, `run` and `check`

`run` comes from the early grammar sketch in `todo.txt:2448`: a rule handler
`run(UserCode)` that runs "user code that has access to the Tower compiler
API". The parser docs list general transformation handlers as later work
(`docs/parser.md:323–326`). As in that sketch, the code is written inline,
in the rule. Logic that several rules share goes in an ordinary function
that the block calls, and tests can call that function directly.

**`replace` (exists)** pastes captured pieces into a fixed template.
`sizeof(x)` always becomes `operand_layout(x).size`; only `x` changes. The
parser docs say the engine "does not itself execute Tower code, resolve
bindings or provide hygienic generated identifiers." So the shape of the
output cannot depend on what the user wrote. A `match` with five arms needs
five nested `if`s, and a template has a fixed number of them.

**`run` (proposed)** holds code instead of a template. The compiler runs it
at compile time, in the interpreter that `comptime` uses. Each capture is a
local of type `syntax(Rule)`, typed by its annotation in the rule:
`$value:CoreValue` gives the block a `value` of type `syntax(CoreValue)`.
The block finishes with `replace { … }`, which works like `return` and takes
the same template as the one-line handler. So `=> replace { T }` is short
for `=> run { replace { T }; }`. The compiler checks the result as if the
user had written it.

```tower
parse Statement |= 'match' $value:CoreValue '{' $arms:TowerMatchArm* $fallback:TowerMatchDefault '}'
    => run {
        var tests = arm_chain(arms, 0, fallback.body);
        replace { { var subject = $value; $tests } };
    };

// Ordinary functions, so other rules and tests can call them.
fn arm_chain(arms: syntax(TowerMatchArm*), i: usize, last: syntax(Statement)): syntax(Statement) {
    if i == syntax_info(arms).child_count { return last; }    // only the `_` block is left
    var arm = arms[i];
    return syntax(Statement, if $(matches_any(arm.patterns)) $(arm.body) else { $(arm_chain(arms, i + 1, last)) });
}

// `1 | 2` becomes `subject == 1 || subject == 2`. It also reports duplicate patterns.
fn matches_any(patterns: syntax(TowerMatchPatterns)): syntax(TowerExpression) { ... }
```

Inside a template, `$name` inserts a syntax value, either a capture or a
local, and `$(…)` inserts the result of an expression. Functions build
syntax the same way. Tower already has `syntax(Rule, operand)`, which parses
its operand with a grammar rule and returns a handle
(`docs/tower.md:338–350`). Allowing the same holes in that operand makes it
the template expression a function needs, as `arm_chain` shows, so no
separate quotation form is needed.

Already working today:
- reading captured syntax: `arm.body`, `arms[i]`, `syntax_info(arms).child_count`;
- asking the type of captured code: `syntax_info(e).static_type`, which
  `scaffolding/library/reflection.tower:17–18` uses;
- running code at compile time.

New:
- the `run` handler;
- holes in `syntax(Rule, …)`;
- hygiene.

**When a `run` block runs.** It runs when the checker reaches the code, in
the scope where the user wrote it. That is where `syntax_info(e).static_type`
has an answer, so a block can choose its output by type. `foreach` and
method calls need this to find `vector_iterate_begin` or `vector_push` for a
vector. A `replace` template cannot look at types, so expanding it early, as
the parser does today, gives the same result.

**Hygiene** is a separate gap that every template has, `replace` included.
Names that templates introduce during one expansion should see each other
and never a user's names. Above, `subject` in the block and `subject` in
`matches_any` are the same variable, and a user's own `subject` is
untouched. The plan records that replacements lack binding hygiene
(`tower-language-plan.md:1287`).

**`check` (proposed)** is an inline block too. It changes no code. It runs
after type checking, sees the captures as a `run` block does, and reads the
checked result through `checked_output()`. Section 4.1 uses one for
contracts.

| | `replace` | `run` | `check` |
| --- | --- | --- | --- |
| Exists today | yes | no | no |
| Output | a fixed template with holes filled | whatever the block builds | none; diagnostics only |
| Can loop, decide or look up types | no | yes | yes |
| Can report its own errors | no | yes | yes |
| Safety | the result is checked as ordinary code | same as `replace` | it cannot change code |

Some languages require macro code to live in a separate unit for
compilation reasons. A Rust procedural macro is compiled in its own crate
and cannot be used in the crate that defines it. Tower runs compile-time
code in its interpreter, so a rule can be used as soon as it is declared,
as `replace` rules are today.

## 6. Audit: compiler features that could move to userland

Sizes count lines in `scaffolding/compiler` at `84d5b03d`.

| Construct | Today | Userland form | What blocks it |
| --- | --- | --- | --- |
| `sizeof`, `alignof`, `countof`, `offsetof`, `bytesof`, `decltype`, `comptime`, `default` | replacement rules | already done | nothing |
| `is null`, `is not null`, `implicit`, ranged `for`, `assert`, implicit conversions | rules and attributes | already done | nothing |
| `x++`, `++x` | built into expression checking; the lesson redoes them in userland | `post_increment(&$target)` over `decltype`, as in the lesson | a generic helper, or `run` |
| `while c { }` | `sem_control_while`, `semantic_control.tower:392–466` (about 75 lines) | `=> replace { loop { if $c $body else { break; } } }` | nothing: `continue` re-tests at the top, and a literal `true` stays visible to flow analysis after replacement |
| `for (init; cond; step)` | `sem_control_for`, `:467–597` (about 130) | a loop whose `continue` still runs `step` | a loop with a continuing block, like WGSL's `loop { … continuing { … } }`. Foundation's `label`/`jump` cannot serve, because labels must be direct statements of a function body (`semantic_statements.tower:733`). Empty clauses also need `run` |
| `match` | `sem_control_match`, `:151–391` (about 240) | a `run` block building an evaluate-once local and an `if`/`else if` chain | `run`, since arms are a repetition; hygiene |
| `match` errors: duplicate pattern, non-literal pattern, subject not integer or bool | inside the match checker, `semantic_control.tower:248–331` | reported by the `run` block, which can inspect each pattern and ask the subject's type | `run` with `report` |
| `try value;`, `?? return v` | `sem_try`, `semantic_statements.tower:598–640` | local, `if`, `return` | hygiene |
| `a ?? b`, `a?.f` | `semantic_expressions.tower` | an expression with a temporary | hygiene and an expression block |
| method calls, struct operators | `sem_method_*` in `semantic_values.tower`; the `T_add` naming in `docs/tower.md:168` | a `run` block that finds the function named X beside the receiver's type | `run` and that lookup; the policy is already a naming convention |
| `foreach` | `semantic_iteration*.tower` (575) | a `run` block that calls the owner's iteration functions | `run`; "the owner stays unchanged" then becomes a Stronghold check, not a raw caller contract (`docs/borrowed-iteration.md:35–36`) |
| named-field initializers | many files | `context_of().expected_type` already exists | `run` |
| shader profile rules: no recursion, no indirect calls | `backend/shader_functions.tower:373` and the plan at `tower-language-plan.md:241–253` | a `check` per target profile | `check` |
| `defer` | `semantic_defer.tower` (294) | stays a primitive. Scope exit is a control-flow fact every desugaring needs | — |
| name binding, Foundation typing, layout, staging, LR tables, scheduling, formatting, backends | compiler | stay. They are Foundation's own contract and what the hooks run on | — |

Once `check` exists, these need no further compiler changes:
`[must_use]`, `[pure]` checked through calls, units of measure through
nominal types and operator functions, definite initialization for the
Stronghold profile (Foundation allows uninitialized storage, so it is a
profile check), and the trap-removal rule below.

**Traps as the common currency.** A Tower `assert`, a bounds check and a
null check all lower to `trap`. Stronghold's safety goal fits in one
sentence: *every trap and every undefined step of Foundation's meaning is
unreachable, or stays as a run-time check that the profile allows.* A trap
proven unreachable can be deleted. This matches the journal: "Static proofs
may remove checks; otherwise checks remain in release builds."

### 6.1 What the moved rules would look like

All proposed. Each rule replaces a branch of the compiler's checker with
source in `tower.tower` or a library module.

**`while`.** This works with today's rules. It replaces
`sem_control_while`. `continue` jumps to the top of the loop and re-tests,
and the checker already treats an `if` with a known condition specially
(`semantic_statements.tower:469`), so `while true` keeps its
definite-return behavior.

```tower
parse Statement |= 'while' $condition:CoreValue $body:CoreBlock
    => replace { loop { if $condition $body else { break; } } };
```

**`try`.** This needs binding hygiene. Without it, the template's `code`
collides with a caller variable named `code`. The plan already records that
replacements lack binding hygiene (`tower-language-plan.md:1287`).

```tower
parse Statement |= 'try' $value:TowerExpression ';'
    => replace { { var code = $value; if code != 0 { return code; } } };
```

**`match`.** This needs `run`, because arms are a repetition; section 5.1
shows the rule. The block can also report today's errors (duplicate
pattern, non-literal pattern, subject not integer or bool), because it can
inspect each pattern and ask the subject's type.

```tower
// This match...
match key {
    1 | 2 => { print(10); }
    3 => { print(30); }
    _ => { print(0); }
}
// ...becomes code equivalent to this. `subject` is private to the expansion.
{
    var subject = key;
    if subject == 1 || subject == 2 { print(10); }
    else if subject == 3 { print(30); }
    else { print(0); }
}
```

**`foreach` and method calls.** These need `run` and one lookup: the
function with a given name declared beside a nominal type. That is the rule
both features already follow (`docs/borrowed-iteration.md:39–45`,
`docs/tower.md:109–113`). The block asks the source's type with
`syntax_info(source).static_type`, finds the functions beside `vector`, and
builds ordinary code. The state type is the one those functions take,
`vector_iteration(T)` (`scaffolding/library/vector.tower:108–126`).

```tower
foreach (var item in &values) { total += item; }
// With `values: vector(i32)`, this becomes:
{
    var source = &values;                 // evaluated once
    var state: vector_iteration(i32);
    vector_iterate_begin(source, &state);
    defer vector_iterate_end(source, &state);
    while vector_iterate_next(source, &state) {
        var item = *vector_iterate_element(source, &state);
        total += item;
    }
}

values.push(3);      // becomes vector_push(&values, 3), through the same lookup
```

Under Stronghold, the module that defines `foreach` also has a `check`
block: `values` must not change structure inside the loop. Today that rule
is a caller contract in the documentation.

## 7. Lean: what "same behavior" can mean

**Kernel: yes.** Lean's kernel checks fully elaborated terms, and Lean
documents an export format for external checkers (NDJSON, version 3.1.0).
nanoda, written in Rust, checks those exports independently. lean4lean is a
port of the C++ kernel with about 30,000 lines of proofs about it. The Lean
Kernel Arena collects 238 export tests for alternative kernels: 140 to
accept and 98 to reject, including a proof of `False` that nanoda once
accepted. A checker reads the file named by `$IN` and exits 0 to accept, 1
to reject or 2 to decline. A `cornerstone.lean` module written in Tower can
implement Lean's type theory, read that format, pass the arena, and be
compared with Lean's own kernel on accept and reject. That is the
exact-behavior suite you asked for, at the level that protects soundness.
Checking Mathlib's export (16 minutes and 5.9 GB for nanoda) is also a
demanding benchmark for Tower's threaded scheduler.

**Surface: no, by design.** Lean's own tests are about 9,500 files in
`tests/elab`, `tests/elab_fail`, `tests/compile` and other directories,
with about 1,450 golden outputs. They exercise Lean's parser, elaborator,
unifier, tactic heuristics and exact message text. Passing them means
re-implementing Lean's front end, and a new syntax cannot pass them
anyway. What carries over is their content: port the theorem statements and
check that each is accepted or rejected the same way.

**Lean as an auditor.** Cornerstone's standard logic is a simply typed
higher-order logic (HOL), which embeds directly in Lean's type theory. So
every Tower derivation can be exported to Lean and re-checked there by a
different kernel and a different team. The OpenTheory exchange format may
allow the same check against HOL4 and HOL Light (not verified for this
note). This is a cheap, strong defense against a Cornerstone bug.

**Why not make Lean's type theory the core?** It is the most capable option
and it brings Mathlib. But its C++ kernel is 8,192 lines. HOL Light's kernel
is about 400 lines of code and Metamath Zero's verifier core about 1,470.
Lean's kernel also needs universes, dependent types, definitional unfolding
and quotients, none of which Tower's types have. Two landmark systems
verifications, seL4 in Isabelle/HOL and CakeML in HOL4, used simply typed
HOL. CompCert used Rocq's richer type theory, so this is an argument about
fit, not capability. The recommendation is therefore HOL as the default
logic, declared as userland rules, plus the optional Lean module for import
and testing. Facts from the Lean module
carry "Lean logic" in their trust report, and a build profile decides
whether they are accepted.

## 8. Bytecode, backends and assurance levels

Every proof is about Foundation's meaning. Foundation is a good subject: 39
operation kinds, and already explicit about wrapping integers, masked
shifts, strict IEEE floats and target layout. Writing the meaning down
forces decisions on what remains open: uninitialized reads, pointer
provenance, out-of-bounds access and data races. Those become `undefined`
outcomes that Stronghold must prove unreachable. The meaning is an ordinary
executable Tower definition, so it joins the existing differential tests as
one more oracle. Today's tests already compare the graph interpreter, fast
interpreter, Wasm and LLVM transcripts.

| Level | What it says about the executable | How |
| --- | --- | --- |
| 0 | nothing beyond tests | today's differential transcripts |
| 1 | the program is proven; backends are tested | proof against the meaning, plus the meaning as a test oracle |
| 2 | this compiled output matches the meaning | translation validation per build. The fast bytecode is the first target, since both sides are Tower. Then Wasm, against WasmCert or the prover definitions SpecTec generates from the Wasm specification |
| 3 | the backend is proven | prove the Foundation-to-bytecode or Foundation-to-C translation once. For native code, compile that C with CompCert, which is proven from C to assembly (non-commercial license; AbsInt sells a commercial one) |

`docs/foundation.md:84–91` already re-imports LLVM's optimized output as
Foundation for the fast interpreter. Checking those optimizations therefore
compares two Foundation functions that share one meaning, as Alive2 does for
LLVM passes, and needs no formal semantics of LLVM IR. The step from LLVM to
machine code remains; seL4's binary validation is the precedent for closing
it.

Optimizations that only hold for programs free of undefined behavior are
fine. Stronghold proves that property, and a backend's job is to preserve
meaning only for such programs.

## 9. Temporal execution

- **The first serious proof already exists on paper.**
  `docs/research/temporal-api-proof-review.md:51–80` states a four-part
  induction invariant over a small bounded machine and labels it "not a
  machine-checked proof." Mechanizing that invariant in Cornerstone is the
  ideal first real proof. The machine is small, the premises are written
  down, and `temporal-model-contract.md` is already an executable model.
- **The property has a standard name.** "Repair equals fresh execution" is
  from-scratch consistency. Self-adjusting computation (Acar and colleagues)
  and Adapton (Hammer and colleagues, PLDI 2014) prove it for their own
  models. They are the closest precedents for the proof's structure.
- **Proof checking gets incremental re-checking for free.** Proofs are
  compile-time execution in the dependency graph, which `AGENTS.md:260` already
  lists ("…lowering, proof and evaluation queries"). An edit re-checks only
  the obligations whose inputs changed, using the same invalidation that
  `decltype` and staged values already use.

## 10. Shaders and numeric policies

- Uniformity, bounds and workgroup race freedom are the three shader checks
  worth owning ([example 3.5](#35-shaders)). All three can be userland
  checkers.
- Floating-point proofs hold only under the declared numeric profile.
  Relaxed or fused GPU arithmetic is outside a strict-profile proof unless
  the profile models it, for example as "any result within N ulps." The
  trust report must say so, as `AGENTS.md:395–397` already demands
  ("default sampling/derivatives are not faithful shader-emulation
  guarantees").
- Integer-deterministic physics (`AGENTS.md:562–565`) is where shader and
  CPU proofs meet. The same theorem about a fixed-point step holds on every
  target, because integer operations are defined identically everywhere.

## 11. Readability rules

These are proposed rules for the standard spellings. Any team can import a
different spelling module, and the checker must not depend on names, as
`tower-language-plan.md:659` already requires for reflection.

1. Words before symbols: `and`, `or`, `not`, `implies`, `for every`,
   `there is`. Symbol aliases (`∀`, `→`) live in an optional module.
2. A proof step states the new fact, not just a tactic name.
   `rw [h]; simp` is unreadable because the state it leaves is invisible.
3. Automatic by default. Most obligations should need no proof text, as in
   Dafny. People write the idea (which variable, which case split), not
   the bookkeeping.
4. Errors tell a story: concrete counterexample values, a numbered timeline
   for borrows, and "what was known, what was needed." Teaching Rust
   ownership as permissions on paths raised test scores by about 9% in a
   342-person study (Crichton, Gray and Krishnamurthi, OOPSLA 2023).
   Stronghold's messages use that framing from the start.
5. Names over sigils: `read`, `write`, `own`, `from`, never `'a` or `&mut`.
   One input means the result borrows from it without saying so. Rust's
   elision rules removed about 87% of the standard library's lifetime
   annotations. Even so, 61.4% of respondents to Rust's 2020 survey found
   lifetimes tricky or very difficult.
6. Escape hatches are spelled out loud, for example
   `trust "reason" { ... }` in a module the build approves. Each one appears
   in the trust report.
7. Show, don't hide. Inferred loop invariants, inferred borrows and known
   facts can always be displayed inline.

## 12. Roadmap

Each step has a check that settles it.

1. **`check` hooks and `report`.** Move the shader recursion rule out of
   `backend/shader_functions.tower` into a userland check. Accepted when
   diagnostics are unchanged and a second module with different spellings
   passes too.
2. **Hygiene, `run` blocks and holes in `syntax(…)`.** Move `while`, `try` and `match` to
   rules in `tower.tower`. Accepted when canonical Foundation output is
   unchanged across the existing fixtures, at 1 and 4 workers, with
   compile time measured before and after per `AGENTS.md`.
3. **Cornerstone and the HOL logic file.** Accepted when it checks the
   sections 3.2 and 3.6 proofs, rejects a mutated-derivation corpus, and
   matches Lean on the same proofs after export.
4. **Foundation's meaning.** Accepted when its executable form agrees with
   the graph interpreter on every fixture transcript.
5. **Contracts and verification conditions with recorded solver
   certificates.** Accepted when section 3.1 works offline in CI from
   recorded answers.
6. **Mechanize the temporal invariant.** Accepted when the four-part
   invariant in `temporal-api-proof-review.md` is proven for the machine in
   `temporal-model-contract.md`.
7. **Stronghold borrow and access checking**, journal order 1–4, using the
   prover only for facts such as `i != j` and range disjointness.
8. **Lean-compatible module.** Accepted when it passes the Lean Kernel
   Arena and checks a Mathlib export.

## 13. Research notes

Checked 2026-12-13 against primary sources. "Counted" figures come from
shallow clones of each project's current main branch. Items that could not
be confirmed from a primary source are marked unverified.

**What the research changed in this proposal:**

- **Kernel size.** A kernel under 2,000 lines is realistic for a HOL-style
  or framework-style checker (HOL Light: about 400 lines of code; Metamath
  Zero: about 1,470) and not for Lean's type theory (8,192 lines).
- **Trust report.** Lean already has the same pieces: `#print axioms`, one
  named axiom per native computation, and `lake check` with an axiom
  allow-list. The trust report adapts them rather than inventing them.
- **Lean compatibility test.** The Lean Kernel Arena's protocol is a
  ready-made acceptance test for `cornerstone.lean`.
- **Proof-carrying permissions.** Verus's linear ghost permissions and
  Austral's 600-line checker support the design in section 4.5.
- **Backend validation.** Alive2 and seL4's binary validation are the models
  for assurance level 2. No mechanized SPIR-V or WGSL semantics exists, so
  shader backends start at level 1.

### Lean's trusted core

- **Type theory.** The kernel implements a variant of the calculus of
  inductive constructions:
  - non-cumulative universes and an impredicative `Prop`;
  - mutual and nested inductive types, and built-in quotients;
  - proof irrelevance and eta rules in definitional equality;
  - `Nat` literals with 14 kernel-accelerated bignum operations.
- **Size.** `src/kernel/` is 8,192 lines of C++ (counted at `98f2618`).
  [Type system](https://lean-lang.org/doc/reference/latest/The-Type-System/)
- **Axioms.** `propext`, `Quot.sound` and `Classical.choice`, plus `sorryAx`.
  `#print axioms` lists every axiom a declaration depends on, transitively.
  [Axioms](https://lean-lang.org/doc/reference/latest/Axioms/)
- **`native_decide`.** It once entered through one global axiom that trusted
  the whole compiler. Since v4.29 each use creates its own named axiom, and
  v4.35 removed `Lean.trustCompiler`.
  [Announcement](https://leanprover-community.github.io/archive/stream/270676-lean4/topic/Heads.20up.3A.20changes.20to.20native_decide.20%28and.20bv_decide%29.html)
- **External checkers.** These read the documented NDJSON export format,
  version 3.1.0
  ([external kernels](https://lean-lang.org/doc/reference/latest/External-Kernels/)):
  - nanoda: Rust, about 8,800 lines (counted).
  - lean4lean: a Lean port of the C++ kernel with about 30,000 lines of
    correctness proofs; it found three kernel bugs
    ([paper](https://arxiv.org/abs/2403.14064)).
  - con-leche: every input it accepts has a machine-checked set-theoretic
    model.
  - `leanchecker` (formerly lean4checker) re-runs the same C++ kernel, so it
    is not independent.
- **`lake check`.** Added in Lean 4.35, it checks a proof with the kernel or
  nanoda against a trusted statement file and an axiom allow-list.
  [Validating proofs](https://lean-lang.org/doc/reference/4.35.0/ValidatingProofs/)

### Lean's tests

- **The repository's own tests.** Since early 2026 they are organized as
  "piles", about 9,470 files in all with about 1,450 golden outputs
  (counted):
  - `tests/elab`: 3,675 files
  - `tests/elab_fail`: 319
  - `tests/compile`: 125
  - `tests/server_interactive`: 165
- **The Lean Kernel Arena** ([site](https://arena.lean-lang.org/),
  [repository](https://github.com/leanprover/lean-kernel-arena),
  Apache-2.0):
  - 238 export-file tests: 140 must be accepted and 98 rejected.
  - Adversarial cases include a proof of `False` through a wrong `imax`
    comparison that nanoda once accepted.
  - A checker reads `$IN` and exits 0 to accept, 1 to reject or 2 to
    decline.
  - Checking Mathlib took nanoda 16.0 minutes and 5.9 GB, and lean4lean 40.3
    minutes and 9.9 GB.
- **More export cases.** `tests/pkg/leanchecker/` in the main repository has
  export files with expected verdicts.

### Syntax and tactics in Lean

- **Extensible syntax.** `syntax`, `macro_rules`, `notation` and `elab`
  extend a Pratt parser held in the environment. Macros are hygienic by
  default ([Ullrich and de Moura](https://arxiv.org/abs/2001.10490)).
- **Tactics are untrusted.** They are ordinary Lean functions that build
  terms for the kernel.
- **Kernel-checked tactics.** `simp`, `decide`, `omega` and `grind` all
  produce kernel-checked terms. `grind` combines congruence closure,
  E-matching, linear integer arithmetic and ring solving
  ([grind](https://lean-lang.org/doc/reference/latest/The--grind--tactic/)).
- **`bv_decide`.** It bit-blasts the goal, calls CaDiCaL, and checks the
  LRAT certificate with a checker proven sound in Lean. That checker runs as
  compiled code, so each use is recorded as an axiom.
  [bv_decide](https://lean-lang.org/doc/api/Lean/Elab/Tactic/BVDecide.html)

### Readable proofs and contracts

- **Isabelle's Isar** was designed for readable proof documents built from
  `assume`, `hence`, `thus` and `qed`.
- **Naproche** checks controlled natural language with first-order provers,
  for example "Let n be a natural number. Take a prime divisor p of n! + 1."
- **Dafny** (`requires`, `ensures`, `invariant`, `decreases`) and **SPARK**
  (`Pre`, `Post`, `Loop_Invariant`) discharge contracts automatically. SPARK
  also has Rust-style ownership for pointers.

### Program verifiers for systems code

| Tool | Architecture | Users write |
| --- | --- | --- |
| Dafny | Boogie, then Z3 | contracts, ghost code, lemmas |
| [Verus](https://arxiv.org/abs/2303.05491) | Rust subset to Z3; linear ghost permissions checked by rustc | `spec fn`, `proof fn`, contracts |
| Creusot | Rust MIR to Why3; mutable borrows modelled by prophecies | Pearlite contracts |
| Prusti | Rust to Viper to Z3 | contracts, `#[pure]` |
| Aeneas | Rust to pure code with backward functions for Lean, F*, Rocq and HOL4 | ordinary theorems |
| Kani | Rust to CBMC bounded model checking | proof harnesses |
| F*, Low*, Pulse | dependent types and effects, Z3; Low* compiles to C | refinement types, separation logic |
| Liquid Haskell | refinements to Horn constraints to Z3 | `{v:Int \| v >= 0}` |

### Solver certificates

- **SAT.** LRAT adds hints to DRAT so that checking is linear and simple
  enough to verify. cake_lpr, written in CakeML and proven down to machine
  code, checked the SAT Competition 2020 proofs
  ([TACAS 2021](https://link.springer.com/chapter/10.1007/978-3-030-72013-1_12)).
- **cvc5** produces proofs in its CPC calculus, which Ethos checks. It also
  exports Alethe, which Carcara checks independently and which Isabelle and
  Rocq (SMTCoq) reconstruct
  ([cvc5 proofs](https://cvc5.github.io/docs/latest/proofs/proofs.html)).
- **lean-smt** replays about 200 of cvc5's roughly 660 proof rules and
  leaves the rest as goals ([CAV 2025](https://arxiv.org/abs/2505.15796)).
- **Z3's** newer proof logs are documented as still evolving.

### Small checkers

- **HOL Light.** Its kernel is 680 lines (about 400 of code), with ten
  primitive rules and three axioms.
- **Metamath** has one rule, substitution. Its Python verifier is 708 lines,
  and `set.mm` is checked by at least 24 independent verifiers.
- **Metamath Zero's** C verifier core is about 1,470 lines. Its planned
  proof that the x86-64 verifier binary meets the specification is not
  finished ([paper](https://arxiv.org/abs/1910.10703)).
- **Candle** is HOL Light reimplemented in CakeML, with a proof that covers
  its machine code.
- **Dedukti and Lambdapi** form a logical framework, with translators from
  HOL Light, Rocq, Lean and Agda.

### Compilers and backends

- **CompCert** proves that compiling C to assembly preserves meaning on five
  architectures.
- **Alive2** validates LLVM optimizations with Z3, within bounds. It found 47
  new bugs and can miss some because of the bounds
  ([PLDI 2021](https://www-old.cs.utah.edu/~regehr/alive2-pldi21.pdf)).
- **seL4's binary validation** removed gcc from the trusted base by proving
  that the ARM binary refines the C semantics (PLDI 2013).
- **WasmCert** mechanizes Wasm in Isabelle and Rocq. The Wasm specification
  has been written in SpecTec since March 2025, and SpecTec emits prover
  definitions ([news](https://webassembly.org/news/2025-03-27-spectec/)).
- **SPIR-V and WGSL** have no mechanized semantics that I found. TinyWGSL
  (PLDI 2026) is a core calculus, and an Alloy model of SPIR-V control flow
  found 20 compiler bugs
  ([POPL 2023](https://multicore.doc.ic.ac.uk/publications/popl-23.html)).

### Ownership and ECS safety

- **Rust's borrow model.**
  - Tree Borrows rejects 54% fewer test cases than Stacked Borrows across
    30,000 crates
    ([PLDI 2025](https://iris-project.org/pdfs/2025-pldi-treeborrows.pdf)).
  - Polonius alpha reached Rust nightly in August 2026; whether it has been
    stabilized is unverified.
  - RustBelt proves Rust's unsafe libraries sound in Iris.
- **Closest to `read`/`write`/`own`/`from`.** Hylo's `let`/`inout`/`sink`/
  `set` parameter conventions and Mojo's origins.
- **Austral's** linear checker is about 600 lines of OCaml
  ([article](https://borretti.me/article/how-australs-linear-type-checker-works)).
- **Unity.**
  - Job conflicts are checked when a job is scheduled
    ([manual](https://docs.unity.com/en-us/engine/6000.3/manual/scripting/programming-distribute-work-threads/job-system/thread-safe-types/native-container)).
  - `[ReadOnly]` narrows access, and `IJobParallelFor` may write only its own
    index unless `[NativeDisableParallelForRestriction]` opts out.
  - The checks exist only in checked builds (unverified).
  - In Entities, `IJobEntity` declares write and read access with `ref` and
    `in`.
- **Bevy** proves queries disjoint with `With`/`Without` filters and flags
  conflicting systems that have no order between them.
- **Flecs** annotates query terms `[in]`, `[out]` or `[inout]` and inserts
  sync points automatically ([systems](https://www.flecs.dev/flecs/Systems.html)).
- **Core ECS** (OOPSLA 2025) formally characterizes which ECS programs are
  deterministic under every schedule
  ([paper](https://arxiv.org/abs/2508.15264)). It is the closest formal
  basis for Stronghold's scheduler proofs.

### Readability evidence

- **Rust lifetimes.**
  - 61.4% of 8,323 respondents to Rust's 2020 survey found lifetimes tricky
    or very difficult
    ([survey](https://blog.rust-lang.org/2020/12/16/rust-survey-2020/)).
  - Rust's elision rules removed about 87% of the standard library's
    lifetime annotations
    ([RFC 141](https://rust-lang.github.io/rfcs/0141-lifetime-elision.html)).
- **Teaching ownership as permissions on paths** raised scores by about 9%
  (N=342; Crichton, Gray and Krishnamurthi, OOPSLA 2023,
  [paper](https://cs.brown.edu/~sk/Publications/Papers/Published/cgk-grounded-model-rust-ownership/)).
- **A randomized trial with 428 students** gave some a garbage collector for
  an aliasing-heavy task. Those with it finished in about 4 hours, against
  about 12 for those without (Coblenz et al., ICSE 2022,
  [paper](https://arxiv.org/abs/2110.01098)).
- **Proof assistants.** Observational studies describe proving in Rocq and
  Lean as a back-and-forth with the tool, and find that complex syntax and
  unclear errors hinder learners. No controlled learnability trial of Lean
  or Rocq was found.

## 14. Open questions

- **Certificates in canonical Foundation.** Foundation text must stay the
  only semantic interchange, and attribute values cannot hold non-null
  pointers (`docs/attributes.md:37–38`). Derivation trees need either a
  relocated-tree form for metadata or a canonical companion file keyed by
  declaration identity. The first keeps one format.
- **Trusting the toolchain that runs Cornerstone.** Mitigations, in order of
  cost: run it under two interpreters, export to Lean, and finally prove
  Cornerstone's own Foundation code correct against the meaning. Candle did
  this for HOL Light. Metamath Zero plans it for its x86-64 verifier but has
  not finished.
- **Undefined behavior choices.** Each of uninitialized reads, provenance and
  races needs a decision before the meaning is written. Each decision
  changes what Stronghold must prove.
- **Cost.** Contract checking that is not fast enough to run on every
  keystroke will be turned off. Measure obligations per second and cache
  hit rates in the playground from the first prototype.

## 15. Progress log

### Roadmap step 1 — `check` hooks and `report` (settled)

- **Design decisions.**
  - *Bedrock syntax (`scaffolding/bedrock.tower`, `scaffolding/compiler/frontend_bedrock.tower`).* Added `[contextual][keyword] token GrammarCheckKeyword = /check/;`, `parse GrammarCheck = | GrammarCheckKeyword $body:GrammarTemplate;`, and extended `GrammarReplacement` to accept both `=> replace $body:GrammarTemplate $check:GrammarCheck` and `=> $kind:GrammarCheckKeyword $body:GrammarTemplate`. Split nested braces inside templates into `GrammarTemplateBlock` so `GrammarTemplate`'s LALR(1) follow set contains only `GrammarCheckKeyword` and `';'` (never `Identifier`), keeping `check` contextual so existing `fn check(...)` definitions remain valid and `bootstrap/linux-x64/towerc`'s `GrammarReplacement` validation passes unchanged.
  - *ECS storage and expansion (`component_kinds.tower`, `syntax_types.tower`, `syntax_provenance.tower`, `host_metadata.tower`, `syntax_replacements.tower`, `syntax_replacement_owner.tower`, `syntax_expansion.tower`, `syntax_session_next.tower`).* Added `CompilerSyntaxCheck` (`SyntaxCheckData`) on parse entities. Each `check { ... }` block is parsed per alternative as a synthetic function `fn __tower_check_<offset>_<alt>(__checked_output: checked_node_type(), <captures...>): empty_type() { ... }` using the active grammar revision, with offsets remapped into the module's real source spans, capture names backtick-escaped against keyword collisions, and final module grammar revisions refreshed on session finish so forward-referenced rules resolve. During expansion, check-only rules attach directly to their matched node, `replace ... check` rules snapshot captures in sorted capture order (keeping capture trees intact via `+ 1` remaining use count) and attach to the expanded root, and outer replacements preserve inner check hooks via `syntax_check_transfer`. Synthetic check wrappers are never bound into module symbol tables and are removed from `program.root.items` and `program.functions` after checks run.
  - *Checked-tree queries and `report` (`foundation_tags.tower`, `checked_reflection.tower`, `semantic_check_builtins.tower`, `semantic_checks.tower`, `interpreter.tower`, `scaffolding/library/checked.tower`).* Added opaque 8-byte scalar `SChecked` (`checked_node_type()`, bound as `checked_node` in `library/checked.tower`), `checked_output()`, `checked_info(node).<prop>`, `checked_item/parameter/local/attribute`, and `report(site, text)` accepting a `checked_node`, `syntax(...)` handle, or integer byte offset. Queries reuse `KSyntaxProperty` with `op >= CheckedPropertyBase` (`256`) and `binding == null`, requiring zero new backend or formatter opcodes. User bindings/functions named `report` or `checked_info` always shadow the compiler primitives so existing `fn report(...)` definitions are unaffected. `sem_checks_run` executes attached checks under the strict interpreter right after `sem_flows`, before `sem_publish_check_queries` lowers surviving helper queries to trap stubs and before `sem_publish_syntax_queries` runs.
  - *Shader recursion rule moved to userland (`scaffolding/library/graphics/shader_checks.tower`, `compute_parameters.tower`, `compute_parameters_types.tower`, `scaffolding/backend/shader_functions.tower`).* Split pure parameter/protocol struct definitions into `compute_parameters_types.tower` for compiler/backend imports while `compute_parameters.tower` imports it and attaches a `=> check` hook on `CoreAttributed` calling `check_shader_no_recursion` whenever `ComputeParameters` or `WordStoragePair` is present by nominal type identity (`checked_info(attr).static_type == ...`). Removed `complete: bool` and the hardcoded `"recursive shader helper"` rejection from `scaffolding/backend/shader_functions.tower` (while keeping `m.definitions` deduplication so raw Foundation cannot infinite-loop).
  - *Semantic component budget (`semantic_context_types.tower`).* Raised `SemanticComponentBudgetBytes` from 192 MiB (`201326592`) to 224 MiB (`234881024`) so the 26-file `semantic_defer` and `semantic_iteration` companion test graphs retain bounded headroom.
- **Trusted core impact.** Adds check-hook dispatch and read-only checked-node inspection + `report` in the existing compiler/interpreter; no new proof checker or backend opcode yet.
- **Verification and measurements.**
  - *Mandelbrot SPIR-V:* `towerc scaffolding/examples/mandelbrot/kernel.tower --target vulkan1.1 --entry render_pane --shader-stage compute --indexed-storage 0:1 --workgroup-size 1x1x1` compiles cleanly and passes `spirv-val` (median 1234.7 ms across 5 runs).
  - *Dedicated test suite (`scaffolding/tests/check_hooks_cases/`, registered as `tower-check-hooks-1` and `tower-check-hooks-4` in `cmake/TowerWorkTests.cmake`):* passes at both `--jobs 1` and `--jobs 4`. Covers `=> check`, `=> replace ... check` with repeated/unused/keyword-named captures, `checked_output()`, `checked_info(...)`, `report(node, text)`, `report(syntax, text)`, `report(offset, text)`, user `fn report(...)` shadowing, unused recursive CPU helpers, direct and mutual recursion rejection (`"recursive shader helper"` at exact call-site byte offsets) on `[ComputeParameters]` and `[WordStoragePair]`, and a second independent module (`alt_stage.tower`) with completely different spellings (`kernel_entry fn ...`) sharing `check_shader_no_recursion` that passes non-recursive helpers and rejects recursive helpers with the same diagnostic.
  - *Formatting (`driver_formatting_test.tower`):* `tower-driver-formatting` and `tower-format` pass, verifying canonical formatting and idempotent round-trips for `bedrock.tower`, `=> check { ... }`, and `=> replace { ... } check { ... }`.
  - *Compile-time comparison (`--jobs 1`, clean host, median of 5 runs, `bootstrap/linux-x64/towerc` vs new `towerc`):*
    - `scaffolding/tests/semantics.tower --emit foundation`: 643.2 ms -> 606.0 ms (-5.8%).
    - `scaffolding/compiler/units/semantics_checks.tower --library`: 23578.9 ms -> 23571.6 ms (-0.03%).
  - *Release qualification, 2026-12-14:* The first complete browser run on tree `8a80f7ed8e` (base `fb6645ece`) passed 189 browser cases and failed 28. Two representative failures were a missing WebGPU adapter on a draw and a fallback adapter on a compute edit. On this Linux x64 host the NVIDIA ICD was present but the Vulkan loader and `libEGL.so.1` were missing. Installing Debian `libvulkan1`, `vulkan-tools` and `libegl1` let the ordinary user enumerate the RTX 3060 (595.112.07). On the same packaged site, `playground/scripts/check-release-browser.sh --project=desktop --grep 'edited Tower draws|ordinary Execute replaces' --workers=1` passed both cases, including non-fallback device and readback assertions. No change to the browser configuration. The shader check now reports a call-graph allocation refusal rather than accepting a partial traversal or calling that refusal a cycle.
  - *Two more full-recipe findings:* On `38eabc6b24` the desktop/mobile suite passed (217 passed, one configured skip), but WASI and the linker handoff still rejected the tree. The larger Bedrock source is 5,107 bytes instead of 4,816. At all three targets the program output objects were identical; `llvm-objdump-19 -dr` on the unoptimized library objects showed only two trap-offset immediates moving by exactly 291 bytes (macOS `0x80a7` → `0x81ca`; Windows `0x7fa1` → `0x80c4`). Only the three CLI raw-image pins change. The bootstrap-linked images and all optimized pins stay independently checked. On wasm32 the default registry occupancy now leaves a trace-marker page empty after warmup; the allocator correctly retires it. The fixture holds another descriptor and equal-sized name while releasing the first marker, so the measured retry has actual spare slots. `node scaffolding/tests/host-wasi.mjs …/tower-parser-tests` then reported zero warm allocations, 1,962 descriptor slots exhausted and one physical denial; the full parser and separate interpreter suites passed. The test also checks exact owner counts after releasing the pins.
  - *First complete qualification:* `.githooks/pre-commit` passed the entire `internal.sh` recipe plus archive verification on tree `b84943003fd1d2a8abe9850bdd64c38e1a708f83`, base `fb6645ece18c97af3526a17ab6cd52151741dbbd`, in 778,827 ms, with archive SHA-256 `4d440822630765545404ad24301b6851e2b9f894974bbf8d2c40a2e79e360f49`. Main advanced to `f466a8ca3` during the run, so this receipt establishes that tree's results but cannot authorize its publication on the new base.
  - *Next step:* Roadmap step 2 — hygiene, `run` blocks, and holes in `syntax(...)`, moving `while`, `try`, and `match` to rules in `tower.tower`.

### Roadmap step 2 — lexical hygiene and computed rewrites (fixture check passed)

Step 1 was published as `a044622882001569c24da1e45991fe5dcf8b1d1e`. Its exact staged tree `9f9aca4684151329881cd252b9abbf84f66a8bc3` qualified against `f466a8ca3dafba4c29d2907a82c467bbff91795e` in 829,102 ms. The pre-push hook checked the locally built archive SHA-256 `7c1dd6ab158253bd373305c094b575db97195841204597f854b1db0c4e24d6b9`; the published-site receipt comes from the separate Jenkins main build.

The Step 1 compiler rejects the new imported hygiene fixture with `Duplicate function label`: the template's `done` and the caller's spliced `done` have different origins but the old label table indexes only spelling. The same fixture exercises two generated locals spelled `slot` in a single scope, nested expansions that pass a generated `scratch` through a hole, and an unchanged caller use of its own `scratch`.

An initial implementation uses the identifier leaf's generating expansion as the second key of lexical tables (null for caller syntax). The parse tree holds its immutable origin until all the semantic readers finish. Mutation/escape scans, generic inspection and ordinary binding use the same key; a printed local or label takes a collision-free Foundation name. The key itself is never serialized. No proof result depends on this implementation.

**Hygiene checkpoint.** `tower-hygiene-{1,4}` both print `54`, as does interpreting the byte-identical canonical Foundation from those runs. `tower-lr-work-tests scaffolding control-smoke` and 14 existing control, inference, generic, deferred, hook and forward-binding cases passed. The allocator ABI fixture previously used a variable from a different macro invocation. Both of its callers now receive the same failure record (code, message, source offset) from a single body, with no shared mutable storage. All five consumers compile at wasm32 on the bootstrap and successor; the successor's native `runtime_abi` test prints the expected transcript.

With the prelude still unchanged, canonical Foundation matched the Step 1 compiler byte-for-byte at each width on `language_control`, `operators`, `null_operators`, `semantics` and `simulation_compat_check`. Measured on the same Linux x64 host with `--emit foundation --jobs N` and the frozen Step 1 sources and resource flags. One warmup pair, then three alternating pairs using `/usr/bin/time`; wall and CPU medians, maximum RSS in KiB:

| Fixture | Workers | Wall seconds, before → after | User / system seconds, before → after | Peak RSS, before → after |
| --- | ---: | ---: | --- | ---: |
| `language_control` | 1 | 0.60 → 0.60 | 0.55 / 0.04 → 0.56 / 0.03 | 96,304 → 95,484 |
| `language_control` | 4 | 0.72 → 0.71 | 0.76 / 0.05 → 0.75 / 0.06 | 108,776 → 108,620 |
| `simulation_compat_check` | 1 | 4.52 → 4.58 | 4.16 / 0.29 → 4.28 / 0.29 | 500,916 → 501,184 |
| `simulation_compat_check` | 4 | 5.04 → 5.14 | 6.22 / 0.58 → 6.36 / 0.57 | 519,636 → 520,372 |

Before changing the Tower prelude, compared §6.1's `while` template with the current checker on a bool variable, an integer comparison and `true`. With the Step 1 compiler at 1 and 4 workers the straight template omits the nonconstant guard's named temporary (`vc37_0` for the first loop), shifting subsequent canonical local names. The existing compiler does not insert this temporary for literal `true`. This is a real difference under §12 even if both loops print `4`. Preserve the distinction in the rewrite before retiring the old handler. Reference Foundation files for `language_control`, `operators`, `null_operators` and `semantics` and the paired probes are retained locally in `~/.cache/tower/stronghold-step2/`.

The hygiene checkpoint reached main as `6ec7a7785efe3a7e972e58d952d57d2dc5b6380c`, tree `abf44e5d93cae7cafe5afd5ef4b8ef63ac1f409a`, with the complete local recipe and archive SHA-256 `0fc78e3ba0296742f1e88f8d4c37bf83d30a980ec19ab81c03e80db42a56064a`. Jenkins #639 separately passed Step 1 and the live site reported revision `a04462288`, archive `d8596e55d287a6534df7c101a0f753be327220d93a0ae8ae34394da4cc37ec30`.

**Syntax holes under development.** A whole-operand `$name` or `$(expression)` forwards an existing syntax handle, checking its rule and evaluating the expression once. A hole cannot implicitly quote an integer. The imported `HolePair` fixture retains handle identity, both span endpoints, and its `key` child; the literal `"$ignored)"` is data. Graph, fast and reparsed Foundation agree at 1 and 4 workers; source formatting reparses. Compiling templates with typed expression ranges and rendering them under one invocation mark are also exercised directly in the aggregate parser suite. Rendering borrows every input, including its last use, skips semantic scratch children, and leaves the input's original parent untouched. The source path for **compound** quotations and the interpreter-to-checker handoff for `run` are still open. An optional `tower-frontend-tests` link also reported a duplicate `foreign_name_close` in its driver and backend objects; the separate `TOWER_PARSER_ONLY` aggregate executed the changed grammar-resource and expansion tests successfully.

On the Xeon E5-2697A v4 host, compared `6ec7a7785` and the whole-hole candidate using body-identical fixtures, `--emit foundation`, explicit Bedrock/Foundation resources, one warmup and three alternating measured pairs. All output bytes matched. `syntax_snapshot_member` took 1.72 → 1.66 s at one worker (user/system 1.48/0.24 → 1.42/0.24 s, peak 121,664 → 122,364 KiB); at four, 2.36 → 2.44 s (3.15/0.13 → 3.21/0.13 s, 134,508 → 137,552 KiB). `language_control` took 0.62 → 0.65 s and 0.70 → 0.75 s, respectively. These are fixture observations, not the final Step 2 performance comparison.

The whole-hole checkpoint reached main as `da912bb7a8146c67b8de24cccda6a9ca4510f481`; its local tree `dbad5db886629ab4d136cee8b4f284dd9cca6d92` produced archive `65bbdc2c914d7065f389ef0bc2b2156d73f657f0a3efa5b4c781323d246ec5fc`. Main builds #640 and #641 passed; the live site reported their revisions with archives `073ecbfb047acc5d32fe4cabcaef5843947a69895439b4b2e69580ec61d63528` and `424db0fe7d42885fb474eb1451dfde4780ad88a3a7e19b4833451365cfc2474c` respectively.

**Statement `run` checkpoint.** A grammar alternative owns a staged Tower function bound by alternative identity. The body coordinator suspends at the invocation, seals the evaluation preparation, and resumes the same lexical cursor with the returned parser tree. Before workers resume, it discovers new boundaries and adds the produced entities to the lease list. A forwarded capture keeps its marks; a literal acquires the invocation's mark and is expanded using the grammar revision that parsed it. `replace { … };` in the handler is a return of a syntax value; inserted syntax maps back to its original source locations. `report` owns its message and offset in the invocation. There is no proof or fact token at this layer. Check-only hooks inspect the result after checking; a missing hook definition fails compilation.

The imported `run_rules` fixture exercises a helper call, selecting an existing block, nested runs in functions and at module scope, inspection of an unevaluated `u32` operand, and generated code subject to a later grammar override. The output is exactly `7, 11, 12, 21, 31, 47, 91` (one value per line); the final `47` and `91` distinguish the defining and later revisions. The canonical Foundation agrees byte-for-byte at 1 and 4 workers and executes after reparse. The emitted source also reparses. Negative checks reject a non-statement result, preserve a run diagnostic's exact span, and demand a check on a generated literal. The last witness initially printed `1`: check traversal started at an unwrapped statement and skipped the outer entity that owned the check. Traversing the actual returned root fixed it at both widths. Two earlier diagnostic fixture files also had a trailing LF; the exact-byte oracle correctly rejected them. The expected bytes now match the diagnostic API (no LF); no normalization or change to that oracle.

Against `da912bb7a`, `--emit foundation` still matched on `language_control` and `semantics`. One warmup plus three alternating pairs: at 1/4 workers `language_control` wall medians were 0.58/0.74 → 0.60/0.76 s; `semantics` 0.61/0.71 → 0.60/0.74 s. `run_blocks` itself took 1.33/1.85 s (CPU user/system 1.25/0.09 and 2.19/0.16 s, maximum RSS 106,456/117,944 KiB). The new Bedrock clause adds 157 source bytes: independent disassembly of raw x64/arm64 macOS and x64 Windows library objects shows exactly the two trap location immediates increasing by 157. The raw CLI pins reflect that change. **Step 2 is not settled:** constructing a compound quotation from evaluated holes and moving all three control constructs still need the §12 comparison.

**Compound quotations and the `while` witness.** Statement-run trees `5404d36897` and `20a5c1c16b` both passed the complete local recipe on their respective bases. Concurrent Intgine pushes changed main during both runs, so neither receipt was used to publish a different tree. Work continued against `30c358617`. For a compound quotation, expressions are evaluated left to right; the interpreter suspends its finish task, the joined coordinator constructs the parser tree, and the invocation resumes from the saved operands. Its private syntax handles cannot leak into another invocation's published lookup table. A projection through a hole preserves the original handle and source span. A generated projection carries its subtemplate and defining revision, so its code can be rechecked without expanding unused siblings. All constructors within one run share the same hygiene mark and node limit. A runtime attempt to build fresh syntax without a run and a typed hole that does not fit its destination both have rejection fixtures.

`run_blocks` now also prints `5, 0, 53, 59`: a cross-helper hygienic branch at both truth values, a projected caller block, and a projected *generated* branch. A module-level run initially stalled on a helper's local declaration. Demanding the particular evaluation and servicing its declaration producers fixed it; changing the test to a function would have hidden this failure. `syntax_info(e).is_immediate` asks whether the checked expression itself is an immediate; it does not execute the operand.

`tests/control_rewrites/while_original.tower` and `while_rule.tower` now emit byte-identical Foundation at 1 and 4 workers (SHA-256 `9210759e8c80bac12f86a00a6046c4b5f643458b4278253f1913b4149a61c57a`); reparsing prints `4`. This covers a variable condition, a binary comparison and an unconditional returning loop. `tower-driver-formatting` compares all four files directly, including temporary names. Excluding erased run functions from *printed* ordinals preserved the real scheduling tickets. On the same Xeon host, one warmup and three alternating pairs gave 1-worker wall 0.62 → 0.82 s (user/system 0.58/0.04 → 0.76/0.05, maximum RSS 95,532 → 101,116 KiB); 4-worker wall 0.77 → 0.99 s (0.80/0.07 → 1.11/0.08, 108,064 → 113,264 KiB). This is a fixture-level port under an alternative spelling, not adoption in the shipped Tower prelude. The successor must be published before prelude adoption; `try`, `match` and the complete fixture comparison are still open.

**Publication and self-build.** After reconciling upstream's new ECS/backend/bootstrap revision `f6f6bbb41`, the combined run/quotation implementation passed the full recipe on tree `a8ffe3207e9fef1ff2c712acff3d5317e7ab44f6` (local archive `b123efaef137cace3763f65af37a26ca0372c967c8842bd7351d73e29cc281ca`) and reached main as `5041e4718330f3eb8bf168b7c1e1f8044f8263c9`. In a clean detached checkout of that commit, ran `TOWER_BUILD_JOBS=8 bash playground/scripts/build_linux_x64.sh DEST` from the checked-in predecessor, then twice with the previous generation as `TOWER_BOOTSTRAP_COMPILER`. All three executable hashes were `d73cb62a4b98b2779db3ad74a41605b1a951cc4a7a7b72c42fd2cb6b19794c9d`; the complete second and third distributions compared equal. The third executed the run fixture at four workers. These distributions are retained under `~/.cache/tower/stronghold-step2/gen{1,2,3}-5041`; this is reproducibility evidence, not a new public bootstrap pin.

**`try` and demand-driven operand inspection.** In the next candidate a run can ask for a checked operand at an expected type, e.g. `checked_operand(value, u8)`. Inspection suspends the interpreter and uses the normal declaration query in the caller's lexical scope. The unused capture in `ignore_expression not_in_scope;` is not forced. A real generic `stack_pop` in a `while` guard originally failed inside `library/stack.tower` because the run bound the capture's type before normal generic preparation; a minimal stack push/pop loop reproduced it. Demand-driven checking fixes both the small loop (returns `42`) and the compiler-unit compilation. A run may inspect the canonical type entity for its caller's result, without reading a partially built function body. Generated private temporaries are materialized like compiler temporaries; the source-binding proof for explicit staging is separate. This fixed a `try` whose `u64` maximum was evaluated correctly but lost its named local to optional constant inference.

`tests/control_rewrites/try_{original,rule}.tower` now agree at 1 and 4 workers including integer, enum, pointer, wide contextual literal, side effect and deferred cleanup. The identical Foundation SHA-256 is `7845f7c6ce69b2cbea059c003b163bba2a7a177243eaa84d364000d60b7a9fe6`. Fast execution after reparse prints `3, true, true, 18446744073709551615, 2, 12`. A prospective prelude with **both** spellings overridden also matches `statement_forms.tower` exactly (`dacfae06241c98f1df415296255971b68e1fe474b8a5aa4d9d00e33bc464df00`): defer-captured binding names needed declaration ordering rather than the order in which suspended bodies finished.

**Remaining canonical discrepancy (not waived).** On frozen `5041e4718` inputs, switching the real prelude's `while` rule in an isolated checkout checks `compiler/units/semantics_checks.tower` at both widths. The baseline is byte-identical between widths (`a070038fb55fd3a486848ff5f3bbbcbca719bf7148d23ebeca7311de0a3b82ff`), as is the rewritten version on the inspected candidate (`f4793a8346a092ded573b8abe7e351e44d73289106720e073c129c5310b7cd50`), but the two arms differ. The first discrepancy was specialization order (`sem_work_push(usize)` versus `vector_init(void*)`), with consequent public temporary-number differences. On `syntax_snapshot_member`, reserving a separate namespace for hidden run roots avoids shifting public capture identities. Absolute source/trap offsets still move with the 307 extra prelude bytes. Source offsets are observable, so simply filtering those lines, sorting the output of a diff, or renaming variables in the acceptance script would not meet §12. The baseline, experimental prelude and unfiltered outputs are retained in `~/.cache/tower/stronghold-step2/`. `match` migration and these cross-prelude comparisons remain open.

**2026-12-14 — all three control rules in an isolated prelude.** Jenkins #645 succeeded on `5041e4718` (1,055,876 ms); the live site receipt for that revision reported archive `6fa04a8bebe8d389d041a09eb16c55cc5bc4e208e395296ef2a394cc35cd2b44`. Reconciled the local work with `74db53010`. The following is local candidate evidence, not a successor or presubmit receipt.

`fresh_identifier` takes an identifier handle and returns a new binding identity with the same spelling. The run fixture makes two such bindings in one block (the second from the first), and updates a caller variable with that spelling: `50 + 2 * 10 + 3 = 73`. An inspection of `comptime(250 + 5)` at `u8` originally saw the zero placeholder of unevaluated syntax. A checked operand now retains the explicit stage as a producer; the interpreter can suspend a checked-node read until its result is available. A type/layout projection remains unevaluated. `run_blocks` matches its complete stdout oracle at both widths. A quotation of a private grammar's named repetition also required keeping its nonterminal distinct when the executable parser has no corresponding helper.

[`match_rules.tower`](../../scaffolding/tests/control_rewrites/match_rules.tower) uses the ordinary operand checker at the subject type. Negative literals keep their original sign and magnitude as one operand. It emits one subject snapshot and builds each arm's tests in the block where they execute. The first version built the entire `else` suffix repeatedly; it exceeded the existing 65,536-node limit on the 18-arm `language_generic_kind`. Emitting the next branch through a statement `run` fixes that compilation without increasing the limit. The `try` result property also had to be contextual: globally reserving `return_type` made the compiler's existing parameter at `semantic_checks.tower:277` fail to parse.

The standalone `match_{original,rule}` outputs at both widths are byte-identical (`75ae86410c329e10f4840aff605d8e9f733823ee1baae7a842d211a21c479800`); the reparsed text prints `34, 22, 0, 3, 8, true, 12, 2, 17`. This covers single evaluation, same-spelling locals, multiple selections, enum, bool, signed minimum, unsigned maximum and default-only arms. The existing driver formatting test now compares all three control pairs. In a prelude with all three real keywords overridden, the saved competing-error probes select `Unknown local 'missing'` at `5:44` ahead of a later duplicate, and `Duplicate match pattern` at `6:9` ahead of an error inside that arm. Invalid subject and nonconstant-pattern probes match the original text and positions as well. Native `control-smoke`, `query-smoke` and `type-smoke` passed. The latter completed in 301.49 s after earlier 165 s (combined invocation) and 300 s timeouts.

**Frozen integration comparison.** Both arms compiled the unchanged `5041e4718` fixture sources with the same Linux x64 release compiler, SHA-256 `13fa7037030b5190e9ebd203b06c48622948631bdf32ac0913d0d413c2a04fff`. From each checkout's `scaffolding` directory use `towerc SOURCE --bedrock "$PWD/bedrock.tower" --foundation "$PWD/foundation.tower" --jobs WIDTH --emit foundation -o OUTPUT`. The experimental `tower.tower` digest was `313cc1a692e8710f79907f9163d9566531d12059273adeb450585f598fa34deb`; `control_prelude_image.tower` in the retained cache assembles it from the frozen prelude and the three fixture modules. Each table cell below was identical at one and four workers; comparisons use the complete files.

| Frozen input | Original prelude SHA-256 | All three rules SHA-256 |
|---|---|---|
| `tests/language_control.tower` | `7cae3dc50e7fe4ce7601aa09e461e3f3a6d6b27f4e26bda9b39e2e2bf85a4c3c` | same |
| `tests/statement_forms.tower` | `dacfae06241c98f1df415296255971b68e1fe474b8a5aa4d9d00e33bc464df00` | same |
| `tests/syntax_snapshot_member.tower` | `771cee0feac0d6f0eedc5096a951311e7e34d4921058ee84074f8765f70ab35f` | `024ef24104ed72d7cc896b92d956642d847aca877de11808160adc0dee7cfb0f` |
| `compiler/units/semantics_checks.tower` | `1ac3b9ae03b5cb128a18a25205cc329077e405cefc4459cad331651247ebee80` | `3e1b76a5ed67bbca353dfbe2146d41e626acd4f7dfbbd79b49d52ae5e11fd1db` |

The clean generation-3 `5041e4718` compiler also emits the same `language_control` bytes at both widths. `0 | -0` rejects at `3:19` as `Duplicate match pattern` under both preludes: the rule compares checked values, not source spellings.

On the Xeon E5-2697A v4, `language_control` took **0.57 → 2.45 s** at one worker and **0.74 → 3.78 s** at four (wall medians, one warmup then three alternating pairs). Median user/system: 0.53/0.03 → 2.25/0.19 s and 0.77/0.07 → 4.99/0.19 s; maximum measured RSS: 97,956 → 121,208 KiB and 107,468 → 136,084 KiB. For the compiler unit, single samples were 9.46 → 14.38 s and 10.68 → 19.35 s; peak RSS 935,408 → 1,164,116 KiB and 955,220 → 1,179,260 KiB. The larger unit's outputs differ, so its times describe the experiment, not accepted equivalent compilations.

**Step 2 remains open.** In the snapshot fixture, two serialized syntax handles move by one and seventeen trap locations move by 6,376 bytes (e.g. `33393 → 39769`). The latter is the growth of the input prelude: `sem_offset` adds the module's base in the joined source to the parser's byte offset. The compiler unit also emits new prelude comments and changes generic specialization order and temporary names. These are separate discrepancies. A migration to file-relative provenance would change already published Foundation and needs its own compatibility decision and baseline; it is not an equality pass. The full fixture matrix and exact-index precommit have not passed. The shipping prelude and bootstrap pin are unchanged.

**2026-12-15 — preserving quoted control trees.** The old `while` production captures `CoreValue`. Capturing `CoreOperand` instead removed one parser node from `syntax(Statement, while ready { })` in `declaration_operands`; syntax identities there are relative to the containing function's root. The rule now narrows `condition` to `syntax(CoreOperand)` *inside* the handler. `try` keeps its original `$value` edge instead of a `TryInput` wrapper. `match` keeps its literal first token; the alternate spelling is a separate fixture rule. No changes to entity numbering or comparison of emitted text.

On the retained `13fa7037…` compiler, generated the all-three-keyword prelude in a new detached `5041e4718` checkout (`~/.cache/tower/stronghold-step2/shape-probe`) with the same `control_prelude_image` command and compiled with the §15 flags above. At 1 and 4 workers the original/rewritten pairs agree for `while` (`9210759e…`), `try` (`fe2c2f4d…`, including a parameter named `return_type`) and `match` (`75ae8641…`). The integrated `language_control` and `statement_forms` still agree with the original prelude. The two syntax handles now match too: the **only** diffs in `syntax_snapshot_member` are the 17 source locations. The revised prelude is 22,954 bytes versus 16,638; the first trap moves `33393 → 39709`. The rewritten compiler unit still differs from the original: its SHA-256 is `f28ea20a33d77dfec36120681b1ff3d6cea7f85687f0c3068ecae29ba0cca45c` at both widths (14.49/18.65 s, 1,163,512/1,178,840 KiB RSS, single samples).

There is also a direct observable witness, independent of trap stubs or generic specialization. Compile `tests/temporal_units/binding_cases/position.tower` under each prelude. The *only* difference is the integer returned by the exported `independent`: `33665` versus `39981`, at both widths. Its source contains no `while`, `try` or `match`. `frontend_compilation.tower` appends each complete module to the source before recording the next module's base; `source_offset()` can return that base plus a local offset as ordinary data. Keeping that public contract with this larger preceding module cannot produce the original bytes. Keep this fixture as an oracle for any source-layout compatibility design; the Step 2 gate is still open.

**Specialization-order reproducer.** This reduces the compiler-unit discrepancy to two identity functions, without a trap or an explicit source position:

```tower
import tower;
fn first(T: type, x: T): T { return x; }
fn second(T: type, x: T): T { return x; }
fn loop_user(x: i32): i32 { while x != 0 { return first(x); } return 0; }
fn later_user(x: i32): i32 { return second(x); }
print(loop_user(21)); print(later_user(34));
```

At both widths the original prelude emits `first(i32)` then `second(i32)`; the computed rule exchanges just those two declarations (their temporary names follow their positions). A `replace` with an unconditional `var guard: bool = $condition` instead of `run` matches the first arm **exactly** on this program. The same replacement rejects the existing returning `while true` fixture: `Function 'repeat' can finish without returning a value`. Retain both witnesses. The ordinary loop does not require a different specialization order; suspending for the computed rule allows the peer to request its specialization first.

**Bootstrap regression and repair.** On base `6eb204252`, the complete recipe on tree `4532a52ff23adc800bc3ad6b2662923f56007286` rejected the x86-64 and Wasm32 `entities` IR. The machine objects matched; the first different local was `%vg_1568` versus `%vg_1560`. Globally sorting `defer` captures by declaration position renumbered bindings in code with no rule invocations. The coordinator now merges a run-delayed body's captures as a group and keeps encounter order within it. Compiling the same absolute `compiler/units/entities.tower` input with the repaired compiler reproduces the bootstrap's optimized IR **and** object at both targets (IR SHA-256 `d0dafc81074905ae18393f71e24da15e2eaf082f1ce4823b767548cef2f308ce` and `42edf583528524c99cb1358551b80792fdca8f76ba51ab5eb6498bc794f35333`). The full experimental prelude still matches the published compiler on `statement_forms` at both widths. The `try` pair now captures `right` before `left` and includes an independent cleanup. Compiling the original with generation 3 of `5041e4718` and the pair with the repair produces identical Foundation (`0b85926ddd7c6ccc1dd337445d4fdfb3eb00cc0b164b1a030b5688556953e771`). Its reparsed transcript ends `2, 16, 5`; the failed global-sort implementation swaps the parameter names in `pair`.

After the failed recipe drained (218 browser cases passed, one configured skip), compared generation 3 of `5041e4718` with the repair on the same Linux x64 host: `taskset -c 0-3`, `--emit foundation`, explicit resources, one warmup and three alternating pairs per width. The original-keyword `try` fixture took 0.59 → 0.56 s / 0.79 → 0.72 s at 1 / 4 workers (median user/system 0.55/0.04 → 0.52/0.03 and 0.82/0.06 → 0.76/0.06; peak RSS 95,356 → 95,532 and 106,688 → 109,260 KiB). For `compiler/units/entities.tower` the corresponding wall medians were 2.29 → 2.32 and 2.87 → 2.78 s (user/system 2.13/0.16 → 2.14/0.16 and 3.47/0.29 → 3.42/0.29; maximum RSS 240,580 → 239,872 and 258,188 → 257,364 KiB). Every pair and cross-width output compared equal. These measurements cover the compiler checkpoint on the shipping prelude, not the proposed grammar migration.

**Development bootstrap for the control rules.** Commit `c7985e760` published the compiler and paired fixtures on main. The local full recipe qualified tree `f0321cc80eaef1370b9ef7a7b8c02b592e592772` on `6eb204252` in 838,886 ms, archive `70c57b48e4a1419e7cdc4e6cba2515d496ca302f247d1e1f15b9f470b0d153ea` (218 browser cases passed, one configured skip). Jenkins #654 separately succeeded on `c7985e760` in 1,047,916 ms and archived `site.sha256` and `site.tar.gz`. This is the implementation prerequisite for adoption, not the §12 acceptance result.

From a clean detached `c7985e760`, ran `TOWER_BUILD_JOBS=8 bash playground/scripts/build_linux_x64.sh OUTPUT` on Linux x64 with LLVM 19.1.7. The first generation used the checked-in predecessor `5a413df9…`; two more used the immediately preceding complete distribution. All three distributions were byte-identical (67.26, 67.77 and 67.52 s wall). The executable SHA-256 is `a2ce156aeb8d36b03989df290d30770df1e698b0b7887ce0d1236cff614c4ea9`; the packaged `SHA256SUMS` digest is `62efb4f83dfd305d7649cf318c24c2547092f711f8c30e98b5abd744dfb4d989`. `package_bootstrap` recorded 157 payloads, the clean source revision and 5,633 source file hashes; the obsolete predecessor patch belongs to the previous pin. `runtime-wasm32.ll` was copied from the verified predecessor by the standard build recipe. The packaged compiler's four-worker `run_blocks` fast transcript matched the oracle exactly.

An independent checkout used the packaged pin in `bootstrap/linux-x64`, without `TOWER_BOOTSTRAP_COMPILER`. At a **different source path**, its rebuild succeeded but `towerc` and `script-linux-x64.a` differed. In the archive, only `tower-compiler-entities.o` differed; the compiler's symbol string `entity_owned_free(EntityStage@…/library/entity_stage_types.tower)` includes the lexical source path. Moving the independent receiver to the producer's original source path and invoking the same default build reproduced **the whole generation** in 67.31 s, including both archives, and again passed `run_blocks`. The result establishes relocation of the installed compiler and reproducibility at a fixed lexical source path; it does not establish path-independent object bytes.

Switching the pin installs the 5,264-byte Bedrock resource in place of the 4,816-byte predecessor. The Mach-O handoff found four changed raw images (Tower and LLD reference at x64 and Arm64). Both raw library objects have exactly two changed `tower_trap` immediates, `0x80a7 → 0x8267` (+448). The predecessor library objects were reproduced independently. The program and target runtime objects are unchanged, all optimized pins and all six CLI pins still match, and each new raw Tower image equals its already-pinned CLI counterpart. The four raw bootstrap-image checks retain their independently measured digests.

**Rejected performance experiment.** On the all-three-rule frozen prelude, retaining a lexical name index across successive `run` resumptions instead of scanning the entire function again did not help consistently. Same Linux host and affinity as above, one warmup and three alternating pairs, exact Foundation equality throughout: `language_control` went from 2.26 → 2.28 s / 3.70 → 3.65 s at 1 / 4 workers; the compiler unit went from 14.56 → 14.81 / 18.62 → 18.83 s. The release compiler contains no change from this experiment. The original source-offset and generic order witnesses remain the next gate.

**2026-12-15 — preserving observable source addresses.** The development pin reached main at `a199134b4`. Jenkins #655 succeeded in 1,138,629 ms; its Pages receipt matches that revision with archive `56c0ebe6d6609ae7c40383704834bc9d60205b72cfa97487cb2ab80098815395`. A ten-input comparison with that pin, in one fixed checkout, was five exact matches and five differences. Adding only 6,316 bytes of trailing spaces to the original prelude reproduced both position failures but did not reproduce the generic-order failure. The unchanged program really observes two independent effects.

The frontend now supports an explicit `[source_appendix]` boundary on a parse declaration (see [module source maps](../modules.md#compiler-api-and-dependencies)). All module prefixes keep their original address intervals. After the last input fragment parses, the coordinator places trailing grammar sections in distinct intervals and gives each parser root its actual byte bias. No grammar byte is omitted or counted twice. Each interval pins the full physical source; a retained fixture can still read the whole file. Worker checking borrows the frozen text until the join. A module's imports, activation order and synthetic handler identities are unchanged. Comments in the grammar-only suffix no longer attach to unrelated runtime functions. There is no change to the proof trust boundary.

In the `a199134b4` experimental checkout, placed the attribute at the original end of `tower.tower`, immediately before the three control overrides (prelude SHA-256 `4bb18a4628b1bee6892973fb91437a2c9852ced95520500ac46e35e1d2a9b163`). With the release candidate on the same source path, the `position` program again returns `33665`; its **entire** Foundation and all 17 original trap addresses in `syntax_snapshot_member` match the published oracles at both worker widths. Now **seven of ten** complete outputs match: those two plus `language_control`, `statement_forms`, `operators`, `null_operators` and `semantics`. The compiler unit's first difference moved from a leaked comment at line 3 to a specialization at line 807. The Intgine simulation fixture and the two-function ordering probe also still differ. No output sorting, placeholder source, or address adjustment in the comparator.

The native driver compares a provider/caller pair before and after the appendix and checks a definition-site diagnostic at `appendix_language.tower:7:38`, inside the new interval. A real Wasm compiler's browser transport resolves that diagnostic to the byte of `here` after a multibyte `é`. Publishing map rows after the final parse also fixes losing the first fragment's address-to-file mapping when compilation starts a second fragment. The native semantic oracle passes at both pointer widths. An initial Wasm configure could not locate the unversioned `clang`; `PATH=/usr/lib/llvm-19/bin:$PATH` and `-DTOWER_RUNTIME_HOST_CC=/usr/bin/clang-19` select the release toolchain.

On the same Xeon and CPUs 0–3, one warmup then three alternating pairs under `/usr/bin/time` (`--emit foundation --jobs 1` or `4`, explicit Bedrock/Foundation). For `position`, shipping compiler/prelude → trial compiler/all three rules: wall 1.03 → 2.17 s / 1.45 → 3.54 s; median user/system 0.93/0.10 → 2.04/0.12 and 1.68/0.12 → 4.57/0.27; maximum RSS 101,728 → 108,388 and 114,416 → 122,720 KiB. For `syntax_snapshot_member`, wall 1.71 → 2.81 / 2.50 → 4.63 s; maximum RSS 118,696 → 127,436 and 137,128 → 146,180 KiB. On the larger `semantics_checks` control with the **shipping prelude in both arms**, wall 10.00 → 9.94 / 10.36 → 10.48 s; maximum RSS 950,524 → 950,560 and 969,616 → 970,708 KiB. All timed outputs compared equal. Absolute source addresses are no longer the blocker in this trial; the next check is public specialization order under staged suspension.

**Qualification and next experiment.** Tree `1b741dffe6` on `c1e66027a` passed the bootstrap comparison, WASI and Playwright (216 passed, one configured skip), but timed out at 900 s with 103/128 platform targets built. No receipt or commit was produced. In a separate compiler experiment, a static `while` with a `CoreValue` conditional slot matches the early-return and generic-order oracles. Counting unused synthetic handlers against the 256-entry public body window independently reordered generic instances even when **no** new `run` executed. Excluding those idle slots restored the compiler and simulation outputs under static `while` with the `try` rule. With the computed `match` active, the simulation still matches but the compiler unit does not: the first `maxof(u64)` demand changes from `semantic_decimal_magnitude:26` to `sem_type_execution_pump:234`. These are results from unshipped probes, not acceptance of the full prelude.

**2026-12-15 — scheduling control rewrites.** The trailing appendix landed
as `eec7f3ee4`. For a wider differential, the frozen `a199134b4` checkout
and Linux bootstrap produced 264 successful programs and 11 rejections
across 275 control-bearing inputs. The first broader trial changed 14
successful outputs and introduced three grammar conflicts. A deterministic
result across worker counts alone would have missed every one.

The [two callers](../../scaffolding/tests/control_rewrites/while_rule.tower)
isolate what happened to specializations. The first function suspends to
expand a loop. The second asks for `second(i32)` before the first can ask
for `first(i32)`. Simply pausing the second body left both declaration
and generic copy work free to advance. The last difference in
`tests/syntax_expansion.tower` came from an unrelated array length
evaluation advancing during a pattern rewrite. Its effect showed up as
a reversal of two `work_vector_iterate_next` specializations.

The coordinator records the query count after the joined body wave.
During an expansion it services newly requested producers on the same
work graph and holds earlier independent work in place. It releases
that restriction on a stalled wave so an older dependency can finish
before cycle diagnosis. Workers keep their existing lexical cursors.
Idle synthetic functions no longer spend public body window slots.
Cleanup capture names retain their place across a suspended expansion.
A static branch with a `CoreValue` condition materializes a nonconstant
once and leaves an immediate visible to flow analysis. For a template
that forwards every named input, retained grammar terms preserve source
spellings while generated names remain reserved against collisions.

The grouped appendix starts before the prelude's first ordinary function,
so its own uses of `while` also use the rule. The physical snapshot stays
intact. Its ordinary portions join without a separator, then its grammar
bytes follow all the ordinary modules. The provider fixture checks a
nonconstant loop, a comment with a multibyte character, both source
offsets and a post-group diagnostic at line 8, column 28.

At `04ffb6262`, native Release `tower-lr-work-tests` passed `type-smoke`,
`control-smoke` and `query-smoke`. The paired loop fixtures now agree at
one and four workers. The first grouped differential fixed the 14 known
differences but exposed one more in `body_continuation`. Inspecting the
match initializer from the outer run requested a generic too early.
Checking the bound subject at its first use avoided that second request.

**Integrated trial on `17d35554a`.** The reduced match test has a
module call to `caller(1)` which requests `earlier(i32)`. Looking at
`identity(x)` in the outer run of a different function reversed the two
specializations. The old rule reproduced the reversal with one and four
workers. The revised [rule fixture](../../scaffolding/tests/control_rewrites/match_rules.tower)
checks the local, including in a default-only match. Keeping the helper
alternatives under `TowerMatch` also preserved all six suggestions in
the `while_braces` diagnostic. Extending `Statement` directly had changed
the last one from `<=>` to `&&`.

In the detached `a199134b4` tree, select the inputs from `scaffolding/`
with `git grep -lz -w -e while -e try -e match -- 'tests/*.tower'`.
The published reference was made with the Linux pin `a2ce156aeb8d`.
The trial compiler was `e9dd8babfd6f9157d390ebd48bb9df97b5206768e0e98c5ee2d8dd3fcfda9c6c`.
The prelude `ea1f01e7295b08c645b25e4fc949764b69bc57897b1a71cb77cb586dd795bea7`
places the static loop and computed exit and match rules after line 216.
The trial patch and results are in
`~/.cache/tower/stronghold-step2/turn/{controls-on-a199134b4.patch,shared-matrix}`.
The trial also moved five type projection declarations out of
`tests/control_rewrites/try_rule.tower` into the prelude. Leaving both
copies in scope produced a real reduce/reduce conflict. This fixture's
program and its original reference output were retained. The other 274
inputs were unchanged.

At both worker counts all **264** emitted Foundation files matched the
original bytes and all **11** rejections matched the original status and
stderr. Cross-worker comparisons were also exact. The driver and both
checked-successor tests passed, as did the 16 focused CTests for hooks,
hygiene, syntax holes, run blocks, counted loops, diagnostics, borrowed
iteration and operators. Both interpreters printed `2` then `255`.
Changing the last input to 255 was rejected at 19:17. A runtime input
was rejected at 19:46 in its separate variant. The two worker counts
agreed on both errors.

**Timing.** Linux x86-64, Xeon E5-2697A v4, LLVM 19 Release, same
frozen files and paths, `taskset -c 0-3` and `/usr/bin/time -f '%e %U %S %M'`
with the Foundation command above and `--timings`. One warmup then three
alternating rounds per width. Each cell gives median wall, user and
system seconds and maximum RSS in KiB. The broad comparison used other
physical cores on the same machine during most samples, then finished
during the four-worker compiler unit. Treat small differences cautiously.

| Input / workers | Published | Compiler change only | Compiler and all three rules |
| --- | --- | --- | --- |
| position / 1 | 1.38, 1.24, 0.13, 101440 | 1.38, 1.26, 0.11, 101848 | 4.16, 3.76, 0.39, 111576 |
| position / 4 | 1.93, 2.11, 0.14, 115580 | 1.85, 2.06, 0.14, 117116 | 6.47, 8.21, 0.30, 126528 |
| semantics_checks / 1 | 13.07, 12.02, 1.00, 950520 | 12.91, 11.90, 0.96, 949688 | 22.86, 20.90, 2.00, 1120344 |
| semantics_checks / 4 | 13.25, 16.09, 1.39, 973520 | 11.26, 13.87, 1.29, 972664 | 23.10, 30.59, 2.06, 1142788 |

All 48 timed outputs compared equal to their respective one-worker
reference. The final four-worker round resumed after an interruption
with all four input hashes rechecked. Four workers did not recover
the extra cost of the rules. The frontend test executable linked after
rebuilding. On CPU 5 its serial `iteration-cold` and `iteration-installed`
profiles both returned canonical hash `12327181662554410148` over 1083
bytes with either prelude. With the same compiler the cold run went
from 1.23 to 6.50 seconds, 84252 to 86884 KiB maximum RSS, 718744 to
2072881 allocations and 16393767 to 18026283 peak ledger bytes.
The installed run went from 1.61 to 6.28 seconds, 84476 to 88368 KiB,
769361 to 2123524 allocations and 16648519 to 18281144 peak ledger bytes.
These are single runs on a shared host, useful for locating the work.
The cold profile showed 540 LR table builds versus 200, with 5.11 s
in table construction. Moving the static loop rule to the end of the
group reduced that to 506 builds. A scratch probe initially lacked
`foundation_syntax` and was repeated with the complete root modules.

**Packaging check.** The first qualification on `17d35554a` stopped at
4,459,584 bytes for the 25 first-edit objects, 3,136 over the 4,456,448
byte contract. Native, ASan and TSan completed. The hook did not commit.
On a failed query the scheduler recorded the owner's location, cancelled
the graph, then attempted to report the same failure again. The revised
path cancels once and reports the first failure at the original location.
With the same Release compiler, explicit Bedrock and Foundation paths,
`compiler/units/semantics_checks.tower --jobs 1 --library --target wasm32-unknown-unknown --emit object --optimized-ir FILE`
went from 1,163,037 to 1,149,634 bytes. Calls to `sem_offset` in the IR
fell from 291 to 198. One build per variant took 24.87/23.93/0.93 s
and 1,165,832 KiB versus 23.71/22.84/0.87 s and 1,163,188 KiB. The
first probe lacked module paths. An overbroad scratch edit failed to
compile at an unrelated call site and was discarded.

Query smoke passed again. All eleven negative cases and seven positive
cases matched the original reference at both widths with the three
experimental rules. One further pair of runs per input with the shipped
prelude and the preceding timing command also matched in full.

| Input / workers | Before single report | After single report |
| --- | --- | --- |
| position / 1 | 0.98, 0.91, 0.07, 101948 | 1.08, 0.97, 0.11, 101932 |
| position / 4 | 1.40, 1.62, 0.13, 114472 | 1.41, 1.66, 0.08, 114136 |
| semantics_checks / 1 | 10.49, 9.61, 0.87, 949368 | 12.35, 11.40, 0.94, 950536 |
| semantics_checks / 4 | 11.93, 14.48, 1.35, 969536 | 10.92, 13.55, 1.27, 965888 |

**Earlier helper definitions.** An initial forward reference left
`Statement` incomplete. Parsing handlers before enabling functions failed
at `fn`, and a stand-alone semicolon had no execution semantics. A
`TowerBody` wrapper failed for the same reason. A temporary reset of
`Statement` worked but duplicated the counted loop grammar. Increasing
the template cache from 6 to 32 did not reduce table builds in the
ledger test. None of these experiments is in the shipping compiler.

Defining the helper rules while the prelude still uses its minimal
statement grammar brought the table count down. It moved both counted
`for` extensions inside the grouped appendix. The syntax snapshot test
then emitted `vg_232` in place of `vg_233`. Factoring out the range
delimiter changed a syntax handle and the `while_braces` suggestions.
The smaller [provider](../../scaffolding/tests/control_rewrites/appendix_group.tower)
and [client](../../scaffolding/tests/control_rewrites/appendix_client.tower)
reproduce the naming problem directly. Early scratch versions nested
a syntax capture in an operand and used the reserved word `token` for
the local. Capturing into `word` makes the compiler emit the helper.
Using the extension `show 31;` changed `vg_110` to `vg_111` relative to
`print(31);`. Only redefinitions can recover an earlier vocabulary.
Ordinary additions now keep the names from their expansion.

The full driver and successor tests passed. One pair of Release builds
on CPUs 0–3 with the shipping prelude, explicit resources and
`--emit foundation` compared the stopped recipe's compiler with the
revised one. The larger unit matched in all four runs. Each client
matched its expected version and the revised output matched the direct
call. In the same units as above, for 1 then 4 workers,

| Input / workers | Before | After |
| --- | --- | --- |
| grouped client / 1 | 1.50, 1.32, 0.17, 107124 | 1.61, 1.43, 0.16, 106936 |
| grouped client / 4 | 2.13, 2.54, 0.17, 121952 | 2.08, 2.51, 0.15, 121616 |
| semantics_checks / 1 | 10.77, 9.91, 0.85, 948932 | 10.98, 10.10, 0.87, 949916 |
| semantics_checks / 4 | 10.94, 13.62, 1.30, 967700 | 10.60, 13.23, 1.27, 966308 |

With the revised compiler, the original three-rule trial, earlier helper
declarations and a single handler dispatching on four match forms took
540, 303 and 259 cold table builds. On CPU 6, one cold run per variant
took 3.36, 1.72 and 1.39 s with 2,072,880, 1,165,605 and 1,010,609
allocations. Peak ledger bytes rose from 18,026,283 to 18,102,208 and
18,673,151. Installed runs took 3.34, 1.73 and 1.43 s. All six hashes
were `12327181662554410148`. The two faster variants passed the snapshot,
continuation, language control and missing braces probes at one worker.
They still need the full differential. Scratch files and logs are under
`~/.cache/tower/stronghold-step2/turn/{ordered.tower,bundle.tower,rename}`.

Step 2 remains open. The grouped rules are experimental. Qualify and
pin the compiler before changing the shipped prelude. The additional
grammar revisions repeatedly prepare templates, so investigate that
cost before adopting the three rules across the compiler.

**2026-12-15 — Linux bootstrap for the ordering changes.** Commit
`0e3faca6c` published tree `58f82273e4bd29c8ecab7de628d06e88459287ad`
on `17d35554a`. A full local run reached the hosted ELF checks after 259 s
of language checks and 216 passing browser cases with one configured skip.
It exceeded the hook's 900 s deadline. Repeating the full recipe on the
same tree with retained build inputs passed. The native, address and thread
sanitizer lanes took 262 s together, language checks 91 s, Playwright
624 s (216 passed, one skipped) and hosted ELF 25 s. Node passed 552
with two skips. The local site archive SHA-256 was
`a983aceeb5f4a58eb05cafeb8dd2595604a6afe7d4ec130dfb74d4dba3579e69`.
Jenkins #661 picked up the same revision.

In a clean detached checkout, ran
`TOWER_BUILD_JOBS=8 bash playground/scripts/build_linux_x64.sh OUTPUT`
with LLVM 19.1.7 on Linux x64. Generation one used the checked-in pin
from `c7985e760`. The next two used the preceding complete distribution.
All three output directories matched byte for byte (79.40, 85.50 and
102.30 s wall on a shared host). The executable SHA-256 is
`3ec1608817041205519d2a2034b074e6ce1578427c2e32d338cd6274505857b1`.
The first packaging attempt lacked the LLVM license in the detached
checkout. Restoring that exact file from submodule commit `1e57ee22c`
and comparing it with the installed license let `package_bootstrap`
record 5,654 source hashes and 157 payloads with no source patch.
All checksums passed. The SHA-256 of `SHA256SUMS` is
`3c8c02b5ac45641b09bb219eee22016f0739c9d2e399cd857e4cdf0451159a65`.

Moved the producer aside and installed the package into a fresh checkout
of the same revision at the same lexical path. With
`TOWER_BOOTSTRAP_COMPILER` unset, `build-bootstrap.sh` verified the pin
and the documented build reproduced every generation-one byte in 108.60 s.
The third generation and this receiver both reproduced `tests/run_blocks`
and `examples/checked_successor` transcripts in both interpreters at
one and four workers. `check-macho-linker.sh OUTPUT --use-built-cli`
passed on the receiver with the existing hashes.

**Next differential.** Archived `scaffolding` from the published tree and
compiled every `tests/**/*.tower` file as a separate entry point, including
support modules and intentionally invalid inputs. The native Release
compiler SHA-256 is `20ef92675a9eae5a385a01a718564389e35d519e48cd5c7a2607a85bdd7a148a`.
The unchanged prelude emitted 1,491 Foundation files and rejected 378
inputs. Status and the corresponding Foundation or diagnostic bytes agreed
at both widths. The interrupted run resumed from 479 saved results after
checking hashes. Reference paths and per-input timings are under
`~/.cache/tower/stronghold-step2/turn/roadmap/plain`.

Removing the native control handlers in a scratch build exposed a source
binding dependency. An unknown statement prevented capture of the fixed
buffer size in `tests/syntax_expansion.tower`. Keeping the old statement
names in the lexical scan restored identical output at both widths, but
allowed a user-defined `TowerMatch` to write a binding already used as
a type argument. The probe in `turn/escape/write.tower` captured size 2
and printed 7. Step 2 remains open pending safe handling of computed
writes, the candidate differential and timings. The shipped prelude
remains unchanged in this pin.

**2026-12-15 — moving the control rules into the prelude.** Jenkins
#661 passed on `0e3faca6c` in 1,055,981 ms. Its live site receipt gave
`cb7d910795abdc8f93a7712511191da4dd541d2e1141310a95bfc54d8a546caf`.
The pin in `5a4106e7f` passed the full local recipe in 876,929 ms on tree
`b014815cc2963271330f2fdfe01da6bdfa6c378f`, then Jenkins #662 in
1,090,197 ms. The live receipt initially still named the preceding
revision, then reported `5a4106e7f` and
`f1dbb75dbedb01b9bcab4d8753da028462b87903749f8487f3bd7accbecaa84f`.
Both Jenkins records list the archive and digest files. The Jenkins
gateway did not expose their contents, so these archive hashes come
from the live receipts.

The prelude now uses a static replacement for `while` and computed
replacements for `try` and `match`. The compiler no longer dispatches
on these three rule names. The result-type query supplies the expected
type for the local in `try`. A single match handler dispatches on the
start, subject check, comparison and next-arm forms. The subject is
bound once and its type is checked at first use. The comparisons retain
earlier keys for duplicate checks and the caller's pattern for diagnostics.

The binding scan now looks up the selected alternative after unwrapping a
statement and follows the available `run` output. While a run is pending
it scans lexical inputs. At the join the existing whole-program mutation
scan checks writes and address taking against the resolved declarations.
A write invalidates the source binding and an earlier capture of that
binding fails compilation. The [write](../../scaffolding/tests/semantic_invalid/run_capture_write.tower)
and [address](../../scaffolding/tests/semantic_invalid/run_capture_address.tower)
fixtures report the original declaration at 12:1 and 11:1. The
[capacity example](../../scaffolding/examples/checked_capacity.tower)
updates a local with the same spelling and prints `1`, `2`. Enabling
the final line fails at 18:1 at both widths. Both interpreters reproduced
the example, `checked_successor` and `run_blocks` at both widths.

**Failed comparisons.** The first complete trial differed on
`frontend_main` and six rejections at each width. Both sides reserved
the same 5,486 spellings. A static assertion in a spliced match arm
retained the expansion's place across an existing body dependency.
The regex and editor tests consequently acquired six cleanup names in
the opposite order. Only steps generated by the computed expansion now
keep that reservation. Reinstating the early statement declaration
restored the original prelude diagnostic location. Giving the result
property its own grammar rule restored the literal order in expected
token lists. A second trial was stopped when the emitted Foundation
included revised prelude comments. Restoring the original comments and
moving the conditional extension into the appendix left the boundary
at byte 15,868. The 23 affected and related inputs then matched at both
widths. `tower-driver` and all 18 focused CTests passed in 160.43 s,
including staged rejections at one and four workers.

**Reproduction.** Under `~/.cache/tower/stronghold-step2/turn`, use
`roadmap/{plain,safe,strict,stable}` for the original, first trial,
interrupted trial and final comparison. The file list is the sorted
NUL-delimited `roadmap/all.nul` from the `0e3faca6c` archive. Run each
entry as a separate program in the same `roadmap/scaffolding` directory.
Keep the compiler sources imported by the programs frozen as inputs.
The only fixture edit moves five duplicate projection declarations out
of `control_rewrites/try_rule.tower`. Keeping the definitions in both
places caused a reduce/reduce conflict at 6:1. Compare with the original
fixture's output. The native Release rebuild and the compiler linked
with the new semantics object both have SHA-256
`fa815908011fd2c398712bf6493537274dc1aa97361e61626e8c1e7dead76d7e`.
The new prelude has SHA-256
`397108e3cddd35e027f6de87abf9ffbc3d9b15e8c784fdb3aab2bd6ab54e9ae1`.

```sh
"$compiler" "$entry" --jobs "$workers" --bedrock "$PWD/bedrock.tower" \
  --foundation "$PWD/foundation.tower" --emit foundation -o "$out.foundation" \
  >"$out.stdout" 2>"$out.stderr"
```

Compare exit status and use `cmp` on Foundation for success and on
stderr for rejection. Require nonempty output in each case and fail
separately for a timeout or abnormal exit. Repeat at 1 and 4 workers,
also comparing the two new outputs with each other.

**Costs.** On the same Linux x86-64 Xeon E5-2697A v4, LLVM 19.1.7,
Release, CPUs 0–3, add `--timings` to the command above and record
`/usr/bin/time -f '%e %U %S %M %w %c'`. Both sides read the same inputs
from `turn/prof/scaffolding` with the corresponding prelude installed.
The broad run used CPUs 10–15 and 20–31. A native build ran on 4–9
during part of the measurement. One warmup pair then three alternating
pairs per input and width, all 32 outputs compared byte for byte. Entries
give median wall, user and system seconds and maximum RSS in KiB.

| Input / workers | Published | Prelude rules |
| --- | --- | --- |
| language_control / 1 | 0.70, 0.65, 0.05, 95984 | 1.76, 1.60, 0.15, 113760 |
| language_control / 4 | 0.92, 0.93, 0.06, 111980 | 2.79, 3.44, 0.17, 135620 |
| syntax_expansion / 1 | 8.57, 7.91, 0.65, 651152 | 16.16, 14.81, 1.34, 903384 |
| syntax_expansion / 4 | 8.84, 10.53, 0.98, 667204 | 19.60, 24.46, 1.40, 925116 |

Four workers cost time on both programs. On the larger input aggregate
CPU time on the new compiler was about 1.32 times elapsed time, with
median voluntary context switches rising from 10,153 to 25,652. This
leaves much of the four-core budget idle. The serial grammar and query
phases limit overlap. A switch count alone cannot identify lock waits.

The prescribed `tower-frontend-tests "$PWD" iteration-cold` and
`iteration-installed` runs with `/usr/bin/time -v` returned the same
1,083 canonical bytes (hash `12327181662554410148`). One serial sample
per configuration. The reference used CPUs 0–3 and the rebuilt test
used 4–7 on the same shared host. Each row gives wall/user/system
seconds, RSS KiB, allocations, retained buffers and peak ledger bytes.

| Input | Published | Prelude rules |
| --- | --- | --- |
| Cold | 1.02/0.96/0.04, 83436, 718746, 36887, 16393767 | 2.55/2.40/0.15, 90216, 1007712, 49336, 18741703 |
| Installed | 0.99/0.95/0.03, 84636, 769363, 40239, 16648519 | 2.13/1.97/0.16, 88456, 1058349, 52689, 18998183 |

The cold frontend built 256 parser tables against 200, spending 1.72 s
against 0.59 s constructing them. Of that time lookahead took 1.05 s
against 0.34 s. A separate serial profile used the same observer with
the actual `syntax_expansion` file and a 2 GiB ledger. Both generated
5,435,120 bytes with hash `13443942080122109669`. The first attempts
using a synthetic import encountered ambiguous types and a failed enum
conversion. Reading the original entry file fixed the probe. Parsing
rose from 7.41 to 10.26 s (860 to 1,036 tables), semantic work from
2.56 to 5.25 s (206 to 1,873 body waves), allocations from 5,141,843
to 7,061,631, retained buffers from 999,809 to 1,143,101 and peak ledger
bytes from 44,416,219 to 76,038,180. Table preparation runs again when
the reachable grammar changes. Staged comparisons introduce additional
body suspensions. Logs are in `turn/adopt-perf` and `turn/native6.*.log`.

**Rebuild.** With the updated prelude and no private compiler override,
`TOWER_BUILD_JOBS=4 taskset -c 0-3,8-9 bash playground/scripts/build_linux_x64.sh OUTPUT`
produced the first distribution. Repeating with its `towerc` as
`TOWER_BOOTSTRAP_COMPILER` produced an identical directory (`diff -qr`).
The two builds took 140.38/302.18/17.85 and 145.23/309.37/18.11 s,
with peak RSS 1,112,008 and 1,111,644 KiB while other checks ran.
The Linux development executable's SHA-256 was
`88e27b21f181940b3c354af792a63f870130d37db9d5dff81f5b2bbb5b66129f`.
Both interpreter modes and both worker counts passed again with this
distribution. Logs are in `turn/stablebuild.log` and `turn/stablecases.log`.

**Section 12 result.** The complete `stable-all` comparison finished at
09:27 UTC. At each width 1,491 accepted programs produced identical
Foundation and 378 rejected inputs produced the original status and
diagnostic bytes. All 1,869 results also agreed across widths. All
3,738 invocations finished without timeouts or internal failures. The
four `frontend_main` Foundation files share SHA-256
`e2b20c001d9d2959e7d69c0c590d46508a0e5c3a5206b0dd3cec770d25c1adbf`.
The Release build uses the same compiler binary as this comparison.
All three `tower-lr-work-tests "$PWD"` suites, `type-smoke`,
`control-smoke` and `query-smoke`, passed from `scaffolding/` on that
build. The log is `turn/native6.log`.

**Editor recovery.** The first full qualification of the migrated
rules stopped in the IDE completion suite. Registering recovered roots
twice erased the grammar revision that the module graph had pinned.
The editor now links only missing roots. A `run` result can then be
checked against the call site's grammar before completing an expression
inside it. The browser IDE suite passed, including the original
module-level `match` and new function-level `match` and `try` tests.

The native probe ran eight queries in one editor world per process.
It used the same Release host and timing command, CPU 3, one worker,
three pairs with alternating order, alongside the browser IDE run.
Median wall/user/system seconds went from 3.05/2.89/0.15 to
3.32/3.17/0.13. Maximum RSS went from 104,232 to 104,156 KiB.
Buffer allocations rose from 2,408,954 to 2,524,825 with zero live
after teardown. Three queries now check the generated statement and
return `valid` instead of stopping early. The other five results
agree, including rejection of a module-level `try`. See
`turn/{qualification6,ideperf7,wasmide7}.log`.

After merging `326c5ace4` and changing only the editor path in the
compiler, the Release executable has SHA-256
`4387d8b57960b584514ea44640b0010491de7b659eda04d7ca0b14c49267e570`.
It reproduced the original `language_control` and `frontend_main`
Foundation at both widths. Both iteration profiles retained the
1,083-byte output and hash above. One cold and one installed run on
CPUs 0–3 each took 1.42 s, with 1,007,712 and 1,058,349 allocation
calls respectively. See `turn/native7*.log`.

**Playground and qualification, 15 December.** The second full run
on `326c5ace4` (tree `bd90e5a41`) hit the 900 s limit. The native,
address and IDE checks passed. The thread lane reached its deadline
and the browser suite was incomplete. In isolation the same alias
queries passed under TSan in 347.46 s (479.49 user, 16.48 system,
415,760 KiB peak RSS). Two separate failures had reproducible causes.

* The archived Metal shader compiler cannot parse the newer prelude.
  Pairing it with its own verified language resources and tracking
  their archive in the depfile passed both indexed variants and controls
  in 47.17 s. The project shader and providers still come from the checkout.
* A syntax type points into a retained grammar. The graph oracle now
  checks that ownership and hashes the rule view. Ordinary record edges
  must still belong to the program tree. Native semantic checks passed
  at both widths. The standalone WASI run also passed 156 execution
  comparisons, both semantic widths and the round trips.

Moving counted loops under `TowerFor` reduced cold builds to 224 tables
but changed a syntax handle and a diagnostic. Discarded that trial.
Instead, keep the nine replacement structures used by the prelude and
reuse the world's tables when preparing run quotations. Finite budgets
keep their previous headroom. The editor probe above returned the same
eight answers. In three alternating pairs on CPU 3 the median went from
3.18/3.05/0.13 to 1.79/1.67/0.11 s wall/user/system, maximum RSS from
104,432 to 103,280 KiB, allocations from 2,524,825 to 2,066,918 and
live buffers stayed at zero. The 68 focused inputs matched at one and
four workers. The fixed-budget cold profile still builds 256 tables.

The Playground catalog now includes **Checked successor** and **Checked
capacity**. Loading them exposed a missing tree label for `RunTemplate`.
Editing a call then reused a handler from the preceding revision.
The grammar cache now requires the same computed body entity. Structural
comparison for formatting still ignores identity. An editor reset test
checks that the unchanged prefix remains reusable. Its first version
lacked the generated function grammar. The next needed to account for
the host's persistent component type before measuring teardown.

On the same Linux host, Node 22.23.5 and LLVM 19, three interleaved
single-worker runs of `package_playground_assets DIST scaffolding/examples`
on CPU 11 increased the catalog from 68,403 to 70,422 bytes. The original
20 projects matched. Median wall/user/system seconds were 0.90/0.80/0.09
and 0.92/0.84/0.08. Peak RSS was 35,548 and 35,536 KiB. The packaging
test verifies both source URLs and both catalog entries. After replacing
a mixed test reactor with a complete threaded build, Chromium printed
2 and 255, then 1 and 2. Editing each example produced the intended
diagnostic across graph, fast, Wasm and Linux. All 25 Wasm and replacement
tests passed, as did the IDE suite and native grammar equivalence.
See `turn/{qualification7,tsan9baseline,metal8,wasi8,ideperf10,packperf11,
examples10,browser19,grammar14,wasm14}.log`. These are local results.

Qualification of tree `c238d7f43` against `326c5ace4` passed the Node
suite and both sanitizers. A native test still treated the unlimited
ledger as finite. It now checks no ledger, the largest finite byte limit
and the unlimited sentinel separately, including teardown. The focused
grammar resource run passed in 1.71 s. Four browser checks stopped at
the first `=> run` in a current prelude paired with the archived script
grammar. On ZIP open the editor now checks for the exact archived
Bedrock digest when it sees the bundled prelude. The selection test
also edits that grammar and verifies byte preservation. The four storage
cases passed in 3.86 s. All four affected Chromium checks passed in
59.9 s on the rebuilt UI with the same release assets and three workers.
See `turn/{qualification8,budget14,storage1,legacy1}.log`.

**2026-12-15 — control rules and two examples on main.** Commit
`c60aeafb1`, tree `d970a99f87111d5431b8cce0de2aafd239caec4d` on
`326c5ace4714ae5f4f2077c089152cd0df072f59`. The first full run on that
tree reached 192 browser passes before the local deadline. The next
run on the same tree with verified build inputs passed in 870,197 ms.
ASan took 60 s, TSan 297 s, native language 173 s (79 tests), WASI
39 s, Node 516 s, bootstrap comparison 528 s and Playwright 731 s
(217 passed, one existing mobile skip). The stages overlap.
See `turn/qualification{9,10}.log`.

Jenkins #664 on that revision failed after 1,096,152 ms. The thread
lane exited 124. The browser suite passed 213, skipped one and failed
four. Reload was still parsing at 45 s. LLVM warmup and two Base64
checks still showed “Updating…” at the 10 s assertion limit. Each
passed three isolated desktop runs on the qualified tree with tracing,
one worker and all backends required. See `turn/{jenkins664,reload1,
warmLLVM1,base64focused1}.log`. These runs distinguish a load-sensitive
failure from a reliably reproducible one. They do not qualify a release.
Jenkins #665 is a rerun of the same revision without test or budget
changes. The public receipt still named `326c5ace4` at the retry.

### Roadmap step 3 — Cornerstone and the HOL file (named checks passed locally)

**2026-12-15.** The [examples and commands](../../scaffolding/examples/proofs/README.md)
exercise the literal §3.6 file and §3.2 theorem body. Both compare
byte-for-byte to the fences above. The latter file imports the logic.
No production compiler or Playground dependency on the proof driver
or Lean is required.

* The 569 lines in `compiler/{cornerstone,hol_terms,hol_replay}.tower`
  implement schema matching, local term interning and replay. The
  parser supplies immutable syntax entities. Rule application checks
  earlier fact ordinals, a consistent substitution and the complete
  conclusion. A failed replay discards the prefix. Only a successful
  replay issues a theorem handle.
* `examples/proofs/hol.tower` declares natural induction over a predicate
  of type `nat -> prop` and ten equations. The checker validates the
  binders, substitutes zero and successor into the original property
  and admits the rigid predecessor hypothesis only in the step.
  The tactic in `library/proof/induction.tower` proposes eleven rewrites
  across four calculations. Replay checks the law, substitution, direction,
  subterm and resulting term of each. This covers the natural-number
  fragment used here. A general HOL elaborator and a ring tactic remain
  outside this experiment.
* The two parser-only CTests with `--mutations` rejected 16 invalid
  propositional records and 64 invalid induction changes. Two further
  reversals correctly succeeded since commutativity works both ways.
  An earlier test expected every reversal to fail. Three additional
  fixtures check the exit status, location and message for a wrong
  projection, a misbound induction rule and a circular hypothesis.
  A separate source sweep rejected 8 + 10 + 7 changes to the proof,
  calculation and logic, and accepted three consistent renamings.
* Lean 4.37.0 (`8ace68f13a4e75a6379035dc8cb6366221ca8c1d`) checked
  both generated proof terms, including the declared rules and laws.
  Both `#print axioms` queries reported no dependencies. The audit also
  required rejection of a wrong projection and replacing the hypothesis
  with reflexivity. The initial direct use of Lean's `Nat.add_mul`
  pulled in propositional extensionality. Deriving it from commutativity
  and left distributivity removed that dependency. A Lean audit is an
  explicit additional check. In unaudited runs the chosen grammar and
  logic declarations are trusted inputs.

A fresh Linux x64 bootstrap build with Clang 19.1.7, Ninja,
RelWithDebInfo and four build jobs took 48 s including all seven tests
(1.25 s in CTest). For a new driver there is no pre-feature execution
baseline. With one worker pinned to CPU 30 on a Xeon E5-2697A v4,
five warm exports including mutations after a warm-up gave median
wall/user/system seconds and maximum RSS in KiB as follows. The
comparison is with the previous local driver before changing missing
grammar handling to a source diagnostic. Each pair exported identical
bytes. The driver is serial. No parallel scaling claim follows.

| Input | Earlier | Clean build |
| --- | --- | --- |
| swap | 0.05/0.05/0.00, 9644 | 0.05/0.04/0.00, 9512 |
| triangle | 0.10/0.09/0.00, 16276 | 0.10/0.09/0.00, 16052 |

Logs under `~/.cache/tower/stronghold-step2/turn` are
`proofbuild21.log`, `proofcorpus22.log` and `proofperf22.log`.
The audit exports under `~/.cache/tower/stronghold-step3/clang19`
have SHA-256 prefixes `9b860930c3b193be` and `4f0f62d5ee943271`.
Next is §12.4, executable Foundation semantics versus every graph
interpreter fixture transcript.

### Roadmap step 4 — executable Foundation and transcript comparison

On `3c9e004bd`, the previous check passed locally after a cold hook
timeout and a full retry on the identical tree. Jenkins #665 and #666
ended in browser timeouts. The live catalog still lacks the two
checked examples. An initial request could spend the whole assertion
window loading the app and parsing. Start in the requested project and
check the filename, compiler result and output at their respective
stages. The persistence case still makes three real reloads. The
retired-frame test compares independent contexts and drains both
before returning. On the packaged site, 14 focused tests passed in
53.9 s. With two workers the desktop frame case took 36.4 s serially
and 24.9 s with overlapping contexts. The mobile companion took 16.0
and 16.5 s. The legacy mobile source test took 9.1 and 9.0 s.
Each comparison ran once. All three passed both times.

**Check.** The [evaluator](../../scaffolding/compiler/foundation_meaning.tower)
reads the checked Foundation tree. It evaluates expressions recursively
and executes statement blocks with explicit return, break, continue
and jump results. The graph interpreter's tasks and the fast cache are
absent from this evaluator. The models share target layout, type
equality, float and formatting primitives. The interpreter still owns
the checked input. The evaluator owns its stack, heap, addresses,
initialization map and output. Only tests link the comparison adapter.

The [matrix](../../scaffolding/tests/execution_suite.tower) compares
all 26 execution fixtures at pointer sizes 4 and 8 and graph budgets
1, 7 and 1000. The [adapter](../../scaffolding/tests/execution_meaning.tower)
checks completion, failure, result, diagnostic bytes and offset,
truncation, stdout and the full target memory extent and contents.
For the two infinite programs and the separate cancellation fixture,
compare the observable prefix at the test's stopping point. Model
fuel counts statements and loop turns. It makes no assertion about
the number of graph tasks per statement. A missing operation or a
model resource error fails the comparison. Ten single-field changes
must be detected at each width. The raw zero in the uninitialized
read fixture must also be classified as undefined.

Ordinary graph executions through the fixture runner also replay,
including canonical and package round trips. The fresh controls for
temporal graph, opcode and heap tests replay binary stdin from the
start and compare the final cursor. Replay of the selected test
programs records the file and compiler host requests and responses,
checks each request's kind, name and order, allocates new guest copies
and checks that all replies were consumed. The host compiler and
file grants remain external inputs. A changed LF, a missing file,
the corrected output and 60 rejection cases ran with one and four
workers. This checks execution of the guest test bodies. It does
not independently implement the compiler or the authority to grant
files. Fault injection in the host allocator, temporal repair traces
and backend scheduling have their own tests.

The meaning is single-threaded. Uninitialized reads, dead storage,
out-of-range array indices and invalid frees retain the first
undefined operation, even if the implementation can still supply
raw bytes. Address reuse can obscure stale pointer provenance.
A memory match alone cannot establish defined behavior or rule
out races. Those are separate obligations before using this model
to justify safe access.

**Measurements.** Linux x64 Xeon E5-2697A v4, LLVM 19, Release, pinned
Linux bootstrap. In a single paired `core` run pinned to CPU 28
while focused tests ran, elapsed/user/system seconds and peak RSS in
KiB were 20.80/19.97/0.80 and 226988 before replay, then
22.55/20.40/2.14 and 236268 with ordinary replay. The first byte
comparison caught the new summary line. Removing exactly that line
from the measured output restored byte equality. The later WASI
build also reports 156 matches. Separate native checks of the stdin
adapter took 2.20 s for graph temporal, 22.98 s for temporal opcodes
and 1.63–2.37 s each for the four graph heap modes. The file and
declaration run took 333.50/388.30/11.34 s and 192760 KiB.

For the attribute fix, ran the native frontend from `scaffolding`
with `TOWER_NATIVE_BUILD` set, CPU 26, one sample per mode against
the preceding compiler. Both modes kept the 1083-byte output with
canonical hash `12327181662554410148`. Each added five allocations.
Cold kept 49336 buffers and peak 18741703 bytes, installed kept
52689 and 18998183. These single runs do not establish a speedup.

| Frontend | Earlier wall/user/system seconds, KiB | Changed wall/user/system seconds, KiB |
| --- | --- | --- |
| iteration-cold | 1.41/1.31/0.09, 89588 | 1.39/1.30/0.08, 89792 |
| iteration-installed | 1.41/1.30/0.11, 88872 | 1.38/1.28/0.10, 88772 |

The [project journal](../temporal-opcode-research-journal.md#2026-12-15--replaying-foundation-programs-for-stronghold-124)
records failed trials, the production attribute repair, build flags
and native coverage. Additional logs in the same directory are
`meaningperf19.log`, `meaningattrs13.log`, `meaningfront13.log`,
`browsermeaning15.log`, `meaningbrowser24.log` and `meaningbrowser25.log`.

**Final rerun, 2026-12-15.** The §12.4 transcript check passed locally
on `e3be190cd`. The 156 comparisons, prefix and mutation checks ran
in WASI and the native harness. All 28 native selections passed across
two invocations. Two direct aggregate tests exceeded 120 s when run
alongside a cold release and passed in 74.62 and 76.78 s when repeated
in isolation. The full local release passed on the second run against
the identical tree. Jenkins #667 reproduced a separate browser timeout
in the desktop reload workflow. See the project journal for the logs,
tested tree, limitations and timings.

### Roadmap step 5 — replaying the §3.1 examples

**Publication of earlier examples.** On 2026-12-15 Jenkins #668
passed on `2f1f09c5f`. The [public catalog](https://tower-lang.org/examples.json)
then contained [Checked successor](https://tower-lang.org/checked_successor.tower)
and [Checked capacity](https://tower-lang.org/checked_capacity.tower).
Both ran on all three backends in the public Playground. Neither is
a general proof of a variable bound.

**What runs locally.** The two new projects include ordinary Tower
grammar and check modules. The [sum](../../scaffolding/stronghold/contracts.tower)
checks the two equations of the adjacent natural-number definition,
both clauses, actual parameter and local bindings, implicit widening,
guard, break edge, accumulator update, increment and returned value.
If the guard covers every counter value, the diagnostic points at
the condition. On a u64 counter, the check discharges the word bounds
before using the mathematical recurrence. At the loop head
`total = triangle(i-1)` and `1 <= i <= count+1`. The initial state
satisfies both. The update unfolds the successor equation, and
`count+1-i` drops by one. At exit `i = count+1`.

The [record](../../scaffolding/stronghold/witness.tower) contains
Z3 4.8.12.0, the complete QF_LIA request and its 130-byte answer.
The solver synthesizes nonnegative multipliers. Each of the three
goals in [bounds.tower](../../scaffolding/stronghold/bounds.tower)
is built independently of the submitted weights. The [linear
rule](../../scaffolding/library/proof/linear.tower) verifies the
combination for every coefficient, including the constant term.
It fails closed on overflow. The recorder links libz3 explicitly.
Ordinary compilation, the browser and CTest read just the recorded
input. Rerunning the recorder produced identical bytes.

The [sort](../../scaffolding/stronghold/sorting.tower) declaration
generates a bounded shrinking pass over a list view. The checker
follows the resolved target, including both reads and both writes of
the exchange. The [order argument](../../scaffolding/stronghold/order.tower)
checks each threshold case of its prefix and suffix invariants.
Equal keys rule out strict order. A caller can use the fact for
the first pair under a length guard. Only the call remains in that
block. Seven isolated mutations to the generated algorithm failed
at the sorted parameter, including a comparison reversal, writing
one element twice and iterating past the bound.

**Limits.** This is a specialized checker for §3.1. It relies on the
staged evaluator and checked graph, the loop rules and valid list
storage. The arithmetic rule is a standalone replay judgment.
No arbitrary claim is published as a Cornerstone fact by a grammar
hook. Connecting these judgments to general HOL proofs about the
executable model, inferring arbitrary invariants and enforcing access
permissions go beyond these tests. The earlier Lean audits still
cover the §3.2 and §3.6 proofs. They do not audit the contract hooks.
**CI evidence, 2026-12-15.** On commit `6a5abb8d8` all four offline
contract tests passed in Jenkins #669. This includes the two passing
examples, rejected proof attempts and replay of recorded answers. The
desktop sum also ran in Chromium. The mobile sort check timed out while
the editor was still parsing, so the local release and the CI proof
checks alone do not establish publication. See the [journal](../temporal-opcode-research-journal.md)
for the browser follow-up and a separate fast interpreter limitation.

**Released, 2026-12-15.** Jenkins #670 passed on `f561207ce` including
all four offline tests and both browser cases. The [Playground](https://tower-lang.org/)
project picker now includes **Sum contract** and **Sort contract**.
The [deployment receipt](https://tower-lang.org/kinmen-build.json) and
catalog matched the verified Pages artifact. Public Chromium runs
confirmed all three outputs for each example and checked that the
proof clauses had disappeared from the user functions.

### Roadmap step 6 — forward reconstruction at every finite prefix

**Local proof, 2026-12-15.** [The example](../../scaffolding/examples/proofs/temporal.tower)
uses two calculations. The first splits on whether a valid entry
matches the entire request. The second proves equality after `n`
transitions by induction on `n`. The new trace starts empty. The cache
can supply only the scalar answer to a current request. Every step
constructs its effects, successor control and read sources from the
current state. A hit on a load reuses its decoded number even if
the producers of its bytes changed. The producers in the trace still
come from the new execution. A callee runs before its result is eligible
for lookup. An old matching result cannot suppress the callee's stores.

[The independent audit](../../scaffolding/examples/proofs/README.md#temporal-audit)
instantiates those equations with the bounded machine. `four_parts`
establishes equality of bytes and producers, active register maps,
structured work including pending returns, and observations including
the trace and patch bookkeeping. `next_revision` instantiates the proof
with a rebuilt cache, and `atomic_publication` shows the two candidates
publish the same state or retain the same prior state. The proof ranges
over all finite prefixes and does not assert termination. The model
uses administrative steps in addition to the trace entries charged
against the instruction budget.

This settles the algorithmic induction in the [review](temporal-api-proof-review.md)
under its history and program premises. It starts from captured data.
The [executable specification](../../scaffolding/tests/proof_lean_machine.tower)
is a trusted interpretation of the [contract](temporal-model-contract.md).
Connecting either JavaScript evaluator or a native runtime to this
specification requires a separate refinement argument. See the
[journal](../temporal-opcode-research-journal.md) for axiom dependencies,
mutations and measurements.

**Qualification.** The complete local recipe passed on `e3bb0a558`.
In Jenkins #671 the temporal proof and stale-request rejection both
passed as part of the 90 native tests.

### Roadmap step 7 — scoped row access

**First checked fragment, 2026-12-15.** The [scope and coordinator
contract](../../scaffolding/stronghold/access.md) describes two word
columns, nested storage, initialized prefixes, moves and cleanup.
Try [Scoped row access](../../scaffolding/examples/row_access.tower)
with its [operations](../../scaffolding/examples/row_operations.tower).
The first batch updates positions through a helper. The second
exchanges disjoint parts of one buffer.

The `system` hook checks local loan origins and the effects of direct
callees. The `batch` hook matches the expanded traversal, reconstructs
both actual arguments and checks the declared permissions against the
resolved operation. Cornerstone proves the counter step cannot wrap.
`admit` checks the imported graph again when binding a kernel. A forged
batch with the same function type and a false read-only answer fails.
The trusted coordinator checks world, generation, presence, initialized
range and aliasing once per acquisition. It maps the verified access
set to [work graph](../../scaffolding/library/work_graph.tower) requests
and joins the [workers](../../scaffolding/stronghold/dispatch.tower)
before publishing completion. Dynamic conflicts within one job also
need a check because the graph enforces conflicts between jobs.

The [native fixture](../../scaffolding/tests/row_pool.tower) exercises
the coordinator, structural exclusion, stale handles, an allocation
failure, two overlapping job lifetimes and 520 split batches.
[Diagnostic tests](../../scaffolding/tests/loans/invalid_test.tower)
check twelve invalid programs and the counter proof. Both optimized
loops vectorized and neither acquired a per-word safety check. The
extra analysis costs compile time. See the [journal](../temporal-opcode-research-journal.md)
for the comparison with raw Tower.

This is an opt-in language for straight-line row operations. The trust
boundary includes a single coordinator and its table store, external
world identities, allocator, scheduler and raw host entry. A raw
function pointer supplied outside `admit` carries no checked guarantee.
The existing compiler ECS and arbitrary Tower applications have no
new global safety guarantee. Opaque callees and recursive effects are
outside the supported fragment.

**Release.** Jenkins #672 passed on `45b2e4c50`. The
[Playground](https://tower-lang.org/) project picker includes **Checked
successor**, **Checked capacity**, **Sum contract**, **Sort contract**
and **Scoped row access**. The deployed files matched the release
archive, and the public browser checks for the contracts and scoped
access ran each example on all three backends.

### Roadmap step 8 — Lean kernel replay

**Reproducing the comparison.** See the
[build and test instructions](../../scaffolding/cornerstone/README.md).
The native [successor example](../../scaffolding/examples/proofs/successor.tower)
asks whether `2 = Nat.succ 1`. Both sides compute to the same value.
Lean checks `rfl` with no axioms. The test changes 2 to 3 in the
elaborated export. Tower and Lean reject the final declaration.
The proof of the triangle formula already illustrates the different
case of proving an identity for **every** natural number by induction.
The Playground's Checked successor concerns a bounded byte. Its
compile-time check rejects 255 because the result would overflow.

The [independent Tower module](../../scaffolding/cornerstone/lean.tower)
reads the file named by `IN`. It checks dependent function types,
universe constraints, definitions, inductive families and computation
rules. The [driver](../../scaffolding/tools/check_lean.tower) reports
accept, reject or decline. The kernel checks proof terms. The Lean
parser, elaborator and tactic engine stay outside it. This logic
does not extend the rules of the HOL file. Its trust boundary
includes the input axioms, primitive encodings, replay implementation,
Tower toolchain, Linux driver and GMP arithmetic.

With Lean 4.37 and the checker enabled, the three earlier proof
audits now return Lean's elaborated terms to Tower for replay at
one and four workers. The `swap` and `triangle_formula` exports
contain 9 and 106 declarations respectively. The temporal export
contains 3489 declarations for `four_parts`, `next_revision` and
`atomic_publication` and their dependencies. Their axiom reports
are unchanged. The [journal](../temporal-opcode-research-journal.md)
records the experiments, fixes and resource limits.

**Roadmap check passed locally on 2026-12-15.** Tower matched Lean 4.37
on all 238 exports in the [Lean Kernel Arena bundle](https://arena.lean-lang.org/lean-arena-tests.tar.gz)
at both one and four workers. It accepted 140 and rejected 98, with
no declines. The full [Mathlib v4.36.0 export](https://github.com/leanprover/lean-kernel-arena/blob/279d59ddc7170232c45ee3a14d067e11d1fa86e2/tests/mathlib.yaml)
matched the Arena digest. Tower accepted the 6,326,141,213-byte file
through line 112,081,718 after checking 739,167 declarations. The
eight-worker test took 481.89 seconds including digest validation.

Those are the two checks specified here. The [Arena results](https://arena.lean-lang.org/)
also list 30 cases allowing either outcome and ten large inputs
outside the bundle. Of the ten, we ran Mathlib, Init, Std and two
string-table tests. These measurements are local and establish
agreement on the tested files. They do not establish general soundness.

### 2026-12-19 — From the kernel tests to checked programs

The [safety and self-hosting goal](stronghold-safety-goal.md) gives the
acceptance order after the original roadmap. The current work is its
second check. Stronghold admission sees the expanded Foundation graph.
The independent audit now reconstructs the entry and exports from the
same visits and requires equality with a separate projection. The
[reconstruction experiment](../temporal-opcode-research-journal.md#2026-12-19--reconstruct-stronghold-bodies-from-admission-visits)
shows why checking the public signatures alone missed a changed body.

The [callback experiment](../temporal-opcode-research-journal.md#2026-12-19--checked-dispatch-through-a-saved-function)
connects one class of indirect calls to that model. It checks a fixed
local function reference and the target selected by its stored bytes
on every recorded read. The [parameter experiment](../temporal-opcode-research-journal.md#2026-12-19--pass-a-checked-callback-to-a-private-helper)
extends this to a private helper with one callback parameter. Two
successive calls use the same slot for different functions. A checked
copy preserves the selected function and the other live values.

The [two-argument experiment](../temporal-opcode-research-journal.md#2026-12-19--capture-two-arguments-before-entering-a-call)
checks calls with two scalars or a callback followed by one scalar.
It proves that both parameter slots contain the values from the caller,
including when the same addresses held different values on an earlier
call. The execution history records both reads before either write and
retires the parameters in reverse order on return or a checked failure.

The [void call experiment](../temporal-opcode-research-journal.md#2026-12-19--return-from-a-void-helper)
checks the caller resumes after an empty return or normal completion,
but stops on a checked failure. Direct calls and calls through a saved
function share the same scope and history proofs. Neither creates a
destination for a void result. The experiment also records why even an
unreachable return needs its type checked.

The [forwarding experiment](../temporal-opcode-research-journal.md#2026-12-19--forward-a-callback-through-private-helpers)
follows a callback through private helpers. Every read has a unique
replayed memory state. A finite chain of checked copies from there
preserves the function code and signature lookup. Retirement prevents
continuing that chain from the dead copy. The examples exercise both
return and a range failure inside the selected function.

The [integer experiment](../temporal-opcode-research-journal.md#2026-12-19--convert-fixed-width-integers-and-prepare-pending-storage)
covers signed and unsigned words of 8, 16, 32 and 64 bits. Conversion
either produces the unique representation of the same number or
establishes that none exists. A regression using previously occupied
storage exposed a difference between the preparation event and the
execution state. The model now clears the flags for a pending result
before entering its callee and proves precisely which flags a failed
conversion clears.

The [target and Boolean experiment](../temporal-opcode-research-journal.md#2026-12-19--check-target-sized-values-and-boolean-conversions)
keeps `usize` distinct from fixed-width integers. The model checks
both target widths through stored values, signatures and relocated
addresses. The export theorem checks arguments and results. Converting
any integer to a Boolean tests whether it is nonzero. The reverse
conversion keeps the bit. A mutation of a typed literal also exposed
a missing range check in the build policy. The build now rejects it.

The [copy experiment](../temporal-opcode-research-journal.md#2026-12-19--trace-each-callback-copy-back-to-its-argument)
follows a private callback parameter through successive local copies.
It checks the order of those copies and proves that a reconstructed
copy from a live source into a fresh slot preserves the function
selected for this invocation. The edited examples reuse the slots
with different functions and exercise cleanup after a checked failure.

The [call with no arguments](../temporal-opcode-research-journal.md#2026-12-19--call-a-saved-function-without-an-argument)
still reads the stored function. The image proof identifies the body
selected by that word and shows that the call creates no parameter
slot. The scoring example selects two different functions in turn.
The count example exercises cleanup when a task fails before returning.

The [two-argument proof](../temporal-opcode-research-journal.md#2026-12-19--bind-two-arguments-in-the-order-supplied)
follows the function read and both arguments through the first step
in the callee. Even when their types match, each parameter receives
the value supplied in its position. Try reversing the arguments to
`subtract` in [the scoring example](../../scaffolding/examples/stronghold_callback.tower).

The [frame proof](../temporal-opcode-research-journal.md#2026-12-19--separate-the-callers-storage-from-the-next-activation)
connects successful reconstruction to the padded stack and depth
checks. An induction from the checked root through calls and local
declarations bounds the live storage of suspended callers. A new
parameter preserves their bytes. Retirement restores their live
list on both return and checked failure. Two activations of one
definition can share a declaration identifier.

The [call entry proof](../temporal-opcode-research-journal.md#2026-12-19--replay-scalar-call-entry-before-expanding-the-body)
checks the operand in the caller for a direct unary scalar call.
It proves that a prepared invocation from a typed frame history
either reaches the stack limit before a write or starts a fresh
frame with the argument value intact. It also identifies the slot,
body and continuation used by the existing expansion when available.
At the stack limit, `StackCleanup` proves the exact sequence of
argument reads and retirements is legal and extends a replayed prefix
to a typed memory with no live slots. This models the cleanup of a
terminal failure separately from the pre-cleanup state.

The [recursive entry proof](../temporal-opcode-research-journal.md#2026-12-19--replay-recursive-calls-and-restore-the-waiting-caller)
follows a reusable body through entry, nested calls and return.
`Reentrant.stepSafe` preserves the live slots of suspended callers
and a replay of the history on each successful step.
`Reentrant.driveSafe` proves that every completed run of this evaluator,
including a checked stack failure, ends with typed memory, a legal
history and no live slots. The [sum example](../../scaffolding/examples/proofs/stronghold_recursive.tower)
also proves completion, output 45 and 323 events on both target widths.

The [one-step progress proof](../temporal-opcode-research-journal.md#one-step-progress-for-recursive-code)
uses the current instruction, frame and slot types. It does not
read the runtime values. `Reentrant.checkedStepExists` guarantees
a transition with a preserved invariant or a closed exit whenever
that check succeeds on a valid state. It proves the first transition
of both sum projections independently of the completed runs.

The [closed entry proof](../temporal-opcode-research-journal.md#2026-12-19--check-every-reachable-instruction-of-a-closed-entry)
now establishes readiness for every reachable instruction in this
fragment. It checks both arms and each suspended caller's continuation.
`Reentrant.checkedEntrySafe` proves progress, preservation, legal memory
histories and cleanup for any successful `checkEntry`. A stack failure
requires an actual call exceeding the byte or depth bound. Try
[`--closed-entry`](../../scaffolding/examples/proofs/README.md#check-every-reachable-step-of-a-closed-entry)
with a different input. The expected answer is independent of safety.

The [frame relocation proof](../temporal-opcode-research-journal.md#2026-12-19--reuse-checked-functions-at-any-stack-depth)
checks each function once at a relative stack address. For every actual
call with space, `Reentrant.useFunction` instantiates that check with the
chosen parameter slot, new frame bounds and waiting caller's return
type. [Stair routes](../../scaffolding/examples/stronghold_routes.tower)
exercises two recursive sites in one function.

The [branch proof](../temporal-opcode-research-journal.md#2026-12-19--check-both-blocks-of-a-conditional)
scans the two blocks of a final conditional from the same incoming
locals. It permits nested calls and declarations in either block.
The caller's pending return type applies to both. The evaluator and
the checker share a guard on what code may follow a conditional.
The [fare example](../../scaffolding/examples/stronghold_calls.tower)
uses two separate variables named `discount`. A control checks that
even equal offsets and types cannot substitute one for the other.

The [block cleanup proof](../temporal-opcode-research-journal.md#2026-12-19--close-branch-locals-before-resuming-the-caller)
rejoins either branch with the following statements. Each block releases
its direct declarations in reverse order and preserves the live values
of enclosing scopes and suspended calls. The checker validates the
continuation from each path that can reach it. An early return still
exits the whole activation. [Ticket receipt](../../scaffolding/examples/stronghold_receipt.tower)
uses both outcomes and prints a value from the enclosing block.

The [public call proof](../temporal-opcode-research-journal.md#2026-12-19--check-each-public-call-from-lookup-through-cleanup)
adds [`--all-roots`](../../scaffolding/examples/proofs/README.md#check-the-entry-and-each-public-function).
It matches the public declarations from the Stronghold walk to all
named definitions in the image, in both directions. A symbolic
caller supplies one scalar and receives one scalar. Every successful
lookup selects the same definition by name and by the runtime index.
The proof covers every fitting input and every reachable state, even
for an export that the entry never invokes. An ordinary return
delivers a typed value in initialized storage before cleanup.
The host supplies a fresh frame per invocation. Native ABI compliance
and callers sharing state remain outside this model.

The [saved address proof](../temporal-opcode-research-journal.md#2026-12-19--preserve-local-addresses-across-recursive-calls)
covers scalar assignments in these two entry modes. Tower can take
the address of a destination before calling a function to compute
the new value. The caller keeps its own address while a recursive
call uses the same local names in a different frame. The scanner
checks both the pointer and the live cell it names. Frame relocation
preserves the target identity, type, alignment and bounds. Returning
from a call restores access to the caller's cell. The
[ride pass](../../scaffolding/examples/proofs/README.md#update-a-local-after-a-recursive-call)
example exercises both the entry and a public function. No address
can cross a call boundary as an argument or result in this audit.

The [conversion proof](../temporal-opcode-research-journal.md#2026-12-19--check-conversion-results-and-unwind-suspended-callers)
covers a checked scalar conversion that initializes a local in
either entry mode. A representable result has the promised type
and preserves the other live values. A range failure must exhibit
the actual input that cannot fit. The proof accounts for the
output already printed, the uninitialized destination and the
release of suspended frames. The only allowed failures in this
model are the stack limit and a conversion outside the target range.
[Parcel count](../../scaffolding/examples/proofs/README.md#stop-before-storing-a-count-that-cannot-fit)
exercises a range failure while a caller waits to write through
a saved address.

The [loop proof](../temporal-opcode-research-journal.md#2026-12-19--resume-the-right-loop-after-a-call)
extends the closed entry audit to every reachable step of a loop.
Each call saves its caller's loop and continuation. A jump releases
only the live locals introduced during this iteration and checks the
outer slots against the header. `finiteLoop` proves that for any
budget execution pauses in a safe state or reaches a fully cleaned
exit, including the two checked failures. The proof covers sequential
loops and a helper loop called by a loop. Try [the two examples](../../scaffolding/examples/proofs/README.md#check-a-loop-and-its-callers).

The [nested loop proof](../temporal-opcode-research-journal.md#2026-12-20--preserve-enclosing-loops-and-public-results)
keeps a stack of loop headers per call. Both entry modes support
nested loops. The public audit uses the same evaluator for the
entry and for named calls. `followsStep` relates ordinary instructions
to the previous single-step execution. `runHost` covers every budget
for a successful lookup. A pause preserves initialized live storage,
a checked failure gives its cause and a normal return delivers a
typed result before releasing its slot. [Open seats](../../scaffolding/examples/proofs/README.md#count-open-seats-with-nested-loops)
exercises a helper call inside two loops.

The [argument proof](../temporal-opcode-research-journal.md#2026-12-20--bind-every-direct-scalar-argument)
extends both entry modes to direct calls with zero or more scalar
arguments and a scalar result. The scan checks the signature in
source order while keeping live slots in reverse initialization
order. `CallsAt` covers every reachable call. It connects each
operand in the caller's memory to the value in the corresponding
parameter after the entire list has been initialized. `SafeDispatch`
also connects a successful public call to the exact list supplied
by its caller. Try [ticket prices](../../scaffolding/examples/proofs/README.md#price-tickets-for-a-group).

The [fixed callback proof](../temporal-opcode-research-journal.md#2026-12-20--keep-a-named-callback-live-across-recursive-calls)
covers local references to named functions with scalar inputs and a
scalar result. It checks the slot in its own frame, keeps the function
index unchanged as that frame moves, and connects the bytes read at
each reachable dispatch to the selected body and ordered signature.
Try [library fees](../../scaffolding/examples/proofs/README.md#calculate-library-fees-with-a-saved-function)
to keep a saved function live across a recursive call.

The [private parameter proof](../temporal-opcode-research-journal.md#2026-12-20--forward-a-private-callback-through-recursive-calls)
checks a helper with a leading function parameter and any number
of scalar parameters. It checks the body for every compatible
function in the table. A recursive call can forward a copy or pass a
different named function. Reads before and after that call recover
the original function from the caller's live slots. The checker
also handles a failure to fit the new frame before binding a parameter.
Try [museum admission](../../scaffolding/examples/proofs/README.md#pass-a-price-to-a-recursive-function)
to change which visitors get the member price.

The next check is to cover calls returning void in the same
reachability proof. They need a return path without a destination
slot and a way to distinguish reaching the end of a helper from
finishing the entry.

We still need checked correspondence for every admitted program and
build enforcement of the result. The proof assumes faithful extraction.
Generated machine code, general heap ownership and concurrent jobs
remain outside its scope.

### Direct void-call progress — focused check passed locally

The proof projection now wraps every reconstructed void procedure body in
an explicit `Flow.finish`, descending through parameter bindings before
adding the fallthrough. An explicit `return;` remains an early finish, and
the appended finish is unreachable on that branch. Scalar procedures use
`reconstructFunction` unchanged. All direct, saved-function and public-body
call sites use `reconstructForCall`, so a void call never allocates a scalar
destination slot. The `siteExpansion` theorem derives the non-void premise
from the recorded result tag before applying the existing scalar theorem.

`scaffolding/examples/stronghold_void.tower` exercises both a helper that
falls through and a helper with `return;`, followed by a caller print. The
native checker and Lean replay passed for both paths. The mutation replay
also passed, with Lean rejecting the altered derivation. Existing partial
output and exported-body controls remain unchanged. The focused checker
was built from the rebased source at `fc7af4f63` and the generated theorem
reported only Lean's declared `propext` and `Quot.sound` dependencies.
The CMake native and independent Lean tests still need to run on the
committed tree. This check proves the projected finite model, not native
ABI behavior, arbitrary heap ownership, concurrency, termination, or all
admitted programs.

### Nested branch and loop continuation

[`stronghold_void_nested.tower`](../../scaffolding/examples/stronghold_void_nested.tower)
extends this proof through an `if` inside two nested loops. One branch calls a
helper that may return explicitly before calling the printing helper. The
other calls the helper directly. The projected continuation keeps both loop
headers and the caller's locals live while the void activation runs, retires
its parameter scope on either fallthrough or explicit return, then resumes
the correct loop continuation without reserving a scalar result slot. Its
native checker and pinned Lean replay pass for 32-bit and 64-bit layouts, and
altered proof terms are rejected. The example is registered separately so a
regression in direct fallthrough or explicit return retains a distinct
diagnostic. This remains a finite evaluator check and does not cover ABI
behavior, generated code, arbitrary heap ownership, concurrency, termination,
or extraction faithfulness.

### Saved void dispatch inside nested loops

[`stronghold_void_saved_nested.tower`](../../scaffolding/examples/stronghold_void_saved_nested.tower)
keeps the direct-void result proof on the indirect-call path. A live
`function(void, i32)` slot is selected inside the inner loop while the outer
and inner headers remain suspended. The selected helper may fall through or
return explicitly. Its parameter is retired before the caller resumes, and no
scalar destination slot is reserved. The focused checker and Lean export
reject mutations that change the saved target or its recorded dispatch.

This is a separate witness for saved void calls, with the same finite typed
evaluator boundary as the direct and nested-branch examples. Native ABI
behavior, generated machine code, extraction faithfulness, arbitrary heap
ownership, concurrency and termination remain outside the theorem.

### Saved void dispatch through a nested conditional

[`stronghold_void_saved_branch_nested.tower`](../../scaffolding/examples/stronghold_void_saved_branch_nested.tower)
keeps a saved `function(void, i32)` callback live while an `if` selects the
indirect call on alternating inner-loop iterations and the direct `mark` call
on the others. The outer and inner loop headers, the conditional continuation
and the saved slot all remain live while `maybe` runs. The reconstructed void
activation selects the recorded callback body, allocates no scalar result
destination, retires its parameter on fallthrough or explicit return, and
restores the same branch and loop continuation.

The focused checker passed both target widths with mutation replay. An
independent CMake Lean audit compiled the exported theorem with no axioms and
replayed it with one and four workers, producing byte-identical output. The
native and Lean tests are registered separately from the unconditional saved
dispatch witness so a regression in branch selection, indirect target
reconstruction or loop continuation keeps its own diagnostic. This remains a
finite typed-evaluator check. Native ABI behavior, generated machine code,
extraction faithfulness, arbitrary heap ownership, concurrency and termination
remain outside the theorem.

### Identity-aware heap replay — focused check passed locally

[`stronghold_heap.tower`](../../scaffolding/examples/stronghold_heap.tower) is
an ordinary Foundation heap witness. The proof driver compiles it with the
same frontend used by the interpreter, runs `foundation_meaning` in checked
heap mode for both 32-bit and 64-bit pointer layouts, and requires the
production result, output bytes and independent `meaning_heap_replay` to
agree. The source deliberately contains allocation, initialization,
reallocation, indexed read and release. The current Stronghold profile
rejects the raw allocation operation with its ownership diagnostic, so this
is correspondence evidence for the executable safety model rather than an
admitted Stronghold program.

The exporter emits a finite Lean model with blocks carrying allocation
identity, address and liveness. It proves that retirement rejects an old
provenance token, replacement at the same address rejects the old identity,
and overlapping exclusive permissions are rejected while adjacent and shared
ranges remain valid. The native mutation changes only the replayed block
identity after the production run. `meaning_heap_replay` rejects it, and the
Lean export checks the changed result with a `fail_if_success` guard. The
focused native and Lean tests passed on both widths. Lean reports no axioms
for `heapSafety`.

This increment connects the executable heap predicate and its independent
replay to a kernel-checked finite model. It does not yet prove every heap
transition, aggregate or raw byte transfer, generated machine code, native
ABI, concurrent access or all programs accepted by `--profile stronghold`.

### Production heap certificate exported into Lean — focused check passed locally

The heap exporter now serializes the final `Meaning` certificate itself into
the generated Lean module. Every block's identity, address, capacity, logical
length and liveness is emitted from `meaning.blocks`, and every active borrow
is emitted from `meaning.borrows`. The memory length, initialized length and
last issued identity are also emitted from the executable model. Lean's
`heapCertificate` independently recomputes storage bounds, ordered extents,
live identity uniqueness, live-range disjointness, borrow containment and
exclusive-borrow disjointness over those literals. The theorem
`heapSafety : actualReplay = true` therefore reduces the actual post-run
certificate with `by decide`, rather than checking a separate hand-written
heap.

The focused native test and CMake Lean audit pass for both 32-bit and 64-bit
pointer layouts. The mutation run changes only the first exported block
identity after production execution. Lean reduces the same emitted certificate
to `false`, rejects the unchanged `true` claim under `fail_if_success`, and
accepts the negative theorem. Both normal and mutation `heapSafety` reports
contain no axioms. The CMake audit and replay output were checked on the exact
working tree before qualification.

The certificate remains a finite replay of the executable model. It does not
yet establish a general induction over every allocation, resize, release,
borrow or byte-transfer transition, and it still excludes generated-code and
native-ABI faithfulness, concurrency, termination and every program accepted
by `--profile stronghold`.

### Heap metadata transition replay — focused check passed locally

The checked heap meaning now records a separate metadata event for each
allocation, in-place identity renewal and release. The event contains only the
old and new identities, guest extent, capacity and logical length. The Lean
export defines `eventStep` and recursively replays those events from an empty
heap. Each step requires a valid predecessor, a fresh identity or the exact
live predecessor, and a valid post-state. `transitionReplay` compares the
replayed final state with the exact production certificate. A deliberately
replaced first event is rejected by `badTransition`.

Both normal and mutation exports compile in the pinned Lean 4.37 environment.
`heapSafety` and `heapTransition` each report no axioms. The registered native
heap and independent Lean heap tests pass. This is a kernel-checked finite
transition witness for the production trace, rather than a general theorem
about arbitrary event lists. In particular, the executable replay still does
not prove preservation for every possible allocation layout, byte transfer,
borrow lifetime or generated instruction, and it does not cover ABI behavior,
concurrency, termination or every Stronghold-admitted program.

### Heap transition preservation — focused check passed locally

The exporter now separates `publish` from the event cases and proves
`eventStepValid` for arbitrary `HeapState`, `HeapEvent` and returned state.
The theorem follows the actual option binds for allocation, renewal and
release, rejects the unknown event kind, and does not inspect the concrete
production literals. A second theorem, `replayValid`, inducts over an
arbitrary event list and carries a valid-state predicate through every
successful recursive replay. The pinned Lean 4.37 kernel accepts both proofs.
The two generic theorems report only Lean's standard `propext` dependency.

The native heap test, mutated export, current-tree exporter, independent Lean
compile and CMake audit all passed. The concrete `heapSafety` and
`heapTransition` theorems remain axiom-free. This closes preservation for the
metadata event relation as defined by this finite model, while its premises
still describe only allocation identity, extents, logical length and borrow
metadata. It does not establish the premises from arbitrary Foundation
instructions, raw-byte behavior, extraction or ABI faithfulness, generated
machine code, concurrency, termination, or every program admitted by
`--profile stronghold`.

### Heap event provenance — focused check passed locally

The executable heap meaning now records `previous_last` with every allocation,
identity renewal and release event. The event writer validates that the
post-operation extent table contains the new identity and requested extent,
that release retired the named identity, and that the predecessor counter is
the value held immediately before the operation. The independent replay pass
reconstructs the identity-counter chain from the recorded events and requires
it to end at `last_identity` before checking extents and permissions.

The Lean export carries this predecessor field into `HeapEvent`, and its
transition guards require `previousLast = state.last` for all three event
kinds. The focused heap exporter passed for both target widths, its mutated
path rejected a changed predecessor event before the final certificate was
considered, and the pinned Lean 4.37 compile still reports no axioms for the
concrete heap theorems. This binds one class of transition premises to the
executable allocator and renewal paths. It remains a finite witness for the
checked heap model. It does not yet prove byte-copy semantics, typed extraction
or ABI faithfulness, generated code, concurrency, termination or every program
admitted by `--profile stronghold`.

### Heap relocation copy provenance — focused check passed locally

The executable checked-heap meaning now records a separate witness for each
relocating resize. The witness names the live source identity, the fresh
destination identity, the identity counter immediately before allocation, both
guest addresses and capacities, and the copied byte count. It is recorded only
after the allocator has published both extents and before the raw byte and
initialization arrays are copied. Independent replay reconstructs the source
lifetime from the event prefix, requires the destination allocation to be the
immediately fresh identity at the recorded address and capacity, and checks
that the copied range fits both capacities and the executable memory extent.
The final block table alone cannot satisfy this check after the source is
retired.

The Lean exporter emits `HeapCopy` values from the executable witness list and
extends `actualReplay` with an independent `copiesValid` scan. The focused
normal and mutation runs pass for 32-bit and 64-bit pointer layouts. The native
mutation changes the recorded count and rejects it before restoring the witness,
while the exported Lean mutation changes the same count and proves `badCopy =
false`. The concrete `heapSafety` and `heapTransition` theorems remain axiom-free
under pinned Lean 4.37. This connects the relocation copy operation to source
and destination provenance and capacity premises.

The witness still records metadata rather than byte values. It does not yet
prove that every copied byte and initialization bit equals the source, nor does
it cover arbitrary raw `copy` instructions, typed extraction, ABI faithfulness,
generated code, concurrency, termination or every program admitted by
`--profile stronghold`.

### Heap relocation byte and initialization replay — focused check passed locally

The checked meaning now records one `MeaningHeapCopyByte` row for every byte in
the relocating resize witness. Each row carries the copy index, offset, source
and destination identities and addresses, the source and destination byte, and
both initialization marks. The rows are captured immediately after the
production byte and initialization arrays are copied while both lifetimes are
still live. Independent executable replay requires complete offsets and exact
equality of the values and initialization marks. The Lean exporter emits the
same rows and checks the relation with `copyByteScan`, including rejection of
unknown rows and a destination-byte mutation.

The focused normal and mutation runs pass for 32-bit and 64-bit layouts. The
normal `heapSafety` theorem and the generic transition theorems report no
axioms under pinned Lean 4.37. The transition replay was corrected to merge
adjacent retired extents, matching the executable allocator's release behavior.
This closes byte-value and initialization-bit equality for the recorded
relocating resize witness. It remains a finite trace check. It does not cover
arbitrary raw `copy` instructions, typed extraction, byte-level induction for
all allocations, ABI faithfulness, generated code, concurrency, termination or
every program admitted by `--profile stronghold`.

The first commit-hook retry on this staged tree reached the comparison stage
after core, proof, sanitizer, packaging, bootstrap, differential and linker
checks, with 223 browser passes, before the 900-second local budget expired.
It produced no receipt or commit. The exact staged tree was retained for a
warmed-cache retry.

After rebasing onto `b26bcec88`, the warmed-cache retry reached the same
comparison-stage boundary and expired at 900 seconds. Core, proof, sanitizer,
packaging, bootstrap, differential, linker and browser work had produced no
failure before the timeout. No receipt or commit was produced.

## 2026-12-20 19:30 UTC · Qualification worker tuning

The isolated browser release suite passed all 227 cases with eight workers in 7.8 minutes on the 30-CPU, 64-GiB executor. The release configuration now selects eight workers only when `TOWER_BUILD_JOBS` is at least 8, at least 16 CPUs are available, and the memory limit is at least 48 GiB. Smaller executors retain the prior six-worker or four-worker limits. This changes scheduling only and leaves the test inventory and assertions unchanged.

### Raw-byte admission boundary — focused check passed locally

The heap proof exporter now carries the same explicit admission boundary as
`stronghold_operation`. Its Lean model defines `rawBytesAdmitted` from the
Foundation operation tags and proves that `KBits`, `KCopy`, and `KFill` are
rejected. The executable heap audit constructs each of those operation nodes
for both 32-bit and 64-bit layouts and requires the exact Stronghold diagnostic
before it replays the ordinary Tower relocation witness. `actualReplay` includes
the same three rejection facts before checking heap extents, provenance, copied
bytes, and initialization bits.

The focused native and pinned Lean audits pass. `heapSafety` and
`heapTransition` remain axiom-free under Lean 4.37. This is an admission-policy
proof and a finite relocation trace certificate. It deliberately does not
admit or prove arbitrary raw byte transfers, typed extraction, all allocation
transitions by induction, ABI faithfulness, generated code, concurrency,
termination, or every program accepted by `--profile stronghold`.

### Heap copy row lemmas — focused check passed locally

The Lean heap exporter now includes generic kernel-checked lemmas for each
successful relocation byte scan. `copyByteScanBound` proves that a completed
scan never advances beyond the declared copied-byte count. `copyByteScanEqual`
proves from the scan result and matching copy index that each accepted row has
equal source and destination byte values and equal initialization marks. The
exported mutation adds a distinct initialization-mark corruption alongside the
existing value, count, predecessor, identity and transition mutations.

The native heap check and the pinned Lean heap audit pass for both target
pointer widths. The normal and mutation heap theorems remain axiom-free. This
is a generic proof about the emitted row relation, while the production
meaning still supplies a finite trace and the Stronghold profile still rejects
raw byte operations. It does not yet prove that every Foundation copy is
represented by a row, typed extraction, generated code, ABI faithfulness,
concurrency, termination or every program admitted by `--profile stronghold`.

### Heap relocation disjoint ranges — focused check passed locally

The executable heap meaning now rejects a copy whose source and destination
byte ranges overlap. The same condition is required by copy-list replay, and
the Lean export defines `copyDisjoint` with the two ordered-range cases. The
axiom-free theorem `copyDisjointOfCheck` connects a successful Boolean
decision to the corresponding disjunction in Lean. `copyBytesValid` requires
this predicate for every emitted copy, so the normal relocation certificate
checks the same condition as the executable meaning. The exported mutation
moves the first destination into its source range and is rejected alongside
the existing count, value, initialization, predecessor and identity
mutations.

The focused native `tower-proof-heap` test and pinned
`tower-proof-lean-heap` audit passed for both 32-bit and 64-bit layouts on
2026-12-21. The Lean audit continues to report no axioms for `heapSafety` and
`heapTransition`.

This is a disjointness condition for the recorded finite relocation trace. It
does not prove arbitrary copy implementations, typed extraction, byte-level
induction for all allocations, ABI faithfulness, generated code, concurrency,
termination or every program accepted by `--profile stronghold`.

### Typed heap scalar access witness — focused check passed locally

The checked heap meaning now records each typed scalar load and store with its
allocation identity, guest address, size, alignment, scalar type, pointer
width, representation mask, initialization transition, and event-prefix
position. The event metadata is updated at allocation, renewal and release so
the access witness retains the element type even after a later lifetime
change. The executable replay validates the access kind, width, alignment,
representation range, initialization state and extent reconstructed from the
event prefix.

The Lean exporter now carries element type metadata on every heap event and
checks each scalar witness against the byte rows emitted by the production
copy trace. Its recursive `scalarValueFrom` relation reconstructs the recorded
little-endian value at the access address. A value mutation therefore fails
the independent predicate even when the value remains within its scalar mask.
The exporter also carries the metadata through synthetic transition records
and compares it in final block equality.

The native `tower-proof-heap` test and pinned Lean 4.37
`tower-proof-lean-heap` audit pass on the current tree. The normal and mutation
exports pass for the 32-bit and 64-bit pointer layouts. `heapSafety` and
`heapTransition` remain axiom-free. This result is a finite typed-access
witness for the recorded heap trace. It does not establish a general theorem
for all scalar accesses, arbitrary Foundation instructions, typed extraction,
all allocation transitions, ABI faithfulness, generated code, concurrency,
termination or every program admitted by `--profile stronghold`.

### 2026-12-21 · Deriving typed heap reads from earlier writes

**Correction to the handoff.** The byte observations on `ecd72b797` recorded
each scalar access in Tower at both widths. Only width 4 reached Lean. The
registered mutation run exported an already damaged final block, and the
old positive predicate accepted both a trailing scalar byte and a load of 43
whose low byte had also been changed from 42. A two-element array with
both elements written, shrunk to one and then grown to eight, failed
native replay even when the only read was from the surviving first element.
The allocator copied the full capacity but preserved initialization only for
the surviving logical prefix. The discarded source flags were still set.

**Meaning and proof.** The checked heap now clears discarded initialization
flags on shrink. It retains the raw storage bytes. Replay reconstructs
first-fit placement, splitting and coalescing, and checks the complete final
extent table. Events carry the number of earlier scalar operations, and
scalar records carry the number of earlier events. A moving allocation names
its live source, consumes exactly one matching copy and its ordered byte rows,
and requires retirement of the source before any scalar access. Raw bytes
outside the initialized prefix must agree across the copy but have no
readable value. Ordinary Tower and the raw allocation admission diagnostic
are unchanged.

The Tower audit uses an identity table, ordered extents and a two-byte cell
per guest heap byte beyond the reserved stack. Lean computes a separate
functional memory from lifetime changes and stores. Neither reconstructs
a load from its own observation or from the final contents. The executable
predicates consume all rows in order. The new `auditSafe` theorem proves for
**any certificate accepted by the Lean audit** that interleaving preserves
both input sequences and every scalar action in that order has a live,
in-bounds allocation, checked layout, type, alignment and representation.
Every load equals the little-endian read of the preceding state and every
byte of that read is initialized. `eventStepValid` and `replayValid` prove
preservation of the extent predicate for successful metadata transitions.
`heapAccesses` applies the general result to the two exported histories.
All twelve audited theorems report no axioms. The Lean 4.37 kernel and the
independent Tower checker still have to implement their rules correctly.

**Scope.** This is a theorem about finite recorded histories. Extraction
from typed Foundation, completeness of instrumentation, correspondence of
the two executable predicates and the mapping of Foundation scalar tags
to sizes are still trusted. A coordinated change to the input program and
all its observations can describe another valid history. The final borrow
predicate does not establish permissions at every earlier step. This
ordinary Tower example is still rejected under `--profile stronghold`.
No new heap program has been admitted. Next bind the operations to the
typed program, including the first denied access, and model borrow creation,
use and release over time. Progress, race freedom, backend correspondence
and the full admission theorem remain open.

**Reproduction.** Build `tower-proof-check`, `tower-check-lean` and
`tower-execution-tests` with the checked-in Linux x64 bootstrap. Enable
`TOWER_LEAN_KERNEL` and point `TOWER_LEAN_EXECUTABLE` at Lean 4.37 with
`leanexport` beside it. Run `ctest -R '^tower-proof-(heap|lean-heap)$'
--output-on-failure` in that build and run
`tower-execution-tests /absolute/path/to/scaffolding stronghold-lifetimes`.
The registered tests passed locally in 1.84 and 6.28 seconds. At one and
four workers Tower accepted the same 755 declarations (31,207 records,
SHA-256 `2e5323fb2d1bcfb74f1b3d935a6331571307908ed920f59c7c509c33da1a0a52`).
The clean trace contains an overwrite, shrink, move, load, later overwrite
and reuse for a target-sized word. The revised audit checks the original
and independent alterations, including a paired read and byte change,
a paired copy value change, restored initialization marks, extra rows,
wrong layout and a shortened free extent. Both widths passed the native
graph comparison and rejected the discarded element after growth in place
and after relocation.

On an otherwise idle Xeon E5-2697A v4 Linux x86-64 host, RelWithDebInfo,
one frontend worker, three runs with `/usr/bin/time`, median wall seconds
for `tower-proof-check ROOT --heap SOURCE` went from 1.66 to 1.75 for
the original handoff source and 1.76 to 1.71 for the overwrite/renew/move
variant (two elements, overwrite element one with 42, grow to four then
sixteen, print it, overwrite with 57, free). The lifetime suite went from
1.36 to 1.54 seconds with three additional programs per width. The old
exporter emitted one layout and the new one emits two. These small
measurements include frontend work and do not establish application
performance or parity.

On tree `532a175296706a346599fd82434daa03528e4aa7` each of the twelve
exported theorems was also tested by replacing its elaborated NDJSON
`thm.value` with expression 0, leaving its type unchanged. Lean's
`leanchecker --from-export` and Tower at one and four workers rejected
all twelve at the expected declarations. Tower's reports matched.
The hook on `69c5465dd` passed all 111 native language tests and both
sanitizer lanes. I stopped it after 515.87 seconds when upstream advanced
to `9ddd69665`, before all browser cases and packaging finished. That
partial result provides no qualification receipt. The original log and
checkpoints are in `~/.cache/tower/stronghold-evidence/heap-ordered/local1*.log`.

**Local qualification and publication.** After incorporating upstream
`9ddd696652b783749c3f959272e30e639a05ed98`, the first full hook on
`28f8472307169082af88aded80ae6cf76db869f9` timed out at 900 seconds
with bootstrap and Wasm differential work unfinished. The slowest browser
cases in `local2-checkpoints.log` were the desktop shader, desktop comment
and mobile operation edits. Their setup distinguishes object sources and
platforms. I kept all cases and repeated the complete recipe with the
hook's verified build inputs on the same tree. The receipt reports
814.124 seconds. All 111 native language tests passed along with the
sanitizer lanes, bootstrap comparison, platform handoffs and deployment
checks. Node passed 555 with two skips. Playwright passed 227 with one
skip. The local site SHA-256 was
`dcce9a552bf979a73f18943459fee10f9868b63781f7d2dd9a94e0a643a82522`.
The separate `ctest -j2 -R '^tower-(proof|contract)-' --output-on-failure`
run passed 56/56 in 2191.43 seconds under concurrent build load. Its heap
source, export and both reports matched the focused run byte for byte.

Local commit `3b9de9af14453d07a6011dc8399554c95c0c7023` matched the
receipt and upstream base. The archive digest was checked again before
`git push origin main`. The checkout has a `disabled://read-only` push URL
and GitHub reports no push permission. The push stopped before transfer.
I kept the remote settings intact and verified a Git bundle at
`~/projects/stronghold-3b9de9af1.bundle` against that upstream base.
Jenkins #872 verified the base only. Remote qualification and publication
of these changes remain blocked pending writable repository access.
See `warm2.log`, `warm2-checkpoints.log`, `warm2.verified`,
`warm2-push.log` and `proof-tests.log` in the same evidence directory.

### 2026-12-21 · Checking heap instructions and the first denied load

**Why check the program.** The first store in the witness writes 41, later
overwritten by 42. Changing that store and its recorded low byte together
leaves a consistent history. The new `rejectedCode` control demonstrates
that the old history predicate accepts the change and that the program
check rejects it on both targets. A projection of the lowered root now
supplies the allocation sizes, typed frame slots, pointer operands,
indices, literal values and output operands independently of the history.
Every nonliteral operand must name an earlier declaration of the same
type in this root. Only then can the projection use its frame offset.
Calls and branches fail projection. The original `--heap` mode remains
available for history checks.

**Mechanized result.** For a successful `heapProgram` check, `programSafety`
derives an execution of the projected instructions producing the expected
numeric output, paired with a safe history for the same events and scalar
operations. The interpreter checks slot alignment, frame capacity and
disjointness, target-width arithmetic, scalar types and provenance. A
relocating resize consumes the allocation and retirement together. The
trace must be exhausted at the end. This projection has no borrow
instructions and requires an empty borrow table.

The [discard example](../../scaffolding/tests/proof_invalid/discarded_element.tower)
prints 42, tries to read the second element lost on shrink and would
later read outside the allocation. All three generated load declarations
had source offset zero. The prepare hook records the declaration entity
reached by the checked evaluator. The exporter finds its ordinal among
executable root instructions. On both layouts it was 18, counting from
zero. The proof reconstructs memory from the successful actions and
requires the first 18 instructions to consume exactly those actions.
`denialSafe` proves the prefix safe and identifies the next operation
as a load with the expected preceding output. `missingWitness` supplies
an absent byte within a live, aligned, type-matched range. `missingDenies`
excludes every successful load of that size at that address in the
reconstructed state. `firstMissingStops` excludes a normal return on
this evidence. The model reports undefined behavior in ordinary Tower.
These checks do not introduce a production runtime trap.

**Reproduction.** Use the Lean-enabled build above and run the same
two registered heap tests. Both invoke `tower-proof-check --mutations
ROOT --heap-program ROOT/examples/stronghold_heap.tower
ROOT/tests/proof_invalid/discarded_element.tower`. The native test
passed in 3.55 seconds and the kernel audit in 11.35. Lean reported no
axiom dependencies for all 23 queried theorems. `leanchecker --from-export
heap.ndjson` and Tower at one and four workers accepted the same 910
declarations in 45,276 records, SHA-256
`74cefd16baa20abc29bbcb1c278473610a2920896a9a124e45d69f1472c64683`.
All three replays rejected all 23 individual proof replacements at the
expected declaration using the method above. Controls change each of the
seven instruction kinds, the layout, frame capacity, output, failing
ordinal and load index, including both an initialized index and an
out-of-bounds index. Separate runs denied the wrong failure reason or
earlier output and accepted in-place regrowth as a second discard case.
History-only output for the regular example remained byte-identical.

On the idle host described above, three interleaved runs of
`tower-proof-check ROOT --heap SOURCE` and `--heap-program` on the same
positive example had median wall times of 1.72 and 1.74 seconds and
median peak RSS of 61,128 and 61,172 KiB. These measure frontend and
proof generation only. See `program/` under the evidence directory.

**Limits and next check.** The frontend, graph-to-instruction projection,
instrumentation and correspondence with the production meaning remain
trusted. The theorems concern finite straight-line scalar programs in
the exported model with successful allocations. The registered examples
remain outside the current Stronghold allocation policy. Extend the
replay to stale identities, other denied operations and time-varying
borrow permissions before broadening admission. General progress,
preservation and race freedom for every admitted program are still open.

### 2026-12-21 · Proving that a denied load stays invalid

**What the previous build established.** Local commit
`19b40765264cf2d20ce1751a634658dbb7fc0ac9` has tree
`88ad2639c839caa4686652b66a3689bef2452659` on the same fetched main
`9ddd696652b783749c3f959272e30e639a05ed98` as its parent `3b9de9af1`.
The tracked pre-commit hook ran the entire Linux x64 Jenkins recipe
including `internal.sh`. The first attempt was interrupted. The second
timed out at 900.60 seconds during bootstrap. The slowest browser cases
tested fresh shader objects and compiler edits on desktop and mobile.
They exercise distinct behavior. No test was removed. Retaining verified
inputs cut x86 differential testing from 378 to 29 seconds and WASI
from 310 to 34. The complete rerun passed in 784,486 ms, including the
111 native language tests, both sanitizers, bootstrap comparison (414 s),
Node (555 passed, two skipped), Playwright (612 s, 227 passed, one skipped),
packaging and verification of 280 assets. The archive SHA-256 was
`35154317f65d4235bff95cd892ba9132608f93afdffc70ba7d535e4096916683`.
Timings and partial results are in `program{1,2,3}-checkpoints.log`
under `~/.cache/tower/stronghold-evidence/heap-ordered/`.

I checked both commits, their trees, receipts, archives and the remote
base before `git push origin main`. Publication still failed. The
configured push destination is `disabled://read-only` and the repository
reports `permissions.push = false`. Both commits are preserved in
`~/projects/stronghold-19b407652.bundle` against the base above. No
remote Jenkins result or public deployment is claimed for them.

**Question.** Would recording more actions let replay report success
after a bad load? A proof that a finite list ran out of actions would
be too weak. The new
[extension proof](../../scaffolding/tests/proof_lean_heap_extension.tower)
rules out every accepted certificate with the same projected program,
frame limit, target width and preceding ordered actions, whatever
result it claims. The extension may be empty. Metadata outside the
action prefix may change.

* `stepMore` proves that appending actions preserves a successful step
  and leaves the same suffix appended to its result. This covers all
  seven instructions, including both forms of resize.
* `safeTail` inverts a safe history through the verified prefix. The
  remaining actions must be safe in the exact rebuilt memory.
* `faultBlocksMore` replays up to the first forbidden operand. The type
  of a successful load would force its size, and its identity and address
  must agree with the operand. `faultDenies` rules out such an access.
  `noSafeExtension` applies this to any proposed successful program
  certificate. It assumes neither the claimed output nor a particular
  first action of the extension.

**Executable witnesses.** The checked evaluator prints 42 before the
first invalid operation in each case. The projection identifies the
actual load by declaration, counting executable instructions from zero.
On both target widths the discarded byte case stops at 18.
[Reused address](../../scaffolding/tests/proof_invalid/reused_address.tower)
also stops at 18. The saved pointer carries identity 1. The replacement
has identity 2 at the same address 4194304 and contains the same i32
value 42. `reuseSafe` proves the recorded replacement read safe in
the rebuilt heap and the same read with only the identity changed
unsafe. [Outside element](../../scaffolding/tests/proof_invalid/outside_element.tower)
stops at 15. The block is live and typed, but the second word is past
its shortened length. Reserved capacity cannot justify that access.

**Evidence.** Follow the [heap replay instructions](../../scaffolding/examples/proofs/README.md#stronghold-heap-identity-replay).
With Lean 4.37.0 the registered native and Lean tests passed in 6.75
and 16.66 seconds while other proof checks ran. All 37 queried theorems
reported zero axioms. The registered `heap.ndjson` SHA-256 was
`b245c3e85f2f4c76cce697e56ab333bb33db9f830fefeb5420b417ffd23f4ac9`.
Lean's kernel and the Tower checker at one and four workers accepted
1,033 declarations in 67,248 records. Each rejected all 37 individual
proof substitutions at the intended declaration. The independent
scratch export had identical Lean source and reports. Its only record
differences were 87 occurrences of the module name. Both exports
underwent the full mutation check. `distinctReasons` rejects the 12
wrong diagnoses across three examples and two widths. The driver
independently rejected all six misplaced fixtures. The original
`--heap` output stayed byte-identical. Logs are under `stale2/` in the
evidence directory above.

**Limits.** These theorems concern the projected scalar instruction
language with successful allocation and no active borrows. They assume
faithful lowering, instrumentation and projection from typed Foundation.
They do not prove uniqueness of a history if its earlier actions change.
The invalid examples run only in the checked evaluator. Stronghold
continues to reject their raw allocation. The next check is to account
for permissions at each access, including revocation before storage is
reused. A proof for every admitted program and concurrent schedule
remains open under [the second acceptance check](stronghold-safety-goal.md#acceptance-order).

**Integration.** Main advanced to `26fbf65b577f346d67ceec5d7056db276206e6c6`
during the first qualification of the extension. That run timed out
at 900 seconds after 111 native and 227 browser passes. Its partial
timings are in `stale-check1-checkpoints.log`. The two locally
qualified commits remain on `stronghold-local-qualification-19b407652`.
For a single outgoing commit I reapplied their changes with the
extension to the new main. The only common file was the shared journal.
Both appended sections survived byte for byte. The new candidate must
qualify independently, including the complete browser suite.

### 2026-12-21 · Keeping borrowed ranges live

**Previous tree.** The run against `26fbf65b5` reached the time limit
during the bootstrap and target comparisons. I integrated the next
upstream change, preserving both additions to the shared journal.
Commit `342863768509a7e70b523e2ac61a839f71b3319f` has tree
`6c3c6c7696eaa01c8f2fd02517d5affed3459045` on main
`717f4d223cafc1936b1e7f5fc167235a39a4c214`. The tracked hook ran
`bash internal.sh` in an isolated Linux x64 checkout. The cold run
timed out after 900 s with 111 native passes and 227 browser passes.
The same tree with verified build inputs completed in 801,233 ms.
Platform handoffs went from 560 s to 7 s and x86 comparisons from
381 s to 29 s. The browser suite retained the distinct desktop
shader and comment edits and mobile operation edit. It passed 227
tests with one skip in 631 s. Bootstrap matched in 414 s, Node passed
555 with two skips, both sanitizers passed and 280 packaged assets
matched. The archive SHA-256 was
`7b632fb8ac975e85cc396b26698f037a62072304430dcc6904f23ccfd82ee056`.
See `integrate{1,2,3}-checkpoints.log` and `integrate3.verified` in
`~/.cache/tower/stronghold-evidence/heap-ordered/`.

After the base, archive and tree checks, `git push origin main` failed.
The push URL remains `disabled://read-only` and the GitHub repository
reports `permissions.push = false`. I verified the local Git bundle
`stronghold-342863768.bundle` against that parent. Jenkins 874 passed
for the parent. No Jenkins result or site release exists for this commit.

**What a programmer can prove.** [Stronghold local address](../../scaffolding/examples/stronghold_local_address.tower)
uses an indirect load and store in one call. The [replay instructions](../../scaffolding/examples/proofs/README.md#prove-a-local-read-and-write)
distinguish the profile check from the separate theorem for the projected
Foundation. Eight runs across ordinary Tower and Stronghold, both
interpreters and one or four workers printed 42. In the generated body
both addresses refer to slot 2. Changing the store through slot 3 to
target slot 1 while retaining the address made `checkAll` false,
independently on each width. A named local pointer whose address gets
copied during lowering still fails the profile. The current message
about ownership does not explain that restriction. No rule was relaxed.

**Permission replay.** [The exporter](../../scaffolding/tests/proof_lean_heap_permissions.tower)
uses the checked evaluator's borrow functions at declaration and print
boundaries in the existing scalar heap example. It records six changes
among thirteen actions. The exclusive borrow covers the second word
while the first is written. After relocation two shared borrows coexist
during the read. Ending one still blocks a write. Native probes check
the diagnostics for conflicting accesses and attempted retirement.
`--heap-permissions` adds these checks to the registered heap run while
`--heap-program` retains the original instruction audit.

In the exported model, `permissionProgramSafe` derives execution, typed
history and a permission derivation over the same ordered actions.
`eventKeeps` proves that first-fit placement, in-place renewal, freeing
and coalescing preserve every unrelated live block. `ActiveLive`
therefore holds at every step. Grants require a live range and shared
grants require initialized bytes. Overlapping accesses require two
readers. A return removes exactly one matching grant. A resize or
release must have no grants against the retiring identity. The final
state has no grants or unconsumed actions. The proof allows an older
grant to end while a disjoint newer one remains active.

`rejectedPermissions` rejects fourteen invalid schedules per width.
It also distinguishes three safe variants from the observed schedule
by checking the complete sequence, including order, extent and number
of grants. The initial sparse pattern match pulled in propositional
extensionality and classical choice. Using ordinary case splits for
the two comparisons removed both dependencies.

**Checks.** Follow [the heap instructions](../../scaffolding/examples/proofs/README.md#stronghold-heap-identity-replay)
and run `ctest --test-dir build/proofs --no-tests=error --output-on-failure
-R '^tower-proof-(heap|lean-heap|lean-export-stronghold_local_address)$'`.
The native heap, local address and heap proof tests passed in 60.01 s.
The address proof had 2,106 declarations. Its generated Lean was
byte-identical to the input of the two negative store tests. Heap
replay accepted 1,123 declarations in 85,124 lines. Lean 4.37.0
reported no axioms for any of the 51 audited heap declarations.
I replaced each exported theorem's value reference with 0 separately.
Both Tower worker counts rejected every replacement at the altered
declaration and Lean's export checker rejected the same 51. The final
rebuild reproduced the full heap export byte for byte. SHA-256 was
`d950ef9ab870f00f82a2177a93f9680f2585705debcd2a5ea45e6f463d7948c0`.
The logs are in `registered/` and `local-pointer/` under the evidence
directory above.

**Limits and next check.** This schedule is supplied by the test.
A safe empty schedule does not show that source-level aliases are absent.
The theorem assumes faithful lowering, projection and recording. It
covers scalar operations in a sequential model. The next step is to
derive the obligations from the projected uses themselves and prove
the checker cannot omit a live alias. Raw allocation remains outside
the profile. Safety and race freedom for all admitted programs, and
correspondence to generated machine code, remain open.

**Browser integration.** The first full run on tree
`f97c33206fa62b638b8fbced064e776db61c9fce` reached 900 s during
comparison and target checks. On both desktop and mobile the editor
completion test also matched the new project title “Stronghold local
address” in the project menu. I scoped the option lookup to the
completion popup and kept the checks for scope, members, types, mouse
and touch on the same editor page. All eight completion tests passed
in 31.3 s against the same packaged site with two workers. The slowest
browser cases in `permissions1-checkpoints.log` test distinct compiler
edits. The next full run reuses verified build inputs and keeps those
cases. No tests were removed.

**Separate experiment.** The uncommitted `uses/prototype.patch` in
the replay package derives the ordered scalar access requirements from
the projected execution. The check detects an omitted store even if a
later write replaces its value. Both target witnesses and the general
agreement theorem passed. The axiom audit covered 63 declarations.
Lean and both Tower worker counts rejected all 63 individual proof
substitutions. This focused experiment still depends on the supplied
borrow schedule and is outside the tree submitted for qualification.

### 2026-12-21 · Deriving scalar permissions from pointer copies

**What a programmer can check.** The [shared read example](../../scaffolding/examples/proofs/shared_heap.tower)
uses two pointer copies, three reads of the same element and a write to
the adjacent element. After the last read through the copy the original
pointer can write the first element again. There are no lifetime
annotations. [Run the example](../../scaffolding/examples/proofs/README.md#check-a-pointer-copy-without-annotations)
with `tower-proof-check RESOURCE_ROOT --infer-heap SOURCE` and check the
resulting `inferred_heap` theorem. This separate command is an experiment
on ordinary Tower. The production profile continues to reject raw heap
allocation. Acceptance check two remains open.

**Decision.** A well-formed heap history and a consistent set of grants
can miss which pointer supplied an access. The
[conflict example](../../scaffolding/tests/proof_invalid/loan_conflict.tower)
moves the copies before the first store. The original and variant have
the same ordered heap actions, output and explicit permission schedule.
At access 1 the variant writes a word promised to the forwarded
pointer at access 3. Keep the explicit grant checks for resize, release
and returning one of two shared borrows. Additionally derive a demand
for each scalar access directly from the projected instructions.

**Search and proof.** [Tower search](../../scaffolding/stronghold/heap_loans.tower)
walks backwards. At a copy it checks every later use through that
binding against preceding uses through other bindings since the copy.
Overlapping byte ranges of one allocation require two readers.
Propagating the remaining uses to the source preserves address,
identity, size and mode. A new allocation or resize discharges the
binding it produces. Resource failure or unsupported input cannot count
as a conflict. This simple search can repeat comparisons across copies.
It has no performance claim.

[Access reconstruction](../../scaffolding/tests/proof_lean_heap_accesses.tower)
ties ordered claims to instructions and the history, including writes
overwritten later. The [loan proof](../../scaffolding/tests/proof_lean_heap_loans.tower)
independently computes demands using frame offsets and resolved operands.
For arbitrary lists in this model, `inferSound` and `inferComplete` relate
that computation to the declarative `LoanRun` rules in both directions.
`checkedLoans` establishes execution, safe ordered heap actions, equality
of the claim lists and no unresolved pointer at entry. The claims are
unique for any derivation. On the two layouts `conflict32` and
`conflict64` prove that the variant still passes the explicit schedule
but has no such derivation. This conflict concerns the copy rule.
The variant's sequential execution reads initialized bytes.

**Corrections and checks.** Induction on access lists needed an explicit
monadic bind. Splitting Boolean conjunction with a library equivalence
used propositional extensionality. A direct proof avoided it. Lean's
generated matcher for a catch-all list case in `alteredClaims` used
propositional extensionality and classical choice. Explicit empty and
singleton cases removed both dependencies. The audit expectation was
unchanged.

The first version accepted an exported function while projecting only
top-level code. The driver now checks the entry, root items and indexed
functions, disallows public or foreign roots and validates both widths
from one source snapshot before emission. Mutation tests exercise both
declaration lists. Five positive CLI cases passed. Six negative cases
failed with empty standard output and the expected diagnostic, including
a 64-bit-only bounds error from indexing a five-element allocation with
`comptime(sizeof(usize))`. Three accepted proofs stayed byte-identical.
The three registered heap tests passed in 41.85 s with Lean 4.37.0.
The two modules reported 80 and 23 axiom-free queries. Lean replay and
the Tower checker at one and four workers accepted 104,569 and 72,604
records respectively, covering 1,243 and 1,004 declarations. Controls
cover one-byte overlaps, adjacent bytes, changed identity, simultaneous
reads, writes before or after the final use, and missing, repeated,
reordered or weakened claims. The ordered access prototype is integrated.

**Limits.** Both kernels check evidence about a finite straight-line
model. Faithful extraction from Foundation, reconstruction of target
layouts and correspondence to compiled execution remain assumptions.
The automatic rule covers scalar reads and writes. It does not construct
the explicit grant schedule across retirement, prove leak freedom,
handle arbitrary branches or calls, or establish concurrent safety.
The next obligation is to connect inferred uses to live allocation
permissions at every intervening action, especially resize and release.

**Integration.** The previous full local rerun on tree
`0e971ca1c41770f6020f0dde4e468b3baf15e241` against `717f4d223`
passed in 794,078 ms. The archive SHA-256 was
`9c4ae040c8e433fd5efc584b5255ad0ca54a10cd67dd455a37a5d47488c1fcc2`.
Local commit `728bb5d2d` remains in the verified bundle and a local
branch. The remote push URL is `disabled://read-only` and GitHub
reports no push permission. The normal push failed before publication.
There is no matching Jenkins result. Replaying earlier work on
`6158247b3` hit the 900 s local limit on tree
`449702d6f3b527d37030a81b01ac5aca4b6699d8` with 227 browser passes
and one skip. No receipt or replacement commit resulted. The slowest
cases tested a shader rebuild, a compiler comment edit and a mobile
operation edit. They exercise separate regressions. Keep all three and
reuse verified build inputs. The combined candidate incorporates
`144bc184a`. Full hook logs, tree/base pairs, test checkpoints and
replay records live under
`~/.cache/tower/stronghold-evidence/heap-ordered/derived/`
including `base615-checkpoints.log` and `tests6.log`.

**Full run before the lifetime extension.** The hook ran
`bash internal.sh` in its isolated Linux x64 checkout with 14 jobs,
LLVM 19 and Node 22.23.5 on `ff86bbdb4250194b604c382fb3c5e61e97d0db99`
against `144bc184a0601c6186791981d62ba12a01b6a337`. Both sanitizers
and all 111 language tests passed. Node had 555 passes and two skips.
Playwright had 227 passes and one skip in 657 s. Bootstrap comparison
was interrupted at the 900 s limit. No receipt or commit resulted.
See `loans1-checkpoints.log` under the directory above. The same three
browser cases led at 378, 288 and 186 s. They cover separate edits
and platforms. Keep every case and reuse only verified build inputs.
Lean and both Tower configurations independently rejected all 103
single-term changes for the two modules. Jenkins 876 passed on the
upstream base and does not cover this candidate.

**Keeping every future use live.** The stronger
[loan theorem](../../scaffolding/tests/proof_lean_heap_loans.tower)
now includes `LifetimeSafe`. At every action boundary, each outstanding
claim whose allocation identity has already been issued is contained in
a live block of that identity. No release, in-place resize or moving
resize can retire an identity needed by a later scalar access. This
quantifies over successful checked histories, without relying on the
explicit grants. It does not assert that all outstanding claims can be
exercised simultaneously. A later use may rely on a preceding write.

The proof follows a block backwards through first-fit placement,
coalescing, release and resize. Fresh identities are strictly above the
previous high-water mark. The reverse steps for release and renewal use
uniqueness of live identities to rule out the object being retired.
During relocation the ordinary history checker also requires immediate
release of the source. A theorem about `SafeHistory` alone would miss
that premise. `historyUses` therefore takes the actual `historyMatches`
check, including the event evidence. `checkedLoans` transfers this
result to the ordered claims generated for a program.

Both kernels accepted the separate prototype and rejected 22 single
proof substitutions. Its first integration omitted a helper from the
export because no proof term used it. The final scalar step uses
`issuedWhenUsed` directly. Both integrated exports now contain all
20 lifetime lemmas. Lean and Tower at one and four workers accepted
the two modules with 1,279 and 1,040 declarations. The next obligation
is to relate the reservation at each pointer copy to the corresponding
live range through its last use and to prove compatibility with
intervening operations. A compiler-wide theorem remains open.

### 2026-12-21 · Proving each step of a scalar heap replay

**Previous qualification and publication.** Tree
`9782a7bd458f4a162dc573205fb95aee38206295` on
`144bc184a0601c6186791981d62ba12a01b6a337` passed the isolated
`bash internal.sh` hook in 883,866 ms. The local site archive SHA-256
was `1f0e21f6280eabdcc5dd59159b80a0394a3d3e76e78be659f9fc9332a87207a4`.
Both sanitizers, bootstrap and all 111 native language tests passed.
Node had 555 passes and two skips. Playwright had 227 passes and one
skip. All 281 local deployment assets matched. I checked the source,
editor entry and asset digest for the local address example separately.
The hook met the local limit and missed the ten minute target. The
slowest browser cases still cover distinct compiler and editor changes.
See `loans2-checkpoints.log` under the evidence directory above.

Local commit `29a00a21c` is preserved on branch
`stronghold-local-qualification-29a00a21c` and in a verified bundle.
A normal push failed. The push URL remains `disabled://read-only` and
GitHub reports no push permission. There is no Jenkins build or public
deployment receipt for it. The site verification was local. After
`dc08e71d3` arrived upstream I kept both journal additions and
compared all other outgoing changes byte for byte before extending them.
The new tree must pass fresh qualification.

**Decision.** The prior result proved that a reservation stayed in a
live allocation and that copies excluded overlapping writers. It left
the connection to the slot at each instruction implicit. The
[frame proof](../../scaffolding/tests/proof_lean_heap_frames.tower)
now reconstructs that connection. No new hypothesis is requested from
the Tower search procedure. `verifiedHeap` takes the same successful
`checkInferred` decision as `checkedLoans` and includes the previous
theorem in its conclusion. Both `--heap-permissions` and `--infer-heap`
use this stronger result.

**What the proof establishes.**

* Follow each future scalar use backwards through pointer copies.
  Whenever a demand names a slot, that binding has the same nonzero
  identity as its claim. The claim has the element width of its source
  and starts an integral number of elements from the pointer. A copy
  combines offsets by adding element counts. A pending access through
  a copy reserves its bytes against conflicting intervening accesses.
  Unused stale pointers can remain in slots.
* In the forward direction, account for the actual pending actions
  consumed by each instruction, including both events of a moving
  resize. Issued identities, remaining claims and the earlier lifetime
  theorem give a live block for each bound demand at the new boundary.
* `HeapStep` uses the projected instruction evaluator and its consumed
  actions. It has no premise requiring the next state to be safe.
  `consumedUnique` identifies the new machine even when different
  derivations split the same action list. `heapPreservation` keeps
  storage aligned, nonoverlapping and inside the frame, and preserves
  the checked suffix, result and reservations. `heapProgress` supplies
  a next step or the recorded output with no pending action or retirement.
* `checkedPrefixes` applies at **every** reachable instruction boundary.
  `readySite` ties each load and store to the unique source slot, type,
  nonzero identity, index calculation, target address limit, scalar
  width and access mode. It ties stores to their literals. `AccessSafe`
  supplies the live block, bounds, alignment and initialized bytes of
  reads. The result quantifies over successful closed projections of
  all lengths. It uses a complete finite replay as input.

**Trust audit.** The first offset proof brought in `propext` through
a library distributivity lemma. An induction on the second index
removed that dependency. A catch-all for the nested instruction match
also introduced `propext` and `Classical.choice`. Enumerating the seven
cases removed both. The registered axiom audits check 90 queries for
the resize module and 33 each for the shared and offset examples.
The proof still trusts the kernel rules and an accurate projection of
expanded typed Foundation, including layout and constants. No guarantee
about native instructions follows from the replay alone.

**Reproduction.** See the [commands and three edits](../../scaffolding/examples/proofs/README.md#follow-a-pointer-into-an-array).
The new [array example](../../scaffolding/examples/proofs/offset_heap.tower)
performs two interior copies then reads through another copy. The
fourth element lies 12 or 24 bytes from the start depending on the
target. Lean 4.37 and Tower with one and four workers accepted 1,416
declarations for the heap example and 1,178 for each inferred program.
The four CTests passed in 55.88 s after integration. Logs and export
records are under
`~/.cache/tower/stronghold-evidence/heap-ordered/derived/frames/`.
Both ordinary interpreters at one and four workers printed 55 and 81.
The production profile rejected the allocation before printing in
all four cases. The proof driver separately rejected the conflicting
write, one-past-end read and uninitialized read, each with empty stdout.

The three registered Lean exports reproduced byte for byte with
`leanexport`. `leanchecker --from-export` and both Tower configurations
accepted the originals. For the heap and shared examples I replaced
one theorem value at a time with expression zero. I covered every
query, all 20 internal lifetime lemmas, and all 43 frame theorems
including those reached only transitively. The three checkers rejected
all 143 and 86 replacements respectively. The logs
`heap.mutations` and `inferred.mutations` give each theorem and record
number. The offset example separately exercises the same lemmas on
nonzero indices. Its export was replayed unchanged.

**What remains.** This is progress and preservation for a successful
finite scalar heap replay. It does not supply a successful certificate
from a production admission decision. The next step is to establish
the same guarantees up to a specified failure for rejected accesses,
including the actual preceding frame and action history. General
branches and calls, allocator ownership, concurrent execution and
the theorem for every admitted program remain open under
[acceptance check two](stronghold-safety-goal.md#acceptance-order).

### 2026-12-21 · Checking the first denied read and its preceding instructions

**Why the earlier result was insufficient.** A correct reason for
stopping at the last read can hide an earlier access conflict. In
[reused_address.tower](../../scaffolding/tests/proof_invalid/reused_address.tower),
move the projected copy of the new pointer ahead of the replacement
write. The allocation history, scalar accesses, printed 42 and final
expired read stay the same. The write now conflicts with a read
reserved through that copy. On both target widths
`earlierConflictRejected` proves that the old denial check succeeds
on the changed instructions and the new result check rejects them.

**Decision.** The [result exporter](../../scaffolding/tests/proof_lean_heap_results.tower)
uses the successful replay invariant on the instructions strictly
before the reported site. It also checks the first fault against the
entire projection. The forbidden read receives no permission. Both
checks use the same certificate, layout, action list and output.
No extra trace of intermediate states or trusted fault oracle is needed.

**Mechanized result.** Given those checks, `checkedStop` proves that
every reached state either takes another permitted instruction or has
arrived at the reported read. The number of completed instructions
plus the number still to execute before that read equals its index.
The proof constructs a path to that index. There the machine has
consumed exactly the earlier actions, has no pending retirement, and
has produced exactly the reported output. The source slot, scalar type,
allocation identity and element offset determine the checked address.
The destination would fit the frame. The source read is forbidden,
no machine step exists there and no safe extension of the action list
can make this execution succeed. `agrees` proves that for fixed
projected code, frame limit and certificate, any accepted result is
sound and unique. This includes whether it succeeded, the output and,
on a denial, the site and reason. It does not promise a certificate
for every program or compare results under different certificates.

**Reproduction.** Run the four [registered heap tests](../../scaffolding/examples/proofs/README.md#check-exactly-where-a-read-stops)
with Lean 4.37, `leanexport` and the Tower kernel. The tests passed
in 59.20 s on the updated base. The main export now has 187,322
records, 1,493 declarations and 123 queries without axioms. Lean
regenerated byte-identical records. Its default kernel and the Tower
checker with one and four workers accepted them. The two inferred
exports still match the previously replayed bytes. The direct
`--heap-permissions` command with one, two and three negative inputs
also passed 105, 112 and 116 axiom queries respectively. This checks
both layouts for success and, as inputs are added, uninitialized
bytes, a dead allocation identity and a read beyond the live extent.
The model produces 42 before each denial. See
`~/.cache/tower/stronghold-evidence/heap-ordered/derived/frames/result/`.

**Qualification and limits.** The preceding staged tree
`b545ba468aa2481908e7bdd1fdc76ac83f6c0ad9` on `dc08e71d3` reached
the 900 s hook limit during target checks. The 227 browser passes
and one skip in 655 s cannot qualify an incomplete run. Inspect
`frames1-checkpoints.log` one directory above the result logs. The
longest browser cases compare independent edits and compiler input
sets. Keep the fresh contexts and distinct desktop and mobile cases.
Reuse verified build inputs and run the full recipe again. No test
was removed. I integrated `2099b9e2d` and retained both journal
updates. Git still reports a disabled push URL and no push permission.

This check still assumes faithful projection of straight-line scalar
Foundation and the specified machine and environment. It proves
nothing about a backend, concurrent execution or recovery after a
denial. It adds no automatic permission to allocate under the
production profile. The next obligation is to connect the accepted
instructions and initial frame to these invariants directly from the
build decision, including branches, calls and checked exits.

### 2026-12-21 · Returning from a pointer-using function for every i32

**Question.** Can a programmer use a pointer without lifetime syntax
and prove that the function returns safely for every input? The
[queue example](../../scaffolding/examples/stronghold_local_address.tower)
now exports `count_pair`. Its sole parameter and result are `i32`.
Taking the address of a local twice gives a real indirect load and
store in each projection. The compiler checks the function under
`--profile stronghold`. A separate [proof](../../scaffolding/tests/proof_lean_pair.tower)
uses the same Stronghold walk and public declaration table as
`--all-roots`. The general `program_slots` theorem and the specialized
theorem share one projection and kernel run.

**What was proved.** `pairReturnsAndCleansUp` quantifies over all
32-bit argument patterns. It requires successful dispatch by the
actual name and signature on both target layouts. The first transition
binds the argument bits in live parameter slot zero. Every reachable
state has typed memory, resolved pointers, a checked history agreeing
with the store and a next step. The proof checks that the selected
body fits the available stack and follows the remaining instructions
by induction, preserving the same waiting caller. The model is
running after ten transitions and returns successfully on the
eleventh. It delivers an initialized, readable scalar of the declared
type. Cleanup clears the result slot and leaves no live slots. The
final history checks against the initially empty store. No timing
claim follows from the transition count.

The proof depends on the checked Foundation projection and the
specified calling environment. It places no additional trust in
an execution trace, the test input 40, or the shape of an arbitrary
caller. This particular proof pins the function body and slot numbers.
The theorem does not establish the arithmetic value returned, correctness
of the native ABI or backend, concurrent access, or the same properties
for every successful build. The language-wide acceptance check remains
open. Generalize the link from admitted operations to these proof
premises, keeping unsupported operations blocked in production.

**Reproduction and controls.** Use the [local address instructions](../../scaffolding/examples/proofs/README.md#prove-a-local-read-and-write)
and the four heap tests. The five registered tests passed in 94.87 s.
The integrated export has 681,279 records and 2,140 declarations.
Lean 4.37 reported no axioms for either queried theorem. The default
kernel and Tower with one and four workers accepted the export.
Rechecking the heap examples preserved their three exports byte for
byte. All 176 individual proof substitutions for the heap module and
86 for the inferred module failed in all three replays. Both ordinary
and fast profile interpreters with one and four jobs printed 42, or
10 for a starting count of 8. Removing the initial value failed before
output. The same four configurations still reject the array example's
raw allocation, which ordinary Tower runs. The measurements and replay
records are under `~/.cache/tower/stronghold-evidence/heap-ordered/derived/frames/result/`.

**Full recipe.** The preceding tree
`658cf4682376266dfce34278246d6f2a12be9758` on `2099b9e2d` reached
the 900 s local limit during target checks. See
`frames2-checkpoints.log` beside the result directory. All 111
native language tests and both sanitizer lanes passed. The browser
suite took 658 s with 227 passes and one skip. The two longest
compiler edits required different input sets. The platform packages
took 574 s. Retain independent browser contexts and verified
compiler inputs. No test was removed. The new assertions reuse the
local address test. This tree requires a fresh full run. The remote
remains read-only. Jenkins #878 covered upstream `2099b9e2d` only.

### 2026-12-21 · Reconstructing uses and retirements from declarations

**Acceptance check 2.** For `tower-proof-check --all-roots SOURCE`,
the observer now collects the binding of each initialized slot and
the projected instructions, owners and public declarations. It no
longer saves the separate list of use and retirement events. The
exporter reads each binding's type and position directly from the
semantic program. The same routine prints slot metadata for the full
observer controls. This changes the proof input. The compiler's
admission policy and the ordinary Tower grammar are unchanged.

**Mechanized.** [The reconstruction](../../scaffolding/tests/proof_lean_layout.tower)
follows the program image in inspection order. A parameter or
declaration consumes a slot. A use finds the current live binding.
Scope exit must pop the expected binding. Both arms are checked and a
visited function is remembered before descending into its body.
The final stack and unconsumed declarations must both be empty.
These are static visits, distinct from the execution paths in the
semantics.

`Recover.recoverAll` proves that reconstruction reproduces any list
passing both the instruction walk and live-slot replay, given its
initializations in order. Its induction records the exact remaining
input, seen functions, live stack and output prefix for each
instruction. `Recover.exactly` proves that `checkLayout` returns a
particular list if and only if its initializations agree with the
layout and the original `checkAll` succeeds on it. This retains the
entry, table, target width, public declarations and checking budget.
`program_layout` provides `CoversProgram` and uniqueness for each
target. `program_slots` retains the original statement. An empty
default used to name the reconstructed list cannot witness a failed
check. The theorem requires successful `checkLayout` even for the
empty program.

The initial version made every reference to the reconstructed slots
reduce the whole decision via `Option.get`. I stopped that experiment
after 136 seconds at about 7.6 GB resident. Naming the list by
reconstruction alone and rewriting to the proved layout in the
counter proof avoided that dependency. The resulting proof elaborated
in 42.06 s with peak RSS 1,678,364 KiB while a build was running.
These diagnostics are unsuitable for benchmarking.

**Controls.** The queue example separately records the unabridged
compiler walk. `pairVisits` proves equality with the reconstructed
29 visits from nine declarations on each width. It also checks
eleven invalid changes per width, including missing, extra, reordered
or wrong-width slots, wrong pointer identities and offsets, wrong
types, absent exports and a zero checking budget. Both original
theorems remain required. The [walkthrough](../../scaffolding/examples/proofs/README.md#replay-a-program-from-its-declarations)
uses the general driver on a recursive example with a copied callback.

A separate experiment on `935b99660` tested the complete observer
before changing the exporter. The standalone `Visits` and `Recover`
proofs checked uniqueness and reconstruction for the same image
and declarations. The checker rejected 49 individual theorem
replacements in Lean and in Tower with one and four workers. A
replacement with an unbound universe was excluded. The final cases
used existing sort expressions and required a type mismatch at the
chosen theorem. Regeneration matched nine proof streams exactly.
Comparing the general exporter against those inputs matched the
declaration lists for the counter, admission, box office, fees,
parcel, rides, seats and tickets. For each width their 650 visits
use 204 declarations. The auxiliary archive has SHA-256
`4977e4a373e5e33a8290a6be51c5b09ccac3d68464bad04784e2dbeacedeb98f`.

**Trust boundary.** The input image and declarations are still
supplied by the compiler. Agreement between the modeled decision
and every successful production build remains unproved. The model
keeps its existing inspection depth of 256 and the example check
budget of 1024. Broader heap operations, arbitrary concurrent callers
and backend code generation remain outside this result. Next connect
projection of each admitted instruction to the typed Foundation
actually consumed by the build, including its operand identities.

**Qualification history.** Local commit `935b99660` on
`e507b5e34` passed the complete hook on tree `d40022172` in
790.262 s after a 900 s timeout. The separate configured proof
suite passed 53/53 in 1502.71 s with Lean 4.37.0, kernel replay
and the 238 Arena inputs. Mathlib was not selected. The normal Git
push failed with exit 128. This checkout has a disabled push URL
and the repository API returned false for push access. The commit
and verified bundle remain available locally.

After fetching `dd13d4307`, replaying the earlier change as
tree `e2224d0f6` reached the local 900 s limit during bootstrap.
The retained-execution and mobile graphics cases took 57.7 and
52.8 s and cover different state changes. Keep both. All 111
native tests and both sanitizer lanes passed. Node had 555 passes
and two skips. Playwright took 660 s with 227 passes and one skip.
The x86 differential stage and platform packages took 378 and
565 s. Stages overlap. The retry can use verified compiler inputs
under the existing unchanged hook. No test was removed.

The revised counter test passed in 39.73 s on the reconciled
checkout. All three axiom queries were clear. Lean and Tower at
one and four workers accepted its 2,228 declarations and the
museum example's 2,182. The museum used the ordinary proof command,
without the example-specific harness. Reproduce with the [counter
and museum commands](../../scaffolding/examples/proofs/README.md#prove-a-local-read-and-write).
Log directory on this machine is
`~/.cache/tower/stronghold-evidence/heap-ordered/derived/frames/`.
See `frames3-checkpoints.log` through `frames5-checkpoints.log`,
`frames4-proof-suite.log` and `compact/counter.log`. This revised
tree requires fresh full qualification. Remote verification and
publication remain blocked by read-only Git.

The first combined candidate `2120f975b` became stale when
`bce94d2d9` advanced the upstream compiler's record layout rules.
I stopped the superseded run at 366.77 seconds, kept the staged
patch and verified all build processes exited. See
`frames6-checkpoints.log` in the same directory. The slowest
recorded graphics checks exercised separate rendering and edit
behaviors. Retain them, sharing fixture setup where possible.

After the fast-forward the entire non-journal patch matched
byte for byte. Rebuilding the proof driver took 26.47 seconds.
The new compiler regenerated the exact same counter and museum
proof sources. Replaying the registered counter export with
28 separate substitutions, including every reconstruction
theorem it exports, failed at the named theorem in Lean and
at the exact record in Tower with one and four workers.
Each substitution used expression 41 of that export. Check
`compact/control/alterations.tsv` for the record identifiers.
All three replays reported a declaration type mismatch.
The combined tree needs a complete hook run on this new base.

**Verification on the next upstream revision.** On tree
`e4fc6cdbd` over `bce94d2d9`, the 900 s limit stopped bootstrap
and target checks. The 111 native language tests, both sanitizer
lanes, 555 Node tests and 227 browser tests passed. Node skipped
two and the browser suite skipped one. The full retry used the
verified inputs for that same tree. This cut the platform handoffs
from 564 to 7 s and x86 differential from 384 to 32 s. I stopped
that retry at 239.91 s because main advanced to `8ab3cff33`. See
`frames7-checkpoints.log` and `frames8-checkpoints.log`. Neither
run qualifies. Preserve the retained editor revision and mobile
project-switch checks, which exercise different state transitions.

Both examples matched in 16 interpreter runs across Tower and
Stronghold, one and four workers and the x86-64 and Wasm32
descriptions. The counter printed 42. The museum printed 24 and 6.
An omitted initializer and a copied local address followed by
reassignment failed before output for both source and emitted
Foundation with one and four workers. The ownership diagnostic
on the second source points at the opening brace. In Foundation
it identifies the copy preceding reassignment. Improve that source
location and explain the restriction on copies. These are tests.
They do not extend the quantified result to general pointers.

The upstream change affects the native serial executor, a preview
test and documentation. After merging both journal entries, the
entire Stronghold implementation patch still matched. The proof
build had no targets to rebuild. Both programs regenerated
byte-identical proof sources. The optional proof run started on
`e4fc6cdbd` and continues on unchanged proof inputs. Its log is
`layout-proof-suite.log`. The current base needs its own full
qualification. Read-only Git still prevents publishing to main.

### 2026-12-21 · Checking the saved Foundation program

**Decision.** Give the production profile the source, save Foundation
and check the saved file in its own right. Compare the observation
and the projected instructions. Never assume the two frame layouts
are byte-identical. For the queue counter, the explicit temporary in
the saved file exchanges offsets with the user variable on both
targets. The variable still has identity 2 and both pointers still
refer to it. Its offset changes from 4 to 8. The original negative
control tried to corrupt this address with the literal 8. That is a
no-op on the reloaded layout. I stopped that Lean run at 180 s with
10,594,580 KiB resident. It gave no verdict.

[The corrected control](../../scaffolding/tests/proof_lean_pair.tower)
chooses the preceding scalar slot. It first tries the neighbor's
identity and address, then the intended identity with the neighbor's
address. This keeps both the wrong-object and wrong-address cases
valid across the two layouts. All eleven changes on each target are
still required to fail. Ordinary profile behavior is unchanged.

**Proved for the projections.** Lean's axiom queries reported no
dependencies. Lean replay and the Tower kernel with one and four
workers checked the counter from each input form, including
`pairVisits` and the return and cleanup statement for all i32 bits.
Each export has 696,123 records and 2,228 declarations. The museum
proof also passed on both input forms. Source has 668,922 records
and saved Foundation has 668,927, each with 2,182 declarations.
These results establish the respective model statements separately.
No general source-to-Foundation equivalence or production admission
theorem follows.

**Tested.** For each example the x86-64 single-worker Foundation
output matched the Wasm32 emission with one and four workers. The
eight checked interpreter runs on the saved programs agreed with
the source runs. See the [reproduction steps](../../scaffolding/examples/proofs/README.md#prove-a-local-read-and-write).
The example-specific proof replayed from saved Foundation uses
the same proof generator as the source test. Keep each module in a
separate output directory.

The trial driver rejected each of 28 individual substitutions on the
updated source export in Lean and Tower with one and four workers.
Each failed at the intended declaration. See `compact/round/fresh/controls`
in the evidence directory above. The registered suite had already
replayed the previous counter. Rebuild and repeat that specific test
with this correction. No other proof input changed.

On `8ab3cff33`, tree `9ff5d6224` hit 900 s in bootstrap comparison.
Core checks passed in 810 s with 111 native language tests. The Node
suite had 555 passes and two skips. Playwright finished in 690 s
with 227 passes and one skip. The two slowest cases took 59.4 s
and 54.3 s and exercise retained editor revisions and changing
graphics projects. Keep both and check for redundant setup. See
`frames9-checkpoints.log`. No stage was removed. Requalify the
updated test with the full recipe and verified inputs. Publication
is still blocked by repository push permissions.

**Follow-up on that base.** The corrected counter passed the
registered replay. The complete pre-commit recipe then passed in
890.953 s for tree `3c93bdc86491931e1501e7e2f36e4073e7167d71`
on `8ab3cff33`. All 111 native language tests passed. Node passed
555 and skipped two. Playwright passed 227 and skipped one. The
verified site archive SHA-256 was
`0c0af46ed2cad7adb1a60bd59d178c22e9e6966913bbe83b4a4247aba13b9cca`.
The additional proof suite passed 53 of 53 on the clean local commit
`f992d8584` in 1,489.00 s, outside the mandatory recipe. The normal
push failed with status 128. The checkout has a disabled push URL
and GitHub reports no push permission. There is no Jenkins or public
receipt for this commit. Keep the verified bundle and the local
branch `stronghold-local-qualification-f992d8584`. After fetching
`0efb65032` I retained both additions to the temporal journal and
verified the rest of the previous patch byte for byte before editing.

### 2026-12-21 · Deriving the declaring frame and saved target

**Decision.** Remove the owner table and precomputed target fields
from the ordinary `--all-roots` proof input. The
[exporter](../../scaffolding/tests/proof_lean_slots.tower) supplies
numbered types, pointer widths, offsets, sizes and alignments in
initialization order. [Projected code](../../scaffolding/tests/proof_lean_image.tower)
supplies parameter lists, frame sizes, function indices, bodies and
entry. Keep the separately measured full event list only for the
counter comparison on this path. The other specialized fixtures
still have their independent observation and mutation tests.

**Mechanized.** [Binding recovery](../../scaffolding/tests/proof_lean_bindings.tower)
collects the parameter and declaration sites in each definition
once, including both arms, loop bodies and the argument expressions
of calls. Resolving a call does not duplicate its callee's sites.
Each measured row must have the next ordinal and exactly one site.
The site supplies the containing frame and its size. An address
requires a prior scalar of the matching type and width in that frame
or at the root. Its ordinal and offset come from the same row. A
named function gets its checked code word. A private callback
parameter and its immutable copies keep their target open until the
invocation. A copy must name an earlier dynamic callback in the
same frame. Earlier membership alone does not establish liveness.
The reconstructed visits and existing whole-program check still
enforce scope, liveness, layout, signatures, calls and cleanup.

`Recover.deriveExactly` proves both directions between the executable
reconstruction and the inductive rule. The reverse direction uses
consecutive ordinals to prove lookup for any member of the preceding
rows. `Recover.uniqueRows` then rules out any second solution.
`Recover.sourceExactly` characterizes successful checking by existence
of those rows, agreement with the initializations and acceptance of
the full list by `checkAll`. A failed derivation cannot use the empty
default used to name the rows in a theorem. `program_bindings` combines
this uniqueness with the prior uniqueness of visits and safety of
entry and export dispatch on both widths. The statement concerns
this projection and its executable semantics.

**Controls.** The [counter regression](../../scaffolding/tests/proof_lean_pair.tower)
retains all eleven earlier changes per width. Changing the address to
a neighboring live integer passes binding recovery, then the store
fails the full check because it still names the original count.
Other cases exercise wrong types, missing, duplicate and reordered
rows, a self reference, a forward reference, moving an address
declaration to a different frame of equal size and an empty program
with and without a stray row. Callback cases distinguish a named
function from a parameter copy and reject a fixed source, another
frame, a self reference and the reserved function index zero.
Lean's sparse pattern compilation brought in `propext` and
`Classical.choice` in the first version of the two control functions.
Compiling their matches with the same explicit cases as the model
removed both dependencies. No axiom allowance changed.

**Replay.** Follow the [reproduction steps](../../scaffolding/examples/proofs/README.md#replay-a-program-from-its-declarations).
The registered counter test passed in 40.96 s. Lean 4.37.0 reported
no axioms for the exported safety, visit comparison and return
theorems. Lean replay and Tower with one and four workers checked
709,565 records and 2,339 declarations for the counter, and 681,381
records and 2,283 declarations for the museum, for both source and
saved Foundation. Equal counts do not imply equal layout. The
counter's slot 2 still moves from offset 4 to 8 on reloading. Eight
checked interpreter runs on the saved programs matched the earlier
output across both target descriptions and both worker counts.
These interpreter runs used the last qualified compiler. Evidence
is in `~/.cache/tower/stronghold-evidence/heap-ordered/derived/frames/identity`.

**Altered evidence.** For each of 41 theorems in the registered
counter export, independently replace just the proof reference with
expression 41 (a sort). The original 28 cases, the twelve binding
lemmas and `program_bindings` all failed with declaration type
mismatch in Lean and at the specified record in Tower with one
and four workers. The latter two diagnostics matched byte for byte.
See `controls/alterations.tsv` and `controls/reject` in that directory.

**Remaining assumptions.** The projection still supplies individual
operands and the expected target of each load, the physical layout,
function identities, types, root set, signatures and instruction
tree. Recovering the target of a declaration independently of a
load does not prove that this projection faithfully describes every
program that passes the production policy. The site lookup scans
the list per binding. It runs in separate proof replay and has no
runtime cost in the compiled example. General production admission,
heap and concurrency proofs and backend correctness remain open.
Next connect load operands to the original typed walk and its
live declarations. The combined tree needs fresh qualification.

### 2026-12-21 · Matching each static pointer use to a live declaration

**Question.** An ordinal less than the pointer's own can denote
a retired binding. Two frames can also have a scalar at the same
offset. What can we establish at every use in the walk from the
projected instructions?

**Proof.** [The binding export](../../scaffolding/tests/proof_lean_bindings.tower)
adds `StaticWalk.checkLinks` to the original whole-program checks.
It checks each initialized slot's size, target width, relative
alignment, bounds and type. A pointer must refer to a scalar already
on the live stack and belong to its frame or point to the root.
The ordinal, address, type and width must agree. No later push
changes the older references. Popping a slot recovers the proof for
the earlier stack. `walkOK` uses the existing scope replay as well,
so a use or retirement has to match the stack.

`At` reaches a suffix by consuming the actual events. At any use in
that suffix, `exactBinding` recovers the full slot by its ordinal in
the original list of initializations. Two matching targets have
the same ordinal. Lookup at that ordinal gives equality of all
fields. `allUses` therefore supplies a unique matching live target
for each pointer use, including the size and bounds of its referent.
`program_links` proves this for both reconstructed walks alongside
the existing `Verified` result. The safety export depends on it.
The proof is about the static walk, including both arms of each
conditional. Its offsets are frame relative. A runtime activation
still needs the separate dynamic memory and dispatch semantics.

**Independent controls.** The [counter export](../../scaffolding/tests/proof_lean_pair.tower)
keeps the original scope replay true in twelve cases per width.
Same-frame and root targets pass. Ten changes fail, covering reuse
after retirement, equal offsets across frames, a changed or missing
owner, a changed or absent saved address, misalignment, storage past
the frame, a wrong width and a wrong type. No earlier control was
removed.

**Replay.** The [guide](../../scaffolding/examples/proofs/README.md#replay-a-program-from-its-declarations)
gives the commands. In a separate build of the integrated exporter,
Lean 4.37.0 reported no axiom dependencies for the safety theorem
or the counter's two additional theorems. Lean replay and the Tower
kernel with one and four workers checked 722,268 records and 2,410
declarations for the counter and 693,888 records and 2,350
declarations for the museum. The worker reports matched. Logs
are under `~/.cache/tower/stronghold-evidence/heap-ordered/derived/frames/identity/full`.
This leaves the compiler's operand projection and the connection
to every admitted Foundation program open. Next determine the
expected referent of a load directly from the live pointer and
prove agreement with the instruction used for execution.

### 2026-12-21 · Inferring load operands and proving their byte effects

**Problem.** The declaration proof removed the compiler's target
from pointer storage descriptions. The compiler still named a target
for every load. Can the kernel reconstruct those operands and relate
them to the actual reads and writes under the Foundation model?

**Previous qualification.** Local `bfd579e07`, tree `d393c08280ebcdfd2c9051e380d2f6700de81913`
on `0efb65032`, passed the full tracked commit hook in 893.940 s.
The previous timeout and this run are recorded under
`~/.cache/tower/stronghold-evidence/heap-ordered/derived/frames`
in `binding1-checkpoints.log` and `binding2-checkpoints.log`.
Both browser groups ran in full, with 227 passes and one skip.
All 281 packaged assets verified locally. The archive SHA-256 is
`7befc88baad9b6423ed3213d157b5086348b99164e4f658255a5d61e5e3e67c2`.
The independent counter replay rejected all 57 changed theorem
bodies in Lean and Tower at both worker counts.
`git push origin main` exited 128 with `remote-disabled`.
The configured push URL is disabled and the repository API reports
`permissions.push=false`. No Jenkins or public release is claimed.
The separate optional proof suite passed all 53 registered tests
in 1,533.35 s on the clean commit, including the pinned Arena
input. This configuration excludes Mathlib. The counter export
and both reports matched the isolated proof run byte for byte.
The local branch `stronghold-local-qualification-bfd579e07` and a
verified bundle keep that tree. Upstream then moved to `8c6174473`.
Reconcile both journal entries and rerun qualification on the new base.

**Decision.** In the [all-roots exporter](../../scaffolding/tests/proof_lean_image.tower),
a load now supplies only the pointer binding. In the counter,
`_load 4` reads through one pointer and `_load 3` names a store
destination. Both point to slot 2. The older independent image tests
retain their explicit load operands. No change to Tower's grammar,
runtime or code generation is needed.

[OperandTarget](../../scaffolding/tests/proof_lean_bindings.tower)
uses two passes over the projected instructions. A plain read stands
in for each unresolved load during declaration collection. The
ordered declarations determine the saved target ordinal. Missing
or invalid lookups produce an instruction that the collector always
rejects. The second pass reconstructs all bindings and visits from
the filled code. The layouts must agree. Only the second pass can
satisfy the whole-program decision. This prevents the first pass
from justifying a load with a different declaration table.

**Mechanized.** For any template and shapes satisfying `fits` and
`checkWalk`, `recover` proves that filling the template from the
checked initializations reproduces the exact modeled program. Every
static pointer use has one live referent. Each successful, checked
translation of a load and each ready indirect store uses that ordinal
after relocation. Appending a host result on public dispatch preserves
every lookup. [The exported safety proof](../../scaffolding/tests/proof_lean_layout.tower)
depends on `program_targets` for both widths.

For every reachable state of the entry and every successful export
launch, two cases give more detail about the next transition.

* `loadAt` covers a declaration initialized by a direct load. Its
  freshly reserved scalar receives the decoded target value and
  has the target's scalar type. Earlier live cells keep their values.
  `loadTraceOK` replays preparation, the pointer read, the target
  read and initialization in order.
* `storeAt` covers an indirect store. The destination pointer holds
  the relocated address before and after the write. The stored value
  equals evaluation of the source, and all other live values survive.
  `storeTraceOK` replays the pointer read, the source operand reads
  and the write in order.

The trace in each case is exactly the extension of the prior history.
Replaying it from the pre-step memory gives a legal, typed prefix and
the same resulting live slots, bytes, input values and initialization
flags. Flag equality is pointwise. No function extensionality axiom
is needed.

**Controls and replay.** Use the
[example commands](../../scaffolding/examples/proofs/README.md#replay-a-program-from-its-declarations).
The [counter controls](../../scaffolding/tests/proof_lean_pair.tower)
check both widths. They cover each pointer, a neighboring scalar of
the same type, a self-reference, an absent target, a missing lookup
at either use, a wrong binding number, a function and a nonpointer.
Lean 4.37.0 reported no axiom dependencies for `program_slots`,
`pairVisits` or `pairReturnsAndCleansUp`. Lean replay and the independent
Tower checker with one and four workers accepted 747,856 records
and 2,457 declarations for the counter and 719,500 records and
2,393 declarations for the museum. The CMake counter audit with
the isolated exporter took 43.97 s. Its source, records and both
reports matched the separate run byte for byte. The evidence directory
under the path above is `identity/infer/effects`.

After emitting both examples to Foundation, the standalone source
and reloaded Foundation had different layouts. On the counter the
32-bit target moved from offset 4 to 8. Both reloaded proofs passed
both kernels at the original record and declaration counts. The eight
interpreter checks on the saved programs combined x86-64 and Wasm32
with one and four jobs. The outputs were `42` and `24` followed by
`6`. These are measurements of particular inputs. In a separate
negative run we replaced each of 75 theorem bodies in turn with
expression 41. Lean and Tower at both worker counts rejected every
one at the altered declaration. The Tower reports matched.

**Boundary and next check.** The extra proofs cover the two stated
instruction forms in the model. They do not yet give the same
per-operation account for arbitrary nested expressions. The
projection still supplies the source pointer, other operands, code,
types, sizes, offsets and public signatures. Projection fidelity
and coverage of every profile admission remain open. The normal
profile build does not replay this proof. Next connect the modeled
accesses to the compiler's actual binding-use records for source
and reloaded Foundation, including nested operands. General heap
safety, concurrent execution and backend correctness do not follow
from this result.

### 2026-12-21 · Comparing pointer uses with the profile's decision

**Qualification.** The complete tracked recipe passed on
`6dbdc62f70b28c6624e85d49341c2247146da6fd` against `8c6174473`.
The hook returned failure after 881.90 s because main advanced
to `64f8eaa47` during final verification. There was no commit.
The previous directory's `targets1-checkpoints.log` contains the
timings. The slowest browser cases covered mobile graphics
transitions and desktop script edits. Keep both. Preserve verified
inputs on the next full run. The changes to the compiler's front
end required rebuilding the proof exporter and comparing the
projection again after combining both journal additions.

**Decision.** The [profile walk](../../scaffolding/stronghold/profile.tower)
already checks the binding selected by each use of a saved pointer.
The observer now receives the exact binding that passed the check.
In a [declaration-based export](../../scaffolding/tests/proof_lean_image.tower)
only pointer uses require additional comparison rows. Each row
contains a zero-based event position, pointer ordinal and target
ordinal. Positions count initialization, use and retirement events,
including those in nested expressions. No host addresses enter the
proof. Ordinary builds have no observer. The projection still omits
the target operand. Neither reconstruction nor the machine consults
the new report.

**Mechanized.** [AccessLog](../../scaffolding/tests/proof_lean_bindings.tower)
defines which reports describe a walk by induction. A pointer row
must name a live pointer and its unique live target in the slot
table. Both entries agree with the checked initialization ordinals
and the recovered load. A nonpointer use consumes no row.
`sound` and `complete` prove equivalence between the executable
comparison and these rules given a scoped walk with `EveryUse`.
`unique` proves that there can only be one valid report for a given
walk and layout. The proof of `program_accesses` depends on the
original whole-program result and the two independent comparisons.
`program_slots` in turn depends on it. The proof covers the reported
data. It still trusts the compiler and serializer to expose the
actual program and the checks made on it.

**Controls.** In each width the counter reports `(9,4,2)` then
`(14,3,2)`. Two different pointers access the same count. The
[controls](../../scaffolding/tests/proof_lean_pair.tower) reject
swapping them even if both still name the same target. They also
reject a dropped report, either individual omission, a reversal,
an extra row, a changed position at either site and a neighboring
target at either site. The museum has no pointer uses.

**Replay.** The [guide](../../scaffolding/examples/proofs/README.md#replay-a-program-from-its-declarations)
includes the comparison. Lean 4.37.0 reported no axiom dependencies
for the three counter theorems or the museum's `program_slots`.
Lean and the Tower checker at one and four workers accepted 759,229
records and 2,489 declarations for the counter and 730,730 records
and 2,421 declarations for the museum. Reloading the saved Foundation
preserved these counts. All eight interpreter outputs still matched.
The registered counter test on the updated base passed in 45.22 s.
Both source projections matched the isolated run. The registered
counter export and both worker reports also matched byte for byte.
Evidence is under the same directory in `identity/observer`.

All 82 individual theorem replacements failed with a type mismatch
at the expected name in Lean and the expected record in Tower.
The one-worker and four-worker reports matched.
This tests rejection by each checker on this export. It cannot
establish the safety of every build. The next check is agreement
on the typed access itself, including read and write roles and
the projected scalar type, across nested and imported code.

### 2026-12-21 · Checking the type and role of each reported pointer use

**Prior qualification and blocker.** On `64f8eaa47`, the first run on
tree `e14b4c6fa6b7444d4ed027bbbcd3659e26b652e4` reached all
227 browser passes and one skip but timed out during bootstrap and
Wasm. The unchanged retry completed the full tracked pre-commit hook
in 800.976 s (802.45 s command time). It retained verified build
inputs, including for the x86 differential stage, which took 32 s
after 367 s on the cold run. Both sanitizer lanes passed. There were
111 native language passes, 555 Node passes and two skips, and 227
Playwright passes and one skip. All 281 packaged assets matched.
The receipt for local `eda78c08b` and the site archive agree on
`c7314a60b709996d750dd6d2fc1c7dceb1d330cbcac29de2fd67c96c7383fdd2`.
Both Foundation files regenerated identically, with eight matching
runs under the release interpreter. Stage logs are in the previous
directory in `targets2-checkpoints.log` and `targets3-checkpoints.log`.

Correction to the earlier timing summaries. Sorting seconds alone
missed the tests timed in minutes. The desktop shader emitter test
took about 6.3 minutes. It shares the compiler project across its
checks of fresh links and retained inputs. Preserve its coverage
alongside the mobile and desktop first-edit checks. No test was
removed. Full sorted lists and the verified bundle are beside the
checkout in `stronghold-targets/qualify/*-tests.log` and
`stronghold-eda78c08b.bundle`. The configured push URL is disabled.
The repository API reports no push permission. `git push origin main`
exited 128. Jenkins 886 passed for the base only. Preserve the local
commit on `stronghold-local-qualification-eda78c08b`. Requalify the
combined tree on the current upstream base before publishing it.

**Question.** A pointer can select exactly the intended live slot,
yet a reported write might actually be a read. The former report
could not express this distinction or the type of the load node.

**Implementation.** The [walk](../../scaffolding/stronghold/profile.tower)
marks only the direct target child of an assignment. It supplies the
checked load node to the optional observer, which
[projects its scalar type](../../scaffolding/tests/proof_lean_image.tower).
No changes to type acceptance, admission or runtime instrumentation
are required. The [independent reconstruction](../../scaffolding/tests/proof_lean_layout.tower)
threads two outputs through the same visit. A store visits its value
as an expression and its direct target as a destination. Only loads
emit pointer operations. The reconstruction derives each operation
from the instruction, the live pointer slot and the inferred target.
It cannot consult the compiler's report.

**Mechanized.** [AccessLog](../../scaffolding/tests/proof_lean_bindings.tower)
projects every complete row into a numbered access and a typed
operation. `matchesExactly` proves the decision equivalent to the
numbered inductive rules and equality with the independently
generated operations for a scoped walk with checked uses.
`sameRows` proves two such matching lists determine one original
list. `locate` recovers the exact event and remaining suffix at each
position, the live stack, both typed slots, alignment, bounds, owner
relation, recovered load and uniqueness of the live target. The
suffix matters when the same pointer occurs twice. `program_accesses`
requires these facts and uniqueness for both target widths.
This statement concerns the static profile walk, including both
branches. It does not turn static visits into a trace of one call.
The dynamic load and store theorems still cover their specified
instruction forms. Compiler projection, faithful observation,
serialization and the model remain trusted. The general theorem
for every admitted program, heap and concurrency is still open.

**Evidence.** Use [the replay instructions](../../scaffolding/examples/proofs/README.md#compare-a-repeated-access-with-an-imported-call)
and the registered counter check. Lean 4.37.0 reported no axioms
for the selected claims. Lean's checker and Tower's checker with
one and four workers accepted the following exports. The general
exports here also named `program_layout`, `program_bindings`,
`program_links`, `program_targets`, `Recover.sourceExactly`,
`AccessLog.matchesExactly` and `AccessLog.sameRows`.

| Program | Export records | Checked declarations |
| --- | ---: | ---: |
| Counter with `count-pair` | 765,981 | 2,514 |
| [Repeated pointer](../../scaffolding/examples/proofs/stronghold_access/repeated.tower) | 736,453 | 2,446 |
| [Imported helper](../../scaffolding/examples/proofs/stronghold_access/imported.tower) | 736,726 | 2,446 |
| Museum without pointer uses | 737,432 | 2,446 |

The registered counter passed in 44.86 s with byte-identical
generated source, records and worker reports. The counter controls
change a role or a scalar tag in isolation on each row, in addition
to the previous position, slot and sequence controls. All 13
individual proof replacements failed at the expected declaration
in Lean and record in Tower. See `identity/observer/roles/replay`
under the earlier evidence directory. The first proof draft had a
name collision with `Access`. A later proof consumed the reference
premise when extracting the scalar equality. The final proof uses
`PointerUse` and discharges the equality in its own subgoal.

**Tested behavior.** In 16 interpreter runs the two new fixtures
matched expected output under both profiles, x86-64 and Wasm32
and one and four jobs. The imported helper runs once or twice,
with two static uses in its body. The Foundation example visits
the same pointer at 5, 10, 11 and 16. A separate 24-run comparison
exposed an important usability limit. Writing a named local pointer
in high-level syntax introduced copies during lowering. Stronghold
rejected the source and its saved Foundation before printing.
Ordinary Tower accepted them. Using one immutable pointer directly
in Foundation passed in both profiles. These are separate inputs.
Do not claim general pointer-copy support.

**Next.** Relate typed operations at runtime to the particular
instruction occurrence checked by the walk, including calls into
the same helper more than once. A shared slot number or address
alone cannot identify a dynamic invocation.

### 2026-12-21 · Connecting a checked pointer report to a running call

**Qualification.** The complete hook on tree
`2d671efeac316c2e8c3b6985a36ea5109fcd969c` against `64f8eaa47`
timed out at 900 s during bootstrap and Wasm comparison. All 227
browser passes and one skip had completed. Retaining verified inputs
on the unchanged retry reduced x86 differential testing from 373 s
to 31 s and platform packaging from 555 s to 7 s. No tests were
removed. The slowest browser checks took about 378 s, 288 s and
180 s. The first shares setup for shipped and retained shader reads.
The others cover desktop comment edits and mobile operation edits.
Keep those distinct behaviors when simplifying fixtures.

The retry passed locally in 796.253 s, including bootstrap in 425 s,
Playwright in 628 s and verification of 281 site assets. Its archive
SHA-256 was `714088795075accb675d17df90e5b19393fb91be25f81aa1f5309a7561b9b68a`.
Upstream moved to `99abe7072` during the run. The hook refused the
commit. Timings are in `typed1-checkpoints.log` and
`typed2-checkpoints.log` under the frames evidence directory.
Reconcile the journal additions and requalify the combined changes.
The Git push destination now matches the fetch URL. The repository
API still reports no write permission. Publication needs a successful
normal push, a matching Jenkins result and an independently verified
site receipt.

**What was missing.** The ordered walk includes both arms of a
branch. Counting entries in that walk cannot tell us how often a
helper runs. The previous load and store theorems gave typed byte
effects. Relating those effects to a particular report still required
the physical slot selected by the running frame.

**Mechanized.** [The generator](../../scaffolding/tests/proof_lean_bindings.tower)
retains the relocation equations for the live pointer and target of
a direct load into a fresh scalar and an indirect store. The
`RuntimeAccess.offset` lemma identifies the frame chosen by
`ownerFrame`. The resulting slot keeps its id, type, pointer depth
and target width. Its address is the frame base plus the reported
slot offset. Its limit lies inside the frame. Pointer and target can
have different owners. `hostExtends` proves that the result slot
added for an export cannot shadow any earlier declaration.

[The all-roots theorem](../../scaffolding/tests/proof_lean_layout.tower)
now passes through `program_addresses`. For a matching report row
and instruction, `RuntimeAccess.Along` proves that both slots are
live, that the pointer decodes to the relocated target address and
that the step has the previously proved memory effects. It applies
at every reachable state from the entry and from each successful
export launch on both layouts. This is a conditional correspondence.
Two rows with the same operands, scalar and role can satisfy its
premise. It does not show that every executed instruction has exactly
one matching static occurrence.

[The counter proof](../../scaffolding/tests/proof_lean_pair.tower)
discharges the matching premises for both specific instructions.
`PairAccess.follows` starts at the actual host call. It follows
four local declarations after entry, the load, the addition and the
store. Each local step keeps the current activation. Relocating
slot 2 in that same activation selects exactly one slot. The read
through slot 4 and the write through slot 3 therefore touch the
same live object. `bothReports` gets the typed positions 9 and 14
from the checked projections. `pairReturnsAndCleansUp` requires
these effects along with argument binding, typed delivery and cleanup
in 11 transitions, for every raw i32 input on each layout. This
result makes no claim about the numeric sum.

**Evidence.** Follow [the example instructions](../../scaffolding/examples/proofs/README.md#from-a-report-to-an-address).
Lean 4.37.0 reported no axioms for the audit roots. Lean's default
kernel and Tower at one and four workers replayed each export.
For the counter, export `program_slots pairVisits pairReturnsAndCleansUp`.
For the remaining programs, export `program_slots program_addresses
program_layout program_bindings program_links program_targets
program_accesses Recover.sourceExactly AccessLog.matchesExactly
AccessLog.sameRows AccessLog.locate` from the generated module.

| Input | Export records | Checked declarations |
| --- | ---: | ---: |
| Counter source | 784,607 | 2,535 |
| Counter saved as Foundation | 784,607 | 2,535 |
| Imported helper | 745,736 | 2,458 |
| Repeated pointer | 745,463 | 2,458 |
| Museum | 746,442 | 2,458 |

After saving Foundation, the 32-bit layout of target slot 2 changed
from offset 4 to 8. Both proofs passed. The source and saved exports
have different checksums. The general statement also applies to the
imported and repeated examples. The museum checks the case of an
empty pointer report. All 25 one-at-a-time proof substitutions in
the source counter failed in Lean at the named declaration and in
both Tower runs at the matching record. The checks use expression
41, a sort, in place of each proof. See `identity/observer/general/replay`
under the earlier evidence directory.

The compiler's projection and observer, serialization, model and
checking kernels remain trust boundaries. No backend correctness
or whole-language safety follows. The next obligation is to derive
occurrence identity from the executed control path for code with
repeated operations and nested calls, keeping distinct invocations
separate even if their stack addresses coincide.

### 2026-12-21 · Following repeated accesses and imported calls

**Preceding qualification.** After the base changed during the
successful run on `64f8eaa47`, the full hook reached the 900 s limit
on `99abe7072` (tree `456c86738`). Upstream had advanced. Merging
both journal additions preserved the rest of the patch. Tree
`fbd5ced63fa782ac58fd9eaf43e63a28c85ec6be` on `0e38ba6d9` reached
the same limit while comparisons were running. Neither timeout
qualified a commit. Inspect the slowest checkpoints in
`stronghold-runtime-access/qualify/typed{3,4,5}-tests.log` beside
the checkout and the matching `-checkpoints.log` files for stage
times. The slowest browser test shared setup for shipped and
retained shader reads. The desktop comment and mobile operation
edits have different coverage. No tests were dropped.

The unchanged retry of `bash internal.sh` through the tracked hook
passed in 786.945 s. Reusing verified inputs cut x86 differential
time from 376 to 29 s and Windows and Apple packaging from 560 to
7 s. Bootstrap comparison took 410 s and Playwright took 618 s in
overlapping stages. The 10 minute target remains open. There were
111 native and 14 driver passes, both sanitizer lanes, 555 Node
passes with two skips, 227 browser passes with one skip, and 281
matching local assets. The pre-push hook reverified the parent,
tree and local archive
`f5f3e08e89063ca1f43464057136edd839f0fbe3455cede8e9355779b3378028`.
The prior push restriction had cleared. A normal `git push origin main`
published `58e5cdaf6` and Jenkins 889 selected that commit. Queue
item 4238 entered 2 ms before pipeline start. Separate Jenkins
and publication evidence is in the same qualification directory.

**Problem.** A report row can identify the correct slots and
operation but leave open which of two identical reads took place.
A callee can also execute twice at the same stack address. The
solution must follow the instruction order inside each activation
and the caller's actual continuation between activations.

**Repeated operations.** The Tower generator
[proof_lean_ordered.tower](../../scaffolding/tests/proof_lean_ordered.tower)
adds an executable check on the body selected by exported name.
`routesSound` and `routesComplete` relate this check in both directions
to an inductive schedule for straight-line scalar copies, address
formation, addition by a literal, direct pointer loads and stores,
and a final scalar return. The operation and slot numbers consume
one row per access. The independent program check supplies the
scalar types and ordered positions. `orderedPositions` proves strict
increase from the walk. `execute` uses the actual evaluator step
at each row to recover its live slots and byte effects. `runChecked`
derives ordered access, argument binding, typed return and cleanup
for every supplied argument list under the executable layout,
program and route checks. The selected body consumes the entire
report in this rule.

`OrderedAccess.inOrder` instantiates this result for
[the repeated pointer](../../scaffolding/examples/proofs/stronghold_access/repeated.tower).
Every 32-bit argument pattern takes 11 transitions on both layouts.
The four accesses consume positions 5, 10, 11 and 16. The proof
rejects missing, duplicate, reordered and mistyped roles, mismatched
operands, a hidden load in an expression and a trailing instruction
after return. Swapping two reads that have the same operands still
fails the comparison of the numbered report.

**Imported calls.** In
[proof_lean_nested.tower](../../scaffolding/tests/proof_lean_nested.tower),
`invoke` selects the helper, saves a destination and a continuation,
binds its argument and runs the ordered proof in the new frame.
`blockRestores` accounts for clearing every local's initialization
bits, removing those slots, delivering the returned scalar to the
saved destination and retaining the other live values. `handsOn`
derives the second argument from the bytes of that first result.
Distinct destination declarations separate the two call sites.
`NestedAccess.teamRuns` proves that the modeled branch of
[count_team](../../scaffolding/examples/proofs/stronghold_access/imported.tower)
takes one or two such calls, delivers a typed result and leaves
no live slots for every i32 input on both layouts. Each call uses
the same two static positions 18 and 23. The projected helper
body comes from its definition. The caller's specific branch and
continuations are compared to the projection by the kernel.

**Replay.** The [example guide](../../scaffolding/examples/proofs/README.md#compare-a-repeated-access-with-an-imported-call)
includes the commands. The normal native tests change each pointer
operand and each of the three private call arguments separately,
check the location and diagnostic, restore the type and require
the original checker to accept again. Both layouts passed these
controls. Compiler admission and runtime code are unchanged.

With Lean 4.37.0 and `TOWER_LEAN_KERNEL=ON`, run
`ctest --test-dir build/proofs --no-tests=error --output-on-failure -R '^tower-proof-lean-export-(stronghold_local_address|repeated|imported)$'`.
The three registered tests passed in 131.83 s. Tightening the
native location check regenerated identical proof source. Lean
reported no axioms for any of the queried roots. Lean's default
kernel and Tower with one and four workers accepted the following
unmodified records.

| Export | Records | Declarations | Replaced proof terms rejected by all three runs |
| --- | ---: | ---: | ---: |
| repeated | 828,508 | 2,551 | 10 |
| imported | 858,665 | 2,558 | 13 |

The first comparison with the drafts differed at record 2019.
Only the module names differed, in 408 name fields per export.
No names were normalized for proof checking. Each negative test
replaces one theorem's expression with expression 41, a sort,
and requires a mismatch at that declaration and record. See
`stronghold-access-order/tests/{repeated,imported}/controls.tsv`
and the adjacent replay logs beside the checkout. The documented
commands separately passed in 96.25 s. The interpreter printed 42
and 1 for the import and 42 for the repeated pointer.

**Limits and next step.** The proofs do not establish the numeric
sum, sign comparison, arbitrary call graphs, all admitted pointer
operations, concurrency or backend correctness. They trust faithful
projection of the typed program and the profile's report,
serialization, executable semantics and the kernels. Next derive
a reusable checked caller plan from the selected instructions,
without spelling out the example's branch layout, and cover
arbitrary lengths of a chain of helper invocations.

**Verification update.** Jenkins 889 passed in 1054.322 s including
artifact archiving. It listed `site.sha256` and `site.tar.gz`.
At 20:45 UTC both artifact reads returned HTTP 404. The public
receipt still named `d9eec2ad2`, so publication of `58e5cdaf6`
remains unverified. The read results and timestamps are recorded
in `stronghold-runtime-access/qualify/jenkins889`.

While qualifying the new proof, upstream advanced to `cb1e1be1f`.
I stopped the obsolete run on tree `579229c8c` after 331 s,
checked for surviving processes and confirmed there was no
receipt. The only overlapping change was an appended journal
entry. Both entries were retained and the remaining patch matched
byte for byte before this update. Partial checkpoints are in
`stronghold-access-order/qualify/path1-tests.log`. The optional
proof run started on `58e5cdaf6` with the new proof sources.
Treat that run separately from qualification on the new base.

### 2026-12-21 · Resolving and checking the caller by name

**Decision.** A proof about a particular sequence of one or two
calls leaves the compiler responsible for recognizing too much
of the program. Keep the existing example and add an executable
validator for an exported unary i32 caller. The proof command
takes its name. The programmer supplies no function number, slot
numbers, branch descriptions, call count or proof depth.

[The example](../../scaffolding/examples/proofs/stronghold_access/scoped_calls.tower)
puts an unrelated export with the same signature first. The proof
driver looks up the requested symbol in the actual public list,
emits numeric symbol bytes and a candidate header per layout,
and includes the complete declaration lists. The kernel resolves
the name again and checks the headers on both layouts. The new
mode goes through the same two typed Stronghold walks as
`--all-roots`. It does not use the separate example-specific
three-call fixture check. Selecting an export leaves the proof
obligation for every other root in place. The compiler profile
and runtime are unchanged.

**Proof.** [The caller generator](../../scaffolding/tests/proof_lean_caller.tower)
examines the resolved body and its actual first activation. It
allows scalar copies, binary operations on a slot and a literal,
conditional tests and the evaluator's own branch exits. It
validates both arms with the continuations they resume. Each
supported path ends with one or more direct calls to the same
helper and a return of the last result. The helper must match
the entire ordered pointer report. The `feeds` check recurses on
the instruction tail. The `follow` theorem ties each invocation
to the previous return through the same intermediate memory,
destination, value and resumed caller. It has no fixed call count.
The earlier four-call draft used an explicit prefix depth of five.
The integrated proof derives the depth from the instructions.

- `stable` proves that any two validation depths at least as
  large as the calculated budget produce the same Boolean result,
  including rejection. Each test reserves room for both arms and
  a possible cleanup step. The first proof of the bound used
  classical choice and propositional extensionality. Case analysis
  on the actual Boolean and identifier list eliminated both.
- `retireArm` uses the exact slot identifiers in the scheduled
  exit. It proves that release clears the corresponding
  initialization bits, preserves the bytes, keeps other locals
  and suspended values initialized and unchanged, and resumes
  the same frame and pending callers. The executable walk still
  refuses a user-supplied exit instruction.
- `fromCheck` derives a complete evaluator run for a matching
  program proof, validated caller, resolved header and supplied
  arguments. `runsFinish` composes the actual steps into a finite
  execution ending in a normal stop with typed delivery and
  cleanup. `callsInOrder` instantiates this for all 32-bit input
  patterns on both layouts. It covers the executed arm and its
  effects without claiming which arm the sign test should take.

**Checks.** Run the [example commands](../../scaffolding/examples/proofs/README.md#check-a-chain-of-calls-by-name)
with the proof build and Lean 4.37.0, or select
`tower-proof-lean-export-scoped_calls` in CTest. Native test
`tower-proof-scoped-calls-export` exercises projection only.
The audit runner accepted 945,756 records and 2,637 declarations
for the caller. The shared frame lemma now takes the actual
function index. The imported example replayed with 858,628
records and 2,558 declarations after this change. Both passed
Lean's axiom check, independent Lean replay, and Tower with one
and four workers. The same caller at index 4, before inserting
the unrelated export and changing the name, produced 945,636
records. The new index is 5. Their general proof text matches.
The ordinary and profile interpreters printed 42 and 3. These
numbers are observations, not arithmetic theorems.

The selection controls reject an absent function, a private
helper, a missing parameter and the wrong input or result type.
An unrelated export of the right type and a modified saved
Foundation chain reading an earlier still-live result both pass
the slot check and fail the positive caller obligation. The
earlier separate checked negative theorem establishes the broken
chain on both layouts. No rejected source contributes an accepted
export. The replay tables and diagnostics are in
`stronghold-access-order/tests` beside this checkout.

**Qualification history.** On `cb1e1be1f`, the first run of
`bash internal.sh` on tree `b116dc527` hit 900 seconds in target
and bootstrap comparisons after 227 browser passes and one skip.
The same recipe with verified inputs passed in 796.054 s.
A simultaneous status read locked the index at the hook's final
tree comparison. No commit resulted. Use read-only remote and
log checks while the hook runs. The tracked hook reuses its
local receipt only at push. A fresh commit attempt stopped at
562 s after main advanced to `5ce4715d0`. No children or receipt
remained. Both concurrent journal entries were preserved and the
other staged changes compared byte for byte. The scoped caller
work was added after that reconciliation. Earlier runs cannot
qualify the combined tree.

See `stronghold-access-order/qualify/path{2,3,4}-tests.log` and
the corresponding `-checkpoints.log` files. The desktop shader
test shares setup for shipped and retained reads. Desktop comment
editing and mobile operation editing exercise distinct faults
with different worker counts. No tests were removed. The separate
55-test optional suite passed in 2,185.36 s on the earlier base,
and rechecking its three focused exports on `cb1e1be1f` took
156.61 s with byte-identical results. These optional proof times
are separate from the required Jenkins recipe.

**Limits and next step.** This remains a proof about the executable
Foundation model and its selected projections. It trusts the
projection, report capture, semantics, serialization and kernels.
The selection code is outside the proof. A program can use
operations outside this caller grammar. In particular, separate
helpers can own distinct parts of one report. Derive the report
slice for each selected function from the checked walk, prove
the slices cover exactly the corresponding instructions, and
compose calls across helpers. General concurrency, compilation
correctness and a theorem covering all profile admissions are open.

### 2026-12-21 · Passing a returned value to a different helper

**Decision.** The same-helper restriction above is lifted for
straight-line callees. In [mixed.tower](../../scaffolding/examples/proofs/stronghold_access/mixed.tower),
`total` calls [add_pair, add_four, then add_pair again](../../scaffolding/examples/proofs/stronghold_access/mixed_helpers.tower).
The complete walk has six access records. The first and third
calls consume the same two positions, 34 and 39. The middle
call consumes 62, 67, 72 and 77. This example exercises unequal
body lengths and an intervening return to the same caller frame.

**Proof.** [LocalRows and Caller](../../scaffolding/tests/proof_lean_caller.tower)
group the checked report by the function owning the pointer slot.
The referring slot can point into the root frame, so the target's
owner alone would be insufficient. The live-slot witness in
`AccessLog.Agrees` proves that each row belongs to exactly one
group. A direct induction transfers strict position order and
the dynamic read and write obligations to the selected list.
The first draft used library lemmas depending on propositional
extensionality and quotient soundness. Direct induction over the
list removed both dependencies.

Every invocation resolves the actual call target and checks its
frame space, instructions and entire selected list. The path
checker rejects missing or leftover records for that function.
[HandedOn](../../scaffolding/tests/proof_lean_nested.tower) counts
the instructions of the returning function to reach its last
state. It then reads the initialized destination bytes and binds
them to the **next** function's parameters. Equating those two
bodies would lose this case. The chain proof uses the preceding
destination and the restored frame for the induction step. It
keeps the single-helper examples and all six earlier negative
chain checks. Target 9 is unresolved in their small
test image. A different resolved target is now legitimate when
the rest of its obligations hold.

**Evidence.** Run [the example commands](../../scaffolding/examples/proofs/README.md#pass-a-result-to-a-different-helper).
The independent split export on `5ce4715d0` contained 2,653
declarations. It included twelve report checks across both
layouts, removing the first or second function's records,
reordering either function, duplicating the last store and
changing the first role. Lean and Tower at one and four workers
rejected all eleven individual proof substitutions at the
intended declarations. Both interpreters printed 42 and 0.

The same base with the integrated Tower exporter produced 2,649
declarations for the new caller, 2,649 for `scoped_calls` and
2,558 for `imported` in the focused audit with explicit roots
`program_slots program_accesses program_addresses AccessLog.locate`
plus the example roots. The kernel axiom checks and all three
replays passed. The registered audit requests only `program_slots`
and the example roots. There is no requirement that different
root sets serialize identically.

For a negative control, emit Foundation for `mixed.tower` and
change only the argument in `add_pair(v5_7)` to `v5_6`. Both
locations are initialized. The interpreter prints 38 and −4.
`program_slots` succeeds but the positive `callerPlans` proof
fails. Replacing the positive claim with
`Caller.refusesOldArgument` proves false validator results
on both layouts. The separate 2,494-declaration negative export
passed Lean and both Tower worker counts. The failed positive
proof contributed no terms to that export. Evidence alongside
the checkout is in `stronghold-multiple-helpers` and
`stronghold-helper-integration`.

**Qualification.** On `5ce4715d0`, tree `33cf1ab82` before this
generalization passed the native and sanitizer lanes, Node, and
227 browser checks with one skip. Bootstrap comparison was
interrupted by the 900 s limit. Verified inputs reduced platform
handoffs from 582 to 8 seconds and the x86 differential stage
from 384 to 32 seconds on the complete retry. Upstream advanced
to `c155d7bd0` after 158 browser passes. The obsolete run stopped
with no receipt. Only the shared journal overlapped. Both entries
were preserved. See `stronghold-access-order/qualify/path{5,6}-tests.log`
and the matching stage logs. Inspect slow checkpoints for repeated
setup, smaller fixtures and related assertions that can share
one end-to-end check. No test or platform was dropped.

**Boundary.** The mathematical result concerns the projected
executable model, all i32 inputs and both layouts. It trusts the
projection and report capture, semantics, serialization and
checking kernels. The numerical outputs are observations.
The partition is over static sites. An unused definition can own
a group without executing. This checker requires straight-line
leaf helpers and a caller tail that passes each result directly
to the next call. The next step is to handle an intervening
local copy by deriving which initialized slot still contains the
delivered value. General concurrency and a proof for every
program accepted by the profile remain open.

### 2026-12-21 · Saving a scalar between calls and returning it to the host

**Previous qualification.** The ordered-access change landed in
`2c19a7d8a` on `8efe0cdc9`, tree
`96912b83630b89872dd73fe659c51fde64c198b9`. The tracked hook ran
`bash internal.sh` in 778.506 s. Native and sanitizer checks took
355 s, bootstrap comparison 415 s, Node 470 s and Playwright 614 s.
All 115 native tests and 14 driver cases passed. Node passed 555
with two skips and the browser passed 227 with one skip. Local
verification matched 281 assets. Both hooks checked SHA-256
`7662f8827697708cfb21230dc0ae7b3618f6f8c7f4264f9f56b913b91aa4ee78`.
Jenkins 895 selected that revision. Queue item 4259 preceded the
pipeline by 1 ms. Executor allocation was later.

Cold builds delayed the start of bootstrap comparison. Verified
inputs cut Windows and Apple handoffs from 543 to 7 s and the
x86 differential stage from 349 to 30 s. See the local evidence
in `stronghold-access-order/qualify/RESULTS.md` beside the checkout.
All 57 optional proof tests passed on the earlier `c155d7bd0` base.
A diagnostic change on `8efe0cdc9` changed the exporter binary.
The five affected proof cases passed again in 351.68 s. Their
five Lean sources, serialized exports and ten checker reports
were identical. The other 52 were not rerun on this base.

**Question.** What justifies reading a returned value after one
or more intervening copies? Equality of observed numbers would
miss a read from an older live slot. Requiring the original
destination at every call would miss ordinary local variables.

**Decision.** The [Tower exporter](../../scaffolding/tests/proof_lean_caller.tower)
now follows each scalar copy after the first call. In the
[example](../../scaffolding/examples/proofs/stronghold_access/saved.tower)
the compiler introduces ten such copies across three calls,
including temporaries for the written variables. Each step
advances to a particular destination. This is an additional
proof of a specified sequence of operations. The language still
allows using other live scalars.

* `Relay.copyAt` inverts the reserve, read and fill operations of
  the executable semantics. The source is live, the destination
  is fresh, scalar and correctly placed, the stored bytes decode
  to the source value and every older live value is unchanged.
* `Caller.delivered` uses the suspended caller's actual result
  reservation and the restored live list. `HoldsValue` records
  the slot, scalar type, value, liveness, layout, placement and
  representable range. Copying preserves this relation for the
  new slot. `supplyValue` binds the next helper's parameter to
  that decoded value.
* `Caller.hostReturn` derives the final read from the selected
  instruction, identifies the scalar and value in the host slot
  and observes the transition that clears its initialization
  bits. The caller's locals are retired and the final state is
  closed. This says nothing about physically erasing old bytes.

An early proof tried to split the caller chain with the current
activation fixed. Lean could not eliminate the root case. Keeping
the nonempty continuation and generalizing only the activation
let the proof recover the reservation. The kernel also caught a
reference to an unnamed destination in the copy induction. The
corrected six axiom queries all reported no dependencies.

**Checks.** Follow [the example commands](../../scaffolding/examples/proofs/README.md#keep-a-result-for-the-next-call).
With Lean 4.37.0, Clang 19 and the Linux x64 bootstrap,
`ctest --test-dir build/proofs --no-tests=error --output-on-failure -R '^tower-proof-lean-export-(scoped_calls|mixed|saved)$'`
passed all three in 156.70 s alongside other checks. Each export
had 2,679 declarations. The reference kernel and Tower with one
and four workers accepted all three and rejected nine individual
proof replacements in the saved example. These are diagnostic
timings. The native recipe also exercises the exporter without
requiring Lean.

**Controls.** Emit Foundation and change only `add_four(v5_3)`
to `add_four(v5_1)`, or only `return v5_8;` to `return v5_6;`.
Both use older initialized slots. The original source, original
Foundation and both edits print 42 and 0 in ordinary Tower and
Stronghold. The two altered projections differ from the original
Foundation only at the argument (14 to 10) or the return (34 to
30) on each layout. A third control changes `return answer;` to
`return result;` in Tower. This changes the source of the final
temporary from slot 33 to 31. All three pass slot verification.
For each, a separate `Caller.refusesSkippedCopy` proves the chain
validator returns false for both widths. Lean and both Tower
worker counts accepted all three 2,494-declaration negative
proofs. Reloading the unmodified Foundation changed some relative
offsets, so it was proved independently. Evidence is in
`stronghold-live-results/integrated` beside the checkout.

**Boundary.** The result applies to every i32 input for these
projected programs on both layouts. It assumes faithful typed
projection and report capture, the executable semantics, term
serialization and the proof kernels. The arithmetic outputs are
test observations. The feed check currently follows straight-line
copies and calls after the first invocation. The next check is
to preserve the delivered scalar across a conditional scope,
including retirement of branch-local copies. General coverage
of the profile and concurrency remains open.

### 2026-12-22 · Preserving a result across a conditional scope

**Decision.** In [branch.tower](../../scaffolding/examples/proofs/stronghold_access/branch.tower)
a saved result spans a condition and reaches another imported helper.
In the [caller proof](../../scaffolding/tests/proof_lean_caller.tower),
the check now distinguishes a copy of that result from a read
that materializes an independent condition. The latter must
initialize a distinct slot and the next instruction must test that
slot. The checker inspects both arms before choosing either. Each
must fall through into the remaining chain. An arm can be empty or
contain a list of local copies. An earlier return, a store or a
read of a retired branch local cannot justify this rule.

**Proof.** `Caller.Kept.walk` relates the actual fresh locals to
the ordered identifiers in the arm. `afterBranch` matches the
entire segment with the slots the evaluator retires. It proves
the old local list is restored, all introduced slots have their
initialization bits cleared, and the frame, suspended callers and
all previously live values survive. Empty arms need no extra
transition. `Caller.Kept.cross` follows the actual decision and
preserves the delivered scalar at the join. `Caller.callsInOrder`
includes that execution and the final host return for every i32
input on each layout. This extends the previous straight-line
result. The trust boundary is unchanged.

**Checks.** Run [the conditional example](../../scaffolding/examples/proofs/README.md#keep-a-result-across-a-branch).
The first and second arms introduce four and two projected
locals respectively. The Stronghold and ordinary Tower interpreters
printed 42 and −2 for the source, reloaded Foundation and a change
to the argument copy from slot 14 to 13. The older slot is still
live and has the same value. The two changed operands, one per
layout, were the only differences between the Foundation projections.
A separate 2,502-declaration theorem proves that the chain check
rejects this changed path at both widths. The original source and
reloaded Foundation each have a 2,709-declaration proof. The seven
axiom queries reported no dependencies. Lean and Tower at one and
four workers replayed all three exports. All twelve individual
proof substitutions failed at their intended declarations.

On the 075cb454f base the four registered caller tests passed
in 236.49 s, including 56.87 s for this example. Use the previous
CTest command with `(scoped_calls|mixed|saved|branch)`. The
registered branch proof and independent proof source matched
byte for byte. The exports matched after substituting the module
name. See `stronghold-branch-results` beside the checkout. These
concurrent checks give diagnostic timings only.

**Qualification.** The cold saved-result runs on 2c19a7d8a and
075cb454f expired at 900 s with 227 browser passes and one skip
each. On the latter, checking the existing input digests on the
retry reduced the x86 differential stage from 364 to 29 s and
the platform handoffs from 572 to 7 s. Upstream advanced during
each retry. No result was carried across a change of base. See
`stronghold-live-results/qualify` for timings. The slowest
browser case shares setup for shipped and retained shader reads.
Desktop comment edits and mobile operation edits cover distinct
regressions. No coverage was removed. The preceding ordered-access
commit passed Jenkins 895. The pipeline took 1,202.739 s including
an observed wait of at least 127 s before executor allocation.
The archive endpoints returned HTTP 404 and the public receipt
still named d9eec2ad2, so publication remains unverified.

**December 22 resumption.** The interrupted run on tree 5b53a26db
produced no passing receipt. The owner resumed the work on Rust-style
memory safety. I restored the saved-value and branch proofs on
ecd7df231 for fresh qualification. The separate temporal compiler
experiment remains saved locally with its measurements in
`temporal-direction-results` beside the checkout.

### 2026-12-22 · Identifying the lifetime behind a stack address

**Decision.** Use the initialization event in the actual execution
history to distinguish lifetimes, even for identical addresses,
declarations and values. The [Tower exporter](../../scaffolding/tests/proof_lean_lifetimes.tower)
combines layout inference, checking the reconstructed program,
export coverage and agreement with the profile's typed access
report in one Boolean decision. `Restart.oneReport` proves two
successful decisions on the same inputs must agree on the report,
even with different checker budgets. The budget is structural.
It does not bound the execution proved safe.

**Proved.** `Restart.fromAudit` covers any successful decision in
this model. For entry and every successful public launch, any two
finite execution intervals compose to the same result as running
their sum. Both endpoints satisfy the existing progress, typed
memory, checked exit and delivery conditions. Both have a replay
of the actual history matching the live slots, bytes, inputs and
initialization bits. Every event in either history has a legal
transition from its exact earlier history. For every live slot
there and at the endpoint, `Lifetime.Latest` identifies the unique
last initialization or parameter binding. For every live data
pointer, the stored bytes name one live target of the same type.
`Lifetime.Outlives` places its initialization before the pointer's
and proves continuous initialized access through the pointer's
lifetime so far. No intervening retirement or replacement of the
target is possible. Code references use the existing dispatch proof.

**Checks.** Run the [address reuse checks](../../scaffolding/examples/proofs/README.md#how-long-does-a-pointer-stay-valid).
The counter and conditional caller produced 2,602 and 2,767 checked
declarations respectively in the focused runs. Lean reported no
axioms for the requested roots. The independent Tower checker
accepted both exports with one and four workers. At each width the
counter checks fresh reuse with identical bytes, six invalid
histories, and nine invalid reports, layouts, headers or budgets.
The general exporter retains the earlier named theorems.

**Qualification.** The first run on ecd7df231 timed out at 900 s
while target comparisons were still running. All 117 language
tests and 227 browser tests passed with one browser skip. The
verified-input rerun reduced x86 differential tests from 355 to
30 s and package handoffs from 548 to 7 s. I stopped it when main
advanced to 51158cbcc and reconciled the shared journal before
combining the proof changes. No tests were removed. Timing logs
are in `stronghold-live-results/qualify/live{6,7}-checkpoints.log`
beside the checkout.

**Boundary and next check.** These are sequential stack guarantees
for the projected program. Trusted inputs include the compiler's
typed projection and captured report, the choice of semantics and
the proof kernels. A passing profile build alone does not supply
this proof. Next connect actual profile admissions to a checked
projection and measure which accepted programs lack replay.
The heap model, concurrent access and backends remain separate.

### 2026-12-22 · Checking reads and writes in the live evaluator

The profile admitted 35 of 36 sampled example files, including
helpers. The raw allocation in `stronghold_heap.tower` received
the ownership diagnostic. On both source and reloaded Foundation,
29 projected through `--all-roots`. Six need the procedure evaluator
because they include calls returning `void`. Keep those outcomes
visible. The exporter never silently changes evaluators.

**Decision.** Share the [lifetime rules](../../scaffolding/tests/proof_lean_lifetimes.tower)
between both evaluators. Start with any bytes and input stream,
an empty live set and cleared initialization marks. For procedure
calls use the typed state and the replay's agreement on live slots
and bytes. Dead initialization marks and the replay's remaining
input stream can differ. The recursive evaluator keeps its
stronger store agreement and pause and resume result.

**Proved.** `Lifetime.accesses` transfers replay evidence to the
actual memory in a modeled state. Given a checked dereference, the
pointer and its unique target are live, initialized, aligned and
within bounds. The two reads preserve memory. The target's value
fits the scalar type when its tag is scalar. For any value accepted
by the target's scalar store check, `Lifetime.writeTarget` proves
that reading the pointer and writing the target succeeds, stores
that value, preserves the pointer, leaves other live values alone
and changes no byte or initialization mark outside the target.
The procedure theorem follows from `CertifiedImage` on each target
and covers each `ModuleRun` at any finite depth. These are access
properties of sequential memory. They allow aliases and give no
concurrent permission or heap ownership guarantee.

**Evidence.** The [reproduction instructions](../../scaffolding/examples/proofs/README.md#direct-calls-that-return-void)
use the normal procedure exports. Before integration, the shared
scalar and procedure checks on the 35 accepted examples, their
Foundation reloads and both widths passed Lean and Tower replay
with 3,241 and 2,379 declarations respectively. The initial
execution library was still being rebuilt during sampling. After
it finished, a second pass produced identical Foundation, decisions
and successful proof inputs. Only diagnostic paths differed. Both
worker counts rejected each of 11 changed scalar proof terms at the
edited record. With the live access result included, the conditional
caller and saved branch procedure checked 2,775 and 2,162 declarations
without axioms for the audited roots. The saved nested loop also
exercises an actual counter access through its address.

**Qualification and remaining work.** On 51158cbcc the complete
hook timed out after 900 s with 117 native and 227 browser passes
and one browser skip. The rerun used verified inputs. It cut x86
differential work from 372 to 30 s and package handoffs from 575
to 7 s before main advanced to 40809c7cb. Neither run earned a
receipt. No cases were removed. See `stronghold-live-results/qualify/live{8,9}-checkpoints.log`
beside this checkout. The sample checks still trust the compiler's
projection. Next make correspondence with accepted typed Foundation
an explicit checked obligation for the procedure path. General heap
ownership, exclusive borrowing and concurrent access remain open.

**Cost of the proof.** I compared the exporter on 40809c7cb with
tree 7faf41751 on an idle 16-core Xeon E5-2697A v4, Linux x86-64,
the checked-in bootstrap, LLVM 19 and Lean 4.37.0. Both tools used
the same compiler objects, one export worker and the same Tower
sources, including the updated counter. I compared the projected
programs byte for byte and checked all four exports with Lean and
Tower. After one warm-up, three alternating trials gave these
medians. Each pair shows the earlier result followed by the new one.

| Example and phase | Wall seconds | CPU seconds | Peak KiB |
| --- | --- | --- | --- |
| Local address, export | 1.57 / 1.68 | 1.56 / 1.67 | 53,536 / 53,120 |
| Local address, check with one worker | 2.18 / 2.25 | 2.17 / 2.25 | 177,264 / 181,352 |
| Local address, check with four | 1.07 / 1.12 | 2.93 / 3.01 | 170,376 / 174,012 |
| Nested procedure, export | 1.62 / 1.64 | 1.61 / 1.63 | 53,356 / 53,424 |
| Nested procedure, check with one worker | 1.47 / 1.54 | 1.47 / 1.53 | 150,184 / 151,632 |
| Nested procedure, check with four | 0.84 / 0.85 | 2.18 / 2.18 | 123,176 / 137,128 |

The additional claims enlarged the exported records from 38,356,450
to 39,593,672 bytes for the scalar and 20,496,899 to 21,548,331 for
the procedure. Four workers cost more CPU and cut elapsed time.
The largest RSS increase was 13,952 KiB for parallel procedure
checking. These are separate exporter and replay measurements.
They exclude Lean elaboration and do not measure application runtime
or allocator call counts. See `stronghold-resume-results/benchmark`
beside this checkout for the inputs, hashes, page faults and switches.

All 13 selected registered proof tests passed on that tree in
863.34 s alongside the build. The reference kernel also accepted
each export. Both worker counts rejected five replaced procedure
proofs. The complete local build timed out at 900 s after the
browser suite passed 227 cases with one skip. The identical rerun
cut package handoffs from 576 to 7 s and x86 differential tests
from 377 to 31 s. Main advanced to de67aa59f before it finished.
I stopped the obsolete run and preserved both journal entries.
Neither attempt counts as qualification. Timings are in
`stronghold-live-results/qualify/live{10,11}-checkpoints.log`.

### 2026-12-22 · Deriving procedure access reports from the instructions

Use the same derivation of declarations for procedures as for scalar
calls. Keep the two evaluators separate. In the [layout exporter](../../scaffolding/tests/proof_lean_layout.tower),
`ProcedureAudit.decideProgram` requires successful declaration recovery,
comparison of the ordered events and access report, and reconstruction
of the exact checked image. The report identifies the static visit,
pointer and target bindings, scalar type and read or write for each
indirect access. Both target widths now require `VerifiedReport` in
`program_slots` for the procedure path of `--progress` and `--replay-entry`.

`accepted` connects a positive answer to the image and the lifetime
theorem for executions of that image. `uniqueEvidence` and
`rejectConflict` prove that, for fixed instructions with symbolic
operands, ordered physical slot shapes and target width, a second
answer with different events or a different report is impossible.
This includes coordinated edits of both lists. The static visits
are distinct from the execution trace. The result trusts the typed
Foundation projection, slot shapes, modeled operations and proof
kernels. It leaves compiler correspondence, exclusive access, heap
ownership, concurrency and backend correctness open.

The nested example passed independent replay of 2,466 declarations.
Both worker counts rejected seven individual proof replacements.
Six registered tests passed, covering a callback, nested calls, a
counter, a branch, range failure and output before failure. In the
alias control, slots 23 and 22 refer to slot 7. Substituting one
for the other at visits 57 and 62, including in the report, failed
validation on both widths.

On 41c2eb482 I also checked six procedure programs and their six
saved Foundation images. Lean and Tower at one and four workers
replayed the decisions (2,807 declarations, 14 roots without
axioms) and twelve pairwise comparisons (634 declarations, no
axioms). Compare the ordered bindings, owners, scalar types, pointer
depths, referents, widths, sizes, alignments, event kinds and IDs,
and all five columns of the reports. Check physical layouts
independently. The nested 32-bit frame shrank from 92 to 76 bytes
on reload. Equality excludes offsets, addresses and total frame size.
These examples do not prove that every reload preserves behavior.
Reproduction and hashes are in `stronghold-resume-results/decision14`
beside this checkout, with Tower drivers in `stronghold-resume-results/driver`.

The cold builds of b7aad80dc and 792ea7fcc reached the 900 s limit
despite 227 browser passes and one skip. Their retries lost the
tested base before completion. On 792ea7fcc the opcode fixture build
started at 391 s and comparison waited until about 693 s. CPU time
averaged 10.46 cores on a host with capacity for 30. Allow eight
independent release jobs instead of six on large hosts with at
least 24 available CPUs, 48 GiB and a build budget of 14 or more.
Keep each job's limits, dependencies, tests and deadlines unchanged.
See `stronghold-live-results/qualify/live{12,13,14,15}-checkpoints.log`.

### 2026-12-22 · Checking shared reads and exclusive writes on procedure stacks

The previous change landed as c07b5f75d on base 71f1bb8b9. The
first run on fbb871221 reached 900 s in deployment verification.
The full retry with verified inputs passed in 771.708 s, including
117 native tests, sanitizers, bootstrap, both differential suites,
packaging, 227 browser passes with one skip and 281 local assets.
The 13 separate kernel tests took 942.04 s under contention.
Jenkins selected that revision for build 906. See the local
`stronghold-live-results/qualify/live{16,17}-checkpoints.log`.

For procedure exports, add `Loans.EveryAccess` to `program_slots`
on both widths. At each operation of a checked finite projection,
including inside a call, resolve the pointer and target against
that prefix's live slots. `Loans.groups` proves that the executable
check on a supplied list of simultaneous requests is equivalent to
all requests being valid and every pair free of conflicting bytes.
A write must be disjoint from both the other target and the other
pointer. Read requests can share. Sequential uses need no annotations.

`Loans.hold` starts at issuance and replays the intervening operations.
It derives the current memory and the pointer's generation from that
same list. A fresh binding at the same address cannot renew the old
request. The generation is an unbounded proof value. There is no
runtime counter or claim about wrapping machine integers.
`Loans.held` proves uninterrupted lifetimes for pointer and target,
and protection of each target byte throughout the interval.
Other operations cannot read the exclusive target or write either
kind of borrowed target, including same-value and restored writes.

`Loans.assign` checks the initial group, interval and final assignment.
`Loans.exclusive` derives the exact writable pointer and target from
the typed destination. It proves that the right side leaves the
target alone, the modeled store runs, and the stored value, other
live values and pointer remain valid. The request cannot supply
a final memory, a generation or an asserted writer identity.

Run `ctest --test-dir build/proofs -R '^tower-proof-lean-export-stronghold_void_saved_nested$' --no-tests=error --output-on-failure`
with the Lean kernel enabled. The registered audit passed in 77.44 s.
Both roots were free of axioms. Lean and Tower at one and four
workers checked 2,813 declarations. Each width checked 58 outcomes
on the counter example. All 19 individual proof replacements failed
at their changed declaration with each worker count. The original
and edited nested counters matched in eight interpreter runs across
both profiles, source and saved Foundation. The Playground test
shares setup with the other control-flow examples. Evidence and
hashes are in `stronghold-resume-results/permissions` beside the checkout.

This establishes the rules for supplied requests and modeled
single-level stack accesses. It does not establish that the build
infers a complete request set for every admitted program. Next
derive the requests and their end points from the actual evaluated
operands, including aliases across calls. The projection, kernels,
modeling choices and compiler boundary remain trusted as before.
Heap ownership, concurrent use and backend correspondence remain open.

Jenkins 906 passed on c07b5f75d in 1,019.650 s including workflow
startup. The queue record shows 2 ms to create that workflow.
Both site artifacts were listed. The gateway returned HTTP 404 for
`site.sha256` and the public receipt still named d9eec2ad2 at
05:12 UTC. Publication remains unverified. The initial borrowing
qualification on f8f35f3c0 stopped when 37f80699d reached main.
No files overlapped. Keep the interrupted run's partial timings in
`stronghold-live-results/qualify/live18-checkpoints.log`.

### 2026-12-22 · Copying a live stack address by name

[Stronghold shared addresses](../../scaffolding/examples/stronghold_aliases.tower)
lets a programmer write `var right = left` when `left` already holds
the address of a live scalar. Both names see the next completed
write. The profile admits this use only as the direct initializer of
another fixed address in the same frame. The compiler records the
original binding, checks that it is still live with the expected type
and width, and removes it on scope exit. No lifetime syntax or runtime
owner object is involved. A copy reads the address itself. A load or
store accesses the target too. Passing an address, returning it,
redirecting it or taking its address remains outside this rule.

The first native build hit the bootstrap compiler's 512 template
specializations with a new vector element type. Parallel binding and
target stacks now share the existing pointer vector implementation and
the same scope mark. A failed push aborts the walk. The independent
projection follows immutable declaration edges with cycle detection.
The mutation test redirects an initializer to itself, requires rejection
and verifies that restoring its source restores acceptance.

The [proof exporter](../../scaffolding/tests/proof_lean_aliases.tower)
checks that a copy after a typed replay from blank memory starts a
fresh slot for the same unique live target, preserves the earlier
values and records preparation, read and initialization. It connects
this step to block entry and checks retirement after a completed
body. A pair of simultaneous requests on the original and its copy
passes exactly when the source and target still resolve and both
requests are reads. A hidden older binding cannot authorize a loan.
The example's separate writes follow their reads.

Run `ctest --test-dir build/proofs --no-tests=error --output-on-failure -R '^tower-proof-(aliases|lean-export-stronghold_aliases)$'`
with the Lean kernel enabled. The two tests passed in 54.36 s.
All seven roots were free of axioms. Lean and Tower at one and four
workers accepted 2,814 declarations. Replacing each of eight proof
terms individually caused rejection at the changed record with both
worker counts. Each target width checked 13 uses, rejected 12 altered
reports including a different source with the same value, and checked
the export at 0, 20, 2147483647 and 4294967295. The driver and unit
tests passed in 101.34 s. Three programs matched across 54 source,
Foundation, interpreter and native runs. Nine invalid programs failed
before producing output both from source and on Foundation reload.
The evidence is under `stronghold-resume-results/named/candidate`
beside the checkout.

These theorems concern the modeled scalar stack and checked
projections. The semantic frontend, projection and correspondence to
generated code remain trusted. The recursive proof path still expects
scalar operands in its initializer rule. An exploratory expansion hit
its memory limit. It now reports the unsupported saved address copy
before expansion. The procedure proof and entry replay cover this
example. Next connect the recursive initializer rule to the copy
transition and derive the full access set on reachable continuations.
General heap ownership, concurrency and safety of every admitted
program remain open.

The prior stack permission change c6afa0d8a passed the full local hook
on c9812358b in 771.032 s after a cold timeout in deployment verification.
Jenkins 910 passed in 1,014.056 s including workflow startup. Queue
entry to workflow creation took 2 ms. Both artifacts were listed,
but the checksum gateway returned HTTP 404 and the public receipt
still named d9eec2ad2 at 06:42 UTC. Keep the partial and full timings
under `stronghold-live-results/qualify/live23-checkpoints.log` and
`live24-checkpoints.log`. Public delivery remains unverified.

A separate experiment on this example builds read groups from the
current instruction's operands, including argument reads before a
call and condition reads before selecting an arm. It derives the
executable layout for structural sites from image acceptance. A
modified finite evaluator checks the inferred reads and indirect
stores. Lean and Tower accepted 2,518 declarations for the theorem
that both evaluators agree from typed matching layouts, including
exports, suspension and checked failure. All six queried roots used
no axioms. This result is separate from the compiler's acceptance
rule. See `stronghold-resume-results/driver/ModuleReaders.tower` and
`stronghold-resume-results/named/candidate/inference/ModuleReaders.sha256`
beside the checkout. A proof connecting each dynamic access to its
structural site and the recursive case remains open.

The first full qualification on d73487f3e reached 900 s after 226
browser passes. The 408 s shader edit, 306 s desktop comment edit
and 198 s mobile operation edit exercise different compiler changes
and transports. They already share setup within each case. Keep
their independent full builds. The retry reused verified build
inputs and took 34 s for x86 differential tests and 39 s for Wasm.
It stopped when f4af870a0 reached main. No files overlapped.
The staged change was restored byte for byte before adding this note.
Partial timings are in `stronghold-live-results/qualify/live25-checkpoints.log`
and `live26-checkpoints.log`. Neither attempt produced a receipt.

On f4af870a0 both address-copy tests passed in 107.93 s during
qualification. The Lean source, declaration stream and both reports
matched the earlier checksums. The cold run reached the 900 s limit
during deployment verification after 227 browser passes and one skip.
The retry took 8 s for platform handoffs, 33 s for x86 and 38 s for
Wasm. It stopped when 8ecbaede8 reached main. Both attempts lack a
receipt. See the adjacent evidence directory for
`live27-checkpoints.log` and `live28-checkpoints.log`.

A separate Tower experiment now connects instruction sites to actual
reads and writes in the finite model. For each checked module entry or
admitted export, a completed or depth-limited execution has an exact
sequence of instruction inputs and computed stores, with shared reads
and a separate exclusive phase for an indirect write. Call setup and
cleanup cannot introduce extra reads or writes. Lean and Tower checked
2,567 declarations. All three final roots are axiom-free. Both Tower
worker counts rejected 27 individually changed terms. See
`stronghold-resume-results/driver/ActualImage.tower` and
`stronghold-resume-results/named/candidate/inference/ActualImage.sha256`.
Integrating that result into the exporter, covering recursive frames
and verifying the compiler projection are separate outstanding checks.

### 2026-12-22 · Deriving permissions from each procedure instruction

For `*left = *right + *left`, the program first reads the saved
destination address and evaluates the two loads. Both loads need shared
access to the same live scalar. After evaluating the sum, the assignment
can take exclusive access and write the saved result. A pointer copy
reads the address alone. Neither case requires an annotation, a
reference count or an extra instruction in the compiled program.

The [operand proof](../../scaffolding/tests/proof_lean_inference.tower)
computes the read group from the immediate operands. It includes a
conditional's test and a call's arguments. It defers the branch bodies,
the callee and the continuation until each runs. `ReadPhase.inferredSafe`
proves equality with the evaluator's input records, validity of the
simultaneous requests and continuous liveness during the read interval.
For an indirect write, `OperandPlan.automatic` proves that the exclusive
request succeeds after these reads, storing the evaluated scalar gives
the same memory as the original assignment, the pointer still identifies
the target and every byte outside it stays unchanged.

The [history proof](../../scaffolding/tests/proof_lean_permissions.tower)
uses the ordinary evaluator. It derives the instruction and layout
from structural membership in the admitted image and the actual
execution. Each read group must follow from that instruction at its
replayed prefix. Each recorded assignment must immediately follow its
own inputs and contain the computed value. Auxiliary events cannot
supply extra reads or writes. `AccessHistory.image` connects these
facts to `CertifiedImage`. Both widths are now part of `program_slots`
for ordinary procedure progress and entry replay. This covers all
finite evaluation budgets, arbitrary initial bytes and values, and
matching public invocations. It includes iteration, nested calls,
returns, checked errors and suspension. Structurally identical
instructions with the same layout need no distinct source identity
for this property.

The first combined audit found an ambiguous name for `chain` between
the evaluator and the declaration reconstruction. Qualifying the two
uses with `_root_` fixed it. With the Lean kernel enabled, run
`ctest --test-dir build/proofs --no-tests=error --output-on-failure -R '^tower-proof-(aliases|lean-export-stronghold_aliases)$'`.
Both tests passed in 104.66 s while sharing this machine with the
release build. All eight roots were free of axioms. Lean's default
checker and Tower at one and four workers accepted the 2,997-declaration
export. Replacing each of 53 theorem bodies individually led to
rejection at the expected record with both worker counts. The controls
include a hidden binding, a missing source or target, two uses of the
same operand, an unevaluated continuation and a simultaneous read
and write. The mutation list and reports are under
`stronghold-resume-results/named/candidate/integrated/changes` beside
the checkout.

The result depends on the existing projection of typed Foundation
and the proof checkers. There is no new axiom or second evaluator.
The actual compiler's correspondence to the projection, recursive
address copies in `--all-roots`, borrowing across calls, general heap
ownership, interleaving and backend correctness are still open. A
successful profile build alone does not certify the whole program.

The separate optional run of 13 more registered proof tests passed
in 907.41 s while the release checks shared the machine. It covers
generated code, imports, exports, arithmetic, conversions, callbacks,
checked errors and the nested procedures. Both Tower worker counts
returned identical reports on all 14 inputs including the alias
fixture. See the adjacent evidence directory for
`named/candidate/integrated/other.log` and `checked.sha256`.

For the named-address change alone, tree 40b9cff09 on 8ecbaede8
reached 900 s during deployment verification on a cold build after
checking 283 assets. The verified-input retry reduced platform
packaging from 594 s to 8 s, x86 differential tests from 416 s to
36 s and Wasm differential tests from 257 s to 39 s. The full recipe
passed in 785.336 s. It completed all 118 native tests, Node with
556 passes and two skips,
and Playwright with 227 passes and one skip, including the editable
shared-address example on mobile and desktop. Main advanced to
c30fe8db3 while the build was running. No source files overlapped.
See `stronghold-live-results/qualify/live29-checkpoints.log` and
`live30-checkpoints.log`. Combining the two changes requires a
fresh qualification of the resulting tree.

Lean's default checker independently accepted the same 14 streams
with `leanchecker --from-export`. Their digests matched the inputs
of the two Tower runs. See `integrated/leanchecker.sha256`.

A separate recursive-frame experiment uses the same typed image.
It derives the referent from the source's declared target. Its proof
carries the check through frame relocation and suspension, with fresh
storage and cleanup for the copy. It dispatches ordinary instructions
to the existing evaluator. For a successful finite replay from a
valid state, the resulting state is active or closed with checked
history. Progress at later instructions still assumes their check
succeeds. This is a prototype outside the profile and the recursive
scanner. It cannot authorize additional programs.

For `combine(20)`, 23 steps agree with all 85 observations of the
existing procedure evaluator at each width, including the output 42
and cleanup. Lean and Tower replayed the 3,212-declaration agreement
proof without axioms. The two Tower worker counts rejected all 11
single-term changes at the expected records. The new controls include
a stale source from an earlier frame and a stale target. See
`stronghold-resume-results/named/recursive/README.md` for the Tower
drivers, statements and replay commands. Next prove acceptance of the
successor configuration and integrate the transition into the scan.

The first combined run on c30fe8db3 timed out at 900 s in deployment
verification after all 283 local assets matched. Native passed 118,
Node passed 556 with two skips and Playwright passed 227 with one
skip. The three slowest browser cases exercise the shader emitter,
a desktop comment edit and a mobile operation edit with different
compiler inputs. They reuse their setup internally. No cases were
removed. The second run stopped when 279fd4794 reached main. See
`stronghold-live-results/qualify/live31-checkpoints.log` and
`live32-checkpoints.log` for partial timings. Neither run produced a
receipt. The new syntax capture checks did not overlap this change.

### 2026-12-22 · Keeping a copied address across recursion

**Decision.** [Tally](../../scaffolding/examples/proofs/stronghold_access/tally.tower)
keeps two names for a call's subtotal across a recursive call. Each
invocation uses the same slot numbers. Requiring the previous call
to have returned successfully before checking the next instruction
would miss errors in unvisited paths. The recursive checker now
derives the copies during its static scan and proves that the same
checks hold in each relocated activation, with the caller's slots
still present. This closes the earlier rejection of address copies
in the general `--all-roots` scan for this fragment. The profile's
restrictions on assignment, pointer parameters and returns are unchanged.

**Proved in the model.** The [initializer](../../scaffolding/tests/proof_lean_recursive.tower)
uses the declared destination type. Only a read of a known address
can initialize another address this way. `SlotCopy.inspect` checks
the source, target and fresh destination inside the activation. The
equality with `SlotCopy.Plan` connects that executable decision to the
relocation, suspension, progress and preservation lemmas. A load of
the target still takes the scalar path. The first general export
needed this distinction explicitly in the load proof.

[RuntimeAccess.AllCopies](../../scaffolding/tests/proof_lean_transfers.tower)
is part of `Restart.Certified` at both widths. For entry and every
successful public launch it covers any reachable address copy.
The three records prepare the destination, read the address and
initialize the destination with the same address. The previous live
values survive. Both names still identify the same live scalar.
For every matching copy row the scan links the source and target
to their actual placement and the destination to that same target.
Rows are matched by operand identity. Repeated copies with identical
operands need not have a unique source line.

**Checks.** The [all-input test](../../scaffolding/tests/proof_lean_tally.tower)
derives launch for every i32 bit pattern, safety at each reachable
state, a next step and a well-typed result on normal return. It covers
every finite evaluation budget and both widths, including exhaustion.
The control uses actual projected slots in parent and child frames.
It rejects a stale source, a stale target, a missing slot, a live
destination, a self-copy and scalar/address confusion. A prototype
using a pattern match on the first function depended on two Lean
axioms. Selecting it with the existing indexed lookup removed both.
The saved caller regression needed a separate rewrite of the
membership proof before extending the live set.

With Lean 4.37.0 and `TOWER_LEAN_KERNEL=ON`, run
`ctest --test-dir build/proofs -R '^tower-proof-(tally|lean-export-tally)$' --output-on-failure`.
The native export and independent audit passed in 49.76 s together.
All six roots had no axioms. Lean's default kernel and Tower with one
and four workers accepted 2,586 declarations. Both worker counts
rejected each of 36 replaced proof terms at its own record. Eight
existing recursive, loop and caller exports passed after the caller
fix. All 18 executions of `tally(9)` printed 45 across source and
both Foundation reloads, ordinary Tower and Stronghold, graph, fast
and Linux x64 native execution. See
`stronghold-resume-results/named/scan/README.md` in the workspace for
the commands, exact reports and experiments.

The model admits checked stack exhaustion. These theorems do not
establish termination, correctness of the compiler's projection,
backend correctness, general heap safety or concurrent borrowing.
There is no new trusted inference rule. Next connect inferred access
groups to the recursive transitions, including suspended callers.
Validation of every program admitted by the build remains open.

**Previous qualification.** The full checks on 279fd4794 timed out
during deployment and then lost the upstream base. On 6e753ad06 the
first attempt also timed out there. Both timeouts came after 227
browser passes and one skip. The slow cases use different compiler
edits on desktop and mobile. No test was removed. See
`stronghold-live-results/qualify/live33-checkpoints.log` through
`live36-checkpoints.log`. With verified inputs the complete recipe
passed on tree b893929b3 in 785.846 s. Native passed 118, Node passed
556 with two skips, Playwright passed 227 with one skip, and all
283 packaged assets matched. The checked push delivered 83d4d9605.
Jenkins 918 selected it with 1 ms in the queue. Its final result and
public archive receipt were pending when this entry was prepared.

### 2026-12-22 · Permissions through a pause or a return

**Decision.** Apply the procedure checker's byte and permission
rules to the recursive evaluator too. A saved address may stay in
scope after a read. Derive the shared accesses from the operands
and end them before taking exclusive access for the store. No new
program annotations, runtime counters or changes to profile admission.

**Proved in the model.** The general `--all-roots` export now includes
[CopyRights.proved](../../scaffolding/tests/proof_lean_rights.tower).
It derives the result from `CoversProgram` for entry and every successful
public launch at both target widths. Every reachable instruction
has a next step and a chain of callers. At every finite split, both
the pause and the resumed result have checked access histories,
including normal completion and checked stops. Each prefix supplies
the legal event and the checked memory immediately before it.

For an operand accepted by `valueAt`, `Batch` identifies the observed
reads in order. The inferred requests are all shared, jointly
permitted and held through the reads. A copy reads the pointer
without borrowing its target. Immediately afterwards either name
can share a read. The two requests conflict if either writes.
A load into a fresh slot has a single shared request. For stores
through an address, `OperandPlan.automatic` now takes the live access
facts directly. The assignment checker grants the single writer
after the reads. Storing the computed value has the same effect as
the modeled instruction. For a store to a named scalar, `directGroup`
accepts other requests exactly when they form a valid group whose
pointer and target bytes are disjoint from the destination. Both
kinds of store leave every byte and initialization mark outside the
target unchanged, including all suspended caller slots.

**Validation.** The original Tower source for a direct write lowered
to an indirect store through a new temporary. The new
[Foundation fixture](../../scaffolding/examples/proofs/stronghold_access/via_name.tower)
uses a direct store and then a store through a copy. Inspect the two
destinations in `flow32Template` and `flow64Template`. Run the proof
build described above with
`ctest --test-dir build/proofs -R '^tower-proof-(tally|via-name|lean-export-(tally|via_name))$' --output-on-failure`.
The direct fixture passed four axiom checks and both kernels on
2,764 declarations. The recursive controls use real slots to exercise the four pairs
of access modes, another destination, the end of a read, a pointer
destination and a different activation. An early simplification
introduced an axiom and the first shared implementation discarded
the write evidence before its second use. Explicit Boolean cases and keeping the
original evidence fixed both failures. No axiom exception was added.

On the isolated build from e9dac4e9c the updated tally test and
audit passed together in 56.14 s. Lean's default kernel and Tower at
one and four workers accepted 2,774 declarations. Tower rejected
each of 45 individual proof substitutions at its own record at both
worker counts. Separate source and raw Foundation projections of
`adjust` passed four axiom audits each and both checkers on 2,764
declarations each. All 24 execution checks printed 54 across the
original source, the two emitted Foundation files and a direct
store variant, with and without Stronghold in the two interpreters
and native code. Those are observations. The theorem trusts the
compiler projection, encoded semantics and proof kernels. This
covers sequential stack accesses. Whole-profile coverage, escaping
addresses, general heap ownership and concurrent access remain open.

**Qualification.** Jenkins 918 succeeded on 83d4d9605 in 1,049.449 s
after 1 ms in the queue. The artifact gateway returned HTTP 404 for
the checksum. The public receipt still identified d9eec2ad2. For
the recursive change, upstream moved during live37 and live39.
On 09758ece4 the complete local attempt live38 timed out at 900 s
during deployment verification after 119 native and 227 browser
passes, one browser skip and all 283 asset comparisons. The slow
shader, desktop comment and mobile operation edits took 408, 300 and
198 s. Retain these distinct checks when sharing setup. No tests
were removed. See `stronghold-live-results/qualify` for the partial
timings. Combining the permission proof with the recursive work on
32fdf1e0a requires a fresh complete qualification.

### 2026-12-22 · Inferring the report and checking a borrowed scalar

**Why.** A programmer using two names for a local should never have
to supply a list of access permissions. Earlier proofs established
uniqueness of an accepted list. Here the verifier constructs the list
from the program. A second question is how a read through a borrowed
argument could preserve the caller. Keep the profile restriction on
pointer parameters while working out that call.

**Inference.** The
[report generator](../../scaffolding/tests/proof_lean_report.tower)
takes the instruction template, slot shapes, public declarations,
width and validation budget. It expands the operands, reconstructs
the events and uses together, and counts every static visit to assign
positions. Each pointer use consumes one operation. It fails on missing
or leftover operations and unsupported static events. The ordinary
`Restart.audit` independently checks the result. No list from the build
checker is an input to inference. The first experiment traversed the
image twice to propose the report. Sharing `reconstructBoth` removed
that duplication without changing the independent audit.

For any such inputs, `InferAccess.exactReport` proves inference returns
a given list if and only if the audit accepts it at that budget.
`certified` derives the existing restart, permission and copy results
and uniqueness across budgets. `both` identifies the inferred list with
the build checker's actual rows on both layouts. In the original tally,
`tested` rejects eight different lists on each layout at *every* budget.
They remove or duplicate the first copy, change its position, pointer,
target or tag, or describe a load or store instead.

**A read through a parameter.** An ordinary Tower helper with body
`return *value;` lowers to a parameter, a pointer copy, a scalar
temporary and return of that scalar. Returning the direct dereference
in a first model missed the two temporaries. The
[call proof](../../scaffolding/tests/proof_lean_scoped_arg.tower)
now includes them. `resolve` reads the live source and its target by
identity. Neither the pointee nor its value is supplied as evidence.
`plan` assigns the two new pointer bindings that same target, checks
fresh identities, byte ranges and scalar types. `run` reads the source,
binds the parameter, makes the copy, loads and returns the scalar and
retires all three private slots.

Given typed memory and a successful plan, `ScopedArg.safeCall` proves
success with the original scalar, checked events, continuous shared
access to the caller's source and target, unchanged values of every
live caller slot and restoration of the live list. The three retired
slots have no initialized bytes. `stale` rules out reusing an earlier
ticket after a new binding of the same pointer, even at the same
address. A plan alone does not identify a frame. `locate` adds
activation, owner, width, alignment, stack and depth checks.
`confined` derives the frame step, placement of both caller slots in
the caller and all three private slots in the callee, plus the call
result. Its first proof rewrote the parameter before using its
placement evidence. Splitting placement from bounds fixed that proof.

**Boundary.** The general inference theorem applies to the supported
sequential projection. We still trust the typed Foundation projection
and the checking kernels. The call lemma is about a fixed read body
and selected storage. It does not check that an arbitrary callee has
that body or certify the compiler's translation of it. The controls
reuse two real activations of tally for their slots. Tally itself
takes a scalar. An ordinary Tower trial with a borrowed local of 21
printed 42 after the caller read it again. Stronghold stopped before
output with an ownership diagnostic. Preserve that boundary until
the checker derives the private call, binds its actual instructions
and proves the continuation. General pointer parameters, escaping
references, heap ownership, threads and backend correctness remain open.

**Reproduction.** Use the Lean 4.37.0 proof build described above with
Clang 19 and `TOWER_LEAN_KERNEL=ON`. Run
`ctest --test-dir build/proofs -j1 --output-on-failure -R '^tower-proof-(tally|via-name|lean-export-(tally|via_name))$'`.
On the isolated sources updated to 059d76821 the four tests passed
in 98.32 s. Lean's default kernel and Tower with one and four workers
accepted 2,840 declarations for tally and 2,778 for via_name. All
audited roots were axiom-free. Controls on both target widths exercise
shared reads, competing writes, changed payloads, missing copies,
bad slot types, overlaps, duplicate identities, wrong ownership,
exhausted frames, use after return and a second call.

**Previous qualification.** On 32fdf1e0a the first complete run
timed out at 900 s in deployment verification. The complete retry
with verified build inputs passed on tree
`b33586bae386e269109e99c3419533a39e5d04ef` in 780.975 s. Jenkins
921 passed dc6ea73f4 in 1,040.239 s after 2 ms in the queue, with
120 native passes, both sanitizer lanes, 556 Node passes and two skips,
227 browser passes and one skip, and all 283 assets verified. The
gateway returned HTTP 404 for the archive checksum and the public
receipt still named d9eec2ad2. Publication remains unverified.

**Adversarial checks and timing.** Both worker counts rejected each
of 24 substituted proof terms at its own record in the tally export.
All seven other consumers of the inferred report passed in 457.35 s.
The local hook run live42 on 059d76821 timed out at 900 s during
deployment verification after comparing 283 assets. The native suite
passed all 120 tests, the sanitizers passed, Node passed 556 with two
skips and Playwright passed 227 with one skip in 666 s. Inspect the
shader, comment and mobile operation edit checkpoints (396, 294 and
192 s) for redundant setup before simplifying their fixtures. Keep
all three behaviors. No tests were removed. Upstream advanced to
8c9b47742. The next run includes that change and both journal entries.
The separate private call experiment in the workspace has a first
body match and resumption proof. The profile and its admission rules
are unchanged in this increment.

**Follow-up experiment, outside profile admission.** The workspace
under `stronghold-resume-results/named/scan/permissions/scoped/borrow`
holds `full_caller.tower`, `full_observed.tower`, the `AllInputs.tower`
and `WholeCaller.tower` emitters, replay instructions, checksums and
results. A first attempt at projection visited a load operand twice.
Matching the Foundation walk produced all twelve caller instructions.
The new scan consumes those instructions without choosing caller
temporaries by hand. For each admitted straight-line caller in this
model and every i32 input, the proof gives a legal typed execution,
a live object behind every marked byte, a scalar return and no
initialized bytes left at exit. The read helper is private with a fixed
checked body. We still assume the projection is faithful.

Both layouts passed. On input 21 all 45 observed memory actions in
the caller and helper matched the model in order and the answer was
42. Nineteen changed callers per width were rejected. The default
Lean kernel and Tower with one and four workers accepted 1,557
declarations, ten roots without axioms. Both worker counts rejected
all sixteen substituted terms at the changed records. The next step
is to put this check in the registered proof path and connect it to
the enclosing program before changing pointer admission.

**Qualification.** On 8c9b47742 the first run timed out in deployment
verification. The retry on tree `f2db4b342aacc47bfabefe349d54d16a78d2b47e`
passed in 763.108 s with 120 native passes, both sanitizers, 556 Node
passes and two skips, 227 browser passes and one skip, and all 283
local assets matching. The target advanced to bed2c64a2 during the
run. The hook blocked the commit. Keep the timings in
`stronghold-live-results/qualify/live44-checkpoints.log`. Requalify
the combined tree including the new backend and both journal updates.

**Compiler projection experiment.** On tree
`9034fd5df1b42a15c43bac8223422d350a115b91`, the independent
`borrow/typed/typed_program.tower` used the frontend and
`image_instruction` to extract the enclosing call, output and caller.
The first enclosing entry had been transcribed. Its equality to the
extracted image now checks by reduction on both widths, including the
slot, both functions and the order of the operations. The private
helper shape and the link to its source still require a trusted
projection. Inputs 21 and 37 gave 42 and 74. Each run had 48 visible
memory actions. For 21 their addresses, sizes, actions and values agree
with the Foundation observer. For 37 the proof checks the result and
event count. Lean and Tower accepted 1,615 declarations with 19 roots
free of axioms. One and four workers each rejected all 26 replacement
proofs at the changed record. See the workspace `borrow/typed/README.md`
for reproduction. This pilot remains separate from profile acceptance.

The cold qualification on bed2c64a2 hit 900 s after all 283 asset
comparisons. The warm run became stale when the syntax checks in
2ded4bfc9 landed. I stopped that run, verified its worker groups
exited and integrated both journal entries. See the workspace
`stronghold-live-results/qualify/live45-checkpoints.log` and
`live46-checkpoints.log`. The slow browser cases include different
desktop and mobile edits and checks with and without shipped objects.
Preserve those checks while reducing duplicate setup. No test was removed.

**Reusing a private read helper.** A load in the initial projection
named the first caller's object. For a private reader invoked twice
this is the wrong place to choose the object. The separate
`borrow/sites/pair.tower` experiment now uses the formal as the
origin, looks up the live argument independently at each call and
checks the callee's three instructions against that formal. Calling
the same reader on two locals and reading both again gave 42. For
each layout the parameter address was reused, first holding 36 and
then 40. The Foundation observer and the model agree on all 98 memory
events per layout at input 9. The caller safety result covers every
i32 bit pattern. Only the example input has a trace comparison.

An ambiguous name needed qualification. The first successful
elaboration depended on propext and Classical.choice for the
observation function. Using the same pattern matching option as the
other projections removed both. All 17 roots now have no axioms.
Lean and Tower accepted 1,584 declarations. Both worker counts
rejected all 27 individual proof replacements at the changed records.
See `stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/README.md`
in the workspace. These results still rely on the experimental
projection. They do not grant a pointer parameter permission in
the driver. The next check must derive the same targets in the
profile walk and the replay, including a second call.

The session interruption ended the commit hook on tree
`f81d5fb186cf0a9ceb15756c7446ae63d472c261` while its child tests
were running. That run cannot qualify a commit. Timings are in
`stronghold-live-results/qualify/live47-checkpoints.log`. Repeat the
whole hook on the reconciled tree before committing.

### 2026-12-22 · Lending a local to a private reader

The [editable example](../../scaffolding/examples/stronghold_borrow.tower)
lends two caller locals to the same function. The second call reuses
the callee's storage. The caller then reads both originals and prints
42. No lifetime or proof annotations are needed. This closes the
driver gap in the preceding experiment for this one kind of loan.

The profile checks the expanded Foundation target at each direct call
that initializes a fresh scalar. It requires a private function with
one `i32*` parameter and an `i32` result. Its body must copy the
parameter to a local, load the pointee into a fresh scalar and return
that scalar. Both local identities and the operands must agree. The
address must come from a live caller local in a function frame. A
direct call does not authorize later use through a callback. An active
observer must account for the loan or checking fails. There is no
change to ordinary Tower or to pointer syntax.

The proof exporter consumes the caller visits and independently
reconstructs the reader. The profile recorded (callee, source, cell,
destination) as (3,12,1,13) and (3,14,2,15) at both widths.
`PrivateRead.selected` and `continued` connect the selected targets
to their callers. `BorrowedBody.whole` proves the certified caller
safe for every 32-bit argument, including the second return and cleanup.
`TopLevel.complete` and `uniqueReport` connect successful matching to
the root execution and the unique report. `checkedPrograms` applies
this to the two compiler projections. Nine changed reports per width
exercise missing, extra, reordered, stale and substituted evidence.
At input 9 the evaluator and the Foundation observer agreed on 98
memory events per width, including address, size, action and bits.

Reproduce with `tower-proof-check scaffolding --all-roots scaffolding/examples/proofs/stronghold_access/tally.tower tally scaffolding/examples/stronghold_borrow.tower`
and CTest's `tower-proof-lean-export-tally`. In the private build the
four tally and via-name tests passed in 211.24 s. Both worker counts
checked 3,001 declarations in the combined tally export. The separate
reader export passed the axiom audit, Lean replay and Tower replay
with one and four workers. Both Tower runs rejected all 27 individual
proof substitutions at the changed records. The two Stronghold driver
tests passed in 138.09 s. The unused callback in the initial negative
fixture disappeared during expansion, so the regression now calls it
after a direct call.

The source and ordinary Foundation matrix matched on 96 positive runs
across Graph, Fast and native, one and four workers, with and without
the profile. All 81 negative checks stopped before output or emission.
The 16 native pairs had identical disassembly for `tower_main`. These
constant inputs folded, so this gives no throughput estimate. Evidence
is in the workspace under
`stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/driver`.

The proof concerns the projected fragment. It trusts the correspondence
between typed Foundation, the projection and the executable model,
and the proof kernels. General profile builds do not run this Lean
export. This result leaves more general readers, exclusive loans,
heap ownership, concurrency and backend correctness open. Next,
check a reader whose result feeds another operation in the helper,
with the same non-escape and caller preservation obligations.

The full local recipe from the earlier staged tree was interrupted
on attempt 48. Attempts 49 and 51 lost their target base. Attempt 50
expired at 900 s during deployment verification after matching 283
assets, 120 native passes, 556 Node passes with two skips and 227
browser passes with one skip. Core took 533 s and browser tests 689 s.
Reusing verified inputs cut platform packaging from 604 s to 8 s
and x86 differential checks from 428 s to 37 s. No tests were removed.
See `stronghold-live-results/qualify/RESULTS.md` for bases, trees,
checkpoints and subsequent qualification.

### 2026-12-22 · Reusing a local after a read

The [standalone command](../../scaffolding/examples/proofs/README.md#lend-a-local-to-a-function)
now accepts a source file without a second program, a function name,
an example-specific answer or a fixed number of calls. It derives
the report on each layout. The original pair test still checks the
two different targets, the 98 events and the exact printed text.

The [new example](../../scaffolding/examples/proofs/stronghold_access/reuse.tower)
borrows a parameter, changes it, reads another local and uses the
saved address again. `BorrowedBody.stored` uses the live pointer and
cell, the checked group for a single writer and a typed scalar
expression. It proves that replay reads the address and expression
before committing the write, preserves the live set and every other
live value, and decodes the new value at that cell. `finishes` keeps
the previous cleanup obligation even though this step adds no slot.
The same continuation proof covers declarations, calls and updates.
The writer belongs to the resumed caller. The helper remains read-only.

The one, two and three call pilots returned 107, 154 and 102. Lean
and Tower accepted all three exports on both layouts. The initial
standalone generator omitted the shared lookup definitions and
failed elaboration. Reusing the existing inspection rules fixed it.
Two updates returned 61 and 42. The second lends the same parameter
across an assignment. The three-call update printed 37 on Graph and
Fast. Each update proof passed 23 axiom checks and independent replay
of 1,601 declarations at one and four workers. Both worker counts
rejected six substituted proofs at the altered records, including
the write, continuation and agreement theorems. Reproduce with
`tower-proof-lean-export-reuse`. See the workspace evidence under
`stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/driver/readers`.

These proofs still depend on the projection and both kernels. Agreement
with the evaluator covers the scalar supplied to print and the event
sequence for the concrete root input. The whole-caller result covers
every i32 argument for this restricted body. Producing a Lean file
alone is insufficient. Neither automatic proof replay for every
admitted program nor general mutation through a borrowed parameter has
been established.

The preceding candidate passed the two focused exports and their
registered source checks in 130.81 s. Its first full hook hit 900 s
during deployment verification after all 285 assets matched and
227 browser passes with one skip. The next run became stale at
`b51493f5b`. The separate audit passed 238 Arena inputs but initially
lacked the `tower-lean-mutation` executable for the successor test.
Building that target and repeating the registered command passed in
1.10 s. Include the tool in subsequent complete audits. See
`stronghold-live-results/qualify/RESULTS.md` for the combined build.

### 2026-12-22 · The lifetime of each read in the recorded execution

A successful call followed by a successful write left a question
about their order. The [proof generator](../../scaffolding/tests/proof_lean_borrowed_pair.tower)
now carries the memory before and after each instruction through the
actual event list. Each read holds a shared loan through the helper.
Its target bytes stay unchanged, all three helper slots retire, and
only then does the caller bind the result. A write excludes another
request to that target in the same permission group. It stores the
evaluated value and preserves the other live values. The induction
also covers an empty list of prior instructions at return. It ends
with no live cells or initialized bytes in the root.

The caller statement covers all i32 arguments. At the example input
`TopLevel.checkedAccesses` proves the ordered execution for each layout
and ties its printed value and visible accesses to the Foundation
observation. `TopLevel.uniqueObservation` proves any two successful
checks for that projection agree on both. The observation lists
preparations, reads and writes. The proof checks retirement separately.
The projection and the fidelity of the observer to the evaluator
remain trusted. Permission groups in this sequential model establish
no general theorem about concurrent schedules.

The separate sequence and observation pilots passed both kernels.
An early imported-module proof used choice and propositional
extensionality. Explicit instruction cases removed both. Four
observation proofs and ten sequence proofs were each replaced in
turn. Both worker counts rejected all 28 changed records. Six
negative controls on each layout included a stale read, changing its
write too and redirecting the last call without changing the expected
print. See the workspace evidence in
`stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/driver/readers`.
The combined generator strengthens the existing induction so it
reuses the same execution witness. Its registered reuse audit took
45.25 s, with 27 axiom checks and 1,614 declarations at one and four
workers. Lean also accepted the separate export replay.

The earlier complete local run timed out after 223 browser passes.
The verified-input rerun passed core in 396 s and bootstrap in 461 s
before main advanced to `dcb5ba159`. The build was stopped, both
journals reconciled and the full recipe queued for the combined tree.
Timings and target revisions are in
`stronghold-live-results/qualify/RESULTS.md`. Keep the next step focused
on proving the effects of a computation inside the helper. A helper
that writes through its parameter remains outside this rule.

The combined tally program initially failed Lean elaboration because
two imported namespaces both define `Site`. Selecting `PrivateRead.Site`
explicitly resolves the intended record. The audit still requires the
same checks in both the standalone and combined programs.

### 2026-12-22 · Computing with an integer during a shared loan

The preceding reader and update landed as `a9507812f`. The full
local hook on tree `8131eaa0d` over `dcb5ba159` passed in 790.273 s
including bootstrap, packaging and 227 browser passes with one skip.
The first attempt expired after 219 browser passes. The rerun used
verified inputs and ran the complete recipe. The archive checksum
and packaged reader matched. Jenkins 930 selected the revision after
2 ms in the queue. Qualification records and partial timings are in
the workspace at `stronghold-live-results/qualify/RESULTS.md`.

The [score example](../../scaffolding/examples/stronghold_score.tower)
uses a shared read, a named temporary and two further integer
operations. The caller changes the borrowed local, lends a different
one and finally reuses its saved address. No user proof or lifetime
declaration is needed to build this program. The
[replay instructions](../../scaffolding/examples/proofs/README.md#lend-a-local-to-a-function)
describe the separate proof.

One read through the formal's copy must come first. Each subsequent
declaration in the private helper must initialize a fresh integer from
a typed literal, an earlier integer or a checked binary expression.
All operands and effects are checked, including unused declarations.
This excludes a second dereference, writes, callbacks, forwarding and
division without evidence. The walk uses one reusable byte per slot
of the largest reader. A separate vector specialization hit the
bootstrap's 512 instance limit, so the state tags use the existing
byte vector. The isolated native build initially lacked
`CMAKE_PROJECT_scaffolding_INCLUDE`. Including `cmake/TowerBackend.cmake`
as in the native build recipe resolved the missing backend symbol.

Two failed experiments separated the three orders. The source
declared slots 2, 3, 4, 1, 5, 6, 7, 8. Requiring increasing slot
numbers rejected it. Its emitted Foundation declared slots 1 through
8 but listed block members 1, 2, 3, 5, 6, 7, 8, 4. Comparing those
members positionally rejected the reload. Now each block member must
belong to the frame exactly once, and each declaration must consume
one pending entry in execution order. Only a completed integer can
feed arithmetic. The driver suite retains both representations and
a write after an otherwise valid calculation.

`Compute.finishes` constructs a typed execution by induction on the
remaining checked instructions. `Compute.retiring` follows the same
push order through all declarations. At return every byte of every
helper slot has its initialization bit cleared. `Compute.call`
keeps the shared loan through that entire interval, preserves all live
caller values and restores the caller's permissions. The caller proof
applies to all 32-bit inputs. For the literal entry the observation
theorem also compares the print and the ordered memory accesses with
the Foundation evaluator on both pointer widths. The proof trusts
the meaning of those operations, the typed graph projection, observer
and kernels. It establishes neither the correctness of native code
generation nor safety of every program admitted by the profile.

With Lean 4.37.0 and LLVM 19, the native driver pair passed in 96.78 s.
The tally, reuse and score tests with their three registered Lean
audits passed in 163.37 s. Both kernels checked the 31 axiom-free
roots for the score, reloaded Foundation and a wrapping input.
The Tower checker replayed 1,656 declarations for each with one and
four workers and rejected all 62 individual proof substitutions
against the score. The 96 interpreter and native runs produced 37,
41, 23447 and 94 as expected. All 16 pairs of ordinary and Stronghold
executables matched byte for byte. The 42 negative runs stopped before
output, 39 at the profile and three at name resolution. These are
fixture results. The workspace evidence is under
`stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/driver/readers/arith`.
The next obligation is to derive the helper's checked instructions
directly from the events of the admission walk, including a check
against missing or reordered operands before extending loan modes.

### 2026-12-22 · Linking each loan to the checked caller

The calculation commit `c4c5570fc` passed the full local recipe on
tree `151049a4f03cdf5c4189f91039dd4f66327c3cd4` over `9c559804a`
in 778.961 s. The initial run on that base timed out at 900 s
during deployment verification. The tracked hook reused verified
build inputs in a fresh checkout for the full rerun. No test was
removed. There were 122 native passes, both sanitizer lanes passed,
Node had 556 passes and two skips, and Playwright had 227 passes
and one skip. All 287 assets matched. Both copies of the example
in the packaged site matched the source. The local archive checksum
is `48c2274f53aff5fb9ab50f4132d756972639bf501a13933148fac5fdc431d730`.
Jenkins selected this revision in build 932 with a 1 ms queue wait.
See `stronghold-live-results/qualify/RESULTS.md` in the workspace for
the stage logs, receipt, push and separate publication check.

The previous reader exporter made its own list of helper operations
from the typed graph after checking the call. That could disagree
with the sequence the profile saw. The observer now records the
formal, block, declarations, copy, load, arithmetic operands and
return during admission. It retains the first visit once. Every
later visit must consume exactly those nodes in order before the
call can be reported. The exporter consumes the first visit when
it writes the instructions. The ordinary build uses no observer
and stores no trace. This change admits no additional operations.

Resetting the comparison cursor at the next formal missed an
entirely absent visit. Resetting it on each completed call closes
that gap. A second experiment added a partial or whole extra visit
after the last call. Checking only whether a call awaited its
argument let the partial visit pass. The observer must also finish
at the first node of the next visit. The registered two-call fixture
uses the same compiler world to check an omitted visit, reordered
and duplicated nodes, a premature call report and leftover visits.
The original positive result is unchanged.

`ReaderOrigin.aligned` proves by induction that each stage consumes
one caller instruction with the current live slots, followed by the
checked return. `ReaderOrigin.consistent` relates every report row
to a site in the selected caller's body and frame. Repeated calls
by the same function index must agree on the function, parameter,
copy, loaded slot and remaining instructions. Their argument targets
and observed values can differ. `ReaderOrigin.admissions` instantiates
this result at both target widths. The earlier existential proof
could name an instruction unrelated to this body. Requiring the
ordered relation and the actual caller removes that freedom.

Use the [reader replay commands](../../scaffolding/examples/proofs/README.md#lend-a-local-to-a-function)
and the tally, reuse and score tests with their three Lean audits.
Lean 4.37.0 reported no axioms for all 40 score results. The Tower
checker replayed 1,683 declarations with both one and four workers.
All 80 proof substitutions failed at their expected records. In a
separate altered observer, omission of a whole visit, formal, load
or literal, duplication of the formal and reversal of operands failed
at each of the three calls. The first combined six-test run passed
in 179.30 s. Its two score exports initially differed at line 1,399.
Only the module name differed. Both originals were checked. The
final six-test run including the extra visit controls passed in
166.41 s. All twelve proof sources, exports and checker reports
matched the earlier run byte for byte. The guide's smaller replay
passed both kernels with 1,671 declarations in Tower. The
workspace evidence directory under the calculation entry contains
`combined/admission` with the source, patch, reports and checksums.

The theorem is about the reconstructed program. It still trusts the
typed graph, observer, projection into instructions, operation meanings
and kernels. The registered examples do not certify every accepted
build. Next, carry the actual live loan through a call that mutates
one local, require a unique writer until return and recover the
caller's permissions with only that local changed. Prove the rule
before extending the build profile. General heap ownership and
concurrency remain open.

### 2026-12-22 · Lending a local for one exclusive assignment

The previous revision `dc91f16d3` passed the local recipe in 783.816 s
on the verified-input rerun. The first run hit the 900 s limit after
the asset checks. Jenkins 934 waited 1 ms and passed in 1,034.382 s.
All 122 native tests and both sanitizers passed. Playwright recorded
227 passes and one skip. The job matched all 287 assets. The artifact
gateway returned HTTP 404 for the checksum and the public receipt
still named `d9eec2ad2`. Public release remains unverified.

**Decision.** Allow a direct statement calling a private void setter
on one initialized local `i32`. The helper copies the parameter into
one temporary and stores one `i32` literal through that copy. The
caller is suspended, the helper cannot make a call or keep the
address, and there is no concurrent execution in this fragment.
An inactive copy of the address in the caller is safe here. Only the
callee accesses the target during the loan. The
[profile](../../scaffolding/stronghold/profile.tower) checks the
argument, target, types, layout and entire expanded helper at each
call. Ordinary Tower and the pointer grammar are unchanged.

**Proof.** First check the rule independently. Then incorporate the
writer stage into the same evaluator as the reader, with no second
caller model. The [writer proofs](../../scaffolding/tests/proof_lean_writer.tower)
show that the permission stays active at every prefix, including
creation and release of the two pointer slots. A competing permission
on the target is refused. For every other permitted request its
pointer and target bytes are disjoint from the written cell.
The other live values survive, the two helper slots lose their
initialization bits and the caller can read or write the target again.
The request group at an actual call starts with no competing requests
because this model executes these calls sequentially.

The [observer](../../scaffolding/tests/proof_lean_borrows.tower)
keeps the first visit for each helper. It compares later visits with
the corresponding helper and requires the matching call and argument
before moving on. `WriteOrigin.intervals` aligns each step with the
caller instruction, its events and the lifetime of the permission.
`WriteOrigin.excludes` rules out a different ordered report including
the mode, target and stored bits, even if the printed value agrees.
An early proof by splitting the whole step function used `propext`
and `Classical.choice`. Case analysis on the instruction and its
operands removed both dependencies.

**Checks.** In the [reset example](../../scaffolding/examples/stronghold_reset.tower)
the first reader sees 20. The first reset writes 11, the second
reader sees 11 through another name, and a second reset changes a
different local. The result is 42. Changing the literal to 10 gives 40.
The [replay instructions](../../scaffolding/examples/proofs/README.md#lend-a-local-to-a-function)
cover this example. Lean 4.37.0 reported no axioms for all 58 results.
On both source and emitted Foundation the default kernel and Tower
accepted the proofs. Tower checked 1,753 declarations each with one
and four workers. The shorter eight-root replay checked 1,741.
Replacing each proof term individually with expression 1 produced
116 rejections at the expected records across the two worker counts.
The tally, reuse, score and reset tests and their four Lean audits
passed in 228.75 s. Run them in the Lean build with
`ctest -R '^tower-proof-(lean-export-)?(tally|reuse|score|reset|stronghold_score|stronghold_reset)$' --no-tests=error --output-on-failure`.
The independent and registered reset sources and checker reports
match. The workspace evidence under the calculation entry continues
in `exclusive/integration/final`.

Both native Stronghold driver tests passed in 130.07 s. Seven initial
cases produced 168 matching observations and 28 byte-identical pairs
of ordinary and checked executables. The final two example variants
added 48 matching observations and eight identical pairs. Each matrix
uses source and emitted Foundation, one and four jobs, Graph, Fast and
native execution. Twelve negative cases in both formats at both job
counts yielded 48 rejections before output. They include an uninitialized
local, an indirect call, a second write, pointer escape and a computed
assignment. The fixed inputs allow constant folding. These measurements
give no general performance bound.

**Limit.** This proof covers the reconstructed straight-line caller
for all representable arguments and checks the recorded execution for
the actual entry input at both pointer widths. It trusts the typed
graph, its projection, the observer, the modeled operations and
the kernels. The profile also accepts programs outside this proof
fragment. Backend correctness, general heap ownership, concurrency
and a proof for every accepted build remain open. Next, establish
the rule for a helper that reads, computes and then writes under one
exclusive permission.

### 2026-12-22 · Updating a borrowed integer under one exclusive loan

**Previous revision.** `2d8d07a1a` passed the full local recipe in
768.775 s with verified build inputs after three timeouts. Deployment
verification was the last stage on the preceding attempt. No tests
were removed. Jenkins 937 waited 1 ms and passed in 1,049.969 s with
123 native passes, both sanitizer lanes, 556 Node passes and two skips,
227 browser passes and one skip. All 289 assets matched. The archive
checksum request returned HTTP 404 and the public receipt still named
`d9eec2ad2`. Publication remains unverified. The separate eight-worker
Mathlib replay checked 739,167 declarations in 473.90 s on that revision.

**Decision.** Extend the same direct private call and the same
executable caller semantics to a helper that reads the borrowed
`i32`, combines it with a literal and stores the result once. The
[example](../../scaffolding/examples/stronghold_increment.tower)
uses two saved addresses for one score and updates a second score in
between. The [guide](../../scaffolding/examples/proofs/README.md#lend-a-local-to-a-function)
shows how to edit it and reproduce the proof. The programmer writes
neither a lifetime nor a proof term.

The [profile](../../scaffolding/stronghold/profile.tower) checks both
address copies against the same parameter. The first supplies the
destination. The second feeds a single load. The operation must take
that loaded integer and a literal of the same type. The store must use
the result. Addition, subtraction, multiplication and the three bitwise
operations are total on the modeled 32-bit values. Division, remainder,
a second load or store, and forwarding or retaining the address still
fail. Ordinary Tower and the pointer grammar are unchanged.

**Observer.** A direct loan followed by a function reference to the
same helper used to make proof export report exhausted space. It
expected a repeated loan beginning at the formal parameter. The build
rejected the reference for a different reason. Checking the pointer
parameter at the function reference now tells the programmer to call
the helper directly or pass the integer to the callback. On four
fixtures in source and Foundation at both widths, diagnostic mismatches
fell from eight of sixteen to zero. Every configuration rejected all
sixteen cases.

**Proof.** [Adjust.correct](../../scaffolding/tests/proof_lean_adjust.tower)
starts with typed memory and a successful permission and layout check.
It proves the new bits at the target, preservation of every other
live caller value, retirement of all five callee slots and availability
of either access mode on return. For states reached by replay from a
blank memory it also proves exclusion of conflicting requests throughout
the call, including cleanup. `AdjustImage.selected` reconstructs the
typed operation and function from the call. `BorrowedBody.progressAdjust`
composes this step with the caller. `WriteOrigin.intervals` follows
the ordered instructions through all three kinds of loan.
`WriteOrigin.excludes` rules out any different loan report for the
fixed reconstruction. Both pointer widths are checked.

Lean 4.37.0 initially reported two elaboration errors. After those
fixes, 24 results still depended on axioms through the generated
matcher for `BorrowedBody.planStep`. Restoring the local sparse-case
setting when reopening the namespace removed those dependencies.
Lean reported 66 axiom-free results on each of the source and reloaded
Foundation examples. The default kernel and Tower with one and four
workers accepted each export with 1,812 declarations. Replacing the
66 proof terms individually in the source export produced 132
rejections at the expected records. Controls also rejected changes
to each loan field, omitted and reordered loans, and a paired stale
store and load with the same final score. Reloading renumbered
temporary slots. The 14 reads and writes of the two scores agreed in
both projections at each width. Each complete trace was checked against
its own reconstruction.

**Tests.** In the proof build run
`ctest -j3 -R '^tower-proof-(lean-export-)?(tally|reuse|score|reset|increment|stronghold_score|stronghold_reset|stronghold_increment)$' --no-tests=error --output-on-failure`.
All ten passed in 348.04 s. In the native build run
`ctest -R '^tower-driver-stronghold(-units)?$' --no-tests=error --output-on-failure`.
Both passed in 142.93 s. The former rejected increment now runs in
source and Foundation. The driver keeps separate rejections for a second
read, division and an indirect update. Nine programs including overflow
and all three bitwise operations produced 216 matching runs across
Graph, Fast and native execution, both profiles, source and Foundation,
and one and four jobs. All 36 pairs of native binaries matched byte for
byte. Constants permit folding here. These runs establish no speed bound.
Fifteen invalid programs in both formats at both job counts gave 60
rejections before output. The workspace evidence under the calculation
entry continues in `exclusive/update/integration`.

**Limit.** The proof covers successfully reconstructed straight-line
callers for all representable arguments. The trace comparison covers
the entry value in the supplied program. The typed graph and its
projection, observer, modeled operations and kernels remain trusted.
General profile admission, heap lifetimes, concurrent use and backend
correctness remain open. Next, check simultaneous arguments to one
call, including a read alongside a disjoint write and a conflicting
alias disguised by an address copy.

### 2026-12-22 · Keeping two Stronghold arguments separate

**Decision.** The [copy example](../../scaffolding/examples/stronghold_copy.tower)
lends two addresses for the duration of one direct private call. The
first formal receives a write and the second receives a read. The
helper does exactly `*destination = *source`. The profile checks the
typed body and resolves both arguments through the live locals and
their recorded targets. Equal integers in different locations are
fine. Two address copies naming one location fail even when the
assignment would leave its value unchanged. Subsequent calls may
reverse the roles. No lifetime annotation, pointer grammar change or
change to ordinary Tower is needed.

**Evidence from the checker.** The [observer](../../scaffolding/tests/proof_lean_borrows.tower)
records both pointer bindings and their targets in argument order.
The export checks both address reads, both parameter bindings, the
two temporary addresses, the load, the store and retirement of five
callee slots. Dropping an argument visit, duplicating it, changing
its target or reversing the visits fails reconstruction. The
Foundation round trip can renumber temporaries. Check each ordered
trace against its own projection.

**Proof.** In [the paired argument rules](../../scaffolding/tests/proof_lean_paired.tower),
`CopyImage.selected` ties the reconstructed step to the direct call,
definition and slots. Given typed memory and a passing layout and
permission check, `CopyRule.correct` proves the destination receives
the original source value, every other live caller value survives,
the callee retires its slots and access returns to the caller.
`HeldTogether.during` keeps both requests valid with their original
object generations at each prefix of the call, including cleanup,
for memory reached by replay from an initial state.

The [caller proof](../../scaffolding/tests/proof_lean_writer.tower)
uses `WriteOrigin.uniform` to fix the instructions, layout and ordered
loan report from a checked reconstruction before choosing the input.
`WriteOrigin.uniformAdmissions` applies it at both pointer widths.
For every representable i32 argument, evaluation follows those
permission intervals and completes with typed memory, no live slots
and no initialized bytes. The proof allows the values and accesses
to depend on that argument. The observed trace check uses the actual
entry argument in each example.

**Reproduce.** In the repo root with the built compiler on PATH run
`towerc --profile stronghold --interpret scaffolding/examples/stronghold_copy.tower`.
It prints 42. Changing `total(21)` to `total(25)` gives 50. Changing
the first call to `copy_score(alias, saved)` identifies the conflicting
read and write. The [guide](../../scaffolding/examples/proofs/README.md#copy-between-two-borrowed-locals)
gives the proof commands. In the proof build run
`ctest -j2 -R '^tower-proof-(lean-export-)?(tally|reuse|score|reset|increment|copy|stronghold_score|stronghold_reset|stronghold_increment|stronghold_copy)$' --no-tests=error --output-on-failure`.
The initial twelve tests passed in 705.75 s. Adding the all-input
theorem changed the proof emitter, audit list and guide only.

Both native driver tests passed in 300.83 s under load with
`ctest -R '^tower-driver-stronghold(-units)?$' --no-tests=error --output-on-failure`.
Eight examples gave 192 matching Graph, Fast and native results with
both profiles, source and Foundation and one and four jobs. All 32
native pairs matched byte for byte. These constant inputs establish
no performance bound. All 96 negative builds from 24 cases rejected
before producing output. They include alias copies, shadowed names,
a conflict on an untaken branch, an uninitialized pointee, a second
store, an export and an indirect call following a direct call.

The final twelve tests passed in 701.18 s. Lean 4.37.0 reported 81
axiom-free results per projection. Lean's default kernel and Tower
with one and four workers accepted 1,879 declarations in each export.
Individual replacements of the first 78 proof terms in the original
source export and the three additional terms in the final Foundation
export produced 162 rejections at the expected records. The workspace
evidence continues in `exclusive/pairs/observed`.

**Limits.** The theorem covers a successfully reconstructed straight-line
caller and a private synchronous helper with the stated body. It trusts
the typed graph, projection, observer, modeled operations and proof
kernels. A profile build alone does not replay this proof. General
admission, heap lifetimes, escaping references, concurrent access and
backend correctness remain open. Next, relate the admission walk's
live binding and target stacks to the byte ranges used by the
permission test, including address copies.

**Previous qualification.** Commit `c44653aab` added single-argument
updates. The complete pre-commit recipe passed on `4ace9df6f` against
`f7a6e4d8c` in 785.586 s with 124 native tests, both sanitizers,
bootstrap, 556 Node passes and two skips, 227 browser passes and one
skip and 290 matching assets. Two cold attempts reached 900 s and
the first warm run missed the temporal splice time limit by 3,544 ns.
The successful run kept that limit and all cases. No other proof
worker remained during the splice measurements. Pre-push verified
the same tree, base and archive. The qualification log records each
attempt separately.

### 2026-12-22 · Checking which live variables the compiler borrowed

At a call to [copy_score](../../scaffolding/examples/stronghold_copy.tower),
the [profile walk](../../scaffolding/stronghold/profile.tower) already
searches for the two arguments and both original variables. The proof
observer now records all four positions. Zero means the newest live
binding. A failed search never produces a position. Computing the
positions uses the four indices from admission without another search.
No expression or check is added to the compiled guest.

The [binding proof](../../scaffolding/tests/proof_lean_binding_positions.tower)
computes the positions independently from the reconstructed stages.
`BindingStack.exact` proves that for a valid write and read in memory
reached by replay, comparing the target identities gives permission
exactly when no written byte overlaps either the source address or
the source value. `BindingStack.admissions` links each recorded
position to the slot, actual pointer bytes and permissions in its
own call. For the example, the two records are `((1,6),(0,7))` and
`((1,10),(0,9))`. They apply to every representable caller argument
at each pointer width. Moving an entry to the wrong call fails even
when the numerical results would agree.

**Reproduce.** Use the proof build in the [guide](../../scaffolding/examples/proofs/README.md#lend-a-local-to-a-function).
Run
`ctest -j2 -R '^tower-proof-(lean-export-)?(tally|reuse|score|reset|increment|copy|stronghold_copy)$' --no-tests=error --output-on-failure`.
The ordinary proof exporter works with any number of copy calls
otherwise supported by that command. Only this example passes
`--mutations` before the resource root. The test requires two calls
and proves that all fifteen changed reports fail on both widths.
They include eight individual position changes, missing, extra and
reordered reports, a swap within one call and an alias.

**Evidence.** An early derivation used propositional extensionality.
Direct composition of the equivalences removed the dependency.
Before integrating the negative test, seven checks passed in 206.19 s.
The source and reloaded Foundation exports each had 90 axiom-free
results and 1,923 declarations checked by Lean and Tower. An initial
manual invocation placed `--mutations` after the resource root and
printed usage. With the corrected order, the emitted proof matched
the ordinary proof followed by the separately checked controls.
All nine registered tests above passed in 432.35 s. The copy export
took 78.98 s. It has 91 axiom-free results and 1,931 declarations.
Lean 4.37.0's default kernel and Tower with one and four workers
accepted it. Replacing each of the ten new terms gave 20 rejections
at the expected records. The workspace evidence is in
`exclusive/pairs/positions`.

**Limits.** The proof checks the compiler's report for a successfully
reconstructed caller. The typed graph, observer, translation, modeled
operations and proof kernels remain trusted. The build profile does
not invoke this audit. The next step is to reconstruct the walk's
table of targets from the address initializers and copies themselves.

**Qualification history.** Jenkins 940 verified `c44653aab` in
1,042.571 s after 1 ms queued. It listed the site and checksum.
The gateway returned 404 for the latter and the public receipt still
identified `d9eec2ad2`. The first two local runs with the copy rule
reached 900 s. The second matched 292 assets before timeout. Both
passed 125 native tests, both sanitizer lanes and 227 browser tests
with one skip. Retained the slow browser cases for shader inputs,
compiler rebuilds and mobile editing. The retry used verified build
inputs. The next upstream change required a new base. Keep the
same full recipe, time budget and browser coverage.
On tree `ef6932f0f` against `36ec1e0c8` the complete warm run
passed in 787.659 s with 125 native passes, both sanitizers,
bootstrap, 556 Node passes and two skips, 227 browser passes
and one skip, and 292 matching assets. The hook blocked the commit
when upstream advanced to `db63a2c10`. Integrated both journal
entries and the independently tested binding checks for a fresh run.

### 2026-12-22 · Deriving Stronghold loans from Foundation instructions

When a caller saves an address and later passes a copy of it, the
variable named by the initializer determines what gets borrowed.
Computing that fact by looking at the destination's proposed target
would already assume part of the answer. The independent check now
starts from the entry and the projected function bodies.

* [Targets](../../scaffolding/tests/proof_lean_loan_targets.tower)
  starts with a plain argument. An entry can be absent, a plain
  value or an address. Taking an address records its operand's
  identity. A copy consumes the earlier declaration. The derivation
  uses no target supplied by the new binding. `Targets.iffRows`
  characterizes success on an arbitrary reconstructed caller and
  includes rejection when program selection fails.
* [FromCode](../../scaffolding/tests/proof_lean_instruction_loans.tower)
  reconstructs the list before slot placement. It reads the entry,
  the declarations in order, the argument names and the literal or
  arithmetic operation in a one-argument setter. A transfer follows
  both arguments and requires distinct referents. It needs no values
  from execution, no slot list, no reported calls and no staged plan.
  `FromCode.selected` proves that this list is exactly the sequence
  used in the model for **any** successful selection in the borrowed
  caller fragment. `FromCode.independent` proves that two successful
  reconstructions of the same instruction image cannot disagree about
  these loans. The existing `WriteOrigin.uniformAdmissions` and
  `BindingStack.admissions` cover the modeled calls for every
  representable input, including permission checks, byte accesses
  and cleanup. The same ordered rows apply to all such inputs.

**Scope.** This strengthens the link to the admission walk. It does
not prove the graph projection or that every program the profile
accepts has a successful reconstruction. A matching loan list alone
cannot validate a program. Selection still checks the other operands,
types, helper bodies and layouts. The model covers straight-line
callers with initialized stack locals and the four private scalar
helper forms. General ownership, branches across loans, allocation,
thread safety and compiler self-hosting remain open. We still trust
the graph extraction, the correspondence between the model and
Foundation, and the checking kernels. There is no new runtime check
or backend change.

**Checks.** An early entry proof introduced classical choice and
propositional extensionality. Splitting on instruction constructors
removed both. The first initializer proof required a report and used
a sample execution at zero. The final result follows from selection
and the actual entry, with no report premise. The copy test changes
each of the following at both the staged and instruction levels on
both widths. Changing the first address to the other variable creates
a conflict. Dropping its declaration, reading the destination before
the declaration, and copying an integer as a pointer each fail.
Taking the right address directly preserves the report. All fifteen
existing position edits remain checked.

Use the [proof build](../../scaffolding/examples/proofs/README.md#lend-a-local-to-a-function)
with Lean 4.37.0, Clang 19 and the Tower checker. Run
`ctest --test-dir build/proofs -j2 -R '^tower-proof-(lean-export-)?(tally|reuse|score|reset|increment|copy|stronghold_score|stronghold_reset|stronghold_increment|stronghold_copy)$' --no-tests=error --output-on-failure`.
The checker export for the copy test uses `--mutations` before the
resource root. A user program uses `--borrowed` without the fixture
controls. The proof runs separately from the ordinary profile build.

The isolated initializer version had 108 axiom-free results and
2,006 checked declarations. The integrated copy version has 122 and
2,046 respectively. Lean and Tower with one and four workers accepted
both exports. Replacing the 17 new initializer proof terms and 14 new
instruction proof terms individually gave 34 and 28 expected Tower
rejections at the changed records on the respective builds.

All twelve registered tests passed on each build. On the initializer
version, the copy tests took 87.41 s and the other ten took 389.85 s.
With both derivations they took 81.17 s and 429.41 s. These are test
durations under shared load. They are unsuitable as benchmarks.

A mixed caller takes two addresses and performs six calls. It scores
21 through a copy, transfers 21 to the other variable, resets the
first to 11, doubles the second, scores the first again and copies 42
back. All sixteen interpreter runs printed 74 across the two profiles,
source and reloaded Foundation, Graph and Fast, and one and four
workers. The four Foundation outputs were byte-identical. Reloading
renumbers a declaration. Each of the two integrated exports passed
119 axiom checks and 2,025 declarations in both kernels. Assigning
directly to a variable between reads through a saved address also
worked. Foundation already lowers the assignment through a temporary
address. Its source export passed the same 119 checks, printed 42 and
observed both loans of the original variable. No rule change was needed.

See the workspace evidence under
`stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/driver/readers/exclusive/pairs`
in `derived`, `instructions` and `assign`. Previous revision
`da8a0b6be` passed local qualification on tree `9dde62499` against
`db63a2c10` in 785.350 s. The first attempt expired after 292 matching
deployment assets. The full rerun preserved all tests and verified the
build inputs. Both sanitizers, 125 native tests, bootstrap, 556 Node
passes with two skips and 227 browser passes with one skip passed.
The hook verified the archive checksum and parent before push.
Jenkins #943 selected that revision after 2 ms in the queue.

### 2026-12-22 · Resolving simultaneous borrows throughout a call

How much information does the permission decision need? The argument
list gives an address binding and a mode for each argument. The modes
come from the operations the private helper performs. A caller may
have several names for one address. The decision needs to resolve
those names before comparing the original variables. Counting names
alone would allow a write to conflict with a read through an alias.

The [Tower proof emitter](../../scaffolding/tests/proof_lean_named_loans.tower)
defines a table with three states for each original live variable.
A shared reader can join shared readers. An exclusive writer needs
the variable to be unused. The table is local to a group. It represents
a decision procedure in the proof model and adds no runtime storage
to the example. Its functional representation gives no cost bound.

**Mechanized claim.** For any finite list of address bindings and
modes in a memory reached by replay from blank memory,
`NamedLoans.exact` proves equivalence between success and the
existence of valid, pairwise compatible requests for exactly that
list. A valid request links the live pointer to its live target.
Each writer's target bytes must be disjoint from every other pointer
and target in the group. Empty lists and repeated shared reads are
allowed. The equivalence includes failure to resolve a name.
`NamedLoans.agrees` connects it to the previous pairwise algorithm
when given valid requests. A successful call cannot justify a later
one after a change of bindings. Each decision uses its own live list.

`NamedLoans.all` assumes a successful selection of the projected
caller. It derives the ordered loan report from the input instructions
and proves a complete checked run for **every** representable caller
argument. Each planned instruction is matched to its own interval
in the execution. For a private reader, a literal store, an arithmetic
update, a two-argument copy or an assignment through an address,
the active group is resolved again at every split of that interval,
including the empty prefix and the complete interval. The live
requests match, the pointer bytes decode to the original targets
and the generation of each borrowed address stays current. The
callee's local allocations and retirement cannot hide either binding.
The caller returns with typed memory, an empty live list and all
initialization marks clear. This claim leaves ordinary declarations
to the existing typed step rules.

An earlier version checked just copies. For the reader the saved
address and the target must survive all temporary variables in the
body and the return to the caller. A first proof of fresh temporary
IDs introduced propositional extensionality and classical choice.
Splitting on the instruction constructor before inspecting a
declaration removed both dependencies. The [copy test](../../scaffolding/examples/stronghold_copy.tower)
also corrected an assumption in the initial test. The first
destination has one address, the second has an alias. The final test
checks both cases explicitly.

**Evidence.** Used Linux x64, Clang 19, Lean 4.37.0, the checked
bootstrap compiler and the proof build and test commands in the
preceding entry. The first integrated version passed the two copy
checks in 112.61 s and the other ten in 785.36 s. All 19 individually
altered results failed replay at the intended declaration with one
and four workers. The expanded version passed the two copy checks
in 85.45 s with 155 axiom-free results and 2,129 checked declarations.
In the six-call example above, both source and reloaded Foundation
preserved their previous exported instructions exactly. Both had
151 axiom-free results and 2,099 checked declarations. Lean replay
and Tower replay with one and four workers passed for each. Times
include competing builds. See the workspace evidence in
`stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/driver/readers/exclusive/pairs/groups`,
including the extended experiment in `all`.

**Limits.** This expands the proof obligations for the accepted
straight-line fragment. There is no new profile admission. The
proof does not establish arbitrary helper bodies, heap lifetimes,
cross-thread sharing or a correspondence for every Stronghold build.
It still trusts the extraction of typed instructions, the definitions
of memory and instruction effects and the kernels. Native code and
the transfer from the running compiler remain separate obligations.
The next useful generalization is to derive the requested modes for
each address argument from the helper body and to allow a pair of
readers to share a referent in the compiler.

**Qualification history.** The first full hook on the instruction
changes expired at 900 s after matching 292 deployment assets.
After integrating `2e323e9a1`, another full run passed 125 native
checks, both sanitizers, bootstrap, Node (556 passes, two skips)
and Playwright (227 passes, one skip). It expired with the Wasm
differential still running. Neither produced a receipt or commit.
The only overlap with `e0d6ccd2a` was the temporal journal. Kept
both entries, checked all seven proof and guide files against the
isolated build and combined the changes for qualification. Partial
timings and subsequent full runs are in
`stronghold-live-results/qualify/RESULTS.md` in the workspace.

### 2026-12-22 · Sharing one variable between two read arguments

**Previous qualification.** The complete local hook for `841ae4959`
passed in 786.425 seconds on tree `6812bd89c7f79c8268a2755c0b73b651a55e753d`
and parent `e0d6ccd2a`. The pre-push hook verified the same tree,
parent and site checksum. Jenkins 946 passed in 1,050.383 seconds
after a 1 ms queue wait. The job listed both artifacts and verified
293 assets. The artifact gateway returned 404 for the checksum and
the public receipt named `d9eec2ad2`. Publication remains unverified.

**Decision.** Allow [two shared arguments](../../scaffolding/examples/stronghold_shared.tower)
to name the same initialized local integer. Check a direct private
reader's actual parameter slots, pointer copies and loads in signature
order on each visit. Each load must use its own copy. The scalar
calculation can use either loaded value repeatedly. The helper cannot
retain an address. A copy assignment still requires different source
and destination cells. The caller can write through a saved alias
as soon as both reads finish. This adds no annotation or runtime
permission object. The ordinary grammar and ordinary Tower admission
are unchanged.

**Mechanized claim.** The [export](../../scaffolding/tests/proof_lean_shared_calls.tower)
resolves all argument names before installing the callee parameters.
`SharedRead.enter` derives both loaded values from the original bytes.
`SharedRead.call` establishes the validity and identity of each shared
borrow at every event boundary through the calculation and unwind.
`SharedRead.released` proves that after the return an individual
address can be used in either mode. It also checks that the return
binding cannot shadow a caller binding. `SharedRead.allInputs`
constructs a typed, ordered run of a selected straight-line caller
for every representable integer input, including printing, an empty
live list and cleared initialization bits. `SharedRead.bothWidths`
also checks the actual observer rows, binding positions, memory
operations and result for the program's recorded input at both
pointer widths. Selection computes the call sequence from typed
instructions before comparing reports.

**Independent reconstruction.** The [instruction scan](../../scaffolding/tests/proof_lean_shared_targets.tower)
reads only the projected image. It starts the caller with one scalar
parameter, follows address initializers and pointer copies in declaration
order and records both arguments of each shared call. It never takes
targets from the proposed report, allocated slots, values or events.
`SharedCode.step` relates one instruction to the selected action.
`SharedCode.steps` lifts that result to the caller. Given a verified
projection, `SharedCode.independent` proves equality with the ordered
shared rows of the observer report. Other calls still affect the
binding table, but their rows are outside this equality.
`SharedCode.checkedWidths` applies the theorem at both widths.
The selector proves the instruction identity and readiness together,
so the two proofs use the same call site. The final export keeps
definitions and proofs together. Splitting imported pattern matches
in a prototype introduced propositional extensionality and classical
choice. The integrated audit requires every named theorem to be
axiom-free.

**Evidence.** On Linux x64 with LLVM 19 and Lean 4.37.0, built
`tower-proof-check` and `tower-check-lean` with `TOWER_LEAN_KERNEL=ON`.
Ran `ctest -R '^tower-proof-(copy|shared|lean-export-stronghold_(copy|shared))$' --no-tests=error --output-on-failure`.
All four passed in 165.23 seconds on the updated base. The shared proof
had 121 axiom-free results and 2,116 checked declarations on source and
reloaded Foundation (859,604 and 859,588 records respectively).
Lean and the Tower checker with one and four workers accepted each.
The controls change function or argument identity, ordering, access
mode, target, return slot, lookup depths and the access sequence.
One substitution changes the address name while preserving its
target. Replacing each of the 29 argument, shared-read and instruction
proofs in turn in the reloaded export caused all 58 Tower replays
to fail at the changed record. A separate
prototype established the argument-list rule before specializing
to the two loads and the observed temporary slots.

The isolated driver tests passed in 119.79 seconds. The example
printed 63 in 24 runs across ordinary Tower and Stronghold, source
and reloaded Foundation, one and four jobs, both interpreters and
native code. All eight native text sections matched. Changing the
input from 21 to 22 yielded 65 on both interpreters. Eight altered
Foundation fixtures built in ordinary Tower and failed all 48
profile checks before output. The cases cover a repeated formal,
a load through the wrong temporary, a missing initializer, a write,
a redirected pointer, a missing load, unsupported arithmetic and
an exported address argument. Reproduction details are in the
[guide](../../scaffolding/examples/proofs/README.md#read-one-variable-twice).
Workspace records are under
`stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/driver/readers/exclusive/pairs/groups/shared`.

**Limits.** These theorems assume the emitted typed Foundation image,
the model of its operations and the proof kernels. The build checks
the profile directly. The separate export does not prove that every
profile admission has a successful projection or that native code
refines the model. Still open are general borrow inference beyond
these private helper shapes, heap ownership, collections and safe
concurrency. The next check is to derive the position of each
pointer and its target in the live bindings from the same instructions.
The present proof compares the observer's positions against a lookup
in the projected slots.

**Qualification history.** The local hook on tree `58230fa16` and
parent `e979ee740` expired at 900 seconds during deployment verification.
The 296 assets matched. The two browser profiles had not finished.
All 126 language tests, both sanitizers, bootstrap, platform packaging,
Node (556 passes and two skips) and Playwright (227 passes and one
skip) passed. No receipt or commit was created. Integrated the opcode
update `9cacbd620`, preserving both journal entries. Added the
independent reconstruction to the same proof export for the next run.
The timings are in `stronghold-live-results/qualify/live81-checkpoints.log`.

### 2026-12-22 · Recovering a mixed caller's complete borrowing report

**Previous qualification.** The first attempt on tree
`da493bc3edd3cbe79913bd2df6972c485febc1f7` expired at 900 seconds
during local deployment verification after 296 asset matches. No
receipt or commit. Reusing verified inputs on the same tree and base
`9cacbd620` allowed the complete run to pass in 780.849 seconds.
The pre-push hook checked the same tree, base and archive. All five
packaged borrowing examples matched their source files and menu
entries. Pushed `ccfc2e58f`. Jenkins 950 passed in 1,051.231 seconds
after 2 ms in the queue. It lists both site artifacts. The checksum
request returned HTTP 404 and the public receipt still showed
`d9eec2ad2`. Public deployment is unverified. Local and Jenkins
checkpoints are in `stronghold-live-results/qualify/RESULTS.md`.

**Decision.** A proof of simultaneous reads must account for the
intervening writes as well. In [the new example](../../scaffolding/examples/stronghold_round.tower)
two arguments first name one variable. The caller then copies the
integer, resets and increments the original through saved addresses,
reads two different locals together and finally reads one local.
Every later declaration can change the distance to an older local.
The compiler reports three reader destinations, six loans in order
and three pairs of pointer and target positions. Counting calls or
checking the printed answer alone would miss substitutions.

**Mechanized claim.** [SharedCode](../../scaffolding/tests/proof_lean_shared_targets.tower)
now builds all three lists during one traversal of the projected
caller's typed instructions. Its only input is the image. The scan
starts with the formal parameter, follows address initializers and
copies by name, looks up each argument before adding a result and
uses the called definition to distinguish a store from an update.
The proof reuses the ordinary reader, writer and copy rules. The scan
takes no reported targets, live slots, value trace or observer rows.

* `SharedCode.step` recovers the next table and the loan row for a
  selected action with its typed execution prefix. `distance` and
  `positionOK` relate the distances in that table to the live bindings.
* `paired` establishes both positions from two valid requests.
  `extendLists` uses the permission interval for a transfer and the
  checked argument list for simultaneous reads. A returned value goes
  to the destination of that particular declaration.
* `steps` constructs matching reports by induction on the instructions.
  `fromImage` needs only successful selection by `SharedRead.program`.
  It proves that both computations succeed and return the same lists,
  without assuming that a proposed report exists. `independent` and
  `checkedWidths` connect this to the verified observations at both
  pointer widths. The earlier equality for shared rows follows by
  filtering the complete equality. `SharedRead.allInputs` continues
  to establish ordered, typed execution and cleanup of the selected
  caller for every representable input.

**Evidence.** With LLVM 19, Lean 4.37.0 and `TOWER_LEAN_KERNEL=ON`,
ran `ctest -R '^tower-proof-(copy|shared|round|lean-export-stronghold_(copy|shared|round))$' -j3 --no-tests=error --output-on-failure`.
All six passed in 261.03 s before the concurrent lane type update.
The two-reader and mixed examples each audited 133 results without
axioms. Lean's export checker and the Tower checker with one and four
workers accepted the mixed source (917,582 records) and its reloaded
Foundation (917,560 records), each with 2,186 checked declarations.
The second argument of the first call has a different temporary ID
after reloading. The two projections independently recover the same
position pairs. At both widths the mixed controls distinguish 17
altered loan lists, 11 changed position lists, two substitutions in
result rows and a reversed trace. Replaced 19 individual proofs in
the reloaded export. All 38 Tower checks rejected the changed record.

The [guide](../../scaffolding/examples/proofs/README.md#save-a-score-across-updates)
includes two edits. Both interpreters printed 90 with the new input
and rejected a copy into a second name for the same variable. Ordinary
Tower and Stronghold printed 87 in all 24 original runs over source and
Foundation, one and four jobs, both interpreters and native execution.
The eight native text sections were byte-identical. Six changed
Foundation programs built under ordinary Tower. All 36 profile checks
rejected them before output. They cover two ways to overlap copy
arguments, two ways to read the wrong argument and writes inside
each reader form. Reproduction files and logs are in the workspace at
`stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/driver/readers/exclusive/pairs/groups/assembled`.

**Scope and next check.** The proof trusts extraction of the typed
image and layout, the definition of Foundation operations and the
kernels. The scan is a consequence of selecting a supported program.
Its success alone cannot certify a program. The native comparisons
are tests. The next step is to relate the actual build decision for
private scalar helpers to successful selection, including the
lifetimes at each call. General ownership, escaping references, heap
collections and concurrent programs still require separate work.

**Updated base.** Fast-forwarded to `d5f2287a4`, rebuilt the proof
checker and repeated all six tests in 253.32 s. The generated source,
exported records and both checker reports for the three examples
matched the earlier run byte for byte. Full recipe timings are
recorded separately in `stronghold-live-results/qualify/RESULTS.md`.

### 2026-12-22 · Deciding permissions between calls

**Build history.** The candidate on `d5f2287a4` timed out at 900 s
during the Wasm differential checks. The next run passed those
checks. It failed the recursive Wasm timing check for edit 2 with
61 of 62 operations repeated. Repair took 793,879 ns. A fresh run
took 138,287 ns, giving a limit of 707,430 ns. Results, refusals,
fallbacks, history and peak memory all met their checks for that
fixture. Kept the limit. Both runs passed all 127 native tests,
both sanitizer lanes and all 227 runnable browser cases. No
commit or receipt. The full timings and the slowest browser cases
are in `stronghold-live-results/qualify/RESULTS.md`. Integrated the
serial history changes from `476549477` and moved proof jobs out of
the next timed run. Other work was active during the failed timing
check, so the cause of that result remains uncertain.

**Decision.** A programmer should be able to ask which addresses
can be used together before running the program. Use the declarations
that precede the instruction, even when a pointer was copied several
times. Reading the saved value through two names is legal. A write
needs sole access to its target. When a call returns, a subsequent
call can borrow that target again. The [guide](../../scaffolding/examples/proofs/README.md#which-names-can-i-use-together)
shows examples.

**Proof.** For the projected straight-line callers accepted by
`SharedRead.program`, the following hold.

* [CallerAccess](../../scaffolding/tests/proof_lean_caller_access.tower)
  recovers a table from the typed instructions up to a chosen caller
  position. Each declaration preserves visibility of earlier bindings.
  Successful target lookup in this table, together with the live
  layout, gives a typed request. The proof derives this fact for the
  selected caller without assuming the supplied names already resolve.
* `checkAt` gives an actual reachable memory and the correct table
  before every action and the final return, for every representable
  input. `stateAt` proves that evaluation to a position has a unique
  result. `permission` therefore covers every such execution. For
  any finite list of names and modes, the decision succeeds exactly
  when all names designate valid live requests and all pairs satisfy
  byte-level conflict freedom. The decision reads no input values,
  execution trace, reports or physical slot assignments.
* [CallerTrace](../../scaffolding/tests/proof_lean_caller_trace.tower)
  proves that local computations and all five helper forms produce
  only recordable storage events. The outer caller prints once after
  return. `decideForAll` constructs an access log and establishes
  checked replay and cleanup for every fitting input. For the input
  actually encoded in the image, `equivalence` proves that selection
  succeeds exactly when there is one complete accepted record of
  results, loans, positions, accesses and output.

**Audit correction.** The initial proof of determinism introduced
propositional extensionality. The example lookup also introduced
classical choice. The original axiom gate rejected both shared
examples. Used evaluation of a finite prefix to prove uniqueness
and the existing structural list lookup for the fixture. Retained
the zero-axiom requirement.

**Evidence.** The corrected source exports for both callers and the
mixed example reloaded from raw Foundation each produced 164
axiom-free results. Lean and the Tower checker with one and four
workers accepted them. Tower checked 2,271 declarations in each
export (949,877 records for shared reads, 951,063 for mixed calls
and 951,041 on reload). For each projection at each pointer width
the controls ran 21 decisions. These include a name before its
declaration, both modes through aliases, three simultaneous
requests, access after a return, a non-pointer and a position
past the last instruction. The same controls used the renumbered
argument names on reload. Replacing each of the 31 added proofs
individually in the reloaded export produced 62 rejections, each
at the altered declaration.

**Trust and next step.** The optional export still trusts the
projection of typed Foundation, the semantics assigned to its
operations and the checking kernels. `allows` establishes access
compatibility. It does not certify a particular helper body, add
new call arities to the profile or prove that every successful
build passes selection. The next check is to derive the selected
caller's shape and the helper modes directly from the build walk,
including the order of declarations, argument visits and cleanup.
General heap ownership, references that outlive a call, collections
and concurrency remain open. Reproduction files in the workspace
are under `stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/driver/readers/exclusive/pairs/groups/boundaries`.

### 2026-12-23 · Proving when two accesses can share storage

The prior caller-boundary change `a8b8609a9` passed the full local
recipe in 771.254 s and Jenkins #954 in 1,056.851 s after 1 ms in the
queue. The job listed both files, but the gateway returned 404 for
each and the public receipt still named `d9eec2ad2`. Publication
remains unverified.

**Decision.** Infer permissions for ordinary calls. Let reusable proofs
establish finer facts, such as which element a copied pointer names.
A proof of separation only addresses overlap. The other obligations
still include a live allocation, a valid type, bounds, alignment and
initialization. Keep a runtime check when a static fact is missing.
Neither example below asks the programmer to write a proof.

**Caller.** The build and exporter use the same
`stronghold_pair_allowed` operation. The exporter evaluates all four
Boolean inputs. The kernel checks the table against the specification.
[PairAdmission](../../scaffolding/tests/proof_lean_pair_admission.tower)
recovers names and modes from the typed two-argument call or result
declaration. It follows the instruction scan through successful caller
selection. For every representable argument, each such call is reached
before return with two live, compatible requests. At a reachable caller
boundary the decision on two names is exact, including missing names
and aliases. Two readers may share a local. A writer and a reader must
resolve to different storage.

**Heap.** [Indexed](../../scaffolding/tests/proof_lean_heap_elements.tower)
proves the permission test for arbitrary natural indices and positive
element size. From one origin a write at index i can coexist with a
read through a copy shifted by k at index j exactly when i differs from
k + j. Two reads may coincide. The copy lemma covers two demands on
distinct binding slots. At each reachable boundary of a verified heap
program, outstanding demands through the same binding have a live
origin and unique element indices. Every modeled store uses its named
binding and checked scalar event. It preserves the bytes, initialization
and access decision at every other equal-sized element from that base.
Preserving the decision also preserves failure for an invalid access.
These properties are now part of `VerifiedHeap`.

**Checks.** Run the registered proof driver and Lean audit tests for
`copy`, `shared`, `round`, `heap`, `inferred-heap` and `offset-heap`.
See the [editable example and commands](../../scaffolding/examples/proofs/README.md#follow-a-pointer-into-an-array).
The ten focused tests passed in 348.36 s. The final seven driver and
heap tests passed in 67.08 s with 1,200 comparisons against the actual
copy search across four widths and four access combinations. The final
exporter reproduced the earlier caller proofs, including raw Foundation
reload, and both builds produced identical registered heap proofs.
The two native driver tests passed in 148.95 s. Across worker counts
one and four, the interpreters and native builds matched on 36 caller
runs. All 42 negative checks failed before output. The 30 ordinary
array runs matched expectations. Four changed array programs passed
proof replay and five failed inference, including a store of the
existing value to the reserved element.

**Replay and corrections.** The shared, mixed and reloaded callers
each yielded 177 axiom-free results and 2,312 checked declarations.
The copied-pointer heap yielded 48 and 1,221 respectively. Lean and
Tower replayed the exports. With one and four workers Tower rejected
all 56 individual replacements of the 13 caller and 15 heap proofs.
Lean rejected all four altered Boolean decisions. A separate import
experiment introduced axioms, so the whole proof stays in one module.
A cancellation lemma brought in propositional extensionality. Direct
ordered byte ranges removed that dependency. The isolated native build
needed the repository's TowerBackend CMake include. No gate was relaxed.

**Scope.** This trusts the mapping from typed Foundation to the
modeled instructions, the identification of modes and target equality
in the build walk, the modeled operations and the kernels. The caller
theorem requires selection of the supported straight-line fragment.
The heap tool accepts closed constant-index examples separately from
the build profile. Raw allocation in these examples still fails the
profile. These checks give no general guarantee about concurrent
execution, backend code or every admitted build. Next connect the
binding lookup to the typed build walk and carry indexed permissions
into automatic checking with checked bounds and lifetime evidence.
Workspace evidence is under
`stronghold-resume-results/named/scan/permissions/scoped/borrow/sites/driver/readers/exclusive/pairs/groups/admission`.

### 2026-12-23 · Following the two live arrays used for a borrow

**Decision.** The build searches an array of live bindings backwards,
then reads the matching position in a second array of targets. The
proof observer now records the original length, the four absolute
positions and the write mode. It also emits the resolved target names.
[LiveVectors](../../scaffolding/tests/proof_lean_live_vectors.tower)
independently constructs both arrays from declarations and copies in
the projected caller. Neither an observed row nor an input value tells
that search where to look.

**Result.** The newest matching name wins. Search ignores positions
above the current length and returns that length on a miss. A missing
source and a scalar with no target remain distinct. At any reachable
caller boundary, the reconstructed array decision agrees with the
live permission rule for either mode and any two names. Every paired
call in a successfully selected caller, on every representable input,
has two valid requests. Both reconstructed indices of each request
identify the live pointer and its storage. In the mixed example, the
first pair reads through slots 6 and 7, both pointing to slot 0. The
next pair uses slots 10 and 11 to copy from slot 0 into slot 1.

**Verification.** The six registered caller tests passed in 511.11 s
alongside a full build. Run the three native proof drivers and the
`tower-proof-lean-export-stronghold_` tests for `copy`, `shared` and
`round`. The copy-only records and checker reports were unchanged.
The shared, mixed and reloaded Foundation projections passed with
195 axiom-free results and 2,380 checked declarations each. The
compiler observations agreed on both pointer widths. Tower rejected
all 18 substituted proofs at the edited records with both one and
four workers. In a smaller comparison using the same images, Lean
rejected six individual changes to the length, mode, indices or
targets. The first audit needed an explicit Tower import and a
direct proof of record equality. Reusing direct arithmetic inductions
avoided propositional extensionality. The replay commands, intermediate
failures and results are in the workspace beside the preceding
evidence under `groups/lookup`.

**Trust.** The induction covers the modeled lookup. The observer
comparison checks the real walk on the exported examples. This
still assumes faithful projection of node identity, successful
bounded vector operations and the modeled semantics. The observer
is only enabled for the proof tool. Next establish that every
successful build walk over this fragment supplies a complete
projection, including helper selection and scope exits.

### 2026-12-23 · Checking that every requested theorem was replayed

**Motivation.** A proof about indexed access needs to reach the program
that borrows the storage. In the separate partition experiment, local
axiom queries resolved short names inside a namespace. The exporter
looked for those names outside the namespace. It reported missing
constants but returned success with a partial file. Lean's replay
and Tower both accepted the 1,294 declarations that remained. Neither
had been given the list of conclusions to require. I discarded the
partial result, fully qualified every new name, located each requested
theorem record and repeated the checks.

**Decision.** The [audit](../../cmake/TowerLeanAudit.cmake) now sends
its independently maintained list to the exporter and to each replay.
The [Tower command](../../scaffolding/tools/check_lean.tower) requires
a theorem for every name after the workers finish. The comparison
uses the parsed chain of string components. A single label containing
a dot cannot stand for two components. An axiom, definition, dependency
under another name or incomplete replay cannot satisfy the request.
The option belongs to the replay tool. It adds no rule to the kernel.
Standalone whole-file replay remains available for the Arena and
Mathlib inputs.

**Checks.** Use the [documented build](../../scaffolding/cornerstone/README.md#try-a-proof)
with Lean 4.37.0 and the reader and successor tests. The reader
exercises one and four workers. The successor audit requests an extra
missing name on a valid file. Removing the final theorem also leaves
a valid 13-declaration file, which fails when two_is_next is required.
Both worker counts rejected the original partial file for missing
UseVector.valid and accepted the corrected 102-root file. Both found
all 731 requested theorems across the five saved copy, shared, mixed,
heap and offset exports. The 9 focused reader, successor, heap, swap,
triangle, temporal and row tests on 29f88d211 passed in 60.58 seconds.
All three regenerated heap exports, their sources and both worker
reports were byte-identical to the earlier evidence.

**Separate proof experiment.** In the scalar projection, splitting
a live array into two in-range parts suffices for the copy permission
test. During a sequence of scalar effects on one side the other
retains its bytes, initialization and access decision. This excludes
resize and free. A reverse scan can infer a moving bound from later
accesses. An inconclusive scan keeps the full pairwise check. The
model proves the same answer on all inputs, including rejection.
It relates the reverse vector to program order and proves that the
two reported positions identify a real byte conflict. In an example
the write at access 2 conflicts with the read at access 3 through a
shifted pointer. Thirty-two calls to Tower's actual search agreed
with the model. Eight passed, twelve reported 1 and 4, and twelve
reported 3 and 4. Changing either position or either verdict failed
Lean replay. The full export has 102 axiom-free results and 1,377
declarations. Both worker counts rejected each of the 32 new proof
substitutions at its edited record. The proof drivers and evidence
are in the workspace under the preceding groups directory in
partition/vector and roots. They remain separate from profile admission.

**Cost and limits.** An earlier comparison of one ELF section examined
only startup code. Comparing whole files confirmed equality of all
six ordinary and Stronghold caller pairs. With a runtime i32 argument,
both library exports emitted the same seven executable bytes. On a
pinned logical CPU, 20 alternating pairs of 20 million dependent calls
gave 1.4303 and 1.4396 ns per call respectively. Both agreed with the
formula on 1,000,005 inputs. This measures one optimized function.
It gives no general runtime guarantee. Local qualification of 3ae0bb94f
passed in 752.635 s. Jenkins 960 passed in 1,093.580 s including an
executor wait after 156.357 s in the initial queue. Both site artifact
requests returned HTTP 404 and the public receipt still named d9eec2ad2
on retry. Publication remains unverified.

**Trust and next check.** A required name alone cannot bind an arbitrary
statement to the intended program. The source, axiom audit, typed
projection and correspondence to the implementation remain important.
The model assumes valid nonwrapping ranges, correct path identity and
successful vector operations. Next connect each checked instruction to
the actual admission walk and its claimed permissions. General heap
admission, moving storage, concurrent use and backend correctness
remain open.

### 2026-12-23 · Checking every paired call in order

**Question.** A repeated copy can leave every value unchanged. Can
we tell which instruction received which permissions, including two
consecutive calls using the same slots? The compiler already reports
a checked helper, each live lookup and its target. Add the position
of the containing instruction in the caller's expanded block. Use
the identity of each call and, for a read, its containing declaration.
Consume the observed pairs in order and reject missing or extra
observations during export. The program itself has no new bookkeeping.

**Proof.** In [the Tower exporter](../../scaffolding/tests/proof_lean_borrow_sites.tower),
`LiveVectors.visit` reconstructs this list independently from the typed
instructions. `erase` recovers the earlier observer and `orderedRows`
shows strict ordering. `covers` gives both directions of membership
and `distinct` gives uniqueness. `allRows` proves existence for any
successful SharedRead projection. `licensed` connects a row to a reached
caller state for every representable parameter. It establishes both
resolved targets, the decision, the two live requests and their
byte-level compatibility. `justify` checks the two columns separately
to catch truncation. `bothWidths` specializes this to the compiler's
reports on both targets. This is a proof for the modeled sequential
instructions and a comparison with actual observations on the selected
programs. The meaning of the instructions, the projection into them,
primitive operations and kernels remain trusted. The result covers
neither all admissions nor compiled machine code.

**Checks and controls.** On Linux x86-64 with the pinned bootstrap,
Clang 19 and Lean 4.37.0, use the proof build from the
[example guide](../../scaffolding/examples/proofs/README.md#save-a-score-across-updates)
and run

```sh
ctest --test-dir build/proofs --no-tests=error --output-on-failure \
  -R '^tower-proof-(lean-export-stronghold_)?(shared|round)$'
```

The native drivers passed in 3.16 s. The original registered exports
with the new theorem passed in 282.11 s together. Both kernels checked
211 axiom-free results per example including 16 new ones. The initial
standalone coverage experiment rejected 16 substituted proof terms with
each of one and four workers. Importing a separate base module had
created auxiliary pattern match proofs depending on classical choice
and propositional extensionality. The actual exporter emits one module
and the audit checks each dependency list. An attempted regression
test comparing nested optional lists failed to synthesize decidable
equality. Compare the positions and the rows separately and check
failure explicitly. Keep the case with identical rows.

**Reproduction with equal rows.** Emit Foundation for
`scaffolding/examples/stronghold_round.tower` and duplicate the line
`transfer(v8_5, v8_6);` without creating new temporaries. Use
`tower-proof-check "$PWD/scaffolding" --borrowed twice.foundation`
and export all fully qualified names printed by the audit. The calls
move from [7, 11, 18] to [7, 11, 12, 19]. The two middle rows are
identical. Both kernels checked 207 axiom-free results and Tower replay
checked 2,384 declarations on each worker count. Keeping the image and
rows fixed, both correct lists succeeded and Lean rejected dropping
either transfer, duplicating a position, swapping the middle pair,
shifting the last position or adding an extra one on either width.

For a source repeat and the Foundation repeat, both interpreters on
x86-64 and Wasm32 with one and four jobs returned 87 in ordinary and
Stronghold builds. Changing just the second transfer to write its own
source preserved 87 in all 16 ordinary runs. The 16 corresponding
profile invocations rejected the alias before printing. This is
differential evidence. The next check is to extend this connection
beyond the selected straight-line two-argument caller, including
branches and the lifetime of storage at a join. Heap ownership and
concurrent access still require separate proof.

The corrected registered audits passed together in 220.37 s on the
same machine, sharing it with other checks. Each emitted 211
axiom-free results and 2,422 checked declarations with identical
one- and four-worker reports. Lean's independent import of both
exports passed. Repeating the transfer in Tower source instead
introduces two new temporaries and yields positions [7, 11, 14, 21].
Do not hard-code the positions or infer them from the row values.
In the preceding increment `8c2362605` the first full qualification
hit 900 s in deployment verification. The same tree with verified
inputs passed in 808.215 s including 127 native tests, both sanitizer
lanes, packaging, bootstrap, 227 browser passes and one skip. The
initial Jenkins queue for build 962 took 2 ms. Publication remained
unverified at the start of this check.

### 2026-12-23 · Borrowing through a conditional

A programmer can name two pointers inside either arm of a conditional
and keep using the outer variables after it. The [example](../../scaffolding/examples/proofs/README.md#borrow-through-either-branch)
imports one function from two callers. Only the direction of transfer
changes. The proof has to distinguish restoring the visible names from
restoring the contents of the objects they point to.

* `LiveVectors.Join.separate` and `after` relate the binding walk to
  checking each arm independently from the incoming live bindings.
  The walk looks below the live length, even when the physical arrays
  retain a stale entry or another name reuses its index. The permission
  check at the join agrees with the live request rule, including byte
  separation for a write.
* `LiveVectors.Join.Arm.alternatives` covers both paths. The evaluator
  reads the Boolean condition and runs the selected arm. On exit it
  retires local storage newest first and clears its initialization
  bits. Writes to surviving objects remain visible in the continuation.
  `allArguments` proves progress to a typed result, a checked memory
  trace and full cleanup for every representable i32 argument of a
  projection accepted by this selector.
* `paths` checks the reported calls, loans and positions in both arms,
  the result and the executed memory trace for each caller at 32 and
  64 bits. `rejected` checks seven instruction changes and six altered
  observations per projection, 52 controls in total. These include a
  conflicting pair in an unexecuted arm, a name taken from the other
  arm, a read after scope exit, a non-Boolean condition, reordered rows
  and a different trace. Helper and operand identities come from the
  projected calls. Both printed values are compared with the expected
  results.

The proof driver now accepts scalar Boolean slots in this projection.
The existing round test shares its definitions across the two new
callers. To inspect the generated proof from a configured build, run

```sh
s=$PWD/scaffolding
p=$s/examples/proofs/stronghold_access
build/proofs/tower-proof-check --mutations "$s" --borrowed "$s/examples/stronghold_round.tower" --branches "$p/choose_high.tower" "$p/choose_low.tower"
```

The combined audit took 149.13 s in the development build. All 250
requested results passed the axiom check. Lean's kernel accepted the
export, and Tower checked 2,605 declarations with both one and four
workers. In separate development exports, replacing each of 25 binding
and 13 execution proofs with a sort yielded 76 type mismatches at the
changed declarations across the two worker counts. These are tests of
replay. The theorem is about the specified Foundation model for a
single conditional with straight-line arms, private helpers and a
checked continuation. It assumes faithful projection from the typed
program and the stated memory semantics. The ordinary profile still
runs its own checker. General control flow, heap ownership, concurrency
and backend correctness remain open.

Jenkins 962 passed the preceding increment in 974.392 s. The artifact
gateway returned HTTP 404 and the public receipt still named
`d9eec2ad2`. Two local qualifications of the paired calls on
`9e687fa46` hit the 900 s limit in deployment verification. The third
failed the Wasm recursive slots timing check at 831,396 ns against an
821,004.5 ns budget. No receipt or commit was accepted. The next run
includes the new serial repair work on main and both branch callers.

On base `72262ab10` the combined driver rebuilt by the full hook
reproduced the proof input byte for byte. The compiler comparison
covered 96 pairs across both widths, Graph and Fast, one and four
workers, source and emitted Foundation. All 32 positive pairs agreed.
All 64 read/write conflicts were rejected before output, including
32 inside the untaken branch. A separate qualification failure
occurred on Wasm recursive slots at revision 16, 3,217,969 ns repair
against 45,288 ns fresh. One of six isolated runs also missed the
limit on a different edit. With verified build inputs the unchanged
tree passed the entire recipe in 767.962 s, including 127 native tests,
both sanitizer lanes, 227 browser passes and one skip. The remote
base advanced to `86cbd5568` so the hook refused that commit. The
new base requires fresh qualification and a fresh driver comparison.

On `86cbd5568` the rebuilt driver reproduced the four exports and
both callers' Foundation at each width. The cold attempt timed out
during local deployment verification. The full recipe with verified
inputs passed in 759.332 s. Upstream had advanced to `214f16b1a` by
the final check. The hook kept the work uncommitted. I integrated
that base and included the array guard below in the next run.

### 2026-12-23 · A library rule for two runtime indices

The useful comparison with Rust is what callers must do to get safe
access. Keep automatic checking for ordinary references. For a library
that needs a stronger fact, prove its access rule once. Here the library
knows a live scalar array's layout and the caller supplies two indices.
The operation requests a shared source and an exclusive destination at
the same time. Both indices must be in range and they must differ.
An ordinary sequential read followed by a separate write can have a
different contract. No general prohibition on equal indices follows.

The [guard](../../scaffolding/examples/proofs/stronghold_access/can_transfer.tower)
is an ordinary scalar export. The [heap example](../../scaffolding/examples/proofs/offset_heap.tower)
supplies two concrete allocation prefixes. The proof driver combines
the [array rule](../../scaffolding/tests/proof_lean_element_copy.tower)
and [guard execution](../../scaffolding/tests/proof_lean_transfer.tower)
in one replay. With the proof tools configured, run

```sh
ctest --test-dir build/proofs -R '^tower-proof-(lean-)?guarded-transfer$' --no-tests=error -V
```

The default test regenerates both projections. The optional test
checks the Lean proof and, with replay enabled, requires each named
theorem in Tower at one and four workers.

**Proved in the model.** The guard result agrees exactly with the
byte-range and permission tests given a live allocation, an accurate
element count, alignment, type, stride and target width. A transfer
from a valid source initializes the destination, preserves every other
element and permits reading back the value. Given an initialized
array this holds for arbitrary finite sequences of requests. Bad
bounds and conflicting loans leave the state unchanged with no heap
actions. The first write of the heap example also supplies a partially
initialized test on both widths.

An initial experiment reduced just the comparison instructions.
That left the argument bindings, control flow and cleanup to trust.
The registered proof instead uses the general Foundation evaluator
on the compiler's projected guard. For every representable triple,
`GuardExecution.small` and `large` prove the result after 6, 10 or
13 transitions depending on which test exits. `delivered` accounts
for the last caller step, the returned Boolean and closed frame.
`Cells.ElementCopy.exactCheck` equates the three comparisons to the
two byte-range checks and simultaneous access permissions.

`GuardExecution.anyRequests` threads the output heap into the next
request for every finite list of ABI-representable inputs. The first
induction attempt supplied the evidence before the updated machine
and failed elaboration. Passing that machine explicitly fixed it.
All 113 named results passed the axiom audit. Lean and both Tower
worker counts accepted 3,625 declarations. The focused run passed
all four tests in 77.13 s, including 58.15 s for the guarded replay.
Changing either bound to a strict comparison, reversing the equality
test or replacing the unsigned parameters with i32 each made both
width-specific proofs fail. These checks pin the projected body.
Even a correct rewrite of the guard may require a new proof.

**Tested.** The two native builds of the guard agreed with an independent
maximum-index check on 293,513 inputs each. Its 23 x86-64 instruction
bytes match ordinary Tower at both worker counts. Only this guard was
compiled under Stronghold. This gives no cost bound for array access.

**Remaining trust.** The guard executes in the model. The read and
write are specified heap actions. A future library implementation must
prove its own actions agree with them and the build checker must
establish the owner invariant. Safe access requires that the owner
retain the allocation through the call. Even a correct bound cannot
establish that a pointer is live. No free, resize or competing writer
may intervene. The proof assumes the projection, primitive semantics
and proof kernels. This changes no heap admission rule and makes no
claim about the native translation or general concurrent code.

### 2026-12-23 · A checked array owner

**Decision.** Combine inference at the call site with a proof about
the implementation of the operation. This lets the checker reason
about a read and a write within one allocation without asking the
caller for a proof or an explicit lifetime. A lexical loan alone
cannot prove that two dynamic indices name different bytes. The
[library guard](../../scaffolding/examples/proofs/stronghold_access/can_transfer.tower)
makes that decision before the code computes either address.

**Build rule.** The [owner checker](../../scaffolding/stronghold/array_owner.tower)
consumes the complete typed initializer of a small class of programs.
The ordinary walk still verifies every public root, the helper body
and frame layout. The owner rule requires the normal two private type
constructors and optionally the proven three-argument guard at function
index three. It matches the resolved body, parameter order, comparisons
and returns. A function name alone grants no permission. It checks each
slot identity once, without assuming the temporaries have the same
order after a Foundation round trip. It rejects extra effects and
requires every copy's read, write and count to match the branch, even
if the branch never runs. It supports a positive literal length bounded
by the target's signed byte range, a complete ordered fill of a single
`usize` array, any number of guarded literal copies, a printed query
and one final release. The ordinary lowering of `defer` can provide
that release. No slot-only proof observer silently accepts a heap
trace. Ordinary Tower's syntax and admission are unchanged.

**Failure.** The allocator can return null. An earlier experiment
checked only successful allocation. The [example](../../scaffolding/examples/proofs/stronghold_access/owned.tower)
now checks the result before the first address calculation. In checked
Foundation a null pointer literal has address and identity zero.
No nonzero literal obtains provenance from this change. The exporter
also forces a null return by requesting one element beyond the model
limit, checks for no heap effects or output, restores the count and
replays the actual initializer. This is a test of the failure path.

**Mechanized.** The [allocation proof](../../scaffolding/tests/proof_lean_array_identity.tower)
establishes fresh identity, initial byte invalidity on address reuse
and initialization by prefix. [Cleanup](../../scaffolding/tests/proof_lean_array_ownership.tower)
constructs the matching release and proves that neither a later
allocation nor a scalar step restores access through a retired
identity. The [permission proof](../../scaffolding/tests/proof_lean_array_permissions.tower)
builds the borrow and release schedule and checks it against the heap
actions. The [readback theorem](../../scaffolding/tests/proof_lean_array_readback.tower)
traces the final value to an original element for every finite
sequence of representable requests. The [owner contract](../../scaffolding/tests/proof_lean_array_contract.tower)
checks the typed projection, including the non-null comparison,
its operand slots, the branch input and the skipped requests.
`OwnerInput.allocated` covers arbitrary successful allocator steps
satisfying the layout and value premises. `OwnerInput.onBoth` covers
the example's null outcome and every successful initial allocation
of the right type and length on both targets. `fromCompiler` also
requires the projected actions to equal the numbered Foundation
history and the prediction to equal the observed value.

**Checks.** See the [commands](../../scaffolding/examples/proofs/README.md#own-an-array).
On Linux x64 with the checked-in bootstrap, LLVM 19 and Lean 4.37.0,
the four tests selected by
`^tower-proof-(guarded-transfer|lean-guarded-transfer|round|lean-offset-heap)$`
passed in 88.00 s. The owner audit took 67.96 s. All 190 named
results reported no axiom dependencies. Tower accepted the export
at 3,877 declarations with both one and four workers. The controls
change seven copy or query facts and four branch facts per width.
A second program with two elements, no helper and a query of index
zero returned 7. Both kernels accepted its 189 results at 3,855
declarations. Only the registered score fixture requires 42. The
[driver controls](../../scaffolding/tests/driver_stronghold.tower)
exercise source, raw Foundation, both interpreters and native linking,
an edited dependency, a skipped mismatch, missing initialization,
a reversed null test, an invalid query and premature release.
An initial checker using two new vector specializations exhausted
the bootstrap's 512-instance limit. Streaming checked entries into
the optional proof observer avoided those allocations in the driver.
A standalone native build also needed the repository's
`CMAKE_PROJECT_scaffolding_INCLUDE` pointing at `cmake/TowerBackend.cmake`.
After integrating 111d3cba8 the regenerated proof input and both
replay reports matched byte for byte.

**Trust and next step.** The build runs the structural checker. Proof
replay is separate. The traversal from typed Foundation to these
records, the guard recognizer, the primitive model and proof kernels
remain trusted. The current proof does not establish correctness of
the backend, all programs admitted by the profile, general pointer
ownership or concurrent execution. Next check the lowered
initialization, copy and cleanup bindings independently in the
kernel, then generalize the rule to values supplied by callers.

### 2026-12-23 · Checking the operands of the array operations

**What changed.** The first owner proof checked allocation, its
branch, and the values and indices reported by the checker. For
example, the two successful copies in the score program both
write 42. The printed value alone cannot identify which temporary
supplied the final store. The new [projection](../../scaffolding/tests/proof_lean_array_bindings.tower)
walks the typed initializer separately after admission. It records
each declaration's actual slot, the allocation count, and the tags
and operand indices of the fills, calls, branches, addresses, loads,
stores, print and release. It omits the leading inert block that
lowering inserts for deferred cleanup. It also records the number
of children in each guarded arm. It never infers the operations
from the observed heap history.

**Decision.** My first experiment reconstructed the body using
consecutive slot numbers. It checked the score and a two-element
example. A Foundation round trip exchanged the allocator and owner
slots. Relying on a fixed slot order would also tie later proofs
to incidental lowering choices. The final checker consumes the
list of slot numbers in declaration order. It checks their bounds,
distinctness and total count independently of every use. This check
is quadratic in the number of declarations in the proof replay.
The normal profile keeps its linear slot walk and performs no proof
search or runtime tracking of these declarations.

**Proven.** `OwnerInput.disjointSlots` proves that the lookup from
declaration position to slot is injective and in range on success.
`operands` checks the four initial bindings against the branch and
recovers the exact size and body. With the contract, branch and slot
assignment fixed, `changedCode` rules out every different list of
operations or frame size. `checkedProgram` combines these checks
with the guard's readback law and a width check on the literals to
derive the null and successful allocation cases. The [registered
example](../../scaffolding/examples/proofs/stronghold_access/owned.tower)
uses both target widths. The fixture reverses all sixteen declaration
slots in a separate small program. At each width it checks that
permutation and eleven invalid edits. Two edits recompute every
use after introducing a duplicate or out-of-range declaration.
Other changes affect a fill, call target, guard, skipped load, store,
print, missing or extra release, or the release's argument.

**Reproduction.** Use the [owner commands](../../scaffolding/examples/proofs/README.md#own-an-array)
and the same configuration and four-test selection as above on
630f64be9 plus this change. The four tests passed in 88.40 s.
The guarded export took 4.78 s and the optional replay 69.07 s.
All 200 requested results reported no axiom dependencies. Lean
4.37.0 and the Tower checker with one and four workers accepted
3,921 declarations. Independently replacing each of the ten new
proofs with the expression for Prop at index 475 in this export
gave twenty declaration type mismatches, each at the changed record.
The raw Foundation and no-copy owner without the score assertions
each passed at 198 named results and 3,892 declarations. Regenerating
all three after updating the usage text produced identical proof
inputs.

**Limits.** The proof checks the projected instructions against
the modeled contract. It trusts the typed traversal, type and
physical frame checks, the guard correspondence, primitive semantics
and kernels. It does not prove a simulation of every raw instruction
in the compiler, verify a backend, or extend the profile's accepted
syntax. Next derive the copy's guard and indexed operands from values
supplied by a caller, keeping runtime checks for facts unknown until
the call.

**Prior qualification.** The full local recipe on the first owner tree
`a6b96aa19a4613f066f333c703a49d0c801a3889` against 111d3cba8
reached the splice checks at the 900 s timeout. The full rerun with
verified inputs passed in 774.262 s. Both ran all browser tests
with 227 passes and one skip. No test was removed. The slower
graphics tests check different project, rendering and cancellation
behavior. The retried x86 differential phase took 36 s instead of
418 s and platform handoffs took 8 s instead of 596 s. The
packaged examples matched both source files. The commit was
630f64be9. Jenkins 970 selected the same revision.

### 2026-12-23 · Caller-supplied array indices

**Why this case.** A caller can choose both indices after compilation.
It should be able to reuse one library check without writing a proof.
The [example and commands](../../scaffolding/examples/proofs/README.md#choose-array-indices-at-a-call)
use ordinary Tower syntax. The rule infers the lifetime from one scope,
keeps the runtime test where the values become available, and checks the
operands of the actual access against the guard. A caller needs no new
permission or lifetime syntax. This is one way to combine automatic
ownership checking with a reusable proof of a library operation.

**Admission.** The [profile](../../scaffolding/stronghold/profile.tower)
still checks public roots, names, parameter order, slot types and frame
layout. The [array walk](../../scaffolding/stronghold/array_owner.tower)
consumes the entire exported function, including every skipped arm.
It recognizes one local allocation of a positive constant number of
`usize` elements, the non-null branch, ordered literal initialization,
zero or more guarded transfers between parameter indices, an in-range
literal query and release. All parameters and the result must be
`usize`. The result starts at zero and is returned after the scope.
The guard is still the checked definition at function index 3. Its
arguments and the body indices use distinct temporaries. The rule traces
each to its source parameter, checks the two pairs in order and permits
no modification of any parameter. The result address must refer to this
frame's scalar. A missing release points to the branch and suggests
`defer free(array)`. No new operation is emitted at runtime.

**Proof.** The [second walk](../../scaffolding/tests/proof_lean_array_bindings.tower)
records the physical slot ids, guard operands, separate indexing
operands, temporary writes, query, release, result and return. The
[argument proof](../../scaffolding/tests/proof_lean_array_arguments.tower)
checks a reconstruction against those records. In the function projection
the four index fields denote parameter positions. In an initializer
they denote literals. `OwnerInput.Runtime.specialize` proves that
substituting any well-typed list of arguments gives checked copy sites,
including the runtime bounds and distinctness decision for each request.
The sites need not be in range to be safe. A failed test skips the copy.
`allCalls` applies the modeled heap and permission theorem for both
allocation outcomes. The successful case derives fill, guarded reads and
writes, readback, release and permanent retirement of that identity.

`projected` also derives the separation of parameters from local slots.
Given a frame initialized with the arguments, `preserved` quantifies over
any finite sequence of writes to local slots. `sameIndex` shows that
two reads of a matched argument after different such sequences agree.
This assumes the writes are confined to the local declarations, as
required by the typed walk. `forBoth` instantiates the certificate on
the compiler projections. For the supplied example, `contents` proves
that on successful allocation the predicted read is 42 exactly when
the input indices are 1 and 0. It is 7 otherwise. The failure branch
has no heap effects. The projected initial scalar, result store and
return are checked structurally.

**Evidence on 30b0b9832 plus this change.** On Linux x64 with LLVM
19, Lean 4.37.0 and the same configuration as the owner above, the
four focused tests passed in 93.75 s. Guarded export took 6.24 s and
its proof replay 72.22 s. All 212 requested roots reported no axiom
dependencies. Lean's default kernel and the Tower checker with one and
four workers accepted 3,971 declarations. The fixture checks fourteen
changes on each width. They include stale parameter numbers, a changed
length, a non-local operand, changed release and return edges, and a
permutation of parameter positions with all uses rewritten. Replacing
each new proof in the combined export with the term for Prop at
expression 475 caused 24 declaration type mismatches across both worker
counts. A manual export initially used short names for some existing
results. The required-name check rejected the incomplete export. With
the registered names and module name, a separate export reproduced
SHA-256 `18105d323cc9fd501bd44f818f268b203b819ff67d4659d0ddbdce855c84c00e`.

Both Stronghold driver suites passed in 116.58 s. The added driver
case exercises source, reloaded Foundation, native linking, a changed
import, an uncalled body with a parameter write, and a wrong argument
hidden by equal values on the only observed call. Fifteen edited
Foundation files at each width produced no output artifact. Fourteen
reached Stronghold and one failed ordinary name resolution. The new
example printed 42, 7, 7, 7 on 16 interpreter runs across source and
Foundation, ordinary and Stronghold, both widths and both interpreters.
Eight native runs with one and four jobs agreed. The four x86-64
compiler-produced object text sections were identical at 415 bytes.
Optimized LLVM matched after normalizing the export prefix, including
inlined exit labels, and the spacing before predecessor comments.
These are observations about those builds, with no timing claim.

**Boundary.** The build enforces the structural rule. Kernel replay
remains a separate check. It trusts the translation from typed
Foundation, physical layout, identification of the library guard,
the primitive semantics and the checking kernels. The proof concerns
the modeled owner. It leaves open a fully mechanized simulation of
the function's frame and the lowering of all instructions. It gives
no guarantee for every accepted program, native code, shared threads,
resizing, nested owners or arbitrary pointer lifetimes. Next connect
the slot transitions to the argument proof and extend this form to
ordinary combinations of literal and caller-supplied indices.

**Qualification history.** Jenkins 970 on 630f64be9 failed the Wasm
literal splice timing for revision 10. It measured 3,278,769 ns against
711,497 ns after running 487 of 534 operations. That sweep reported
zero wrong results, refusals, fallbacks, history failures and peak
violations. The build spent 2 ms queued and 972.397 s in the pipeline.
No site archive was listed. On tree
`8f0aa0a244412e313e37e9167958cbefc1b153fc` based on 630f64be9 the
full local recipe timed out during deployment checks. The complete
rerun with verified inputs took 762.878 s. The same Wasm sweep
passed both times, with worst broad repairs of 166,744 and 214,780 ns.
Neither result overrides the Jenkins failure. The two Playwright runs
passed 227 with one skip. Shared graphics setup already covers different
retirement, rendering and cancellation paths. No case or threshold was
removed. The hook withheld the commit when upstream advanced. I
reapplied the unchanged slot patch on 30b0b9832 before combining it
with the function proof and running qualification again.

### 2026-12-23 · Reading arguments at different times

**Decision.** Keep the guard in the library. A proof about its input
list alone leaves open whether an index has changed by the time the
body reads it. Give each use its own prior sequence of writes. Even
two identical requests in one function get separate histories. The
caller still passes ordinary numbers.

**Result.** In the [argument proof](../../scaffolding/tests/proof_lean_array_arguments.tower)
`enterUnchanged` derives the parameter binding for arbitrary initial
contents of the rest of the frame. For any finite list of checked
sites, `observeAll` proves that reading the guard source, guard
destination, load index and store index independently from the frame
gives exactly the sites produced by argument substitution.
`projectedReads` combines this equality with the two allocation
outcomes. It requires every prior write in each history to target a
local declaration. Histories may differ in their lengths, targets
and written values. This overapproximates local interference. The
theorem does not yet execute the binding rows to derive confinement.
`readsBoth` uses both compiler projections. The example's
`observedValue` has separate 32-bit and 64-bit implications so the
64-bit case also covers arguments that are too large for 32 bits.

**Earlier runs.** A standalone version imported the 212-result
module. All five new results reported no axioms. Lean and Tower
with one and four workers accepted 3,258 declarations. Replacing
each proof with Prop at expression 87 caused ten type mismatches.
The standalone value lemma required the pair to fit both widths.
The registered version removes that restriction.

Jenkins 971 repeated 630f64be9 successfully. The Wasm literal scan
passed all 72 edits with a worst broad repair of 127,913 ns. The
initial failure remains unexplained. The pipeline took 1,317.542 s
including about 418 s waiting for an executor and checking out
sources. Queue item 4456 expired before its wait could be isolated.
The artifact gateway returned HTTP 404 twice for each listed file
and the public receipt still named d9eec2ad2 at 08:13 UTC.

On 30b0b9832, tree `8ab301433fd4103fb6df5b4cfdd647a811d99cea`
passed 128 native checks, both sanitizer lanes, bootstrap comparison,
Node (556 passed, two skipped) and Playwright (227 passed, one
skipped). The hook hit 900 s after matching all 297 deployed assets.
The mobile project switch and result-pane checks took 57.7 and
51.1 s. They cover different resource lifetimes. No tests or
thresholds changed. The hook produced no receipt. I checked the
staged code byte for byte across the fast-forward to f824e7672,
retained both journals and integrated the frame proof before a new
full run.

**Reproduction on f824e7672.** In the same Linux proof build as
above, rebuild `tower-proof-check` and `tower-check-lean` and run
`ctest -V -R '^tower-proof-(guarded-transfer|lean-guarded-transfer|round|lean-offset-heap)$'`.
The first strict audit rejected a deprecation warning from Lean
4.37.0 despite a successful elaboration. I used `ite_eq_left` and
kept the exact audit comparison. All four checks passed in 94.35 s
on the rerun. The ordinary guarded export took 6.40 s and its
Lean audit and replay took 73.03 s. All 217 named results reported
no axiom dependencies. `leanchecker --from-export inferred_transfer.ndjson`
and both Tower worker counts accepted 4,002 declarations. The
export SHA-256 was
`2c572a1bb074a7d511741f07040ec0c97cb53d45ef91a359383a9f34881cc61b`.
The next obligation is to derive local write confinement from the
instructions and track the assignment to the returned scalar.

### 2026-12-23 · From the last element read to the returned value

**Decision.** Follow the actual slot numbers through the final
assignment. Returning a stale zero could otherwise appear correct on
every run where the last read was zero. Keep a failed read distinct
from a successful read of zero. No extra instructions, annotations or
runtime bookkeeping are required of a user of `forward`.

**Destinations.** The [destination check](../../scaffolding/tests/proof_lean_array_effects.tower)
decodes physical writes from the binding rows and the allocation
branch. It includes every guarded arm and distinguishes an element
store from the store through the address of the scalar result.
`Effects.confined` uses declaration bounds and the calling convention
to show that any declaration targeting one of the decoded physical
slots belongs to the local part of the frame. `Effects.proven` uses
that result to construct all four write histories for each copy.
This theorem requires both the previous instruction check and the
new destination check on the same projection. The latter alone does
not validate sources. An early proof by subtraction used propositional
extensionality. Decomposing a bound into an offset removed that
dependency. Eleven changes per width fail the destination check.

**Execution.** The [result evaluator](../../scaffolding/tests/proof_lean_array_return.tower)
first selects the non-null or null branch. It reads the actual
initializer on failure, skips the entire allocation arm and executes
the final copy and return. On success it constructs the local address,
loads through the array pointer, updates the addressed slot and
computes the operand of release and the returned value. A missing
read stops the evaluator. `Returned.heapValue` proves the read
succeeds on the modeled bytes after initialization and transfers.
`Returned.sameResult` proves that substituting arguments preserves
the instruction offset of the final assignment. `Returned.both`
therefore covers both target projections for all well-typed calls
under the earlier ownership and allocation premises. The fixture
changes ten operands on each width and observes a different answer
or release address. It also checks a changed failure initializer
and a missing successful-path read.

**Limits.** These are partial executable semantics. The bound on
destinations still assumes each actual local write is to a recorded
target. Success requires the owner slot to contain the allocation
address at the final load. The release operand is compared with the
address of the release in the earlier heap proof. There is no
simulation yet of every preceding instruction in this physical frame
or of every program passing the profile. The translation and earlier
primitive contracts remain trusted. Next derive the owner binding
through the intervening fills and transfers.

**Separate experiments on f824e7672.** The two standalone modules
imported the preceding 217-result proof. All five destination results
and fourteen return results reported no axioms. Both kernels accepted
3,296 and 3,295 declarations respectively. The independent Tower
checker rejected all 38 individual proof substitutions across one
and four workers. The preliminary return experiment supplied zero on
a failed read and proved that case unreachable. The registered
evaluator instead propagates a failed load.

**Combined check on d8b0c404f.** With the Linux configuration and
the four-test command from the previous entry, all four tests passed
in 97.18 s. The export took 6.07 s and its Lean audit and replay
took 76.26 s. The exact audit covered 236 named theorems with no axiom
dependencies. Lean's default kernel and Tower with one and four workers
accepted 4,079 declarations. The export SHA-256 was
`a7f421989eb6b0758ed45c32fc30c34ca484a5bad592f9413497177600ed6110`.

**Local qualification.** Tree `bd34408acf2e47a4091d7d074aa890a1cfd80c4c`
on f824e7672 passed 128 native cases, both sanitizer lanes, Node
(556 passed and two skipped) and Playwright (227 passed and one
skipped). The hook reached 900 seconds during deployment verification
after matching 297 files. Reusing verified inputs on the identical
tree reduced platform handoffs from 579 to 8 seconds and x86 and
Wasm differential tests from 404 and 257 to 37 and 43 seconds.
The two slowest browser cases share the instrumented catalog setup
and check different transitions. Both remain. I stopped the rerun
after 87 browser passes when d8b0c404f added the SwiftShader release
check. No commit or receipt was created. I verified the code patch
across the fast-forward and included both new proofs in the next run.

**Reloading Foundation.** The source projection used owner slot 3.
The emitted Foundation file reloaded with the owner in slot 4 and
allocation in slot 3. The initial control for the final instructions
seeded a hard-coded slot 3. The general result theorem replayed, but
the fixture assertion about a successful return of 42 failed on the
reloaded program. I stopped the run on tree
`67e5da0709427b0e312f24da9e089df142551c17` after about 170 seconds.
It produced no receipt. `Returned.bothLayouts` now reads the checked
owner binding, constructs a second layout with the two slots exchanged
and requires both the instruction check and the value tests to pass
there as well. The admission rule is unchanged.

The four-test rerun on d8b0c404f passed in 100.09 s, with 6.65 s for
the ordinary export and 77.89 s for audit and replay. To repeat the
reload, emit Foundation for `forward.tower` with the profile and use
that file for `--array-function` in the same export, keeping `score`
after the owner argument to include all fixture assertions. Both
exports passed the 236-result audit and Lean kernel. The Tower
checker with one and four workers accepted 4,080 declarations for
each. The registered source export SHA-256 was
`1c32c8a0eca009a122fa92cd8e73f9fbccb8f47f5d92aec7047bfeb8c6048e06`.

### 2026-12-23 · Keeping the array owner through intervening writes

**Question.** Can the proof establish that the last access and release
use the allocated address? The preceding theorem takes that fact as
a premise. Keeping the address live should require no extra fields in
the array and no lifetime annotation from the caller.

**Decision.** Reuse the existing decoder for the writes inside the
allocation arm. Include skipped bodies and even the six destinations
in the final instructions. This allows extra writes before the read
in the model. If any such write could overwrite the owner, the new
check fails. The result initializer and allocation run first. The
allocation and the alias used to test it have separate slots. The
[slot proof](../../scaffolding/tests/proof_lean_array_owner_slot.tower)
reads the instruction's comparison opcode and follows the stored
pointer through both copies. It proves that the actual tested value
selects the same arm as the earlier allocation semantics.

**Result.** For any finite list of writes to the decoded slots, in
any order, with any number of repetitions and arbitrary values,
`protectedSlot` preserves the owner's address. The declaration indices
of these writes map to physical slots through the same list used by
the argument proof. `entire` combines the four read histories per site
with the owner proof and the returned value. In `bothWidths`, a failed
allocation returns zero with no release. A successful one supplies the
predicted element from initialized bytes and sends the original address
to release. The theorem quantifies over all well-typed arguments for
each projected function. The checks reuse the previous guard, heap,
permission and lifetime results.

**Boundary.** The proof still assumes the actual local writes are
among the decoded destinations. The four parameter histories and
the history of writes before return can vary independently. A full
instruction simulation must derive those histories from a single
execution and prove the heap operations use the same operands.
The translation of typed Foundation and the earlier layout, guard
and primitive contracts remain trusted. The kernels check the exported
terms independently. This extension changes neither profile admission
nor generated program code.

**Experiments.** A standalone Tower generator on 9058a9dd7 first
allowed one optional write per slot. After removing two redundant
simplifier calls, the six named results reported no axiom dependencies.
Lean 4.37.0 and Tower with one and four workers accepted 3,325
declarations. A second version used the existing local write history,
including arbitrary repeated writes. Eight results reported no axiom
dependencies. The same kernels accepted 3,350 declarations. Replacing
one proof at a time by Prop at expression 103 gave 12 and 16
declaration type mismatches respectively. The registered version
also decodes the opcode. Its negative controls change the three pointer
bindings, opcode, four fill destinations and nine transfer destinations,
then drop the first row field or truncate the code before return.
These are 19 changes at each width.

**Previous qualification.** On d8b0c404f, tree
`011e13251c8c6fc7809ff5a5145e6be0df9dc207` passed the complete
local recipe in 851.818 s. All 128 native checks passed, including
the guarded transfer in 10.12 s. Address and thread sanitizer lanes
took 52 and 238 s. Bootstrap comparison took 453 s. Node passed 556
with two skips in 535 s. Playwright passed 227 with one skip in 667 s.
The new SwiftShader check passed in 8 s and all 297 assets matched.
The archive SHA-256 was
`9e5be000ccb5616cc514bc19fb468a1b35e88942cb030fc8e3f37945946e2774`.
Both editable examples and the imported guard matched their sources.
The clean build reproduced the focused Lean module byte for byte.
Changing each of the 36 argument, destination and return proofs to
Prop at expression 475 produced 72 type mismatches at the changed
records on the two worker counts. The push of 9058a9dd7 matched
the receipt and base. Jenkins queued item 4469 at 09:19:50.593 UTC.

**Registered replay.** On 9058a9dd7 plus this change, rebuild the
same proof targets and repeat the four-test command above. All four
passed in 100.36 s. Guarded export took 6.33 s. The Lean audit and
replay took 79.09 s. All 244 named results reported no axiom
dependencies. A local report filter initially missed the first name
because CMake prefixes its first message with two dashes. I compared
the corrected list to the previous 236 names followed by the eight
new names. Lean and Tower with one and four workers accepted 4,098
declarations. The export SHA-256 was
`4cbd4b8b8e144ad07b420175ae429868b9d77e13d7765bdb023230b60b9afd35`.
Changing each new proof term to Prop at expression 475 failed at all
16 intended records. Reloading the emitted Foundation for the example
passed with the same counts. Replacing the input with two consecutive
guarded transfers and omitting the fixture flag `score` gave 236 named
results and 4,054 declarations. The eight fixture-specific checks were
absent as expected. Both kernels accepted the new projection.

### 2026-12-23 · Deriving the array permission trace from instructions

A checked function can copy from one caller-selected array element
to another. What happens if a second copy reads the first copy's
destination? The earlier proof allowed four independent histories of
local writes per copy. It took the destinations of those writes as a
premise. The next check needs one execution that accounts for both
the values in the frame and the exact heap actions.

**Decision.** Keep the programmer interface in
[forward.tower](../../scaffolding/examples/proofs/stronghold_access/forward.tower).
The programmer supplies indices. The guard tests both bounds and
distinctness. The proof establishes why that test suffices, including
when the two indices came from different parameters holding the same
value. No extra representation, lifetime annotations or runtime
permission log are needed. This is one place where combining inferred
permissions and a proved library rule gives callers a simple interface.

**Construction.** The [Tower generator](../../scaffolding/tests/proof_lean_array_sequence.tower)
adds an executable interpretation of the flat projection from
[the typed tree](../../scaffolding/tests/proof_lean_array_bindings.tower).
It handles the scalar initializer, allocation and alias test, literal
stores, guard calls, conditional loads and stores, final read, release
and return. The tag, address slot, index slot and value slot are read
separately. A store uses the pointer still in the frame after the load.
The decoder takes no access history or proposed heap trace.

* `bindings` preserves all parameters and the initial zero through
  the allocation test. Physical slots can be permuted. Their separation
  follows from the existing declaration and calling convention checks.
* `fillPrefix` relates successive stores to initialized prefixes.
  `taken` identifies both effective addresses and the copied bytes.
  `guarded` uses the reconstructed guard and shows a skipped arm emits
  no heap action. `sequence` passes the resulting frame and heap to each
  following copy and leaves the exact unconsumed rows.
* `closes` executes the last load, indirect result assignment, release
  and return. It checks the release event on the current heap with the
  address read from the release operand.
* `sound` quantifies over any projection accepted by `connected`, under
  the earlier guard and readback theorems. `bothWidths` discharges those
  requirements and the concrete checks for the two compiler projections.
  For every typed argument list and initial frame, allocation failure
  returns zero with an empty trace. For every successful allocation
  satisfying the event and layout contract, the returned element agrees
  with the prediction. The **executed** trace has a safe, consuming
  segment, passes the permission check with accounted uses, and prevents
  later access or a second release of the retired identity.
* `callerBytes` covers a valid caller heap with no retirement in
  progress. The sorted allocator layout separates full capacities,
  including padding. Every previously live block is still found under
  its original identity after the call. All of its bytes and the result
  of reading that range are unchanged. The resulting heap is valid and
  idle, ready for another call. The new identity remains retired even
  when its former address is used again.

**Scope.** This covers the sequential projected array function with one
fresh allocation per call. The schedule checks the call with an empty
list of active borrows. A caller may own other live blocks. Carrying
its outstanding loans across the call and establishing the theorem
for all admitted programs remain open. Faithful projection from typed Foundation, the primitive and
layout contracts and the proof kernels remain trusted. The production
profile and generated programs are unchanged. Jenkins runs the ordinary
export. The Lean audit and independent proof replays are separate checks.

**Experiments.** A local two-copy example initialized 42, 2 and 7, copied
from the first argument through the second to the third and returned
element 2. In 24 compiler configurations, 125 triples including the
largest index at each width gave 3,000 expected answers. The direct
two-copy proof relied on fixed slot numbers. The new proof derives
slot separation and handles lists of arbitrary length. Initial uses of
natural number cancellation and list reassociation introduced a
dependency on propositional extensionality. Direct comparisons of the
slot offsets and the existing inductive `regroup` lemma removed it.
The example controls use the guard decision function directly.
They inspect values, addresses, action kinds and release identity on
the taken arm and test equal indices and both out-of-bounds cases.
Each width rejects ten changed operands that alter this trace and a
substituted store operand that still gives the expected trace on one
call. A changed source on an untaken arm also remains detectable.
A two-call control starts with a live byte and 15 padding bytes beside
a free block. It checks two uses of the same address with successive
identities, the preserved byte and last padding byte, the retired
identities and rejection of an attempt to issue the old identity.

**Validation history.** The first combined audit failed because the
name `fill` was ambiguous between an array operation and a slot
instruction. The standalone import exposed only one. Qualifying the
operation as `LifetimeOfArray.fill` fixed the combined proof. For the
initial empty-heap version all four registered tests passed in 103.61 s.
Lean and the one- and four-worker Tower kernels accepted 4,166
declarations for source and reloaded Foundation, and 4,116 for the
two-copy projection. These counts precede the caller heap proof.

**Previous qualification.** For e156e196a, tree
`9c8a6058c60b559118406102df6b2371f62bf895` on 9058a9dd7, the
first local run timed out after 900 s during deployment verification.
The complete rerun with verified inputs passed in 774.760 s. The site
archive SHA-256 was
`205d440c72d98600f3bf4443f36e1e4f8381d358c51ba60320c9e26f90995675`.
Jenkins #978 passed in 1,037.744 s including executor allocation.
The job queue waited 2 ms. The executor queue placeholder had an
inconsistent timestamp. The first timed phase began within 27 s of
the job start. All 128 native tests passed. Address and thread sanitizer
checks took 46 and 148 s, bootstrap 538 s, Node 631 s with 556 passes
and two skips, and browsers 796 s with 227 passes and one skip. All
297 site assets matched in deployment verification. Two gateway
attempts returned HTTP 404 for both archived files. Both public
receipts still named d9eec2ad2. Publication remains unverified.

**Registered caller proof.** On 182846887 plus this change I used a
separate Linux x64 Ninja build with Clang 19, Lean 4.37.0 and the
checked-in Linux bootstrap.

```sh
export PATH="$HOME/.cache/tower/stronghold-step3/lean-4.37.0-linux/bin:/usr/lib/llvm-19/bin:$PATH"
T="$HOME/.cache/tower/stronghold-evidence/owner-sequence/build"
CC=clang-19 CXX=clang++-19 cmake -G Ninja -S . -B "$T" \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo -DTOWER_PARSER_ONLY=ON -DTOWER_LEAN_KERNEL=ON \
  -DTOWER_LEAN_EXECUTABLE="$(command -v lean)" -DTOWER_COMPILER_JOBS=1 \
  -DTOWER_BOOTSTRAP_COMPILER="$PWD/bootstrap/linux-x64/towerc"
cmake --build "$T" --target tower-proof-check tower-check-lean tower-lean-successor \
  tower-lean-reader tower-lean-mutation -j8
ctest --test-dir "$T" --no-tests=error -V \
  -R '^tower-proof-(guarded-transfer|lean-guarded-transfer|round|lean-offset-heap)$'
leanchecker --from-export "$T/inferred_transfer.ndjson"
```

The four tests passed in 105.78 s, including 6.62 s for the native
export and 84.07 s for the registered Lean test. All 268 named
results reported no axiom dependencies. The export SHA-256 was
`a3af24701721320ca57a3d0d36deff9e60c5e9342bf6dc33a56a22b6e87a7742`.
Lean and Tower with one and four workers accepted 4,182 declarations
on both the source and the reloaded Foundation projection. Repeating
the export without the single-example `score` controls on the two-copy
function gave 259 named results and 4,127 accepted declarations.
The two projections differ in argument count, frame layout, initial
values, final read and number of guard calls. The result requires no
function-specific proof changes. Replacing each of the 24 new proof
terms in turn with Prop (expression 475) yielded a declaration type
mismatch at the edited record in all 48 runs across one and four
workers. The independent check required all 268 names on every run.

**Next check.** Allow a caller to retain its active loans. Show that
the same schedule can be inserted before any checked continuation
using those loans. Then relate this composition to actual calls.

### 2026-12-23 · Keeping caller borrows through an array call

Suppose a caller holds a shared read or an exclusive write on one
object. May it call a function which allocates a separate array?
The key obligation is that the function cannot consume the caller's
permission, change the protected bytes or authorize a later conflict.

**Decision.** Keep the caller's list intact and put the callee's
temporary permissions above it. The [instruction proof](../../scaffolding/tests/proof_lean_array_sequence.tower)
now exposes the exact trace as `actualTrace`. Its equality with execution
comes from the checked instructions. The caller proof uses that equality.
The caller does not supply a list of writes, a runtime permission table
or a lifetime annotation.

The [loan proof](../../scaffolding/tests/proof_lean_array_loans.tower)
establishes the following results.

* `splice` starts with a checked, fully consumed action sequence.
  Its accesses, retirements, moves and grants must be compatible with
  the caller's loans. Checking the combined sequence from the original
  heap then gives exactly the same Boolean as checking the continuation
  on the resulting heap with the original loans. Revoking a callee loan
  removes it even if the caller has an identical shared loan underneath.
* `localCall` derives compatibility. The old loans lie in live blocks,
  so they can name neither zero nor the fresh identity. Every access
  and grant is on that fresh object. The frame theorem preserves the
  original blocks and their bytes, and the old loans remain live.
* `composeCall` uses the instruction theorem for any supported
  projection. `scopedAtBothWidths` instantiates it on the two actual
  projections for all typed arguments and initial frames. The null
  branch leaves the machine and caller permissions untouched.
* `resume` composes the checked segment and any safe continuation
  accepted from the new heap. It proves permission acceptance, the
  declarative permission rules and the accounting of actual accesses.
  `nest` composes the permission equalities across consecutive calls.
  `closeLoans` covers returning every loan. An overlapping store, a
  read overlapping an exclusive loan or retirement of a borrowed
  identity still fails while the conflicting loan remains active.

**Boundary.** This is a sequential rule for a callee with a fresh,
private array. `ActiveLive` means each initial loan lies in a live block.
It alone does not establish how the caller acquired the loans, whether
all shared bytes were initialized or whether the loans were mutually
compatible. The theorem preserves the supplied permissions. It cannot
justify a conflicting initial list. General function effects, escaping
references, arbitrary aliasing, concurrent access and faithful extraction
from all accepted Foundation remain open. The production checker,
ordinary Tower and the generated machine code have no changes here.

**Checks and failures.** A first standalone proof repeated the
instruction argument. Naming the trace let the second version reuse
the result. Lean and Tower accepted 3,353 and 3,361 declarations
respectively for the two versions, with 18 and 24 axiom-free roots.
All 84 individual replacements failed at the changed declaration
across one and four workers. The second mutation driver initially
matched multiple namespaces ending in `Continue` and stopped before
changing a term. Resolving all name components from the root fixed
the selection.

The first full local hook on 182846887, tree
`74220a4db5fafd36394b9756ea9f517795745ea2`, timed out during
deployment verification at 900 s. It had passed the 128 native tests,
core checks in 565 s, bootstrap in 453 s, Node in 527 s with 556
passes and two skips, and Playwright in 664 s with 227 passes and one
skip. All 297 assets matched. The three slowest browser checkpoints
covered switching projects on mobile (55.8 s), cancellation on mobile
(50.9 s) and recompiling a fragment on desktop (48.9 s). These exercise
different failures. I kept all three, kept shared setup for the
Stronghold controls, and retained the hook's input verification for retries.
No receipt or commit was issued. Main advanced during the run and I
integrated 359f7009f before qualifying the combined changes.

Repeating the commands above on 359f7009f plus these changes passed
all four tests in 105.19 s. The native export took 6.22 s and the
registered Lean test took 83.94 s. All 292 named results reported
no axiom dependencies. The exported records had SHA-256
`fa130a1472ad692248455f79e37239254737848c2a0bb0d781c66c033a5f63b1`.
The source and the reloaded Foundation both passed Lean and Tower
replay with one and four workers, 4,223 declarations each. The
three-argument, two-copy input omitted the ten example-specific
controls and passed with 282 named results and 4,163 declarations.
The new controls on both widths use shared and exclusive loans with
taken and skipped transfers. They compare returning the loan before
and after a read, write and release and also try leaving it outstanding.

Replacing each of the 48 sequence and loan proofs in turn with Prop
(expression 475 in this export) produced a declaration type mismatch
at the changed record on all 96 replays. Both worker counts required
all 292 names. This tests rejection by the independent checker.

**Next check.** Derive the initial live loans from the caller's checked
grants, including overlapping ranges and partially initialized blocks.
Start and end the whole proof with no outstanding loans. Relate those
grants to the program that calls this function.

**Qualification retry.** On 359f7009f, tree
`637d7ec80bd37dbdbc0f108f83b3a10238e9e579` also hit the 900 s
limit during deployment screenshots after matching all 297 assets.
Playwright took 660 s with 227 passes and one skip. The slowest cases
covered mobile project switching (53.5 s), cancellation (50 s) and
desktop VFS edits (48.6 s). All three retain distinct coverage.
There was no receipt or commit. I integrated c63540b39 and kept
the complete recipe with the hook's verified input reuse.

### 2026-12-23 · Splitting and restoring exclusive access across a call

**Decision.** The compiler can find simple loans. A library can also
prove a stronger access rule once and expose a checked operation with
ordinary numeric arguments. The first example uses a runtime cut.
A caller temporarily gives up exclusive access to the whole array,
holds two views across a call, writes through either view by its own
relative index and recovers the whole array. The cut does not have to
be a compile-time constant.

The [grant proof](../../scaffolding/tests/proof_lean_array_acquire.tower)
checks a supplied list of caller loans from an empty permission state.
It checks oldest first. The object identity and byte interval must
be live, overlapping requests must both be shared, and shared reads
must already be initialized. An exclusive request can cover bytes
yet to be initialized. `grantsChecked` proves exact agreement with
the permission checker for every continuation, including rejected
lists. `frameCall` restricts the frame property to each borrowed
range, proves that every loan can be acquired again after the call,
and closes the schedule with no outstanding loans.

The [slice proof](../../scaffolding/tests/proof_lean_array_slices.tower)
uses the existing heap operations and permission checker.

* `Slices.check` checks the cut against the element count, then each
  relative subscript against the chosen half and each value against
  the array's scalar representation. A valid cut alone does not imply
  that a later subscript is in bounds.
* `Slices.write` derives a correctly aligned, in-bounds typed store
  to the live object. The opposite reservation stays active. The
  stored value reads back and every byte on the other side retains its
  value and initialization status. `untouched` extends the latter
  guarantee to any number of writes confined to one side.
* `Slices.run` handles any interleaving in a single sequential thread.
  Each write consumes one scalar action. Its reservation is returned
  immediately before that action and restored immediately afterwards.
  The generated schedule allows no intervening operation. Rejoining
  returns both views and restores the parent's exclusive right.
  `restore` proves equality of permission decisions on **every**
  subsequent continuation with that right held. `Slices.sound`
  includes a consuming safe history and a complete permission
  derivation, from no loans to no loans.
* `SliceCalls.both` instantiates this composition for the compiler's
  two function projections. For every valid matching-width caller
  array, typed argument list, initial frame, admissible cut and checked
  sequence of writes, the projected function preserves both views,
  then the caller can carry out its writes and recover the parent.
  Both a null allocation and a successful checked allocation are covered.

**Limits.** These are sequential results about the Foundation model.
The function is projected from typed Foundation. The caller's split and
relative writes are inputs of the model. There is no new slice API,
automatic inference for arbitrary programs, generated runtime checking
or general concurrency theorem in this change. The projection,
layout and primitive contracts and the proof kernels remain trusted.
The compiler, backend and generated executables are unchanged.
Performance measurements on user programs would measure the previous
implementation. The cost measured here is proof replay.

**Evidence.** The separate grant, slice and call proofs had 13, 17
and four axiom-free results. Lean and Tower with one and four workers
accepted 3,383, 931 and 3,431 declarations respectively. Altering
each theorem term in its own export produced 26, 34 and eight rejections
respectively. The first slice audit used propositional extensionality
in a multiplication identity. Reusing the inductive `elementSum`
proof removed that dependency. Explicitly naming the checked slice
operation and dispatch function disambiguated the composition.
Controls exercise empty sides, a partially initialized array, the same
numeric index on two sides, a store through the wrong side, an early
attempt to rejoin and a conflicting subsequent store. These share
the existing guard export on both target widths.

A separate initializer experiment used the same typed program for
the array function and each literal call followed by a print. It
checked argument widths, declaration order, direct binding and the
printed operand. It proved the expected output sequence and preservation
of legal caller loans for arbitrary checked allocation choices. Source
and reloaded Foundation each passed both kernels with 3,443 declarations.
A two-copy example with 125 calls passed with 3,432. This experiment
is outside the registered suite. The next step is to reconstruct the
caller operations from the program in the registered exporter, and
connect them to a proof about checker admission.

**Prior qualification.** On c63540b39, tree
`abb180b25035c4af35d69805ec5c26b486f491d3` passed the 128 native
tests, both sanitizer lanes, bootstrap, packaging, Node (556 passes
and two skips) and Playwright (227 passes and one skip). The full run
failed at the Wasm recursive slots timing gate. Revision 2 executed
83 of 84 operations in 1,054,263 ns against a fresh 299,762 ns, over
the 949,643 ns limit. That fixture reported zero refusals, wrong results,
fallbacks, history failures and excess peak memory. All twelve isolated
repetitions of the same Wasm and host passed with worst repairs from
779,648 to 812,467 ns. The isolated results do not qualify the tree.
The hook issued no receipt or commit. I kept the timing check and
integrated e6a9d42fc before testing the combined proof.

**Combined replay.** On e6a9d42fc with these changes, the four
[registered checks](#2026-12-23--deriving-the-array-permission-trace-from-instructions)
passed in 107.38 s. The native transfer export took 6.21 s and
the registered Lean test took 86.31 s. The 326 audited results
reported no axiom dependencies. Lean and the independent Tower
checker with one and four workers accepted 4,316 declarations.
The exported record SHA-256 was
`bd6f5153b2f5bb1a2fbe507e9f36c59a18957b5572767d82927ede99371cb64a`.
An extra comparison initially read unqualified names inside the
source namespaces. Reading the fully qualified names from Lean's
audit matched the registered list exactly.

### 2026-12-23 · Checking the caller of an owned array function

**Decision.** Use a small executable check for ordinary code and a
reusable theorem for the memory that the caller may still borrow.
A program can use one result to select an index in another call.
It should require no user proof and no lifetime annotations. Extend
the optional proof exporter to check these uses. Keep the function-only
mode for callers outside this fragment. The production profile and the
pointer grammar are unchanged.

**A wrong assumption.** The first experiment accepted emitted Foundation
but rejected the corresponding Tower source. In a four-result program the
compiler first reserves the named variables. On the 32-bit target it
stored the first temporary in slot 4 at offset 16, then copied it to
slot 0 at offset 0. Reloading the emitted program put the same values in
slots 0 and 1. Ascending physical addresses do not establish execution
order. An intermediate result proved ordered placement with padding.
It still missed this source layout.

**Construction.** The [Tower exporter](../../scaffolding/tests/proof_lean_array_entry.tower)
reconstructs the entry and function in the same admitted typed program
at each width. It keeps the actual slot, byte offset, initializer,
callee and print operand. A variable read requires the same slot *and*
offset already initialized. Every new binding requires a fresh slot
and disjoint, aligned bytes inside the frame. A call must select the
checked function, supply the right arity and use representable words.
The executable decision accepts out-of-order placement and padding.

The abstract evaluation uses slot identities. The execution model
reads little-endian bytes at recorded offsets, uses them as call
arguments, executes the earlier checked function, stores a result and
reads each print operand. The proof maintains agreement after each
declaration. It preserves padding and all previously initialized words.
For any valid idle heap, admissible incoming loans and allocator
satisfying the event contract, `Initializer.sound` proves the projected
entry can execute and produces the specified numeric outputs for the
actual allocation choices. The same outputs, allocation choices, final
heap and heap actions work for *every* initial caller frame and every
choice of callee scratch values. Padding may retain its original bytes.
The provider can depend on the instruction position and heap.
`Initializer.supplies` also establishes the contract for the checked
model provider that treats an invalid offer as allocation failure.

`Initializer.restored` carries the two sides of a caller array through
the **whole entry**, then checks relative writes and restores exclusive
access to the parent. It uses the earlier permission theorem about
arbitrary subsequent operations. The split, cut and writes are still
model inputs. The typed program supplies the initializer and callee.

**Evidence.** The [editable example](../../scaffolding/examples/proofs/stronghold_access/forward.tower)
keeps all four previous requests. The fifth uses the first result as
its destination. Normally this is 42, which is out of range, so the
answer is 7. If only the first allocation fails, that index becomes
0 and the fifth answer becomes 42. In the model all five allocations
can fail. All answers are then zero. These checks include a preexisting
live object. All 16 local runs of the original and reloaded example
matched the successful case across both interpreters, widths and
profiles. Allocation failure here is a checked model case.

On 1fdb11c6d with this change the four registered tests below passed
in 125.14 s. The native transfer export took 6.71 s and the Lean test
102.90 s. All 346 named results reported no axiom dependencies.
Lean's default kernel and Tower with one and four workers accepted
4,450 declarations each, both for source and reloaded Foundation.
The registered NDJSON SHA-256 was
`28665e764e5a4e8bbb66bc665069b39cb83a7292b3cc9b0d5d76cbdc3555ddf9`.
Replacing each of the 20 new theorem terms separately with the
expression for sort zero produced 40 rejections at the changed
declaration across the two worker counts. The function-only output
remained byte-identical to the prior registered proof.

```sh
CC=clang-19 CXX=clang++-19 cmake -G Ninja -S . -B build/proofs \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo -DTOWER_PARSER_ONLY=ON \
  -DTOWER_LEAN_KERNEL=ON -DTOWER_LEAN_EXECUTABLE="$(command -v lean)" \
  -DTOWER_COMPILER_JOBS=1 -DTOWER_BOOTSTRAP_COMPILER="$PWD/bootstrap/linux-x64/towerc"
cmake --build build/proofs --target tower-proof-check tower-check-lean \
  tower-lean-successor tower-lean-reader tower-lean-mutation -j5
LEAN_NUM_THREADS=3 ctest --test-dir build/proofs --no-tests=error -V \
  -R '^tower-proof-(guarded-transfer|lean-guarded-transfer|round|lean-offset-heap)$'
leanchecker --from-export build/proofs/inferred_transfer.ndjson
```

**Controls.** The executable checks reject a different target, wrong
arity, unrepresentable argument, self or forward reference, mismatched
slot and address, overlapping stores, misalignment and a short frame.
A stale print address can still print the expected value. Earlier
experiments verified two other safe programs that deliberately *name*
an earlier variable at its proper address. Missing initialization,
a premature read, wrong arity and a 32-bit literal overflow failed
compilation. Arithmetic, reassignment, an empty caller and an integer
print outside the supported word type compiled but failed entry export.
These limits on projection are gaps in program coverage.

**Trust and next check.** The separate proof concerns the sequential
projected Foundation subset. It assumes faithful projection, a separate
aligned global frame, the operation semantics, the allocator and
primitive contracts, and sound kernels. Numeric results precede text
formatting. It does not verify arbitrary accepted programs, the backend,
the runtime allocator, general slice inference or parallel access.
Simple source reassignment may lower to creating an address, saving
it and writing through it. The next proof must recover the intended
object, check the address lifetime and preserve unrelated values.

**Previous qualification.** Tree
`6d754d7a8d69b7671fdd028f4c1887a37d6aca89` on 4f4ca85fb passed the
local hook in 775.512 s after a prior timeout. I verified the archive,
packaged examples, base and tree before pushing 91ff630a9. Jenkins
#985 selected that commit and passed in 1,038.064 s including 128 native
tests, sanitizers, bootstrap, packaging, 556 Node passes with two skips,
227 browser passes with one skip and verification of 297 assets. The
pipeline queue wait was 1 ms. The executor queue timestamps were
inconsistent, so pipeline duration bounds the executor time. Both
artifact downloads returned HTTP 404 twice and the public receipt
still named d9eec2ad2. Publication remains unverified.

**Local extension, separate from the registered caller.** A seven-call
experiment added `var saved = first`, assigned zero to `first`, read it
again, restored it from `saved` and read it again. Taking the second
address precedes a fresh scalar copy. Retaining that copy matters.
A proof that always expects an adjacent address and store misses the
compiler's actual output. The source uses slot 0 at offset 0. Reloaded
Foundation uses slot 1 at byte 4 or 8. Both versions passed the
experimental checker, which tracks every reserved slot, hides address
temporaries from scalar reads, permits intervening copies and consumes
the matching write permission. The model assumes a live separate frame
at a nonzero aligned base with room for all slots. The address bytes
may differ between runs. The callable arguments must agree.

For the local experiment on 44016b19d plus the caller changes, Lean
4.37.0 and the one- and four-worker Tower runs checked 3,603 declarations
per input. All 18 named results per input reported no axiom dependencies.
Replacing each named source proof separately failed at that record for
both worker counts. All 16 interpreter combinations of source and
emitted Foundation, two profiles, two interpreters and two target
widths printed 42, 7, 7, 7, 7, 42, 7. Failure of just the first
allocation gave 0, 7, 7, 7, 42, 42, 42 in the model. This extension
still needs integration with the registered exporter. The registered
caller above continues to reject reassignment.

**Replay and qualification.** All 57 optional proof tests passed on
91ff630a9 in 3,630.29 s during separate local work. The generated
transfer source, records and both kernel reports matched the earlier
focused run byte for byte. The first attempt to qualify the caller
on 44016b19d reached the 900 s local limit after 227 browser passes
and one skip. The Wasm differential stage was incomplete. No receipt
or commit resulted. The retry used the same inputs and complete
recipe. Main advanced to e0dabd846 during the retry. The journal
entries were combined and the changed base requires fresh qualification.
The prior-base retry passed the full recipe in 796.266 s with 227
browser passes and one skip. The hook refused the stale base. No
commit or reuse of that receipt on the updated tree followed.

### 2026-12-23 · Checking assignments and all seven allocation results

**Decision.** Use an inferred, single-use write permission for the
temporary address the compiler produces for an assignment. Leave the
programmer's [ordinary assignments](../../scaffolding/examples/proofs/stronghold_access/forward.tower)
alone. A separate checked theorem can then exploit facts such as the
separation of the caller's stack from every allocation. No lifetime
annotation or proof appears in the example. The build profile and
the function-only proof keep their existing scope.

**From Foundation to a write.** The [entry projection](../../scaffolding/tests/proof_lean_array_entry.tower)
reads the resolved binding, slot, offset, target type and operation.
A direct write replaces an initialized word. An indirect write needs
a matching earlier address of an initialized word. Scalar copies can
intervene. No call, print, direct write, second address or end of
input can intervene. The address slot remains reserved and hidden
from scalar reads after use. The byte evaluator loads and resolves
the address and writes through it. The proof relates that operation
to changing just the intended binding. It preserves agreement for
the other words, padding outside the write footprint, checked heap
accesses and existing caller loans.

For source input the destination is slot 0 at byte 0. After reloading
Foundation it is slot 1 at byte 4 or 8. Each layout has 17 slots,
68 or 136 bytes. Replacing the two indirect assignments by direct
Foundation writes gives 15 slots, 60 or 120 bytes. Each projection
was checked separately. The controls include an unmatched write,
reuse of an address after a store, a misleading offset, a read of a
temporary as an integer, a call during an unfinished assignment and
an address that would exceed the target width.

**Separation.** A legal block list can contain a free block starting
at 16. An allocator may reuse that block. Structural validity alone
cannot justify a disjoint caller frame. The [boundary proof](../../scaffolding/tests/proof_lean_array_boundary.tower)
takes the evaluator's `MeaningBase` and `MeaningStack` and checks them
against the two models. The stack begins at 16 and the initial heap
boundary is 4,194,304. Both padded frames fit. `Reserved` requires
enough memory and *every* block, free or live, to start at or above
the boundary. It holds initially and survives first fit, splitting,
resizing, retirement and merging. Every prefix of the checked heap
history preserves the bytes below the boundary. The controls reject
the low free block and an undersized heap and admit a block starting
exactly at the boundary. `Cells.StackBoundary.begins` starts with the
empty heap and the checked provider for any proposed allocations.
For other heaps `both` assumes validity, no pending retirement, this
reservation, admissible incoming loans and a valid provider.

**All allocations.** The caller saves its first answer, assigns zero,
calls again, restores the answer and calls once more. In the model
`Initializer.Scores.answers` proves the expected numbers for all
128 choices of seven allocation outcomes at each width. The proof
splits only on the first choice. `Scores.result` relates that
specification to the byte evaluator. The numbers are 42, 7, 7, 7,
7, 42, 7 on success, 0, 7, 7, 7, 42, 42, 42 if only the first
allocation fails and seven zeros if all fail. Different layouts can
give the provider different instruction positions. The comparison
assumes the same choices.

In a negative control a direct assignment replaced the third answer
with the second just before printing it. All eight Graph and Fast runs
across both profiles and widths gave the ordinary success output.
Even the three concrete allocation checks passed. If only allocation
three fails, the answer should be 0 and the edit prints 7. Lean failed
the general output proof at both widths, while the memory and stack
theorems still passed. The failed proof was discarded.

**Reproduction.** On d0f7582b1 plus these edits the four registered
tests in the [caller recipe](#2026-12-23--checking-the-caller-of-an-owned-array-function)
passed in 133.27 s. The native transfer export took 6.65 s and the
Lean transfer test took 110.85 s. Lean 4.37.0 reported no axiom
dependencies for any of the 390 requested results. The default Lean
kernel and Tower with one and four workers accepted the source export
and both Foundation forms, 4,570 declarations each. The registered
export SHA-256 was
`79b2e114a0a3464b03f8f5dac887c1b6a4f5b4c52963caac661b003981921bc6`.
Run the same export with the emitted Foundation as the argument to
`--array-entry` to check the reloaded layout. For the direct form
replace each address and matching store with a single assignment to
`first`, preserving the right hand side. For the negative control
insert `v0_3 = v0_2;` before `print(v0_3);` in that direct form.

**Scope.** This proves properties of checked sequential projections.
The first proof separates the caller byte array from the heap byte
array and shows the modeled heap cannot write in the caller range.
The next proof below executes both on a single byte map.
The typed Foundation projection, primitive contracts, model connection
and proof kernels remain trusted. A whole-profile safety theorem,
general escaping borrows, concurrency and backend correctness remain
open. Accepting a program with `--profile stronghold` does not run
this optional proof.

**Prior qualification.** On e0dabd846 the tracked hooks qualified
tree `f3cc4467e9ea432e82d8ba1885ee2587327de773` in 796.019 s.
The dependent caller landed as d0f7582b1. Jenkins #990 queued for
1 ms and failed after 976.353 s. Wasm isolated_heap edit 18 executed
81 of 88 operations and took 3,265,543 ns against a 594,366 ns limit.
Wrong results, refusals, fallbacks, history failures and excess peaks
were each zero. Thirty idle local Node v24.22.3 repetitions on that
tree and the complete local splice phase passed. The maximum broad
edit across the thirty was 107,944 ns. The cause of the remote outlier
is unknown. No threshold or test changed. Jenkins #991 selected the
same commit after 5.689 s in the queue.

**Qualification follow-up.** Jenkins #991 passed in 934.346 s
including the splice suite, whose worst broad Wasm isolated_heap
repair took 62,327 ns. All 128 native tests passed. Browser results
were 227 passes and one skip. Jenkins listed both site artifacts.
Two download attempts through the gateway returned HTTP 404 and
the public build receipt still named d9eec2ad2.

Each of the 41 initializer and 23 stack boundary terms in the new
registered export was replaced separately with the expression for
sort zero. Requiring all 390 theorems gave 128 rejections at the
changed records across the two worker counts. The first full local
qualification of this extension on d0f7582b1 timed out in the
595 s core phase at 109 of 128 native tests. The registered native
transfer case passed in 9.76 s. The rest of the run ended after
898.30 s, with 227 browser passes and one skip. No receipt or
commit resulted. Main advanced to 6c0d137c7 with a new bootstrap.
The shared journal entries were combined. The next run uses that
base and the complete recipe without concurrent proof checks.

On 6c0d137c7, tree `ead6cc561f12859de2187c8f35581358a9919ea1`
reached the 900 s limit during local deployment checks. The retry
on that exact tree failed in 695.11 s. Core passed in 313 s and
Playwright completed with 227 passes and one skip. Wasm callback
edit 2 executed 36 of 37 operations in 824,245 ns against a limit
of 819,240 ns. Wrong results, refusals, fallbacks, history failures
and excess peaks were all zero. Thirty idle reruns on those inputs
passed, with the maximum broad edit per run between 575,496 and
782,663 ns. The complete splice phase passed on rerun too. The
cause remains unknown. Neither run qualified the tree. No limit
or test changed. Main advanced to af55b76ed. The four proof checks
passed again in 127.90 s with identical Lean source, exported terms
and both Tower reports before the following addition.

**One byte map.** The important case for the programmer is the
second use of `first`. A store through a saved address must reach
that variable even when another instruction intervenes. In the
[shared memory evaluator](../../scaffolding/tests/proof_lean_array_unified.tower)
the caller decodes the address from bytes and writes there. A call
receives the very same memory. A missing byte fails a read. A stored
zero reads back as zero. The environment that describes the expected
values serves only in the proof.

`Unified.progress` derives successful execution, the printed values,
the final readable slots and a trace of the actual writes and heap
actions by induction over accepted instructions. Each write is aligned
and contained in the frame. Heap actions respect the incoming loans
and preserve stack bytes. The proof uses `Mounted.replay` for each
callee segment. For a fixed sequence of heap actions, arbitrary
replacement bytes below the heap boundary preserve every heap read,
including reads from a block being moved. At every prefix those
replacement bytes remain intact. This does not assume an allocator
will pick identical events when it can observe different bytes.

`Unified.sound` requires the function contract premises, checked
initializer, room and separation. It quantifies over valid idle
heaps with the reserved prefix, admissible incoming borrows, proposals
and callee seeds. `Unified.entries` discharges the program premises
for the two emitted targets. With the initial machine, `Unified.answers`
also proves the seven-call output for the actual allocation outcomes.
The result does not yet justify arbitrary typed Foundation programs
or general accesses to escaping pointers. The existing projection
and primitive assumptions still apply.

**Combined check.** Run the four tests above including
`tower-proof-lean-guarded-transfer`. On af55b76ed plus this change
they passed in 141.86 s, including 6.44 s for the native transfer
and 120.20 s for its Lean test. All 420 named results were free of
axiom dependencies. Lean's default checker and Tower with one and
four workers accepted the source, reloaded Foundation and direct
assignments with 4,644 declarations for each input. The registered
record SHA-256 was
`0948964cc087ae2706ee13aab5acba3cb183fff77a1408dee971ee24841fc84f`.
For a smaller control, keep the first call in the direct form, print
its result and remove the remaining entry instructions. Omit
`score` before `--array-entry`. All three replay configurations
accepted this one-call case, with 399 audited names and 4,542
declarations. The score-specific clauses were absent. Before
integration, replacing each of the ten prefix and twenty shared
memory proofs with sort zero produced 60 rejections at the edited
declaration across both worker counts.

Local qualification on af55b76ed, tree
`6c87e69958c9881bb5f3c82a520bc00fc4c6289c`, reached the 900 s
deadline. Reusing verified build inputs, the full retry failed in
699.26 s on the recursive Wasm slot edit at revision 2. It ran
83 of 84 operations in 878,740 ns against a limit of 874,778 ns.
The entire splice test passed in isolation. Two of 30 additional
idle runs missed the time bound. In 20 paired diagnostic runs,
normal Node settings missed it twice and eager, synchronous Wasm
compilation never missed it. First-use compilation may contribute.
Neither diagnostic settings nor a relaxed limit qualify the build.
Keep all cases and measure the full recipe again on 0175e0926.

On 0175e0926 the complete local Jenkins recipe passed in 839.662 s
on tree `304ba159e9d95063f4a4895377a881e720ca03b2`. All 128
native tests, the sanitizer checks, both differential targets,
the splice timing tests and bootstrap passed. Node had 556 passes
and two skips. Playwright had 227 passes and one skip. All 297
deployed assets matched locally. Main advanced to 72a962ae7, so
the hook prevented a commit on the old base. Qualification must
run again after integration.

On tree `a90df8ee6120c6b6c0ab1df11c5f1aac4eb28cd5` based on
72a962ae7 the first full run timed out at 900 s inside deployment
verification. The retry passed in 787.815 s with the same patch on
the same base, including all 128 native tests, both sanitizers,
both differential targets, bootstrap, timing, packaging and all 297
deployment checks. Node had 556 passes and two skips. Playwright had
227 passes and one skip. The new serial trace checks on c21fc0de3
arrived during the retry. The hook blocked the commit and both
journal additions were combined for requalification. No checks were
dropped or relaxed.

### 2026-12-23 · Comparing actual caller reads with the shared memory proof

**Reason for the check.** Two variables can have the same value.
An execution could print all the expected numbers, perform the same
writes and still load the wrong variable. In the 32-bit source
example the first result is 42 at address 24. It is copied to address
16. The next instruction must read 16. Changing its read address
back to 24 leaves the data unchanged. A comparison of values and
writes alone cannot distinguish these traces.

**Decision.** Keep admission independent of the example. The recorded
score run first requires `stronghold_check`, the array function check
and the exact entry projection. Then a separate execution of the typed
Foundation supplies a certificate. The [executable semantics](../../scaffolding/compiler/foundation_meaning.tower)
already models checked heap pointers. A local result assignment was
previously unsupported in this mode. The optional trace now also
tracks a single pending write to an initialized, aligned word of
the same frame. A heap pointer slot cannot be used as this permission.
Copies and a simple indexed read may intervene. Any other operation,
a different binding, changed address or unmatched write fails the
recording. The permission is consumed on use. The ordinary Tower
path and the function and initializer theorems without `score` keep
their existing behavior. This change adds no dynamic checks to the
generated program.

**Link with execution.** The [agreement check](../../scaffolding/tests/proof_lean_array_concrete.tower)
uses the recorded allocation events as proposals. The provider still
validates each one. It compares the returned heap metadata, heap
operations in order, print values and every caller load and store.
Each caller access carries its address, value, kind and the number of
events, heap scalar accesses and prints already observed. The history
audit checks absolute scalar indices and byte offsets as well as
initialization, typed accesses and each byte. The comparison with the
per-call action records omits the numbering fields that start over
inside each call.

`Concrete.tracks` takes a protected shared memory execution and any
initial reconstruction agreeing below the heap boundary. It proves
that applying only the caller writes maintains agreement, including
missing bytes. After every prefix of a heap segment any load wholly
below the boundary gives the same result. `Concrete.paired` uses this
property, the entry theorem and both certificate checks to establish
agreement, the allocation-dependent output, a protected execution and
the final caller state. The score execution has 14 heap events, 25
scalar accesses, 19 caller writes, 19 ordinary caller reads, two reads
of address temporaries and seven printed numbers at each width.
Reloading Foundation changes the frame layout. Each comparison uses
the offsets in its own input. Direct assignments have 17 caller
writes and no reads of address temporaries.

**Negative controls.** The executable model must reject a redirected
result address before the write, even though the new address is
aligned and in the same frame. The Lean controls keep the prints
unchanged and alter a value, exchange two writes, change a heap event
count, substitute an allocation identity or redirect the read of the
second copy. All five comparisons must fail on both widths. An initial
library lookup introduced choice and propositional extensionality.
Replaced it with structural recursion on the event list. Discarded
a failed intermediate export containing invalid comment syntax and
reran the corrected Tower emitter.

**Limitations.** These are checks for a sequential program with a
scoped array and one concrete execution per width. The general proof
of all 128 allocation choices is separate. This example always has
successful allocations in the observed trace. The recording uses the
existing executable model and a finite fuel budget. It does not
establish a universal compiler translation theorem or cover escaping
references, other call shapes, arbitrary callee stack accesses or
concurrency. The typed translation, projection, observation code,
primitive contracts and checking kernels remain trusted.

**Reproduction.** On c21fc0de3 with this change, run the four
[caller tests](#2026-12-23--checking-the-caller-of-an-owned-array-function)
with Lean 4.37.0. Building just the two checker targets with three
jobs took 68.92 s. All four registered tests passed in 152.63 s.
The native transfer took 6.98 s and the Lean transfer took 129.69 s.
All 427 requested names reported no axiom dependencies. The default
Lean kernel and Tower with one and four workers each accepted the
source, reloaded Foundation and direct assignments. The Tower checker
accepted 4,716 declarations per variant. The registered source export
has SHA-256
`1feafddf26600ae1b426fcf4c8aa607ece9727edc33017a93bf60c19410d1321`.
The standalone source module produced identical Lean text and both
checker reports. The records differed only in 578 occurrences of
the module name. In the standalone export, replacing the value of
each of the seven new theorems with sort zero individually gave 14
rejections at the changed declarations across both worker counts.
The single-call control without `score` emitted the previous proof
unchanged.

**Following the reads, separate replay.** In a reloaded Foundation
control I changed the first printed word's source from `first` to
`v0_0`, the earlier result that initialized it. All 16 runs agreed
across the original and edited programs, both profiles, Graph and
Fast, wasm32 and x86-64. One observed read changed from 20 to 16
on wasm32 and 24 to 16 on x86-64. The general agreement theorem
validated the changed record. Swapping the records in either direction
failed on each width. The original example's negative control
specifically expects a read of the copy, so the comparison used the
general theorem directly.

A separate local extension derives the recorded caller reads by
induction. Starting from a valid idle heap with a reserved frame
containing no readable words, each ordinary or temporary address
read has a most recent write at the same aligned address. Every
byte of the read is initialized. Every prefix of a heap segment
preserves the caller's values. The result quantifies over admissible
loans on existing heap objects and allocator proposals, including
allocation failure. It uses the checked initializer, frame bounds,
readback and dispatch laws. Lean 4.37.0 reported no axioms for the
two groups of nine names. Lean and Tower with one and four workers
replayed the exports. Tower accepted 3,846 and 3,716 declarations
and rejected all 36 individual term replacements at the changed
declarations. These experiments concern the projected sequential
fragment and run separately from the registered test. The next
step is to incorporate the derivation in the regular proof export
and remove the restriction on pre-existing frame contents.

**Local qualification.** On c21fc0de3, tree
`948dae7ef06b7f2946a03e55e9607d8b1be13ec6` reached the 900 s hook
deadline during local browser verification after 297 asset matches.
The full retry on the identical base and tree passed in 773.879 s
with 128 native passes, both sanitizer lanes, bootstrap comparison,
556 Node passes and two skips, 227 browser passes and one skip,
packaging and verification. The hook prevented a commit because
60f727654 reached main. The shared journal was reconciled before
qualifying the new base.

### 2026-12-23 · Initialization in reused stack space

**Decision.** Track the latest write to each aligned caller word in
the proof, starting with no writes. A previous call can leave a
readable integer or pointer in a stack slot. Memory containing a
value gives no evidence that the current invocation initialized it.
The code does not have to clear the stack or record writes at runtime.

**Derivation.** The [Tower proof exporter](../../scaffolding/tests/proof_lean_array_origins.tower)
keeps two facts separate. `Last` says the current bytes agree with
each value the caller has written most recently. `Initialized` says
that every live binding has such a write. Both hold on entry with
arbitrary frame contents. A store supplies all bytes of its word
and leaves every other aligned word intact. A callee preserves the
caller’s words after every prefix of its protected heap actions.
A load must read a full, initialized word at the right address.
For an indirect assignment the proof first checks the saved pointer
itself. Copies between saving and using it may not replace its slot.

`ReadOrigin.acceptedReads` applies to every initializer accepted by
the projected checker under the frame, readback and dispatch laws.
It uses a valid idle heap with the caller region reserved, any
admissible existing loans, arbitrary callee seeds and any allocator
proposal passed through the checked provider. Null and rejected
proposals take the allocation failure path. `ReadOrigin.bothWidths`
instantiates the theorem on the emitted programs. The proof covers
both reads of indices and reads used to print results.

The recorded example also requires `ReadOrigin.actualEntries`.
Agreement and the universal theorem describe runs from the same
initial machine with the same proposed allocations and seeds. Since
execution and access reconstruction are functions, the steps and
rows coincide. This transfers the initialization guarantee to the
exact recorded addresses and values. It cannot certify a substitute
trace just because the numbers printed happen to match.

**Controls.** Place 42 in the first word of the caller frame before
entry. A raw load succeeds and an access trace can report 42. The
checker rejects a read of that unbound slot and a write through an
address that was never saved. Declaring a word with 7 and reading
it back succeeds. The proof excludes a first load in the absence
of any writes, on arbitrary initial bytes. The controls run at 32
and 64 bits.

**Scope.** This extends the optional proof export. It covers caller
loads of whole words in a sequential fragment, including arguments,
copies and temporary pointers. The theorem still relies on typed
translation, the projection, primitive semantics and sound kernels.
Identifying recorded data with actual Foundation execution also
relies on the observer. There is no result here for arbitrary callee
stack accesses, escaping references, concurrency or every program
accepted by the build profile. The compiler and backends are unchanged.

**Reproduction.** The [caller tests](#2026-12-23--checking-the-caller-of-an-owned-array-function)
ran on 8fccec0d2 with this change and Lean 4.37.0. A single build
worker took 192.05 s. The four registered tests passed in 270.65 s
under concurrent load. The native transfer took 12.18 s and the
Lean transfer took 230.07 s. These are elapsed verification times.
The source export has SHA-256
`8b1a1b93ec45a2830550f9b9f714bff650b5f60fbd4c7ab605653c802d792cb9`.
Lean reported no axioms for all 445 required names. Lean’s default
kernel and Tower with one and four workers accepted the export and
both the reloaded Foundation and direct assignment variants. Tower
checked 4,792 declarations in each.

A single-call initializer without `score` exercised the general case.
It has 413 required theorems including 14 new ones. It contains no
score trace or score-specific controls. An early local replay copied
unqualified names from the text of `#print axioms`. The exporter
reported missing constants and still emitted partial output. The
default kernel accepted those partial records. Tower rejected them
when asked for the entire list. Discarded those records and regenerated
the export using the full names in the axiom report. Checked that
the exporter wrote no diagnostics, compared the list with the 399
previous names and 14 additions, and required every one at replay.
All 413 had no axiom dependencies. Both kernels accepted the complete
export. Tower checked 4,613 declarations at each worker count.

Replaced each of the 18 new proofs in the registered export with
sort zero, expression 475, one at a time. Both worker counts
required the same 445 names. All 36 runs rejected the altered term
at its own declaration with a type mismatch.

**Qualification of the preceding change.** On 60f727654 the first
run reached 297 asset matches but timed out in final browser checks
at 900 s. The complete retry with verified build inputs on the same
tree `79a4f886534d31b0b1d0542d864002c79a413923` passed in 796.345 s.
Core took 325 s, including 128 native passes and both sanitizer lanes.
Bootstrap, platform packages and all 297 asset comparisons passed.
Node had 556 passes and two skips. Playwright had 227 passes and
one skip. Verified both packaged examples and site SHA-256
`eade33b543f592b884cef595f5cef608967d4438803e8b942440c3314c1b7fb4`.
Pushed 8fccec0d2. Jenkins queued that exact revision as item 4535.

**Next check.** Separate the observed-run proof from the score
example’s expected answers and negative controls. A different safe
caller should be able to request an observed trace proof without
reproducing the example’s order, values or number of calls.

### 2026-12-23 · Proving one array program from its own guard

**Decision.** A caller should be able to request a proof by naming
one program. The [price example](../../scaffolding/examples/proofs/stronghold_access/prices.tower)
takes the destination first, copies the last price to the first shelf,
then tries to read one past the end of a fresh array. The guard stops
that second copy. The successful allocations give 32 and 16. Either
allocation can fail and give zero. There are no proof terms, lifetime
parameters or permission declarations in this program.

**Reproduction.** With the proof build and Lean 4.37.0 on the path,
run the following from the repository root. The command also accepts
the emitted Foundation file. Discard the output if export fails.

```sh
build/proofs/tower-proof-check scaffolding --record-array-entry \
  scaffolding/examples/proofs/stronghold_access/prices.tower > Prices.lean &&
  lean Prices.lean
ctest --test-dir build/proofs --no-tests=error --output-on-failure \
  -R '^tower-proof-(lean-)?(guarded-transfer|array-entry|heap|offset-heap|inferred-heap)$'
```

**What the proof uses.** The [exporter](../../scaffolding/tests/proof_check.tower)
reads the entry source once and checks both typed programs under
Stronghold. For this mode it keeps each frontend alive until it has
projected the imported guard from that very compilation. A small
[view of the declarations](../../scaffolding/tests/proof_lean_slots.tower)
gives the scalar checker an empty top-level block, the two reserved
type helpers and the original guard at index 3. It preserves the guard's
declaration identity. The array and initializer proofs use the actual
body and top-level block. This avoids opening a separate file to
justify the guard or requiring an unrelated heap example. Keep the
source tree stable during export. Each target still resolves imports
separately.

The general results cover the function for arbitrary typed indices,
and these caller instructions for every allocator proposal, prior
stack contents and admissible loans on a valid idle heap with the
reserved stack space. The current invocation supplies the last write
for every projected caller read, including temporary pointers.
`Concrete.Agrees` also compares the observed heap history, final heap,
printed values and caller accesses with the execution on one byte map.
`ReadOrigin.actualEntries` connects those observed caller reads to
their writes on both widths. The observed run has the Foundation
evaluator's 12,000-step budget. Its allocation choices are specific
to this run. The general theorem does not use those choices.

**Scope and trust.** The exporter accepts one supported guarded
array function with one imported guard and a straight-line caller.
It checks the profile before extraction. It does not extend the
profile or change either backend. The proof still relies on typed
translation, projection, primitive semantics and the checking kernels.
Interpreting observations as a record of the actual run additionally
trusts the observer. The Playground packages both editable files.
Running the example or compiling with the profile alone does not
invoke proof replay. This leaves arbitrary borrows across function
returns, growth, nested storage and concurrent access open.

**Controls.** On 577b176da with the change, the Graph and Fast
interpreters agreed on 32 and 16 in 16 runs over source and emitted
Foundation, ordinary Tower and Stronghold, x86-64 and wasm32. The
source also exported identically with no examples in the resource
directory. The emitted Foundation and three other callers, including
a caller with no calls, passed independent replay. The new test
requires 410 named results with no axiom dependencies. The existing
score test keeps all 445 names, all expected answers and its altered
records. It alone requests those particular controls.

An altered observation sent a read to a different word holding the
same value 42. Lean initially tried to display the entire failed
decision. Stopped that trial after 272 s at over 20 GiB peak RSS and
counted no rejection. Giving the two kernel decisions per target
separate failure messages let the same edit report both caller
mismatches in 73.98 s at 2,236,836 KiB peak RSS. The successful score
export retained byte-identical checked terms. These were diagnostic
trials under load.

On 94db0b469 the nine negative cases rejected a weaker imported
bound, reversed distinctness test, wrong source argument, duplicate
element initialization, missing release, over-wide literal, missing
local initializer, repeated temporary write and out-of-range read.
Each exited 1 with a diagnostic and empty proof output. Ten positive
exports matched the previous parser run byte for byte, including
direct and temporary writes and the two earlier proof modes.

The eight registered tests above passed in 286.80 s under load on
94db0b469 with this change. The price export took 1.94 s and its
proof test took 85.35 s. The default Lean kernel and Tower with one
and four workers accepted both proof exports. They contained 4,571
and 4,792 declarations for prices and scores respectively. Lean
reported no axiom dependencies for all 410 and 445 required names.
Both exports matched their earlier checked terms byte for byte.
The price source proof has SHA-256
`5994780f49c76a7b58101c79868afa9f9ff8f191b8c346bbe29c65c8d67f4e95`.
The exported records have SHA-256
`0e8477f3dd114a3d3aad3d598bfcc3fd7b085eeb2573024904ff553242630e53`.

**Previous qualification.** On 8fccec0d2 the first run hit the
900 s limit after 297 asset comparisons. Reusing verified build
inputs for the same tree `99e266795d050e6a9211ba33a1746988fee5665c`
passed the complete local recipe in 784.076 s. Core took 325 s
including 128 native tests and ASan and TSan. Bootstrap took 435 s.
There were 556 Node passes and two skips, 227 browser passes and
one skip. Verified both packaged examples and archive SHA-256
`3054da7d4a4ddcfc84f5419615dfdcbf53627e938c92289ad7c8c6da44ebdb37`.
Pushed 577b176da.

Jenkins #1000 passed on 8fccec0d2 in 1,076.918 s including executor
wait after 1,181.193 s in the pipeline queue. Jenkins #1001 passed
on 577b176da. It waited 42.401 s for the pipeline, then between
521 and 551 s for Linux. The executor took at most 1,051 s through
archiving. Both runs passed all 128 native cases, sanitizer lanes,
bootstrap, packages and 297 local asset checks, with the same Node
and browser counts as above. Both listed the two site artifacts.
Two download attempts per build returned HTTP 404 from the Jenkins
gateway. The public receipt still named d9eec2ad2 at 19:00 UTC.
Publication and remote archive contents remain unverified.

**Next check.** Let the same guarded copy operate on storage borrowed
from its caller. Prove that returning from the copy ends the exclusive
access and restores the caller's permission to use and release that
array. A second read or write through an overlapping live loan must
still require the appropriate permission.

### 2026-12-23 · Returning exclusive access after every guarded array copy

**Question.** An owner allocates and initializes an array. It lends
access to a succession of guarded copies. Can it still read a price
and release the storage afterwards? Can a reference to a different
element stay usable? Both answers should follow from the instructions
and the guard. A caller should never have to write a lifetime or a
permission schedule for this example.

**Decision.** Use two complementary rules in
[the array proof](../../scaffolding/tests/proof_lean_array_reborrow.tower).
They run during proof checking and add no permission state to a Tower
executable. They apply to the current sequential word-array fragment.

* `Reborrow.both` starts with an initialized, live array in a valid
  idle heap. Older admissible loans can cover parts of this or other
  allocations. For every finite list of representable index pairs,
  the guard determines which copies run. For each taken copy the
  source must allow another reader and the destination must allow a
  writer. A skipped copy needs neither element. Under those premises
  this test succeeds exactly when the generated permission schedule
  succeeds. On success every earlier loan retains each byte, the
  result of reading its range and its admissibility. The continuation
  sees the same loans and the actual resulting heap.
* `ReturnedLoan.targets` uses the connected instruction projection,
  the two compiled guards, the owner's allocation and all of its
  stores. It constructs a second permission schedule for the same
  execution. After initialization the owner takes an exclusive right
  over the array. It gives it up while a guarded copy runs and
  regains it on return, even on a skipped copy. The equality holds
  for every continuation, including rejected ones. A direct access
  through a competing alias overlapping any byte or an early release
  fails while that right remains live. The owner ends the right
  before its final direct read and free. The original proof still
  checks the returned value, the frame of other objects and permanent
  retirement of the identity. Allocation failure returns zero without
  acquiring a right or touching array memory.

These are different calling conventions in the model. The second
one requires exclusive access to the whole array. The first can
admit a read of the source while another reader remains active.
Neither permits a write in a range still held by a reader.

**Scope.** This checks the memory actions of existing guarded copies
inside a scoped owner. The projection and its typed translation,
primitive semantics and kernels remain trusted. Comparing a concrete
history also trusts the recording observer. The compiler profile
still rejects a separate private helper receiving an array pointer.
A trial in ordinary Tower projected its three bindings and proved
the conditional call rule assuming the owner was live and initialized.
Changing the source slot failed even with equal actual arguments.
That trial did not check the complete owner. General admission,
escaping references, reallocation and concurrency remain open.

**Reproduction.** With a Lean 4.37.0 proof build, run

```sh
ctest --test-dir build/proofs --no-tests=error -V \
  -R '^tower-proof-(lean-)?(guarded-transfer|array-entry)$'
```

On top of 6eab95234 these four tests passed in 230.71 s under load.
The two native exports took 6.56 and 1.76 s. The proof tests took
135.54 and 86.84 s. Lean reported no axiom dependencies for the
468 required score results and 433 price results. The default
Lean kernel and Tower with one and four workers accepted the
4,838 and 4,617 declarations respectively. In the price export,
replace the value of each new theorem record individually with
expression 475, the sort at level zero. Require all 433 names on
each run. Both worker counts rejected each of the 23 substitutions
at the changed declaration. The export SHA-256 was
`6565c087a83f8de3bf138c6f6849a2afca6f77b7632a5cf16dfea898ad9a764d`.

The controls include a shared source, an exclusive reference to
an untouched element, a read straddling two words by one byte,
a conflict on the second copy, a skipped copy, reuse of the same
address with a new identity, an omitted suspension, direct reads
and writes before permission was returned, a double return and
a premature free. A second copy reads the first copy's result.

**Cost.** With the local build and proof jobs stopped, compared the
same inputs using Clang 19 RelWithDebInfo proof builds. One warmup
per case, then four runs rotating the order. The median time for
`--record-array-entry` on prices went from 1.550 to 1.540 s, with
peak resident set medians of 85,648 and 85,874 KiB. The score export
went from 6.015 to 5.945 s and 75,660 to 76,650 KiB. Every output
matched its corresponding checked source byte for byte. These
small differences do not establish a speedup. These measurements
cover export only. No runtime compiler or program code changed.

**Previous qualification.** On 94db0b469 the first run timed out
after 900.80 s during deployment verification. It produced no
commit or receipt. The slow shader, desktop and mobile editor cases
exercise distinct failures. Kept all cases. With verified inputs,
the full recipe passed on unchanged tree
`f4ebc62fb2cfa33f73309a84d4e7481226b86da8` in 782.851 s. Core
including 129 native passes, ASan and TSan finished in 326 s.
Bootstrap took 441 s. Node reported 556 passes and two skips.
Playwright reported 227 passes and one skip in 607 s. All 297
assets matched. Checked six packaged files and archive SHA-256
`9f91325265f506f77088ec8d78f8793b1a7c9af78d5a80e408afcd7dd97f81d4`
before pushing 6eab95234.

Separately, on 577b176da the complete optional 57-test proof suite
passed in 4,114.44 s under concurrent load. Arena accepted 140 good
records and rejected 98 bad ones. Mathlib replay checked 739,167
declarations. The earlier score source, records and two reports
matched the focused run byte for byte.

**Next check.** Tie the helper's actual pointer parameter, scalar
arguments and temporary slots to execution of its projected body.
The pointer may occupy a parameter slot. No temporary may overwrite
it. Check call and return before admitting any new source form.

### 2026-12-23 · Lending a live array to one private helper

**Question.** Can an ordinary function take a pointer to another
function's array without an annotation? Who ensures that there is
an array, that it is initialized, and that its memory is still live
when the call returns?

**Decision.** Check one complete borrowing operation at its use.
[The shelf program](../../scaffolding/examples/proofs/stronghold_access/lent.tower)
takes the destination first. It allocates and initializes three
prices, passes the array and the two indices to a private function
in source-first order, reads a price after return and releases the
original array with `defer free`. The helper can read and write
exactly the elements protected by the imported guard. It cannot
retain, free or reallocate the array, call arbitrary code or expose
a pointer parameter to outside callers. No runtime loan table or
proof argument is added. The Playground package includes both files
as **Stronghold lend an array**. The Playground runs the program.
The proof build provides a separate replay.

[The profile](../../scaffolding/stronghold/profile.tower) validates
the public owner and the private callee's signature, frame and
argument types. [The array walk](../../scaffolding/stronghold/array_owner.tower)
reaches the call after checking the non-null branch and each
initialization. It resolves the helper in the function table, checks
every operand and executable edge in the guarded body and translates
its two index parameters back to the owner's bindings. A different
read fails even if the only observed invocation supplies two equal
values. No general exemption for functions taking pointers is needed.
The closed layout has two integer constructors, the guard, one private
helper and the public owner. The owner makes exactly one such call
in its success branch. The existing inline cases retain their checks.

**Proof.** [Lent](../../scaffolding/tests/proof_lean_array_private.tower)
checks two instruction lists independently of the inferred copy
request. A frame has three parameters followed by nine distinct
temporary identities. The admitted projection records the identities
of the caller's three copies and the direct target. The common
guarded-copy proof uses either a local base slot or a parameter
and checks that no temporary can overwrite the base or the indices.

* `Lent.checked` establishes the exact effects of executing the
  helper for every set of typed arguments and every initial value
  of its temporaries, given a live, initialized array of the declared
  size. On the false branch both the memory and action list are
  unchanged. On the true branch the guard licenses the access.
  The returned exclusive permission works for arbitrary subsequent
  operations in the permission model.
* `Lent.connected` supplies those assumptions from the owner's
  allocation, test and stores. `Lent.callerAndBorrow` applies it to
  the projected functions at both widths. A failed allocation returns
  zero with no heap effects. A successful proposal must satisfy
  the allocator event and layout contracts. The caller can read the
  result, release the original identity and preserve other live
  allocations. The proof quantifies over typed arguments and initial
  temporary contents in both frames.
* `Lent.safeCall` connects both function forms to the initializer
  checker. It dispatches by the actual owner's table index. The
  combined export checks the guard, helper, owner, top-level calls
  and observed effects from the same typed compilation for each
  target. Program inputs must remain fixed across the two
  compilations. The checks on the observed execution additionally
  assume the event observer and its finite recording budget.

**Trust and limits.** This proves properties of the sequential
projected Foundation fragment under the existing memory, primitive,
typed translation, projection and kernel assumptions. It does not
prove the projector correct for arbitrary Foundation, prove the
backends correct or cover every admitted program. The caller
suspends exclusive access across one copy. There is no general rule
yet for multiple helper invocations, retaining views, returning
borrowed pointers, nested containers or parallel mutation. The
general profile does not run the optional proof replay.

**Reproduce.** With the pinned Lean toolchain on PATH, configure
the existing Linux x64 proof build with `TOWER_PARSER_ONLY=ON`,
`TOWER_LEAN_KERNEL=ON`, `TOWER_COMPILER_JOBS=1` and
`-DTOWER_LEAN_EXECUTABLE="$(command -v lean)"`. Without the last
setting the initial scratch build registered only three ordinary
tests. Require six in the focused run. For the native build use
LLVM 19, Release, the repository bootstrap and
`-DCMAKE_PROJECT_scaffolding_INCLUDE="$PWD/cmake/TowerBackend.cmake"`.
Omitting that include initially left `backend_static_bytes`
unresolved. Enable `TOWER_NATIVE` and `TOWER_DRIVER_TESTS`.

```sh
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -V -R '^tower-proof-(lean-)?(guarded-transfer|array-entry|array-copy)$'
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --no-tests=error -V -R '^tower-driver-stronghold(-units)?$'
build/proofs/tower-proof-check --mutations scaffolding --record-array-entry \
  scaffolding/examples/proofs/stronghold_access/lent.tower > Lent.lean &&
  lean Lent.lean
```

**Evidence.** With the fixed working tree based on c14ce21fc the
focused run required 482 names for the score program, 447 for the
direct price program and 438 for the private copy. The original
direct-call specializations remain required for their programs.
The private program instead requires the checks on its own two
instruction lists. The default Lean kernel and Tower at one and
four workers checked 4,913, 4,692 and 4,679 declarations
respectively. None of the required results has an axiom dependency.
Changing the expression of each of the 16 added private-export
proofs individually to the sort at level zero caused a declaration
type mismatch at the changed line with each worker count, 32
rejections. An earlier proof build needed an explicit namespace
for the owner's body in the initializer read check.

The ordinary proof test checks ten changes per width before restoring
the program. They cover the guard bound, the two index bindings,
foreign pointer, call target, public and external helper, overlapping
frame slot, release alias and extra branch. The restored input has
to pass. Separate compiler and export comparisons rejected 16
altered Foundation inputs, including missing initialization, early
or repeated release, a null array, unguarded read and changed
argument order without changing the copies that supplied them.
A consistent reversal, two equal indices and an edited price still
passed both kernels. Reloading the original Foundation exchanges two
slot numbers. The changes propagate to every use, and replay succeeds.

**Tested behavior.** Graph and Fast on x86-64 and wasm32, plus
native Linux x86-64, ordinary and Stronghold, agreed on all 50
runs of those five valid inputs. Source and reloaded Foundation
printed 32 then 16. Equal indices and reversal gave 16 twice.
Editing the last price gave 33 then 16. The program section
containing `tower_main`, `can_transfer` and `first_price` matched
byte for byte under both profiles for each case, 255 bytes for
the equal case and 300 otherwise. The first attempt to dump
`.text` compared the startup stub. The file has three sections
with that name and Stronghold symbols change link addresses.
Locate the program section using `llvm-readelf -WS` and
`llvm-nm -n`, check all three functions with `llvm-objdump -d`,
then compare its bytes. Optimized LLVM matched after removing
the export prefix and aligning predecessor comments. This is
evidence about these builds, with no general backend theorem.

**Measurements.** The final six focused checks took 327.12 s.
The three generated Lean modules, declaration streams and both
checker reports matched the first successful integrated run byte
for byte. The native profile and unit suites passed in 185.87 s
and 78.58 s during development, under concurrent load. The
qualification recipe reruns both on the integrated tree.

With other local jobs stopped on a Xeon E5-2697A v4, measured
Release LLVM 19 x86-64 Linux Foundation emission with one warmup,
four alternating samples per case and one or four jobs. Used
`/usr/bin/time -f '%e %U %S %M %x'` and checked every output.
The unchanged direct price program took 0.795 to 0.815 s at one
worker before and after the change, 0.900 s for both at four.
The forwarding example took 0.780 to 0.775 s and 0.870 to 0.880 s.
For the new helper on the same compiler, ordinary and Stronghold
medians at one worker were 0.790 and 0.805 s, user CPU 0.755 s
each, peak RSS 103,662 and 103,372 KiB. At four workers they were
0.900 and 0.925 s, user CPU 0.915 and 0.935 s, peak RSS 106,896
and 108,774 KiB. All 60 outputs matched their fixed inputs'
references. Each small example runs faster with one compiler
worker. These timings include startup and imports. They establish
neither parallel scaling nor a general overhead bound.

**Prior qualification and blockers.** Jenkins #1003 for 6eab95234
succeeded in 1,098.451 s including the Linux queue, with 0.002 s
in the pipeline queue and an observed 60–106 s in the executor
queue. The native, sanitizer, bootstrap, Node and browser checks
passed. Jenkins listed both site artifacts. The gateway returned
404 twice for downloads and the public receipt still named
d9eec2ad2. Publication remains unverified.

The separate permission change timed out during deployment checks
on the first attempts at 6eab95234, c14ce21fc and 551f8a333.
The slowest browser tests covered distinct shader, desktop comment
and mobile edit behavior. Retained all cases. With recipe-verified
inputs the complete recipe passed on c14ce21fc and 551f8a333 in
12m 57.93s and 13m 08.12s invocations respectively. Both times
the hook refused the commit because main had advanced. Kept both
journals, verified the re-applied change and grouped the restoration
proof with its first direct private borrower. The combined tree
requires a fresh complete qualification. The isolated proof results
above do not stand in for that check.

**Next check.** Generalize the direct-call proof to repeated
borrows with different arguments. The caller must regain exclusive
access at each return, reuse the correct updated values and release
the allocation exactly once. Keep rejected escapes and alternate
calling paths covered while expanding admission.

### 2026-12-23 · Lending an array again after a private call

**Question.** Can a caller use the result of its first loan in a
second call to the same helper? The [shelf example](../../scaffolding/examples/proofs/stronghold_access/relay.tower)
copies from the first index to the middle, then from the middle to
the last. It reads shelf 2 after both calls. At ab047ab8a ordinary
Tower printed 16, 24, 32 and 32. Stronghold rejected line 19 with
the one-call restriction. All four calls use the same helper body
and need no source annotations.

**Decision.** Reuse a checked private definition for the duration
of one owner walk. Bind every call separately. The [array checker](../../scaffolding/stronghold/array_owner.tower)
requires the same declaration identity at every direct target. Each
call takes a copy of the original owner and two arguments from the
enclosing function's parameters. Its three operand slots are fresh
and disjoint from earlier calls. Only the proof export keeps a list
of argument pairs. There is no new runtime bookkeeping.

Moved the [ordinary call argument checks](../../scaffolding/stronghold/call_arguments.tower)
into one shared module so the specialized walk can invoke them at
each site. Initially declaring the existing private function as
external left an undefined symbol when linking the proof exporter.
The module retains its type and expression checks, and the profile
still checks the helper's signature and frame. The first diagnostic
for an early or duplicate release blamed the guard. The failure
path now points to the premature release and suggests keeping one
`defer free(array)` after the null check. Releasing through an
old temporary points to the final release instead.

**Proved.** [The generated semantics and proof](../../scaffolding/tests/proof_lean_array_private.tower)
retain caller operands in their original order separately from the
guard and memory requests. The proof checks the complete instruction
rows, including the direct target, fresh argument slots and each
index. `Lent.agreed` checks the substitution into the same helper
body at each call. `Lent.repeated` proves by induction over a finite
list of argument pairs that executing the projected calls from an
initialized live array yields the same memory and ordered accesses
as the requested transfers. The next call receives the actual
returned heap. The proof allows arbitrary initial temporary values
independently for every invocation. Previously live parameters
and the owner slot survive.

`Lent.connected` uses that result from allocation to the final
read and single release. The existing permission proof suspends and
restores the owner's access around each call including skipped
copies. The allocation failure path performs no heap accesses.
`Lent.callerAndBorrow` checks the projected programs on both
layouts. The initializer checks connect them to the observed
top-level calls. These results concern the sequential Foundation
model with the existing assumptions about projection, translation,
primitive contracts and the checking kernels. The concrete trace
also depends on the observer and its budget. The helper may perform
one guarded transfer and cannot return, retain or release a pointer.
Multiple distinct helpers, mixing inline copies with calls, loops
in the caller and passing a borrowed view onward remain open. This
does not establish safety of every profile acceptance or correctness
of the backends.

**Development evidence.** The first induction attempt let Lean
choose the original binding instead of the current pair. A second
attempt could not rewrite the recursive invocation with its inferred
memory. Specifying the current substitution and the previous return
heap resolved both failures. Neither failed run counted as evidence.

Both 32-bit and 64-bit checks rejected ten alterations of the original
call or callee and five alterations specific to the later call. The
five replace its target, reuse each of the three earlier temporaries
in turn or derive its array pointer from the prior loan. The restored
program had to pass again and emitted identical proof text with and
without mutations. The two-call proof had 439 axiom audits and
4,693 declarations in its export. Lean's kernel and the Tower checker
at one and four workers accepted it. Replacing the bodies of
`called`, `agreed`, `repeated`, `connected`, `safeCall` and
`callerAndBorrow` separately with the sort at level zero produced
twelve declaration type mismatches. Keeping the proofs and changing
the second destination from parameter 2 to 1 or dropping the second
pair produced four argument type mismatches in the first supporting
proof of `callerAndBorrow`. This occurred before the enclosing
theorem, at line 1,189,691 of the captured export.

**Tested behavior.** The final compiler and proof exporter agreed on
12 raw Foundation changes. Both rejected nine before output. These
reused each prior operand, borrowed from a prior alias, copied a stale
index, released through an earlier slot, freed twice, freed before
the second call or omitted initialization. Both accepted a different
source for the second call, equal second indices and an additional
third call. The [driver test](../../scaffolding/tests/driver_stronghold.tower)
uses unequal prices so reading the old middle value would print 48
instead of the required 42. It also checks that a release between
calls is diagnosed at the offending operation.

Graph and Fast on x86-64 and wasm32 and x86-64 Linux native builds
agreed on all 50 executions across ordinary Tower and Stronghold.
Source and reloaded Foundation printed 16, 24, 32 and 32. Changing
the second source to the first index gave 16, 32, 32 and 16. With
equal second indices all four results were 32. A third transfer
from first to last gave 16, 24, 32 and 16. Optimized LLVM matched
after removing the export prefix and aligning predecessor comments.
The program sections starting at `tower_main` matched byte for byte
across profiles at 468 bytes for source, reload and the changed
source index, 445 for equal indices and 493 for three calls.

**Reproduce.** Use the LLVM 19 native and Lean 4.37 proof builds
described in the preceding entry. The [editable example](../../scaffolding/examples/proofs/README.md#copy-between-shelves)
includes the four guard outcomes and the third-call edit.

```sh
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -V -R '^tower-proof-(lean-)?(guarded-transfer|array-entry|array-copy|array-relay)$'
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --no-tests=error -V -R '^tower-driver-stronghold(-units)?$'
build/proofs/tower-proof-check --mutations scaffolding --record-array-entry \
  scaffolding/examples/proofs/stronghold_access/relay.tower > Relay.lean &&
  lean Relay.lean
```

**Local evidence.** All eight focused tests passed in 422.40 s.
The new pair took 1.84 s for the native export and 89.00 s for
Lean, axiom checks and Tower replay. All four generated sources,
four exports and eight one- and four-worker reports were unchanged
from the 416.68 s run before the diagnostic fix. Both driver tests
passed in 191.05 s. Replaying the three valid edits also checked the
changed results. In particular the extra call changes the last
answer from 32 to 16.

With LLVM 19 Release compilers on an otherwise idle Xeon E5-2697A v4,
time each example with `--target x86_64-pc-linux-gnu --jobs N
--emit foundation -o answer.foundation`. Use one warm-up and four
measured runs per configuration, alternate order and compare all
60 outputs to the reference for their own input. Under Stronghold
the median wall seconds for one and four workers respectively
changed from 0.775/0.885 at ab047ab8a to 0.800/0.890 for `prices`,
and from 0.785/0.900 to 0.795/0.900 for `lent`. On the new compiler,
`relay` measured 0.780/0.865 in ordinary Tower and 0.785/0.885
under Stronghold. Median peak RSS for the latter pair was
104240/107744 KiB and 104550/107510 KiB respectively. Every
comparison matched byte for byte. These small samples measure
compiler invocations, including startup. They cannot establish a
general overhead bound.

**Qualification of the preceding change.** The first full hook
for ab047ab8a timed out at deployment verification. On the same
tree (`353e3648260469b73445809abf4bad61b5514bde`) with verified
build inputs the complete hook passed in 789.446 s. This included
130 native language cases, sanitizers, bootstrap comparison, 227
browser passes with one skip, packaging and all 297 deployment
asset checks. Jenkins selected ab047ab8a in build 1008.
The [Jenkins run](https://kinmenkill.com/agents/jenkins/job/tower/1008/)
passed in 1,030.294 s including the Linux executor wait. Pipeline
queue time was 1 ms. The executor request was queued at 21:33:12
UTC. Its placeholder timestamp precedes queue entry, so the first
timed stage at 21:33:40 after 8 s of fetch and 2 s of checkout
bounds the wait conservatively at 20 s. All 130 language tests
passed. Core took 378 s, bootstrap 530 s, platform handoffs
753 s, Playwright 783 s with 227 passes and one skip. Deployment
verification matched 297 assets. Jenkins listed both site artifacts.
The gateway returned HTTP 404 for the site and checksum twice
and the public receipt named d9eec2ad2. Publication remains
unverified.

The first local run for the new example on tree
`213846051c1ed5443007434d4e0172a1b15d0d90` reached the 900 s limit
during deployment verification after 297 asset matches. The 131
native language tests, both sanitizers and 227 browser cases
passed, with one browser skip. No receipt was produced. The slowest
browser checks exercise fresh shader objects and separate compiler
edit paths. Keep both and reuse verified compiler inputs. The next
run must include dd163f320, which advanced main during the build.

### 2026-12-23 · Writing to an array after a helper returns

**Question.** Can a caller copy one element, lend its array, then
update the array again without spelling out a lifetime? In
[restock.tower](../../scaffolding/examples/proofs/stronghold_access/restock.tower)
the caller writes the middle shelf, the helper reads it and writes
the last shelf, then the caller reads the last shelf and writes the
first one. All three operations need the current array contents.
The previous build accepted a series of direct calls and another
form for inline operations. It rejected this program at the call
on line 22 because a copy had preceded it.

**Design.** Keep one rule for the lifetime of this allocation. The
[owner walk](../../scaffolding/stronghold/array_owner.tower) checks
all the initializers before any copy. For each next operation,
consume four top-level statements. A private call needs three
fresh temporaries for the pointer and its two arguments. An inline
copy uses nine temporaries including the nested guarded block.
Each operation must get its array from the original live owner.
A temporary from an earlier copy is invalid here even if it
contains the same address. Check the guard, length, source,
destination and the indexed operations together. Keep one final
read and one release on the non-null path. The generated program
uses its existing guards. There is no new runtime permission table.

**Proof.** The [Tower exporter](../../scaffolding/tests/proof_lean_array_private.tower)
projects the instructions, slot layout and a list of proposed
bindings. The evaluator reads the third declaration's opcode at
offset six to choose between a direct call and an inline copy.
It does not use the proposed choice to make that decision. The
checker reconstructs both operations, including the exact operands
and the slots consumed. When a copy precedes the first call the
helper must use the first real call's arguments. The first prototype
picked the first pair even when it belonged to an inline operation.
The check now requires the first call in the list to agree with
the helper's argument evidence.

`OwnerInput.Runtime.Lent.performed` proves that one accepted
operation consumes its own instructions, leaves the remaining
instructions intact, preserves the live caller and has the specified
guarded effect. `Lent.repeated` applies that result by induction
on any finite sequence admitted by this rule. Every next operation
gets the previous heap, including the bytes written and the ordered
effects. A helper starts with arbitrary temporary contents.
`Lent.connected` composes that proof with allocation, initialization,
reading the result and release. `Lent.callerAndBorrow` checks the
two layouts for this export. The helper is still a single private
function performing one guarded transfer. Loops, arbitrary callees,
escaped views and concurrency need further reasoning. The proofs
use the sequential Foundation projection, memory and primitive
contracts and checking kernels. The concrete initializer also
uses the observer and its recording budget.

**Checks.** A fresh build of the previous candidate on fa0cbe283
emitted ordinary Foundation and rejected the new source under
Stronghold. Applied the mixed rule to a separate copy of that tree.
In the proof build, all ten focused tests passed in 774.27 s
while sharing the machine with qualification. The new pair took
1.94 s and 106.27 s. Lean reported no axiom dependencies for 440
named declarations and Tower checked 4,711 declarations with one
and four workers. The Lean source matched the prototype after
extending the rejection checks. All 1,297,250 export records
matched after normalizing only 586 generated name components from
`recorded_restock` to `Restock`. Both worker counts checked the
original records without normalization. Both rejected all seven
proof replacements. The earlier two-worker-count experiment also
rejected changes to the first call argument, either operation form
and the final destination. Each failed at the proof using the
altered evidence. The expected diagnostic was corrected from a
declaration mismatch to an argument mismatch after inspecting the
first rejection.

The proof test changes the pointer source at every switch between
the two forms. It restores each operand before the next change
and requires the restored program to pass. The profile and the
exporter agreed on 15 raw Foundation edits. Both rejected the 11
changes using earlier temporaries, changing a loaded or stored
index without its guard, changing the guard or length, omitting
initialization or releasing storage too early or through the wrong
slot. Neither emitted an output for those edits. Both accepted
the remaining four. Source, reload and those four edits produced
the following results when storage was available.

| Program | Values returned in order | Bytes starting at `tower_main` |
| --- | --- | ---: |
| Source or reload | 16, 32, 16, 16 | 501 |
| Final copy reads the middle shelf with a matching guard | 16, 16, 16, 16 | 501 |
| Helper gets equal indices | 32, 32, 16, 16 | 476 |
| Read shelf 2 at the end | 16, 32, 32, 24 | 502 |
| Another helper call after the last inline copy | 16, 32, 16, 16 | 530 |

All 60 executions matched across ordinary Tower and Stronghold,
using Graph and Fast on wasm32 and x86-64 and native Linux x86-64.
The program sections matched byte for byte between profiles.
Optimized LLVM matched after removing the export prefix and
aligning predecessor comments. The last edit adds instructions
without changing these four answers. Checking the operation order
independently of the observed answers matters.

**Reproduce.** In the LLVM 19 and Lean 4.37 builds above run

```sh
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -V -R '^tower-proof-(lean-)?(guarded-transfer|array-entry|array-copy|array-relay|array-restock)$'
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --no-tests=error -V -R '^tower-driver-stronghold(-units)?$'
build/proofs/tower-proof-check --mutations scaffolding --record-array-entry \
  scaffolding/examples/proofs/stronghold_access/restock.tower > Restock.lean &&
  lean Restock.lean
```

**Qualification history.** The two Stronghold driver suites passed
in 164.24 s and 105.73 s. The preceding relay build had one native
temporal timing failure on revision fa0cbe283. The wide edit in
`serial_trap` took 1,420,711 ns against 715,766 ns allowed. The
later b50bd19e7 build passed that test. Thirty isolated native runs
of that build gave a median of 166,813 ns for the same edit and a
maximum of 197,516 ns. The earlier outlier remains unexplained.
The full b50bd19e7 build timed out during deployment verification
after 297 asset matches. A second run finished core in 328 s but
main advanced to c619402e2 during browser tests. Stopped that
superseded run and combined the two access changes for a fresh
full qualification. No earlier run qualifies this combined tree.

### 2026-12-24 · Keeping an array element through the final read

**Decision.** Infer the ordinary permission from the typed use and
prove the reusable rule that licenses it. This keeps the programmer's
source free of lifetime and proof annotations. A general-purpose
borrow checker is one design for finding these permissions. Proofs
can justify stronger library contracts, such as allowing access to
other array positions while a particular element has a reader.

**Program.** In [saved_price.tower](../../scaffolding/examples/proofs/stronghold_access/saved_price.tower)
the caller saves `&prices[0]`, copies 0 to 1 and 1 to 2, then
prints `*saved`. The first copy can read the shared price. Each
write must target a different element. Changing only the saved index
to 2 produces a conflict at the second write. Making the old and
new prices equal still conflicts. An out-of-range source or equal
indices make the checked guard skip the entire copy.

On e0af72383 ordinary Tower printed 16 and the profile rejected
the saved address as a malformed guard. The
[array checker](../../scaffolding/stronghold/array_owner.tower)
now recognizes the owner alias, indexed address and saved binding
after all initialization stores. It requires the final load through
that binding and cleanup through the original owner. It checks the
guard arguments and the actual store and load operands independently
before deciding whether the store runs. This applies to the complete
top-level initializer, including a reload of emitted Foundation.

**Proof.** The [Tower proof exporter](../../scaffolding/tests/proof_lean_held_element.tower)
emits the following results for Lean and Tower's independent checker.

* `HeldElement.decideAt` proves an equality for any continuation.
  Starting with a live initialized array, the byte permission
  checker for a single loan and any finite list of guarded copies
  has the same result as checking the indices and checking the
  remaining operations after the loan. A shared reference excludes
  writes. An exclusive reference excludes both reads and writes.
  `grant` uses the live allocation identity and `indices` uses
  the positive element stride. Neither assumes that unequal names
  imply disjoint storage.
* `Saved.origin` proves that following the writes backwards from
  the final read leads to the original index. `Saved.lastRead`
  and `Saved.through` keep the shared permission active through
  the actual read. The schedule ends it before release.
* `Saved.sound` takes the checked guard laws, instruction check
  and target literal bounds. Its conclusion includes both allocation
  outcomes. A failed allocation takes the empty path. For each
  successful allocation allowed by the model, the same heap actions
  preserve the held bytes, return the original value and release
  the allocation. A release targeting its identity while the loan
  remains active fails the permission check.
* `Saved.projected` applies the rule to the two compiled layouts.
  `Saved.observed` connects their recorded heap certificates and
  printed values to the initial price. The exporter checks both
  inputs before emitting proof source and uses each program's own
  guard. The earlier direct-read command rejects a saved pointer
  and points to the new command.

**Limits.** The source rule covers one shared local pointer, one
fully initialized top-level `usize` allocation, constant indices,
guarded copies and one final load. The proof exporter needs the
guard definition even for an empty list of copies. Exclusive
element loans belong to the model. The projection from typed
Foundation, frame layout checks, primitive contracts and kernels
remain trusted. The observer and its 12,000-step limit apply to
the recorded instance. The proof relates instructions to a heap
schedule and checks the actual heap transcript. It does not prove
the projector, arbitrary pointer-slot execution, concurrent access,
code generation, or every program accepted under the profile.

**Checks.** With Lean 4.37 and LLVM 19 on a separate build of
e0af72383 plus the change, all ten existing array tests passed
with the new permission rule. For restocking, 449 named results
were axiom-free and both worker counts accepted 4,734 declarations.
The exact name audit initially caught a registration order error.
The first integrated saved-element run caught an ambiguous
`compatible` after the proof had passed in isolation. Qualified
the name with `HeldElement` and kept both checks. Both drivers
passed in 189.71 s combined. The registered saved proof and export
passed in 74.81 s, covering 336 named results without axiom
dependencies and 4,255 replayed declarations. Replacing each of
nine permission proofs and six saved-element proofs with a sort
failed independently at one and four workers.

For the example, both layouts use 26 distinct slots. The saved
pointer has slot 1 even though it is the thirteenth declaration
in the projection. An isolated negative test changed the saved
index, saved source, final alias, final load, cleanup alias, release
operand, frame size, declaration identity and a coordinated
query and address. All nine failed at each width. The coordinated
change used the complete matching instructions but pointed to a
written element. Promoted the general theorem `Saved.different`
to the registered proof. Holding the branch, program and declaration
identities fixed, any different frame size or instruction row list
invalidates a successful check.

On 20 raw Foundation edits the compiler and proof exporter both
rejected 16 and accepted four. Rejections included a stale pointer
to the same address, an out-of-range address, missing initialization,
guard and memory operand disagreements, early release and release
through the wrong alias. Each failed before producing a program or
certificate. On source, raw reload and four permitted edits, 60
runs matched the expected answers across Graph and Fast on wasm32
and x86-64, native x86-64, ordinary Tower and Stronghold.

| Program | Price on success |
| --- | ---: |
| Source or Foundation reload | 16 |
| Initialize the saved price to 43 | 43 |
| Skip an out-of-range source or a self-copy | 16 |
| Save the last price and remove both copies | 32 |

For each pair, optimized LLVM matched after normalizing the export
prefix and predecessor comment spacing. The object code had
identical 135-byte `.text` and 168-byte `.rela.text` sections.
The linked program sections differed in four bytes. Each was a
PC-relative displacement to `.bss` with a 16-byte difference in
code placement. These are code comparisons on this machine.
They do not establish runtime parity on arbitrary programs.

**Reproduce** in the Linux native and proof builds described above.

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --no-tests=error -V -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -V -R '^tower-proof-(lean-)?(guarded-transfer|array-entry|array-copy|array-relay|array-restock|saved-element)$'
program=scaffolding/examples/proofs/stronghold_access/saved_price.tower
build/native/towerc "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-saved-element "$program" > Saved.lean &&
  lean Saved.lean
```

**Updated candidate.** After reconciling main at c95b0ce90, the
saved-element export and replay passed in 75.56 s, including the
new general theorem. Lean reported no axioms for the 337 named
results. The Lean kernel accepted the exported stream and both
Tower worker counts checked 4,256 declarations. Each of the seven
saved-element proofs was individually replaced with a sort. Both
worker counts rejected every replacement. Repeating all 20 edited
program checks and all 60 executions on this build gave the same
outcomes and object code comparisons. Both driver tests passed in
182.99 s combined. The four permitted edits
also passed separate proof export, axiom checks and both kernel
replays on the preceding e0af72383 candidate.

**Previous qualification.** Tree `a254d85e410888af9f1ec6ca794e8eca85ea4bb6`
passed the complete local recipe on c619402e2 in 782.263 s and
landed as e0af72383. Verified the packaged contents of the six
array examples against all twelve source files. [Jenkins 1015](https://kinmenkill.com/agents/jenkins/job/tower/1015/)
selected that commit and succeeded in 1,026.771 s. The pipeline
queue took 2 ms. The executor request at 00:09:53.483 UTC preceded
the first stage at 00:10:21 by less than 28 s including an 8 s fetch
and a 2 s checkout. The executor placeholder predates queue entry
so the exact allocation time is unknown. All 132 native tests passed.
Core with ASan and TSan took 379 s, bootstrap comparison 528 s and
Playwright 786 s (227 passed and one skipped). Node had 556 passes
and two skips. Deployment verification matched 297 assets. Jenkins
listed both site artifacts. The gateway returned HTTP 404 for the archive
and checksum. The public receipt still identified d9eec2ad2.
Publication remains unverified.

### 2026-12-24 · Inferring each array reference's last use

**What the programmer can do.** In
[last_use.tower](../../scaffolding/examples/proofs/stronghold_access/last_use.tower)
take two references to one allocation. Read the first price, copy
the second over the first, read the second and finally overwrite it
too. On allocation success this prints 16 then 24. On failure the
body is skipped. Neither the proof nor a lifetime appears in source.

In the preceding build at db38dfe52, ordinary Tower printed both
numbers and Stronghold rejected the second binding as a malformed
copy. Only one saved address and one final read were recognized.
To see the safety boundary now, move the first print after the copy
from 1 to 0, or add another read of that price there. The checker
points at the earlier write and suggests moving it after the final
read or copying elsewhere. Even writing the same bits conflicts.
An out-of-bounds or self copy skipped by the guard writes nothing.

**Decision.** Infer permissions from uses and check a reusable rule
about memory. [The compiler](../../scaffolding/stronghold/array_owner.tower)
checks declarations against typed Foundation slots and immutable
address operands. A table keyed by the slot gives the ordinal of
the saved binding. An element table gives the first taken store
since the bindings were created. Look up the actual element at
each read, including through duplicate names. If it was written,
the store overlapped a live reader. Otherwise the read can proceed.
Unused references still need valid, initialized addresses. All
initializers have been checked before either table is allocated.
The checker charges both tables to its work budget. One forward
pass suffices after initialization. No reader count, permission
table or extra allocation is emitted into the user's program.

**Proved in the model.** The
[Tower exporter](../../scaffolding/tests/proof_lean_last_use.tower)
separates the following claims.

* `Many.decideAt` and `Many.unchanged` relate an arbitrary finite
  group of element permissions to the byte checker. The list can
  include exclusive permission in the model. Source inference here
  handles shared references.
* `LastUse.exactCheck` uses one shared claim per remaining read.
  Each read retires one claim, so another use of an alias keeps the
  same bytes protected. `forward` proves that tracking written
  indices gives the same answer as checking all future uses, for
  every finite action list. This theorem has no execution fuel
  bound. `sound` supplies the permissions through the final release
  and the original value of every saved read.
* `pointsInside` establishes bounds, alignment and initialization
  for every saved index. `acceptedProgram` requires a checked guard
  and successful reconstruction. It relates distinct slots, the
  allocation branch, initializer rows, addresses, load operands,
  copy sites, prints and the original release to the schedule.
  The null arm is empty. For every compatible successful allocation
  the theorem gives a safe segment, the permission plan, the printed
  values and permanent closure of that allocation identity.
* `projected` instantiates that theorem for the 32-bit and 64-bit
  input projections. `observed` relates each recorded sequence of
  heap operations and printed words to its own reconstruction.
  The observer still has a 12,000-step limit. The separate proof
  command needs the imported guard, even for a body with no copies.
  The old `--record-saved-element` export still requires its original
  single-read form.

**Trust and scope.** The typed Foundation projection, mapping from
the imperative tables to the mathematical scan, layout validation,
primitive contracts and checking kernels remain trusted. Proof
search and the claimed action order alone cannot justify a result.
This form handles a single top-level, fully initialized `usize`
array, constant indices, local references saved before any reads
or copies, the checked guard and cleanup through the original owner.
It does not yet cover arbitrary control flow, escaping pointers,
concurrency, or the translation to machine code. The language-wide
safety theorem and general contract inference remain open.

**Checks.** The two driver suites passed in 218.70 s. A first
scratch configuration omitted the native backend and could not
resolve `backend_static_bytes`. Reconfigured with the project's
TowerBackend include, LLVM 19 and native support. The two registered
last-use tests passed in 92.22 s. Lean 4.37.0 reported no axioms
for 363 named results. The default Lean kernel accepted the export.
Tower with one and four workers each checked 1,201,928 records and
4,353 declarations. Replacing each of the 36 new proof terms in turn
with a sort gave 72 rejections at the changed declaration.

Compiler and proof exporter agreed on 19 programs in source and raw
Foundation, five accepted and fourteen rejected per form. Six
conflicts per form include a repeated read, two names for the same
element and a store of equal bits. Separate theorems checked both
original projections and rejected fifteen alterations per width
including changed slot assignments, wrong final index, stale loads,
mismatched guard, missing cleanup and conflicting reads even with
the rows regenerated to agree. Two more proved that incorrect
answers contradict the recorded results. Both checkers accepted
those four theorems with no axioms in the Lean report.

The five accepted sources and the original raw Foundation matched
their expected output and status across 60 runs. These used both
profiles, Graph and Fast at both widths, and native Linux x86-64.
For each pair optimized LLVM matched after normalizing the exported
name prefix and spacing in comments. Object `.text` and `.rela.text`
were byte identical. The new example used 167 and 216 bytes
respectively. These comparisons cover these builds only.

**Reproduce** using the native and proof configurations above.

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --no-tests=error -V -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -V -R '^tower-proof-(lean-)?(last-use|saved-element)$'
program=scaffolding/examples/proofs/stronghold_access/last_use.tower
build/native/towerc "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-last-use "$program" > LastUse.lean &&
  lean LastUse.lean
```

**Prior qualification.** The first local run with saved references
expired at 900 s. On the next run the recursive Wasm splice test
exceeded its timing bound at revision 2, taking 891,511 ns against
879,533 ns. No tests or limits changed. With verified inputs, tree
`d5f9cee6eff26797e6109e0bf630b0eac0b89b08` on 57805d8a5 passed
the entire local recipe in 789.082 s and landed as db38dfe52.
All 133 native tests passed. Core including ASan and TSan took
340 s, bootstrap comparison 445 s, Playwright 615 s (227 passed,
one skipped) and deployment verification 60 s. The site archive
matched its SHA-256 and all fourteen sources in seven array examples.

**Edited programs.** For the five accepted sources and their five
raw Foundation versions, all ten exports passed their own audit,
Lean kernel replay and Tower replay at both worker counts. Raw
Foundation renumbers slots. Requiring a separate proof for it
checks that the new slot numbers agree with the address and load
operands. Both older proof modes rejected the new example without
emitting a partial proof.

**Next check.** Permit another borrow after a store and derive its
value from that store. The proof must still reject any read using a
binding created before the conflicting store. This requires tracking
which value a borrow observes as well as which addresses it protects.

### 2026-12-24 · Taking a fresh reference after a write

[Read a price after it changes](../../scaffolding/examples/proofs/stronghold_access/fresh_price.tower)
starts with 16 and 24. Read the first price, copy the second onto
it, take a new reference to the first, read the second through its
original reference and read the replacement twice. On success this
prints 16, 24, 24, 24. A null allocation skips the body. Replacing
just the last `print(*updated)` with `print(*first)` produces the
same output in ordinary Tower. The old reader would now span the
write. Stronghold diagnoses the assignment. Taking a new reference
never refreshes an old one.

**Decision.** Keep common lifetime inference automatic. Use a
proof about all allowed schedules to justify the inference rule.
A programmer should be able to borrow again after a write with no
annotations, runtime versions, reader counts or copied payloads.
The same design lets a library prove a fact like disjointness
of two ranges once and callers pay only for any remaining bounds
checks. General range borrowing remains open.

**Compiler.** In 544a75064 both versions failed because the rule
required a prefix of saved references. The [updated scan](../../scaffolding/stronghold/array_owner.tower)
accepts references between guarded copies and reads. A declaration
records the current write position of its element. A read resolves
the exact Foundation slot, checks the declaration identity and
compares that position to the latest taken write. Even an equal
store or a pair of writes restoring the old bits invalidates an
earlier reference. A skipped copy changes no position. A conflict
points to the latest conflicting store. Every address is checked
even if never read. Copies before the first save are still checked.

A new generic vector type exceeded the bootstrap's 512 template
specializations. The table uses the existing work buffer with
checked size, alignment and budget reservation. The table and the
per-element write positions are disposed on every exit. Space is
linear in local slots and array elements. A single forward scan
uses constant time for each saved slot or write. This is an
algorithmic bound for the scan, excluding other compiler work.
No compiler limit changed.

**Proved in the model.** The [Tower proof exporter](../../scaffolding/tests/proof_lean_binding_time.tower)
emits a general theorem and the two independently checked projections.

* `BindingTime.rowCheck` proves that strictly advancing branch
  positions give the same accept or reject decision as counting
  writes per element. `initialCopies` permits starting that table
  at the first save. `exactValues` identifies the value of each
  successful read with the value at its own binding, including
  changes made before that binding.
* `BindingTime.valid` turns a successful check into shared
  permissions. At each save the specification opens one claim for
  every future read of that slot. A read consumes one claim. Two
  aliases keep separate claims. A taken write requires every older
  reader of that element to have finished. `Fresh.continuation`
  relates these claims to the byte permission checker. `safe`
  connects them to memory operations through the final release.
  Counting future reads occurs only in the proof.
* `BindingTime.acceptedProgram` combines checked initialization,
  the actual guard, slot separation, instruction reconstruction,
  memory safety, read results and release for arbitrary valid
  allocation results. A null result takes the empty arm. After
  release the old identity remains inaccessible. `projected`
  instantiates both widths. `observed` checks each recorded trace
  and its answers. Reconstruction checks the slot of each save and
  each load, the guard arguments, the source and destination of
  each copy and the cleanup through the original owner.

**Trust and scope.** The profile checks expanded typed Foundation.
The additional export uses the same checker and a separate row
projection. The imperative implementation, projection of nodes
and frame layout, primitive contracts and checking kernels remain
trusted. The version equivalence above is proved for the modeled
scan. Translation from arbitrary compiler executions to those
inputs remains open. This is one sequential, fully initialized
top-level array of words, constant indices, local immutable
references and the checked copy guard. The additional observer
has a 12,000-step limit. This does not establish safety of other
admitted programs, concurrent access or generated machine code.
The older proof commands retain their restricted input forms.

**Checks.** On Linux x86-64 with LLVM 19 and Lean 4.37.0 the two
driver suites passed in 193.42 s. The two registered binding tests
passed in 78.04 s. Lean reported no axioms for all 393 named results
and its default kernel accepted the export. Tower checked 1,223,884
records and 4,466 declarations with one worker and four workers.
Replacing each of the 42 new terms separately with a sort produced
84 rejections at the expected declarations. An extra four theorems
checked the positive cases, 19 changes per target and two wrong
outputs. This includes a stale operand with matching regenerated
instruction rows.

On 21 programs the compiler and proof exporter agreed for both source
and emitted Foundation. Seven passed and fourteen failed per form.
The negatives include an unused out-of-bounds binding, an alias
that survives a write, an old value restored by a subsequent write,
a mismatched guard and early release. The first batch replay used
unqualified theorem names and failed. Using the complete names from
the registered axiom report, all fourteen accepted projections
passed the Lean and Tower kernels with the two Tower worker counts.

All 80 executions matched the expected output across ordinary Tower
and Stronghold, Graph and Fast at both widths and native x86-64.
The eight comparisons covered the seven sources and one emitted
Foundation program. Each pair had identical optimized LLVM after
normalizing the export prefix and comment spacing, identical
`.text` and identical `.rela.text` in objects generated by LLVM 19.
The new example had 215 bytes of text in either build. Those
comparisons test the examples only.

**Reproduce** in the native and proof builds described above.

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --no-tests=error -V -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -V -R '^tower-proof-(lean-)?(bindings|last-use|saved-element)$'
program=scaffolding/examples/proofs/stronghold_access/fresh_price.tower
build/native/towerc "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Bindings.lean &&
  lean Bindings.lean
```

**Previous qualification.** The first local recipe for the last-use
change expired at 900 s during local deployment verification. With
verified build inputs the complete recipe passed in 767.685 s for
tree `52b5a4876c63ec17707c95025f58c72c8bec3f70` on db38dfe52.
The archive matched SHA-256
`94a9faa424bb3944ad46babe3bd339e0afb428d3d3e618a3f841e895756d90aa`
and the sixteen files of eight examples matched. Commit 544a75064
passed Jenkins #1019. Queue wait was 0.002 s. Total build time of
1,030.593 s bounds executor time. All 134 native tests passed.
Core with sanitizers took 391 s, bootstrap comparison 521 s,
Playwright 790 s (227 passes and one skip) and deployment verification
47 s. Two attempts to retrieve the listed digest and site archive
through the gateway returned HTTP 404. The public receipt still
named d9eec2ad2. Public delivery remains unverified.

**Next check.** Prove that an owner can lend a single element for
a write while local references to other elements remain live.
Check the call against the callee's actual memory effects, keep
the old bindings invalid across a conflicting call, and restore
the owner's access after return.

### 2026-12-24 · Lending two array elements to a function

[Set a price](../../scaffolding/examples/proofs/stronghold_access/set_price.tower)
borrows a destination for writing and a source for reading. The
function receives ordinary pointers. The caller keeps reading the
source through an earlier reference, reads the destination through
a new one and uses that updated value as the source in a second
call. On success it prints 16, 24, 24 and 24. A failed allocation
does no work. Reading the destination through its old reference
after the first call would conflict with the store, including when
the incoming price is unchanged.

**Decision.** Infer the effect from the private function and check
permissions at every call. An unconditional call must actually run.
It needs distinct, in-bounds indices before either argument address
can be computed. Treating an invalid call as an untaken guarded
branch would give a false safety result. The first prototype required
an unused import to fix the helper's function number. The final
rule accepts the helper by itself or after the public guard. It
validates the declaration at that exact position and the binding of
each call. The example no longer imports a bounds function.

**Compiler.** The [array checker](../../scaffolding/stronghold/array_owner.tower)
checks each actual argument back to the same initialized allocation,
in destination then source order. It checks the private body's two
parameter copies, one load and one indirect store. Both parameter
types, the return type, temporary identities and uses, caller and
callee frames and all executable children must agree. The
[profile](../../scaffolding/stronghold/profile.tower) checks the
private frame and parameter order even though it is not an export.
The two scalar pointer arguments cannot escape from this body.
The scan records the call row as the latest write to the destination.
A later conflicting read now points to that call. A premature free
between calls points to the free. This adds constant work per
invocation and no runtime tags or reference counts.

**Mechanized result.** The [body evaluator](../../scaffolding/tests/proof_lean_element_invocations.tower)
uses a fresh frame of array-relative addresses and scalar words.
`ElementCall.safe` proves for any ready allocation representing a
value function and any accepted argument pair that execution reads
the source bytes, writes the destination, preserves other live
readers' bytes and restores the caller's permissions for an arbitrary
continuation. `performed` and `matchCaller` extend this to a sequence
of direct calls, guarded transfers and shared reads.

[BindingTime](../../scaffolding/tests/proof_lean_binding_time.tower)
reconstructs both argument addresses, each call's target, the
callee slots and body, the order of reads and the release. Four
argument rows and a call advance further than a conditional copy.
`rowCheck` accounts for both when relating write positions to
versions. `acceptedProgram` requires the checked signature and the
actual rows, rejects a missing or extra invocation, and establishes
safe execution and permission checks for either allocation outcome.
For success it quantifies over allocations satisfying the layout
and event premises. `observed` relates the two concrete Foundation
records to that result, including output and cleanup.

A caller with only the private helper has an empty scalar guard
image and declaration table. `GuardFor` then requires every copy
to be direct. The independent export of just `projected` and
`observed` passed the default Lean kernel and Tower with one and
four workers (187,946 records, 2,193 declarations). It contains
neither guard dispatch table nor the theorems `guardedTransfer`
and `anyRequests`. The full proof file still compiles the reference
guard from the proof resources for earlier library lemmas. A
program containing a guard always projects its own definition.
The reference cannot replace a failing projection.

**Trust and limits.** This proof covers the checked projection. It
assumes faithful extraction of typed Foundation, the memory and
layout model, the primitive contracts and sound kernels. It does
not verify the frontend, backend or all programs the profile
accepts. One top-level initialized `usize` array, a single private
copy helper, literal element addresses and reads through immutable
local bindings are supported here. General mutable references,
pointer returns, arbitrary helper bodies, nested owners and thread
interference remain open. The profile infers the checks during a
normal build. The separate proof export and replay are optional.

**Evidence.** Linux x86-64, LLVM 19 and Lean 4.37.0. Both driver
tests passed in 194.44 s. Both native proof exports and both
registered Lean replays passed in 167.92 s. The example audited
404 named results without axioms. Both kernels accepted 1,237,193
records and 4,552 declarations. The registered and focused Lean
inputs were identical. The exports differed in module names only.
Both Tower worker counts rejected all 19 individual proof term
replacements. Four additional axiom-free theorems checked 24
alterations on each width and ruled out two stale output traces.
These include changed target, argument order, body, signature,
call flags, missing bounds, overlapping arguments and a destination
still needed by a reader. Reconstructing matching caller rows
for a stale binding or invalid pair did not make it pass.

The profile and exporter agreed on 28 programs, each checked from
source and emitted Foundation. Fourteen inputs succeeded and 42
failed before output. Each of the 14 accepted projections replayed
through the default kernel and both Tower worker counts. The three older export modes refused the
new example. Direct, mixed and skipped copies, multiple readers
and a call preceding the first binding produced the expected
output across 80 executions. For seven sources and one raw
Foundation input, ordinary Tower and Stronghold had identical
optimized LLVM after normalizing the export prefix and comment
spacing. The x86-64 object code and text relocations matched
byte for byte. The new example used 202 bytes of code in each
build. These are measurements of the fixtures.

**Reproduce** in the builds described above.

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --no-tests=error -V -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -V -R '^tower-proof-(lean-)?(bindings|element-call)$'
program=scaffolding/examples/proofs/stronghold_access/set_price.tower
build/native/towerc "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > ElementCall.lean &&
  lean ElementCall.lean
```

**Previous qualification.** The first two attempts for fresh
references expired during deployment verification on two different
bases. Reusing verified inputs on the unchanged second tree gave
a full local pass in 795.847 s for tree
`276baf122f30bae8a6192af8363b6e44ff267c5a` on 468bc84de.
The site archive matched SHA-256
`8606fbce74894a6eb4bb9a9255fdcdd62fba362136ad9dc2d2d806a4dfe8a9d1`
and the 18 files in nine examples matched. Jenkins #1022 selected
cb6aa0f57 after 0.002 s in queue. It passed in 1,038.278 s,
including 135 native tests, core with sanitizers in 385 s, bootstrap
in 517 s, 227 browser passes and one skip in 790 s, and verification
of 298 assets in 49 s. Jenkins listed the site archive and digest.
The gateway returned 404 for both files twice. The public receipt
still named d9eec2ad2. Publication remains unverified.

**Qualification of this change.** The first local run on cb6aa0f57
expired at 900 s in deployment verification after 136 native passes,
227 browser passes, one skip and 298 matching assets. No commit was
made. The compiler edit checks took about 384, 282 and 192 s each.
Preserve the separate fresh object, desktop and mobile scenarios.
Retry the complete recipe with verified inputs after reconciling
the incoming enum conversion change.

**Next check.** Let the caller pass an existing shared reference
as the source. Resolve the actual binding, count the call itself
as a use and preserve other readers across it. Refuse a stale
source even when its bits are equal and the result is never read.

### 2026-12-24 · Passing a saved array reference to a function

The first experiment with [Set a price](../../scaffolding/examples/proofs/stronghold_access/set_price.tower)
passed an existing reference as the source of the second copy.
The following entry extends this to the destination and records
the combined implementation.

```tower
var updated = &prices[0];
print(*updated);
set_price(&prices[2], updated);
print(*second);
print(*updated);
```

**Decision.** Treat the source argument as a shared use at the call.
The helper performs the load. Passing the address adds no extra read
of the element. The owner may write to it after the last use of
every alias. Earlier writes to the same element invalidate the old
binding even if the bits stay the same. Removing every print leaves
the same obligation. Using `first` from before the first call fails
at that write, including when the caller never inspects element two.

**Implementation.** The [array check](../../scaffolding/stronghold/array_owner.tower)
resolves saved sources and printed references by the identity of
the declaration in the caller's frame. It checks the recorded index
against the last taken write since initialization. A saved source
consumes three setup rows and one call. A direct source consumes
four setup rows and one call. Both forms validate the actual callee,
operand order, bounds, disjointness and fresh temporaries. The call
advances the destination version in either form. The checks add no
runtime metadata or new syntax. A reassignment now points to the
original name, preserving its source location through the generated
address temporary. A shared destination explains when to use a
direct address.

The [exporter](../../scaffolding/tests/proof_lean_array_contract.tower)
records the source slot and index with the call. The saved argument
consumes a shared claim but contributes no separate scalar event or
output. A caller with a saved reference and checked invocation may
now have zero prints. The exporter requires exactly the checked
print count. For a silent caller the common array header's unused
query field must be zero, the program must have a call and the
execution must produce an empty answer list. All scalar events,
effects, permission steps and cleanup still have to match.

**Mechanized result.** [BindingTime](../../scaffolding/tests/proof_lean_binding_time.tower)
reconstructs the actual argument slot and helper target, checks the
slot's version and the index used by the helper, and proves that a
successful reconstruction pairs every saved argument with its call.
`resolved` gives the saved value and its equality to the current
element at use. `reported` proves the final printed index or establishes
that the answer list is empty for every starting machine and layout.

[ElementCall.savedCall](../../scaffolding/tests/proof_lean_element_invocations.tower)
proves the exact load and store from the checked slot, the resulting
destination value, preservation of every other reader's bytes and
the permission check for an arbitrary continuation. `carried` walks
the whole caller. It derives the removal of one shared claim and
the absence of a remaining claim on the destination from the
permission schedule, signature and call checks. The proof ends
with no remaining claims. `acceptedProgram` starts this induction
from an empty frame and the initialized values. Its conclusion now
includes pairing and the per-argument theorem. The existing
`projected` and `observed` results cover the two word widths and
relate the reconstructed run to the recorded Foundation events.

**Scope.** This is a theorem about the checked projection and its
sequential memory model. It trusts the correspondence of the Tower
extractor and the typed Foundation, primitive contracts, layout
assumptions and the kernels. The compiler's version table and
the transfer to native execution are tested. Proof replay remains
a separate step. The owner has one initialized top-level `usize`
array, constant indices and one private copy helper. Shared names
may supply the source. The destination still needs a direct address.
There is no general proof for escaping references, arbitrary function
bodies, concurrent mutation or every admitted Stronghold program.

**Experiments.** The first proof of pairing depended on choice and
propositional extensionality through automatically generated
equations. An inductive relation and explicit list induction with a
two-instruction case removed both. The aggregate export exposed
an ambiguous projection name and a missing unfold of the output
predicate. Qualifying the name and unfolding the predicate fixed
both. An attempted relink during an active test failed. Drained the
tests and rebuilt before repeating the checks. An initial silent
control inherited the branch slots of the larger caller. Replay
correctly refused it. Retained the mismatched header as a negative
case. The source diagnostic initially pointed at the enclosing
block. Reading the original operand's range puts it at line 19 of
the reassignment fixture.

**Evidence.** On Linux x86-64 with LLVM 19 and Lean 4.37.0 both
driver suites passed in 135.17 s. The two native proof exports and
two registered kernel replays passed in 168.41 s. The updated
example has 414 audited results with no axioms, 1,257,106 export
records and 4,591 declarations. The registered and focused source
files matched byte for byte. The exports matched after normalizing
the module name. Tower rejected each of 37 replaced theorem bodies
with one and four workers. Additional controls exercised stale
sources, equal-value writes, edited operands, missing calls, a
wrong branch header, incorrect releases and a fabricated output
query. They also showed that printed answers may be identical for
a stale and current binding even when their saved values differ.

The profile and exporter agreed on 34 examples as both Tower source
and raw Foundation. Twenty-two accepted inputs replayed in the
default Lean kernel and Tower with one and four workers. Forty-six
failed before producing output or proof text. The three older proof
interfaces rejected the new example. A controlled run of 140
executions compared both interpreters on both widths and native
x86-64 with and without Stronghold. Outputs and statuses matched.
For the 14 inputs the optimized LLVM matched after normalizing the
Stronghold export prefix and spacing in comments. An early section
probe used a short read in a pipeline and treated a broken pipe as
a missing relocation section. Checking the complete section table
and comparing the extracted sections again gave identical text and
text relocations. The example used 202 bytes of x86-64 text in
each build. These measurements are specific to the fixtures.

**Reproduce** with the builds described above.

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --no-tests=error -j2 -V -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -V -R '^tower-proof-(lean-)?(bindings|element-call)$'
program=scaffolding/examples/proofs/stronghold_access/set_price.tower
build/native/towerc "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Whole.lean &&
  lean Whole.lean
```

For the stale variant change only the second call's source to
`first`. Both profiles print the same answers for the original.
Ordinary Tower prints them again for the edit. Stronghold diagnoses
the first call before execution. Remove the prints in either case
to check the same rule with no output.

**Previous qualification.** After the first timeout for direct
element calls, a second full run on e8d3c4f96 reached the deadline
in deployment verification. The first run on 8f9c5e553 reached
222 browser passes at 900 s. The three longest browser checkpoints
took about 420, 318 and 204 s. They check fresh shader objects,
a desktop comment edit and a mobile operation edit. Kept those
distinct cases and all other tests. Rerunning the same recipe
with verified inputs passed in 779.898 s on tree
`70785aea3fd961d8b17ed5b1264854198b5a8d41`. All 136 native tests
passed, including the element export in 5.36 s. Core with ASan
and TSan passed in 343 s, bootstrap in 433 s, Node in 460 s
(556 passed, two skipped), browser in 604 s (227 passed, one
skipped) and deployment verification in 60 s (298 assets).
Checked the 19 files in ten examples and the archive SHA-256
`5625c3a68cc8c791b89faa893455f8e0587231bf370eb9da30629395d910f103`
before the fast-forward push. Jenkins #1025 selected e1e00dc4e
after 0.002 s in queue. All 136 native tests and the core
with both sanitizers passed, the latter in 384 s. Remote release
checks and public archive verification were still pending as the
next local candidate was prepared.

**Next check.** Infer an exclusive destination from how an existing
name is used. Prove that a write through it cannot coexist with
another live reader or writer, that its own later reads see the
write and that the borrow ends after the name's last use. Keep a
negative pair with the same bits and the same printed output.

### 2026-12-24 · Writing through a saved array reference

In [Set a price](../../scaffolding/examples/proofs/stronghold_access/set_price.tower)
the caller can now use a saved name on either side of the copy.

```tower
var last = &prices[2];
set_price(last, updated);
print(*second);
print(*updated);
print(*last);
```

**Rule.** The helper reads the source and writes the destination.
The same destination name can be used again. Any *other* name for
that element must finish its uses before this write. The source
and references to other elements can remain live. Saving a new
reference after the call is fine. Equal old and new values make
no difference. No annotations or runtime permission table are needed.

**Checker.** The [Foundation scan](../../scaffolding/stronghold/array_owner.tower)
recognizes either an address calculation or an existing declaration
on each side. It validates all temporaries, the helper's identity,
body and arguments, the indices and each saved declaration's most
recent write. A successful call advances the destination's last
write and renews exactly the name used to write it. A direct write
renews no names. A skipped guard changes no version. This needs
one scan and space proportional to the frame and initialized array.
A stale read points to the conflicting write. A stale destination
now explains why the later write is invalid and suggests reusing
one destination or taking a new reference. The ordinary Tower
grammar, pointer representation and call sequence are unchanged.

**Proof.** The [exporter](../../scaffolding/tests/proof_lean_array_contract.tower)
records the original source and destination slots. In the
[reconstruction](../../scaffolding/tests/proof_lean_binding_time.tower)
a statement has zero, one or two saved arguments. `expected` checks
each such argument against caller rows in order and requires a
previous declaration. `physical` checks versions using declaration
slots and write positions. In contrast, the internal proof uses a
fresh permission after every write through a name. Reusing a free
temporary's identifier for that permission adds no executable row.
A program cannot name the temporary as if it were a saved reference.

`scanAgreement` proves both directions between the physical version
scan and the range and permission checks on the derived sequence,
given exact reconstruction with distinct, complete frame slots.
`admitted` and `scanned` preserve the relationship between each
physical declaration and its current permission, reserving unused
identifiers for later calls. `paired` derives the order of the
permission operations from the statement itself. There is no second
list of caller-supplied claims to trust.

[ElementCall.renew](../../scaffolding/tests/proof_lean_element_invocations.tower)
proves that at the store no surviving reader claims the destination.
The helper loads the selected value, stores it at the checked index,
preserves the bytes of the remaining loans and leaves permissions
suitable for the continuation. The fresh permission records the
new value. Other names retain their prior versions. `carried`
iterates this argument. `acceptedProgram` derives its premises
from the physical scan and reconstruction. `observed` connects the
two concrete layouts to the recorded events, results and release.

**Scope.** This result concerns accepted projections in the
sequential model. The program has one fully initialized, scoped
array of `usize` words, constant indices and one private nonescaping
copy helper. The proof requires representable literals, the stated
allocation and layout conditions and the guard law where used.
The compiler's translation to typed Foundation, extraction into
these records, primitive semantics and checking kernels remain
trusted. The driver's implementation of the scan and backend
agreement have test evidence. Proof replay is separate. General
mutable references across arbitrary functions, escaping borrows,
resizable storage and parallel mutations remain open.

**Experiments.** The first generated proof used the old arity
for saving a reference. Splitting a user declaration from a
permission renewal corrected the failing cases. Configuring the
standalone native build without the repository backend left an
unresolved symbol. Including `cmake/TowerBackend.cmake` restored
the required link. The first registered replay caught two theorem
names listed in the wrong order. Fixed the audit list and kept
the exact ordering check. The first stale destination diagnostic
called the later operation a read. Added a separate diagnostic
and checked it in both source and Foundation.

**Qualification of the shared-source experiment.** Jenkins #1025
finished the preceding direct-call change successfully in
1,039.373 s after 0.002 s in queue. Both archived downloads returned
HTTP 404 through the gateway on both attempts. The public receipt
still named d9eec2ad2. This leaves publication unverified. The
first two local runs of the shared-source change reached the 900 s
limit at deployment verification after 298 matching assets. The
slowest browser checks covered distinct first edits and transport
failures. Kept all checks. With verified build inputs the full
recipe passed in 795.788 s on tree
`137a9517b6cf223a299bd7933e3012ab55125e6f`, including 136 native
tests, ASan, TSan, 556 Node passes and two skips, 227 browser
passes and one skip and 298 matching deployment assets. Upstream
advanced from 36619c8b7 to 59cf1fc1e. The hook stopped before
commit. Integrated upstream and combined the two argument changes
for a fresh qualification.

**Evidence.** Linux x86-64, Clang/LLVM 19.1.7 and Lean 4.37.0.
Both registered exports and their two kernel tests passed in
175.61 s. The example has 425 named results with no axioms.
Lean and the independent checker with one and four workers accepted
4,664 declarations from 1,281,137 records. Focused and registered
proofs matched byte for byte, as did their exports after normalizing
the module name. Replacing each of 74 theorem bodies in turn failed
at the corresponding record with both worker counts. Additional
kernel controls on each width accepted consistent changes of
destination but rejected a stale name, a fabricated declaration
using the temporary, swapped operands, wrong indices and aliases
even after rebuilding the rows or equalizing the values.

For 21 accepted programs and their raw Foundation forms, 420 runs
matched expected results. These include ordinary Tower and Stronghold
in both interpreters at both widths and native x86-64. All 42 pairs
of optimized LLVM files matched after normalizing the profile export
prefix and spacing. Machine text and relocations from LLVM 19 matched
byte for byte. For the example they occupy 218 and 312 bytes
respectively. These measurements precede the diagnostic wording
change and do not establish a general cost bound or backend theorem.

The two driver tests passed in 137.69 s. Across 56 programs checked
as both source and raw Foundation, the compiler and exporter agreed.
All 42 positive projections replayed in Lean and Tower with one
and four workers. All 70 negatives failed before output or proof
emission. Rechecking after the diagnostic change preserved every
projection and decision. Negative cases include a second writer,
an old source with no printed value, an inactive versus taken
guard, early release, changed helper effects and aliasing through
two different names.

**Reproduce** with the builds above and the same commands as the
shared-source experiment. Replace the second call with
`set_price(last, first);` to test the stale source. Put
`var other = &prices[2];` before the second call and append
`set_price(other, updated);` afterward to test a stale destination.
Calling `set_price(last, updated);` again must pass.

**Next check.** Allow the same copy written directly as
`*last = *updated;`. The existing profile rejects this form.
Reconstruct its actual load and store, prove they preserve the
same permissions as the helper, and test with and without a helper
in the same program.

### 2026-12-24 · Direct assignments between array elements

[Copy a price](../../scaffolding/examples/proofs/stronghold_access/copy_price.tower)
uses four ordinary assignments. It needs no helper, guard import,
lifetime annotations or written proof. On successful allocation its
six reads give 16, 24, 32, 32, 24 and 24. A null allocation skips
both the accesses and the release.

**Decision.** A saved name can supply either operand. Give the
source shared access to its initialized word and the destination
exclusive access to a different word. Check both bounds. If the
write goes through a saved reference, renew only that reference.
The last use of every other alias to the destination must precede
the write, even if both elements hold the same bits.

| Statement | Destination | Source | Checked Foundation declarations before the store |
| --- | --- | --- | --- |
| `*sale = *regular;` | Saved | Saved | Destination alias, source alias, loaded word |
| `*sale = prices[2];` | Saved | Indexed | Destination alias, array alias, indexed load |
| `prices[3] = *sale;` | Indexed | Saved | Array alias, address, source alias, loaded word |
| `prices[2] = prices[1];` | Indexed | Indexed | Array alias, address, array alias, indexed load |

[The checker](../../scaffolding/stronghold/array_owner.tower) matches
each declaration by identity. It validates the source of the
load and requires that exact temporary as the value of the
indirect store. The destination must be the address computed by
this statement. Renaming a temporary or reordering slot numbers
does not grant permission. An intervening store through another
name invalidates the old reference. A later use diagnoses the
original write. Ordinary Tower retains its pointer grammar.

**Mechanized result.** The independent record of Foundation rows
supplies the operand numbers, tags and declarations. Reconstructing
the plan must reproduce those rows, including every read, write and
cleanup. The projected owner has one root, saved addresses and
scalar words. [The evaluator](../../scaffolding/tests/proof_lean_element_invocations.tower)
distinguishes these cases. It executes the address calculation,
indexed load, pointer load and indirect store in declaration order.

In [the binding proof](../../scaffolding/tests/proof_lean_binding_time.tower),
`DirectStore.resolve` looks up a current saved reference or the
array root. `loadStore` follows the actual loaded temporary to the
write. `interpret` uses injectivity and the unused suffix of the
frame to prove that setting up the destination cannot clobber the
source and that the load cannot change the destination. The four
row sequences produce the same heap transition and read/write
events as the checked two-address operation. An inline assignment
has no callee. A real call still needs a matching checked helper.
An absent helper must have an empty declaration.

`DirectStore.retains` keeps the root and future slots free of
saved bindings across renewal. `allRows` and `projectedStores`
lift the instruction result to every direct assignment in a
reconstructed sequence accepted by the physical scan. For any
represented live array of this size and any outstanding readers
clear of the destination, the update preserves their bytes,
produces the established value at every index and leaves the
permission check for the continuation. `acceptedProgram` includes
this result with the proof that the scan agrees with the inferred
permission checks. `observed` checks the recorded heap operations,
printed values and permanent closure of the allocation identity
on both layouts.

**Limits.** These proofs cover the sequential model with a single
fully initialized scoped `usize` array, constant positions, saved
references, a null check and deferred release. Guarded copies
and a private two-address helper can occur in the same program.
The proofs assume the stated allocation, encoding and layout
conditions and the checked guard law when used. Translation to typed
Foundation, projection, primitive behavior and the checking kernels
remain trusted. The compiled scan and backend agreement have test
evidence. Replay remains separate from a profile build. Arbitrary
pointer expressions, references escaping the owner, resizable
storage and concurrent writes remain open.

**Development checks.** A scratch version with a new generic vector
for diagnostics exhausted the compiler's 512-specialization limit.
The final code recovers the source location from the already checked
declarations of the earlier assignment. The first proof split the
saved and indexed cases inconsistently. Matching the actual number
of declarations fixed the forward and reverse scans. The first
successful proof using the simplifier depended on `propext` and
`Quot.sound`. Explicit evaluation removed both dependencies.
A control replacing a store with a call used one fewer declaration.
Retained its rejection against the old slot layout and added a
positive replacement where the two layouts have equal size.


**Evidence.** The direct store fixture and the existing mixed and
function-call fixtures passed all six registered tests in 413.68 s
under load. The two driver tests passed in 234.94 s. Lean reported no
axioms for 431 named results in the new export. Lean's independent
checker and Tower's Lean checker with one and four workers accepted
the 4,697-declaration export. Replacing 80 individual proof terms
produced 160 rejections at the changed declarations. On each width
four positive controls passed and 31 altered program records failed.
The controls include changing a saved address and the reported
source together, using an older temporary, and exchanging an
assignment with a helper call.

The compiler and proof exporter agreed on 39 programs as both source
and emitted Foundation. All 46 negative inputs failed before output
or proof emission. Another 14 edited Foundation inputs compiled under
ordinary Tower and failed both Stronghold checks. They include wrong
load origins, bounds, destination slots and cleanup. The three older
formats rejected an assignment sequence they cannot describe.

The 32 positive inputs gave the expected output across 320 executions
with ordinary Tower and Stronghold, both interpreter engines and
widths, and x86-64 native builds. The profiles gave identical text
and text relocations on the 32 native object pairs. For this example
the sections are 244 and 360 bytes. Optimized LLVM agreed after
normalizing the export prefix and spacing in predecessor comments.
These are observations about the selected builds.

**Reproduce** with the native and optional proof builds described above.

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --no-tests=error -j2 -V -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -j2 -V -R '^tower-proof-(lean-)?(bindings|element-call|element-store)$'
program=scaffolding/examples/proofs/stronghold_access/copy_price.tower
build/native/towerc "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Whole.lean &&
  lean -o Whole.olean Whole.lean
```

Replace `*sale = prices[2];` with `prices[0] = prices[2];` to
make the later use of `sale` stale. Both statements set the first
price to 32. Only the original writes through the reference that
will be read. Take a fresh reference after the indexed write and
use it in place of `sale` afterward to restore acceptance. Replacing
`*sale = *regular;` with `*sale = *sale;` must fail for overlap.

**Replay and packaging.** All 32 accepted inputs replayed in Lean
and in Tower at one and four workers with no axioms in the audited
results. The first standalone packaging build linked two entry
points. Compiling the packager as a library before linking the host
resolved this. The new editable file matched the source byte for
byte in a local package built with previously verified site inputs.

**Qualification attempts.** The combined helper and assignment
changes include the two preceding increments. Qualification of
the helper alone reached the 900 s limit during deployment checks,
passed on a warm run in 766.367 s after the upstream base advanced,
then reached the limit again on the new base. The next two runs on
`c925dbb81` passed core checks and 227 browser cases with one skip.
A Wasm callback exceeded its timing limit on the first run. A Wasm
import scan exceeded its limit on the second, even with independent
proof work paused. Repeating the complete splice stage alone with
the second run's products passed three times in 1.68, 1.76 and
1.73 s. These checks do not qualify a commit. Retained all tests,
platforms and timing limits. Integrated `bc9ff94f8` before the next
full run.

**Next check.** A direct read such as `print(prices[0]);` between
two assignments should need a temporary shared read only. Check its
load and print operands, consume that permission immediately and
prove it cannot make an earlier saved name current again.

### 2026-12-24 · Reading by index and through a saved address

**Previous qualification.** After integrating `bc9ff94f8`, the first
full run on the combined helper and assignment tree reached the
900 s limit after 227 browser passes. The full rerun with verified
build inputs passed in 832.953 s on tree
`f35be947df10b92cbee4338d243630b64f24de1e`. All 137 language tests,
native and sanitizer checks and the bootstrap comparison passed.
Node had 556 passes and two skips. Browsers had 227 passes and one
skip. All 298 local assets verified. Compared 20 source files in
11 packaged array examples and checked the archive SHA-256
`ae53c1926f9b8406bb1976806adfb20d178d720afd8e46b202e83a4ab5f8951d`
before pushing `f95f77f37`. Jenkins selected it for build 1032.

**What a programmer can do.** [Read a price](../../scaffolding/examples/proofs/stronghold_access/read_price.tower)
prints 16, 24, 24 and 32 after successful allocation. Each
`print(prices[0]);` needs the element only until the print. A later
assignment can change that element. A direct read cannot renew an
older reference invalidated by a write, even if the value is the
same. Copying between distinct initialized elements also works
when nothing is printed. [Read a saved price](../../scaffolding/examples/proofs/stronghold_access/read_saved.tower)
takes a reference and reads it without ever writing through it.
It prints 16. Both programs use ordinary Tower syntax. On allocation
failure neither touches the array.

**Compiler and exporter.** The checker follows the original owner
through a typed local, a constant in-bounds word load at zero byte
offset and a print of that exact result. Statements can alternate
with saved names, assignments, guarded copies and calls to the
private element helper. Full ordered initialization and a final
free through the owner remain mandatory. Nested indices and indexing
a saved pointer now point at the expression to change. Two probes
moved from the enclosing block at 3:12 to 6:23 and 6:24.
The compiler already admitted a lone saved read. The proof exporter
used to require a checked copy function too. The binding format now
records the ordered reads directly. Earlier formats still reject
operations they cannot express.

**Checked claims.** In `BindingTime`, the permission expansion for
an indexed print introduces a fresh temporary name and ends its
shared borrow immediately. The proofs `temporary` and `immediate`
show that the remaining names and permission check agree with the
original continuation. `scanAgreement` relates the ordered slot
and latest-write check to this expansion in both directions.

`DirectStore.NamesIn` tracks the owner and saved addresses in a
local frame. Other slots may contain arbitrary values. `saveSafe`
executes the alias, address and binding instructions before any
continuation. The new pointer lies within the live allocation and
is aligned. Installing it preserves the heap, the root and earlier
names. `readSafe` follows the actual operands of a saved or indexed
load and print. The access is permitted, reads the initialized word,
leaves the heap unchanged and gives up its shared permission.
`allRows` carries bounds across saves and writes. `acceptedProgram`
combines these results with the existing trace and cleanup proof.
The two concrete exports check both target widths.

These are theorems about the projected sequential fragment with
one allocation of machine words. They rely on faithful translation
from typed Foundation, the primitive memory and layout contracts,
the guard law where used and the checking kernels. The proof permits
arbitrary frames satisfying the names at each operation. Connecting
the final frame of one operation directly to the next is still open.
So are arbitrary control flow, dynamic indices, general ownership
and a proof for every profile build. The compiler runs the static
checks. Independent kernel replay remains a separate audit.

**Evidence.** The indexed export passed Lean and the Tower checker
with one and four workers, with 4,716 declarations and 436 axiom-free
audit results. Each width passed six positive and 30 negative changes
to the program record. Both worker counts rejected each of 85
individually replaced proof terms. Of 48 inputs split equally between
source and raw Foundation, 24 passed and replayed in both kernels.
The remaining 24 and 14 further altered Foundation inputs failed
before output. The combined exporter made the same decisions on
all 48. Both Stronghold driver tests passed in 240.90 s.

The saved read export passed with 4,723 declarations and 438
axiom-free results. Each width passed seven positive and 29 negative
program controls. Both worker counts rejected all 87 replaced terms.
Of 26 source and raw inputs, twelve passed and replayed in both
kernels. Fourteen and eleven further Foundation edits failed before
output. Consistently renaming a slot and changing an index together
with its expected answer served as positive controls. The registered
and standalone exports of the saved read agreed after normalizing
the module name. All ten registered checks below passed in 436.31 s.

The 36 accepted inputs gave the expected answers in all 360 runs
across both profiles, both interpreter engines at both widths and
native x86-64. Each object pair had identical text and relocations.
The respective section sizes were 192 and 312 bytes for indexed
reads and 100 and 168 bytes for the saved read. Optimized LLVM
matched after normalizing the export prefix and comment spacing.
These are measurements of the selected builds. They establish no
backend correctness theorem.

**Reproduce** with the native and optional proof builds above.

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --no-tests=error -j2 -V -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -j4 -V -R '^tower-proof-(lean-)?(bindings|element-call|element-store|index-read|saved-read)$'
program=scaffolding/examples/proofs/stronghold_access/read_price.tower
build/native/towerc "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Whole.lean &&
  lean -o Whole.olean Whole.lean
```

Repeat with `read_saved.tower`. Insert `prices[0] = prices[1];`
and then `print(prices[0]);` before `print(*regular);`. The older
reference must fail even if the initial prices are equal. Take
`regular` after the assignment to restore acceptance.

**Next check.** Thread the same actual caller frame through the
projected sequence. Prove each saved address is installed by the
preceding instructions and survives unrelated reads and writes
until its last use.

**Verification follow-up.** Jenkins 1032 succeeded in 1,053.354 s
after 0.001 s in the queue. It listed both site artifacts. Two
download attempts returned HTTP 404 for each. The public receipt
still named `d9eec2ad2`. Publication remains unverified.

The combined proof also replayed all 24 indexed inputs in both
kernels with one and four Tower workers. The first local qualification
of the two read examples on `f95f77f37` passed 139 language tests,
native and sanitizer checks, bootstrap and Node. It reached 900 s
after 198 browser passes. The three longest browser checks cover
shader object freshness, a desktop comment edit and a mobile operation
edit in different compiler environments. Kept all three. Integrated
`997a0fd42` and completed the extra proof workloads before retrying
the complete recipe with verified build inputs.

On `997a0fd42` all 139 language checks, sanitizers, bootstrap,
the differential stages and 227 browser cases with one skip passed.
The hook reached 900 s during deployment verification, after the
298 file comparisons and before the browser finished reloading
`execution.tower`. No receipt or commit. The same three distinct
compiler edit scenarios remained the slowest. Integrated `8203845ac`
and retained the full checks and limits.

On `8203845ac` the two new native proof checks passed in 6.24 and
6.22 s. All 139 language tests and both sanitizer suites passed.
Browser tests passed 227 cases with one skip. Deployment verification
began with 28 s remaining and hit the same limit after the file
comparison. The earlier attempts on changed bases reused clean
submodules only. Each change in compiler or host sources required
new build products. Integrated `e7464912e` with both journal entries
intact. Keep the tree fixed for the next run so the existing input
verifier can check which products are reusable.

### 2026-12-24 · Following the owner through the caller’s actual locals

**Previous qualification.** The full recipe on `e7464912e` reached
900 s in deployment verification after 227 browser passes, one skip
and all 298 asset comparisons. The same tree
`1eeb6e497986b308784a38a8be061266f66fa0f6` passed the complete
rerun using verified build inputs in 795.258 s. The x86 differential
stage fell from 420 s to 39 s. Core took 365 s including the 139
language tests and sanitizer checks. Bootstrap took 439 s. Node
passed 556 with two skips. Browsers passed 227 with one skip. All
298 assets and the final browser reload verified. Checked 22 files
across 13 examples in the site archive with SHA-256
`b3465797100718df8c4f78d8f71ba631836b9801cb2dfd51678ec584505ea7ed`
and verified the tested base and tree before pushing `fd1ca761f`.
Jenkins 1036 selected that revision after 0.001 s in the queue.

**Question.** In [Set a price](../../scaffolding/examples/proofs/stronghold_access/set_price.tower)
both `first` and `updated` refer to the first element. Substituting
the earlier reference for the later one preserves the numeric index
and printed price. Can we follow the actual operands to that index,
and independently reject use of the older loan?

**Decision.** The [caller interpreter](../../scaffolding/tests/proof_lean_caller_flow.tower)
starts with only the allocation owner after the null check. It
interprets the projected initialization stores, requires each literal
and destination in order and carries those same locals through the
rest of the scope. Aliases copy their source. Taking an address
requires the owner and an in-range index. Loads consume their exact
source local and the next print or store must consume the result.
Scalar temporaries cannot provide addresses. A skipped guarded copy
installs no arm locals. A private call receives the two actual
addresses and keeps the caller's locals separate. Release requires
the original owner or its alias, with no trailing operation.

The row interpreter takes the transfer kinds from the typed plan to
distinguish a guard call from a private helper. It recovers the
indices of memory operations from operands. The existing exact row
check still requires the declared slots, helper body, all statements
and precise cleanup. The last-write check still requires the correct
version of every saved address. An address alone cannot show that
a loan remains usable.

**Proved.** In [the binding proof](../../scaffolding/tests/proof_lean_binding_time.tower),
`CallerFlow.checked` proves equality of the accesses recovered
from the locals and the actions checked by the permission plan.
`executed` uses that equality and the helper execution theorem to
show that running these accesses produces the same heap history,
final state, permission schedule and printed words. `acceptedProgram`
requires this result on every successful allocation satisfying the
layout contract. The null branch has no accesses. `observed`
also requires this execution for the two actual recorded layouts.
These are results for accepted proof records in this sequential,
single-array fragment. A successful profile build alone does not
supply the extra record check. The translation of typed Foundation,
allocation and primitive semantics, layout, the guard law where
used and checking kernels remain trusted. Arbitrary pointer programs,
unrestricted control flow and concurrent use remain open.

**Evidence.** All ten registered checks passed in 529.65 s. Rebuilding
the exporter after integrating 18 upstream source changes produced
byte-identical proof text for the example. The registered and
standalone exports agree after normalizing the module name. The
axiom audit passed all 442 requested roots. Lean's default kernel
and Tower with one and four workers accepted the 4,763-declaration
export. The registered `CallerFlow.controls` checks 19 outcomes
including wrong operands, skipped and taken guards, a stale reader
and invalid releases. Additional local tests on each width verified
35 altered records rejected by both operand and full checks, plus
seven further negative and six positive controls. In particular,
changing the rows and plan together to use the stale reference
still failed for the print and the call. Both worker settings
rejected each of 91 replaced proof terms at the edited declaration.

**Reproduce.** With the proof build and Lean tools above, run

```sh
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -j4 -V -R '^tower-proof-(lean-)?(bindings|element-call|element-store|index-read|saved-read)$'
program=scaffolding/examples/proofs/stronghold_access/set_price.tower
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Whole.lean &&
  lean -o Whole.olean Whole.lean
```

**Next check.** Prove bounds for every address still held in the
caller frame after every prefix, including unused references and
temporaries. The first experiment with a generated pattern split
depended on classical choice and propositional extensionality.
Using the exact initialization rows and direct reduction passed the
axiom audit for initialization and loads. Continue through guarded
copies and calls before drawing a conclusion about all prefixes.

### 2026-12-24 · Every reachable array caller frame

**Build evidence.** Jenkins 1036 succeeded on `fd1ca761f` in
1,066.891 s after a 0.001 s queue wait. All 139 language tests passed.
Core and sanitizer checks took 407 s. Bootstrap took 522 s. Node
passed 556 with two skips. Browsers passed 227 with one skip in
808 s. All 298 deployment assets matched. Jenkins listed both
archives, but the artifact gateway returned HTTP 404 twice for each
and the public receipt still identified `d9eec2ad2`. Publication
remains unverified.

Local qualification of the preceding caller proof on tree
`411812b33316bb973b3284271c9ce0d6c0787940` reached 900 s entering
deployment verification. Both differential targets passed in 424 s
and 265 s. Core and sanitizers took 499 s, bootstrap 447 s and
Playwright 673 s with 227 passes and one skip. No receipt or commit.
The slowest browser cases (396, 294 and 192 s) test shader freshness,
a desktop comment edit and a mobile operation edit. Keep those
distinct behaviors when simplifying fixtures and sharing setup.
Main advanced to `273194a9a`. Reconciled both journals and rebuilt
the exporter against the changed compiler and library.

**Question.** Can an address left in a local, even one never used
again, point outside the allocation at an intermediate step? Can a
caller get stuck after an arbitrary sequence of operand transitions?

**Decision.** [The frame proof](../../scaffolding/tests/proof_lean_frame_progress.tower)
starts with the actual owner and the exact initialization stores.
The reachability relation uses only the ordinary operand transition.
It takes no bounds or progress premise. A transition groups a load
with its consumer, a guard with its arm or one private call. The
induction includes address aliases and unused temporaries. A skipped
guard creates no address. The last transition leaves the release
through an owner local as the only remaining operation.

**Proved.** After initialization and every reachable prefix,
`everyPrefix` proves that every stored element index is in range
and either the original owner can be released with no pending
actions, or a next transition preserves the bounds and leaves
the exact remaining actions. `addresses` derives block containment,
alignment and a stored word for any live, initialized array of
that length. `acceptedFrames` derives the starting state from
`Proven`. `projectedFrames` applies it to the two layouts exported
from the same program. An in-range address may still refer to an
expired loan. Only the separate version and permission checks
justify using it. These results concern the projected single-array
programs and the trusted inputs described above. They do not
establish general Foundation progress or backend correctness.

**Proof engineering.** Reducing the known initialization shape and
the release case directly avoids the extra axioms introduced by a
general pattern split. The proof depends on the pinned Lean
version's equations for `walk`, including its generated matcher.
Recheck them on a toolchain change. The standalone extension passed
all 17 axiom audits. Lean's default kernel and Tower with one and
four workers accepted 2,346 declarations. Both worker settings
rejected all 17 replaced theorem bodies at the edited declaration.
The integrated proof of [Set a price](../../scaffolding/examples/proofs/stronghold_access/set_price.tower)
passed 459 axiom audits. Both kernels accepted its 4,831
declarations and the two Tower reports matched. The same ten registered
checks listed above passed in 496.32 s. Regenerating the example
after the swizzle changes reproduced the same proof text for the
caller and for the combined caller and frame result.

**Next check.** Carry the concrete heap and outstanding permissions
along the same transitions. Show that a current read returns the
most recent permitted value and a skipped copy leaves memory
untouched. Require this for every reachable prefix without assuming
the heap remains initialized.

### 2026-12-24 · Current words and permissions at each array access

**Question.** A saved reference can still contain an in-range address
after a write. What guarantees that a read observes the current value
and that a write cannot invalidate a pending reader?

**Decision.** [Follow the heap](../../scaffolding/tests/proof_lean_current_heap.tower)
along the very same operand transitions as the frame proof. The
transition relation `Visited` runs the resolved operation against
memory. A failed load has no default value. The induction recovers
the permissions from the checked program, without an oracle for
the intermediate heaps. Keep a separate claim per future read.
Two references to the same word can return their claims at different
times. Before each visible effect, process the intervening claims
including private arguments that produce no output. Skipped copies
have no memory effect.

**Proved.** `planOf` derives the initial permission sequence from
the executable check. `cursorAt` and `continueAt` establish that
at every reachable boundary after initialization the block is live,
each caller address is aligned and in bounds, and the bytes encode
the initial words updated by exactly the preceding taken copies.
A permitted load returns that current word. A taken copy has no
remaining reader of the destination. The remaining effects have a
permission derivation through release. The caller can advance or
finish by returning every claim and freeing the block. `reachesRelease`
also constructs a full path with the correct trace and output.
`checkedHeaps` applies to each matching allocation layout of a
reconstructed program satisfying `Proven`. `recordedHeaps` connects
both exported layouts of [Set a price](../../scaffolding/examples/proofs/stronghold_access/set_price.tower)
to their actual numbered guest events, bytes and printed words.

**Boundary.** The transition can include a guard and its arm, a
private call or a load and its consumer. The proof covers the
initialized body of one scoped word array to release. The allocation
failure and initialization results remain separate. It relies on
the earlier reconstruction, guard and helper obligations, the
Foundation and layout model, faithful export of the typed program
and records, and the checking kernels. It does not certify arbitrary
aliases, concurrent heaps or the machine code.

**Replay.** The new 19 roots passed axiom inspection. Lean's kernel
and Tower with one and four workers accepted the standalone export
of 2,549 declarations. Replacing each proof body individually gave
38 rejections at the edited declarations. The 17 control clauses
cover repeated loans, missing and reordered effects, pending
arguments, current words, skipped writes and an absent allocation.
The integrated export passed 478 axiom checks and replayed 4,893
declarations with matching Tower reports and Lean acceptance.
The ten registered caller checks passed in 470.77 s. Regenerating
the proof with the new serial recorder at `91b8ace31` produced
byte-identical text.

**Qualification.** The caller and frame tree
`21157edf83bce612db60abc4b3726828a3f3d991` on `273194a9a` hit
900 s while verifying deployment. The deadline closed the browsers.
Core and sanitizers took 496 s, bootstrap 447 s, Node 522 s, opcode
suites 421 s and 262 s and Playwright 669 s with 227 passes and one
skip. The same three slowest cases described above took 396, 294
and 192 s. No tests removed, no receipt or commit. Integrated the
serial recorder and both journal entries before adding this proof.
Only a complete rerun can qualify the combined tree.

**Next check.** Save an element by value and print it after updating
the array. The saved word must keep its old value without extending
the original loan. Reading through an invalidated reference must
still fail.

### 2026-12-24 · Keeping a value after its array element changes

**Question.** Can I keep a number and still change the element that
supplied it? [Previous price](../../scaffolding/examples/proofs/stronghold_access/previous_price.tower)
saves `prices[0]`, assigns `prices[1]` to it, and prints the saved,
current and saved numbers. Successful allocation gives 16, 24, 16.
The caller writes no proof, lifetime or explicit end of borrow.

**Decision.** [Array checking](../../scaffolding/stronghold/array_owner.tower)
now distinguishes the saved word from a reference to its storage.
An initialized in-bounds read by index or through a live name can
initialize one fresh local. Mark that declaration in the existing
frame table. Check both the operand that supplied the word and each
later print's temporary against the corresponding declarations.
Other temporaries, constants and stale pointers cannot supply a
saved number. A write to the array still invalidates earlier
references to the destination. Reassigning the saved local currently
gives a diagnostic suggesting a fresh name. No change to pointer
grammar, ordinary Tower, or generated runtime operations.

**Proof.** The [saved word proof](../../scaffolding/tests/proof_lean_saved_word.tower)
reconstructs the physical operand rows including captures, both
print operands and the final release. It checks the full local
count, freshness, bounds and header. A second projection retains
the same physical identifiers for memory operations, omitting
scalar-only slots. The count in the memory projection must equal
its list length. The bound is the original frame capacity, since
the surviving identifiers may have gaps. Ordinary projections still
use their own length as the bound. The earlier heap, helper,
permission and caller checks run on the reconstructed memory plan.

`render` consumes the actual load stream. It only reads a saved
slot after initialization. `printed` and `agree` prove correspondence
with the inductive print rules in both directions. `retained` proves
a saved number persists at every later prefix, even across further
captures. `remainingDisplay` and `uniqueOutput` give a unique
remaining output at each reachable print prefix. `connected`
relates the two projections to the recorded guest and to every
matching successful allocation layout. `exported` discharges the
premises for both target widths. A failed allocation bypasses the
body. The display theorem concerns successful allocation.

**Trust and limits.** These results apply to checked records for
a single scoped, initialized array of words. The producer of the
typed Foundation rows, primitive and layout model, reconstruction
of guest events, applicable guard and callee contracts, and kernels
remain assumptions. A profile build alone does not replay this
proof. The memory and scalar interpreters share a plan and the
ordered load values. They do not yet establish one combined
invariant at every physical instruction. General aliasing, mutable
saved numbers, arithmetic on them, concurrency and backend
correctness remain open.

**Replay.** Lean 4.37.0 reported no axiom dependencies for 488
requested roots per program, including ten new roots. Its default
kernel and Tower with one and four workers accepted 4,980
declarations each for the example, two saved values across a
private call, a skipped then taken guard, and a single unused save.
Replacing each new proof body in the example individually gave
20 rejections at the edited declarations. A separate 492-declaration
proof checked 17 altered row, layout or plan cases and four altered
outputs per width. Cases included a reused slot with the plan and
operands changed together and a print redirected to an earlier
temporary holding the same value.

**Behavior.** Both driver tests passed in 266.47 s. Ten invalid
source and Foundation inputs exited 1 with no output, including
an expired reference, out-of-range read, reassignment and four
substituted operands. On the four successful examples, Tower and
Stronghold matched the expected outputs in 64 Graph and Fast runs
on 32- and 64-bit targets and 16 Linux x86-64 executable runs,
including emitted Foundation. Object text and relocations matched
for all eight pairs. Optimized LLVM matched after normalizing the
guard's exported symbol. Text sizes were 137, 157, 183 and 60 bytes
respectively. This comparison tests these builds only.

**Reproduce.** Use the proof build with Lean replay enabled as
above, and the native driver build from the same sources.

```sh
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -j4 -V -R '^tower-proof-(lean-)?(bindings|element-call|element-store|index-read|saved-read|previous-price)$'
ctest --test-dir build/native --no-tests=error -V -R '^tower-driver-stronghold(-units)?$'
program=scaffolding/examples/proofs/stronghold_access/previous_price.tower
build/native/towerc "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Previous.lean &&
  lean -o Previous.olean Previous.lean
```

**Build follow-up.** On base `eccdbaf08`, tree
`5ca9b59b311a6776680cf5e5c6b73955a90f2edd` timed out locally
during deployment verification after 900 s. The three slowest
browser checkpoints took 390, 288 and 192 s. Retained the distinct
editor and graphics coverage and reran the complete recipe with
verified build inputs. It passed in 777.339 s including 139 native
tests, both sanitizers, bootstrap, packaging, 227 browser passes
and one skip, and 298 matching deployed assets. Verified 22 example
files before publishing `00cc76cb3`. Jenkins 1041 selected that
revision after 2 ms in the queue.

The 12 registered proof checks above passed in 553.50 s. The new
Lean replay took 89.30 s. Its proof source and both checker reports
matched the standalone run byte for byte. Exported terms matched
after substituting the module name.

**Next check.** Execute the numeric saves and later displays in
order with the memory operations, using only the actual operands.
At each reachable prefix prove the next step is possible or cleanup
has been reached, each saved number agrees with the load that
initialized it, and outstanding loans still permit the next access.

### 2026-12-24 · Proving progress through physical saves and prints

**Issue.** The preceding proof used an ordered list of loads to
relate two executions. A printed word should also have a specific
source in the execution that performs the later write. For example,
reading a temporary that happens to hold 16 is a different operation
from reading the saved price.

**Decision.** [Interpret the original rows](../../scaffolding/tests/proof_lean_word_progress.tower)
starting with the checked initialization stores. Resolve each
address from the current caller frame. A capture substitutes the
consumer of an ordinary load and checks the exact source operand
using the ordinary load rule. A saved print checks both the source
and the temporary used by the print. Copying or displaying a number
does not acquire a loan. Memory access still requires the existing
permission proof. A proof about the remaining instructions is never
a premise of the operational transition `Reached.later`.

**Proved.** `inspect` computes memory actions and uses directly from
the rows, owner, helper target and copy kinds. Require these to
match both checked projections. `progressAt` supplies a legal next
operation with its memory effect, printed words and successor
invariant, or establishes release through the owner with the
correct final trace, output and no outstanding loans. `invariantAt`
covers every reachable prefix. `realStep` identifies each observed
transition with the permitted one. `savedOrigin` locates, in that
same execution, the exact earlier load and declaration of every
initialized number. It proves that the word came from an in-bounds
element containing those bytes at that step, the slot was fresh
and the remainder of the path leads to the inspected state.
`preservesWords` proves the word survives every continuation.

`safeAt` also gives a path from every prefix to cleanup. Every
retained address is in range, aligned and points to the latest
value for its element. Access to that address is a separate
permission obligation. `combined` requires both the earlier checked
record and the independent traversal of the physical rows.
`recorded` establishes the result for the two actual guest records
and for every matching successful allocation layout.

**Boundary.** The proof starts with one initialized, scoped array.
The model distinguishes words from pointers and interprets a load
and its consumer together. It treats the body of a private copy
or guarded arm as one transition, retaining the earlier callee
obligations. The typed row and event exporters, semantics of the
primitives, layout and kernels remain trusted. The theorem is
about records that pass these checks. It does not yet follow
automatically for every profile build.

**Checks.** Lean 4.37.0 reported no axiom dependencies for all
17 new roots on the previous price, private call, guarded and
silent programs. Lean's default kernel and Tower with one and
four workers replayed the standalone export of 2,728 declarations.
Replacing each of 17 proof bodies individually gave 34 rejections
at the changed line. The 22 controls cover reference and indexed
loads, stale or uninitialized operands, distinct saved slots,
duplicate captures, display order, altered consumers, pointer
use of a word, bounds and missing or premature cleanup.

**Qualification follow-up.** Jenkins 1041 selected `00cc76cb3`
after 2 ms queued and passed in 1,053.133 s. All 139 native tests
passed. Core including sanitizers took 397 s, bootstrap 535 s,
platform handoffs 759 s and Playwright 793 s with 227 passes and
one skip. Deployment verification matched 298 assets. The artifact
gateway returned HTTP 404 twice for both listed downloads and
the public receipt still named `d9eec2ad2`. Publication of this
revision remains unverified.

The first local recipe for the saved number on base `00cc76cb3`,
tree `c8d9c2717f1eb65a5eee447279c95bca0c482029`, reached 900 s
during deployment verification. All 298 assets matched before the
interruption. Core including both sanitizers took 503 s, opcode
suites 418 and 270 s, bootstrap 449 s and Playwright 669 s with
227 passes and one skip. The three slowest browser checks took
390, 288 and 192 s. They cover separate shader rebuild, missing
manifest and missing index behavior, with separate desktop and
mobile transports. The shader test already shares its editor and
runs the fresh link control alongside later edits. Retained all
cases. No passing receipt or commit. Integrated `96f0a848c` and
both journal entries before qualifying the combined change.

**Reproduce.** In the Lean build from the previous entry run
`ctest --test-dir build/proofs -V --no-tests=error -j4 -R '^tower-proof-(lean-)?(previous-price|element-call)$'`.
The four checks passed in 199.36 s on the integrated compiler
sources. The new replay took 91.10 s. The full export passed
505 axiom checks. Lean and both Tower worker counts accepted
5,075 declarations. Standalone and registered source and reports
matched byte for byte. Terms matched after module name substitution.

**Next check.** Let the owner put a previously copied number back
into the array. Check that the source is initialized, the destination
is in bounds, all earlier loans to that element have ended, and
subsequent reads get the saved number even after the source element
has changed. A temporary should suffice to swap two prices.

### 2026-12-24 · Swapping two prices with a saved number

**Decision.** Let the owner store a number previously read from the array.
A number needs no continuing permission to read its old address. In
[swap_prices.tower](../../scaffolding/examples/proofs/stronghold_access/swap_prices.tower)
the programmer saves the first price, copies the second over it and
writes the saved first price into the second position. On success the
program prints 24 then 16, with one deferred release and no annotations.

**Admission.** [The checker](../../scaffolding/stronghold/array_owner.tower)
checks the fresh owner alias, indexed address, scalar temporary and
assignment against the actual declarations in typed Foundation. It
requires a bounded index and a previously saved immutable word. A store
dates the destination's last write even when the bits are identical.
A later use of any older reference to that element fails. A reference
whose last use precedes the store, a fresh reference after the store
and a reference to another element are all usable. No change to
ordinary Tower, pointer syntax, the allocator or code generation.

**Proof.** [The exporter](../../scaffolding/tests/proof_lean_restore.tower)
records the saved declaration and destination index. In the generated
theory, `checkCaller` rebuilds the physical rows, including hidden
temporaries, ordered initialization and release. It checks the branch,
frame slots, uniqueness, bounds, transfer list and availability of every
scalar before use. For this direct indexed fragment, `oneStep` and
`allSteps` construct a successful execution from a live array, a
matching table of initialized elements and a matching environment of
defined words. Each step preserves that correspondence. The store
consumes permission for the destination and preserves every other
element. `allocated` starts from a valid allocation and derives the
execution through release. `everySwap` proves the two printed values
are reversed and the array just before release is the transposition
of its input, for **any** checked inputs and layout, including equal
values at the two distinct indices. This uses the same instruction
semantics as the general execution proof.

`recorded` applies `connect` to the two compiler projections. It
checks that a null result takes the empty arm and that any matching
successful allocation takes the body. For the recorded run it also
checks the output and exact ordered, numbered memory actions, with a
typed memory segment and permission derivation through cleanup. The
initial audit found extra axioms. Replacing the list and membership
shortcuts with constructive inductions and changing match compilation
removed the dependencies. The audit policy stayed intact.

**Scope and trust.** The new theorem covers direct indexed operations
on this initialized, single-owner word array. The driver also accepts
some mixed cases with retained references. Their results below are
tests. The new reconstruction does not include those references,
helper calls or arbitrary control flow. The bridge still trusts the
projection of typed Foundation, primitive operation meanings and the
checking kernels. This is neither a theorem for every admitted program
nor a verified backend. No claim about general containers, parallel
access or Rust parity follows.

The 14 registered generation and replay tests passed in 633.45 s,
including the swap replay in 76.87 s. The equal, repeated and silent
callers each passed separate replays with the same 366 audited roots
and 4,388 declarations on the final generator.

**Checks.** Both Stronghold driver tests passed in 339.22 s. Five
programs (swap, equal prices, repeated writes with boundary values,
references and silent write) agreed across ordinary Tower and Stronghold
for source and emitted Foundation, Graph and Fast on both widths
(80 runs) and native x86-64 (20 runs). Optimized LLVM, machine text
and text relocations matched for all ten source/Foundation pairs.
For the swap the text and relocations were 118 and 216 bytes. These
are build observations. Eight invalid inputs failed as both source
and Foundation. Seven changes to physical operands failed on both
widths before emission, including four with unchanged ordinary output.
The registered swap replay checked 366 axiom-free roots and 4,388
declarations. Lean and Tower with one and four workers accepted the
export. Each worker count rejected each of 16 individually replaced
proofs at the changed declaration. The separate controls rejected 24
changes to the swap and 12 to the equal-price caller per width.

**Reproduce** with the Lean build from the previous entries.

```sh
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -j4 -V -R '^tower-proof-(lean-)?(swap-prices|previous-price|element-store|element-call|index-read|saved-read|bindings)$'
ctest --test-dir build/native --no-tests=error -V -R '^tower-driver-stronghold(-units)?$'
program=scaffolding/examples/proofs/stronghold_access/swap_prices.tower
build/native/towerc "$program" --profile stronghold --interpret
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Swap.lean
lean -o Swap.olean Swap.lean
```

**Previous qualification.** The first full run on base `96f0a848c`
reached the 900 s limit during deployment verification. The long
shader and desktop/mobile editor cases exercised different behavior.
Kept them all. With verified build inputs, the complete tracked hook
passed on tree `63411a4e8f0f0432605e134d011b23eb7b7479cf`
in 786.866 s. Core including both sanitizers took 370 s, bootstrap
434 s, x86 and Wasm differential checks 38 and 46 s, packaging 69 s,
handoffs 8 s, Node 462 s (556 passed, two skipped), browsers 609 s
(227 passed, one skipped) and deployment 61 s (298 assets). Checked
the archive SHA-256
`ac77281ffc7a2ffb4af44533cefbe9d8230aa35b16add7e6c60fbfbd416655d7`
and 23 source files in 14 packaged examples. Verified the base and
receipt again before pushing `58ca71e2d` to main.

Jenkins #1043 selected that commit. Queue to run start was 1 ms.
The build succeeded in 1,048.747 s including 140 native passes,
227 browser passes, one browser skip and verification of 298 assets.
Jenkins listed both site artifacts. Both download attempts for each
file returned HTTP 404 through the gateway. At 11:50 UTC the public
receipt still identified `d9eec2ad2`. Publication remains unverified.

**Next check.** Combine the store proof with the lifetime of a
saved pointer. Derive which reads remain at each write using the
physical binding and last write. Prove that a last read permits a
later store, that a different element stays readable, and that
taking a fresh pointer cannot revive an older invalidated one.

**Qualification update.** On base `58ca71e2d`, the tracked hook for
tree `44efed4812d99bb3be3482eb56c8c00a4822c2b5` reached the 900 s
limit during deployment verification. All 298 asset comparisons had
finished. Closing the browser interrupted the two profile checks.
The 141 native tests passed, including the swap export in 6.25 s.
Both sanitizers passed. The browser suite had 227 passes and one skip
in 654 s. The slowest cases were the shader edit (384 s) and desktop
and mobile compiler edits (288 s and 192 s). They exercise distinct
behaviors. Retain all three and reuse only verified build inputs.
No commit or passing receipt. Integrated the implicit-conversion changes
from `f0620c720` before rerunning.

### 2026-12-24 · Last use across writes from saved numbers

**Decision.** A copy of a number outlives the read that produced it.
A reference to an element can stay live while another element changes.
The [price update](../../scaffolding/examples/proofs/stronghold_access/update_prices.tower)
keeps the second reference, replaces the first price, writes a saved
number to the third and reads through a new reference. There are no
lifetime annotations. On successful allocation the output is 31, 16, 31.

**What the proof checks.** The Tower generator
[for last use](../../scaffolding/tests/proof_lean_last_write.tower)
retains source slots from the projected rows. It reconstructs pointer
bindings and reads before reducing them to numeric operations.
`Restore.Lifetime.exact` and `fromStart` show that the forward check
against the last write agrees with looking ahead for the remaining reads
of already bound names. A new binding starts with the current stamp.
Both an element copy and a write from a saved number advance the stamp,
even for identical bytes. Only their order matters. The starting offset
can shift when cleanup is explicit. These proof stamps add no runtime
fields.

`keepsWord` and `keepsCopy` preserve the bytes and permission check
for every retained element. `throughout` applies those results at each
store in the checked heap execution. `onLoans` and `link` attach this
fact to the same run that produces the recorded output and releases the
allocation. The projection checks the branch, layout, slot identities,
index bounds, initialization and use of saved values. This covers one
initialized owner, static indices, shared source references and direct
destinations in the supported sequence. Stores through retained
destination pointers and more general control flow still need proofs.
The translation from typed Foundation into the recorded rows, the
primitive semantics, kernels and the implementation of the backends
remain trusted. This is a theorem for a fragment with checked input,
not a certification of every build accepted by the profile.

**Replay.** The isolated build used the same source files staged for
the combined change. Run `ctest -V -R '^tower-proof-(lean-)?(swap-prices|update-prices)$'`
in the proof build. All four registered tests passed in 164.24 s.
Each export checks 367 named theorems without axioms, including the
32-bit and 64-bit projections. Lean's checker and Tower with one and
four workers accepted 4,389 declarations for the swap and 4,468 for
the update. During development I also changed both the rows and their
descriptions to reuse a stale binding or overwrite a still-needed
element. The numeric replay alone accepted those descriptions.
The lifetime check rejected both. The next step is checking a retained
destination through its own write while excluding conflicting readers.

**Qualification of the preceding swap tree.** On `f0620c720` the
tracked hook for tree `10384cb33b5df08abf3c5d93ae765e82dd2d7b75`
reached 900 s as deployment started. Core including sanitizers took
528 s. All 141 native tests passed. Playwright had 227 passes and
one skip in 661 s. The independent previous-price and swap replays
passed in 207.94 s. Keeping the complete suite and using the recipe's
verified inputs reduced the x86 and Wasm differential stages from
416 and 259 s to 38 and 46 s. The retry passed in 783.892 s, including
core in 374 s, bootstrap in 433 s, Playwright in 608 s with the same
counts and deployment verification in 62 s. The hook blocked the
commit when upstream advanced to `55b4d837c`. Integrated that revision
before qualifying the combined work.

### 2026-12-24 · Writing through a retained array reference

**Decision.** A programmer can use the same local pointer to change a
price and restore its old value. In
[write_through.tower](../../scaffolding/examples/proofs/stronghold_access/write_through.tower)
the first address stays usable through both writes. The second price
remains readable. The successful run prints 31, 16 and 31. Neither
the program nor its stored representation needs a lifetime annotation
or an extra runtime field.

**What changed.** The existing driver accepted a copy through an
element pointer but diagnosed a later store of a saved number as a read.
[The array checker](../../scaffolding/stronghold/array_owner.tower)
now checks the actual saved address, its last write, the immutable
number, the generated temporary and the store operand. Only the
destination slot advances to the new version. An earlier alias may
finish its use before the store. Even a store of the same bits excludes
a later use of that alias. The diagnostic follows the original operand
for all four shapes of assignment. Source syntax, ordinary Tower and
the backends are unchanged.

**Formal result.** [The generated proofs](../../scaffolding/tests/proof_lean_last_write.tower)
reconstruct the destination and both forms of source in the physical
Foundation rows. The shorter store through a pointer has three rows.
`renewed`, `renewing` and `exact` show that checking the current stamp
and renewing just the named slot agrees with the specification over
future uses. A future store is a use in its own right. The independent
`Uses` predicate means that some read or write through a slot occurs
later. `exclusive` proves that every previously bound slot for that
same element used later is the writing slot itself. `throughout`
requires this at each retained destination in the actual heap
execution. Other live elements retain their bytes and permissions.
The previous allocation, progress, output and cleanup results apply
to this execution through `onLoans`, `link` and `recorded`.

**Evidence.** The isolated release build and proof build used the
procedure above. Both driver suites passed in 498.90 s. Source and
emitted Foundation gave the expected output for five variants under
both profiles, Graph and Fast on both widths, and native x86-64.
All 100 runs matched. Ten native object pairs had identical text and
text relocation bytes. Three invalid programs failed in both input
forms on both widths before object emission. Seven more changes in
raw Foundation substituted a destination, source, temporary, owner
or assignment. Ordinary Tower compiled all 14 target cases. Stronghold
rejected all 14. These results test the implementation and backends.

The initial six tests covering swap, update and write-through passed
in 414.97 s. After strengthening `throughout` with the explicit
exclusivity result, all four affected export and replay tests passed
in 173.89 s. Each export audited 373 roots without axioms. Lean and
Tower with one and four workers accepted 4,492 declarations each.
A separate kernel check on the write-through export accepted the
original and a second alias with its last use before the write, and
rejected 20 mutations per width. In two controls both the physical
rows and operations changed consistently. A later read or store
through the competing slot still reconstructed and passed the numeric
checks but failed the lifetime check. To reproduce the registered tests
in the proof build, run

```sh
ctest --test-dir build/proofs --no-tests=error -V -R '^tower-proof-(lean-)?(swap-prices|update-prices|write-through)$'
ctest --test-dir build/native --no-tests=error -V -R '^tower-driver-stronghold(-units)?$'
```

**Limits and next check.** The theorem concerns the checked rows of
one initialized contiguous word array with static indices, immutable
local addresses and direct assignments. It trusts the projection from
typed Foundation, primitive semantics and the kernels. Backend lowering
and arbitrary accepted programs remain open. Next extend the same
lifetime result to a call that writes via a pointer, verifying its
arguments and return effects in the caller.

**Previous tree.** On `55b4d837c`, tree
`44b0087da8f4556d007f79e10f33559a1d4d5b7f` reached the 900 s limit with
224 browser passes. All 142 native tests passed. The slowest shader,
desktop compiler and mobile compiler edits took 402, 300 and 204 s.
Kept their distinct behavior and reused verified inputs on the retry.
The full hook passed in 829.954 s, including core with sanitizers in
408 s, bootstrap in 467 s, Node in 517 s with 556 passes and two skips,
Playwright in 649 s with 227 passes and one skip, and local deployment
verification in 63 s. The changed upstream blocked the commit. Merged
`bc9d10554` before qualifying the combined work.

### 2026-12-24 · Returning from a private helper that writes an array element

**Decision.** [Returning to the caller](../../scaffolding/examples/proofs/stronghold_access/return_price.tower)
saves an old price, calls a private copy function, then uses the same
pointer to print the new price and restore the old one. The other price
stays readable. Success prints 31, 16 and 31. The programmer writes
ordinary Tower with a null check and deferred release. This program
already passed the profile. Its proof export used to reject the helper
whenever the caller also wrote back a saved word.

**Scope of the proof.** The [exporter](../../scaffolding/tests/proof_check.tower)
retains both physical argument slots and the complete private
declaration on both layouts. The [lifetime checker](../../scaffolding/tests/proof_lean_last_write.tower)
reconstructs the operands of each call and checks the exact target,
arity, frame size, slot identifiers and body. Its second pass starts
from the owner's initialized locals and reads the caller rows without
the proposed operation list. It derives every destination and source
pair in order, distinguishing numbers, the owner and element addresses.
The final instruction must release the owner. `Protects` consumes that
same list, one pair per call, and ends only on an empty list.

`returns` executes the private rows with a fresh two-argument frame.
It proves the helper gives the caller's heap and action sequence for
that step, produces no output and preserves every saved word binding.
`throughout` supplies this fact together with the exclusive use of
a retained destination and preservation of the other live ranges.
`link` combines the result with the checked trace, including
allocation failure, initialization and release. The proof is about the
projected Foundation instructions. It trusts their extraction, the
primitive model and the checking kernels. Scope is a single initialized
word array with constant indices and a direct private element copy.
Arbitrary helpers, linked machine code, concurrent calls and universal
profile soundness remain open.

**Experiments.** The first signature proof needed the same decidable
predicate as the check. The first independent slot experiment acquired
`propext` and `Classical.choice` through pattern matching. Using the
existing explicit matching setting when emitting the shared caller
initializer removed both. An audit of every registered root remains
mandatory. Neither step changes the compiler, the lifetime rules or the
runtime representation.

**Reproduction and limits.** In the proof build configured for Lean
4.37.0 with independent replay, run

```sh
ctest --test-dir build/proofs --no-tests=error -V -R '^tower-proof-(lean-)?(swap-prices|update-prices|write-through|return-price)$'
```

All eight tests passed in 468.50 s on the isolated proof tree.
The helper, direct write and disjoint element update each have 378
axiom-free roots. The independent Tower checker accepted 4,566
declarations per export at one and four workers. Lean's default
kernel accepted all three exports. Replacing each of the 28 selected
terms of the helper export in turn with expression zero failed at
the changed declaration in both runs. The slot controls cover all
four indexed and retained address combinations, a second reversed
call, invalid slots and cleanup. The altered-record checks include
four competing uses per layout where instruction reconstruction,
argument recovery and numeric checks all pass. Each fails the
permission check.

During isolated development on tree `0dc3a0147` plus these changes,
seven source programs and their emitted Foundation matched expected
output on both profiles in Graph and Fast for wasm32 and x86-64
and in x86-64 native execution. All 140 runs passed and all 14
ordinary and Stronghold object pairs had identical `.text` and
`.rela.text`. Six invalid programs failed before output on both
layouts in both forms. Nine changed Foundation programs built in
ordinary Tower and were rejected before object creation by Stronghold
on both layouts. These comparisons preceded the unrelated conversion
change in `ed3f14986`. The complete local recipe on the reconciled
tree gates publication separately. This is test evidence for the
specified programs.

**Next check.** Prove the same last-use and return guarantees when
the caller can select between a write and a path with no write.
An alias that remains live only on the non-writing path should be
usable there. No later use may silently reuse the overwritten version.

**Previous qualification.** On `bc9d10554`, tree `0dc3a0147` reached
900 s during deployment verification after 227 browser passes and
one skip. The rerun passed those checks but exceeded the Wasm
`recursive_slots` time limit at revision 2 with 1,444,011 ns for
repair and 385,613 ns fresh. The first run after integrating
`ed3f14986` passed the timing check but timed out verifying
deployment. Kept every threshold and distinct compiler edit case and
reused verified inputs. The complete recipe passed on tree
`7aa73f2f0007ad925f4762f667814e2b13f87380` in 793.639 s, including
143 native tests, both sanitizer lanes, bootstrap, Windows and Apple
handoffs, 556 Node passes with two skips, 227 browser passes with one
skip and deployment verification. The site archive matched SHA-256
`d2efeae76e2ae88c29e2b258df056eec81b759f01ec6e8a4457c608812c54254`.
Checked 26 packaged files in 17 Stronghold examples. The matching
commit `f7044e4c2` reached main and Jenkins selected it in build 1048.

### 2026-12-24 · Array references after a conditional write

**Decision.** Keep the permission to use a name only if it survives
both paths. [The example](../../scaffolding/examples/proofs/stronghold_access/branch_price.tower)
saves a second price. On sale it updates the first price. Otherwise
it prints through another name for the first price. That read is
legal in the else block. Moving it below the conditional would read
through an invalidated reference on the sale path. Use the writer
there or take a new address. The checked build needs no lifetime
syntax, permission tests at runtime or user proof.

**Admission.** [The profile](../../scaffolding/stronghold/array_owner.tower)
used to mistake the saved comparison operand for a malformed print.
Check its declaring slot, unsigned less-than operation, word literal,
boolean temporary, both blocks and the declarations and uses within
them. Admit one such comparison inside the non-null arm of a scoped
initialized word array. Its two arms may print through pre-existing
references or store a saved number through them. Nested decisions,
declaring references in an arm and releasing there stay outside the
rule. No change to ordinary Tower, the pointer grammar or code generation.

Each arm starts with the incoming permissions. A write requires a
current name and invalidates the other names for the element within
that arm. At the join a touched element gets the conditional's row
as its new version. Renew only the name common to every arm writing
that element. A path with no write allows the other writer to survive.
If different names wrote it, renew neither. Never change unrelated
elements. The checker initializes two optional writer slots per
element once, records touched elements once and visits only those
elements at the join. No copy of a table per operation or recheck
of the common continuation for every path.

**Proof.** [The last-use rules](../../scaffolding/tests/proof_lean_conditional.tower)
establish that the shared continuation check equals the conjunction
of the two complete path checks. The proof normalizes the validity of
each name at the join. Raw row numbers from distinct paths cannot
establish that two permissions agree. [The writer proof](../../scaffolding/tests/proof_lean_branch_writers.tower)
relates the two tables used for direct arm operations to the version
scan. `tableExact` proves equivalence to the future-use specification
for arbitrary prefixes, supported arms and continuations. The
`certifiedTable` theorem supplies the lifetime premise to `linkFork`.

The exported program check reconstructs every declaration and
operand including the untaken block, comparison, block lengths and
single release. It checks the numeric and address operations on
both paths. The proof reads the saved word from the simulated prefix,
selects the path using unsigned comparison at the target width and
equates its decision, prints and ordered memory events with the
recorded program. For either path, every conforming successful
allocation from the initial heap executes with permissions and
closes that identity through release. On null the body is skipped.
This covers direct branch projections. An abstract helper example
exercises the path specification separately. The concrete branch
proof here requires no helper calls. The semantics, projection,
kernel, and representation assumptions of the preceding entry still
apply. There is no proof of mutable compiler buffers, extraction for
all input graphs, all admitted programs, generated code or concurrency.

**Reproduction.** With the preceding Lean 4.37.0 configuration use

```sh
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --no-tests=error -V \
  -R '^tower-proof-(lean-)?branch-price$'
```

The first audit found a mismatch in the expected theorem order.
Corrected the list and included the observed branch choice and
print counts. The first proof passed with 400 axiom-free roots.
The final writer-table checks passed on both target widths with
413 axiom-free roots and 4,745 declarations per export at one and
four workers. The registered pair took 124.01 s with a full build
active. Changing the second initializer from 31 to 63 also passed.
The decision changed from true to false and the prints from 31, 31
to 16, 16, 63. On each width 42 altered records failed. Three further
edits changed both a physical operand and its claimed use, passing
the address and numeric checks while failing both lifetime checks.
The separate control proof replayed with 911 declarations. Its
equal-output case distinguishes two paths printing the same list.

**Compiler tests.** The isolated compiler needed the repository's
backend CMake include. The first diagnostic trial exposed an unclear
message for an unrecognized address. Fixed it and reran the cases.
The Stronghold and unit drivers passed in 460.84 s. Eight regression
checks for swap, update, write-through and helper return passed in
412.71 s. Seven source programs and their Foundation forms agreed
across both profiles, both interpreters and both layouts in 112 runs.
The first native dump by name selected just the first of three
`.text` sections. Compared the entire x86-64 binaries with `cmp`
and SHA-256. All 14 native executions matched and all seven pairs
were byte-identical. Fourteen invalid programs failed in both
forms on both layouts. Of 26 additional raw edits, ordinary Tower
rejected two uses of an out-of-scope name and compiled 24 objects.
Stronghold refused all 26 without object output. These experiments
used the private-return source before concurrent changes to compiler
body selection and serial visits. Full qualification on the integrated
tree is a separate requirement.


Replacing each of the 35 new proofs and the recorded result with
expression zero independently led to 72 rejections at the changed
declarations, with one and four workers. This tests the checker.
The theorems rely on the unmodified derivations.

**Next check.** Verify a private two-argument transfer inside either
arm, including independent recovery of each argument from the caller
and rejection of stale references after the call. Both arms must be
checked even when the recorded run never invokes the helper.

**Preceding qualifications.** Jenkins 1048 completed `f7044e4c2`
successfully in 1,044.127 s after 1 ms of queue time. Two site
artifacts were listed but both downloads returned 404 twice and
the public receipt named `d9eec2ad2`. Publication remained unverified.

The private helper proof had four cold local timeouts of 900 s.
Three intervening complete runs took 774.928, 810.532 and 788.984 s.
Each lost its base to a concurrent change. Reintegrated each new
revision without discarding the other work. The final cold attempt
on `7edf00602` reached 227 browser passes and one skip while Wasm
differential tests were still running. The slowest compiler edit
tests covered distinct shader, desktop comment and mobile operation
edits. Kept all three and reused the hook's verified build inputs.
The x86 differential stage went from 432 to 40 s, WASI from 336 to
45 s and platform handoffs from 575 to 9 s. The full recipe ran
again on the same staged tree
`7562ab65fa44d70a79d3d8cbe2e9792a0c49e2cc` in 784.511 s.
It passed 144 native tests, ASan, TSan, bootstrap, the platform
and linker handoffs, 556 Node tests with two skips, 227 browser
tests with one skip and local deployment verification. Verified
archive SHA-256
`b507c267a7e11d7c919c689c2d687cda0cf1c96a3e19258e34b5d155388a3505`
and 27 files in 18 Stronghold examples before pushing `1da697755`.

### 2026-12-24 · Calling a private helper in an array branch

**Decision.** [Conditional copy](../../scaffolding/examples/proofs/stronghold_access/branch_call.tower)
uses two existing references. If the second price is below 40, the
caller passes the first as the destination and the second as the
source. Otherwise it reads an alias of the first. A read through
the writer after the branch is safe on either path. A read through
the earlier alias after the branch is rejected even when the input
would skip the write. The reader must use the writer's name or
take a fresh address there.

**Implementation.** The profile validates both references against
the incoming version and any earlier writer in that arm. It then
checks the helper signature, actual operands, bounds and distinct
indices. Only a successful transfer changes the writer table.
A second call sees the effect of the first. The same rule applies
to an untaken arm. No backend change, new user annotation or
runtime permission operation.

**Proof.** [The argument reader](../../scaffolding/tests/proof_lean_branch_arguments.tower)
splits the physical caller rows in declaration order, checks both
arm sizes and uses the earlier independent slot decoder on each
path through release. Each result must equal the ordered argument
pairs consumed by `Protects`. The [program proof](../../scaffolding/tests/proof_lean_conditional.tower)
checks the entire declaration and body of the actual helper, both
arm computations, exclusive writer permissions, the branch choice
and the observable execution. The first experimental reader let
a zero length move rows into the tail. The primary row reconstruction
already detected that discrepancy. Both passes now require lengths
consistent with the operation counts. A changed comparison literal
can leave both sets of arguments unchanged. Row reconstruction and
the decision check cover that change.

The scope is one conditional, one initialized scoped word array
and a private two-argument element copy. Theorems concern the
typed projections with the same representation, extraction,
primitive model and kernel assumptions as the preceding proof.
A successful profile build alone does not replay the proof.
General calls, arbitrary control flow, code generation and
concurrent programs are still open.

**Reproduction.** With the Lean 4.37.0 configuration run

```sh
ctest --test-dir build/proofs -V --no-tests=error \
  -R '^tower-proof-(lean-)?branch-(price|call)$'
ctest --test-dir build/native -V --no-tests=error \
  -R '^tower-driver-stronghold(-units)?$'
```

The isolated build before integration passed all four proof tests
in 181.04 s and both driver suites in 486.96 s. The call, the direct
write and an alternate call program with a literal limit of 20 each
passed with 415 axiom-free roots, 4,769 declarations and independent
replay by Lean and Tower with one and four workers. Both layouts
printed 31 twice on the sale path and 16, 16, 31 with the lower
limit. The argument reader passed 20 controls. On each layout the
final check rejected 58 individually changed records plus two
coordinated changes that passed row, slot and numeric checks but
failed the lifetime check. The control proof had 620 declarations.
Replacing each of 38 proof terms with expression zero gave 76
rejections at the changed declaration over both worker counts.

Six ordinary and checked programs in source and emitted Foundation
agreed on Graph and Fast on both layouts in 96 runs. Twelve invalid
cases failed all 48 builds. Ordinary Tower compiled all 26 altered
raw cases while Stronghold rejected every one before object output.
All 12 x86-64 executions matched, and `cmp` and SHA-256 agreed on
the entire executable in each of six pairs. These comparisons used
the isolated branch inputs, before concurrent compiler selection
and Temporal changes. Times include other work on this host.

**Next check.** Apply the merged permissions to successive decisions
without enumerating paths. Check version freshness when a second
decision follows a write on just one path of the first.

**Previous result.** Jenkins 1053 verified `1da697755` after 2 ms
in queue. It reported SUCCESS in 1,048.258 s with all 144 native
tests, sanitizer checks, bootstrap, 556 Node passes with two skips,
227 Playwright passes with one skip and 298 matching local assets.
Jenkins listed both artifacts. The gateway returned HTTP 404 twice
for each. The public receipt still named `d9eec2ad2`. Publication
remains unverified.

### 2026-12-24 · Using a reference across successive decisions

**Decision.** A second comparison should be allowed to use a value
read after the first branch. [Price changes](../../scaffolding/examples/proofs/stronghold_access/price_changes.tower)
does that without annotations. A call changes the first price to 31.
The next condition sees 31 and restores 16. The saved number still
prints 31. See the [walkthrough](../../scaffolding/examples/proofs/README.md#use-a-reference-after-a-conditional-write)
for edits that exercise the other paths and a rejected read.

**Checker.** [The array profile](../../scaffolding/stronghold/array_owner.tower)
retains the incoming versions, checks both arms independently and
renews a writer only if every arm that wrote the element used that
name. It allocates the two writer slots per element once, on demand.
The first write to an element records its index. Only these elements
are updated and cleared at the join. The next decision sees the
merged versions and no previous writer slots. The comparison itself
never grants permission. No scan of all elements at each join,
enumeration of paths or runtime permission table is required.

**Model.** The [decision proof](../../scaffolding/tests/proof_lean_decision_chain.tower)
covers any finite sequence in this fragment. `walkExact` proves
the forward permission check agrees with requiring the backward
last-use check on every sequence of choices, including paths the
concrete input skips. `throughScopes` keeps common declarations in
scope. `chainSafe` gives execution and permissions through cleanup
for each path under the allocation and layout premises. `canChoose`
constructs the decisions by stepping the value computations between
tests. `onEachRoute` relates projected calls to each path's argument
pairs. `linkChain` also requires independent reconstruction of the
caller rows and actual slot arguments, the helper contract, the
sequence of comparisons, distinct slots and agreement with the
recorded choices, prints and ordered events. The null case skips
the array body.

`checkedJoins` is a conjunct of the recorded result. It connects
each successful forward step to a list of affected elements.
`noteOnce` and `loggingArm` count each written element exactly
once across both arms. `loggedBound` proves the indices are in
bounds. `reuseRows` proves that clearing them makes both slots
empty at every index. The model counts list entries independently
of the order in which the compiler visits different elements. This
is a functional model of the algorithm. The imperative work buffer,
its machine-size arithmetic and the extraction of typed Foundation
are still trusted. There is no general compiler refinement proof.

**Failures and controls.** An early test read fixed slots from a
previous one-branch program. Lean correctly rejected it on this
two-branch program. The fixed negative checks now have separate
rows. The theorem about the program uses its own inputs. The
exporter needed an explicit borrow when reading the comparison
records and a byte conversion when collecting choices. The first
proof of clearing used propositional extensionality. Comparing a
natural count to zero as a Boolean and factoring the range property
removed all axiom dependencies, including those introduced by an
early proof of the bound.

The predicted output for one variant had an extra print. Lean
rejected it and the interpreter confirmed the count. Two additional
variants use different saved numbers that both hold 16. They print
16, 16, 16, 31 on successful allocation. Their second decisions
differ. Replacing either decision by the other fails the trace
check even with identical output. On each width the final control
proof also rejects individual changes at all 168 row positions
and 44 slot positions, 12 further changes to structure, conditions
or cleanup, and four coordinated changes. Each coordinated case
substitutes a stale name in both the physical rows and the
operations. Call recovery, row equality, word scope and bounds
still pass. The lifetime condition fails. The two control roots
have no axioms and replayed in 989 declarations.

**Reproduce.** Use the previous Lean 4.37.0 proof configuration and
the native driver build with `TOWER_DRIVER_TESTS` enabled.

```sh
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs -V --no-tests=error \
  -R '^tower-proof-(lean-)?(price-changes|branch-price|branch-call|return-price)$'
ctest --test-dir build/native -V --no-tests=error \
  -R '^tower-driver-stronghold(-units)?$'
```

The isolated build passed both driver tests in 424.34 s and six
earlier export and proof tests in 367.26 s. The two price change
tests passed in 89.87 s including the proof of the writer list.
Lean reported 449 axiom-free roots. Tower replayed 4,944 declarations
at one and four workers. Lean's default kernel separately accepted
the export. The earlier proof without the list had 436 roots and
4,903 declarations. These times include other jobs.

**Tested behavior.** Ten valid programs each ran on Graph and Fast
on 32- and 64-bit targets, as source and emitted Foundation, under
both profiles. All 160 outputs matched, including all four pairs
of decisions, a third decision, an intervening fresh name and
reversing the transfer. Sixteen invalid programs were rejected in
64 builds. Ordinary Tower compiled 20 altered Foundation programs
for both layouts and Stronghold rejected all 40 before object
output. All 20 x86-64 native runs matched. The complete executables
were byte-identical in each of ten pairs. The focused tests used
an isolated tree before the concurrent check-handler change.
These observations establish neither general backend correctness
nor the cost of arbitrary builds.

**Limit.** This covers saved machine words compared with literal
limits in a single initialized, scoped array. The branches may use
existing addresses. Their local temporaries cannot escape. It
does not cover arbitrary branches, dynamic aliasing, general
loops, concurrency or all programs admitted by the profile.
The kernel, Foundation projection, primitive machine model and
allocation premises remain in the trusted boundary.

**Qualification history.** Tree `1784d01a9` on `1da697755`
contained the first conditional write increment. Its cold run
timed out at 900 s with Wasm differential tests still running.
The 145 native tests and 227 browser passes with one skip completed.
Retained the distinct shader, desktop comment and mobile operation
edits. The identical full recipe with verified build inputs then
passed in 838.614 s. X86 differential fell from 434 to 41 s,
WASI from 338 to 50 s, platform handoffs from 584 to 9 s. The
hook correctly blocked the commit because main advanced. Preserved
both journal additions and compared the remaining patch byte for
byte on `1dfc39426`. The new qualification includes all three
increments.

**Next check.** Prove the last-use rule when a name is introduced
inside a branch and used only there. Ensure an arm-local declaration
can neither escape into the join nor authorize another path.

### 2026-12-24 · Ending a reference inside a branch

**First version.** The original [local price](../../scaffolding/examples/proofs/stronghold_access/local_price.tower)
example changes the first price on one path, takes its address there and
prints through the new name. The other path takes its own address.
After the join the original writer still works. Changing the limit
from 40 to 20 selects the other path. With successful allocation,
the two prints change from 31 and 31 to 16 and 16.

**Checker.** The old profile rejected the declaration. The
[array check](../../scaffolding/stronghold/array_owner.tower)
now accepts an immediate print through a fresh reference inside
either arm. It validates the owner, constant index, initialized
array, load and print. The frame records five distinct declarations
in six Foundation rows. Only the incoming names can reach the
other arm or the join. Reading through a fresh reference cannot
make a stale name current. This uses the existing syntax and
emits no lifetime operations in the executable.

**What is proved.** The [physical reconstruction](../../scaffolding/tests/proof_lean_last_write.tower)
checks the owner, the declared slot, all intermediates and the
printed value. The [argument decoder](../../scaffolding/tests/proof_lean_branch_arguments.tower)
counts six Foundation instructions for this operation. The value
semantics performs an actual array read. The permission check can
advance past those rows without remembering the name.
In the [branch proof](../../scaffolding/tests/proof_lean_conditional.tower),
`closeRead` proves equivalence to binding, reading and dropping the
fresh name for any valid permission state and any continuation.
`savedConflict` rules out reviving an old reference. `laterUse`
requires a new binding before any later use of the slot as a
reference. Alone this still leaves a premise about reuse of slots.

`rowSlots` extracts the range of declaration positions from
successful reconstruction. `apartAppend` combines ranges using
the checked frame's injective mapping from positions to slot IDs.
The IDs need not increase. Every later reference binding in that
range would have to be the very same operation as the local read,
which is impossible. `closedFork` and [`closedChain`](../../scaffolding/tests/proof_lean_decision_chain.tower)
derive `ClosedReads` for every path, including choices never taken
by the recorded run. Both linked theorems require this result even
before choosing a successful allocation. Output and event equality
are checked for the actual choices.

**Reproduce.** Use the preceding Lean 4.37.0 and LLVM 19 setup.
The ordinary suite includes the export. The Lean suite also checks
the terms with the independent Tower checker.

```sh
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs -V --no-tests=error \
  -R '^tower-proof-(lean-)?(local-price|branch-price|branch-call|price-changes)$'
ctest --test-dir build/native -V --no-tests=error \
  -R '^tower-driver-stronghold(-units)?$'
```

**Results.** The local pair passed in 88.64 s, the pair for
successive decisions in 92.44 s and four earlier branch tests in
175.65 s. The two native drivers passed in 395.32 s. These are
elapsed observations under load. The single decision and private
helper examples each yielded 436 axiom-free roots and 4,834
declarations. The successive decision example and a variant with
three short borrows each yielded 473 roots and 5,012 declarations.
Replayed at one and four workers and with Lean's default kernel.
The Tower checker rejected 57 individually replaced proof terms
in the local export and 38 in the successive decision export at
the altered declaration with both worker counts.

**Controls.** Ten scope controls are in the exported proof.
In separate checks for each width, altering each of 124 physical
entries or 34 slot IDs in the local example failed replay. The
two-decision variant rejected changes at all 172 entries and 46
slot IDs. Replacing either the next comparison's source or the
final read with any of the three branch-local names kept the
decisions and the three printed prices identical. Each of these
six substitutions failed the independent slot walk, reconstruction,
scope, permission and combined checks. The original control
incorrectly expected slot recovery to succeed. The walk already
discards branch-local slots at the join. After separating the
assertions, both kernels verified the stronger negative result.

**Tested behavior.** Nine valid programs matched in 144 Graph and
Fast runs across source and raw Foundation, both profiles and both
word widths. Nine pairs of native x86-64 executables matched byte
for byte. The example emits the same Foundation in both profiles.
Thirteen invalid or unsupported programs failed 52 profile builds.
Twenty raw Foundation variants compiled in ordinary Tower and
failed all 40 Stronghold builds. For six additional edits naming
a local after its branch, ordinary name resolution already stopped
all 24 builds across profiles and widths. These are scope tests,
separate from the proof about slot numbers.

**First limit.** This version covered one immediate print per fresh
address in the two arms of the existing array comparison. A second
print through that same name failed. The proof
relies on extraction from typed Foundation, the modeled machine,
allocation and layout premises, and the proof kernels. The general
compiler-to-model connection, backend correctness and unrestricted
memory safety and race freedom remain open.

**Earlier qualification.** Runs on `1dfc39426` hit the 900 s
limit during deployment verification and then the Wasm timing
limit on recursive_slots revision 2. The latter measured 890,357 ns
against 847,082 ns allowed. Preserved both failures. Integrated the
concurrent serial operand change and both journal additions on
`6483ce706`. The first full build on that base timed out after
227 browser passes and one skip. With verified build inputs the
identical tree `a45e5d34e` passed the complete recipe in 812.927 s.
Verified the archive and all 30 files in 21 examples before pushing
`382ccb110`. No timing threshold or test coverage changed.

**Next check.** End the local borrow after its last read when a
name has more than one use. Preserve the rule against use of the
old name after a conflicting write or outside the branch.

### 2026-12-24 · Ending a local borrow at its last consecutive read

**Decision.** A second print through the same local name failed
the first implementation. The [editable example](../../scaffolding/examples/proofs/stronghold_access/local_price.tower)
now prints through `updated` twice. With successful allocation
it prints 31 three times, including the read through `first` after
the branch. Lower 40 to 20 to see 16 twice. Move the store after
the two reads and `first` can write again. A load through the old
name after that store fails. The diagnostic marks the later use
and suggests using the writer or taking a fresh address.

**How it works.** The [checker](../../scaffolding/stronghold/array_owner.tower)
consumes a nonempty sequence of consecutive loads and prints through
the same declared pointer. For each one it checks the pointer
temporary, the load from that temporary and the operand of the
print. The frame tracks every temporary once. A closed name keeps
a diagnostic marker in the existing frame table. It has no entry
in the list of available references. No proof syntax, lifetime
annotation, runtime counter or extra generated instruction is
required. Ordinary Tower still accepts its original pointer grammar.

**What the proof establishes.** The [projection](../../scaffolding/tests/proof_lean_array_contract.tower)
records the declared slot, element index and number of additional
reads. Zero additional reads still requires a real first load.
For `k` additional reads the [physical reconstruction](../../scaffolding/tests/proof_lean_last_write.tower)
requires the actual declaration slots and every operand, with
`5 + 2*k` declarations and `6 + 3*k` Foundation instructions.
Each extra read contributes eight entries to the flat encoding.
`throughout` follows a separate machine step and output for
each read, including those with equal values.

For arbitrary counts and valid incoming permission states,
[`scanReads` and `closeRead`](../../scaffolding/tests/proof_lean_conditional.tower)
advance the row by exactly that instruction count. The outer
names and write versions on return are unchanged. The proof
uses the actual fresh name, a valid element index and any
continuation. [Successive decisions](../../scaffolding/tests/proof_lean_decision_chain.tower)
preserve the saved numbers in scope. Closed names remain excluded
from future uses on every path. This last fact uses the checked
frame's distinct slots. The `--record-bindings` proof separately
links the executed path to its observed values and events.

**Checks.** The first audit rejected `extraCount` because using
`List.length_append` introduced `propext`. Counting the eight
entries by reduction and induction removed that dependency.
The two layout exports together for the example yielded 440
axiom-free roots and 4,852 declarations. A second example with
two decisions, using two, three and four local reads in separate
arms, yielded 478 roots and 5,031 declarations. Lean's default
kernel and the Tower checker with one and four workers accepted
both exports. Both worker counts rejected each of 20 replaced
proof terms for the first export and 16 for the second at the
altered declaration. The two native driver tests passed in
306.38 s. The registered local example and its proof passed
in 3.55 s and 84.21 s respectively under concurrent load.

For each width, kernel checks rejected changing each of the 132
physical entries or 36 slot IDs in the first example. They also
rejected changing the repeat count, dropping a load, using the
first result for the second print and replacing the source with
an existing reference. In the second example, changes to each of
220 physical entries and 58 slot IDs failed, as did all six
substitutions of a local into the next test or the final read.
Those six preserved the decisions and all seven printed values.
A separate test initially addressed a nonexistent field of a
decision. Only the corrected proof using the `no` arm passed.

**Behavior under test.** Twelve programs, including sixteen
reads through one local, matched in 192 interpreter executions
across source, Foundation, Graph, Fast, both profiles and widths.
All twelve pairs of x86-64 executables matched byte for byte.
Fourteen invalid or unsupported cases failed all 56 Stronghold
builds with no object. Sixteen of these builds identified the
closed name at the later use. Ordinary Tower accepted 31 further
Foundation edits. On each target Stronghold rejected 29 of them.
The initial expectation that all 31 must fail was wrong. Two
edits replace the second read with a valid read through the
writer or the other element's reader. Both are legal programs
in their own right. The unchanged evidence fails for each edit
even though all three prices are 31. The two revised programs
matched in 16 additional interpreter runs and both pairs of
ordinary and Stronghold objects matched on each target.

**Reproduce.** Use the preceding LLVM 19 and Lean 4.37.0 setup.
The regular driver cases exercise the read, write, fresh read and
the invalid use on an untaken path in both source and Foundation.

```sh
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs -V --no-tests=error \
  -R '^tower-proof-(lean-)?(local-price|price-changes|branch-price|branch-call|return-price|write-through|previous-price|swap-prices|update-prices)$'
ctest --test-dir build/native -V --no-tests=error \
  -R '^tower-driver-stronghold(-units)?$'
```

**Qualification history.** Jenkins 1056 passed on `382ccb110`
in 1,035.828 s after 1 ms in the queue. Its artifact links gave
HTTP 404 and the public receipt identified `d9eec2ad2`. Site
publication remains unconfirmed. The first local run for the
single-read version reached the 900 s limit during deployment
verification. Verified build inputs let the same tree `4768b5bf6`
pass in 808.433 s with 148 native tests, 227 browser passes and
one skip. The hook refused to commit after upstream changed.
Integrated the concurrent byte-span and journal changes on
`4bf189299` before qualifying both increments together.

**Limits and next check.** This result covers consecutive prints
from an initialized word of one scoped allocation. It trusts
extraction of typed Foundation, modeled allocation and layout,
the checking kernels and the implementation of the build profile.
There is no general proof yet that all accepted programs have
safe lifetimes or that machine code refines the model. Next let
a shared read of another element intervene between two uses of a
local name. Keep a write to the borrowed element between those
uses illegal. Keep testing the untaken path.

### 2026-12-24 · Reading through two names inside a branch

A programmer should be able to read a local reference, check a
second price, then read the local again. This used to fail on
the final read in [local price](../../scaffolding/examples/proofs/stronghold_access/local_price.tower)
because a print through a different name ended the loan. This
increment allows a group of shared reads. The first read still
uses the new name. Further prints can use that name or any
live incoming reference. The programmer writes no annotations.

**Build check.** The [array checker](../../scaffolding/stronghold/array_owner.tower)
visits the typed move, load and print for each read. For an
incoming reference it also checks the declaration identity,
the last write on entry and the writer on this arm. A call,
write or new declaration closes the group. Only a diagnostic
marker survives. A subsequent use of the closed reference fails
on its operand, including on an untaken path. A new reference
cannot revive an incoming alias invalidated by a previous write.

**What the kernels check.** The [exporter](../../scaffolding/tests/proof_lean_array_contract.tower)
records the slot and element index for each further read. The
[physical model](../../scaffolding/tests/proof_lean_last_write.tower)
reconstructs eight instruction entries per read. In the reverse
direction `readSources` consumes the count and encoded rows.
It follows the move into the load and the loaded word into the
print. It recovers the element through the current name table.
`readSourcesExact` proves that decoding the rebuilt rows
returns all the recorded pairs and the untouched remainder.
`uniqueSources` proves that for the same names, frame map,
start and count, two valid reconstructions of the same stream
must agree on every pair and on where the remainder begins.

The [branch proof](../../scaffolding/tests/proof_lean_conditional.tower)
requires that recovery for every group on a checked path.
`interleave` and `closeMixed` connect the explicit creation,
reads and retirement of the fresh name to the outer permission
scan for any valid incoming versions and any continuation.
Each use of the local advances the row number. Every read of
an incoming reference remains in the scan in its original
position. `mixedConflict` shows that a stale incoming reader
anywhere in the group prevents success, even if the stored
word is unchanged. The word execution includes every read.
A stale name cannot become a valid source just because the
output happens to agree.

**Checks and corrections.** An initial proof of the recursive
read case omitted the next element index. The proof of later
uses also needed to remove the prefix before discharging the
local reads. Lean rejected both applications. Passed the index
explicitly and used the prefix lemma at the original suffix.
For the decoder, an explicit check of load and print operands
allowed the proof to reduce the equal case without an axiom.
Kept the checks for consecutive reads as separate controls.

The complete single-decision export checked 449 axiom-free
roots in 4,876 declarations. The two-decision export checked
487 in 5,055. Both passed Lean 4.37.0 and the Tower checker
with one and four workers. The first example checks each
of 140 instruction entries and 38 slot IDs on each target
by changing one at a time. It also replaces the middle
reader by the writer or the fresh name. Both replacements
produce 31 four times. Both fail with the old evidence and
pass with matching new evidence. The second example changes
each of 228 entries and 60 IDs per target. Substituting each
of three local names into the next comparison or the final
read preserves the decisions and all eight printed values.
All six substitutions fail the scope and program checks.

**Behavior under test.** Thirteen programs matched in 208 runs
across source, raw Foundation, Graph, Fast, ordinary Tower,
Stronghold and both target widths. One alternated 33 reads.
Each pair of x86-64 executables matched byte for byte. Twelve
invalid or unsupported cases failed all 48 checked builds
without objects. Twenty identified a closed borrow and eight
identified an earlier write through another name in the same
arm. Of 27 further Foundation edits accepted by ordinary
Tower, 25 failed checked builds on each target. The two legal
rebindings above matched the ordinary objects on both targets
and matched in 16 further interpreter runs. The two native
driver tests passed in 391.70 s under concurrent load.

**Proof mutations.** Replaced 26 individual terms for the
single decision and 14 for the pair. Both worker counts rejected
all 40 at the altered declaration. The cases include the decoder,
uniqueness, stale reader, joins and slot separation.

**Earlier qualification.** On `4bf189299` the first combined
version hit the 900 s limit after Playwright. Reusing verified
inputs, the same tree `c1bed8ccb` passed in 815.571 s. The hook
blocked the commit after main advanced. The next full run on
`4cfebe2a0` reached the 900 s limit after 227 browser passes
and one skip. Reconciled the new argument checks in `f035e7060`
and both journal entries before qualifying this extension.

**Reproduce.** Use the source and proof builds above, with LLVM
19 and Lean 4.37.0. The ordinary and checked versions of the
example have the same Tower source. Only the checked version
requests the profile. Replay both target projections offline.

```sh
sample=scaffolding/examples/proofs/stronghold_access/local_price.tower
build/native/towerc "$sample" --profile stronghold --interpret
build/native/towerc "$sample" --profile stronghold --interpret-fast
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs -V --no-tests=error \
  -R '^tower-proof-(lean-)?(local-price|price-changes|branch-price|branch-call|return-price|write-through|previous-price|swap-prices|update-prices)$'
ctest --test-dir build/native -V --no-tests=error \
  -R '^tower-driver-stronghold(-units)?$'
```

The mixed example and its proof passed the focused pair in
219.29 s under concurrent load. The driver combines an
intervening read with a later write and a fresh borrow. It
also checks stale reads in untaken code from both source and
Foundation. The earlier consecutive-use case remains in the
same positive test and the closed-name rejection.

**Limits and next check.** These theorems describe the exported
Foundation model for initialized words in a single allocation.
They rely on correct extraction of the typed graph and layout,
modeled memory primitives, the build checker and the proof
kernels. Optional replay does not establish soundness for every
profile build or validate machine code. A local reference still
cannot survive a write to a different element. Next distinguish
that disjoint case from a conflicting write. Keep both arms
checked and use the original writer when a later read requires it.

### 2026-12-24 · Keeping a shared array reference across a disjoint write

[Local price](../../scaffolding/examples/proofs/stronghold_access/local_price.tower)
now swaps 16 and 31. It reads through a new reference to element 0,
assigns a saved number through an earlier reference to element 1,
then reads both again. The change to element 1 is visible. The
reference to element 0 still works without any annotation. Changing
the assignment to go through `first` instead rejects the later use
of `updated`, even for a write of 31 back to 31. The
[walkthrough](../../scaffolding/examples/proofs/README.md#how-long-can-i-use-a-reference-created-inside-a-branch)
shows both fixes. Using the writer printed 31, 31, 16, 31, 16.
Delaying the assignment printed 31, 31, 31, 31, 16.

**Why the old check failed.** A write used to close the local
read group regardless of the destination. The
[array checker](../../scaffolding/stronghold/array_owner.tower)
now checks the incoming reference and the earlier writer on this
path. It compares array indices, never the contents of the two
words. For a different index it checks the whole typed assignment,
including the saved number's declaration, then updates the same
writer table used at the join. A write to the borrowed element
closes the group before the assignment. A later read must use
the writer or a fresh address. This works for either branch,
including a branch that will never execute in the example.
A call or new declaration still closes the group.

**Which bytes the proof protects.** The
[projection](../../scaffolding/tests/proof_lean_array_contract.tower)
keeps an ordered list of loads and stores. Each store records
the destination pointer slot, the saved scalar slot and the
element index. [Reconstruction](../../scaffolding/tests/proof_lean_last_write.tower)
checks the declarations and operands. A load accounts for eight
encoded entries and a store for ten. Both occupy three Foundation
rows and two temporary slots. Given the name table, starting
position, frame map and count, `decodeBody` and `uniqueBody`
recover each operation and the exact unconsumed suffix.
`expandedVisits` and `throughout` retain the incoming readers and
each writer's exclusive permission in execution order.

The [version proof](../../scaffolding/tests/proof_lean_conditional.tower)
shows when a shared name survives each access and a whole sequence.
`acrossExact` relates the full scan with the fresh name to the
outer scan plus a check that uses precede an invalidating write.
It holds for every valid incoming state and continuation.
The [execution proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower)
derives that state from the checked prefix. For each store with
a later use of the local reader, `liveStore` puts the borrowed
element in the protected set, proves the indices differ and
establishes containment, disjoint permissions and byte preservation.
`reachWrite` locates that store, its initialized source and the
rest of the computation within the same run. `storeInRun` and
`throughRelease` tie this property to the initialized allocation
and the run that closes it. Both the single branch and the
[decision chain](../../scaffolding/tests/proof_lean_decision_chain.tower)
carry this property on all checked paths and the recorded outcome.

**Evidence.** Lean 4.37.0 reported no axioms for all 470 roots in
the swap export and 508 roots in a two-decision variant. Lean's
export checker and Tower with one and four workers accepted
4,955 and 5,134 declarations respectively. The variant reads the
new second price into `now`. If `now < 20` it takes a fresh address
of element 1, prints through it before and after `*first = old;`,
then prints both prices after the join. The other path does the
same with element 0 and `*second = old;`. Lowering the first
limit to 20 exercises that path. Both variants matched on both
interpreters, profiles and widths in 16 runs.

Changing each encoded entry and slot ID separately failed the
original checks on each target. The swap has 167 entries and 45
IDs. The two-decision example has 269 and 70. Changing a writer
and its evidence together to conflict with a later read failed
even on the unselected path. A legal different source or reader
needed matching new evidence. Earlier attempts to derive
`throughout` from an unexpanded tail and to reuse a prefix
equality after case analysis failed in Lean. Rewriting the
visits of the expanded tail and using the reduced equality fixed
those applications. A manual export with short names failed.
Using the fully qualified names from Lean's axiom audit fixed
the replay. The registered audit requires each new result.
Replacing 22 individual proof terms in the swap and 10 in the
chain led to 64 rejections at the changed declaration across
the two worker counts.

**Compiler tests.** Thirteen source programs matched across
208 executions through source and raw Foundation, Graph and
Fast, ordinary Tower and Stronghold, x86-64 and wasm32. One
alternated 24 stores between uses of a live reference. All 13
pairs of x86-64 executables matched byte for byte. Fifteen
conflicting or unsupported programs failed all 60 checked
builds without objects. Thirty-four additional Foundation
edits compiled in ordinary Tower. Stronghold rejected 32 on
each target. The two legal edits matched the ordinary objects
and outputs in 16 more runs. Both driver suites passed in
182.11 s. The positive driver still exercises mixed and
consecutive reads, a same-element write after last use and
a fresh borrow. It now also changes a different element.
A negative case checks that the grouped store invalidates
another alias at the join from both source and Foundation.

**Reproduction.** Use the build and proof commands in the
[preceding entry](#2026-12-24--reading-through-two-names-inside-a-branch).
With a native build, run the editable example as follows.

```sh
sample=scaffolding/examples/proofs/stronghold_access/local_price.tower
build/native/towerc "$sample" --profile stronghold --interpret
build/native/towerc "$sample" --profile stronghold --interpret-fast
build/proofs/tower-proof-check scaffolding --record-bindings "$sample" > LocalPrice.lean &&
  lean LocalPrice.lean
```

The preceding increment `6c7751202` passed the complete local
recipe in 774.149 s on tree `d0f91ad40` and Jenkins #1064 in
1,049.091 s after a 6 ms queue wait. Its separate 18 proof
checks passed in 778.41 s. Jenkins listed the artifacts but
the download gateway returned HTTP 404 twice and the public
receipt still named `d9eec2ad2`. Publication remains unverified.

**Boundary and next step.** The new result covers exported
Foundation for initialized word arrays with known indices.
It trusts the typed extraction, layout, primitive model and
proof kernels. Ordinary profile builds still trust the checker.
The optional proof does not verify the backend or arbitrary
admitted programs. Next keep a reader across a call whose
checked write affects a different element, with the same
protection against an alias used after the join.

### 2026-12-24 · Keeping a reference across a private copy call

[Borrow two prices](../../scaffolding/examples/proofs/stronghold_access/branch_call.tower)
now passes a reference created inside the branch to the helper.
The program still uses ordinary Tower syntax. The caller reads the
offer before and after the helper writes a different price. The
[walkthrough](../../scaffolding/examples/proofs/README.md#how-long-can-i-use-a-reference-created-inside-a-branch)
also shows how to resolve a conflicting borrow.

```tower
var offer = &prices[1];
print(*offer);
copy_price(first, offer);
print(*offer);
```

**Decision.** Reuse the existing checked two-pointer private helper
and infer the two arguments' permissions from the typed Foundation
rows. The helper must read the source, write the destination and
return without retaining a pointer. The caller cannot assert these
effects. The same [arm check](../../scaffolding/stronghold/array_owner.tower)
now handles calls with and without a local reader. It verifies both
argument declarations, their order, the callee and the live source
before updating the writer table. A local can supply the shared
source. The destination must be an existing writer to a distinct
element. A write to the borrowed element ends that local borrow.
Another use through the old name then fails, even on an untaken
path. A write through an incoming name still affects permissions
after the join. The helper adds no runtime borrow checks.

**Proof.** The [exporter](../../scaffolding/tests/proof_lean_array_contract.tower)
records both physical argument slots and both indices. In
[the permission scan](../../scaffolding/tests/proof_lean_last_write.tower)
a call contributes a source read followed by a destination write.
The first visit consumes zero rows and the second consumes all
three Foundation rows. `decodeBody` recovers both slots from the
caller using the actual slot map and rejects mismatched operands
or a different call target. `expandedVisits` relates the remaining
readers and permissions of the outer scan to the expanded steps.
The inner scan still checks the local name. The expansion is used
for the permission proof only. The physical row count and the
arguments passed to the callee are checked separately.

In [the execution proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower),
`callInRun` finds the intervening call in the execution of the
chosen path. It recovers its input and output machines, the value
copied, the execution of the helper body, and the continuation
with the caller's original word bindings. When the reference has
a later use, the destination excludes the live element. Its bytes
are unchanged and the intervening actions preserve its read
permission. A later use as a helper argument alone counts. The
store theorem now covers such a later use, too. `throughRelease`
carries both conclusions into the one-decision and
[multiple-decision](../../scaffolding/tests/proof_lean_decision_chain.tower)
results. The recorded path includes cleanup. The proof holds
under the model's allocation, layout and execution premises.

**Checks.** The previous checker rejected the three safe cases
along with five unsafe ones on both widths from source and
Foundation. In the trial all 24 safe runs across both interpreters
matched ordinary Tower. The 40 unsafe runs stopped without output.
Ordinary Tower accepted 25 edited Foundation inputs on each width.
The profile blocked 22 on each width, including altered helper
bodies, stale arguments and missing or duplicate cleanup. The
three legal changes produced identical Foundation and passed all
24 interpreter runs. The [driver cases](../../scaffolding/tests/driver_stronghold.tower)
include a call-only final use after a disjoint assignment, a
same-element conflict on an untaken path, and a stale argument
passed after the join. The two driver tests passed after the
compiler-resource update in 214.25 s. On source and Foundation
the four walkthrough variants matched their expected output in
64 runs, and the two conflicting variants failed in all 16 runs.

| Program | Lean axiom-free roots | Exported declarations |
| --- | ---: | ---: |
| Offer and conditional copy | 479 | 4,978 |
| Calls through two different names for one element | 479 | 4,978 |
| Two decisions with two calls and a direct restoration | 517 | 5,158 |

Lean's default kernel and Tower's independent checker accepted all
three exported streams. Tower's one- and four-worker reports agreed.
Replacing each of 23 theorems in the two-call stream with the
natural number zero gave 46 rejections at the changed declarations.
For each width I changed each of 148 caller entries, 39 physical
IDs, 13 callee entries and three callee IDs separately. The
unchanged claim failed in every case. Three coordinated source or
read changes between two live names for the same element passed.
The corresponding one-sided edits failed. The
[registered controls](../../scaffolding/tests/proof_lean_conditional.tower)
include stale references, wrong slots, missing helper bodies and
a changed target.

**Reproduction.** In the native and Lean-enabled builds used
above, run the following. The optional registered test checks
the axiom list and replays the export in both worker settings.

```sh
sample=scaffolding/examples/proofs/stronghold_access/branch_call.tower
build/native/towerc "$sample" --profile stronghold --interpret
build/native/towerc "$sample" --profile stronghold --interpret-fast
ctest --test-dir build/native --output-on-failure -R '^tower-driver-stronghold(-units)?$'
ctest --test-dir build/proofs --output-on-failure -R '^tower-proof-(lean-)?(local-price|branch-call|price-changes)$'
```

**Qualification history.** The store-only trial on `6c7751202`
timed out locally after 900 s. With `18e0abd8d` the first run
reached deployment verification at the limit. Reusing verified
inputs on that exact tree (`3250f3fed`) completed the full recipe
in 813.082 s, with 227 browser passes, one browser skip and all
298 site assets verified. The hook's final index check encountered
a concurrent Git lock. The index matched afterward, but main had
already advanced again. I kept the work uncommitted, combined
the store and call changes on `3d412ca59` and disabled optional
Git locks for read-only status checks. Neither partial run nor
the earlier passing result qualifies this new tree. The slowest
browser tests exercised distinct first edits. All remain in place.

**Limits.** The whole-profile safety claim is open. The normal
build still trusts the compiler's typed checker. Replay assumes
faithful extraction, target layout, primitive operations and the
proof kernels. It does not establish backend correctness. The
new rule handles initialized word elements at known indices and
one verified helper shape. A local borrow must still begin with
a read. Next allow a helper argument as the first use of a fresh
shared reference, preserving its exact source identity, last
use and the same post-branch checks.

### 2026-12-24 · A helper can be the first and only reader

[Check the new price](../../scaffolding/examples/proofs/stronghold_access/price_changes.tower)
now passes a fresh branch-local reference straight to the existing
private copy helper. The helper reads it once. The next decision
reads the price written through `first` and restores the old price
if necessary. There is no extra print, copy, lifetime annotation
or programmer proof.

```tower
var offer = &prices[1];
copy_price(first, offer);
```

**What changed.** The [checker](../../scaffolding/stronghold/array_owner.tower)
still requires the new name to supply the first read. A helper call
must pass it in the source position to a checked private body. An
older name for the same element is insufficient evidence. The
[projection](../../scaffolding/tests/proof_lean_array_contract.tower)
separates the three declaration rows from the list of accesses and
records only actual prints. The list must start with a load or call
using that name and index. The previous model implicitly prepended
a read, which would change the trace of a call-only borrower.

**Mechanized.** In [the scan](../../scaffolding/tests/proof_lean_conditional.tower),
`firstBound` obtains the new reference's bound from the real first
instruction. `acrossExact` opens the slot at the end of its three
declaration rows. The proof checks the whole body in the extended
environment before hiding the local name from the caller.
[The execution theorem](../../scaffolding/tests/proof_lean_borrowed_writes.tower)
`callInRun` now covers every call in such a body. It no longer needs
a later read as a premise. For a first call it identifies the exact
local source. It proves that the destination is compatible with
the source and the caller's live permissions together, the source
bytes survive the copy, and the checked helper returns to the same
caller bindings. The separate guarantee for a local name needed
again after a disjoint write remains in force. These statements
are about executions of the modeled instructions in `KeptInRun`.

**Failure caught by replay.** A trial with the old
[arm decoder](../../scaffolding/tests/proof_lean_branch_arguments.tower)
failed `forkCheck` and `verifyChain` on both target widths. The
decoder had coupled the declaration to a following print. It now
parses the declaration alone, then consumes the next three rows as
their own operation. Row reconstruction, source identity, argument
order, callee checks and scope checks still apply. The previous
tests for a print preceding the call are retained.

**Tested behavior.** Five valid programs used a helper as the
first reader. With the earlier rule, all 20 combinations of
source or Foundation and native or wasm32 layout were rejected.
With the new checker, 40 runs across both interpreters matched
ordinary Tower. All 56 negative runs stopped before printing.
They cover an older alias substituted for the first use, a stale
alias after the join, a later invalidated reader on either a taken
or untaken path, an overlapping destination, a reversed helper
body and a local reference passed as a writer. The registered
driver also checks a fresh helper-only read in one arm and a
second use in the other. A first driver run lacked the test
executable. After building `tower-driver-tests`, both registered
drivers passed in 191.84 s on `088eaa640` plus these changes.

**Replay.** For the helper-first and helper-only callers, Lean
4.37 reported 480 axiom-free roots per export. The Lean kernel
accepted each exported stream. Tower checked all 4,983 declarations
in each with one and four workers. For the first caller, the two
layouts each checked a 122-number row stream and 33 identifiers.
Changing each number individually, redirecting the first source
in both the proposal and the rows to a same-element alias,
swapping arguments, or removing the call failed reconstruction.
Changing a later read to a valid alias in both records succeeded.
The test also altered each of the helper's 13 row entries and
three identifiers. Replacing each of 11 proof terms with an
unrelated proof yielded 22 rejections at the changed declaration
across the two worker counts. The six registered export and replay
tests passed in 277.83 s. The two-decision example reproduced the
focused export exactly, with 518 axiom-free roots and 5,163
declarations checked by Tower.

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native --output-on-failure -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs --output-on-failure -R '^tower-proof-(lean-)?(price-changes|local-price|branch-call)$'
```

**Qualification.** The previous combined trial on `3d412ca59`
passed 18 optional proof tests in 1,117.65 s. Its required local
recipe reached the 900 s deadline after 214 browser passes,
148 native language passes and a passing bootstrap comparison.
No commit or receipt. The longest browser cases covered shader
emitter, comment and operation first edits. Preserve all three
and share setup wherever the initial state permits. Main advanced
to `088eaa640` before retry. Rebuilt both proof and native tools
on the new base and checked that the three trial exports remained
byte-identical before correcting the decoder.

**Scope.** The compiler's admission check is still trusted by
ordinary builds. Replay additionally depends on extraction from
typed Foundation, target layout and the proof kernels. The new
theorem covers a private copy helper and one scoped allocation
of initialized words. It does not prove arbitrary callees,
escaping references, concurrency or the backend. The next gap
is inferring the first use when an independent operation or a
second declaration comes between a borrow and its first read.

### 2026-12-24 · Keeping a borrowed price until its first use

[Swap two prices](../../scaffolding/examples/proofs/stronghold_access/local_price.tower)
can now finish the swap before it reads through `updated`. The
programmer writes ordinary Tower and supplies no proof or lifetime.

```tower
*first = sale;
var updated = &prices[0];
print(*second);
*second = old;
print(*updated);
```

The previous check insisted that the next operation use the new
address. It rejected a read of element 1 here even though
`updated` points to element 0. In the
[arm check](../../scaffolding/stronghold/array_owner.tower) a reader
now carries its declaration, element and a bit recording whether
it has been read. Follow the same forward scan until the first read.
A preceding load or assignment must use another element. For a
private copy, check both the source and the destination. Keep every
intervening write in the existing branch and join checks. The scan
adds constant state for this reader and no program instructions.

**Mechanized.** In the [projected check](../../scaffolding/tests/proof_lean_last_write.tower),
`firstSource` tests actual slot and element identity.
[The reconstruction proof](../../scaffolding/tests/proof_lean_conditional.tower)
derives an independent prefix and an actual first use. It recovers
the bound from that use and identifies the new source at the first
helper call that touches the element. In particular, after other work
a helper cannot supply the old alias in place of the new source.
These checks apply to both arms.

In the [execution proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower)
`enterBlock` splits one `Executes` derivation at the declaration
and again at the first use. `keptUntil` relates every byte of the
element in those two states. `firstEffect` connects the saved word to
the next printed value or the destination in the actual helper return
state, even if a later operation overwrites that destination.
`waitingInRun` combines the results. The branch and decision chain
proofs include it through `throughRelease`. The prefix has arbitrary
length in this model. There is no premise that the final output
contains the original word.

**Evidence.** Used the checked-in Linux x64 bootstrap, LLVM 19,
Lean 4.37.0, leanexport and Tower's replay checker. With native and
proof builds configured as in the previous entry, run

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native -j2 --output-on-failure -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs -V --output-on-failure -R '^tower-proof-(lean-)?(price-changes|local-price|branch-call)$'
program=scaffolding/examples/proofs/stronghold_access/local_price.tower
build/native/towerc "$program" --profile stronghold --interpret
```

The two driver tests passed in 201.64 s. The six registered checks
passed in 282.13 s. The swap printed 31, 31, 16, 31 and 31 on the
successful allocation path. Its proof and the helper example each
replayed 488 axiom-free roots and 5,003 declarations. The two-decision
example replayed 526 roots and 5,183 declarations. The
[driver regression](../../scaffolding/tests/driver_stronghold.tower)
also calls the helper on two other elements before lending the
waiting reader and checks an equal-value write on an untaken path.

In a separate local matrix the previous compiler rejected all six
valid variants for the immediate-read requirement. An initial store
fixture also declared an unused helper. Removing that declaration
isolated the store case without relaxing the checker. Both interpreters
on x86-64 and wasm32, with source and emitted Foundation, matched
ordinary Tower in 48 valid runs. All 64 negative runs rejected before
output. These included using an older name first, writing the element
through a different name, a stale read after the join, and leaving a
new reference unused. Two further exports with a delayed helper read
passed Lean's kernel and Tower replay with one and four workers. Both
worker counts rejected each of 14 substituted proof terms at the
changed declaration. On each width a separate kernel check rejected
changes to each of 132 physical row entries, 35 declaration IDs,
13 helper row entries and three helper IDs. Changing the first
read of the other element to a real read of the new slot together
with its projection passed. Substituting its older alias failed.

**Qualification history.** For the preceding increment, the first
run against `088eaa640` timed out during deployment verification.
With verified build inputs the complete recipe passed on tree
`34cbf794323cbe4c5961123ae6a53d3fe3ad0595` in 785.047 s.
Playwright passed 227 cases and skipped one. Node passed 556 and
skipped two. All 298 local site assets matched. Both hooks checked
the same tree and base for `47a429263`. Jenkins build 1068 selected
that revision after 1 ms in the queue.

**Limit.** The proof covers projected initialized word arrays,
a single new reference at a time per arm and the private copy
body. Ordinary builds still trust the compiler's admission check.
Replay trusts extraction, target layout and the proof kernels.
Neither the proof nor these tests establish general pointer safety,
race freedom or backend correctness. The next case is keeping two
new references in the same branch and ending each at its own last
read.

**Qualification follow-up.** Jenkins 1068 succeeded in 1,047.994 s,
including artifact archival. Both artifact reads returned HTTP 404
on two attempts and the public receipt still named `d9eec2ad2`.
Website publication remains unverified. The first local recipe
for delayed reads hit the 900 s limit during deployment verification
on tree `e2304cc29153f10f05ca59d7e3381cd3dd7a3599`.
All 148 native language tests passed and Playwright finished in
660 s with 227 passes and one skip. The 390 s shader test, 288 s
desktop comment edit and 198 s mobile operation edit exercise
different compiler assets and failure modes. I kept all three.
No commit or receipt was created. Main advanced to `cb6a8cf9a`
during the run. I integrated its Fast interpreter and driver
diagnostic changes and retained both entries in the shared journal.

### 2026-12-25 · Reading two borrowed prices in either order

[Try the copy](../../scaffolding/examples/proofs/stronghold_access/branch_call.tower).
You can take both addresses before reading either. The helper
can overwrite the first price after its last read. You can read
the other price again.

```tower
var offer = &prices[1];
var original = &prices[0];
print(*original);
copy_price(first, offer);
print(*offer);
```

**Admission.** For several declarations inside one arm of a single
comparison the [compiler](../../scaffolding/stronghold/array_owner.tower)
tracks each slot separately. A temporary table counts outstanding
first reads and successive stores per element. Each reference carries
the store count at its declaration. A later read checks the count.
The same writer storing identical bits twice ends a borrow taken
between those writes. Names of the same element may be read in any
order. Each new name must be used before an outside name accesses that
element. An arm can use its new names only as readers. The compiler
closes them before checking the sibling arm or continuing after the
join. This accounting runs in the compiler and adds no counters to
the compiled program.

**Mechanized.** The [branch proof](../../scaffolding/tests/proof_lean_conditional.tower)
reconstructs numbered bindings on both paths. `sealFork` requires
each new reader to be used, excludes local writers and excludes
uses of these names in the tail. `scopedExact` checks the bindings
used at the join. [The execution proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower)
splits the same run at a declaration and any following read through
that slot. `sharedInRun` connects all the intervening bytes at the
borrowed element, the word observed and the next print or private
helper destination. `everyReader` supplies the read-only premise
for every such read in either checked arm. It needs no proposed
last-use point. The executable permission check and kernel proof
use the recorded instructions and identities independently of the
compiler's table of store counts.

**Reproduce.** Use the proof configuration above and run

```sh
ctest --test-dir build/native -j2 --output-on-failure -R '^tower-driver-stronghold(-units)?$'
ctest --test-dir build/proofs -V --output-on-failure -R '^tower-proof-(lean-)?(price-changes|local-price|branch-call)$'
program=scaffolding/examples/proofs/stronghold_access/branch_call.tower
build/native/towerc "$program" --profile stronghold --interpret-fast
```

On the initial candidate both driver suites passed in 279.61 s
and all six registered checks passed in 305.82 s. The one-comparison
examples audited 512 axiom-free roots each, and the two-comparison
example audited 550. Across both interpreters, target widths and
source and emitted Foundation, eight safe programs matched ordinary
Tower in 64 runs and twelve bad programs failed before output in 96.
The earlier check rejected each safe program. Examples included a
third reader, two aliases used in reverse order and a write in the
untaken branch.

Two independent exports with a direct assignment or a helper each
passed Lean 4.37.0 and Tower replay of 5,066 declarations with one
and four workers. Each worker count rejected all 29 substitutions
of proof terms at the changed declaration. A separate kernel test
on both widths rejected changes to any of 149 caller entries,
41 caller IDs, 13 helper entries and three helper IDs, as well
as coordinated edits that use a stale slot or a name outside its
arm. Two coordinated edits that use a valid source passed.

Trying the [two suggested edits](../../scaffolding/examples/proofs/README.md)
exposed a bad suggestion for a copy onto itself. Reading the new
name first still leaves conflicting arguments. The error now points
at the source argument and recommends using different elements or
omitting the copy. Taking the location from the temporary initially
highlighted the enclosing block. Checking the original operand
fixes that. Re-exporting the two proofs after the diagnostic change
gave identical input to Lean.

**Qualification.** Jenkins 1068 finished successfully in 1,047.994 s.
The artifact gateway returned 404 on two attempts and the public
receipt still named `d9eec2ad2`. For the delayed-read change alone
the cold run against `cb3b8cbeb` timed out during deployment
verification. The complete retry with verified inputs passed in
811.941 s, including 227 browser passes, one skip and verification
of 298 local assets. The hook refused to commit because main had
advanced to `b3b595a79`. Keep both reader changes together for the
new qualification. No tests removed.

**Limit.** Compiler admission still trusts the Tower implementation.
Independent replay trusts extraction from typed Foundation, layout and
the kernels. The statements cover this initialized word array and
the checked private helper. Multiple comparisons still use one local
reader at a time. Extending the branch proof to sequential comparisons
is next. General pointer safety, data-race freedom, backend correctness
and Rust parity remain open.

### 2026-12-25 · Checking several readers at successive decisions

A program can now take two addresses together, use one as a copy
source, and take a second pair in a later comparison. In
[Check the new price](../../scaffolding/examples/proofs/stronghold_access/price_changes.tower)
the first path prints the old value before a write. The second
path delays reading a different element until after a restore.
The branch that ran and the numbers printed never determine access.
A write on the untaken path still matters at the next join.

**Admission.** In
[array_owner.tower](../../scaffolding/stronghold/array_owner.tower)
the earlier guard counted comparisons in the rest of the block to
decide whether more than one local reader could be live. Removed
that count. The arm scan now applies at every decision. It gives
each name its own slot and checks the version of the named element.
The reader table is allocated on demand once for the owner. All
local reader slots close before the arm returns. An outstanding
first read fails the scan. For siblings, only differences between
the store number at declaration and at use matter. An earlier
sibling has no live local names left. Reset the entries of written
elements on the existing list of touched indices at the join. The
generated program has no new table or runtime access check.

**Mechanized.** The optional
[decision proof](../../scaffolding/tests/proof_lean_decision_chain.tower)
checks each projected arm in operation order. A reader can introduce
a fresh slot. A writer must be an incoming name. `storesRepresent`
and `writerRepresents` prove that keeping only writes for the join
agrees on incoming permissions with the full scan, after checking
all the intermediate reads. `atJoinExact` relates that table to a
split scan. `walkExact` proves equivalence to checking every sequence
of decisions under the scope check. `throughScopes` transports the
actual target and helper checks to every route. Agreement includes
reads hidden in the single-reader representation.

`localsInRun` proves that after each selected arm no later operand
uses its local bindings. It also applies `ArmReads` to the matching
part of that run, including the prefix of previous decisions. Given
the checked allocation and execution premises, the bytes of each
locally borrowed word persist from its declaration to every observed
read. The load or copy source has the recorded index and value.
`armsOfChain` links this to a successful check for every list of
choices. `VerifiedChain` carries the result alongside the physical
reconstruction, the join log, the actual comparison results and the
recorded heap events. The successful allocation is one case. The
allocation failure path still performs no accesses.

**Checks.** On the checked-in Linux x64 bootstrap, LLVM 19, Lean
4.37.0 and leanexport, the previous checker rejected all ten
positive programs on each target in source and raw Foundation.
Stronghold and ordinary Tower agreed in 80 runs with both
interpreters and both widths. All 120 negative runs stopped before
output. These include an untaken equal-valued write followed by a
stale read in a later untaken arm, restoring through a local reader,
out-of-bounds addresses and early, absent or conflicting uses.

Both driver tests passed. The six proof tests passed before and
after changing the temporary table to one per owner. The generated
sources and both Tower kernel reports matched byte for byte for
all three examples. The successive decision export also reproduced
the same NDJSON, with 572 axiom-free roots and 5,307 declarations.
Both worker counts rejected all 33 individual proof substitutions
at the changed declaration. The separate input test checked every
one of 240 caller entries, 64 caller IDs, 13 helper entries and
three helper IDs on both widths. Coordinated changes to the rows
and their projection that read after a write or violate scope
failed. Two valid changes of reader passed.

```sh
program=scaffolding/examples/proofs/stronghold_access/price_changes.tower
build/native/towerc "$program" --profile stronghold --interpret
build/native/towerc "$program" --profile stronghold --interpret-fast
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Prices.lean
lean Prices.lean
ctest --test-dir build/native -R '^tower-driver-stronghold(-units)?$' --output-on-failure
ctest --test-dir build/proofs -R '^tower-proof-(lean-)?(local-price|branch-call|price-changes)$' --output-on-failure
```

With successful allocation the program prints 16, 31, 31, 31,
31, 16, 31. Change 40 to 20 to skip the copy. The numbers are
then 16, 16, 16, 16, 31.

**Boundary.** The model covers one initialized word array, scoped
local readers, incoming writers, saved words, non-nested comparisons
and the checked private helper. Extraction, the actual admission
code, target layouts and proof checking remain trusted. Neither
all profile programs nor the backend have a general safety proof.
The next question is whether a current alias from outside the arm
can supply an earlier shared read of the same word, provided the
local name is also used before a conflicting write.

**Qualification history.** The two earlier reader changes passed
the complete recipe in 805.705 s on tree `c80e3311a`, base
`8b16f38b5`, with 148 native tests, both sanitizers, 227 browser
passes, one skip and 298 local assets verified. The hook rejected
the commit when main advanced to `914b0f5d4`. On that base the
cold build reached 125 of 148 tests before the native deadline.
The local build hit 900 s. Its slowest compiler edit tests exercise
different edits and platforms and were retained. Stopped the retry
when `e0990f703` superseded the target, verified that all its
processes exited and integrated that change. The next qualification
includes the three reader increments together. These are local
measurements. The full recipe must pass on the resulting exact tree
before publication.

### 2026-12-25 · Rechecking shared reads after a standalone test edit

The three reader changes on `e0990f703`, tree `3d36dcc80`, passed
148 native tests, ASan and TSan in 584 s, 556 Node tests with two
skips and 227 browser tests with one skip. Both targets, package
handoffs and bootstrap comparison passed. The 900 s limit interrupted
deployment verification after the 298 file comparisons, before the
profile screenshots finished. No receipt. The longest browser cases
exercise separate shader, comment and mobile operation edits with
independent fresh builds. Retained all three. Reusing verified
inputs cut x86 differential tests from 419 to 39 s and Wasm from
258 to 46 s. Stopped the superseded run after `f7be51a29` arrived.

Only two standalone test drivers and their guides changed under
scaffolding between these bases. Neither driver was referenced in
the release dependency files. Apply the earlier proof example
timestamp rule to these four files. Keep identical paths, modes,
stages and a clean checkout mandatory. Reuse only byte-identical
sources. Exclude any browser input lane mentioning either driver
in its depfiles or Ninja dependency log. Compiler, Stronghold,
library and registered test inputs still require their previous
checks. Rebuild and run the entire recipe on the actual staged
tree every time the base or tree changes.

Reproduced with two disposable checkouts at the above commits and
the [input comparison procedure](../../scaffolding/tools/qualification_inputs.tower)
compiled by the pinned Linux bootstrap with clang-19. The prior
helper withheld all inputs. The new helper reproduced the complete
candidate outside Git metadata and build outputs. All four edited
paths were independent files. A retained_frontend.tower depfile
and a binary .ninja_deps entry naming temporal_slice/generate.tower
blocked their respective reactor objects. A dirty previous file,
deletion, mode change or edit to array_owner.tower,
vector_lanes.tower or driver_stronghold.tower stopped all reuse.
These tests concern build inputs only. They confer no proof of
safety or passing qualification.

### 2026-12-25 · Reading through either current name first

Take a fresh reference to an element and use the old pointer to read
it before the first read through the new name. This is a shared
read. Rejecting it made callers reorder correct code. The
[swap](../../scaffolding/examples/proofs/stronghold_access/local_price.tower)
now prints the updated price through `first`, finishes swapping the
other price and reads the new price again through `updated`. With
successful allocation it prints 31, 31, 31, 16, 31, 31. The
[two decisions](../../scaffolding/examples/proofs/stronghold_access/price_changes.tower)
use an incoming pointer as a helper argument and later print through
the new name. The output is 16, 31, 31, 31, 31, 31, 16, 31.

**Implementation.** In [the profile](../../scaffolding/stronghold/array_owner.tower)
a pending local read blocks writes to that word. A read through
another name must still pass the checks for previous writes and for
scope. Only a read through the local name discharges its own use.
This applies to the helper source too. The check needs no new table,
program annotation or runtime operation. The
[driver](../../scaffolding/tests/driver_stronghold.tower) now accepts
the earlier helper read followed by a local read and still rejects
the same program with the local read omitted.

**Proved for the model.** The [first use check](../../scaffolding/tests/proof_lean_last_write.tower)
follows the slot of the new binding. An intervening print or copy
can read through a different slot, but cannot write that element.
`earlierSource` shows that the other source really is a different
slot before the first use. In the
[execution proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower),
`earlierInRun` relates every such read of the same element to the
bytes at the binding. Printing emits the same word and the checked
helper stores it at a different destination. `earlierOps` gives
the corresponding guarantee between a binding and a read among
interleaved operations. The shared read and branch theorems now
include these conclusions. The chain proof covers permission checks
on all choices. Replay checks the concrete path and output of each
export for both 32-bit and 64-bit layouts.

**Reproduction.** Use the native and proof builds in the
[proof examples guide](../../scaffolding/examples/proofs/README.md).

```sh
ctest --test-dir build/native -j2 -R '^tower-driver-stronghold(-units)?$' --output-on-failure
ctest --test-dir build/proofs -V -R '^tower-proof-(lean-)?(local-price|branch-call|price-changes)$'
program=scaffolding/examples/proofs/stronghold_access/price_changes.tower
build/native/towerc "$program" --profile stronghold --interpret-fast
build/proofs/tower-proof-check scaffolding --record-bindings "$program" > Prices.lean
lean Prices.lean
```

Two driver tests and six proof tests passed. Lean 4.37.0 reported
575 axiom-free roots on the two-decision program and 515 each on
the other two. Tower replay with one and four workers agreed on
5,312 declarations and 5,071 respectively. Both configurations
rejected 20 individual proof replacements at the changed declaration.
The two-decision projection rejected changes to each of 248 caller
entries, 66 caller IDs, 13 helper entries and three helper IDs per
width. The swap rejected edits to all 175 entries and 47 IDs.
Coordinated changes to the Foundation rows and logical accesses
also tested missing local uses, stale aliases and escaped names.
Three valid alternatives per example passed.

**Tested behavior.** The previous compiler rejected nine valid
fixtures through source and emitted Foundation on x86-64 and wasm32.
The new compiler agreed with ordinary Tower in 72 runs on both
interpreters. All 120 invalid runs failed before output, including
a stale name after an equal write, an alias from the opposite arm,
a helper reading and writing one element and a write before a
pending read in a group.

**Limits.** The proof assumes the initialized array and the
projected instruction semantics. It trusts the extraction from
typed Foundation, the layout and the kernels. It does not verify
the native compiler, the entire admission pass or every program
that passes it. This fragment still requires each new local reader
to be used and each writing reference to come from outside the
branch. The next useful check is to allow fresh exclusive access
inside a branch after the last shared use, preserving the writer
identity across the join.

**Previous qualification.** On base `f7be51a29`, tree
`2683f33b5` passed the complete local recipe in 832.090 s with 148
native tests, ASan, TSan, 556 Node passes and two skips, 227 browser
passes and one skip, bootstrap, all target packages and 298 local
assets verified. Checked all 31 files in 22 editable examples.
Pushed `def39e8cb` after the pre-push check. Jenkins #1076 selected
that revision and was waiting for an executor at 02:12 UTC.

### 2026-12-25 · Writing through a reference inside a branch

A programmer can borrow an initialized element inside an `if`, write
through the new name on its first use, lend it to a private helper
and read the result. Earlier rules required a writer declared before
the branch. This excluded useful code even when all earlier readers
had finished. The [helper example](../../scaffolding/examples/proofs/stronghold_access/branch_call.tower)
now prints 16, 31, 31, 31, 31. The [two comparisons](../../scaffolding/examples/proofs/stronghold_access/price_changes.tower)
let `listed` restore a saved price. A fresh address after the join
sees the final value on either path. With successful allocation the
output is 16, 31, 31, 31, 16, 31, 31, 16, 31.

**Checks in the build.** The [array checker](../../scaffolding/stronghold/array_owner.tower)
tracks each reference by declaration and the last write to its
element. A local writer discharges its own pending use. Every other
pending reader must have finished. Check the source of a copy before
updating the destination. Renew only that destination, even on an
equal store. When the arm ends, retire its names, retaining the
writer identity at the join. A local writer can invalidate earlier
aliases but cannot itself be used after the join. A lone read-only
borrow still uses the compact representation. This adds no lifetime
annotations, emitted operations or runtime tables.

**Mechanized results.** In [the fork proof](../../scaffolding/tests/proof_lean_conditional.tower),
`usedLocals` requires a first use in the same arm. For each named
write on every checked path, `exclusiveWrites` shows the writer
names the target and any other name already bound to that element
has no subsequent use. This permits new borrows after the write.
[The machine proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower)
uses `liveUntilRead` to track the slot across the operations between
binding and use. `updateOne` and `updatedWord` relate every update of
an element to a saved value or to the source bytes of the copy.
`currentInRun` shows that a later print or private copy through the
slot reads the resulting word, including after repeated writes.
It augments the earlier guarantee for unchanged shared reads.

[Writer identity](../../scaffolding/tests/proof_lean_branch_writers.tower)
can originate in the arm or in the incoming table. In the first case
no incoming name can be that writer. In the second case the writer
must have been current. [Successive decisions](../../scaffolding/tests/proof_lean_decision_chain.tower)
check the complete sequence before summarizing its named writes for
the join. The summary alone cannot authorize a store. The certificates
cover both branches at each choice and the actual execution through
release, on both word sizes.

**Reproduction.** Use the [proof build](../../scaffolding/examples/proofs/README.md)
with LLVM 19, Lean 4.37.0 and leanexport. The first isolated native
build missed the backend binding for `backend_static_bytes`. Include
`cmake/TowerBackend.cmake` via `CMAKE_PROJECT_scaffolding_INCLUDE`
when configuring the native build from the root. The first proof
needed explicit table and copy cases. The corrected run used

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native -j2 --output-on-failure -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs -V --output-on-failure -R '^tower-proof-(lean-)?(price-changes|local-price|branch-call)$'
```

Both driver tests and all six proof tests passed. Lean reported
521 axiom-free roots each for the swap and helper, 582 for the
two decisions. The Tower kernel checked 5,091, 5,091 and 5,339
declarations respectively with one and four workers. Both counts
rejected each of 33 replaced proofs at its own declaration.
For each target, incrementing one projected entry or binding ID
at a time rejected all 175 entries and 47 IDs for the swap, 158
and 43 for the helper, 266 and 71 for the decisions, plus 13 and
three for each helper body. Coordinated substitutions tested
stale destinations, expired bindings and missing uses. Three
valid alternatives each for the swap and helper and five for the
decisions remained valid.

**Compiler evidence.** The preceding compiler rejected 12 valid
cases on both layouts in source and emitted Foundation. The revised
compiler matched ordinary Tower in all 96 runs on Graph and Fast.
All 160 negative runs failed before output, including stale uses on
an untaken arm, aliasing a helper destination and reusing an earlier
writer. These are differential tests. The theorem assumes the typed
projection, layout, primitive semantics and replay kernels. It covers
one initialized array of machine words, constant element addresses
and a nonescaping helper. Each local reference still needs a use.
General borrowing, concurrency, compiler correctness and coverage of
every admitted program remain open. A direct copy `*x = *q;` inside
an arm still fails. Its four Foundation rows need independent
reconstruction in the checker and the model.

**Qualification of earlier increments.** Jenkins #1076 verified
`def39e8cb` with 148 native tests, 26 driver tests, ASan, TSan,
556 Node passes and two skips, 227 browser passes and one skip,
bootstrap, packaging and 298 assets. Pipeline duration was
2,039.916 s including a wait of 16m 49s to 17m 16s for the executor.
The observed upper bound on executor time was 1,053 s. Both artifact
downloads returned HTTP 404 twice and the public receipt still
identified `d9eec2ad2`. Publication remains unverified.

After two changes to the upstream base, the first complete build
on `3941acf4f` reached the 595 s core deadline during native
artifact checks. Retained the partial timings. All 148 native
language tests had passed. Retrying the complete recipe with
verified inputs on tree `7c77b8d19` passed in 845.059 s, including
435 s for core and sanitizers, 451 s for bootstrap, 414 and 249 s for
x86 and Wasm differential tests, 250 s for Windows and Apple handoffs,
496 s for Node with 556 passes and two skips, 642 s for Playwright
with 227 passes and one skip and 59 s for deployment verification.
The hook checked the archive. Verified all 31 files in 22 Stronghold
examples before pushing `88489d535`.

**Test scheduling.** The two driver processes in that run took
153.32 and 299.13 s. Moved the self-contained local array fixtures
into the shorter group. This keeps the shared guard setup and its
dependency replacement together. Compared the sorted driver calls
before and after, including each source, diagnostic and output.
No assertions or tests were removed. The two isolated driver tests
now passed in 163.86 and 172.14 s. The host was also compiling a
separate trial, so these are scheduling observations only.

### 2026-12-25 · Copying a price inside a branch

[Sale label](../../scaffolding/examples/proofs/stronghold_access/sale_label.tower)
shows both ways to fill the destination. Use `*label = *offer;`
to read through another reference, or `*backup = prices[2];` to
read by index. With successful allocation the example prints 16,
16, 16. Lowering the limit from 20 to 15 gives 12, 12, 16. The
fresh borrow after the branch sees the written value. No explicit
lifetime or proof appears in the program.

**Decision.** The [array checker](../../scaffolding/stronghold/array_owner.tower)
checks a direct transfer in four Foundation rows. The destination
and source have their own pointer temporaries. The load must use
the second pointer and the store must use the loaded word through
the first. Check the source before updating the destination.
Reuse the existing checks for disjoint indices, pending readers,
stale versions and frame layout. Close only the names from the arm
that declared them. A helper call still occupies three rows.

**Proof.** [Branch reconstruction](../../scaffolding/tests/proof_lean_branch_arguments.tower)
consumes the physical rows for both arms. The chosen one must match
the proposed operands and temporaries. In the [permission proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower),
`copyWriter` connects the source to its live name when provided.
`copiesInRun` gives exclusive access at the store, disjointness,
the current source value in the destination, unchanged source bytes
and preservation of other borrowed elements. It also gives execution
of the remaining instructions with the updated values. This is part
of `throughRelease`. A second example copies 31, changes the source
to 16 and copies again. Lean checked the resulting 31, 16, 16, 16,
16 on both target widths. A stale read would give 31 on the second
copy.

**Reproduction.** With the [proof toolchain](../../scaffolding/examples/proofs/README.md)
and the native build configured as in the preceding entry, run

```sh
cmake --build build/native --target towerc tower-driver-tests
ctest --test-dir build/native -j2 --output-on-failure -R '^tower-driver-stronghold(-units)?$'
cmake --build build/proofs --target tower-proof-check tower-check-lean
ctest --test-dir build/proofs -V --output-on-failure -R '^tower-proof-(lean-)?(sale-label|price-changes|local-price|branch-call)$'
```

Both driver suites and all eight proof tests passed in an isolated
build over `88489d535`. Lean reported 523 axiom-free theorems each
for the label, helper and swap and 584 for successive comparisons.
The Tower kernel checked 5,095 declarations for each of the first
three and 5,343 for the fourth with one and four workers. Each
configuration rejected all 27 substituted proofs. For each target,
individually increasing 160 physical entries and 42 slot IDs broke
the check, as did nine coordinated alterations and two changes in
length. A consistent variation of the index in both the request and
the physical load passed.

**Compiler tests.** The previous checker rejected 16 valid cases on
both layouts as source and as ordinary Foundation. All 128 new runs
matched ordinary Tower on Graph and Fast. All 160 negative runs
failed before output. Ten well-typed Foundation alterations failed
in 40 interpreter runs and at all ten proof exports. A valid change
to the selected path succeeded. These results assume the typed
projection, layout, primitive semantics and checking kernels.
The theorem covers one initialized machine-word array and constant
indices. General aliases, concurrency, backend correctness and
coverage of all accepted programs remain open. A direct print by
index inside an arm still needs the same checks as a top-level read.

**Earlier qualification.** Jenkins #1080 passed `88489d535` with all
148 native and 26 driver tests, sanitizers, 556 Node passes and two
skips, 227 browser passes and one skip and 298 verified assets.
The workflow queued for 372.570 s and waited another 39 to 67 s
for the executor. The observed upper bound from allocation through
archiving was 1,068 s. Both artifact URLs returned HTTP 404 twice.
The public receipt still named `d9eec2ad2`. Publication is unverified.

For the branch-local writer, a change to main superseded the first
run. After integration, the 900 s limit interrupted the Wasm
comparison. Retained the checkpoints and all browser cases. Reusing
verified inputs on the same tree `ae726dddd` over `9ad2a3f1c` cut
the x86 comparison from 439 to 40 s and platform packaging from
579 to 9 s. The complete recipe passed in 814.387 s, including core
and sanitizers in 431 s, bootstrap in 453 s, Wasm in 326 s, Node in
490 s with 556 passes and two skips, Playwright in 635 s with 227
passes and one skip and deployment verification in 60 s. Checked
all 298 assets, the archive checksum and 31 files in 22 examples
before pushing `64334a4ee`.

**Scheduling the proof exports.** In the first qualification of this
change on `64334a4ee`, the 595 s core limit interrupted the 149th
language test after 148 passes. The 62 completed proof processes
occupied 233.84 s under the rule for exclusive aggregate fixtures.
All 26 driver tests and both sanitizer lanes passed. The interrupted
run produced no commit or receipt.

Traced all 63 ordinary checker processes using `strace -f`. After
each checker started it spawned no workers, opened no files for
writing and wrote only to stdout or stderr. Each now consumes one
CTest slot. The separate Lean audits still run exclusively. With
the identical checker binary, `ctest -j4 --output-on-failure -R '^tower-proof-'` passed all 63 in 35.36 s. Compared each output
byte for byte against the serial run, including the four expected
rejections. All matched. The commands were identical after
normalizing paths. The other 86 tests retained their properties.
No tests removed. The serial run took 196.87 s under tracing.
These are verification timings. Tracing prevents a fair speed comparison.

### 2026-12-25 · Printing an element before and after a branch write

[Sale label](../../scaffolding/examples/proofs/stronghold_access/sale_label.tower)
can now print `prices[0]` on either path. The first print shows
24 before `*label = *offer;`, the next shows 16. A fresh borrow
after the branch sees 16 and the source remains 16. Changing the
limit to 15 takes the other path and prints 12, 12, 16, assuming
allocation succeeds. No lifetime annotation or proof appears in
the example.

**Decision.** The [array checker](../../scaffolding/stronghold/array_owner.tower)
checks the pointer temporary against the original owner, the load
against that temporary, a constant index against the allocation
length and the print against the exact word loaded. This consumes
three Foundation instructions. No name is created or renewed. A
read by index cannot satisfy an outstanding use of a different
reference. Only pointer bindings are closed when leaving the arm.
[The exporter](../../scaffolding/tests/proof_lean_array_contract.tower)
counts each print in its own arm. Counting both would give the
wrong output length for branches with different numbers of reads.

**Proof.** [The physical decoder](../../scaffolding/tests/proof_lean_branch_arguments.tower)
uses the base, load and print operands when reconstructing each
arm. In the [borrow proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower),
`indicesInRun` traces the word at an arbitrary direct print back to
the initialized array through all prior updates. The index is in
bounds, the current bytes contain the printed word and the rest
of the path executes on the same machine with the same live words
and local slots. The result is included in `throughRelease` for
both single and successive decisions.

**Reproduction.** Use the same native and proof builds as above.

```sh
ctest --test-dir build/native -j2 --output-on-failure -R '^tower-driver-stronghold(-units)?$'
ctest --test-dir build/proofs -V --output-on-failure -R '^tower-proof-(lean-)?(sale-label|price-changes|local-price|branch-call)$'
```

All eight proof tests passed in 708.61 s under load. Lean 4.37.0
reported 524 axiom-free roots for each single decision, 585 for
the chain. The Tower kernel replayed 5,097 and 5,345 declarations
respectively with one and four workers. Both configurations
rejected all 29 substituted theorem bodies at their altered
declarations. On both target widths the sale label check rejected
each single increment to its 171 row entries and 44 slot IDs,
thirteen targeted inconsistencies and a truncated or extended
record. Three paired changes of the actual index and the matching
operation passed.

**Compiler evidence.** In an isolated build over `9ad2a3f1c`
with the branch copy and scheduling changes, ordinary Tower and
Stronghold matched on 144 runs of 18 newly admitted programs in
Graph and Fast, as source and emitted Foundation, on x86-64 and
wasm32. All 136 runs of 17 invalid programs stopped before output.
Of twelve additional typed Foundation edits, ten failed all 40
executions and ten exports before output. The two valid changes
selected the other branch or another in-bounds element. One driver
test initially expected a generic reference diagnostic for an
early free. Kept the case and required the specific instruction
to remove that free and keep the deferred release. Both suites
then passed in 293.92 s. These times include concurrent builds.

The model assumes the typed projection, layout, primitive
semantics and proof kernels. No result here makes all Stronghold
builds proof carrying. This covers one initialized array of machine
words with constant indices. General pointers, concurrent writes
and compiler correctness remain open. Direct writes by index inside
an arm need to invalidate every older alias on that path.

**Previous qualification.** Jenkins #1082 passed `64334a4ee`.
The workflow queued for 712.953 s then waited about 45 to 73 s
for an executor. The observed upper bound through artifact listing
was 1,056 s. All 148 language and 26 driver tests, ASan and TSan
passed. Node passed 556 and skipped two. Playwright passed 227
and skipped one. Deployment verification matched all 298 assets.
Both listed artifacts returned HTTP 404 on two download attempts
and the receipt still named `d9eec2ad2`. Publication is unverified.

For the preceding copy change, after integrating `c5c4d0459` the
first full recipe hit 900 s with 226 browser passes after core had
passed in 571 s. Kept all test cases. Reusing verified build inputs
for the identical tree `920eeea36` reduced the x86 comparison from
443 to 44 s and Windows and Apple packaging from 585 to 11 s.
The full recipe passed in 853.541 s. Core passed in 415 s, including
149 native and 26 driver tests and both sanitizers. Bootstrap took
461 s and Wasm differential tests 336 s. Node passed 556 and skipped
two in 513 s. Playwright passed 227 and skipped one in 654 s.
Deployment verification checked all 298 assets in 59 s. Verified
the archive checksum and 32 files across 23 editable examples before
pushing `72e32611b`.

### 2026-12-25 · Writing by index on either branch

[Trial price](../../scaffolding/examples/proofs/stronghold_access/trial_price.tower)
tries an offer and restores the original price. With successful
allocation it prints 31, 16, 16, 16, 45. Change the offer to 41
to get 45 five times. Try using the original `display` reference
in place of `current`. The write through the owner ended that
reference. The saved number and a reference to the untouched
third price remain usable.

**Decision.** [The array checker](../../scaffolding/stronghold/array_owner.tower)
accepts an indexed destination with a previously saved number,
a borrowed source or another indexed word. It verifies both arms
of each decision, matching the original owner, index, address, load,
stored value, temporary bindings and target. A pending local
reference must finish its first use before another name writes
its word. Each indexed store ends all previous references to the
destination, including when the value stays the same. A fresh
address is valid immediately. A reference survives the join only
when every arm that changed its word wrote through that reference.
No counter or writer tag is added to the compiled program.

**Proof.** [The writer model](../../scaffolding/tests/proof_lean_branch_writers.tower)
represents no write with zero, an indexed write with one, and a
named writer with its declaration slot plus two. `tagWithin`
assumes a valid slot and an allocated table whose byte size fits,
with at least two bytes per entry. `readTag` and `joinedTag` prove
the tag tests implement reader selection and the join. `tableIndex`
relates the indexed store to the instruction-based version model.
[The memory proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower)
establishes `endsAliases`, `indexedWritesInRun` and `indexedCopiesInRun`.
At an arbitrary such store in a checked path it establishes exclusive
access, the value from the saved slot or distinct source element,
the initialized destination bytes, preservation of the source and
the continuation through release. The chain proof checks the touched
elements at each join, including writes in the untaken arm.

**Reproduction.** From the same builds as the preceding entry, run

```sh
ctest --test-dir build/native -j2 --output-on-failure -R '^tower-driver-stronghold(-units)?$'
ctest --test-dir build/proofs -V --output-on-failure -R '^tower-proof-(lean-)?(trial-price|sale-label|price-changes|local-price|branch-call|branch-price)$'
```

On an isolated tree over `c5c4d0459` with the copy and indexed-read
changes, both driver suites passed in 357.78 s and all twelve
proof tests in 726.79 s under load. Lean 4.37.0 reported 531
axiom-free roots per single decision and 592 per chain. The
Tower checker accepted 5,116 and 5,365 declarations respectively
with one and four workers. Each configuration rejected all 45
substituted proof bodies at their altered declarations. On both
target layouts Lean rejected single increments to any of 288
row fields or 72 slot IDs, truncation, extension, stale aliases
and inconsistent untaken writes. Two coordinated edits to operands
and their corresponding operations passed.

**Compiler evidence.** On x86-64 and wasm32, Graph and Fast
matched ordinary Tower for 18 valid programs in 144 runs of source
and emitted Foundation. All 200 runs of 25 negative programs
stopped before output. All 17 direct Foundation edits typechecked
in ordinary Tower. Fourteen failed all 56 Stronghold runs and
14 proof exports before output. Three valid controls ran and
exported. The first diagnostic pass misidentified a computed
source index in eight cases. Corrected that error and the computed
destination wording. Checked exact locations for six bad operands
in 24 source runs. Kept both computed-index cases in the driver.

**Scope.** Trust remains in the typed projection, target layout,
primitive semantics and kernels. The theorem concerns the projected
operations on a single scoped array of initialized machine words
with constant indices. Proof replay is separate from admission.
The compiler's branch-local write counters and pending-use checks
need their own connection to the logical permission scan. General
pointers, concurrency, lowering and coverage of every accepted
program remain open.

**Build history.** Indexed reads first exceeded the core limit
then ran out of time in deployment verification. Main advanced
during a subsequent run. After integrating `19f9ed385`, native
artifact verification again reached the 595 s core limit. On the
identical tree, retaining verified inputs reduced core to 400 s,
x86 and Wasm comparisons to 39 and 48 s and platform packaging to
10 s. Main advanced after 182 browser passes. Combined the two
related changes for a full rerun on `e59023961`. No test removed.

**Earlier publication.** Jenkins #1085 passed `72e32611b`.
Workflow queue wait was 1,492.166 s. The 1,091.524 s workflow
included the additional wait for an executor. All 149 language
and 26 driver tests and both sanitizers passed. Node passed 556
and skipped two. Playwright passed 227 and skipped one. Deployment
verification checked 298 assets. The gateway returned HTTP 404
twice for each listed artifact. The public receipt still named
`d9eec2ad2`, so publication remains unverified.

### 2026-12-25 · Counting branch writes and first uses

In [price changes](../../scaffolding/examples/proofs/stronghold_access/price_changes.tower),
the original reader can finish before a copy into its element. A
reader of the other price can wait until after the copy. Reading
one name twice never counts as a use of a second name at the same
address. The [profile](../../scaffolding/stronghold/array_owner.tower)
implements these rules with a slot marker and two counters per
element. This change checks the reasoning behind those counters.
It adds no runtime operations or programmer annotations.

**Latest write.** The [counter model](../../scaffolding/tests/proof_lean_branch_counts.tower)
assigns a reference created in a branch the current store count of
its element. Each store increments that count, even if the bytes and
writer are unchanged. Only the writing slot can remember the new
count. Entry slots still check their version at entry and the writer
tag. For valid incoming versions, `countExact` proves the same
rejection or the very same writer table as the row-based lifetime
scan for arbitrary starting counts and scratch values. `countJoinExact`
also checks the continuation. The sum of both arm lengths bounds
the counters, starting from zero, including prefixes that later fail.

**First use.** [The forward scan](../../scaffolding/tests/proof_lean_branch_first_uses.tower)
keeps a count of names still owed a use of each element. A fresh
binding increases the count. A read or a write through that slot
discharges it exactly once. The write then requires a zero count
on its destination. An indexed store discharges no slot. For a
successful lifetime scan, `firstUseExact` proves that completing
this scan with all markers and counts clear is equivalent to finding
each required first use before a conflicting write. `firstUseRoom`
bounds all intermediate counts by the arm length when starting
clear, and proves each decrement starts positive.

**Storage reuse.** [The scratch model](../../scaffolding/tests/proof_lean_branch_scratch.tower)
leaves counters alone until an explicit local binding needs them.
`dormantExact` proves this delay preserves the lifetime result.
`resetBoth` proves the common log clears every count after the
second arm, even when only one arm started counting. The
[decision-chain theorem](../../scaffolding/tests/proof_lean_decision_chain.tower)
now requires these facts for both arms at every join, including
the untaken arm. The proof uses the incoming versions from the
previous join and the actual list of touched indices.

**Trust and limits.** This is a proof about projected operations
on one initialized array of machine words. It assumes the compiler
projects the typed Foundation faithfully, checks operand shape and
distinct copy operands, allocates and initializes the tables, and
has representable row counts. The models use natural numbers and
the existing layout and primitive semantics. They do not verify
the implementation of scratch allocation, the backend or arbitrary
pointer code. Replay is separate from profile admission. General
ownership, concurrent access and safety for every admitted program
remain open.

**Build decision.** The combined proof text hit the bootstrap
compiler's semantic memory budget while building `tower-proof-check`.
Compiled the three decision-proof entry points in a separate Tower
object with the same target and budget, keeping every proof and
audit. The same driver supplies the actual program record between
the emitted definitions and the audit.

**Evidence.** On Linux x64 with Clang 19 and Lean 4.37.0, built
`tower-proof-check` and `tower-check-lean` and ran
`ctest -V -R '^tower-proof-(lean-)?(trial-price|sale-label|price-changes|local-price|branch-call|branch-price)$'`
in the proof build described in the [proof guide](../../scaffolding/examples/proofs/README.md).
All twelve tests passed in 589.65 s. The two decision-chain
exports each checked 643 roots without axioms and 5,506 declarations
with one and four workers. The four single-decision exports, their
proof records and both checker reports stayed byte-identical.
Touching each of the four decision sources rebuilt the decision
object and linked the checker once. Each directly touched object
triggered just one link. The next builds were clean and all
binary checksums matched.

On the trial-price export, replace each of the 21 write-count,
19 first-use and 11 scratch theorems in turn with expression 1523
from that same export, then repeat for 45 earlier roots. Both worker
counts rejected all 96 altered proofs at the changed declaration.
The record audit rejected individual changes to each of 288 row
fields and 72 slot IDs at both widths. Two coordinated substitutions
describing valid programs passed.

Three extra programs included a path that wrote before acquiring
two names for the same price, read one twice, wrote through the
other and borrowed again in a second decision. We varied the
threshold and repeated the store
to reach three pairs of branch outcomes. Across Graph and Fast,
source and emitted Foundation, x86-64 and wasm32, 24 runs matched
ordinary Tower. Forty invalid runs stopped before printing. These
covered the wrong name read twice, a pending peer at an indexed
store, an unused name, a stale local and a conflict in the untaken
arm. All six valid program exports passed the full Lean axiom
audit. Reparsed Foundation renumbered slots, so we checked each
projection independently and compared decisions and output.
The ten invalid exports produced no proof text.

**Earlier qualification.** For `f137ddc13` the first local run
hit the 595 s core limit during artifact verification. The
complete rerun passed on the same tree in 821.900 s including
437 s for the core checks. Platform packaging took 9 s instead of
559 s using verified inputs. The 150 language and 26 driver tests
passed. Node passed 556 and skipped two, Playwright passed 227
and skipped one. All 298 assets matched during local verification.
The verified archive contained all 33 files of 24 editable examples.
Jenkins #1088 selected that revision. Its workflow waited 3 ms,
then waited for an executor until between 07:01:25 and 07:01:50 UTC.

### 2026-12-25 · Printing a saved number inside either branch

In [trial price](../../scaffolding/examples/proofs/stronghold_access/trial_price.tower),
`var original = *display;` saves a value. Overwriting `prices[0]`
ends the old reference. Both branches can now show the old number
beside the new price. The second decision can print a number while
a new reference still awaits its first use. Replacing the print
with a read through the expired reference fails even on the
untaken path. The previous profile rejected the valid print at
17:9 in source and 83:29 in emitted Foundation.

The [profile](../../scaffolding/stronghold/array_owner.tower)
checks the saved slot, fresh temporary and actual print operand
together. A two-row print can interrupt consecutive uses of a
reference. In that case we track its slot explicitly and leave it
alone across the print. A reassignment points to the saved local
and suggests using a new name. This needs no new syntax or runtime
metadata.

[The proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower)
connects each executed saved print to the earlier load that
provided its number. `savedStep`, `reachPrint` and `printsInRun`
use the state at that load and at the print. The printed word
matches the load even if the cell has since changed. The print
leaves storage and references unchanged. In a
[chain of decisions](../../scaffolding/tests/proof_lean_decision_chain.tower),
`printCounters` also keeps the version and first-use scans
unchanged. Only the selected path contributes output.
The replay still assumes faithful projection of typed Foundation,
valid layout and primitive semantics for one initialized scoped
array of machine words with checked constant indices. It does
not establish general alias safety or verify the backend. The
compiler checks the profile independently of this proof replay.

**Reproduction.** Follow the [proof guide](../../scaffolding/examples/proofs/README.md)
with Clang 19 and Lean 4.37.0 and run
`ctest -V -R '^tower-proof-(lean-)?(trial-price|sale-label|price-changes|local-price|branch-call|branch-price)$'`.
All twelve tests passed in 582.48 s. Both Stronghold drivers passed
in 214.07 s after refining the reassignment diagnostic. Regenerating
all six exports after that change preserved the proof text. The two
chains each checked 647 roots without axioms and 5,512 declarations
with one and four workers. Each single decision checked 534 roots
and 5,121 declarations. Substituting expression 1523 for each of
the previous 96 proofs and four new proofs in the trial export
produced 200 rejections at the changed declarations.

On both target widths, incrementing each of 303 row fields or 75
slot IDs individually failed reconstruction. Three consistent
changes passed, including printing a different saved name with the
same value. In Graph and Fast on x86-64 and wasm32, 40 valid runs
across source and Foundation matched ordinary Tower. All 48 invalid
runs failed before output. Editing Foundation directly produced
eight more matches and 32 rejections. All twelve valid inputs
passed Lean's axiom audit. All twenty invalid inputs emitted no
proof. These counts describe tests of the implementation.

**Earlier qualification.** Jenkins #1088 passed for `f137ddc13`
in about 1,033–1,059 s on the executor. Both artifact downloads
returned HTTP 404 twice and the public receipt still named
`d9eec2ad2`, so publication remains unverified. After reconciling
an upstream change, the full local recipe for `a4d68618f` passed
in 885.867 s. All 150 language and 26 driver tests passed. Node
passed 556 with two skips and Playwright 227 with one skip. The
package matched all 33 files of 24 examples. Jenkins queued this
revision as item 4822.

### 2026-12-25 · Saving an array value inside a branch

[Sale label](../../scaffolding/examples/proofs/stronghold_access/sale_label.tower)
reads the label before a write and prints the old and new prices.
[Price changes](../../scaffolding/examples/proofs/stronghold_access/price_changes.tower)
does this through two different branch-local references. No proof
annotation or lifetime appears in either program.

**Decision.** A read through the owner or a live reference copies
a number. The copied number can supply a later store or print in
that branch. Its source reference still expires at a conflicting
write. Both arms start with the same incoming names. The checker
retires the local declarations at the join. The proof recorder
keeps the source load and destination declaration, subtracts the
provisional print and checks the physical rows on both paths.
The swap and stale-reference examples are regression cases in
`tower-driver-stronghold`.

**What the kernels check.** For a chain of decisions, check the
visible definitions at each branch and separately check freshness
in the full declaration order. For every selection of arms, the
actual definitions include the visible ones and are contained in
the complete set. This lets `routesInScope` establish that the
chosen path has defined operands, even if earlier choices saved
different numbers. `closedForkCopies` and `closedCopies` prove
that a value created in either arm cannot affect execution after
the join. Given any common machine and array, two tables of numbers
that agree outside that slot produce the same remaining decisions
and the same execution for every remaining path. This includes
missing values, failures, output and final machine state.
`ForkLinked` and `VerifiedChain` now require these properties.

This is a proof about the scoped array fragment in the executable
semantics. It relies on the projection of fully typed Foundation,
the semantics and the kernels. The result does not establish
physical erasure, correctness of code generation or memory safety
of all admitted Stronghold programs. General owners, references
across calls and concurrent execution remain open.

**Checks.** With Lean 4.37 and the optional proof configuration,
run `ctest -V -R '^tower-proof-(lean-)?(trial-price|sale-label|price-changes|local-price|branch-call|branch-price)$'`.
The twelve tests passed in 1,085.06 s. The two native Stronghold
driver tests passed in 616.65 s. These were separate low-priority
runs during release qualification. Single decisions checked 543
named results and 5,142 declarations each. The two chains checked
669 and 5,557 each. The axiom audits passed. One and four workers
agreed and rejected all 36 individual proof substitutions at their
edited declarations, including the new results.

Across x86-64 and wasm32 in Graph and Fast, 56 runs on source and
emitted Foundation matched ordinary Tower. Another 48 failed the
profile before output. Seven edits made directly in Foundation
added eight matches and 20 rejections. They included substituting
a different producer with the same value. Export passed for 16
inputs with 10,200 audited names. The other 17 inputs emitted no
proof text. These are tests of translation and enforcement.

**Earlier qualification.** Jenkins #1090 passed for `a4d68618f` in
1,058.358 s including final checks, after 748.014 s in queue.
Both artifact downloads returned HTTP 404 twice and the public
receipt still named `d9eec2ad2`. Publication remains unverified.
For `7ee362105`, concurrent updates invalidated three staged
runs. Two runs exhausted their budgets after native artifacts
exceeded 595 s. On the next base, Wasm recursive revision 2 took
802,260 ns against a 797,249 ns limit. After isolating the timing
checks from the extra proof suite, the complete hook passed on
the same tree `d38351a6b` over `190e2334c` in 777.800 s. No tests
or thresholds changed. All 150 language and 26 driver tests passed.
Node passed 556 with two skips and Playwright 227 with one skip.
The archive matched all 33 files of 24 examples. Jenkins queued
this revision as item 4834.

### 2026-12-25 · Comparing an array element in place

[Sale label](../../scaffolding/examples/proofs/stronghold_access/sale_label.tower)
now uses `if prices[1] < 20`. [Price changes](../../scaffolding/examples/proofs/stronghold_access/price_changes.tower)
uses `if *second < 40`. Previously both needed a local number even
if nothing else used it. A direct comparison checks the same
bounds, initialization and reference version as a normal read.
The typed Foundation comparison must consume that very load and the
branch must consume that comparison. The implicit value has no
source name. Save the number explicitly to reuse it after a write.

**Decision.** A direct load occupies its own physical result slot.
The extra copy into a named local exists only for an explicit save.
The verifier reconstructs both layouts and requires the emitted rows
and slot identities. The [exporter](../../scaffolding/tests/proof_check.tower)
now chooses conditional verification even for [a price cap](../../scaffolding/examples/proofs/stronghold_access/capped_price.tower)
that never names a pointer. A development check caught the old
straight-line exporter returning an error partway through that proof
on both source and raw Foundation. No additional user proof is needed.

**What the kernels check.** For initialized storage represented by
the heap and matching locals, a direct test ends its prefix with
an in-bounds read whose bytes encode the compared value. The
destination was empty, and the next scalar event reads exactly this
element. `ForkLinked` connects the test to either arm and to the
observed execution. For every compatible successful allocation,
`VerifiedChain` supplies a route, the corresponding execution and
`TakenTests` for it. Each decision uses the state after earlier
writes. Both arms still need valid accesses irrespective of values.
Changing just the temporary after choosing the arm cannot affect
its execution or later choices. The recorded execution also agrees
with the observed event sequence and output.

The claim assumes faithful projection of fully typed Foundation,
the modeled primitives and layout, and the proof kernels. The
build enforces the access rules. Kernel replay is a separate check.
This fragment uses one scoped allocation of initialized machine
words, constant indices, and a less-than comparison with a constant
and an else branch. Dynamic indexing, general references across
calls, concurrent use and compiler correctness remain open.

**Changing the data.** Neither the access proof nor the choice of
references requires knowing the starting prices. `initialSlots`
keeps the live addresses and the remaining code fixed when a
well-sized initializer changes. `initialWordsUnique` gives the
converse for the physical records. Two encodings of the same
caller rows agree on the count, initialized words and remaining
body, even with different slot lists. An old initialization cannot
be substituted merely because it prints the same output.

`EveryForkInitialization` and `EveryInitialization` quantify
over **all** lists of the required length that fit `usize`, as
well as all matching allocation choices. The executable checks
succeed with the replacement literals and the same control flow,
indices, comparison limits, helper and release. The null arm has
no heap operations. On success the chosen path executes with
valid permissions and closes the object identity. It can select
different branches on different inputs. No claim about the
changed trace is taken from the original recording. The exported
`recorded` declaration now requires these properties as well
as the original trace checks.

The development boundary checks cover zero and the maximum word,
the comparison thresholds and the prices immediately below them,
three bad lengths, overflow at each position, stale physical
records, missing or extra cleanup, branch selections and outputs.
All 46 concrete checks on 32 and 64 bits passed Lean's axiom
audit. The quantifiers above rely on general proofs. The 46
cases are regression evidence.

**What survives a call.** The [caller proof](../../scaffolding/tests/proof_lean_caller_scope.tower)
starts with any valid heap at rest and any admissible list of
loans. It permits shared readers of the same bytes and exclusive
access to separate ranges. On success the callee allocates,
initializes, runs the branch or sequence and frees its array.
A null allocation skips the work. Both outcomes preserve every
other live allocation, including its identity and all bytes of
capacity. The reverse direction uses the single fresh identity
and its retirement. No new live block remains on return. These
claims hold on the original and all replacement initializations.

This lets a caller keep using its own objects. For any list of
scalar actions and permission steps, the scalar checks before and
after the call agree. The full permission check including the call
agrees with the one that starts from the original loans and just
checks the continuation. This includes rejected checks. On success
`runCaller` constructs both executions and proves the same property
about their final live objects. Permission checking alone does
not validate the type, bounds or value of a scalar operation.
`unchangedCaller` requires both checks to build the safe execution.
Further allocator events can observe new identities or a different
free list. Their permission check uses the actual returned heap.

`CallerFork` and `CallerDecisions` are required parts of the
exported proofs. The caller here is a context in the memory model.
Allowing programmers to compose arbitrary nested owner scopes
and inferring all the surrounding loans still require work.

**Evidence.** Used the same x86-64 and wasm32 targets for
`--interpret` and `--interpret-fast` with ordinary Tower and
`--profile stronghold` on source and emitted Foundation. The
diagnostic revision passed 180 checks (96 ordinary matches, 84
rejections before output). The index-only examples added 96
(60 matches, 36 rejections). One hostile edit feeds the second
comparison from the first load. Another keeps its old Boolean.
Even though both print 16 in ordinary Tower, the profile rejects
each stale use. The first revision exported 14 valid programs
and rejected 16 before proof output. The index-only revision
exported 12 source or Foundation programs plus three valid raw
controls and rejected nine inputs before proof output.
Individually changing 172 and 272 fields and 44 and 73 slot IDs
on both targets failed the relevant recorded checks in the
single and consecutive examples. All ten x86-64 Clang 19 pairs
had matching output, optimized LLVM and `.text` (147 to 291 bytes).
These comparisons establish neither general performance nor a
compiler correctness theorem.

**Replay.** On Linux x86-64 with LLVM 19, Lean 4.37.0 and the
optional proof build, run
`ctest -V -R '^tower-proof-(lean-)?(price-changes|trial-price|sale-label|local-price|branch-price|branch-call|capped-price)$'`.
The first caller proof passed all 14 tests. Four single decisions
audited 573 results and replayed 5,203 declarations each. Three
sequences audited 715 and replayed 5,651 each. One and four
workers rejected 16 substitutions apiece at the edited declaration.
The stronger version compares entire sequences of scalar actions.
The two price cap tests passed in 106.73 s with 728 results audited
without axioms and 5,672 declarations replayed at both worker counts.
The controls include misaligned, stale, mistyped and out-of-bounds
accesses, two identical readers, a disjoint writer, the last
return before a store, a fresh reader of that write and reuse
of the allocation's address under a different identity.

**Driver checks.** A native artifact timeout during packaging
followed 355.51 s in the Stronghold profile test. Run the indexed
write and branch-local reference cases as one independent group
with a private working directory. Keep the combined
`--stronghold` command. Selecting only the Linux unit test for
these cases would lose coverage. The release selection keeps
all 26 previous names and adds the reference group wherever the
profile ran. Comparing the driver invocations as multisets kept
all 437 and added two negative cases. All three Stronghold tests
passed together in 193.74 s on the LLVM 19 build. Other tests were
running during these checks, so they give no speedup estimate.

**Earlier qualification.** Jenkins #1094 passed for `7ee362105`.
Queue item 4834 waited 16.406 s. The 1,146.887 s pipeline includes
the wait for its executor. It verified 298 assets, 150 language and
26 driver tests, 556 Node passes and 227 Playwright passes. Two
Node and one browser case skipped. Both artifact downloads returned
HTTP 404 twice. The public receipt still named `d9eec2ad2`.

Concurrent pushes invalidated local checks of the saved values
work, including complete runs on two earlier bases. Five runs hit
the native artifact time limit. Three missed the Wasm recursive
edit timing bound. The same benchmark passed twelve isolated runs
and five runs of the full splice suite. Kept all limits and
coverage. The most recent run finished core in 448 s before a
shader update changed the base. Combined the saved values, direct
comparisons and caller proof for fresh qualification.

### 2026-12-25 · A price result for every legal initializer

For the checked conditional array fragment, the exporter now proves
`inputResults` and `bothInputs`. A user can change the three prices in
[the cap example](../../scaffolding/examples/proofs/stronghold_access/capped_price.tower)
without writing a proof or explaining which arm will run. The first
decision can write a new value for the second decision to read.

**Construction.** Keep the element type, target width and layout
witness when checking a decision or decision sequence. For any
representable list of the right length, construct a successful run
with that witness. Recover the selected arms and printed numbers
from its reads, saved copies and writes. Prove that the calculation
on numbers alone agrees with every such execution. In particular a
valid idle caller with different live objects or admissible loans
and any compatible successful allocation gives the same answer.
The null allocation path skips the scope and preserves the caller.
For equal projected programs and inputs fitting 32 bits, unsigned
comparisons and outputs agree across 32 and 64 bits. Each target
also has its own proof for all its representable inputs.

**Checks.** Lean 4.37.0 audited 23 results without axioms in the
standalone calculation proof. Tower checked 1,580 declarations with
one and four workers. Both rejected all 23 individual proof
substitutions. In the integrated exports the price cap passed with
755 audited names and 5,726 declarations and the sale label with
605 names and 5,265 declarations. Both worker counts agreed.
Changing a threshold from 20 to 21 on both targets kept the proofs
valid. Changing only the 64-bit threshold in the projection and
its physical rows left the example output for 16 unchanged. Lean
still accepted the individual target results, but rejected both
cross-target claims. The two programs can disagree on 20.

**Scope.** This uses the existing Foundation projection, layout
witness and permission semantics. The projection and lowering still
need independent justification. This establishes neither general
alias safety nor concurrent or backend safety. Keep arbitrary
ownership transfer and borrowed calls outside this theorem.

**Qualification.** A cold build ran out of time after 223 browser
passes. Two more runs failed the recursive Wasm timing check, with
an intervening upstream change. On the new guest ten of twelve
isolated runs missed the bound. The
[measurement and change](../temporal-opcode-research-journal.md#2026-12-25--private-input-bytes-before-the-first-page)
keep the original cases and limits. Requalify the combined tree.

### 2026-12-25 · Inferring which loans end when an owner is freed

Consider a caller holding two readers of one object during a call
that allocates and frees another array. It should be able to free
a third object immediately. It may release the first object only
when **both** readers have finished. The helper's own cleanup must
never revoke either caller loan.

**Decision.** Extend [the caller proof](../../scaffolding/tests/proof_lean_caller_scope.tower)
from scalar operations to sequences that can also release any
caller object. Each trace supplies its own current heap and count
of scalar operations to `releaseFor`. The counter of allocated
identities, free space and scalar counts may change during a call.
Replaying a recorded release with a stale counter would test a
different claim. Match the requested object by its identity,
address, capacity, length and element type. Require a unique live
match. Use the existing `eventStep`, including merging free ranges.
Keep the original scalar theorems as consequences of the general
case.

**Result.** For either allocation outcome, the same scalar and
release checks and the same loan schedules pass before and after
the call. This equality includes rejected schedules. If both checks
pass there are safe executions in both states. Surviving live
blocks and their bytes agree, including padding. Every identity
released by the caller stays inaccessible after any later prefix,
even on reuse of the same address. This extends `CallerObservations`
for the checked single decision and decision sequence, including
all their legal initializations.

**Automatic cleanup.** For callers that retain existing loans until
object cleanup, `planEnds` inserts a return for each loan on the
object, preserving all other loans in order. It returns the rest
at the end. `finishExactly` proves the inserted operations have
precisely that effect, including duplicate shared loans. For
valid initial loans, `automaticReturns` proves that the plan with
the call succeeds exactly when the original accesses and releases
are valid and each scalar operation respects the retained loans.
The proof constructs the safe execution for a passing plan.
This inference works at the Foundation model boundary. It does
not authorize returning a reference into the freed object or
identify a last use before cleanup to enable an earlier write.

**Evidence.** Lean 4.37.0 checked 16 cleanup results without axioms.
Tower replayed 2,654 declarations with one and four workers. A
library proof of list concatenation associativity introduced
`propext` during development. The existing inductive proof
`regroup` removed the dependency. All 12 subsequent inference
results passed the audit and both replays of 2,686 declarations.
Kernel checks at both widths cover two live objects, six interleaved
loans, a missing return, release in either order, release before
the final reader returns, retained conflicting loans, stale
accesses, double release, wrong identity, type and length.

The cleanup integration passed both exports and both independent
replays for the cap and the label. The two exports audited 769
and 619 named results. The previous all-input version passed the
14 registered tests for the seven conditional examples. The cap
and label took 110.31 s and 134.14 s per pair and the other ten
took 804.27 s on a shared machine. These are optional proof
runs. The build profile itself does not run Lean.

**Limits.** This still trusts the projection, the primitive and
layout contracts, and the checkers. The inference starts from an
admissible loan list. Caller allocation or resize after the call
can observe the changed allocator, so it needs a different theorem.
General nested owners are still outside source admission.

**Build history.** Upstream changed the serial host during the
first attempt with the page fix. Kept both independent edits.
All 227 browser cases that ran on the integrated tree passed with
one skip. That attempt reached 900 s before the language and Wasm
stages finished. The retry with verified inputs passed both stages
and the 151 language and 27 driver tests before the base changed
again. Reconciled the shader diagnostics change and retained all
checks for fresh qualification.

### 2026-12-25 · Allowing a write after the last saved read

A caller can save a reference to a price, call a helper, print
the saved price twice and then overwrite it. Moving that write
between the prints must fail, even if it would store the same
number. A later read through the owner should see the new price.
Two different readers can still block one another's writes.

**Decision.** Keep the cleanup rule for additional caller loans.
For each future read through a saved reference, reserve a shared
claim on its object identity, address and byte count. End one
claim immediately after that read. These are proof steps. They
add no reference counts or instructions to the user's program.
The [caller model](../../scaffolding/tests/proof_lean_caller_scope.tower)
distinguishes a saved read, a fresh owner access and a release.
A saved access must be a read. Check its memory operation as well
as the permission. Disjointness follows from the live object
layout for different objects and the range checks within an object.

**Proved.** For an idle valid heap, `checkAtUse` equates the
caller check with replay of the inferred permissions including
the call. This covers rejection too. When the check passes, every
saved read observes initialized bytes from before the call,
every successful release permanently retires that identity and
the combined execution respects permissions. `callerReads` makes
this a consequence of the caller result for both allocation
outcomes, for any valid split of the incoming claims into future
saved reads and additional loans. The controls exercise duplicate
readers, two objects, a conflicting write, early release, a forged
access and a missing return at both target widths.

**Which pointer was read?** In the [sale label](../../scaffolding/examples/proofs/stronghold_access/sale_label.tower),
exchanging the final two loads leaves the output at 24, 16, 16, 16.
The altered encoding differs at exactly two source operands,
offsets 153 and 161, on both widths. Comparing outputs cannot
establish the source of a read.

The [instruction proof](../../scaffolding/tests/proof_lean_conditional.tower)
splits the physical rows at any ordinary read or copy source,
including a read captured in a local or test. It reconstructs
the temporary numbers and bindings at that position. The move
and load then determine the exact saved slot or indexed owner,
the element and the unconsumed rows. This still distinguishes
two slots that name the same element. The [chain proof](../../scaffolding/tests/proof_lean_decision_chain.tower)
carries the result through both arms of every decision and
the common continuation. Arm bindings do not escape. The
`recordedLoads` theorem takes the actual compiler projections
at both widths. Helpers and nested local accesses have their
own argument and body checks.

**Evidence.** On `1f830b5c4` all 14 registered proof tests for
the conditional array examples passed. Replacing one proof at
a time gave 112 expected rejections for 56 altered terms with
one and four workers. Local qualification passed in 845.552 s
with 151 language and 27 driver passes, both sanitizers,
556 Node passes and two skips, 227 browser passes and one skip,
the bootstrap comparison and verification of 299 assets. The
previous attempt finished the browser suite but timed out before
the recipe completed. A base change invalidated the following
run. Kept all checks in the successful retry.

Lean 4.37.0 reported no axioms for the 16 last-read and 11 load
results in isolated replays. Tower checked 2,721 and 2,319
declarations respectively. Replacing each result in turn gave
54 expected rejections across both worker settings. With both
proofs integrated the four registered cap and label tests passed
in 210.99 s. The cap checked 805 named results and 5,874
declarations. The label checked 653 results and 5,406 declarations.
One and four workers gave identical reports for each program.
Replacing each of the 26 new proofs in the combined cap with
`And.right` produced 52 type mismatches at the changed lines.

**Limits.** This proves properties of the Foundation model and
of load sites in the projected programs. It assumes the layout,
primitive contracts, projection and proof kernels. The caller
sequence still identifies its saved reads. Proving that arbitrary
source calls supply that exact sequence remains open, as do new
loans created across general loops, resizing and concurrency.
The production profile does not invoke Lean.

### 2026-12-25 · Keeping compile-time storage inside the checked boundary

A function can allocate two integers at compile time and return a
pointer to the second. Reading that integer during evaluation and
returning **42** leaves no pointer in the library. Returning the
pointer from evaluation and using it at runtime needs a live backing
object, a valid offset and evidence for the stored references.

**Decision.** Since `1ac9a9509`, the library backend can replace
[generated initializers](../../scaffolding/compiler/semantic_evaluation_storage.tower)
with [static bytes and relocations](../../scaffolding/backend/lowering.tower).
The executable statements alone do not establish that both forms have
the same meaning. Check the generated initializer flag in
[`stronghold_roots`](../../scaffolding/stronghold/profile.tower)
before filtering out private declarations. Reject a retained object
until its alternative representation can be checked. Allow evaluation
that returns a scalar with no retained storage. Ordinary Tower keeps
the library feature. No user checker, runtime test or new proof
assumption authorizes these references.

**Tested.** Added two calls to the existing
[driver library test](../../scaffolding/tests/driver.tower).
A folded integer must produce an object. The same cyclic library that
ordinary Tower links and calls must fail under Stronghold with a
storage diagnostic and leave no object. Before this change the
cycle already failed on an unrelated export and a simpler interior
pointer failed ownership checking. These were not observed bypasses.

On Linux x64 with LLVM 19, compared four sources in both profiles
using `--jobs 1 --library --emit` with `object`, `llvm` and
`foundation`. The eighteen successful outputs matched byte for
byte before and after. All six refusals named retained storage.
With four jobs the Wasm library and a separately compiled source
unit also rejected the interior pointer. The folded unit printed
42. Re-reading ordinary Foundation rejected the unchecked pointers
without relying on the source's initializer flag. The separate
cyclic unit failed earlier on its callback signature.

In a fresh native build, pass
`-DCMAKE_PROJECT_scaffolding_INCLUDE="$PWD/cmake/TowerBackend.cmake"`
and `-DTOWER_DRIVER_TESTS=ON`. Omitting the backend include initially
left `backend_static_bytes` undefined. Reconfigured, rebuilt
`towerc` and `tower-driver-tests`, then ran
`ctest -j4 -R '^tower-driver(-stronghold(-units|-references)?)?$'`.
All four passed in 165.74 s. The previous full local recipe hit
900 s after the browser suite, before hosted ELF and Wasm finished.
The complete hook must run again on the new base.

**Limits.** This is a tested admission rule. The kernel proofs
above cover their stated Foundation operations. They do not
prove storage relocation or machine code correctness. A future
extension needs to check object identity, initialized bytes,
alignment, offsets and every relocation, including shared cycles.

### 2026-12-25 · Which write supplied a saved read?

In the [price cap](../../scaffolding/examples/proofs/stronghold_access/capped_price.tower)
the first decision can change the regular price. The next comparison
must see the new number. If both prices happen to be 16, comparing
the output with 16 cannot tell us which element the program read.
A copy also has to read the right element before writing its target.

**Decision.** Combine the [load decoder](../../scaffolding/tests/proof_lean_conditional.tower)
with the [borrowed write proof](../../scaffolding/tests/proof_lean_borrowed_writes.tower).
A read is identified by the operations before it and those that follow
it. Reconstruct the declaration numbers at that position from the
physical instructions. Use the saved slot or owner index there, even
when two slots point to the same element. Follow the checked branch,
including shared code after the decision. No change to user syntax,
generated instructions or runtime checks.

**Proved.** For ordinary array reads, including a capture, a comparison
operand and the source of a direct copy, `actualLoadEvents` connects
the reconstructed instruction to the first scalar action of that
operation. It exhibits the live initialized element, its index, its
value and, for a saved pointer, its earlier binding and surviving
permission. If this name has not written the element, every byte
still matches its value at binding. Otherwise a write through this
name can be observed by the next read.

`latestSupply` identifies the last store or copy to this element
or proves that its initial bytes survive. Even an equal write
counts. All intervening operations leave the element unchanged.
`backedByRead` strengthens the result for a checked path starting
with empty saved slots. The stored number comes from the exact
earlier load into the named slot, or the copy's own in-bounds
read of a different element. The final result requires this
stronger statement. Looking up a number in the slot alone cannot
discharge the proof. Printing a saved number uses the same
`savedBeforeUse` lemma.

`recordedEvents` instantiates the result for both pointer widths
using the exported instructions, every fitting list of initial
values of the recorded length, all branch choices, and each
allocation satisfying the layout premises. The [decision chain](../../scaffolding/tests/proof_lean_decision_chain.tower)
keeps the same body across initializer changes. The preceding
branch result proof specifies which choices the comparisons make.
The new result also covers paths the comparisons do not select.

**Evidence.** On the candidate from `bfe1db7ae` with the four
export and audit files updated, Lean 4.37.0 found no axioms in
841 named cap results and 684 label results. Tower checked
5,933 and 5,460 declarations respectively with identical
reports at one and four workers. The four registered checks
took 258.34 s. Replacing 40 individual proof terms with
expression 1523 gave 80 type mismatches at the altered declarations
across the two worker settings. Use a Release parser-only build with
`-DTOWER_LEAN_KERNEL=ON` and run

```sh
ctest -j2 -V -R '^tower-proof-(lean-)?(capped-price|sale-label|price-changes|trial-price|local-price|branch-price|branch-call)$'
```

For the smaller candidate the full hook reached 227 browser
passes and one skip in 666 s but the overall recipe exceeded
900 s. The rerun passed the core in 395 s before `4d165117f`
changed the recipe. Preserved both journal additions, checked
the combined proof sources against their hashes and started a
new qualification. No checks removed. Jenkins #1105 for the
preceding published Git revision `1f830b5c4` passed in 1,179.451 s
after 145.994 s in queue. The public receipt still referred to
`d9eec2ad2` and the archive gateway returned 404. Publication
could not be verified.

**Limits.** This proof depends on the typed projection, primitive
semantics, layout and proof kernels. It covers ordinary load sites
in the conditional array model. Helper calls and nested block
accesses use separate effect proofs. A common statement for every
scalar action and a proof connecting arbitrary accepted Foundation
to these premises remain open. No backend or concurrency guarantee
follows from this result.

### 2026-12-25 · Following a read back to its allocation

Take the [cap example](../../scaffolding/examples/proofs/README.md#compare-an-array-element-where-you-use-it)
with two equal prices. Copying one over the other still replaces
the source of every byte of the destination. If an array is freed
and a new array is allocated at the same address, the new array
cannot inherit the old initialization.

**Decision.** Prove both facts over the ordered heap actions
already consumed by the checker. The [byte history proof](../../scaffolding/tests/proof_lean_heap_history.tower)
adds no runtime tags. At each scalar occurrence, `historySources`
recovers the unique machine reached by the exact prefix. It proves
that the typed access fits a live block, that the nonzero identity
was issued exactly once, and that the allocation or resize that
issued it constructed this block. No intervening event retired it.

For each byte of a load, `ByteOrigin` follows the value back
through moves and resizes to a checked store at a specific offset.
An overlapping store starts a new derivation even if the value is
unchanged. A transfer needs a live source and an offset inside both
lengths. `exactOrigin` proves both directions of the connection
to initialized bytes. `freshClears` rules out any such derivation
inside fresh capacity with no transfer. Released bytes can remain
in the model. A later access still needs its own live identity.

**Where this applies.** `auditedOrigins` covers each scalar in a
successful heap audit. `verifiedHeap` includes the result alongside
the permission and prefix proofs. For single decisions and chains,
`recordedEvents` now supplies this result for the whole modeled
execution on every path, with any fitting initial numbers and a
successful allocation with the specified layout. `observedBytes`
also checks the actual two recorded histories. For callers,
[the saved read proof](../../scaffolding/tests/proof_lean_caller_scope.tower)
checks the access at call entry as well as at use. Given a checked
history that reached the caller, `incomingReads` recovers the
allocation and byte sources at entry. `completeSegment` attaches
the checked call and cleanup to any such history and gives the same
safety theorem for the combined actions. A valid heap alone does
not establish how it was initialized.

**Checks.** With the parser-only proof build, Clang 19 and Lean
4.37.0, run

```sh
ctest -j2 -V -R '^tower-proof-(lean-)?(capped-price|sale-label|heap|inferred-heap|offset-heap)$'
```

Eight registered tests passed in 283.69 s. Lean reported no axiom
dependencies for the 710 requested sale-label results and 867
price-cap results. Tower independently checked 5,521 and 5,994
declarations with one and four workers. Replacing each of 18 heap
and 13 caller or path proofs with an unrelated lambda, keeping the
data and conclusions fixed, produced 62 rejections at the changed
declaration. These tests exercise replay. The universal statements
above come from the checked theorems.

The preceding revision `5b649af5c` passed the complete local recipe
in 826.792 s after the first run exceeded 900 s. The rerun reused
verified inputs and retained every test, including 151 language
and 27 driver passes and 227 browser passes with one skip. Jenkins
queued it as 4896. Remote qualification and publication are separate
checks.

**Limits.** The proof assumes the typed Foundation projection,
the specified heap transitions and the proof kernels. The histories
start at the model's initial machine. The theorem covers scalar
events in those histories. A general translation proof for every
program accepted by the profile, arbitrary caller environments,
concurrent access and code generation remain open.

### 2026-12-25 · Protecting a borrowed element until its last read

The [sale label](../../scaffolding/examples/proofs/README.md#compare-an-array-element-where-you-use-it)
can read the price twice, then overwrite it through another
reference. A third read through the old reference after that write
must fail, even when both prices are 16.

**Decision.** Express the protection over addresses and over the
whole interval of use. An equal value at the two ends does not rule
out an intervening write. In the [caller proof](../../scaffolding/tests/proof_lean_caller_scope.tower),
`protectedUses` locates every saved read by the length of its
prefix, including repeated reads of the same bytes. From call entry
to that use there is no intersecting scalar store, retirement of
its identity or overlapping allocation. The unique machine at use
permits the typed read. Given a checked history reaching the caller,
`originAtUse` carries each earlier byte source to that occurrence.
The premises include a checked caller view, a compatible call and
the check on its continuation. They do not assume a caller with
arbitrary unverified pointers.

**Proof.** The [permission transitions](../../scaffolding/tests/proof_lean_permission_ranges.tower)
can start or end a borrow, advance a scalar operation or take a
heap event. The relation does not assume loan safety. Starting
with a checked heap history and an accepted permission plan,
`reachableLoans` proves that each live range fits a live block,
shared bytes are initialized, and any two loans are physically
disjoint or both shared, even for different object identities.
`schedulePreserves` also checks the next access against every
loan and preserves the borrowed bytes. `scheduleProgress` and
`finishLoans` give a next step or completion and a path to completion
from every reachable state. Completion leaves no actions, loans
or pending retirement.

`permissionRanges` derives this from the model's `permissionProgram`.
`pathSchedule` attaches it to `recordedEvents` for every modeled
choice of the single decision and chain, all fitting initial prices,
both target widths and any successful allocation meeting the
layout. `readerSchedule` covers a checked call, later uses and
cleanup in `LastReads`. The plan is finite. This proves no termination
property for arbitrary programs. Trust remains in the projection
from typed Foundation, the specified operations and the kernels.
Coverage of the whole profile, concurrent accesses and generated
machine code is still open.

**Reproduce.** Run the eight registered tests in the preceding
entry. They passed in 293.14 s. Lean 4.37.0 reported no axiom
dependencies for 739 sale-label and 896 price-cap results. Tower
checked 5,576 and 6,049 declarations with one and four workers.
In each export, separately replacing the proof of each of the 29
new audited results, `callerReads`, `unchangedCaller` and
`recordedEvents` with expression 1523 left the statements fixed.
All 128 replays rejected the changed declaration.

Apply the two-read edit in the guide. Try limits of 20 and 15,
with and without the late read. Run each as source and as emitted
Foundation, with and without `--profile stronghold`, on both
interpreters with one and four jobs. The 48 permitted runs matched
the expected prints. Stronghold rejected the 16 stale reads before
output. Binding export also rejected both invalid sources before
emitting proof text. Both valid edits passed Lean and both Tower
replays. These are tests of the compiler and diagnostics.

The preceding revision `612d56284` timed out at the local 900 s
limit during its first qualification. The complete rerun with
verified inputs passed in 860.531 s, including all 151 language
and 27 driver tests and 227 browser passes with one skip. No test
was removed. Jenkins queued the revision as 4900.

### 2026-12-25 · Following a copied pointer through an update

[Update an array through a copied pointer](../../scaffolding/examples/proofs/README.md#update-through-a-copied-pointer)
prints 55, 37 and 81. The [competing update](../../scaffolding/tests/proof_invalid/competing_update.tower)
writes 37 to exactly the same word through the original pointer.
It prints the same numbers. Access 4 conflicts with the outstanding
read at 5. The valid program uses the copy up to that last read,
then writes through the original. Neither uses annotations.

**What is proved.** [BorrowRanges](../../scaffolding/tests/proof_lean_heap_borrows.tower)
connects the decision `checkInferred` to the executable heap semantics
in `verifiedHeap`. After any reachable pointer copy, including an
interior address, reconstruct the future loads and stores through
that binding and its descendants. For **each occurrence**, recover
the exact prefix, uniquely reached machine, typed access and
allocation record. Counting the earlier scalar accesses distinguishes
two reads of the same location. Heap events do not advance that
count. The range stays live. Competing uses are physically disjoint
or both shared. A different name for the same address cannot
circumvent a pending exclusive use.

`sourceOfByte` and `readSources` track reads even after writes
through the copy. Each byte either survived from the instant of
copying, with its earlier origin, or comes from a particular
intervening store through that binding. For a store the proof
gives its scalar position, corresponding demand, byte offset and
little-endian value. No later action before this read covers the
byte with a new write or replacement. Equal stores still count.
If this path was only used for reads, the complete word and its
byte sources are already available at the copy.

**Adversarial pair.** `--infer-heap` alone rejects the competing
program before emitting any proof text. In the paired test, both
programs have to pass ordinary execution on exactly the accepted
program's certificate and output at each width. The second code
sequence then admits **no** `LoanRun` under this rule. Lean checks
that negative statement with `noOtherLoans`. It does not trust
the Tower search to decide that there was a conflict. Both
implementations consume the projected code. The projection from
typed Foundation, the operation definitions and the kernels remain
trusted. This proves a property of closed scalar heap programs.
It leaves general profile admission, allocation failure, loops,
concurrency and native lowering open.

**Reproduce.** Build the proof tools as in the
[proof guide](../../scaffolding/examples/proofs/README.md#stronghold-heap-identity-replay)
with Lean 4.37.0 and Tower replay enabled. From the repository root run

```sh
LEAN_NUM_THREADS=2 TOWER_LEAN_JOBS=4 ctest -j2 --test-dir build/proofs -V --output-on-failure -R '^tower-proof-(lean-)?(heap-update|capped-price|sale-label|heap|inferred-heap|offset-heap)$'
```

All ten registered cases passed in 315.95 s. The new paired
export passed in 15.73 s. Lean reported no axiom
dependencies for its 107 named results. Tower checked 1,367
declarations with one and four workers and identical reports.
The standalone Lean kernel accepted all four heap exports with
`leanchecker --from-export`. The other five exports, including
the two price programs, matched the preceding run byte for byte
across the object split.
Substituting expression 1523 for each of ten proof bodies separately
failed at the edited declaration in all 20 runs. Replacing the
competing code with the accepted code at just one width left the
printed values unchanged. All four replays failed at the corresponding
negative theorem. Those failures are argument type mismatches within
the proof. The proof-body edits fail with declaration type mismatches.
Reversing the pair or providing the valid input twice also failed
before export.

As source and emitted Foundation, on both interpreters with one
and four jobs, all 16 ordinary runs printed the same three numbers.
All 16 profile attempts stopped at the unguarded allocation before
output. Only the separate heap proof driver accepts the valid
example. The Playground runs ordinary Tower. The profile still
needs the scoped ownership and failure checks of the array examples.

**Implementation and limits.** Reuse one set of range lemmas in
the caller, permission plan and heap checks. The main proof object exceeded the semantic
memory budget twice as the exporter grew. Grouped the heap history and range generators
in the existing smaller proof object, keeping the same budget.
Fixed an ambiguous import, the declaration of the generator in
its calling module and a mismatched order in the axiom audit.
A reducible byte coverage test avoids classical decision axioms.
All eight relocated caller results are still audited under their
shared namespace. No proof requirement was removed.

The earlier commits `5b649af5c` and `612d56284` passed Jenkins
1113 and 1114 in 1,150.783 s and 1,180 s of pipeline time after
1,733.049 s and 684.266 s of queue time. The job listed both
artifacts. The artifact gateway returned 404 on both attempts and
the public receipt still identified `d9eec2ad2`. For `8f43becd3`
the hook rejected a superseded base after a complete pass.
The fresh run passed in 817.552 s over `46624ec61` with 227
browser passes and one skip. No tests were removed. Jenkins
queued the revision as 4909.

### 2026-12-25 · When a copied reference stops being usable

**Programmer rule.** In the [new example](../../scaffolding/examples/proofs/README.md#copy-a-reference-after-a-write)
`var handle = original;` gives a second name to an initialized
array element. Both can read it. After `*handle = prices[1];`,
copy `handle` or take a fresh address. The name `original` is
stale, even if the numbers were equal or the new copy is never
dereferenced. The owner can update the same element after the
last use of all outstanding names. No lifetime annotations, new
syntax or runtime reference bookkeeping were introduced.

**What the build checks.** The [profile](../../scaffolding/stronghold/array_owner.tower)
recognizes two alias declarations in typed Foundation. Require
a saved source local in this exact frame, its current write
version, a fresh temporary, an exact use of that temporary and
a fresh result slot. Copy the element index and stamp. A later
store refreshes just the name used to write. The first prototype
blamed a previous store for a stale copy. Diagnose the operand
itself and suggest copying the writer. A final unused copy
needs two rows plus cleanup, one fewer row than the shortest
store. No shortcut for unused copies.

**What the proof checks.** [BindingTime](../../scaffolding/tests/proof_lean_binding_time.tower)
records destination, source and index. Replay derives the
source permission from the current binding. Copying uses the
permission without loading an array word. A binding records
three rows for an address, two for a copy or zero for a fresh
permission after a write. `scanAgreement` covers both directions
between the physical slot check and the derived permission plan
given a matching reconstruction and distinct frame slots.
`reborrowSafe` proves that the two alias rows copy the exact
address in the source slot for every compatible frame, preserve
the earlier names and leave the heap unchanged for every tail.
`reborrowCases` checks seven positive and negative decisions.

The scan rejects stale reads even arbitrarily far after the
write. In `DirectStore.NameUse`, `neverUsed` proves that an
expired name cannot occur again anywhere in an accepted sequence,
as a read, a declaration, either operand of a copy or either
argument of a transfer. `afterWrite` uses the strict increase in
row numbers. It invalidates every older name for the affected
element except the actual writing name. No value comparison
appears in the rule. `afterGuard` covers a taken guarded transfer
and `afterTransfer` covers inline and helper writes. The result
is part of `Every` at each write in `allRows`, hence also of
`projectedStores` and `acceptedProgram`. `projected` applies it to
both concrete widths. The separate `recordedHeaps` result uses
these same projections to connect to the event history. The proof still checks the original
program, physical rows, allocation, reads, permission schedule,
output and release.

**Scope.** This extends the scoped, initialized, null-checked
`usize` array with deferred cleanup, constant indices and a
straight-line body. Numeric captures and distinct-element transfer
helpers work. Price branches and writes from saved numbers have
different proof representations and reject this combination for
now. The raw pointer grammar and ordinary Tower remain available.
The proof trusts typed Foundation projection, the executable
definitions and proof kernels. It does not prove the compiler,
all admitted programs, loops, threads or native code generation.

**Checks.** Use LLVM 19, Lean 4.37.0, the rebuilt native compiler
and the parser-only proof build with replay enabled. From the
project root run

```sh
ctest --test-dir build/native -V -R '^tower-driver-stronghold-units$'
LEAN_NUM_THREADS=2 TOWER_LEAN_JOBS=4 ctest --test-dir build/proofs -V -j2 -R '^tower-proof-(lean-)?(copy-reference|bindings|element-store|element-call|index-read|saved-read|previous-price)$'
```

The isolated native driver passed in 217.06 s. All 14 initial
projection tests passed. In 304 interpreter checks across 19 cases,
source and emitted Foundation, both interpreters and one or four
jobs, all 152 ordinary runs agreed with the expected output.
Stronghold accepted 64 and rejected 88 without output. The
exporter made the same eight positive and eleven negative decisions.
Two negative cases cover the unsupported combinations above. The
diagnostic assertion for those cases initially used older wording.
After correcting that expectation, checked the remaining cases
with the same binaries and inputs. For six of the programs, 20
native builds produced the expected output, four stopped before
emitting an executable or IR and all eight accepted ordinary and
profile pairs had byte-identical optimized LLVM and x86-64
`.text`. These are comparisons for those builds.

Adding the final expiry proof exceeded the semantic memory budget
of the main proof object. Moved the existing frame generator to
the smaller object without changing that limit. The isolated
nine-lemma check first caught a malformed pair in the skipped
guard case. After correction, all nine results passed their axiom
audits. The final two registered copy tests passed in 94.30 s,
including 90.90 s for proof replay. Lean reported 546 results
with no axiom dependencies. Tower accepted 5,035 declarations
with byte-identical one- and four-worker reports. The standalone
Lean kernel also accepted the export.

The proof depends on both copies. Replaced each of 18 theorem
bodies separately with expression 1523, including the nine
expiry results. All 36 replays failed at the declaration. Then
changed one argument at a time in the two `.reborrow` instructions
of the exported plan. Replacing the source, destination or index
of either copy failed inside the projection proof in all 12 runs.
This includes replacing the later source by the stale original.
The helper variant with two copied arguments, a write through
one, and a fresh copy of the writer also passed the two kernels
with 546 axiom-free results and 5,035 checked declarations.

**Prior qualification.** Jenkins 1117 passed on `0f3177627`
including `8f43becd3` in 1,183.150 s after 427.642 s in queue.
The artifact gateway still returned 404 and the site receipt
still showed `d9eec2ad2`. For `816e3c240` the first attempt
was superseded. Two cold runs reached the local 900 s limit with
204 and 209 browser passes. The second base changed expression
lowering. Kept all first-edit cases and ran the same recipe using
verified build inputs. It passed in 865.263 s on tree
`0db0603e6` over `f00e94ccd`, including 152 language tests,
27 drivers, sanitizers, bootstrap, 227 browser passes with one
skip and all 299 assets. Verified the archive checksum and 36
files in 27 examples before push. The separate 44 related proof
tests passed in 3,328.72 s while sharing the machine. Jenkins
1119 selected that exact revision.

**Next check.** Retain both names and the source element in
the replay when the value being assigned is a saved number.
Keep rejecting any combination until the proof accounts for
the corresponding Foundation rows.


### 2026-12-25 · Restoring a saved number through a copied reference

[Restore a price](../../scaffolding/examples/proofs/README.md#restore-a-price-through-a-copied-reference)
uses two different kinds of copy. A saved number remains usable when
the array changes. An earlier address of the same element can expire.
The example saves 55, writes 37 through a second name, copies that
name and restores 55. A reference to the second price survives both
writes. On a successful allocation it prints 37, 55 and 37. No
lifetime annotations or changes to the ordinary Tower grammar.

**What changed.** The [profile](../../scaffolding/stronghold/array_owner.tower)
already checked the physical copy and the destination's latest write.
It used to reject combining a pointer copy with a saved-number write
because the proof could not represent that copy. Keep the separate
branch restriction and support this combination on the straight-line
path. The [exporter](../../scaffolding/tests/proof_lean_array_contract.tower)
retains the destination, source and index in a new operation, consuming
one source slot and one reference entry. The write names both the
reference and the precise saved word. The two layouts have to check
independently.

**What is proved.** In [Lifetime](../../scaffolding/tests/proof_lean_last_write.tower),
`forward` checks the source's element and current write version, checks
bounds and requires a fresh destination. It advances by two physical
rows. `exact` proves equality to an independent live-use rule plus the
currency of incoming references needed by the continuation. The new
source occurrence counts as a use, even if the destination is never
read. `Exclusive` at a write quantifies over future uses, including
these copies. `Protects.copyRef` records that both names designate the
same element, with unchanged heap, words and helper arguments. Six new
decisions in `checks` cover renewal, staleness after a write, a later
use through the original, a different index, overwriting a binding
and an unbound source.

`executesCopy` interprets the exact two alias rows for every compatible
source frame and continuation. Both rows leave the heap untouched and
preserve all slots except the temporary and new local. `executesWrite`
takes a successful saved-word step and proves that the two operand
declarations and assignment produce the same heap and single scalar
action for every compatible frame with distinct temporaries and an
unclobbered word source. Reuse the same row definition for straight-line
and branch-local saved-word stores. Include the result in `guarded`
at every such reference write and the two-row result at every
reference copy. Both go through `throughout` into the `Connected`
theorem for each width. `keepsWord` continues to preserve the held
elements and the permission check on the remaining actions.

**Limits.** These statements apply to this executable element model.
Frame compatibility is explicit in the two local row theorems. The
program theorem also checks physical row construction, fresh slot
identifiers, the separate row interpreter for outgoing calls, the
permission scan and the heap history. A full simulation from all
typed Foundation frames to the model remains open. Trust the
projection, model and proof kernels. Build admission does not run
the external proof tools. The scoped owner requires initialized
constant-index elements, a null guard and deferred release. Branch
local bindings still use their own proof language. Keep rejecting
copied references there until both arms and their join are covered.

**Audit.** The first proof of scan equivalence used a simplification
that introduced `propext` into six named results. Replaced it with
Boolean equalities. Lean then reported no axiom dependencies on all
446 results. The first isolated write proof had to unfold both
temporary updates to identify the operand slots. With these two
execution lemmas, Lean audited 448 results without axiom dependencies.
The two registered restore-price tests passed in 161.52 s on a shared
machine. Tower checked 4,770 declarations with one and four workers.
The reports matched byte for byte. Lean's standalone checker accepted
the same export.


**Controls.** Replaced each of eleven proof bodies with expression
1523 and separately changed each of the three operands of the two
copies and two writes. The source, destination and index as well as
the saved number matter. Both worker counts rejected all 22 body
and 24 operand replays. The latter failed at line 1305615. One
changed the later source to the stale original and two exchanged
the saved words individually.

With LLVM 19 and Lean 4.37.0 on Linux x86-64, run

```sh
ctest --test-dir build/native -V -R '^tower-driver-stronghold-units$'
LEAN_NUM_THREADS=2 TOWER_LEAN_JOBS=4 ctest --test-dir build/proofs -V -j2 -R '^tower-proof-(lean-)?(restore-price|update-prices|write-through|return-price|branch-price|local-price|branch-call|price-changes|sale-label|trial-price|capped-price)$'
```

The isolated driver passed in 300.36 s. For fourteen programs, the
separate exporter and the profile agreed on seven acceptances, six
conflicting uses and the unsupported branch. All 224 interpreter
runs matched. Both interpreters, source and re-emitted Foundation,
one and four jobs produced 112 successful ordinary runs, 56
successful profile runs and 56 expected refusals without output.
Controls include expired and unused copies, equal prices, a stale
writer, a competing read through a sibling, an owner update, two
copied addresses, repeated restoration and a chain of three names.
Of 24 native builds on six cases, 20 ran with the expected output.
Four stale inputs produced no executable or IR. All eight accepted
pairs had byte-identical optimized LLVM and x86-64 `.text`. These
are code comparisons on this machine. Timings with concurrent
qualification are functional checks only.

**Previous qualification.** Jenkins 1119 passed on `816e3c240` in
1,150.556 s with 0.001 s in the queue. For the copied-reference
change the first local run lost its base after 812.26 s. On the
updated base a full run reached 900 s with all browser tests
finished. Kept the distinct first-edit checks and used verified
inputs for the repeat. With both hooks enabled, `git commit` on
tree `09fe39944` over `4e49f950a` passed the complete recipe in
854.196 s. All 153 native language tests and 27 drivers passed,
as did ASan, TSan, bootstrap, packaging and deployment verification.
Node had 556 passes and two skips. Playwright had 227 passes and
one skip. Verified the archive hash and all 37 files in 28 examples
before pushing `a90663eb4`. Jenkins 1121 selected that revision.
The earlier published receipt still named `d9eec2ad2`. Local
package checks alone cannot establish public availability.

**Next check.** Keep both arms of a conditional and their continuation
in the proof when the caller copied a reference before the decision.
An old name must remain unusable after a write in either reachable
arm even when both arms happen to return the same value.

### 2026-12-25 · A copied reference across a conditional write

[Choose a price](../../scaffolding/examples/proofs/README.md#keep-a-reference-across-a-choice)
distinguishes keeping a number from keeping the right to use an
address. A writer can pass its address on after both arms use
that name. If one arm writes through a different name, take a new
address at the join. Neither the observed branch nor the stored
number can prove that a particular address survived.

**Decision.** Allow a checked copy before or after a decision
and between successive decisions. Keep the scoped owner, null
test, initialization, constant indices and deferred release.
Keep the existing arm-local rule requiring a direct address.
The compiler still checks the live write version on every copy
and compares writer identities before renewing a slot across
a join. Reject even an unused copy of an expired reference.
The ordinary pointer grammar and code generation are unchanged.

**What the proof checks.** Keep a distinct copy operation in
the [projection](../../scaffolding/tests/proof_lean_array_contract.tower).
[Lifetime](../../scaffolding/tests/proof_lean_last_write.tower)
reconstructs the exact two declaration rows. The frame proof
requires a fresh local and an unchanged source, heap and saved
numbers. It applies to every compatible input frame. For
conditional paths separate the use of the source from binding
the new name. This lets the existing scopes observe both names.
The source use is a permission check with no heap read. Version
stamps give order on a path, with a logical binding step of
three ticks. They give no physical offsets. The row decoder
counts exactly two rows, and the slot checker locates the new
local in the second row. The separate target check retains
the source element even if there is no later load.

[LiveCopies](../../scaffolding/tests/proof_lean_conditional.tower)
ranges over every decomposition of a path at a copy. It obtains
a scan of the prefix, a live source at the recorded index, an
unused distinct destination slot, the element bound and a
successful continuation under the new name. The proof uses
`actualTargets`, `fromStart` and `scannedExact`. No equality of
the stored values enters this argument. `forkCopies` applies to
both choices. [chainCopies](../../scaffolding/tests/proof_lean_decision_chain.tower)
uses the result for every list of choices. Both are required
by the exported program theorems. `BindsSlot` retains the true
binding operation when a read is traced to an address or a copy.
A shared reader with no intervening write through its name
keeps the original bytes. The checker still distinguishes a
read after a write through that same name.

**Limits.** Trust the projection from typed Foundation, the
model of memory and the kernels. The proof covers this fragment
and the exact exported projections. Compatible frame premises
remain explicit for individual row execution. Full simulation
from all compiler frames, arbitrary subobject references,
branch-local pointer copies, escaping references, thread
safety for arbitrary programs and backend correctness stay
open. The profile runs without external proof replay.


**Checks.** The first proof used propositional extensionality in
sixteen declarations. Replacing the Boolean equivalence with
direct reductions cleared them. After strengthening the result,
updated the callers that unpack it and repeated the audits. On
Linux x86-64 with LLVM 19 and Lean 4.37.0 the registered pair
passed in 133.84 s. Lean reported no axioms for 775 named
results on the example and 933 on a version with a second
conditional restore and a final copy. Standalone Lean and Tower
with one and four workers accepted both exports. The Tower
reports agreed byte for byte on 5,654 and 6,129 declarations.
Replacing fourteen proof bodies separately gave 28 rejections.
Changing fifteen operands separately gave 30 rejections. Each
failed at the auxiliary proof on line 1711187, earlier than
the enclosing declaration expected by my first test. Controls
include the untaken source, both writers and expired names
after one and two joins.

The profile driver passed in 273.06 s. The exporter accepted ten
examples and rejected eight, including equal-value writes,
unused stale copies and different writer slots. Of 288 interpreter
runs on these eighteen programs, 144 ordinary runs and 80
profile runs produced the expected output. The other 64 returned
the expected diagnostics without output. These cover source
and re-emitted Foundation, both interpreters, one and four jobs.
Of 24 native builds, 20 ran correctly and four failed without
producing IR or an executable. For the eight accepted pairs,
optimized LLVM and the x86-64 `.text` bytes matched exactly.
Concurrent qualification makes these functional checks only.

```sh
ctest --test-dir build/native -V -R '^tower-driver-stronghold-units$'
LEAN_NUM_THREADS=2 TOWER_LEAN_JOBS=4 ctest --test-dir build/proofs -V -j2 -R '^tower-proof-(lean-)?(choose-price|restore-price|update-prices|write-through|return-price|branch-price|local-price|branch-call|price-changes|sale-label|trial-price|capped-price)$'
```

The other 22 registered checks passed in 1,405.99 s in an
isolated proof build before strengthening the read results.
This separate replay is outside the timed release recipe.

**Previous qualification.** Four cold runs for restoring a price
reached 900 s. Three repeats were superseded by concurrent pushes
after 405.29, 160.57 and 770.79 s. Retained the checkpoints from
each run, reviewed the slowest browser cases and kept the
distinct first edits, fault contexts and platforms. The full
recipe on tree `b08d6f7db` over `20358daeb` passed in 844.208 s
with verified build inputs. ASan, TSan, all 154 native cases
including restore-price, all 27 drivers, differential suites,
bootstrap, packaging and verification of 299 deployed assets
passed. Node had 556 passes and two skips. Playwright had 227
passes and one skip. Verified the archive against SHA-256
`8475544573fe4a869b6391fd8839992caf7da94a1424b912b9b6e83d4762a1a5`,
compared 38 files in 29 packaged examples and checked the
base and committed tree before pushing `f58b293a1`. Jenkins
1125 selected the exact revision, with queue item 4935 waiting
one millisecond. Record remote qualification separately.

### 2026-12-25 · What does a copied reference read?

**Gap and decision.** The read interval and byte origin proofs
already tracked a copied address. Two stronger claims about all
the updates between a binding and a load only quantified over
direct address operations. A read made through a new name did
not instantiate those claims. Require both kinds of binding in
[CurrentReads and SharedReads](../../scaffolding/tests/proof_lean_borrowed_writes.tower)
and in [ArmReads](../../scaffolding/tests/proof_lean_conditional.tower).

The proof uses the actual binding, including its source when
copied. `bindingVisits` exposes a prefix with the extra check
on that source just before the new binding. `bindingWords`
proves that neither binding reads or writes an element. From
that point the permission proof follows the same name and
element through the intervening operations. A current read
follows updates by the writer through to the value that the
machine supplies. A shared read with no intervening write by
that name retains the original bytes. These proof obligations
are also part of the exported decision chain. Runtime admission
and code generation are unchanged.

**Replay.** Rebuilt the proof tools and replayed the one-choice
and two-decision examples with the stronger result. The registered
choose-price pair passed in 110.11 s. The two audits now report
777 and 935 names free of axioms. Lean's standalone kernel and
the Tower kernel accepted the exports, with 5,656 and 6,131
declarations respectively on each Tower worker setting.
Replacing each of twelve proof bodies separately in the second
export with expression 1523 produced 24 declaration type errors
at their expected lines. Reuse the commands above. This does
not yet imply safety of every program accepted by the profile.

**Build decision.** Testing a further extension in isolation
reached the semantic memory limit while compiling the main
proof object. Move the existing read-proof generator to the
decisions object and call the same entry point. The limits,
checks and exported statements stay unchanged. Rebuilt against
`f58b293a1`, compared the one-choice and two-decision Lean
sources before and after the move and compared the Tower
kernel binaries. All three comparisons were byte-identical.
The branch-local extension remains separate.

**Next check.** Track the first and final use of a name copied
inside an arm. Reject a use of the old name after writing through
the copy and prove the new name cannot escape to the continuation.

### 2026-12-25 · Copying an address inside a branch

A name introduced by copying an address has a first use and
a final use in that arm. The other arm sees the original
references. A local writer cannot escape by becoming the new
writer of the outer reference. After a conditional local write
use a fresh address in the continuation.

**Decision.** Extend the [scoped array checker](../../scaffolding/stronghold/array_owner.tower)
to validate the two consecutive declarations of a temporary
and the new reference. The first operand must refer to
an available current slot. Each alias has to be fresh. Check
the previous writer before transferring a pending first use.
The new name starts at the current version of that element.
A copy can be its only use. The closing walk consumes the same
two rows, rejects pending uses, and leaves slots occupied and
inaccessible. The compact read-only form switches to the same
per-element table as interleaved readers if it sees a copy.

**Row decoding.** A pair of aliases may also introduce a store
or a call. Decode the longer instructions first and then accept
a pair only if the second operand names the first temporary.
The complete reconstruction checks every slot in both arms
and compares the rows. A source name and a slot are independent
of the number that is stored in memory. No change to the
ordinary Tower grammar or backend.

**Program checks.** [Local offer](../../scaffolding/examples/proofs/stronghold_access/local_offer.tower)
prints 55, 37, 37 or, with 40 changed to 30, prints 81 twice
when allocation succeeds. In the first arm use `price` instead
of `offer` for the second copy and Stronghold rejects it. An
equal-value write still changes the version. A second example
takes a fresh address after the first choice, restores a saved
number through a new local reference and prints 55 twice more.

On Linux x86-64 with LLVM 19 the unit driver passed in 349.39 s.
Twelve good and ten bad inputs had the expected admission
and proof export results. For both interpreters at one and
four jobs on source and emitted Foundation there were 176
ordinary successes, 96 Stronghold successes and 80 expected
rejections without output. The cases include the opposite
arm writing, losing an outer or an inner writer, a pending use,
an unused copy, a copy after an index write and taking a fresh
address. Eight additional Foundation edits changed temporaries,
operands, index or order. Ordinary emission succeeded on all eight.
All 16 Stronghold checks failed without emitting an artifact.

For the original offer, the other outcome, the equal-value stale
read, a copy from a local, a stale use in the other arm and the
second decision, tested native source and Foundation emission in
both profiles. Twenty of 24 builds ran with the expected output.
All four invalid Stronghold builds left no executable or optimized
IR. For the eight accepted pairs the optimized LLVM files and
x86-64 text matched byte for byte. This comparison cannot prove
backend correctness. Concurrent qualification precludes timing
comparisons.

**Proof.** The initial single decision passed both registered
tests in 129.43 s with 777 names audited and 5,656 declarations
checked. A first use does not identify the final use of a
reference read several times. Strengthen the proof to quantify
over every binding, including copies. `slotAccess` shows that a
later mention of an existing slot must be a read or a renewal
for the same element. A second binding would require an empty
slot. `finalMention` decomposes a finite list at its last such
occurrence. A first use rules out the empty case.

`localLifetime` combines these facts and the existing closure
proof. The name has a first use and a final read or renewal in
that arm. There is no mention of that name later in the arm
or in the continuation. Copying counts as a use of the source
without loading an element. The result is required by
`ForkLinked` for both arms, and by `ActiveScopes` at each
decision along any selected path through a chain. This concerns
the interpreted visits of the reconstructed Foundation rows.
It trusts the extraction, the machine model and its primitive
contracts, and the proof kernels. The ordinary build runs the
admission check. Proof generation and replay are separate.

**Replay.** Both registered tests passed again in 271.82 s.
The final single and double decisions passed 780 and 938 named
axiom checks in Lean 4.37.0, the standalone Lean checker and
the Tower checker at one and four jobs with 5,661 and 6,136
declarations respectively. One early replay started before
the checker linked. Reran both worker counts once the checker
existed. Replacing each of eleven bodies including all three
new theorems with expression 1523 produced 22 declaration type
mismatches at their own lines. Twelve individual argument
changes to the two-decision plan produced 24 argument type
mismatches on line 1,714,879. These include substituting a
source, the stale outer writer, the local from the other arm
and the local from the first decision. Use the build and replay
instructions above with the local-offer pair. To reproduce the
second input add `var previous = *price;` immediately after
declaring `price` and put these statements after the final
indexed print in the null guard.

```tower
var next = &prices[0];
if prices[0] < 45 {
    var restored = next;
    *restored = previous;
    print(*restored);
    var current = restored;
    print(*current);
} else { print(*next); }
```

```sh
ctest --test-dir build/native -V -R '^tower-driver-stronghold-units$'
LEAN_NUM_THREADS=2 TOWER_LEAN_JOBS=4 ctest --test-dir build/proofs -V -j1 -R '^tower-proof-(lean-)?local-offer$'
build/proofs/tower-proof-check "$PWD/scaffolding" --record-bindings "$PWD/chain.tower" > Chain.lean
```

**Qualification.** The earlier copy work hit the 900 s limit
during deployment verification. A repeat missed the Wasm
callback time bound on revision 2 at 1,032,804 ns for repair
versus 285,864 ns fresh, with 36 of 37 operations executed.
There were no wrong results, refusals, fallbacks, history
failures or excess peaks on that fixture. Kept the threshold
and all distinct tests. A new main superseded the next run
after 516.85 s. Include the two sets of copy checks in the
same full qualification after reconciling the compiler change.
Record stage and test timings in the local qualification log.

**Next check.** Trace every outstanding loan in the checked heap
schedule back to a distinct grant. Two equal shared reads can
cover the same bytes. Returning one must retain the other and
the bytes must remain untouched for its entire lifetime. The
general safety theorem for the profile remains open.

### 2026-12-25 · Which grant protects this byte?

**Decision.** Prove a fact about the permission plan at every
reachable step. A saved read can appear twice with exactly the
same identity, address, width, permission and value. Equality
of their values does not distinguish their lifetimes. Granting
a second reader and returning one reader must leave the older
one protected.

The [permission proof](../../scaffolding/tests/proof_lean_permission_ranges.tower)
numbers grants by the length of the remaining plan immediately
after the grant. This position is proof data only. `GrantStack`
pairs the actual list of active loans with strictly increasing
positions from newest to oldest. An advance consumes a real
heap action. A lend adds the new position at the front, a drop
follows `returnOne` and removes exactly one entry. The proof
does not depend on distinct read descriptors.

`grantOrigins` shows that each outstanding entry has a reachable
grant in the same trace. At that grant its whole span fit a live
block. Every intervening heap action left the range untouched,
and all the bytes and the aggregate read are preserved. This
is stronger than equality of the final contents. Writing the
same bytes is still a write. An initial use of the library
associativity lemma introduced propositional extensionality.
Use the existing direct induction `joinActions` to keep the
axiom list empty.

The first version passed the local-offer pair in 121.53 s.
The single and double decisions above gave 784 and 942 axiom
audits and 5,670 and 6,145 declarations each at one and four
Tower workers. Lean's standalone checker also accepted both.
Substituting expression 1523 separately for eleven proofs,
including the four new lemmas, produced 22 type mismatches at
the altered declarations.

**From a grant to its source.** Generalize the [byte
origin lemma](../../scaffolding/tests/proof_lean_heap_borrows.tower)
to any boundary. A load need not immediately follow a protected
interval. Keep the existing load result as a corollary.
`consumedActions` erases just the grants and returns, relating
the remaining actions to the executable heap semantics. The
prefix ending at the grant and its untouched suffix must reach
the same machine as the permission path by determinism.

Given the checked history leading to the initial machine,
`grantSources` locates the allocation or resize that issued the
borrowed identity, and for a shared loan gives the source and
value of every byte at the grant and at the current instruction.
The original derivation extends only through disjoint operations
and reads. This excludes an intervening equal store and a
replacement object at the same address. No initialization is
assumed for an exclusive construction loan. A caller supplies
the history of its own incoming state. A closed run from the
empty heap uses the empty history.

`CheckedSchedule` now requires these results in every reachable
state in addition to progress, preservation and completion of
the plan. The model concerns checked finite heap and permission
histories. Translation to those histories, primitive contracts,
the checkers and backend behavior remain explicit boundaries.
This does not settle concurrent scheduling, safety of all admitted
programs or Rust parity.

The second run of the same local-offer pair passed in 142.14 s.
The first and second projections passed 787 and 945 axiom
audits respectively. Lean's standalone checker and Tower with
one and four workers accepted both exports, with 5,675 and
6,150 declarations. All 26 substitutions were rejected.

### 2026-12-25 · Returning the newest matching loan

**Observation.** Tower appended grants to its vector and erased
the first match starting at index zero. The proof put a new grant
at the front of its list and removed the first match in that
list. Two identical shared grants alone conceal the discrepancy.
Borrow the same initialized word twice with a shared loan for
an interior byte in between. Returning the word once used to
leave the vector in byte, word order. The proof expected word,
byte in order of acquisition. The older grant's position matters
to the proof of which bytes it protects. There was no conflicting
write in this example.

**Change.** Scan backward in [the Foundation model](../../scaffolding/compiler/foundation_memory.tower)
and shift the entries after the match in order. The
[lifetime test](../../scaffolding/tests/execution_meaning.tower)
failed at the order assertion before this change and passed
afterward at both widths. It checks protection by the surviving
word, denial of another return after both word loans end, and a
disjoint exclusive grant next to the still protected byte.
No application bookkeeping or annotation is required.

**Representation.** `closeLatest` describes the effect of
searching from the end of an oldest-first list. `pushGrant`
and `popGrant` show that reversing this list agrees with a grant
or return on the newest-first list, including a missing match.
An early proof used function extensionality when simplifying a
branch. Exposing the exact option bind before splitting keeps
the proof axiom-free. `vectorFollows` constructs a vector history
from the same permission steps at every reachable prefix of a
checked plan. Reversing its current vector gives exactly the
active loan list, including multiplicity and order. The
correspondence is proved for the two mathematical operations.
The link to the concrete Tower loop is tested.

The first replay of this change passed the registered pair in
126.32 s. The two conditional projections passed 793 and 951
named axiom checks. The standalone checker and Tower replay
at one and four jobs accepted both, with 5,691 and 6,166 Tower
declarations. Replacing each of 19 proofs in turn, including
all six new ones, gave 38 rejections at the altered declarations.

**Does the order change a decision?** Prove that an
acquisition-order vector and the corresponding newest-first
list give exactly the same answer on *any* candidate continuation.
An incorrect return or a write too early is as important as a
successful run. `scanReverse`, `checkGrants` and `checkRetirement`
relate the scans. `vectorDecision` proves equality for all plans
by induction, including moving a block and retiring the old
identity. `vectorSchedule` gives that equality at every reachable
prefix of a checked plan, even for continuations that fail.
Both functions share the heap primitives. This is a proof
about the executable definitions in the export.

Exercise the actual Tower model on the relocated word, interior
byte and repeated word in the [heap example](../../scaffolding/examples/stronghold_heap.tower).
Export the two survivors of the first return at each target width.
Check their exact order against both definitions. In addition to
the concrete run, `vectorControls` checks 15 decisions per width
including reads during an exclusive grant, conflicting stores,
wrong identity or permission, premature release or move, and
outstanding loans at the end. The source program supplies no
lifetime annotations or proof terms.

**Reproduction.** With the Linux parser-only Lean kernel build,
Clang 19, LLVM 19, Lean 4.37.0 and the bootstrap compiler, build
`tower-proof-check` and `tower-check-lean`. Run
`LEAN_NUM_THREADS=2 TOWER_LEAN_JOBS=4 ctest --test-dir build -V -j1 -R '^tower-proof-(lean-)?(heap|local-offer)$'`.
All four passed in 154.63 s. The heap and two conditional exports
had 206, 799 and 957 axiom-free named declarations. The standalone
checker and both Tower configurations accepted the three exports
(1,700, 5,705 and 6,180 declarations). Replacing each of 25 proof
bodies in the second conditional export gave 50 rejections at the
altered lines. Swapping just the two links of the survivor list
in the heap export left the result and plan untouched. All three
replays rejected `rejectedPermissions`. Editing only one width
at a time also failed elaboration at that theorem.

**Next check.** The existing `permissionRanges` theorem connects
accepted closed heap plans to `CheckedSchedule`. Prove the
converse for the permission check and identify the first
invalid step of a rejected plan, including a plan that ends
with a live loan.
The full profile still needs a proof that every accepted
Foundation program supplies the required history and plan.

**Qualification of the preceding work.** Jenkins #1125 passed
on `f58b293a1` in 1,155.020 s including allocation after a
0.001 s queue wait. Its two artifact downloads returned HTTP
404 and the public receipt named `d9eec2ad2`. On the next tree
`b7e5c96d2` over `228ed5a73` the full hook timed out at 900 s
after 222 browser passes. No receipt or commit followed that
attempt. Retained all distinct graphics, editor and mobile
checks. A complete rerun with verified build inputs passed in
824.595 s. It included 156 native and 27 driver tests, ASan and
TSan, 556 Node passes and two skips, 227 browser passes and
one skip, bootstrap comparison, platform packages, differential
tests and deployment verification. Verified the archive checksum
and 40 files in 31 examples before pushing `f3f42143a`.
Jenkins #1129 succeeded on the exact commit. Queue 4948 waited
40.301 s. The reported pipeline duration of 1,200.795 s includes
a further wait for a Linux executor. The 20-minute timeout
started after allocation and covered checkout through archiving.
All 299 assets matched locally on Jenkins. Both artifacts were
listed but the gateway returned 404 and the public receipt
still named `d9eec2ad2`. Publication remains unverified.

### 2026-12-25 · Does every legal permission plan pass?

**Result.** For live initial loans the checker accepts a proposed
plan if and only if it satisfies `Permissions`. This is completeness
for an existing judgment. It does not require inferring a plan for
every source program. [`permissionExact` and `vectorExact`](../../scaffolding/tests/proof_lean_heap_borrows.tower)
give the two equivalences. `programPermissions` lifts the result
to every successful heap projection. [`everyPlan32` and
`everyPlan64`](../../scaffolding/tests/proof_lean_heap_permissions.tower)
specialize it to the compiler exports for the heap example, still
universally quantified over every proposal including rejected ones.

The rule for returning a loan permits removing any matching grant.
The executable checker picks the first in its newest-first list.
In the reverse direction, generalize the remaining list to any
other with the same multiplicity of each descriptor. Membership
alone loses a second equal reader. `matchReturn` removes exactly
one grant on both sides and preserves all other counts. `initializedGrant`
uses the existing missing-byte witness, moved next to the read
rule, to establish that a shared loan can read every byte. No
additional work is inserted into compiled programs.

Several standard permutation lemmas required propositional
extensionality. A split under an existential also required
function extensionality. Direct induction with counts and splitting
the equality before choosing the returned list needed neither.
The first audit exited with a report-order mismatch after successful
Lean elaboration. Moved two print requests to the expected location
and left the strict comparison intact. The four registered tests
above passed in 250.05 s under concurrent qualification load.
The heap and local-offer projections had 220 and 811 named axiom
audits. The standalone checker and Tower with one and four workers
accepted them, with 1,719 and 5,723 declarations. Replacing each of
19 proof bodies with expression 1523 in the original heap export
gave 38 rejections at the changed declarations.

**Qualification.** The initial hook for the grant work on
`63ebae4a6` over `235540d08` reached the 900 s limit after
223 browser passes. The slowest cases exercise shader emission,
compiler comments and mobile operations. Kept those distinct
checks. Verified inputs reduced the time for platform handoffs
from 600 to 14 s and x86 differential testing from 449 to 45 s.
Stopped that rerun after 694.87 s because `4cafa654a` superseded
the base. Neither run produced a receipt or commit. Reconciled
the linker changes and verified the original seven input hashes
before combining the proofs for fresh qualification.

### 2026-12-25 · Where does an invalid permission plan fail?

**Diagnostic proof.** The [proof exporter](../../scaffolding/tests/proof_lean_permission_diagnostics.tower)
constructs a cursor over the heap, live loans and pending actions.
`diagnosisExact` relates a separate procedure for locating errors
to the Boolean permission check. `rejectedAtFirst` characterizes
rejection by the inductive judgment with live initial grants.
The reported zero-based position admits a successful walk up to
that point and a failure there. `onlyFirst` proves the position
and reason are unique. `samePrefix` rules out repairing an invalid
operation by changing only later steps. It deliberately excludes
an incomplete plan. Appending a missing return can repair that.

`reportedConflict` exhibits the request, an actual outstanding loan
on the same allocation, both strict interval tests and an exclusive
participant. `conflictByte` gives a byte belonging to both when both
lengths are positive. An empty interior range can satisfy the two
strict endpoint comparisons. The existing conservative policy for
that case is unchanged. Neither comparison by itself establishes
a common byte for an empty range.

The [heap example](../../scaffolding/examples/stronghold_heap.tower)
relocates the shared word and later writes it. Thirteen outcomes
at each width distinguish an unreadable range, shrink or move with
active loans, a pending retirement, stale identity, an unmatched
return, missing or extra actions and a conflicting write. Stopping
after 15 steps leaves a reader. Advancing then conflicts at step
15, even if the next instruction returns the reader. Closing it
first permits the rest of the plan. The first version of the
fixture's pattern match depended on choice and propositional
extensionality. Emit the ordinary exhaustive match locally instead.
All named results must pass the existing empty-axiom audit.

These are positions in the exported proof plan. Mapping the
diagnostic to the originating Foundation instruction and user
source is a separate step. The checker still needs a general
proof relating all admitted programs to the modeled plans.

The registered heap audit passed in 36.36 s, including all
234 axiom checks. Lean's standalone kernel and Tower with one
and four workers accepted the export of 1,799 declarations.
Changing the result from step 15 to step 16 or changing the
reason to an unknown loan caused the proof to fail at the same
theorem. Substituting a different lambda for each of the 14
new and 19 previous theorem bodies gave 66 rejections at the
expected lines. The full [repository recipe](../../AGENTS.md#tower-jenkins-recipe)
remains a separate check of the combined change.

### 2026-12-25 · A return after failure

The model's shared and exclusive grant paths already stop on a
failed access. A matching return could still remove the loan. A
denied write through the owner showed this in the native lifetime
suite. Make `meaning_end_borrow` observe the same two stop
conditions. The first undefined access can leave a running
transcript. A resource failure can stop a run without recording an
undefined access. Neither permits a change to live permissions.

Build `tower-execution-tests` in a native Release LLVM 19 build and
run `ctest -V --no-tests=error -R '^tower-stronghold-lifetimes$'`
in the build directory. The initial fixture needed the reserved
Foundation stack for checked replay. Replay now passes before the
failed write. Removing either guard separately failed the intended
assertion, as did removing both. The restored test passed in
3.65 s on both modeled widths. This checks a model API directly.
There is no evidence here of an accepted source program continuing
after failure, nor a theorem about the evaluator implementation.

### 2026-12-26 · From a rejected access to its instruction

Two different checks need to explain where a loan conflicts.

* For an explicit permission plan, count only the scalar actions
  before the first failed advance. For a verified heap program,
  `LoanReport.blamesEveryAccess` proves that an advance rejected
  for a conflict has a site. `blamedSite` goes back from the site
  to the first failing step, its request, a conflicting live loan
  and the executed instruction prefix. `siteBinding` connects the
  source slot to the requested interval. A failed grant or a plan
  missing its last return does not accuse a load or store.
* The [backward search](../../scaffolding/stronghold/heap_loans.tower)
  starts at the last access. It reports a conflicting pair and
  the copy whose destination still needs protection. This pair
  need not be the first conflict in execution order.

In the explicit example, permission prefix 12 selects a load at
instruction 24. An extra advance after prefix 15 conflicts at store
28, through slot 96 or 192 according to the pointer width. Lean
rejected substitution of either adjacent position, the wrong slot,
and swapping the load and store at the same address in either
direction. The intermediate four-test run took 171.25 s and
both Tower worker counts rejected all 41 replaced proof bodies.

For inferred permissions, retain the index of the declaration in
the typed program. Walk the projection once on conflict. Count
accesses from one and instructions from zero, skipping functions
and types. Map the store target and load operand to the source.
Lowering often introduces a read without a span. Use the copying
declaration for that location. Without a span, report the instruction.
Keep source paths inside the frontend's lifetime. Export only
numbers and access modes. The first build needed the frontend
environment declaration. The intermediate driver passed six tests
in 91.09 s without changing the heap proof export.

[CopyConflict](../../scaffolding/tests/proof_lean_copy_conflict.tower)
executes the prefix up to the reported alias, reconstructs the
suffix's demands, and checks the selected pair. `protectedAt`
proves that any legal loan assignment protects that destination.
`verified` proves the reported positions check and there can be
no such assignment when those demands overlap on the same
allocation through different paths and one writes. This supplements
the independent rejection of the whole competing program.
The theorem checks the projected code. It trusts projection and
does not establish the compiler's source map or a general
correspondence between all search results and the proof.

| Competing program | Copy instruction | First access | Later access |
| --- | ---: | --- | --- |
| [Forwarded writer](../../scaffolding/tests/proof_invalid/loan_conflict.tower) | 5 | Write 1 at 8 | Write 3 at 14 |
| [Original writes](../../scaffolding/tests/proof_invalid/competing_update.tower) | 12 | Write 4 at 21 | Read 5 at 23 |

Both standalone `--infer-heap` commands returned 1 with no proof
output. See the [source example](../../scaffolding/examples/proofs/README.md#update-through-a-copied-pointer).
An unchanged-value store still failed. A renamed copy with shifted
lines, CRLF and a Unicode comment reported 12:3, 13:5 and 14:10.
Another copy moved the report to that declaration. Writing beside
the reserved word or through the copy passed inference and Lean.
The build profile's restrictions on raw allocation are unchanged.

With LLVM 19, Lean 4.37.0 and the parser-only proof build, run
`ctest -V --no-tests=error -R '^tower-proof-(lean-)?(heap|inferred-heap|heap-update|offset-heap)$'`.
Six tests passed in 92.64 s on 5afe1da20 plus the changes.
Lean's standalone checker and Tower with one and four workers
accepted 1,879 and 1,451 declarations. All 251 and 139 named
audits were axiom-free. Replacing 50 and 11 theorem bodies one
at a time produced 122 rejections at the expected lines. Lean
also rejected five plausible substitutions of real instruction
positions, including a different store with a matching ordinal
and a later read of the same address through the owner.

The preceding permission proof at 5f905c033 passed the full local
recipe in 842.767 s on retry and Jenkins #1132 in 1,148.068 s
after a 0.001 s queue wait. The gateway returned 404 for both
artifacts on two attempts. The public receipt still named
d9eec2ad2. Publication remains unverified.

### 2026-12-26 · Which byte do the two pointers share?

Keep the scalar history and positional evidence separate. The proof
driver reports the two operand slots, allocation identity and first
shared byte. The [checker](../../scaffolding/tests/proof_lean_copy_conflict.tower)
recovers the slots from the actual store and load operands, before
propagating aliases. It indexes the scalar history by the reported
access numbers. This avoids treating equal values, or two distinct
names for the same pointer, as interchangeable.

* `boundaryClaims` relates the suffix reconstructed at the copy to
  the complete history, dropping exactly the preceding loads and
  stores. `realized` uses [the executed prefix](../../scaffolding/tests/proof_lean_loan_sites.tower)
  to recover the matching access, its mode, a binding for the slot
  and an element of the same nonzero allocation.
* `sharedByte` requires a successful heap program check, a verified
  competing pair and agreement with the reported details. It proves
  that both instructions access the reported allocation, at least
  one writes and the reported byte lies in both nonempty intervals.
  Every address in both intervals is at least that byte.
  `byte32` and `byte64` instantiate the theorem on each projection.

| Uses | Pointer width | Slots | Allocation | First shared byte |
| --- | ---: | --- | ---: | ---: |
| Write/write | 4 | 44, 60 | 1 | 4194304 |
| Write/write | 8 | 88, 120 | 1 | 4194304 |
| Write/read | 4 | 68, 72 | 1 | 4194316 |
| Write/read | 8 | 136, 144 | 1 | 4194328 |

These are modeled addresses and frame offsets. Both ordinary
executions have the expected output. The theorem applies to the
checked projection and the specified copy rule. It still trusts
the translation from typed Foundation and the source map. General
admission and correctness of search on arbitrary programs remain open.

The same six tests as above passed in 121.40 s during qualification.
Lean 4.37.0 reported all 263 and 155 audited declarations free of
axioms. Use a dense pattern match in `contact`. The sparse match
introduced choice and propositional extensionality in the proof.
Standalone Lean and Tower with one and four workers accepted
1,917 and 1,511 declarations. For each example on each width, Lean
rejected substituting the other slot for either operand, a different
allocation, the next byte inside the overlap, the exclusive upper
bound and the preceding byte. All 24 errors occurred at the
changed application while checking the original unmodified program.
Replacing 62 and 23 theorem bodies independently gave 170
rejections with one and four Tower workers at the changed lines.

The earlier tree 1e81890f8 on 5afe1da20 hit the 900 s local
deadline after the browser suite. The retry passed the complete
recipe in 821.013 s, including 227 browser passes and one skip.
The hook refused to commit after main advanced. Integrated
a76e521a1 before qualifying the combined changes.

### 2026-12-26 · May the update be skipped?

[Optional offer](../../scaffolding/examples/proofs/stronghold_access/optional_offer.tower)
uses a normal `if` to update a price through a reference when an offer is
below a limit. The earlier rule required an `else` block. On successful
allocation the example prints 37. Lowering the limit from 40 to 30 leaves
the original 55. No lifetime, permission or proof annotations are needed.

**Build rule.** After type checking, [the array checker](../../scaffolding/stronghold/array_owner.tower)
checks the comparison, every present arm and the continuation. Only a
price comparison admits the optional alternative here. A missing
alternative contributes no writes and introduces no names. The join
still considers every possible write. A later use through another
name fails even if the branch would be skipped on this input or both
prices are equal. A write through the same reference preserves it.
Borrowing the updated element afresh remains valid.

A comparison and a guarded transfer can both have a five-instruction
body. Distinguish them by following the typed condition to the
comparison or guard call. A stale use after a comparison points to
the use. A conflicting guarded transfer points to the store. The
[driver tests](../../scaffolding/tests/driver_stronghold.tower)
include consecutive comparisons, a copied number, a stale reader
and an out-of-bounds read in an untaken arm, from source and
emitted Foundation.

**Proof.** The exporter matches each decision to its comparison node
while the frontend is live. The owner rows independently include
`[0,0]` for an absent alternative and `[12,0]` for a present empty
block. The checker reconstructs both arms, with no operation allowed
behind the absence tag. `skipFork` and `skipChain` prove that taking
the false path at such a decision goes directly from the common
prefix to the continuation. The lifetime and cleanup theorems still
cover all paths, including paths that the sample numbers never take.

* [One comparison](../../scaffolding/tests/proof_lean_conditional.tower).
  For fixed program, operations, slot indices and rows,
  `projectedTest` proves the comparison is unique. Split at the last
  load. A direct use has a comparison next. A saved value has an
  operand declaration next. Use decidable inequality for these two
  tags. Dependent elimination on the different numerals introduced
  propositional extensionality in the first draft.
* [Consecutive comparisons](../../scaffolding/tests/proof_lean_decision_chain.tower).
  Recover the compared slot and literal, then the branch boundary
  after the left arm. The same marker and the same next slot leave
  identical remaining rows. Induction proves `projectedTests` for
  the full sequence, even when two results would print the same
  number. These statements do not assume equal final slot counts.

**Replay.** With LLVM 19, Lean 4.37.0 and the proof build enabled,
run the following from the repository root.

```sh
LEAN_NUM_THREADS=2 ctest --test-dir build/proofs -V --no-tests=error -R '^tower-proof-(lean-)?optional-offer$'
build/proofs/tower-proof-check "$PWD/scaffolding" --record-bindings "$PWD/both.tower" > Both.lean
lean -o Both.olean Both.lean
```

Create `both.tower` from this driver fixture before the last two commands.

```tower
import tower;
var a = alloc(usize, 2);
if a != null {
    defer free(a);
    a[0] = 55;
    a[1] = 37;
    var p = &a[0];
    var q = &a[1];
    var old = *p;
    if *q < 30 { *p = *q; }
    print(*p);
    if old < 60 { *p = *q; }
    print(*p);
    print(old);
}
```

With successful allocation it prints 55, 37 and 55. The first comparison
skips a copy, the second performs it and a saved number survives.
Both registered tests passed in 112.93 s. Lean audited 823 and 986
names without axioms. Standalone Lean and Tower with one and four
workers accepted 5,743 and 6,226 declarations. Replacing 30 and
38 theorem bodies individually with expression 1523 gave 136
rejections at the changed declarations. The final diagnostic
change reproduced both exports and replay reports byte for byte.

The preliminary row checks used each position in these two
examples at both widths. Genuine input and consistent insertion of
an empty block passed. All 60 negative checks passed, including a
proposal to put a store behind an absent alternative, wrong tags
and lengths, a changed operand, threshold or direct flag and
missing rows. Both kernels checked all 70 results. The earlier
version also passed the ten export and replay tests for choose-price,
local-offer, price-changes, capped-price and trial-price.

**Behavioral evidence.** Both native driver tests passed in 173.26 s.
Nineteen fixtures, source and Foundation, both interpreters, one and
four workers and both profiles gave 232 expected successes and 72
expected rejections with no output. The ten valid fixtures produced
40 correct native runs. Optimized LLVM and machine code sections
matched in all 20 profile pairs. These tests leave backend correctness
and performance on arbitrary programs open. The proofs rely on
faithful extraction of the typed program, the operations, frame
layout, executable semantics and proof kernels. General soundness of
profile admission remains open.

**Prior qualification.** The first shared byte change on tree
`aa33dd494` over `a76e521a1` reached the 900 s limit with 223
browser passes. Retained the distinct tests. A complete retry with
verified inputs passed in 864.856 s with 227 browser passes and one
skip. Checked all 300 assets, the archive and 40 example files
before pushing `c34a68d85`. Jenkins #1136 selected the revision
after 1 ms in the queue. Its native and sanitizer stages passed in
386 s. The full remote result was pending at the time of writing.

### 2026-12-26 · Which function borrows the two prices?

[Offer helper](../../scaffolding/examples/proofs/stronghold_access/offer_helper.tower)
passes two distinct saved addresses to a private function. A public
`can_transfer` is present in the same build. Neither reference needs
a lifetime annotation. The public function occupies index 3, so the
private helper is at 4. Without that export the helper is at 3.

**Decision.** An imported guard and a call to that guard are separate
facts. Use the actual guard definitions from both typed programs when
present. Reserve the independent library for programs without that
export. The new `importedGuard` theorem verifies both public headers
and the private function index together with `GuardExecution.anyRequests`.
The private body check, argument decoder, branch-local call decoder
and physical row reconstruction agree on the target. All require the
same two-argument copy body as before. The profile is unchanged.

**Evidence.** With the earlier exporter nine of twelve probes were
admitted by the profile but left a partial module and an error.
Five of those now replay. The 32-bit and 64-bit module for the
private call passed 824 axiom queries and both Tower checker runs
accepted 5,746 declarations. The two-comparison variant passed
987 queries and 6,229 declarations. Import only, saved store and
skipped comparison passed 824, 472 and 824 queries and 5,746,
4,816 and 5,746 declarations respectively. Lean's export checker
also accepted all five. Run `tower-proof-offer-helper` and
`tower-proof-lean-offer-helper` with the proof build above. On each
width 19 altered caller and helper records failed the executable
check by kernel reduction, including changing the instruction and
function declaration to index 3 together. The three initial replay
errors identified a second hard-coded index in the local body
decoder and two controls that wrongly assumed 4 was always invalid.
The revised controls substitute the other index in both layouts.

The four registered export and replay tests passed in 237.04 s.
The separate export matches the registered one after normalizing
the Lean module name. Both checker reports match byte for byte.
The import-only export initially started before the end of the
axiom log. The counts above use a fresh export from all 824 names.
With threshold 40 the example printed 37 and with 30 it printed 55.
Passing the same address twice failed at the second argument.

**Limits.** Four programs that combine an actual guard invocation
with a comparison still lack a caller proof. The exporter reports
this before writing any module, even for a guard known to return
false. The profile accepts all four. A fifth program with a stale
read is rejected by both. Two existing straight-line exports still
work. In a separate experiment Lean checked the decoding and safety
of one guarded transfer including a skipped arm that leaves memory
untouched. Connecting these five temporary slots to the surrounding
caller remains open. The argument assumes faithful projection of the
typed program and the existing Foundation memory and frame semantics.
This gives no general theorem for every profile build or backend.

**Local qualification.** Two full runs before adding the helper
reached the 900 s limit, the first during the browser suite, the
second during the language checks. The next run completed the full
recipe on tree `995fdd278` in 800.60 s including deployment verification.
Upstream moved from `dddd875bc` to `685da729c`, so the hook declined
the commit. Preserve all test cases and qualify the combined tree
again on the new base.

**Prior qualification.** Jenkins #1136 passed on `c34a68d85`
in 1,159.883 s after 1 ms in the queue. It verified 300 deployed
assets and listed the archive and checksum. Both download attempts
returned HTTP 404 for both files. The public receipt still named
`d9eec2ad2`. Publication of this revision remains unverified.

### 2026-12-26 · Does an index check protect the actual copy?

[Guarded offer](../../scaffolding/examples/proofs/stronghold_access/guarded_offer.tower)
checks the indices before taking references. A copy changes 55 to
37 and makes the comparison true, so the program prints 12. Changing
the source to 3 in both places skips the read and write, leaves 55
and makes the comparison false. No lifetime or proof annotation is
required.

**Decision.** Bind the guard to the original Foundation caller rows,
frame and transfer site before interpreting the comparison. The
exporter supplies the candidate location. `GuardCopy.located` checks
the prefix, function, arguments, checked indices, load, store, frame
capacity and distinct slot identities. `GuardCopy.exactRun` and
`continueAt` justify replacing a successful guard by its single copy
or a failed guard by no access, for an arbitrary continuation. A
taken copy removes only the temporary predicate from the projected
frame. A skipped one removes all five temporaries. Check the
surviving rows against their original identities and the original
frame capacity. A leading copy can change the comparison operand.
`operandRun` and `guardedRun` account for this in the original
program. `recordedGuard` uses the proved dispatch for each target
and the checked branch path. The projection passes and proof
generators remain untrusted. The correspondence between the typed
compiler structures and exported raw facts, the modeled Foundation
operations and the checking kernels remain trusted.

**Checks.** Run CTest with
`-R '^tower-proof-(lean-)?(guarded-offer|optional-offer|offer-helper)$'`
in the proof build with Lean and Tower replay enabled. In four
additional exports a guard precedes or follows the comparison, or
fails for an out-of-range or equal index. Each covers both widths.
Lean reported 838 axiom-free declarations per audit. Tower checked
5,821 declarations per export with one and four workers. Splitting
the generators across the existing compilation units kept the
exporter within the compiler's memory budget.

**Limits.** One guard directly after initialization or at the
comparison join is covered. Multiple guards, arbitrary interleaving
and other control flow require more work. This proves properties of
the modeled operations on the checked projections. General safety
of all profile builds, the compiler and machine code remains open.

**Qualification before this extension.** Local runs on `685da729c`
and `ad80627c0` timed out during the language checks. The repeat on
`ad80627c0` failed the recursive Wasm repair time bound at revision 2.
Repair took 1.100357 ms for 61 of 62 operations against 0.317734 ms
fresh. The bound was 0.976601 ms. Retain that failure and the timing
check. No tests or platforms were removed. Requalify on the current
base after integrating the guard proof.

### 2026-12-26 · Can a borrowed price survive several guarded writes?

[Guarded sequence](../../scaffolding/examples/proofs/stronghold_access/guarded_sequence.tower)
saves a word before a successful transfer, takes a reference to
the destination, skips a second transfer that would read outside
the array, conditionally discounts the price and copies it after
the last read. The output is 12, 37, 12. No proof annotations.
Changing the second source to 2 in both places enables a write
through the array while `price` is still needed. Stronghold rejects
it. Taking the reference after the write restores the same output.
All 48 source and emitted Foundation executions across Graph and
Fast, one and four jobs and both profiles matched, including eight
rejections before output. Output alone would miss this conflict.

**Decision.** Replace the single leading or trailing guard rule.
`GuardCopy.original` reconstructs a sequence of ordinary instructions
and checked transfers on either side of the comparison. The original
slots and every encoded operation are checked even for a skipped
guard. A false guard omits its access from the realized program.
A true guard contributes exactly one transfer. `stepsRun`,
`beforeTestRun` and `sequenceRun` compose the equivalences, keeping
the actual state, output and trace. They allow arbitrary continuation
operations. The two arms still use the existing branch checker.
`runGuarded` relates the checked sequence back to the original calls.

**Proof scope.** `GuardCopy.anyPrices` transports the caller theorem
to those operations for every fitting initial list of the declared
length. `forEveryGuardedOffer` instantiates both target widths.
Given the checked projections, valid idle caller state and admissible
loans, allocation failure preserves the caller. After successful
allocation the test reads a fitting value and both paths have a
framed execution with protected accesses. The theorem covers the
modeled operations. It does not prove that the compiler exports all
typed facts faithfully, that machine code implements them or that
every accepted Stronghold program has this shape. Runtime indices,
arbitrary branch nesting and calls inside these arms remain open.
The generators supply evidence. The model, the bridge from typed
Foundation and the replay kernels remain trusted.

**Reproduce.** In the proof build with Lean and Tower replay enabled,
run CTest with `-R '^tower-proof-(lean-)?guarded-(offer|sequence)$'`.
All four tests passed in 292.23 s. Each emitted proof contained
842 axiom checks. Tower checked 5,857 declarations each with one
and four workers. Import the three-transfer projection and call
`GuardCopy.original`, `verify` and `forkCheck` with the unmodified
frame and 80 alterations per width. Both genuine frames passed.
All 160 alterations failed, including swapped guards, omission of
the skipped access, changed indices in the guard and copy together,
a substituted predicate slot and changed cleanup. Both replay
configurations checked the 18 control theorems (813 declarations).
The intermediate single-transfer export had six passing tests and
96 rejected row and identity alterations across the two widths.
The earlier 17-program comparison required 272 interpreter results
including 56 rejections. In 20 native pairs the normalized optimized
IR and relocatable code bytes matched. In each linked pair four
different bytes in the Tower text section were PC-relative fixups
after the export prefix moved data. All 160 displacements resolved
to their intended targets. This last comparison is empirical.

### 2026-12-26 · Retain unchanged inputs across recorder edits

The qualification runs over `18ab61545` and `e2b7ec5b9` reached
900 seconds at fixtures 85 and 108 of 129. The move to `92d308bef`
changed two standalone recorder files besides documentation.
Both native opcode targets already hash the entire scaffolding
tree before object reuse. Keep testing and rebuilding the changed
recorder on both targets. Permit the local checkout helper to retain
identical files across content edits to just these two additional
paths. Keep modes, names, stage, clean tree and byte checks. A text
depfile or Ninja dependency on either file excludes that reactor.
Compiler, admission and proof driver edits still require fresh inputs.
No checks, fixtures, time bounds or platforms removed.

**Controls.** Compare detached checkouts at the latter two revisions.
The old helper withheld both lanes. The new helper reproduced the
exact candidate with both recorder files replaced and unchanged
sources linked. Independent text and binary dependencies withheld
just the affected lanes. A dirty previous tree, rename, mode change,
or change to the owner checker, proof driver, profile tests or
packager withheld all inputs. Both Linux and Wasm recorder manifests
included both changed hashes. This is a local build optimization
and carries no proof authority.

The repeat on `e2b7ec5b9` passed the complete recipe in 828.082 s
with 227 browser passes and one skip. The target advanced while it
ran. The hook withheld the commit. Requalify the combined tree on
`92d308bef` with the ordered transfer proofs and all suites.

### 2026-12-26 · Keep package verification current across the new base

While qualifying the new proof, main advanced from `92d308bef`
to `092ef4a8b`. Its core lane runs directly from the fresh checkout.
The `tower-tools` target always builds and links `verify_release`.
Allow identical unrelated sources to keep their timestamps when
only those two package inputs change. Preserve the previous
path, mode, stage, cleanliness and dependency checks. Keep both
package tests and all other stages. In two disposable checkouts
the previous helper withheld all inputs. The new helper kept the
candidate byte-identical, withheld each lane with a matching text
or binary dependency and rejected seven negative controls. Building
`bash playground/scripts/build-bootstrap.sh --tools verify_release`
twice in one build directory across the edit changed both the object
and the executable. The second executable contains the new
`--native-packages` option.

The complete run over `92d308bef` stopped at the 900 s limit on
fixture 99 of 129 after 227 browser passes and one skip. The
native suite passed all 160 cases including both guarded examples.
The timed-out run has no passing result. Retain all tests and rerun
on the updated base.

The full local recipe for `0d1d36a9f` passed in 898.455 s on tree
`c9c10b149ccfdabd0937913a0d7c62056ba591ea` over `092ef4a8b`.
The hook ran the complete Jenkins recipe including `internal.sh`,
160 language tests, 27 drivers, sanitizers, bootstrap, differential
checks, packages, 227 browser passes and one skip. All 301 local
deployment assets matched. The pre-push verification matched the
archive and 47 packaged files across 35 examples before publication
to main. Jenkins and the public receipt are separate checks.

### 2026-12-26 · Can a saved value outlive a checked overwrite?

The [guarded restore example](../../scaffolding/examples/proofs/stronghold_access/guarded_restore.tower)
already compiled under Stronghold. Exporting the proof used to
require a price comparison even when the only decisions were
calls to `can_transfer`. A saved number may outlive the reference
that read it. The new reference used to restore it must still
have permission to write. An out-of-range transfer can be
skipped while that reference is live. The later successful copy
may read its source through the same shared bytes.

**Decision.** Use the same ordered parts for a sequence with no
price comparison and either side of a comparison. Give the
physical frame and the operations reached after guard dispatch
separate sizes. Check every physical slot for freshness and
reconstruct every row including the source and destination of
skipped copies. Match the resulting live slots to the program
that consumes permissions. Preserve names when a reference is
copied. Keep the previous check on unguarded programs with
both sizes equal. No changes to pointer syntax or to admission.

**Proved in the exported semantics.** `GuardCopy.checkedLine`
ties the rows and slot identities to an ordered sequence. For
every starting memory and environment with that array count,
running its actual checked guard dispatches agrees with the
sequence used in the permission proof. `recordedGuard` connects
both projected programs to their heap events, printed values
37, 55 and 55, access permissions and permanent retirement of
the allocation. `allRestores` generalizes safety to every
same-length list of prices fitting the target word and every
valid caller with no retirement in progress and admissible
outstanding loans. The null arm leaves the caller unchanged.
On successful allocation with the checked layout the caller
resumes with its loans protected. This claim about other
prices concerns execution. It does not certify the rows of
a recompiled source with different literals.

The extractor, correspondence of the exported model to Foundation,
checker implementations and backends remain trust boundaries.
The proof covers constant indices and the recorded guard helper.
Arbitrary dynamic predicates, general loops, cross-thread ownership
and the set of all programs admitted by Stronghold remain open.

**Reproduction.** Build `tower-proof-check` and
`tower-check-lean` with Lean 4.37 and run
`ctest -R '^tower-proof-(lean-)?(restore-price|guarded-restore|optional-offer|guarded-sequence)$' --output-on-failure`.
All eight tests passed in 582.18 s.
For guarded restore, 580 audited declarations depended on no
axioms. Lean and Tower with one and four workers checked the
5,165-declaration export. Moving the name copy after the skipped
guard or using direct indexing also passed. Apply `verifyLine`
in both layouts to the genuine frame and 80 changes per layout.
The 18 control theorems checked in both kernels (701 declarations).
Both originals passed and all 160 alterations failed. These
include swapping operands, changing guard and copy together,
reusing an old reference, changing a skipped row, duplicating a
slot identity and losing cleanup.

**Tested.** On twelve programs, Tower and Stronghold over
source and emitted Foundation with both interpreters and one and
four workers matched all 192 expected outcomes. The 32 expected
rejections covered a newly active overwrite, conflicting writes
through other names and a mismatched guard. Moving both names
below the active copy printed 12, 55 and 55 in both interpreters.
For eight positive programs the 32 native runs matched. Each of
16 pairs had identical relocatable code bytes and optimized LLVM
after normalizing the exported helper name. Linked text differed
only at relocations. All 184 checked PC-relative displacements
resolved to the intended data. This comparison tests these builds.

### 2026-12-26 · From checked instructions to repeated calls

**What is proved.** `Series.admissionSafety` in
[the exporter](../../scaffolding/tests/proof_lean_caller_scope.tower)
takes the Boolean decision `admits` over a projected array frame.
It derives the slot layout, word checks, last-use conditions and
helper argument checks from that decision. It needs neither a
recorded execution nor a witness that allocation succeeds.

Evaluate the checked word operations with element numbers as the
initial values. A save keeps the element number in the named slot.
A restore changes the destination's number. Keeping the old number
is essential when two prices happen to be equal. `sourceStep` and
`sourceRun` prove this computation has a next step and produces
in-range indices. `labelStep` and `labelRun` relate these indices
to the values of reads, saved slots, writes and copies in every
execution. `printedAsExpected` separately checks the recorded
output against the prediction. These numbers describe the source
of a value. Pointer identity still comes from the allocation and
byte history.

For every valid idle caller with admissible loans, every fitting
initialization of the same count and any finite number of calls,
`CallsRemain` considers both allocation failure and every permitted
successful allocation. Inputs may change at each call. On failure
the null branch leaves the prefix untouched. A successful call
executes the body, checks permissions, protects the caller's loans
and releases its array. The accumulated heap segment retains all
released identities, including when the allocator reuses an address.
At each boundary `atBoundary` proves that we can return the loans
or attach a checked continuation. `CheckedSchedule` gives progress,
preservation of live loans and byte access safety at each reachable
permission step. A previous heap history from the initial machine
supplies byte origins for incoming data.

**Original instructions.** `GuardCopy.admitLine` recomputes
the reduced rows and live slot IDs from the guarded parts, checks
the original frame including skipped copies, then applies the
decision above. With the checked guard dispatch,
`GuardCopy.admissionSafety` establishes that executing the
original parts agrees with executing the reduced instructions.
`recheckLine` proves that replacing only the initializer literals
passes exactly for the original count of representable words.
On both widths, `guarded_restore` prints original elements 1, 0
and 0 after successful allocation.

**Scope.** This covers the projected straight-line array operations
and transfers with constant guard arguments. Each series repeats
the same operations with potentially different initial words.
It models repeated scopes. It does not add source-level loops,
general returned references or concurrent callers. We still trust
the Foundation projection, the binding of the admitted frame to
the program, and the implementation of the runtime and backends.
A successful Stronghold build alone still carries no theorem for
all admitted programs.

**Independent checks.** Build with Lean 4.37 and
`TOWER_LEAN_KERNEL=ON`. Run
`ctest --no-tests=error -V -R '^tower-proof-(lean-)?(guarded-restore|restore-price|guarded-sequence|optional-offer|write-through|update-prices|return-price)$'`.
During development the standalone static prediction replayed
2,170 declarations in Lean and Tower with one and four workers.
The combined guarded decision replayed 2,092 declarations.
The required names were axiom-free. The two original frames
passed and all 160 altered frames failed, including changes to
the skipped instruction and to cleanup. A two-call example on
each width reuses an address with a new ID and keeps one shared
and one exclusive caller loan. Reads through the previous ID,
a stale release, a write while the shared loan is live, a
missing return and a duplicate return all fail the checks.

Six independently edited price lists, including equal values,
a changed unused initializer and the largest 32-bit unsigned
word, produced the expected instructions and outputs on both
target layouts. Both interpreters agreed on each edited source.
This tests translation on these examples.

**Qualification history.** Jenkins #1145 for `0d1d36a9f` waited
332.236 s and failed after 1,102.464 s. The recursive Wasm
splice at revision 2 took 1,015,896 ns against a 941,538 ns
limit. The first guarded restore tree `304b7b4dc` timed out
with 227 browser passes and 118 of 129 fixtures. Its repeat
failed the bulk expression Wasm splice at revision 81,
3,242,785 ns against 548,748 ns. Both splice checks reported
zero wrong results, refusals, fallbacks, history failures and
excess peak memory. The timing failures stand. On `ea2cc9a2e`,
tree `bfe4308b9` timed out with 216 browser passes and 91
fixtures. The shader case already shares page setup. Separate
contexts for manifest and index failures keep each transport
check independent. No test, threshold or platform changed.
The repeat on that tree passed in 864.20 s with 227 browser
passes and one skip. The remote base changed to `5c7bf7298`
during the run. The hook declined the commit and qualification
must cover the combined proof work on the updated base.

### 2026-12-26 · Use an earlier write for the next comparison

[Guarded changes](../../scaffolding/examples/proofs/stronghold_access/guarded_changes.tower)
ran under the Stronghold profile with both interpreters. The old
proof exporter stopped before emitting anything because it allowed
at most one price comparison alongside calls to `can_transfer`.
This was a gap in proof coverage. No change to profile admission.

**Decision.** Recover the groups of common instructions, guarded
transfers, both arms and the final continuation. Keep the original
capacity separate from the count of retained slots. A skipped copy
leaves gaps in the physical identifiers. Check that the retained
identifiers are distinct and in range and that the reconstructed
instruction count, operands, helper calls and cleanup match.
The original check includes every skipped instruction.

[The group proof](../../scaffolding/tests/proof_lean_guarded_fork.tower)
runs the guard before each transfer. `advanceRun` shows that this
gives the same machine and saved values as the reduced instructions.
`sameDecisions` propagates this equality through each comparison,
including any write by the preceding arm. `groupRun` gives the
same output and heap actions on every route. A first draft of the
branch proof used simplification that introduced `propext` and
`Quot.sound`. Explicit cases on lookup and execution removed both.

`groupsSafe` starts at the Boolean check on the original frame
and uses no observed execution. For every array initialization
of the same size that fits the target, it proves the null branch
preserves the caller. Given a permitted allocation it establishes
which decisions are taken and relates the original execution to a
path that respects caller loans, reads initialized bytes and
releases the allocation. It covers every route, including those
not selected by the initial prices. `recordedGroups` additionally
checks the exact trace and the end of the allocation identity.

**Replay.** On a Lean 4.37 build with `TOWER_LEAN_KERNEL=ON`, run
`ctest --no-tests=error -V -R '^tower-proof-(lean-)?(guarded-changes|price-changes|capped-price|trial-price|guarded-sequence|guarded-offer|guarded-restore)$'`.
The two new tests passed in 317.50 s while sharing the machine.
All 1,016 named declarations were axiom-free. Tower independently
checked 6,393 declarations with one and four workers. The repeated
call work above passed all fourteen tests in two groups taking
118.58 and 1,263.13 s. For guarded restore the corresponding counts
were 634 names and 5,262 declarations. These are optional replays,
separate from the complete local Jenkins recipe.

**Controls.** Both kernels checked eleven valid cases on both
targets including all four combinations of decisions, equal prices,
the maximum 32-bit word, explicit alternatives, a third comparison,
a helper and a skipped initial transfer. The computed choices and
prices matched the projections. Both interpreters agreed. Reading
`sale` again after a write to a different element is safe. Reading
`listed` after its own element was overwritten was rejected, as
were an active conflicting copy, an out-of-range store and a guard
with different operands. The rejected programs emitted no evidence.
Across both layouts the decision rejected 204 altered inputs
covering the two comparisons, skipped rows, operands, slot identity
and cleanup. The controls replayed 1,298 and 874 declarations.

**Limits.** The theorem covers the modeled groups of scalar
operations with constant guard arguments between comparisons.
The projection of typed Foundation, its connection to executable
code and the backend remain trusted. No conclusion about escaping
loans, general collections, arbitrary concurrency or all admitted
programs follows.

**Qualification before combining these changes.** Tree
`3e38c90fa` over `5c7bf7298` timed out locally after 190
browser passes and 47/129 fixtures. The full repeat with verified
inputs passed in 861.71 seconds including the hook's final check.
161 native tests passed. Browser 227 passed and one skipped.
Node 556 passed and two skipped. The splice timings passed.
All 301 deployment assets matched. The hook withheld the commit
because main advanced to `028f482ad`. Reconcile and qualify the
combined proof changes again on that base.

### 2026-12-26 · Repeated comparisons with caller references still live

**Decision.** Keep the original slot count, guard calls, groups,
tests and cleanup fixed. Allow the array initializer words to vary
between calls. Share the initializer and prefix proofs with straight
line programs. A new price may select either arm and affect later
comparisons. No new user annotation or runtime check.

**Proof.** `GuardCopy.fixedGroups` characterizes a replacement
raw instruction list on the checked frame. It passes exactly when
the prices have the right count and width and the list is the
reconstruction with those prices. The equality covers untaken
instructions. `nextCalls` and `repeatedBoth` extend a finite
history with arbitrary fitting prices per call. They preserve the
caller loans, old closed identities and the operation schedule.
`witness32` and `witness64` instantiate a shared and an exclusive
caller loan on separate elements. Two successes use the same
address with fresh identities, with a null result in between.
The comparisons take both true arms, then both false arms. The
observed prices are 12, 55, 55 and 40, 40, 40. The allocation
outcomes and the live caller frame are explicit premises.

**Replay.** Build with Lean 4.37 and `TOWER_LEAN_KERNEL=ON`.
Run `ctest --no-tests=error -V -R '^tower-proof-(lean-)?guarded-(restore|changes)$'`.
On the isolated combined proof input the four cases passed
in 515.86 s. Restore had 635 axiom-free queries and 5,264 replayed
declarations. Guarded changes had 1,041 and 6,460. The first
run caught a change to the order of the axiom reports. Restored
the order and reran the audit. Independent one- and four-worker
replays agreed. In separate checked controls 276 one-field edits
and ten length, range and structural edits per width all failed
the decision. An early control incorrectly treated 2^32 as too
large for the wide target. The corrected test accepts 2^32 there
and rejects 2^64. No native compiler or allocator theorem follows.

### 2026-12-26 · Read the second borrowed argument first

`difference(before, after)` can now compute `*after - *before` in a
private reader. A helper may read its two borrowed local i32
arguments once each in either order. Argument evaluation and binding
still follow the signature. The caller may use both references for
the same value. Overwriting either referent while borrowed,
uninitialized arguments and repeated consumption of just one formal
remain rejected. A saved caller reference can write again on return.

**Checked.** Consume the formal named by each pointer copy.
`SharedRead` checks a permutation of two distinct formal slots,
binds both copies to their actual targets and replays each fetch in
instruction order. A stale slot offset, stale trace or wrong result
fails replay even when aliasing masks an operand swap. No pointer
grammar or ordinary Tower admission changed.

**Evidence.** Run the Stronghold driver suite and
`ctest --no-tests=error -V -R '^tower-proof-(shared|round|lean-export-stronghold_(shared|round))$'`
with Lean 4.37 and independent Tower replay enabled. The two proof
exports passed with 211 and 250 axiom-free queries. One and four
workers replayed 2,424 and 2,607 declarations. Separate tests of
ten programs exercised 80 source and reloaded Foundation runs on
the two interpreters. All 40 ordinary runs, 24 Stronghold accepts and
16 denials matched status and output. A further 24 interpreter cases
confirmed signed subtraction at the boundary. Consistent rebinding
preserved −2147483648. Reversing just the subtraction operands gave
−2147483646. The proof fixes the recorded integer bits for these inputs.
For arbitrary fitting inputs it gives safety and existence of a result.
A closed arithmetic formula, arbitrary call bodies, returned loans
and proof of native lowering remain outside this result.

### 2026-12-26 · A local reference has a physical slot and a type

**Decision.** Export the entry's complete physical declaration table
from each checked Foundation batch. Slot identifiers come from the
compiler, before the proof assigns its own numbers in execution order.
Keep both orders. The guard helper continues to use its own table.
The separate decision proof object now emits these rules. Compiling
all generators in the primary object hit its semantic memory budget.
Both objects keep their original budgets and targets.

**What is established.** In the guarded comparison export,
`OwnerLayout.verifiedSound` uses exactly the same slot identifiers
and raw instructions for repeated-call admission, layout and typed
operands. `checkedBoth` specializes it to the projected programs.
Both have 63 slots including 43 pointer slots, 13 integer slots
and seven Boolean slots. Frame sizes are 252 and 504 bytes.
`Bound.store` derives aligned, disjoint accesses and preservation
of every other slot's bytes and read value, given an aligned stack
base and sufficient space. `Matches` relates initialized model
locals and tags to the bytes of a specific live array. A transfer
copies bytes and preserves a reference's index without casting an
integer to a pointer. A fetch checks that the loaded number fits
the destination.

**Example.** `--record-bindings` emits the general checks.
The registered `--guarded-example` additionally proves the two
constant-input calls and the intervening null outcome, then checks
the exact load and save at raw offsets 44 through 52 and the later
restoration at offsets 215 through 224. Four physical metadata
changes and eight same-size pointer-depth changes are rejected.
Example-specific outputs and row offsets never constrain a
different program exported with the ordinary option.

**Evidence.** Separate axiom-free replays using Lean 4.37 and
Tower with one and four workers agreed on declaration placement
(4,622 declarations), byte representation (474), operand demands
(552), transfers and loads (692), the save (4,691), restore (4,698)
and combined admission (4,693). The first derivation used
propositional extensionality to eliminate an impossible size.
A direct numerical contradiction removed that dependency.
For the eleven editable variants, both kernels checked all 22
target cases including a third comparison and different branch
outcomes. Four invalid variants failed before proof output.

**Limits.** The combined checker applies to projected guarded
comparisons. An ambiguous call prefix in the flat record fails this
proof check until its target and result can be distinguished. The
execution lemmas for the two instruction ranges require an
initialized live array, typed frame, matching bytes and the
specific incoming references. Reaching those states through every
intervening branch, modeling Boolean decisions in the same local
map and validating Foundation projection remain open. These are
proofs of projected semantics. No blanket memory safety or
data-race guarantee for the profile follows.

**Integrated replay.** With Lean 4.37, independent replay enabled
and the generated example checks requested, run
`ctest --no-tests=error -V -R '^tower-proof-(shared|round|guarded-restore|guarded-changes|lean-guarded-changes)$'`.
The five cases passed in 288.35 s including a pause for the release
timings. Lean reported no axioms for all 1,087 names. Tower checked
6,601 declarations with identical output on one and four workers.
The edited examples used the default exporter and rechecked
1,390 declarations in a separate module. These are additional
proof checks outside the timed release job.

**Earlier qualification.** The exact-tree hook timed out at the
local limit on `d239c0422` over `028f482ad` with 223 browser passes
and 108 of 129 fixtures. On `f597642e6` over `addab91cb` the cold
run timed out with 208 passes and 80 fixtures. The full repeat
reached the Wasm recursive splice check. Revision 2 took
1,188,563 ns for 61 of 62 operations against 303,384 ns fresh
and a limit of 955,076 ns. Wrong results, refusals, fallbacks,
history failures and excess peak were all zero. One slow edit
failed the run. The next full repeat passed in 822 s including the
hook's final base check, with 162 native tests, 27 drivers, Node
556 passes and two skips, browser 227 passes and one skip, the
splice checks, SwiftShader and verification of 301 assets. Its
archive SHA-256 was
`7a9a40cd5ecce3d86bf4d42f999d174a1e51c4dade13143c4486c9e1edf2c72f`.
The hook withheld the commit when main advanced to `2bd37d407`.
Keep the original timing failure visible. The cause is unresolved.
No tests were removed or timing requirements changed.

### 2026-12-26 · From allocation to a guarded overwrite

**Question.** In [guarded changes](../../scaffolding/examples/proofs/stronghold_access/guarded_changes.tower),
can the caller actually reach the save and the first write with the
right references in the right bytes? Previous proofs for the stack
fragments assumed a live array, initialized elements and a matching
frame on entry to each fragment.

**Decision.** Construct the state from a successful allocation
and the initializers in the projected Foundation rows. An allocation
step supplies the address bound that a live array alone lacks.
`OwnerLayout.entry` establishes initialized heap cells, the value of
the branch on a null pointer and on a successful allocation, and
matching stack bytes for the owner and initializer temporaries.
The induction runs over the original initializers. Replacing their
values preserves operand requirements and physical slot types.
`missSave` keeps bytes outside the touched slots unchanged through
the save. No initial stack value is assumed.

**Why an execution result matters.** The original continuation
equation alone allows both sides to fail on a call or branch opcode.
`ProvedSave.read` now requires an actual successful run of the
first load. `firstOfferBoth` checks the next 27 words against the
same slot table, the helper arguments, the tested flag and the five
body instructions. A first version used the helper's mathematical
result to select the arm while leaving the stored flag unread.
The revised `storedOffer` writes the returned bit, reads it back
from the physical one-byte slot, rejects a missing or invalid bit
and executes the selected arm. The resulting heap and scalar
actions agree with `GuardCopy.advance` and the exact remaining
rows beginning at offset 80. A later proof can continue there.

**Result.** For every triple of fitting unsigned prices on each of
the two projected targets, conditional on a successful allocation
with the required layout, slot 2 retains the first price. Elements
0 and 1 hold the second price. Element 2 still holds the third.
The read before the write and the copy have a safe, consumed
heap trace and the two element permissions are compatible. The
thirteen controls cover both flag outcomes, bad and missing bytes,
different test and result slots, a changed store source, a changed
arm size, absent or mistyped inputs and failed or oversized helper
results. In particular 257 cannot be truncated to a true flag.

**Two shared readers.** Separately, `SharedRead.selected` now
entails `ReadOrder`. Each copy and load in the checked callee body
is tied to the formal it reads and the original target identity
and address. This covers either read order with distinct formal
slots even if the two arguments alias. Three proof substitutions
were rejected with one and four workers. The four registered
reader tests passed in 253.41 s with 211 and 250 axiom-free
queries for shared and round, respectively. Tower replayed 2,428
and 2,611 declarations at each worker count.

**Scope.** These are proofs in the projected semantics. The
stronger stack conclusion uses the concrete instructions of the
registered example, with arbitrary fitting initial values.
The stack is a separate byte function with unbounded addresses.
Physical execution still needs a sufficiently large, aligned,
nonoverlapping stack region and a correct implementation of the
allocation and layout rules. The proof starts at the allocated
owner and omits header temporaries. Both comparisons, the skipped
write and release have separate group checks. Linking those to
this same physical frame remains open, starting with the two
references used for the first comparison. The compiler projection
and its correspondence with all accepted typed Foundation are
still trusted. Normal profile builds do not replay this optional
export. No general memory safety, race freedom or backend
correctness claim follows.

**Replay.** With Lean 4.37 and `TOWER_LEAN_KERNEL=ON`, build
`tower-proof-check` and `tower-check-lean`. In the build directory
run `ctest --no-tests=error -V -R '^tower-proof-((shared|round|guarded-restore|guarded-changes)|lean-guarded-changes)$'`
and `ctest --no-tests=error -V -R '^tower-proof-((shared|round)|lean-export-stronghold_(shared|round))$'`.
The final owner run passed five tests in 154.40 s. Lean reported
no axioms for 1,120 names. `leanchecker --from-export recorded_guarded_changes.ndjson`
passed and both Tower worker counts checked 6,685 declarations.
The optional proof tests are separate from the timed full recipe.

**Previous release check.** Tree `5e77be9d9` on `2bd37d407` hit
the 900 s cap with 126 of 129 fixtures complete. The full rerun
passed in 818.627 s including all 162 native tests, 27 drivers,
bootstrap, sanitizer, packaging, browser (227 passes, one skip)
and local verification of 301 assets. All 53 source files from
39 packaged examples matched the checkout. The archive SHA-256 was
`71d39fbab2a533f3d5e7b320a9dc8a2dce71cbe2f42d1b81bc333d0e674d734c`.
Pushed `67b996c88`. Jenkins #1153 picked up that revision after
265.492 s in queue. Publication requires a matching public receipt.

### 2026-12-26 · From a fresh price to the first comparison join

**Decision.** Read the first discounted price through the original
caller references. `priceRows` constructs `sale` and `discount` from
the live owner. `Safe.testAt` reads the word in slot 29, evaluates
the target comparison, writes slot 30 and follows its stored bit.
The proof fixes the original 49 words beginning at offset 80.
Operand type checks by themselves forget the threshold, operation
order and size of the arm. `comparisonSuffix` shows that replacing
the three initializers leaves these words unchanged. An initial
proof of the impossible fourth item used propositional
extensionality through a natural number lemma. Distinguishing zero
and successor by recursion removed that assumption.

**Result.** `firstDecisionBoth` quantifies over fitting triples and
admissible caller loans for both word widths. It retains the
null-allocation case. Given success, the two new references come
from elements zero and two. The value read through `sale` is the
original second price. The choice made by the guarded execution
and the choice made through the flag byte are both the test of
that price against 40. Below 40 the checked arm copies element two
to zero. At 40 and above it does nothing. In both cases the heap
trace is safe and consumed, the physical frame matches the live
locals and slot 2 still holds the original first price. A separate
lemma preserves every byte of other declared slots during the
discount arm. `ReadHere` identifies the load in the safe execution
of the selected route. This connects the first choice across both
models. It leaves the rest of the stack execution from the first
print at offset 129 through release open.

**Controls.** The seven arm controls reject missing or incorrectly
typed references and changed copy, load or store operands. The
choice proof failed on four independent edits, including a stale
price, a wrong load, a different threshold and changing the
predicted and tested threshold together while keeping the original
program. The standalone joined proof passed both kernels at one
and four Tower workers with 4,883 declarations and no axioms.

**Integrated check.** Use the preceding Lean 4.37 configuration
and the same five-test command. The new registered example passed
in a run of 167.38 s. All 1,137 queries were axiom-free. The Lean
default kernel accepted the exported evidence. Tower independently
replayed 6,723 declarations, with identical output on one and four
workers. This optional check still relies on the compiler's
projection. A profile build alone does not certify every program.

**Build record.** Jenkins #1153 succeeded on `67b996c88` in
1,188.794 s, including all 162 native tests and 27 drivers,
both sanitizers, bootstrap, platform packaging, 227 browser
passes and one skip, and verification of 301 assets. Queue
5011 waited 265.492 s. The job listed both artifacts. Two
download attempts returned HTTP 404 and the public receipt
still named `d9eec2ad2`. Publication remains unconfirmed.

The first local candidate `8a914d26d` on `67b996c88` timed out
at 900 s with all 227 browser passes, one skip and 126 of 129
fixtures complete. The slowest browser cases covered shader,
comment and operation edits. The latter two deliberately use
fresh contexts to check independent transports. All checks were
retained. I stopped the next full run after 89.42 s when main
advanced to `edcd4875f`, drained the remaining child groups and
reconciled both journal entries. Neither run qualified the tree.

### 2026-12-26 · Which price do the print and the next comparison use?

The first test of [guarded_changes](../../scaffolding/examples/proofs/stronghold_access/guarded_changes.tower)
reads 37 in the example. The discount writes 12. The saved value
is 55. Using three distinct values makes a stale read observable.
Each is a perfectly good scalar. We therefore check the source of
each load and print against the original group and the actual bytes.

**Results.** For any three values `x, y, z` fitting the chosen
word width, let `sale` be `z` if `y < 40` and `y` otherwise.
Let `final` be `x` if `sale < 20` and `sale` otherwise.
`guardedOutputBoth` derives the exact two choices and the displayed
sequence `[sale, final, final]` from the checked projection.
The statement keeps allocation failure separate. On success, both
decisions and all three outputs belong to the same framed execution,
with the caller's admissible loans preserved.

`printPriceBoth` follows the post-branch reference in slot 3 to
slot 34, reads the address bytes, fetches from the updated heap and
loads slot 35. The print at raw words 135–136 consumes that slot
and gives the first result just derived. `advanceTransfer` proves
the general heap step for distinct in-bounds indices. The guard
arguments must fit the declared type and agree with the actual
indices. `Bound.transferSlots` links the stored flag, both owner
copies, address formation, source load and write to typed caller
slots. The checked transfer to element one preserves the third
element and the saved price.

`skipGuard` follows the skipped transfer to the exact next
instruction. Index 3 is outside this array. The false result writes
only the flag byte in slot 43. No heap events occur. `checkedSpare`
instantiates the two layouts with the value 93 in padding after
the third element. A raw byte read there succeeds. Array access
and a loan there are both denied for reads and writes. This
witness gives the unused bytes a value to test the boundary. It
makes no claim that the allocator wrote 93. A local induction
over suffixes avoids the propositional extensionality dependency
of the standard list lemma.

`restorePointBoth` joins these results. The price read through
`current` at slot 49 equals the first printed number even though
two guarded requests intervene. The next test consumes its actual
flag byte in slot 50. Slot 2 still contains `x`. The stack proof
reaches the second conditional at raw offset 215. Its selected
arm, the remaining two prints and release still need to be
connected to this state. Existing abstract execution results
include that continuation. The proof assumes the checked
projection, event layout and separate stack and heap models.
It neither proves native lowering nor covers every admitted program.

**Controls.** Setting the first print to slot 29 or 2 still
passes operand typing. The observed results become 37 and 55.
The group check rejects both changes against the original
projection. Other controls check the load source, truncated
print, wrong opcode, missing and non-Boolean guard results,
incorrect branch size and changed store source. The isolated
proof of the second comparison passed both kernels at 5,410
declarations. For the preceding comparison proof the two Tower
worker counts rejected substituted terms at `firstOfferBoth`,
`Safe.testAt` and `firstDecisionBoth`. An unbound variable
was rejected separately. These are finite controls on replay.

**Replay.** Enable `TOWER_LEAN_KERNEL` with Lean 4.37 and build
`tower-proof-check` and `tower-check-lean`. From the build tree run

```sh
ctest --no-tests=error -V --stop-on-failure -R '^tower-proof-((shared|round|guarded-restore|guarded-changes)|lean-guarded-changes)$'
leanchecker --from-export recorded_guarded_changes.ndjson
```

The combined five tests passed in 174.63 s. Lean reported no
axioms for 1,170 named queries. Its default kernel accepted the
export. Tower replay with one and four workers agreed at line
2,167,609 after 6,804 declarations. These checks used the proof
inputs above in a separate build of the compiler from `67b996c88`.
The intervening benchmark changes do not touch these sources.
The ordinary Jenkins recipe exercises the Tower export. The
independent proof replay is separate.

**Previous release.** The first run for `865a628dc` on
`edcd4875f` timed out in 900.80 s with 121/129 fixtures complete
and 227 Playwright passes plus one skip. Shader emitter, comment
and operation edits took 402, 294 and 204 s. They exercise distinct
editing behavior. No case was removed. A fresh full recipe with
verified build inputs passed on the identical tree in 824.744 s.
All 162 native tests and 27 drivers passed. Core took 354 s
including sanitizers. Platform handoffs took 12 s, bootstrap 456 s
and Playwright 642 s with 227 passes and one skip. Node passed
556 with two skips. Verification covered 301 deployed assets and
39 examples with 53 source files. Hooks checked the tree, base
and archive digest before the fast-forward push of `a20347535`.

### 2026-12-26 · One execution from both comparisons to release

**Question.** When a saved word is restored through a reference,
do the last two prints and the deferred free use that same run?
The previous stack argument for
[guarded changes](../../scaffolding/examples/proofs/stronghold_access/guarded_changes.tower)
reached the conditional at offset 215. A proof of three plausible
numbers alone could miss a stale read or an incorrect release.

**Decision.** Keep one outcome for the selected route, reads, writes,
permission check and cleanup. The two new Tower generators run in
the optional example audit. The default exporter still accepts other
frames without assuming these offsets. No syntax, admission rule or
generated machine code changes.

**Proved.** In [the second branch](../../scaffolding/tests/proof_lean_owner_restore.tower),
`branchBytes` uses flag 50 to select the actual restore. In the taken
arm the operands come from the address and saved word copied to
slots 51 and 52. The checked write changes element one and keeps
the values at zero and two. The other arm keeps the stack and heap.
Both paths continue at word 227. The next print reads the updated
word through 53 and 54 and continues at 235.

[The last transfer](../../scaffolding/tests/proof_lean_owner_close.tower)
uses the checked helper with arguments 3, 1, 2. The proof follows
the flag and disjoint accesses through slots 55–59. The third print
reads element two through slots 60 and 61. At 271, `closeAt` requires
the live owner, copies its actual address into slot 62, reads that
address back and checks the release event. The permission checker
requires the parent loan to end before advancing across the free.
The released identity stays closed in every valid continuation.

`traceMatches` identifies the entire outcome by determinism.
`ThroughClose` equates the writes, event log, scalar count and
released machine to the scope used by the permission proof.
`safeThroughReleaseBoth` combines them for both projected targets,
every fitting triple, every valid idle caller with admissible loans
and any starting stack contents and base. Allocation failure
returns without array access. For initial prices `x, y, z`, success
gives `sale = if y < 40 then z else y` and
`final = if sale < 20 then x else sale`. The three decoded words
are exactly `[sale, final, final]` on that execution.

**Controls.** The example prints 12, 55, 55. Substituting the stale
slot 49 in either later print can yield 12 and pass operand typing.
The original group check rejects it. Changing the helper identifier
or its length operand exercises different checks, even though both
are 3 here. The release controls distinguish the owner from the
reference to element zero and a scalar with the same bits. They
also reject the second release, a shifted address, the wrong slot,
a truncated row and extra cleanup.

**Scope.** This is an execution proof for two compiler projections
with variable initializer values. It relies on the projection, the
event layout and the separate stack and heap models. It does not
establish native output encoding, safe concurrent execution or
the theorem for every accepted program. Next derive the release
suffix from the group checker for arbitrary frames and connect it
to the physical copy under a live owner.

**Replay.** On `23fa74f14` with the ten proof inputs in this
increment, configure with `TOWER_LEAN_KERNEL=ON` and Lean 4.37.
Build `tower-proof-check` and `tower-check-lean`. In the build
directory run

```sh
ctest --no-tests=error -V -R '^tower-proof-((shared|round|guarded-restore|guarded-changes)|lean-guarded-changes)$'
leanchecker --from-export recorded_guarded_changes.ndjson
```

The five tests passed in 485.65 s at idle priority alongside local
qualification. Lean reported no axioms for all 1,222 queries,
including the 52 new checks. The default kernel accepted the export.
Tower with one and four workers accepted the same 6,925 declarations
through line 2,237,253. Replacing just one proof body at a time with
the exported natural zero (expression 2022) caused both worker
counts to stop at the changed declaration with a type mismatch.
The eight cases were `branchBytes`, `twoDisplaysBoth`, `closeControls`,
`bodyRun`, `doneAtEnd`, `traceMatches`, `throughClose` and
`safeThroughReleaseBoth`.

For a separate alias check replace `var sale = &prices[0];` with
`var raw = &prices[0]; var sale = raw;` in the same directory.
Run the ordinary and Stronghold profiles with `--interpret` and
`--interpret-fast` targeting `x86_64-pc-linux-gnu` and
`wasm32-wasi`. All eight runs printed 12, 55, 55. The general
`tower-proof-check RESOURCE_ROOT --record-bindings SOURCE` path
reported 1,103 axiom-free queries. The default kernel and both
Tower worker counts accepted the export, with Tower agreeing at
line 2,035,251 after 6,632 declarations. This extra alias changes
the slots. Only the general results apply to that variant.

**Previous checks.** Jenkins #1155 for `a20347535` passed in
1,184.638 s after 1 ms in queue. The gateway returned 404 twice
for both site files and the public receipt still named
`d9eec2ad2`. Publication remains unverified.

The local recipes for trees `6c8286167` and `d6b51dbe8` on
`a20347535` and `166f442f5` timed out after 900.65 s and 900.63 s
at 126 and 128 of 129 fixtures. Both had 227 browser passes and
one skip. The longest first-edit tests exercised shader changes,
comments and operations on different platforms. All were kept.
After integrating the new base, a full rerun with verified build
inputs passed on `d6b51dbe8` in 841.574 s. It included 162 native
tests, 27 drivers and both sanitizers in 367 s. Bootstrap took
471 s. Platform packages took 13 s. Node passed 556 cases with two
skips. Playwright passed 227 with one skip in 655 s. Verification
covered 302 assets. The archive digest, tree, base and all 53
source files for 39 examples matched before pushing `23fa74f14`.
Jenkins queued that revision as item 5026.

### 2026-12-26 · Which frame owns the final free?

**Question.** The previous full execution used slot 62 at cleanup.
Adding a local moves that slot. Does a checked frame still release
the same live allocation exactly once?

**Decision.** Derive the cleanup from the recorded instructions,
declaration order and branch owner. Reuse the same byte transition
in the fixed example. The [Tower proof generator](../../scaffolding/tests/proof_lean_owner_release.tower)
extends the optional proof export. The compiler's production
acceptance rules, lowering and ordinary Tower syntax are unchanged.

**Proved.** For any `GuardCopy.admitGroups` success, induction over
operations, parts and groups recovers the exact final five words.
They copy the branch owner to the last declared temporary then
free through it. That temporary is in bounds and distinct from
every earlier declaration. Replacing any fitting initializer words
leaves the suffix intact. `withRelease` checks both operand tags
against the original slot table in addition to the full structural,
layout and operand checks.

`OwnerLayout.releases` combines those facts with the guarded call
contract, actual selected path and same permission trace. It
covers every fitting initializer list and valid idle caller with
the required loans, including the null return. On successful
allocation the owner address fits the target word, even when no
logical element exists. The initial write establishes its byte
representation at any stack base in any initial stack. The
proof permits any successful sequence of in-slot writes away
from that owner, using each slot's size. On a matching frame
with the owner tag, the decoded cleanup copies and reads the
address and reaches the scope's released machine. Equal address
bits alone cannot confer that tag. The permission checker requires
ending the parent loan first. After release no continuation
of the modeled machine can free the same identity again.

**Boundary.** This checks the two actual compiler projections and
generalizes the cleanup to every guarded projection satisfying
these premises. The projection, abstract allocation events, layout
inputs and separation of stack and heap remain explicit assumptions.
For a general body the theorem still takes the successful sequence
of writes to other slots as a premise. It does not show that every
instruction in every admitted body performs just those writes.
The existing example has a separate proof of its complete successful
path. Whole-profile safety, concurrency and backends remain open.

**Controls and replay.** Exchange the final two pointer temporary
IDs in both the declaration table and the rows. The proof now
uses slot 60 instead of 62. A one-sided exchange still passes
operand typing and fails the joint check. Adding the extra
`raw` alias from the previous entry moves cleanup to 64.
The general proof exporter for that source gave 1,123 axiom-free
queries. The default kernel and Tower with one and four workers
accepted it. Tower agreed on 6,678 declarations through line
2,066,096. On the original program the controls also reject a
reference substituted for the owner, a write back to the owner
with equal bytes and a write beyond the frame.

I first ran the general proof separately. Integration exposed an
ambiguous `fill` when the other modules were open. The integrated
generator now names `LifetimeOfArray.fill`. A second check failed
because the registered names were in a different order from the
proof export. I moved the same 20 general results and eight
example checks to their export positions, retaining exact equality
with the expected report.

On `1b19e1c42` with this increment, configure with Lean 4.37 and
`TOWER_LEAN_KERNEL=ON`. Build `tower-proof-check` and
`tower-check-lean`. In the build directory run

```sh
ctest --no-tests=error -V -R '^tower-proof-((shared|round|guarded-restore|guarded-changes)|lean-guarded-changes)$'
leanchecker --from-export recorded_guarded_changes.ndjson
```

The five tests passed in 372.60 s including a 62 s pause during
the qualification timing tests. Lean reported no axioms for all
1,250 queries. Its default kernel accepted the export. Both Tower
worker counts agreed at line 2,269,395 after 6,981 declarations.
The export SHA-256 was
`6128c4c12b490c5b00d352034a6c355d174115de2ca1be90f67766d33156a79f`.

Changing one exported proof body at a time to natural zero
(expression 2022) caused a type mismatch at the changed line
with both worker counts. The ten targets were `releaseTail`,
`mustOwn`, `cannotRepeat`, `releaseOnPath`, `rootFits`,
`Safe.keepsOwner`, `afterWrites`, `releases`, `everyRelease` and
`exchangedRelease`. Next derive the set of possible body writes
from the instruction rows, including the alias and flag written
before array initialization.

**Qualification history.** Jenkins #1158 selected `23fa74f14`
after 352.573 s in queue. The 1,217.558 s job included a second
wait for the executor. Jenkins enforced its 20-minute timeout
on the node through the archive and reported success. The gateway
does not expose the allocation timestamp separately. It listed
the archive and checksum but returned 404 on both attempts to
retrieve either. The public receipt still named `d9eec2ad2`.

The local hook timed out on `3d6bc36b6` after 900.76 s with 127
of 129 language fixtures and 227 browser passes. An upstream
advance superseded its rerun at 140.30 s. After integrating
`725dbf3a2`, the hook reached 98 fixtures and 227 browser passes
on `33c740357` before timing out at 900.63 s. The longest cases
cover distinct shader, comment and mobile operation edits. I kept
all checks. Reusing verified inputs on the same tree reduced x86
differential from 456 to 44 s and package handoffs from 595
to 13 s. The full local recipe passed in 843.402 s, including
162 native tests, 27 drivers, sanitizers, bootstrap, packaging,
Node (556 passed and two skipped), Playwright (227 passed and
one skipped), both differential targets, SwiftShader and 302
assets. The archive digest, 53 files across 39 examples, tested
tree and base matched before pushing `1b19e1c42`. Jenkins queued
it as item 5031.

### 2026-12-26 · Which stack writes can reach the owner?

**Question.** A proof of release is conditional if the caller
must supply a list of safe stack writes. Can we derive their
destinations from the same checked instructions and prove that
the actual writes to the frame satisfy this condition?

**Decision.** [One decoder](../../scaffolding/tests/proof_lean_owner_values.tower)
now projects both operand requirements and local destinations.
A move, indexed address, load, indexed read, comparison or predicate
result writes a local. A store through a pointer writes the heap.
The private helper has no caller result. Ambiguous and truncated
rows fail decoding. The branch header supplies the alias and
condition. Both arms contribute their destinations. The optional
[release proof](../../scaffolding/tests/proof_lean_owner_release.tower)
compares that list to declaration order after the result and owner.
This additional check runs in the proof export. The production
compiler, ordinary Tower grammar and program output are unchanged.

**Proved.** The same-length substitutions of initial words permitted
by `admitGroups` preserve both projections. For a covered frame,
all destinations before the last move are disjoint from the owner
and its cleanup temporary. This follows from declaration identity,
even if physical slot numbers appear in a different order. For any
sequence of stores to those earlier destinations the byte store
succeeds and every byte of both slots remains unchanged. A slot's
actual size controls the store. The theorem covers arbitrary initial
contents, including uninitialized bytes at the cleanup destination.
It gives no permission to read those bytes as a value.

For a successful allocation the checker itself supplies the
operand facts for each initializer, by induction over the initializer
rows. No list of operand indices is required from the programmer.
Starting at the installed owner, `headerAt` copies the address
to its alias, reads the alias back and executes the checked
comparison. Reading the resulting byte takes the success branch.
`Bound.headerAndFill` ties this stack to the initializer execution,
including the exact declaration chosen for each copy and indexed
address. The entire sequence is one of the allowed writes. The
resulting stack matches the initialized abstract local values,
still contains the original owner address and leaves the future
cleanup destination untouched. The null path retains its existing
no-access result. `releases` now binds the frame byte count explicitly
and returns these facts for all fitting input words on the same
checked projection as the permission and cleanup facts.

**Boundary.** The general proof starts with the owner installation.
The initial allocation and release use the modeled heap and the
byte stack occupies separate storage. The owner proof assumes a
faithful projection from typed Foundation. The destination argument
applies to arbitrary earlier stores to those slots. For the header
and initialization we derive such stores from execution. Extending
that derivation through all remaining guarded operations, calls,
branches and return values for arbitrary projections remains open.
The fixed example has its own whole execution theorem. Neither
result is a theorem of compiler correctness or of memory safety
for every program accepted by the production profile.

**Controls.** Both 32-bit and 64-bit compiler projections supply
59 raw destinations in addition to the alias and flag. Changing the
destination at word 184 of the skipped arm from 44 to the owner
has the right operand types, but fails the destination check. This
control isolates what type checking by itself misses. It makes no
claim that the full previous checker admitted the altered program.
The proof also rejects a changed alias, a flag pointing to the last
temporary, an early write to either protected slot and incomplete
rows. Exchanging 60 and 62 changes which one can be written early.
The zero and nonzero flag controls cover both comparison outcomes.

**Reproduction.** The first integrated byte proof omitted the frame
size in `ReleasedGroups`. Lean reported an unknown identifier.
The statement now passes the byte count from the frame check to
every use, including the exchanged-slot controls. With this change
on `c7009f911`, configure Lean 4.37 with `TOWER_LEAN_KERNEL=ON`,
build `tower-proof-check` and `tower-check-lean` and run from the
build directory

```sh
ctest --no-tests=error -V -R '^tower-proof-((shared|round|guarded-restore|guarded-changes)|lean-guarded-changes)$'
leanchecker --from-export recorded_guarded_changes.ndjson
```

All five tests passed in 287.68 s, including a 59 s pause during
the separate qualification timings. Lean reported no axioms for
1,291 queries, including the 41 new ones. The default kernel and
Tower with one and four workers accepted the export. Both Tower
reports agreed at line 2,303,866 after 7,051 declarations. Export
SHA-256 was
`ac157be8c4e12ff2b455ccfcf3f652b8006c4e1754996e0e115ab76aeff6d362`.
The extra-alias source, which moves cleanup to 64, had 1,154
axiom-free queries. It also passed both kernels with 6,731
declarations through line 2,098,882 in both Tower reports.

Changing the exported proof value to the natural zero (expression
2022 on line 2634), one declaration at a time, caused both worker
counts to reject all 13 changes. The first failure in every run
was a type mismatch at the changed declaration. Targets were
`Bound.excludesEnds`, `Bound.preservesEnds`, `closesFromSites`,
`Bound.fillStores`, `fillEarlier`, `admittedFill`, `Bound.headerStep`,
`Bound.headerAndFill`, `releases`, `placedWrites`, `rowControls`,
`endControls` and `projectedHeader`. Next connect the null branch
to the physical header and derive remaining local writes from
the decoded instruction stream.

**Qualification history.** Jenkins #1160 selected `1b19e1c42`
after 261.882 s in queue. It passed in 1,181.586 s. It listed
the archive and checksum. Both requests for each artifact returned
HTTP 404. Both public receipts still named `d9eec2ad2`, leaving
publication unconfirmed.

The next local recipe on tree `c68b5dbee` reached 107 of 129
language fixtures and 227 browser passes before timing out in
900.81 s. The slowest browser cases covered separate shader,
comment and mobile edits. I kept their distinct assertions and
reused verified build inputs for the complete rerun. Package
handoffs fell from 592 to 12 s and x86 differential from 453
to 40 s. The rerun passed in 830.337 s with 162 native tests,
27 drivers, sanitizers, bootstrap, packaging, Node (556 passed
and two skipped), Playwright (227 passed and one skipped),
both differential targets, SwiftShader and 302 verified assets.
The archive digest, 53 sources across 39 examples, tested tree,
recipe and upstream base matched before pushing `c7009f911`.
Jenkins #1161 selected that commit after 1 ms in queue.

### 2026-12-26 · What if allocation fails?

**Decision.** The [allocation proof](../../scaffolding/tests/proof_lean_owner_allocation.tower)
runs one sequence for both results. Write the result, move from
its slot into the owner, copy the alias, compare and read the
actual flag. Branch selection depends on these bytes. The
continuation gets the exact stack that passed the flag test.

**Proved.** The two checks `verified` and `coversFrame` give
`allocationFromCheck` for the recorded words and all fitting
substitutions of the same length. The theorem needs no callback
premise. At any stack base and from arbitrary initial contents,
the result read back from the source reaches the owner slot.
If it is zero, every continuation is skipped. The owner, alias
and flag are zero. Every byte of every subsequent local retains
its initial value. No array is acquired or released. A valid
idle caller retains its heap and admissible loans. The null
case uses an address description only for the stack relation.
It grants no permission to access a null pointer.

Given a successful modeled event with matching layout and
pointer width, the continuation runs on the resulting stack.
Initializing from there establishes the local values and
preserves the owner and the future cleanup temporary. This
holds for both compiler projections and all fitting triples.
The proof still trusts the typed Foundation projection, heap
event semantics and separation of stack and heap. It ends
at initialization. The existing fixed body proof constructs
its initial stack separately. Next feed the actual initialized
stack to that proof through the final release. Generalizing
the remainder to all accepted bodies remains open.

**Controls.** A stale nonzero flag in slot 19, another origin,
a different comparison operand and a changed opcode can each
send a zero allocation into the body. The branch check rejects
each altered record. A flag of two and a missing flag slot
also fail. These controls are at the projection boundary.

**Replay.** Use the five-test command above after including the
allocation generator. All five passed in 337.48 s, including
a 62 s pause during separate qualification timings. Lean 4.37
reported 1,305 axiom-free queries, including 14 new ones. The
default kernel and Tower with one and four workers accepted
the same export. Both Tower reports reached line 2,326,939
after 7,075 declarations. Export SHA-256 was
`b40e510470df64d0ceffd6155fe13532e6b2cac855f5a947e572d0e09baa17f3`.
With the extra alias, cleanup moved to slot 64. The corresponding
1,165 queries, default kernel and both worker counts passed,
with 6,749 declarations through line 2,121,828.

Both worker counts rejected all eleven individual replacements
of the proof term with expression 2022 at the changed record.
The targets were `allocatorPosition`, `Bound.allocatorMove`,
`Bound.nullHeader`, `Bound.nullOutside`, `Bound.successfulEntry`,
`Bound.checkedEntry`, `Bound.allocationCases`, `allocationFromCheck`,
`nullControls`, `bothOutcomes` and `bothOutcomesFor`. The first
error in each run was a declaration type mismatch.

**Build record.** Jenkins #1161 passed in 1,181.157 s including
archiving. Both requests for each listed site artifact returned
HTTP 404 and both public receipts still named `d9eec2ad2`.
Publication remains unverified. The next two exact-tree
qualifications reached 118 and 116 of 129 language fixtures
before the local timeout. Both had 227 browser passes and one
skip. I retained the distinct shader and editor checks and
reused verified inputs for the complete rerun. Package
handoffs fell from 581 to 12 s and x86 differential from
442 to 43 s. Upstream advanced to `e26106be7` during the
rerun. I stopped the obsolete run after 319.41 s, reconciled
both journals and verified the inputs for the two proofs
before qualifying them together. None of the incomplete
runs produced a passing receipt.
