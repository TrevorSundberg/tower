Do NOT modify todo.txt.

## Keep clones small

- Keep tracked files below 180 MiB in total. The commit and push hooks
  check staged trees. New or changed blobs may be at most 1 MiB. The old
  project journal may grow up to 24 MiB. New entries go into one file per
  day in `docs/journal/`, each below 1 MiB. Keep published sites, packages, compiled output,
  archives, Git bundles and run captures out of Git, including tags.
- Upload generated files as versioned release assets or Jenkins artifacts.
  Record the source revision, download URL and SHA-256. Verify the digest
  before extracting any archive. Never publish to `gh-pages` or point a tag
  back into old site history. Preserve source ancestry and release tags.
- Preserve the checksum-pinned bootstraps in Git and active test fixtures.
  New compiler binaries are release downloads. Git holds their URL, SHA-256
  and source revision, and the compiler before them stays available as the
  way back. Verify an empty-cache build. Keep the size checks enabled.
- For a large migration, measure a fresh clone and the checked-out bytes
  separately. Audit all refs, referenced commits, submodule pins, tools
  and cold caches. Verify backups before changing any published ref.
  [Archived inputs](docs/archived-inputs.md) describes recovery.

## Workflow and evidence

- **No branches. No patches.** This applies to every contributor, agent,
  subagent, and machine. Work directly on `main`. Never create or push another
  branch, including a temporary, backup, or agent worktree branch.
- Edit the tracked files directly. Never create, save, apply, or send patch
  files or exported diffs. Never use a tag, stash, journal entry, or handoff
  as a substitute for publishing the work.
- **Commit and push every change to `origin/main`.** Run the required checks,
  commit on `main`, and push normally. If `main` advances, reconcile with it
  and repeat the checks. Resolve failures before publishing. Verify the
  remote `main` contains the commit before reporting completion.
- Work directly on `main`. Start with `git pull --rebase` and preserve
  unpublished work. Stage the intended files. `sh .githooks/check --land`
  brings your commits into `main`. It puts them on top of the newest `main`,
  runs the complete check on each of them, pushes, and starts again if somebody
  was faster. Its last line begins with "Landed", or it says why not. If `main`
  has changed the same lines, resolve that with `git pull --rebase`.
- Every commit must pass the complete check on that exact tree, in a clean
  workspace containing the staged content, including new files. A failed or
  interrupted stage leaves the change uncommitted until it passes. The hooks
  see to all that. Never get around them with `--no-verify`, and never force
  a push.
- The complete check has to run natively on every computer: Windows, Linux
  and macOS, x64 and arm64, fast or slow, with or without a GPU. It never
  requires Docker, WSL, another computer or a Jenkins receipt. **"It needs
  Linux" is a fault in the check and never an answer.** Fix the test or its
  harness, and never skip or weaken it.
- That check is one Tower program, [scaffolding/check](docs/ci/check.md).
  `sh .githooks/check` runs it on your files, and `sh .githooks/check NAME`
  only the steps whose names begin so. `bash build.sh` runs it for Linux x64
  in Docker. What has passed counts in every clone on that computer, and it gets
  its tools by itself. On Linux it needs glibc 2.34.
  The first check on a computer takes 2 to 5 hours of processor time, divided
  by its threads, and 6 GB of room. Start that one in the background. It can be
  stopped at any time and goes on where it was. If Jenkins fails, repair `main`
  before anything else.
- A test's result counts until something it reads changes: its files, its
  command or its compiler. When `main` moves during a check, merge the new
  commits and repeat the tests they affect. Every test must have passed with
  exactly the files that land.
- Time limits only stop tests that hang, and they follow the speed of the
  computer. A slow computer takes longer and never fails for it. Jenkins keeps
  its limit of 20 minutes for the complete build.
- Enable the tracked hooks before the first commit, with
  `git config --unset core.hooksPath; git init --template=.githooks/template`
  in the top folder of the clone. The first part removes the setting that older
  clones have. With other existing hooks, chain each corresponding tracked hook
  and propagate a failure from either.
  The pre-commit hook reads Git's effective index for partial commits.
  The merge and apply hooks cover automatic commits, and
  `prepare-commit-msg` covers replay by the merge rebase sequencer.
- Only the owner changes `todo.txt`. The hooks refuse it, except in a clone with
  `git config tower.owner true`. That is for the owner's own clone.
- Target 10 minutes for the complete Jenkins build and keep the maximum at
  20 minutes, from executor start through required artifact packaging and
  verification. Record queue wait separately.
- Use measured stage timings to choose which redundant tests to cut and
  which fixtures to simplify first. When several cases exercise the same
  user workflow, share setup and combine their assertions in one quick
  end-to-end test. Preserve coverage of distinct failure modes, platforms and
  critical user behavior. Record what each removed test covered and verify
  that the retained check catches the regression.
