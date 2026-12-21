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

### Typed scalar byte observations — focused check passed locally

The executable meaning now records one byte row for each typed scalar access
at the instant the access succeeds. Each row is tied to the access index,
allocation identity and guest address, and carries the observed byte and its
initialization mark. The replay no longer derives a scalar load value from a
later relocation list or from the final heap. It reconstructs the recorded
little-endian value from these per-access rows and requires every row to have
been initialized. A changed row or initialization mark therefore fails the
independent executable predicate even when a later store restored the final
heap bytes.

The Lean exporter emits `HeapScalarByte` rows and checks their access index,
offset, identity, address, value and initialization state against each
`HeapScalar`. The mutation export changes an access byte's initialization mark
and is rejected alongside the existing scalar-value mutation. The native heap
check and pinned Lean 4.37 audit pass for both 32-bit and 64-bit layouts, and
the concrete `heapSafety` and `heapTransition` theorems remain axiom-free.

This is still a finite observation trace for the checked heap witness. It does
not prove that every Foundation scalar operation is represented, that typed
extraction preserves the rows, or that generated code, native ABI behavior,
concurrency, termination and every program accepted by `--profile stronghold`
are sound.
