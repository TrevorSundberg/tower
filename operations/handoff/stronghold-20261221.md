# Stronghold handoff for 2026-12-21

## Role and machine

Role: Stronghold, Tower proof language and memory/type safety work.
Machine: this Linux workstation at `/home/agent/projects/tower`.
Repository: `TrevorSundberg/tower`.

## Goal

The complete standing goal is reproduced verbatim below.

Make Stronghold a provably safe, high-performance, intuitive language built on Tower, capable of implementing Tower itself.
Stronghold must provide mathematically established memory safety, type safety and data-race freedom while preserving Tower’s extensibility, performance and low-level capabilities. Safety should be automatic wherever possible. Ordinary programmers should rarely need to write proofs, specify lifetimes or understand the underlying verification machinery.
Complete the following requirements in order, working on the first unmet acceptance check.
Build-enforced safety profile. Implement --profile stronghold without deleting existing Tower features or pointer grammar. Enforce safety on fully expanded, typed Foundation, including imported modules, custom grammar, generated code, generics, callbacks, initializers and exports. Prevent bypasses through raw Foundation, cached artifacts, linking or user-defined checkers. Preserve ordinary Tower compatibility.
Formal semantics and safety proofs. Define precise executable semantics for memory, allocation, object identity, pointer provenance, initialization, ownership, alignment, bounds, types and concurrency. Mechanize proofs of type preservation, progress, memory safety and race freedom. Connect these proofs to the actual checker and accepted programs. Explicitly document and minimize trusted assumptions.
Intuitive ownership and borrowing. Support ownership transfer, shared reads, exclusive writes, borrowing, references, automatic cleanup, nested allocations and safe resource management. Infer lifetimes and permissions wherever possible. Support safe pointer operations when their required properties can be established. Retain necessary runtime checks when static verification is insufficient. Produce actionable diagnostics explaining the problem and how to fix it.
Safe general-purpose programming. Support practical arrays, slices, strings, vectors, maps, allocators, arenas, generics, recursion, callbacks, error handling and foreign interfaces. Implement these abstractions in Tower wherever possible. Require checked evidence or explicitly audited contracts across unsafe boundaries.
High-performance ECS. Support contiguous component storage, archetypes, sparse components, generational handles, queries, relationships, structural changes, nested storage and parallel iteration. Infer access requirements and prove disjointness where possible. Avoid unnecessary per-entity checks, allocations, reference counting, synchronization and indirection. Preserve vectorization and cache efficiency.
Safe, intuitive threading. Support parallel loops, worker pools, jobs, dependency scheduling, scoped concurrency, shared state, synchronization, atomics, cancellation and deterministic execution where requested. Infer dependencies and partition work automatically where practical. Prevent conflicting access, use-after-free and premature resource release. Demonstrate actual parallel execution and scaling.
Compiler self-hosting. Migrate the entire Tower compiler and its Tower dependencies to Stronghold. Compile the compiler under Stronghold, then use that compiler to rebuild itself under Stronghold. Require reproducible bootstrap results and passing compiler suites. No blanket exemptions, unchecked Tower units or silent fallback to ordinary Tower.
Performance and usability. Benchmark against equivalent optimized raw Tower using identical workloads, layouts, targets and synchronization. Measure runtime, compilation time, memory, allocations, parallel scaling and generated machine code. Eliminate avoidable overhead. Design readable, discoverable syntax understandable to novices. Avoid cryptic notation, mandatory lifetime annotations and unnecessary ceremony. Validate usability through realistic programming tasks.
Examples and continuous verification. Add editable examples to tower-lang.org as features land. Include collections, ownership, ECS simulations, multithreading and intentional safety violations. Maintain comprehensive positive, negative, adversarial, differential, sanitizer, proof-replay and performance tests. Verify through the repository’s full qualification and Jenkins workflow.
Completion criteria: Every requirement must have reproducible evidence. Distinguish mathematically proven guarantees from tested behavior. Record decisions, limitations and results in the project journal. Continue autonomously until all requirements pass. Never weaken safety, performance or usability requirements merely to declare completion
## What I was doing at handoff

I was finishing the active qualification for a Stronghold proof increment that records typed scalar byte observations at the instant of each heap scalar operation. The first pre-commit run timed out at the 900-second recipe limit after browser and language work. During that run the remote `main` advanced, so I rebased onto `f733a870dd42e5936510801db4a969a9dc9c5d1c` and reran the complete recipe on the exact rebased tree. The second local pre-commit run also reached the 900-second limit after substantive stages. I preserved the staged work on the required handoff branch. The push hook then ran the complete recipe on that exact tree and passed.

## Repository and branch state

- `main` and `origin/main` remain at `f733a870dd42e5936510801db4a969a9dc9c5d1c`.
- Unfinished work is on `handoff/stronghold-20261221`.
- The last pushed commit on that branch is `ecd72b7979ad452e23a90498a605979dab73ff19`, titled `Record typed scalar byte observations`.
- The pushed commit tree is `d27eeef361d9dfedcfcc733798abcabe0243983d`.
- The branch is clean and tracks `origin/handoff/stronghold-20261221`.
- No pull request was opened.
- No uncommitted changes remain.

## Changes in the handoff commit