- Jenkins verifies the pushed revision and publishes only its successful
  matching site archive. Check the published revision and archive SHA-256
  against the [live receipt](https://tower-lang.org/kinmen-build.json).
  Keep new CI on Jenkins and existing Windows exceptions on their assigned
  workflows. macOS and arm64 may run on GitHub's free computers for public
  projects, because Jenkins has neither.
- Before work, read relevant entries in `docs/journal/` and
  [the older project journal](docs/temporal-opcode-research-journal.md) and applicable
  design/handoff docs. Write new entries to `docs/journal/YYYY-MM-DD.md`, one
  file per day. Once it has 900 KB, go on in `YYYY-MM-DD-2.md`, because the
  hooks refuse a file above 1 MiB. Maintain it throughout substantive work: sources,
  findings/root causes, approach, experiments (including failures), decisions,
  commands/environment, measurements, validation, limitations and next steps.
  Preserve history; explicitly distinguish proposals, implementation and evidence.
  Honor explicit read-only requests by reporting findings without writing files.
- Fail fast with actionable diagnostics and nonzero failure results. Preserve
  errors and logs; never hide a failed check, silently substitute unsupported
  behavior, or turn a skip into a pass. Drain owned jobs before releasing inputs.
- Keep changes concise and scoped. Fix measured iteration bottlenecks, remove
  redundant steps, batch related changes, and freeze inputs during builds. Reap
  failed processes before editing/restarting; do not overlap builds in one cache.
  No repository-wide cleanup or formatting sweeps.
- Record persistent linker inputs on the executable entry's depfile, including
  explicit objects and the runtime selected for that target. Verify each input
  independently by touching only that file. The executable must rebuild once
  and the next invocation must be clean. Object-only outputs should stay clean
  when only the link runtime changes.

## Test portability

- **All tests and the pre-commit hook must pass regardless of hardware
  or platform.** This applies to every test, including native runs and
  Docker on Windows, with or without a physical GPU. If a test assumes
  a particular computer, device, driver or operating system, **modify
  the test or its harness**
  until the same behavior is verified everywhere. Fix a product defect
  in the implementation when the test exposes one.
- Provide a deterministic software backend, fixture, emulator or equivalent
  portable test where a capability is absent. Exercise the real backend
  when available. Report the backend used and test the fallback on machines
  that also have the device. An explicit hardware-only check must fail if
  it cannot use the requested hardware.
- Enforce this in the tracked pre-commit and pre-push hooks with one complete
  check that is the same on every host. Programs built for another system run
  in an emulator. Never silently downgrade to a reduced check.
- Preserve the assertions and failure detection. A skip, conditional early
  return, ignored failure, relaxed expectation or smaller test selection
  does not satisfy this requirement. If a check needs a target-specific
  environment, include it in the complete recipe through a suitable runner.
  Record which paths actually ran and identify anything still unverified.
  A reduced local run alone is never evidence that all tests passed.

## Tower Jenkins recipe

Jenkins still runs this old form of the complete check, because the new one
takes longer than 20 minutes when it begins with nothing. It runs only on Linux
x64 or in Docker. A commit can break it although the complete check has passed.
Don't add new steps to it.

Run `bash ./internal.sh` from the repository root on Linux x64 with the
Jenkins job's environment. The repository's Docker entry point is
`bash ./build.sh --old` on a compatible machine. It builds the Linux amd64
image, mounts the checkout, and invokes the same full script. Match the job's
`TOWER_BUILD_JOBS` and browser configuration. For example, build 386 granted
14 build jobs (5 native, 5 address sanitizer, 4 thread sanitizer) and ran
Playwright with four workers. Run builds, browser tests and measurements
on your own machine.

The [image definition](docker/Dockerfile) lists the Linux development tools,
including Clang/LLVM/LLD 19, compiler-rt, GCC and the native startup objects,
CMake, Ninja, Make, AArch64 cross tools and sysroot, QEMU and SPIR-V tools.
Use the checked-in Linux x64 bootstrap, WASI SDK 34, the locked npm packages,
Node 22 for the editor tests (`TOWER_EDITOR_NODE_BIN` on Jenkins), and the
locked Playwright Chromium with its system dependencies. The machine must
be able to run the sanitizer binaries.

The [full script](internal.sh) owns the stage order and settings.

1. Verify the bootstrap and run the timed native, ASan/LSan and TSan lanes.
   Run the language and editor checks, hosted ELF link and execution checks,
   WASI tests, bootstrap comparison and IDE reactor tests.
2. Run the linker handoffs, build the portable, threaded and LLVM reactors,
   and run native and target checks, including the linked WebGPU stages.
3. Install Chromium. Build the site with `TOWER_REQUIRE_THREADS=1` and
   `TOWER_REQUIRE_BACKENDS=1`, including the first-edit object package and
   manifest. Run the Node tests, browser export checks, full desktop and
   mobile Playwright suite, local deployment verification and Windows and
   Apple package handoffs. Follow the [platform inventory](docs/ci/platform-checks.md)
   for checks that run on matching hardware.

Read the `tower` job with `kinmen-team jenkins PATH`, where PATH is a
Jenkins API path. Use `/job/tower/NUMBER/api/json` for the selected
revision, result and duration, and `/job/tower/NUMBER/consoleText` for the
original output and stage timing. After success the archived site is under
`/job/tower/NUMBER/artifact/`. A normal main build checks the published commit.

## Tower implementation and bootstrapping

- For Language work, implement surface features in importable Tower source.
  Give a user module the same capture, type, layout, staging and diagnostic
  facilities as the standard prelude. Exercise a user-defined spelling in a
  fixture, including capture into a local and forwarding an existing value.
  For a grammar-directed capture, exercise a non-expression rule from an
  imported module and verify the original entity and operand span. Traverse
  the owning ECS snapshot through its public components. Record which data
  and operations survive staging in executable fixtures.
  Preserve target layout, source spans, effects and lazy dependency cycles.
  Follow the [compile-time value goals](docs/tower.md#compile-time-value-goals)
  when migrating the reflection, evaluation and initialization expressions.

- Write all new project-owned code in `.tower`: compiler/runtime, libraries,
  tests, fixtures, tools, benchmarks, audits and temporary/one-off experiments.
  Do not add C++, Python or JavaScript implementations of logic Tower can own.
  Keep only necessary OS/foreign/browser/UI/transport boundaries outside Tower.
- Before porting a tool, audit callers and remove or simplify unnecessary work.
  Implement the smallest remaining behavior through shared Tower libraries and
  existing build/execution entry points. Prefer practical in-house libraries to
  new non-Tower dependencies; retain explicit host/target/capability contracts.
  Port touched legacy logic where useful; measure actual migration separately
  from GitHub language classification. Do not reintroduce native seeds/adapters.
- Use `tower.tower` as the main implementation language. Extend its ordinary
  rules and shared checking/lowering when useful; keep Bedrock/Foundation small.
  Audit touched code for supported expressions, loops, enums, initializers,
  `defer`, generics and containers. Preserve effects, ownership and invalid or
  Foundation-only fixtures; avoid unrelated mechanical rewrites.
- **Publish before adoption:** implement syntax using the previous language,
  build/validate a successor, publish/pin its complete executable and resources
  with hashes/provenance, then migrate compiler/build/tool sources. A private
  cache compiler is insufficient. Run a clean documented build with no private
  bootstrap override; repeat after rebasing onto changed compiler inputs.
  The compilers that `bootstrap/first.txt` names are canonical, and those in Git
  are the way back. Distinguish this development bootstrap from a validated
  portable release. See
  [bootstrap distribution](docs/bootstrap-distribution.md) and
  [bootstrap resources](bootstrap/README.md).
- When the release recipe reuses verified runtime assets for a documentation
  change, retain their original build-source identity and publication receipts.
  Run the complete check on the documentation tree before committing.

## Own compiler toolchain

Decided by the owner on 30 and 31 December 2026. Tower ends up without outside
compiler tools: no Node in the download, and no Clang, LLVM, LLD, Binaryen,
SPIRV-Tools, Naga, SPIRV-Cross or DXC in the product or its build. What Tower
needs from them and from MLIR moves into one shared Tower compiler. The native
check comes first, then a native download, then the shared instructions and
optimizer, then one output after the other. Where an older line in this file
differs, these apply:

- One path for every output. Tower's instructions go directly to bytecode,
  WebAssembly, machine code, shaders, C and BrightScript. Nothing goes through
  SPIR-V or LLVM text on the way to something else.
- The instructions hand out values from `loop`, `if`, `switch` and named
  blocks, or carry them as parameters of a label. They have no phi nodes. One
  table defines every operation for the checker, optimizer, interpreters,
  writers, disassembler and documentation.
- Levels 0, 1 and 2 mean the same for every output: 0 builds fastest, 1 is for
  everyday runs, 2 makes the fastest code. Small size is a separate switch.
- Write each pass once and share it between CPU, GPU, WebAssembly and bytecode.
  Add no pass that works only inside LLVM, except fixes for wrong results. This
  includes numeric kernels and the Temporal recorder.
- An output leaves LLVM once ordinary programs run within 1.2 times today's
  time. Numeric kernels may use LLVM until vector code is Tower's own. Until an
  output has switched, `--backend` chooses, never silently.
- Above each ported routine, name project, version, file and function of every
  source, one line each, and keep them current. The check reads these lines.
  [Ported code](docs/ported-code.md) has their form.

## Write Tower so Temporal can stay on

- Aim for fast, always-on Temporal with a small history. When writing Tower,
  split work where one result can change independently of another. Give
  each helper explicit inputs and results or bounded output views. Test
  the helper on its own and through its caller. Keep ordinary loops,
  pointers, containers and local mutation available.
- Keep temporary work private to the invocation or worker. Identify who
  owns scratch, how it starts, its last reader and whether any reference
  can escape. Make aliases, allocation effects and shared writes visible.
  Let the compiler infer dependencies from checked operations and actual
  reads. Never rely on unchanged pointer identity or a hand-kept list of
  dependencies for ordinary Tower code.
- Use the shared compiler to prove when a helper can run directly. Inline
  or unroll where it pays. Omit private bookkeeping only when repair,
  exact convergence, reader transfer, inspection, limits, traps and
  scheduling remain equivalent. Keep general repair for the rest. See
  [the checklist example](docs/temporal-opcode.md#private-scratch-and-independent-calls).
- To show what happened inside a private helper, the inspector may run that
  one call again from its recorded inputs (the owner, 1 January 2027). So keep
  no value inside it that only an inspector would read. This holds for a call
  that is proved to depend on its recorded inputs alone and to have no effects,
  and for each recorded piece of code without a call or a loop.
  The second run uses its own scratch, changes no history and has to give the
  recorded result bit for bit. Nothing in front of the call is replayed, and
  repair after an edit follows the rules below.
- At the smallest external interface, specify what the provider observes,
  when an answer expires, and what can be prepared, published or cancelled.
  Account for new, moved and removed calls, retries, failure and resource
  lifetime. An access declaration alone cannot authorize repeating an
  effect. See [external call decisions](docs/temporal-opcode.md#external-call-decisions).
- Measure recording overhead against ordinary execution as well as repair
  against fresh recording. Count history bytes written, live bytes, scratch,
  allocator and process peaks, and whole calls skipped. A smaller trace
  alone does not establish a speedup. Before joining independent results
  in one helper, edit each input separately and count how many results
  have to be recomputed. The rules below still apply.

## Temporal re-execution direction

- Accept every edit. Repair re-executes the operations an edit affects. It
  never refuses an edit, never limits edits to equal-length changes and
  never records the whole program again as a fallback. A trap or recording
  limit is a valid result only when a fresh run of the edited input reaches
  it too.
- Propagate changes through the recorded operations. Re-evaluate an
  operation whose inputs changed and stop where its result is bit-identical
  (-0 and +0, NaN payloads and padding differ), but still move its readers
  to the new producer. A changed decision re-executes from the decision to
  its immediate post-dominator, reading earlier state from history. At that
  join, compare every byte either path wrote plus the region's live-ins, and
  continue only from the differences. Process work in occurrence order.
  A repair restarts at the start of the recorded piece that holds the
  changed operation, never earlier, and never moves backward from there
  (the owner, 1 January 2027). A piece has no call and no loop in it, reads
  only its recorded inputs and has no effect that anybody outside can see.
- Reuse a shifted part of the old run only where its recorded inputs match.
  Search the old suffix, reuse contiguous stretches and derive input
  positions from order rather than absolute offsets. The cost of finding a
  match must not grow with the length of the suffix.
- Do not add reuse rules for particular access patterns, such as hash-table
  probes, scans or lookups, that refuse an edit when they do not apply. A
  pattern-specific shortcut is acceptable only as an optimization proven
  equal to re-execution, with re-execution handling every case it does not
  cover.
- Keep no state checkpoints or snapshots, including thread or fiber states,
  and never replay a chronological suffix. Derive a thread schedule's state
  from its recorded thread operations and rejoin the old run at the first
  equal state.
- After every accepted edit the live history must equal a fresh run's
  history for the edited input: the same occurrences and semantic digest,
  with live history bytes at most 9/8 of a fresh recording plus 4 KiB. A
  trapped history ends at the trap. Check this after every edit in fuzz and
  regression suites that include insertions, deletions and length changes.
- When an edit re-executes at least 90% of a fresh run, repair may take at
  most 1.5 times the fresh run plus 0.5 ms, and peak memory may reach the
  accepted history plus one fresh history. Report wrong results, refusals
  and fallbacks separately. Each one fails acceptance.
- Interpreted and compiled engines must produce identical output for the
  same program and input, including heap addresses and thread limits.
  See [general re-execution](docs/temporal-opcode.md#direction-general-re-execution).

## Platform edits for temporal files and Playground stdin

- For [generated replay helpers](docs/temporal-opcode.md#restart-and-rejoin-in-a-generated-helper),
  distinguish a restart site from a safe rejoin. After an equal-valued change of
  producer, edit the new producer and the displaced one separately to check
  both the new subscription and removal of the old one.

- Follow the [typed repair block direction](docs/temporal-opcode.md#direction-typed-repair-blocks).
  Use each operation's checked target type and layout for its inputs and results.
  Batch ready occurrences in a generated entry. Fuse a chain or continue a loop
  only while dependencies establish readiness and preserve convergence at each visit.

- Give Playground stdin, writes made through Tower, and platform file-change
  notifications one shared, byte-oriented temporal file edit API. Identify the
  input and its base revision. Express an edit as a byte offset, the number of
  old bytes to remove and the bytes to insert. For example, inserting `X` at
  offset 2 in `abcd` produces `abXcd`. The same operation handles replacement
  and deletion. Validate the revision and bounds before publishing any change.
- When the editor or writer knows the edit, submit it directly. Convert browser
  text positions to UTF-8 byte offsets at the boundary. When a watcher only
  signals that a file changed, read the new bytes, compare them with the
  retained version and submit equivalent edits through that same API. Support
  a complete input image on first load and when a caller needs to resynchronize.
  If a base is stale, resynchronize before applying offsets from that revision.
- Apply edits to the temporal input first. Instrumented opcode dependencies
  determine which observed bytes, read counts, cursors and EOF results change,
  which guest instructions execute, and which ordered writes change. Preserve
  the accepted input and output when a candidate is cancelled or superseded.
- Test the same insertion, deletion, replacement, undo and no-op through the
  Playground and an actual watched file. Include a multibyte character before
  the edit. On the file path, also exercise binary data, an atomic-save rename
  and duplicate notifications.
  Compare final bytes, observed reads, guest dispatches and stdout effects
  against the direct-edit path, and compare results with fresh execution.
  Measure host scanning separately from guest replay.

## ECS, dependencies and threading

- When adding a compiler pass, name the world that owns its inputs, the
  components it reads and writes, and the coordinator that publishes its
  results. Trace one entity from creation through its last reader before
  choosing storage. A persistent handle identifies an entity. A temporary
  borrow needs a live owner, stable storage and permission for that access.
  Give worker callbacks distinct types for their read and write views so the
  compiler can catch a swapped argument. At the request site, identify the
  allocation behind each view and the byte or element range the worker can
  reach. Two views can point into the same buffer. Keep the owner alive until
  the last job drains and check whether a callback can save a pointer beyond
  that point. When a new wrapper adds per-job state or dispatch work, measure
  a short operation twice on the same live pool. Record its second invocation
  separately so startup cannot mask the cost of reuse. See the
  [linked Wasm relocation experiment](docs/typed_ecs_access_ca543287.md#linked-prototype-and-adoption-decision).
- When a helper takes jobs of type `T*`, carry that type into any callback
  that receives one of those jobs. The [semantic stage cleanup](scaffolding/compiler/compiler_kernel.tower)
  pairs a `T**` job list with `function(void, T*)`. Passing the declaration
  cleanup to a function-body job then fails during compilation.
  If publication fails after the workers join, clean up borrowed results while
  their backing stages are still live. In a regression, keep a second view open
  across publication and check that each job releases its lease before closing
  that view. To test disposal of borrowed values, observe a populated result
  list at cleanup. See the [joined publication test](scaffolding/tests/semantic_body_admission_checks_test.tower).
- For a dependency, write down which value is missing and which query can
  produce it. Test a forward reference and an edit to that producer. The edit
  must invalidate the consumer through aliases. A read in an untaken branch
  should leave the consumer runnable. Compare the resulting Foundation,
  diagnostics and guest output at one worker and at the intended width.
  Track a binding's type separately from its value. Taking the address of a
  mutable binding can rule out capturing its value while leaving
  `decltype(binding)` available. In edit tests, record which module snapshots,
  worlds and semantic results survive between requests. See the
  [staged forward reference](scaffolding/tests/staging_aliased_type.tower)
  and the [retained import test](scaffolding/tests/execution_world.tower).
- A worker limit is shared by every live owner of a fixed browser pool. Size
  nested work from the slots available when its pool opens. Dispatch through
  the returned pool count and keep the caller able to finish when all children
  are occupied. Exercise two live owners, cancel each in turn, and check the
  survivor's results and returned slots. After releasing one owner, check
  that an available child actually runs alongside the caller. Also close a
  fully occupied pool and reopen it immediately. A pthread join can complete
  before the browser worker marks its slot ready for reuse. Record the slot
  used by a successful spawn. At join, wait for that slot's ready or failure
  notification while the joined handle still owns it. Delay that notification
  in the regression and check the next grant as well as eventual retirement. See the
  [Tower regression](scaffolding/tests/lr_budget.tower) and
  [browser selection](playground/tests/shared_compiler_worker.mjs).
- Use the shared world-owned entity/component model wherever it fits, especially
  grammar rules, tokens/parse nodes, ASTs, types, Foundation operations, transforms,
  reflection and compiler work. Enrich those entities instead of adding another
  authoritative AST/IR. Tables, queues, parser tables and execution caches are
  derived indexes. Model ordered/named relationships and hierarchies explicitly.
- Apply Flecs-style archetypes, queries and staged structural changes. Select
  dense/cache-friendly columns for bulk traversal and sparse/stable storage where
  access patterns or lifetimes require it. Measure indirection, fragmentation,
  allocation, cache locality and false sharing; an archetype index alone is not
  packed payload storage. Before copying payloads for a faster scan, trace the
  real caller's access order. Count repeated reads and adjacent slots, and include
  the cost of constructing the copy in the comparison. If a caller retains a
  payload address, exercise it across publication into another archetype.
  Use proven alias/access information for Burst-style
  vectorization; never invent `noalias` guarantees. Prefer one small, generic,
  extensible Tower framework over parallel special-purpose implementations.
- Schedule lazy type, `decltype`, layout, body, lowering, proof and evaluation
  queries through the shared dependency graph and job handles. Track declaration
  identity, aliases, writes, escapes and invalidation. Request needed producers;
  suspend/resume on new dependencies instead of blocking workers or recursively
  forcing completion. Reject stale revision/profile/dispatch tickets.
- Use resumable phase pumps with progress/waiting/completion/failure states.
  Diagnose cycles with dependency paths only after the owning pipeline exhausts
  eligible producers. Keep lexical continuations on work components; transfer
  scratch at joins without replaying checked statements, arguments or effects.
  Discover staged reads through executed control flow: untaken branches must
  not create false dependencies/cycles. Validate captures against their owning
  declaration/frame, not coincident offsets.
- Support parallelism **between compilation units and within units**, including
  independent trees/subtrees and ready dependency work, on supported native and
  browser hosts. Reuse `CompilerWork`, `WorkGraph`, `WorkPool` and
  `compiler_kernel_dispatch`. Share an explicit worker/memory budget across outer
  and nested work; refill available lanes without unnecessary batch barriers or
  oversubscription. Use all profitable available cores, preserve a fast serial
  path, and document host limits. A sequential loop or queue width proves neither
  concurrency nor speedup. Current coverage is in
  [compiler services](docs/compiler-services.md) and
  [the threading handoff](docs/compiler_ecs_threading_handoff.md).
- Pass world/session ownership explicitly; derive component kinds from that
  world. Confine default-world/global state to legacy boundaries. Workers own
  scratch, diagnostics, interpreter state and output stages; shared inputs and
  context descriptors are frozen before dispatch. Set world budgets before
  handoff; use `compiler_buffer_allocate/free`, not global allocation counters.
- Reserve tickets, component read/write ranges and exclusive leases before
  dispatch. A pinned view protects lifetime, not payload mutation. Build query
  plans before dispatch and keep cursors private. After joins, the coordinator
  publishes structural changes, interning, shared indexes and reference ownership.
  Call `entity_stage_hold` for queued references before closing the last input
  view; finalizers release discarded ownership. Joining does not release leases:
  publish affected stages before mutating entities leased by other jobs.
  Keep payload addresses stable, pools store/stage-owned, and table transitions
  reserved before commit; release private pool links before stage destruction.
- Before packing an immutable index, inspect what each public lookup returns.
  If callers retain an address, identify its owner and preserve its lifetime.
  Once the owner freezes the row order, private slots can share one allocation.
  Check the sum of the row lengths against the target's addressable slot count
  before converting it to bytes. Compare lookups with the original ordered
  entries at both ends of each range and in the gaps. Exercise allocation
  refusal after a valid prefix. When construction selects a grammar conflict,
  deny the next index allocation and assert that the frontend still reports
  the same conflict. Query the accepted prefix before destroying the runtime.
  Repeat with a valid grammar to check that a required allocation failure
  reaches the frontend. Report cumulative grants, the minimum successful
  serial byte budget and process peak memory separately.
- To test a pooled storage budget, keep the first entity and its payload live
  while filling the last precharged slot. Check that reuse needs zero new
  allocations. Then force physical growth, reserve the remaining bytes and
  check the exact denial. Verify the first entity, its payload, the child
  count and the budget again after retry.
- For a query that adds temporary annotations, identify every point where
  it publishes them. Exercise failure in the following phase while the source
  world is still live. Count the private kinds and components against their
  pre-query baseline before tearing down the world. If later phases need
  only private data, publish once after the last fallible phase.
  If declaration workers need the same source leases between phases, copy
  the binding values while their stage is live. Identify the document that
  owns each borrowed syntax node. Release the first stage, run the workers,
  then acquire fresh leases before restoring the values. In the failure
  test, hold the source declaration through document disposal and count
  any annotations still attached to it. Hold a canonical type separately
  and check when its last owner releases it. See the
  [checked inspection results](docs/temporal-opcode-research-journal.md#checked-generic-inspection-across-declaration-workers).
- Cancellation/failure must drain workers before releasing worlds, borrows or
  contexts. Update worker admission when new syntax constructs types or invokes
  protocols implicitly; test it inside independent bodies too. Single-owner
  allocation-failure instrumentation uses serial transport; real overlap uses
  the production allocator or explicitly synchronized/per-worker instrumentation.

## Compile-time/runtime and language contracts

- Aim for ordinary Tower code and values usable at either compile time or runtime,
  including types, functions, containers and compiler graphs. Compilation is an
  explicit dependency-driven execution stage, not a separate metaprogramming
  language. Use the ordinary Tower interpreter for known values and `comptime`;
  never add a separate constant folder. Distinguish immutability from known value.
- Identical program, explicit inputs, semantic version and target description
  must give identical defined staged behavior across hosts. Share runtime/staged
  arithmetic, floating point, memory and effect semantics. Track effect capabilities
  and input invalidation; preserve effect order. Host behavior, relaxed numerics
  and fallback policies must be explicit in compilation/cache identity.
  Support only implemented staging capabilities; diagnose limits honestly.
- Foundation text is the sole semantic interchange/storage format. Every public
  operation and grammar declaration must round-trip through the shared formatter
  to compilable Foundation preserving bindings, types, order, effects, lifetimes
  and available provenance. A debug dump or independent binary graph is insufficient.
  `.towerbc` may wrap canonical Foundation plus a private versioned execution
  cache: validate bounds, versions and target/profile, reconstruct/check the graph,
  and verify the cache before running. Platform object/executable output is separate.
- For compound assignment, evaluate the destination once and read its old
  value before the right-hand side runs. Give the read and the store their
  own Foundation nodes bound to the saved address. Check the graph after
  reparsing with a [right-hand side that changes the destination](scaffolding/tests/floating_compound_capture.tower).
- Every file starts from the immutable Bedrock declaration seed and applies
  grammar declarations incrementally after their boundaries. Foundation imports
  Bedrock; Tower imports Foundation; ordinary modules import their language.
  Local overrides change following tokens/declarations without mutating imported
  entities or the seed. Share public Bedrock rules; preserve `=` versus `|=` and
  declaration order. Resolve dependencies before grammar activation and diagnose
  unresolved/incomplete active rules; never use file order as silent conflict priority.
- Keep standard types and constructors in Tower definitions imported by Foundation,
  not an ambient compiler name registry. Resolve reflected type identity through
  ordinary binding, not spelling or entity addresses. Use `var Name: type = ...`
  and parenthesized application such as `vector(i32)`; grow generics from ordinary
  type-producing functions, without a separate angle-bracket template language.
  Preserve nominal identity, target layout and explicit foreign ABI contracts.
  Include the type prelude and `foundation_syntax.tower` in all compiler packages.
  Consolidate built-in definitions and shared operator/conversion/literal policies
  in `types.tower` until its size warrants splitting. Every named primitive and
  type family must own its policy through ordinary Tower definitions and the
  shared protocol; representation constructors alone are not the endpoint.
  Complete this before fixed vectors/vectorization. Current type values, staged
  helpers and remaining constructor/ABI limits are documented in
  [type values](docs/type-values.md) and the journal's detailed continuation plan.
- Keep declaration attributes bound to nominal types, separate from type metadata;
  consumers validate their semantics. Prefer bracket grammar attributes and share
  operation classification, checking and assignment lowering. Preserve exact types,
  left-to-right/lazy effects, wrapping integers, width-masked shifts and explicit
  conversions. Unary minus stays an ordinary operation, including signed-minimum
  literals; keep floating signed zero and strict numeric behavior intact.
- Foundation remains raw and low-level: target-address pointers, explicit layout,
  legal uninitialized storage, no implicit lifetime/bounds checks or ownership
  transfer. Stronghold is the intended safe language/environment above Tower and
  eventual compiler implementation: type/memory safety, definite initialization,
  safe handles instead of exposed raw pointers, checked ownership/access and fast
  ECS/vectorized/threaded work. Keep those policies/provenance expressible on the
  same nodes and in cache identity without imposing them on all Tower programs.
- Preserve portable interpretation without guest JIT/executable-memory allocation,
  editable Tower grammar/compiler sources and cancellable browser workers that
  reject stale results. Keep execution controls uniform across source files,
  including Bedrock/Foundation. Long-term backend integration (LLVM/Binaryen,
  SPIR-V/Vulkan, DXIL and direct WGSL) shares these entities and target contracts.
  CPU shader execution, ocean rendering/buoyancy, SIMD and optional GPU features
  need explicit capability/numeric/context policies and safe baseline variants;
  default sampling/derivatives are not faithful shader-emulation guarantees.

## Writing concise Tower

- Use concrete types, typed handles/views and `function(Result, Parameters...)`
  callbacks. Keep `void*` only at genuinely opaque/untyped ABI boundaries; preserve
  ownership, lifetime and callee-before-argument order. Do not assume captures.
- Prefer ordinary struct copies, named-field construction and `default` for
  complete initialization/reset. They do not clone, dispose or transfer ownership.
  Preserve constructors, partial updates, alias/effect order and resource cleanup.
- Prefer `for` for counted loops, borrowed `foreach` for stable collections, and
  `while` for condition-driven work. Keep borrowed owners alive and structurally
  unchanged. Use lexical `defer` where exit timing/ownership fit; preserve reverse
  cleanup order, early exits and evaluate-once behavior.
- Prefer inferred locals/generic arguments when unambiguous, ordinary nested
  expressions, `!`, compound assignments and lazy `??`/guarded access. Retain
  named intermediates that explain meaning/effects. Scalar guarded results need
  a fallback; do not invent nullable scalars or use `->`.
- Use named `var` constants or nominal enum members for semantic tags, flags,
  limits and protocol values; no magic IDs, `const` keyword or constant-return
  function substitutes. Preserve stable ABI values and actual numeric fixture data.
  Use `i8/u8/i16/u16` for matching storage/ABI widths, wider intermediates as needed,
  and typed `f32/f64` for floats; use `bits` only for representation work.
- Derive sizes, lengths, element counts, loop bounds and related offsets from
  the actual collection, type or input using supported size/length operations;
  do not duplicate them as hardcoded values. Pass an explicit count with raw
  pointers; pointer size does not describe the pointed-to array. Keep literal
  values only where they define the data or contract, using named constants for
  semantic limits and protocol values.
- Project-owned Tower module/file/directory names use underscores. Prefer unquoted
  imports; each leading dot moves up one directory from the importer, with no
  library fallback. Quoted imports are exact, case-sensitive full filenames with
  no inferred extension or builtin alias. Keep lexical module identity separate
  from filesystem/symlink identity. Audit references/manifests when renaming.
- In an editor worker, install a grammar wrapper with the project's current
  files and the wrapper's own import path. Restore the active document path
  after success or failure. Check a cold request, an import edit on the same
  worker, and a missing import followed by repair. Use a sibling with the
  same name in the active document's directory to catch a wrong lookup.

Read the relevant contracts before changing syntax or migrating callers:

| Area | Contracts |
| --- | --- |
| Language, imports, plans | [Tower](docs/tower.md), [Foundation](docs/foundation.md), [modules](docs/modules.md), [language plan](docs/tower-language-plan.md) |
| Values and initialization | [struct values](docs/struct-values-and-bindings.md), [named fields](docs/named-field-initialization.md), [default](docs/default-initialization.md) |
| Calls, iteration, staging | [function values](docs/function-values.md), [borrowed iteration](docs/borrowed-iteration.md), [generic inference](docs/generic-call-inference.md), [computed types](docs/computed-type-arguments.md) |
| Numeric and declaration rules | [narrow integers](docs/narrow-integers.md), [floating point](docs/floating-point.md), [attributes](docs/attributes.md), [parser](docs/parser.md) |

## Validation and performance

- For every code change, profile the affected path before/after with frozen,
  equivalent inputs and checked outputs. Record wall/CPU time, peak memory and
  relevant allocation/retention data; investigate excessive memory or regressions.
  Measure fast single-thread execution as well as useful multi-core scaling, idle
  time, contention and scheduling overhead. Use small and large representative
  compilations, comparing similar C-like workloads/toolchains where meaningful.
  State host, compiler, target, flags, worker count, warm/cold state and samples;
  separate microbenchmarks from end-to-end claims. Documentation-only changes
  record why runtime performance/memory measurements are inapplicable.
- For a frontend comparison, set `TOWER_NATIVE_BUILD` to the absolute path of
  the release build. From `scaffolding/` run
  `/usr/bin/time -v "$TOWER_NATIVE_BUILD/tower-frontend-tests" "$PWD" iteration-cold`
  and repeat with `iteration-installed`. For browser execution, serve the
  built site with `npm run serve --prefix playground` on the measurement
  worker, then run `npm run profile --prefix playground` against it.
  Set `TOWER_PROFILE_URL` when using a different served URL. Keep the same
  isolated executor, fixtures and hardware for both sides of a comparison.
- Validate independently against known-correct/reference behavior where possible.
  Use focused regression, differential, round-trip, malformed-input, stress and
  reproducible fuzz/property cases appropriate to the change; keep test logic in
  Tower. Compare serial/parallel canonical output and deterministic diagnostics;
  cover real overlap, aliases, dependency cycles/failures, stale results,
  cancellation and lifetime cleanup. Passing tests are evidence, not proof of
  race freedom in every execution.
- Compile the smallest changed unit first. Run `tower-lr-work-tests RESOURCE_ROOT`
  with `type-smoke` for type/query changes, `control-smoke` for lexical control,
  or `query-smoke` for scheduler/staging continuations. Use these checks during
  development. Run the complete check on each final candidate tree.
- At final validation of code changes, run applicable supported memory/undefined-
  behavior and race/thread sanitization passes plus targeted concurrency stress.
  Fix findings; report unsupported instrumentation and remaining coverage gaps
  explicitly. Do not claim a serial allocator check sanitizes threaded Tower code.
  Keep sanitizer startup failures and completed test results separately identifiable.
- For a threaded sanitizer run, use the executable's link map to identify
  the allocator and worker transport it actually uses. Check the changed
  function for instrumentation and exercise it through the ordinary entry
  point. Record sanitizer startup failures separately from completed tests.
  The [LR editor check](docs/temporal-opcode-research-journal.md#native-sanitizer-coverage-for-lr-editor-completion)
  shows how the parser budget fixture and the editor use different transports.
- Reuse [Tower test/measurement tools](scaffolding/tests/README.md) and
  [browser checks/profiling](playground/README.md#checks). For ECS design research,
  consult primary [Flecs systems](https://www.flecs.dev/flecs/Systems.html),
  [component storage traits](https://www.flecs.dev/flecs/ComponentTraits.html) and
  [Burst aliasing](https://docs.unity3d.com/Packages/com.unity.burst@1.8/manual/aliasing.html)
  docs; transfer useful principles into Tower, not their implementation language
  or unmeasured performance claims.

## Intgine comparison and port

These requirements apply to the Intgine effort. When the port needs a
compiler or library change, make it in this repository yourself.

- Include the original Intgine standalone stress suites and its own Unity
  Burst compilation in the comparison phase. Use the private reference copy
  already on your machine and pin the same revision for all arms. Build
  detached copies outside the Tower checkout. Keep private source, assets,
  traces and raw logs there.
  Keep the game's Editor and package lock separate from the public DOTS fixtures.
- For the real tick, verify Intgine's native-execution marker, the executed
  tick count and matching managed state. Measure the synchronous tick and the
  scheduled tick through completion separately. Include the original bot-match
  stress, collision capacity and late-input workloads. Record which validation
  ran, which work each timer includes, and the precise failing test or missing
  input. Attribute historical results to the revision that produced them.
- Keep release optimization on for ordinary Tower code. Use measured public
  kernels to isolate a difference seen in a real workload. For ECS changes
  measure the ordinary compiler or parser caller as well as the simulation.
  Compare memory growth, retained bytes and allocations at small and large
  worlds. Clear the live comparison milestone before porting the standalone
  core. Exercise the eventual Tower DLL with Tachyon in an external Unity
  workspace after standalone parity.
- During the comparison, isolate individual original functions and value types
  as reusable Tower modules. Exercise the same module through its typed API,
  the original C# oracle and the native Burst benchmark. Record the functions,
  revision, inputs and targets each result covers. Count a standalone project
  as ported once its integrated Tower replacement passes the original behavior
  checks. Keep the full simulation migration and external bridge in that order.

- Publish the live comparison before beginning the port. Use the authorized
  Unity Editor CLI on a detached fixture, pin the Editor, Burst, Entities and
  resolved package lock, and compile optimized release Tower through its
  ordinary compiler and ECS entry points. C# is appropriate for the Unity
  reference and native interop harness. Tachyon Tactics is a private, read-only
  reference for every participant. Keep its source, assets and recordings
  private. With no read grant, use public examples for the comparison.
- Pin Unity-Technologies/EntityComponentSystemSamples and trace workload choices
  to BoidSystem, HelloCube, Physics springs/joints and Entities.Graphics. Record
  origins and licenses. Write independent paired C# and Tower kernels for
  integer physics, springs, broadphase, binary encode/decode, transforms,
  culling, integer/fixed-point scalar and vector math, ECS queries, component
  add/remove/enable, prefab cloning and hierarchy. Use fixed seeds, known
  outputs, realistic sizes, vector tails and adversarial inputs. Match bounds,
  dependency, allocation lifetime, alias and disjoint-write contracts. Label
  deliberately unsafe modes separately.
- Verify checksums before timing. Pair scalar/SIMD and serial/threaded runs on
  one isolated executor. Publish hardware, target triples, flags, warmup,
  repeated samples, distribution, wall and CPU time, actual worker overlap,
  allocations and peak/retained memory. For each timed job, capture both
  Burst's and Tower's pre-optimization and optimized LLVM IR, vectorization
  diagnostics and assembly for x86, x64, ARMv7 and ARM64 where available.
  Record the entry, ABI, CPU features, safety options and artifact hashes.
  Identify the targets that actually ran and retain diagnostics for unavailable
  combinations.
  Journal regressions, the first passing pair, exact invocations and outputs.
  Schedule new CI on Jenkins.
- After the comparison, audit the pinned read-only C# implementation. Port
  generic simulation, deterministic math and independently importable 2D physics
  into pure Tower. Put game-specific state and components in a gameplay library.
  Use compile-time schema registration, archetypes, dense/sparse storage, stable
  generations, enable bits and explicit initialization/ownership. Clone prefab
  subtrees with remapped references, transforms and parent/child links. Measure
  dynamic growth against the 1 MiB world limit. Keep storage applicable to
  compiler entities and future Stronghold lifetime checks. Preserve deterministic
  contact order with disjoint parallel work where measured.
- Match widths, signs, scale, rounding, overflow, division and vector lanes.
  Qualify x86/ARM SIMD and WGSL/SPIR-V primitives. Evaluate numeric spellings
  and any need for fixed128 with compatibility and performance evidence before
  renaming types. Keep physics and gameplay integer-deterministic. Exercise the
  stable native library ABI through Unity DLL import. Compare every tick of
  generated and privately recorded inputs for state, events, hierarchy and
  physics across thread counts. Report measured time and memory improvements.
- In the default Temporal build, treat authoritative corrections and predicted
  input edits as temporal edits through instrumented opcodes. Disallow state
  checkpoints and chronological suffix replay in this build. Keep conventional
  full-copy rewind in the separate, opt-in `IntgineCopyRewind` build. Never
  switch modes on a correction. In Temporal, follow consumed value, control,
  allocation-version, address
  and ordered-effect dependencies through convergence. Keep producer identity
  across equal-value stores and independent work across corrections. Test
  no-ops, insert/delete/undo and repeated corrections against fresh execution.
  Report dispatched and reused occurrences, changed bytes, latency, optimized
  LLVM recording overhead, retained history and peak memory. Qualify only the
  behavior and entry points the evidence exercises.
- The standalone C# host and pure Tower simulation are the current focus.
  Keep fixed math, stress fixtures, prediction inputs, temporal corrections
  and native library tests runnable without Unity packages or an Editor.
  Preserve Unity measurements as reference evidence. Use a pinned Intgine
  stress or rewind test for performance parity claims when read access is
  available. Identify any independently authored workload and numeric profile.
- For the entity-iteration follow-up, keep the accepted serial fixture and
  package lock as the baseline. Keep the native Tower ECS executable and its
  checks independent of Unity. On the isolated Windows executor, compare
  1/2/4-worker configurations at 0, 1, 17, 1,025 and 65,537 entities over 32
  updates. Use two fresh process pairs, warmup, at least 11 alternating pairs
  per case, stable-ID validation, and the same explicit CPU affinity policy.
  Separate setup and query construction from traversal and scheduling. Observe
  actual per-worker callback intervals in separate untimed updates. Keep the
  view alive until disjoint writers drain. Verify the x64 hot loops against
  source and artifact hashes before interpreting the timing gap. Record
  unequal safety contracts and any transport or measurement limitation.
