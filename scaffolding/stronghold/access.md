# Scoped access in Stronghold

The first unit of checking is a row operation. A trusted coordinator
supplies one live initialized word per column. Each word belongs to one
owner for the whole batch. The row body and every helper it calls are
untrusted. The compiler checks their expanded Foundation before any job
can use them. A raw Tower caller lies outside this boundary. Importing
the module leaves ordinary Tower files unrestricted.

## From an operation to a job

In [row_operations.tower](../examples/row_operations.tower),
`system step_position(position: write u32, velocity: read u32)`
resolves the helper it calls. [The effect analysis](effects.tower)
maps each checked local binding to an initialized word or its loan
of origin. The analysis caches summaries by resolved function within
one traversal. A write permission in a declaration is an upper bound.
Two read arguments to a helper may denote the same word.

`batch integrate = step_position(Write, Read);` generates a
counted loop. [The batch check](batch.tower) matches the index, guard,
break, both column addresses, actual callee, increment and returned
permissions. Here the mask must match inferred writes exactly. An
unused column still requires a valid read. The two bit positions
encode exclusive access to the first and second column respectively.
Cornerstone checks the linear step from `i < count <= max` to
`i + 1 <= max`. The loop starts at zero and visits successive indices
with no wrap. The body itself has no indexing operation available.

In a trusted coordinator, [admit](admission.tower) checks an imported
batch again by following the resolved function reference. For example,
the following statements can run after opening a world and a pool.

```tower
admit update = integrate;
var plan: RowPlan = {
    first:row_interval(table, 0, 0),
    second:row_interval(table, 1, 0),
    count:13
};
if !row_parallel(&world, plan, update, &pool, 4) { return false; }
```

[The coordinator](dispatch.tower) calls that same function with count
zero to obtain the permissions without accessing memory. Each interval
must lie inside the initialized prefix. If both refer to one column,
the complete pair must satisfy the scheduler's overlap rule before
partitioning. Even independently valid shards could overlap each other
across a split. For `n = p*q + r`, the first `r` jobs receive `q+1`
rows, the rest receive `q`. Endpoints telescope from zero to `n`.
One to four jobs are supported. Use `row_schedule` to declare a
dependency before sealing a job. Dispatch needs a live work ticket.
The coordinator releases tickets only after the worker pool drains.

## Rules for this fragment

* A read permits copying a value. A write also permits replacing that
  value. Multiple reads may overlap. A write needs exclusive access.
  Aliases created by a local copy keep the original loan. A helper
  call borrows for the duration of the call. Its arguments are checked
  together using the effects of the resolved callee. A loan expires
  on return. No interior pointer can be returned, stored in a component,
  converted to a number, captured by another job or used as an owner.
* The compiler infers a read or write requirement for each parameter
  from loads, stores and direct calls. The coordinator requests those
  permissions for the actual component and row range. A range is half
  open. A worker may visit only its own interval. Tasks also need all
  their dependencies to be ready. Ranges alone cannot order dependent
  work. A bounded checked split satisfies disjointness by construction.
* A handle contains a world, a slot and a generation. An optional
  acquisition validates all three, component presence and disjointness
  before giving a row to the operation. Failure has no row effects.
  A copied handle carries no permission. Reuse of a slot needs a new
  generation. Retire an exhausted identity instead of wrapping it.
* Membership changes, relocation, nested allocation growth, destruction
  and arena release require structural authority. A structural request
  conflicts with all active users of the affected owner, even readers
  of a different column. An operation can enqueue a separate structural
  job after joining its users. This coordinator uses a conservative
  world-wide structural phase. Moving an owner, appending even within
  capacity and releasing its arena fail while any job is pending or
  running. An enclosing owner covers every nested column allocation.
* An owned buffer starts private with an initialized prefix of length
  zero. Append extends it by one only after construction. Only initialized
  words may be read. A failed construction releases the initialized
  prefix and the allocation. A move transfers the only release authority,
  empties the source and requires no outstanding loans on either side.
  A split checks its boundary once and produces two nonoverlapping
  child intervals. Join every child before moving, growing or releasing
  the owner. Views cannot escape the join.
* Raw storage, identity issuance, dispatch, worker joins and cleanup
  belong to the trusted coordinator. A job never receives those APIs.
  Only exact checked graph operations are allowed. A function name,
  grammar annotation or Boolean returned by the job grants no trust.
  Use ordinary wrapping word arithmetic. Arbitrary casts, globals,
  FFI, indirect calls, allocation, recursion and unchecked indexing
  are outside this first row language and must fail closed.

## Trust and failure

[RowWorld](regions.tower) is a small table store. A slot owns one
buffer or two independently allocated columns. The caller supplies
a fresh nonzero world identity for every lifetime. The arena owns
the slots, and each slot owns the initialized prefix of each vector.
One coordinator exclusively owns those descriptors, with unique
storage for each queued job. It must use admitted functions, keep
the pool's executor fixed and discard raw views before a move or
release. Supplying an arbitrary function pointer to the raw
scheduler, copying an owner by hand or reusing a world identity
violates the contract. The checked row cannot do any of these.

Invalid handles, missing columns, empty or overflowing ranges and
overlapping writes fail before dispatch. A pool failure can follow
partial execution. After the pool drains the caller must discard a
failed world with `row_dispose`. Never retry an in-place partial batch.
The example uses one word type, straight-line helpers of at most
two arguments, a call-depth limit of 32 and visible bodies. There is
no permission inference across an opaque binary boundary.

On Linux x64, build `tower-row-pool`, `tower-row-checked` and
`tower-row-raw` in a native work-test or parser-only build. Run
`ctest --test-dir BUILD -R '^tower-row-pool$' --output-on-failure`
and run both benchmark executables on the same four CPUs. Each row
reports operation, lanes, length, rounds, elapsed nanoseconds and
process CPU nanoseconds. They share the same layout, admission, pool
and joins. The [raw kernels](../benchmarks/row_raw.tower) supply their
own effects. Both programs check every final word.