`scaffolding/compiler/foundation_memory.tower` now records an indexed `MeaningHeapScalar` witness and a `MeaningHeapScalarByte` row for every byte read or written by each typed scalar operation. Replay checks the access index, byte offset, allocation identity, address, initialization bit and little-endian reconstruction before accepting the scalar value. The replay invokes this byte check in addition to the existing heap, event, copy and scalar checks.

`scaffolding/tests/proof_lean_heap.tower` exports the per-access byte rows to Lean, checks identity, addresses, offsets, values and initialization, and adds an altered-initialization negative proof case. The focused Lean checker accepted the original evidence and rejected the altered byte witness at both pointer widths.

`docs/research/stronghold-proofs-proposal.md` and `docs/temporal-opcode-research-journal.md` record the design, focused evidence, qualification timings and limitations.

## Qualification and jobs

- Focused heap and Lean checks passed on both target widths before the full recipe.
- The first cold pre-commit run on the pre-rebase tree timed out after 900 seconds. It had completed 227 browser cases and the language stages had passed. Log: `/tmp/stronghold-scalar-bytes-precommit.log`.
- The rebased pre-commit run also timed out at the recipe limit. Its log is `/tmp/stronghold-scalar-bytes-rebased-precommit.log`. It reported no test failure before timeout.
- The subsequent push hook on the exact pushed tree passed the complete Tower Jenkins recipe. Log: `/tmp/stronghold-scalar-bytes-handoff-push.log`. It recorded 227 Playwright passes and one skip, 555 Node passes and two skips, 111 native CTest passes, Stronghold proof tests, ASan and TSan checks, WASI, linker handoffs, hosted ELF, bootstrap comparison and deployment verification. The final receipt says `Tower Jenkins recipe passed on tree d27eeef361d9dfedcfcc733798abcabe0243983d, main f733a870dd42e5936510801db4a969a9dc9c5d1c`.
- An earlier Jenkins queue item 4145 was submitted for `ad938728424d5e495a4f7a378a49ccf4806cc189` and was observed blocked behind build 868. Its final result was not observed. No Jenkins job was submitted for this handoff branch.
- No build, test, browser, compiler, Playwright, CTest or hook process remains running.
- Disk after qualification is 409 GB free on the 500 GB overlay, with 92 GB used. Active verified caches and artifacts remain under `/home/agent/.cache/tower`.

## State of the proof work

The increment is a tested witness-strengthening step. It is not a proof that every admitted Stronghold program is memory safe. The current evidence is finite and trace-based. It does not yet establish complete extraction faithfulness for arbitrary Foundation, all scalar operations, arbitrary raw bytes, ABI and foreign boundaries, generated code, concurrency, termination, race freedom, or all programs admitted by `--profile stronghold`.

The earlier formal progress work proves one-step progress for the covered instruction cases and recursive examples, but the theorem still needs reachable-state coverage for every instruction, conditional branch and suspended caller. The overall Stronghold goal remains open.

## Open tasks in priority order

1. Reconcile this handoff branch with the next owner-selected base and complete any required Jenkins qualification for `ecd72b797` before landing it.
2. Extend the executable semantics and checker connection from typed scalar byte traces to every typed Foundation memory operation, including extraction and generated code.
3. Prove progress over every reachable instruction, conditional branch, call/return continuation and suspended caller.
4. Mechanize type preservation, memory safety and data-race freedom for the full accepted fragment, with explicit trusted assumptions.
5. Complete automatic ownership, borrowing, lifetime inference, cleanup and safe resource management.
6. Cover practical collections, foreign interfaces, ECS storage and safe threading with checked contracts and proofs.
7. Complete compiler self-hosting under Stronghold with reproducible bootstrap evidence.
8. Finish performance, usability, editable examples and continuous verification evidence for the remaining acceptance criteria.

## Blockers

The complete local pre-commit recipe exceeds its 900-second limit on this machine, largely due to the browser suite and repeated release setup. The complete push-hook recipe passed after reusing verified inputs. Jenkins status for the earlier `ad938728` queue item is unknown. The formal proof is intentionally incomplete and must not be described as a universal safety guarantee.

## Next concrete steps

1. In the next OpenHands session, fetch `origin`, verify `handoff/stronghold-20261221` still points to `ecd72b797`, and inspect Jenkins before any landing decision.
2. Rebase onto the current `main` if it has advanced. Run the exact Jenkins recipe on the resulting tree before committing or pushing.
3. Continue from the first unmet proof acceptance check. The immediate formal target is reachable-state progress coverage beyond the current one-step and recursive examples.
4. Preserve the finite-trace limitation in the project journal until the checker is connected to all accepted typed operations and the mechanized theorem covers them.

## Setup and traps

- Checkout is `/home/agent/projects/tower`, with the pre-commit and pre-push hooks enabled.
- Use the repository toolchain and `bash internal.sh` recipe. Do not assume the local warm receipt applies after a rebase.
- The working branch is a handoff branch because the source hook timed out before the push-hook rerun. Do not land this branch on `main` without a fresh exact-tree qualification and owner approval.
- Keep generated proof records and checker reports tied to the exact source tree. A changed source, target width, worker count or proof record invalidates prior evidence.
- Do not claim universal memory safety from the current scalar byte witnesses. They validate captured typed operations and reject altered evidence.
