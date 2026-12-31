# Stronghold safety and self-hosting

Active goal, 2026-12-16. The [first roadmap](stronghold-proofs-proposal.md#15-progress-log)
established ingredients. [Scoped rows](../../scaffolding/stronghold/access.md)
are the starting point. Every check below is required, including the
compiler, fast ECS, threading and usability. Work on the first unmet
check. Keep a runnable example and a deliberate mistake beside each
new construct.

## Claim to prove

For every program the selected build policy admits, start with
well-typed inputs, live allocations and the permissions promised by
its documented environment. At every finite prefix under any permitted
schedule, each value has its declared representation, each memory
access stays within a live initialized object with the right type
and permission (construction can initialize fresh storage), and no
two unsynchronized accesses to overlapping storage conflict. Each
step preserves these conditions. Execution can continue, return a
well-typed result, or take a specified checked failure before an
invalid operation. Include deallocation, callback lifetimes and
cleanup on failures. Termination is a separate question.

The theorem concerns the exact typed Foundation consumed by the
build. Report compiler, checker, runtime, host and foreign assumptions
by name. Track the distinction between a tested backend and a proved
translation. A successful restricted build alone cannot certify this
claim. Keep ordinary Tower and its pointer grammar available.

## Evidence for returned addresses

The [apple sale](../../scaffolding/examples/stronghold_apples.tower)
can be [checked as a closed entry](../../scaffolding/examples/proofs/README.md#prove-a-returned-shared-address).
The theorem gives the permission and the live initialized target
at each modeled use of a returned address, including pointer copies.
The [December 31 journal](../journal/2026-12-31.md#stronghold--certify-a-returned-shared-address-through-caller-cleanup)
records the proof boundary, tests and remaining obligations.
The [loop extension](../journal/2026-12-31.md#stronghold--keep-one-live-object-through-a-returned-loan)
covers a chosen execution with [repeated reads](../../scaffolding/examples/proofs/stronghold_returned_loop.tower),
writes on exits and controls for a stale copy on the next visit.
The target must remain live with unchanged bytes at every step from
issue to use. A [separate theorem](../../scaffolding/examples/proofs/README.md#check-every-price-in-the-sale-model)
quantifies over the 32-bit argument to a fixed projected sale on all
four combinations of layout and source form. Only its original call
has observations in that theorem. The universal claim above is open.
The next check is
to derive permission on every reachable path of an admitted caller
from its typed code and the admission rule, without assuming a
previously successful execution or its recorded checks.

## Acceptance order

1. **Enforce the profile from the build.** Check the final expanded
   program before emitting or running it. Follow entry points, exports,
   initializers and resolved callees. Reject unknown operations,
   unaccounted call targets and unverified inputs. No module can opt
   out or substitute its checker. Exercise raw Foundation, a new
   spelling, staged generation, imported helpers, aliases, callbacks,
   changed dependencies, cached objects and mixed units. A rejection
   must identify the source and prevent output or execution. Compare
   default builds and successful checked builds at one and four workers.
2. **Specify and prove safety.** Give the executable Foundation model precise
   allocation identity across reuse, lifetimes, byte initialization,
   type validity, bounds, ownership, permissions and checked failure.
   Compare transcripts and first invalid operations at both pointer
   widths. Include aliasing, relocation, stale handles and overflow.
   Mechanize preservation, progress up to declared failures, memory
   safety and race freedom. Connect the actual checker and admission
   decision to the theorem. Audit axioms independently and reject
   altered derivations. Extend the theorem with each subsequent rule.
3. **Infer ownership and borrowing.** Infer access from code. Replay
   each step with a small checker that binds the evidence to the
   program, target layout, policy and dependencies. Cover calls,
   branches, loops, moves, casts, generics, allocation and cleanup.
   Reject deleted, substituted and stale evidence. Keep necessary
   runtime guards in optimized builds. Foreign boundaries require
   explicit reviewed contracts.
   Infer shared reads, exclusive writes and automatic cleanup for
   nested allocations. Support safe pointer operations with evidence.
4. **Support general programs.** Exercise arrays, slices, strings,
   vectors, maps, allocators, arenas, recursion, generics, callbacks,
   error handling and foreign calls with positive and negative cases.
5. **Fast ECS.** Meet the ECS check below, including archetypes,
   sparse components, relationships and generational handles.
6. **Intuitive threading.** Meet the concurrency check below, including
   shared state, synchronization, atomics and requested determinism.
7. **Compiler self-hosting.** Pass the full compiler check below and
   include the features used by the compiler in the proof.
8. **Performance and usability.** Meet the beginner and measurement
   checks below for the earlier workloads.
9. **Reproduce the result.** Repeat the self-build, proof audit,
   examples, rejection corpus and performance comparisons in CI.
   Publish the scope, trusted code, remaining assumptions, measurements
   and editable examples on tower-lang.org as features land. Include
   collections, ownership, ECS simulations, threading and intentional
   safety violations. Run adversarial, differential and sanitizer
   tests, offline proof replay and the full Jenkins qualification.
   Distinguish the native and Playground paths.

## Required workloads and usability

* **Compiler self-hosting.** Inventory every Tower compiler unit and
  its dependencies from the build. Compile the compiler itself under
  Stronghold, then use that compiler under the same policy to rebuild
  itself from clean sources. Compare the two distributions and run
  the existing bootstrap and language suites. Check a deliberate
  violation in a compiler dependency. No unchecked Tower units, blanket
  compiler exemptions or fallback to ordinary Tower. List external
  LLVM and platform contracts separately.
* **Fast entity component system (ECS).** Support tables with multiple
  component types, queries, initialized storage, moves, growth, removal
  and stale handles. Use actual compiler passes and a simulation update.
  Compare with equivalent raw Tower using identical data, layout,
  optimization and synchronization. Inspect optimized loops for
  vectorization, redundant checks, allocation and synchronization.
  Require no added per-row overhead in the direct traversal and no
  reproducible throughput regression beyond measured baseline variation.
  Record warmup, sample spread, wall time, CPU time, memory and compile cost.
* **Threading.** Infer reads and writes through helpers. Schedule
  disjoint work concurrently and order conflicting work. Keep storage
  alive through joins, cancellation and failures. Exercise real
  overlap, nested work, worker reuse, aliasing across partitions,
  deferred structural mutation and cleanup. Check equivalent results
  at one and multiple workers, sanitizer runs and scaling against raw
  Tower. Measure the second invocation on the same pool separately.
* **Beginner experience.** Start with values and plain verbs such as
  read, write and move. Infer lifetimes, partitions and joins in
  everyday code. A beginner should be able to update positions from
  velocities, split work and fix an overlapping write without manual
  lifetime notation, proof terms or synchronization primitives.
  Point to both conflicting uses, say what is still using the data,
  and suggest a safe edit. Test examples and diagnostic locations.
  Observe first-time users completing these tasks with the guide
  alone and record where they need help. Automated output checks
  alone cannot establish that people understand a feature.
