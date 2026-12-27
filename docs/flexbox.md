# flexbox

This is a partial, standalone Tower implementation of flex layout under
the [MIT license](../scaffolding/library/flexbox/LICENSE). The reference
is [Yoga at d2023f775376c1e8bf7895983a0f2d34052d22c1](https://github.com/react/yoga/tree/d2023f775376c1e8bf7895983a0f2d34052d22c1).
The [style overview](https://www.yogalayout.dev/docs/styling/),
[flex factors](https://www.yogalayout.dev/docs/styling/flex-basis-grow-shrink)
and [incremental layout guide](https://www.yogalayout.dev/docs/advanced/incremental-layout)
describe the intended usage. Resolve differences against the pinned C++.
Only the hosted comparison programs link a separate reference archive.

## Using the library

See [the executable example](../scaffolding/tests/flexbox/layout_smoke.tower)
for the imports relative to a test directory. Give `flex_tree` a caller-owned
array of `FlexNode` and its capacity. Keep this storage live and stationary
until the last use of the tree. Use `flex_add` with parent 0 for a root,
then add children by ID. IDs start at one. A tree is a non-owning view.
Separate trees need separate writable storage.

Call `flex_edit` for each edit session. This dirties the ancestor chain.
Finish edits before calling `flex_layout` and reacquire the style pointer
for the next edit. The edge, order, dimension, flex, grow, shrink and aspect
ratio setters compare the old and new values before invalidating layout.
Use `flex_set_flex` for Yoga's numeric shorthand. With default settings,
a positive value supplies growth and a zero basis, while a negative value
supplies shrinkage. Explicit factors take precedence. Use `flex_set_grow`
and `flex_set_shrink` to distinguish an explicit zero from an absent
factor, and `FlexUndefined` to clear it. Read authored values with
`flex_dimension`, `flex_get` and `flex_aspect_ratio`.
Use `flex_set_edge` with a property, side and length to change one
slot. A numeric length containing `FlexUndefined` clears that slot.
Clearing a logical edge can expose a different physical declaration.

Use `flexbox.values` to retain authored lengths and optional numbers
between layout sessions. Each `FlexPacked` occupies two bytes. Start
both the handle and its `FlexValues` store at `default`. Call
`flex_pack_length` or `flex_pack_number` and check the boolean result.
Read with the corresponding `flex_unpack_length` or `flex_unpack_number`,
then apply normal setters. A clear, a keyword or a small integer can
reuse existing storage. An empty handle reads as an unset length or
an undefined number. Large and fractional values retain binary32 bits.
Only numbers can store infinities. Nonfinite lengths clear the handle.
A fit-content keyword survives the round trip. More comparisons are
needed for its layout behavior.

The store holds four local words. For more, set `extra` to a private
array of `u32` and `capacity` to its word count before writing. Keep
the array alive and stationary. Each store addresses at most 4,095
words including its local four. Failed reservations preserve the
previous value. A mutable packed handle belongs to one field and its
store. Copying the handle alone can alias a word. For independent
edits, copy the handles and call `flex_copy_values` into a separate
store with disjoint overflow storage. The active layout tree still
uses regular `FlexStyle` records.

Import `flexbox.style` for `flex_same_style` and
`flex_copy_style(tree, id, source, storage)`. An equivalent style keeps
the destination clean. For a source without a grid, pass null for storage.
Otherwise provide a private `FlexStyleStorage` with separate buffers
for all explicit and automatic tracks combined and for all area records.
The buffers must be disjoint from the source and live with the destination.
The strings naming areas remain borrowed and immutable. Insufficient
space returns false without changing the node. `flex_take_style` transfers
a detached style and resets its source to the non-web defaults.

Pass `FlexUndefined` for unconstrained dimensions. Coordinates are relative to
the parent. Read `layout.size` for published dimensions, `layout.raw` for
unrounded dimensions and `layout.position` for the four edges. Callers can
clear `new_layout` after consuming a result. Measured leaves take a context
and two constraints. Assigning a measure callback does not dirty a
clean node. Use `flex_mark_dirty` to request another measurement.
It returns false for a node without a measure callback. Use `flex_dirty`
for general invalidation. When a clean node becomes dirty, its optional
`dirtied` callback receives the node's context and ID before propagation
to its parent. The callbacks share one context per node. Keep the tree
stable during measurement. The callback can read `tree.measuring` to
identify the leaf. Node storage includes line scratch, a layout record
and space for eight measurements. Cache lookup uses outer constraints.
Callbacks receive content dimensions. The cached result includes padding
and border. Recursion uses the host stack.

For baseline alignment, import `flexbox.baseline` and use `flex_reference`
to select a child. The baseline callback reads the same context as the
measure callback. Layout may query it repeatedly for a single node. Keep
the result stable for the same input dimensions during a layout pass.

`flex_set_measure` turns on `node.text` when installing a callback and
clears it on removal. Set this flag directly before layout to select
text rounding on a box with an explicit size. Text positions round down.
A fractional extent covers both pixel boundaries. A whole number of
pixels retains its length. Dirty the node after changing the flag if
its layout could be cached.

Matching lower and upper limits of the same unit establish a preferred
dimension. A percentage and a point limit may agree at just one owner
size. The callback still participates in measuring that case. Even an
exact offer respects the upper bound before the final box is clamped
to its minimum. With `FlexStretchBasis`, a content-sized box can
distribute a finite main-axis offer to its growing children. Measuring
the basis and fitting the cross axis use distinct cache entries.

Clear `FlexLegacyMinimum` in the errata mask to enable the automatic
main-axis minimum. The default mask keeps this feature off. Install a
separate intrinsic callback on a measured leaf with `flex_set_min_measure`
or let the ordinary callback answer both kinds of query. Mark changed
content dirty. A width probe uses a zero upper limit. A height probe
can use the containing width. Use `flex_set_min_content(tree, id, row,
value)` for a known minimum on a leaf or container. Select width with
`row = true`, height with `false`. Zero is a value. Pass `FlexUndefined`
to resume measurement. The library memoizes each dimension separately.

Import `flexbox.config` for per-node options. Create a value with
`flex_config()`, choose `web_defaults` before creating any nodes, then
pass its address to `flex_add_configured`. Keep that value alive and
stationary through the last use, including a reset or a worker join.
Multiple nodes may share one config. A child created with `flex_add`
uses tree settings even if its parent has an explicit config. Web
defaults select row flow, stretched content and a shrink factor of one.

Use `flex_set_config` to switch a node. It rejects a null pointer or
a change of web defaults. Equal layout settings preserve both caches
across the switch. Changing settings through `flex_config_scale`,
`flex_config_errata`, `flex_config_web_basis`, `flex_config_fit_content`
or `flex_config_grid_lanes` updates a revision checked during layout. A shared
configuration change in place does not dirty clean ancestors. Call
`flex_dirty` on affected nodes if their parents could reuse a cached
layout. Do not modify a config during layout. The compiler does not
check the lifetime of a config pointer stored in a node.

Use `flex_config_fit_content` to opt into reuse of height-independent
measurements under a scrolling column. Along a chain of stretched
columns an empty subtree can use the same measurement after a change
in available height. If any item can depend on that height, keep the
ordinary offer. The flag also clears stale overflow when a node loses
its last child. The default is off.

Use `flex_config_web_basis` on both the row and the item when a
flexible item with a point basis should contribute its content width
to an intrinsically sized row. The final layout distributes space
using the actual basis. A finite stretch offer, incompatible width
bounds or a transparent child can change the sizing rule.

Import `flexbox.children` to change a single-owner tree. Create a
detached subtree with parent 0 and attach its root at a zero-based
index with `flex_insert_child`. Use `flex_remove_child` for one child
or `flex_remove_children` for all. Direct removals invalidate detached
layouts and silently dirty those children. Use `flex_set_children`
with a separate array of IDs and a count to replace or reorder a list.
Retained nodes keep their layout. Excluded nodes lose their layout
and keep their dirty flag. Changing a list dirties its owner. Even an
identical nonempty replacement does this. A rejected insertion or
replacement returns false without changing the tree. As with layout,
use valid IDs from the same arena.

`flex_reset` accepts a detached leaf, clears its style and callbacks
and restores the initial flags. To share subtrees, supply a stationary
array of `FlexLink` to `flex_share_storage` before cloning. Allocate
one link per child of each simultaneously shared or mixed list. Reserve
node slots for copies too. `flex_clone` returns a detached shallow
copy with its own list. Use `flex_child_at`, `flex_child_count` or
`flex_front` and `flex_next` for traversal. A shared child's parent
still identifies its original owner.

Keep shared nodes immutable. To edit one branch, clone the nodes on
the path and use `flex_swap_child` to replace each shared child with
its equivalent detached copy before editing. Use `flex_insert_shared`
to add a subtree already owned elsewhere. During layout the library
copies shared children on demand. The owner's optional `config.clone`
receives its context, source ID, owner ID and index. Return a detached
copy or zero for the library copy. Links are recycled once a list is
fully owned. `flex_release(tree, id, recursive)` detaches a node and
retires its ID. Recursive release follows owned children only. Release
copies before their sources and keep all shared IDs live while referenced.
Slots remain reserved until the caller resets the arena.
The compiler does not prove that a link, node array or callback context
outlives its last use. This includes a shared subtree on another branch.

The default computes the flexible size with a separately rounded
multiply and add. For a reference built with contraction at this step,
set `tree.fused_sizes = true`. This rounds the product plus the starting
size once. A change invalidates cached layouts. Choose by compiler
settings, since even two builds on the same CPU can disagree. This
option covers flex distribution only. It does not change other arithmetic.

For grid layout set `style.display_grid` and optionally point `style.grid`
at a `FlexGrid`. Its two axes hold explicit and implicit tracks and the
item's start and end lines. Positive lines start at 1. Negative lines
count from the trailing edge. The `flex_grid_line` constructor in
`flexbox.grid` bounds signed input to ±10,000 before arithmetic.
Set its second argument to true for a span. Layout applies the same
limit to raw line declarations. Keep the declarations, track arrays and
tree alive while attached. Shared styles are read-only during layout.
After changing a shared declaration, dirty every node that uses it.
Use `flex_replace_tracks` from `flexbox.grid` to replace an explicit
or automatic list in one operation. Supply private `FlexGrid` storage for
the edited node. A shared grid can be the source if the destination is
distinct. Rejecting a nested minmax or flexible minimum leaves the node
unchanged.
For named rectangles, fill the parent's `grid.areas` with one-based
lines, exclusive ends and the template dimensions. Set the child's
`grid.area` to a zero-terminated name. Keep names alive with the tracks.
Set `tree.grid_lanes` and `style.display_lanes` together to enable
shortest-lane placement. See [the library tests](../scaffolding/library/flexbox_test.tower)
for both modes, dense packing, repetition, spans, absolute overlays and RTL.

Grid uses a local array for up to 16 total tracks and one temporary
allocation per larger grid pass. The current implementation caps each
axis at 1,048,576 tracks and auto-repetition at 10,000 groups. The
comparison reader accepts at most 256 nodes per tree and 32 authored
tracks per node. The library and fixture reader both have gaps below.

The optional `flexbox.batch` module uses Tower's worker pool. Call
`flex_open_workers`, supply disjoint requests and pointer scratch to
`flex_batch`, then release the pool with `work_pool_close` after the last
batch. The caller participates in dispatch. Keep every tree, request,
callback context and scratch buffer alive through the join. Never share
mutable state across requests. A failed batch may have produced partial
results. Discard those results.

## Coverage ledger

The commands below generate the by-name inventory outside Tower. The
columns are source family, reference disposition, file, suite, case and
Tower coverage. Case names include expanded native parameters and the
four JavaScript matrix rows. A shared name in another binding has its
own row. There are 4,046 test registrations plus 22 benchmarks and one
fuzz entry. Counts refer to the pinned source, including skips.

| Suite | Cases | Reference on Linux x64 | Tower evidence |
| --- | ---: | --- | --- |
| C++ handwritten | 502 | 502 passed | 471 mapped to companion tests, 31 open |
| C++ generated top-level HTML | 723 | 723 passed | 723 matched |
| C++ generated without HTML | 1 | 1 passed | 1 companion |
| C++ generated grid | 460 | 459 passed, 1 skipped | 459 matched, 1 matching skip |
| AssertFatal and JNI outside tests/CMakeLists.txt | 10 | 5 + 5 passed separately | 10 open |
| Generated Java | 1,095 | 1,094 passed, 1 ignored | 1,094 matched, 1 matching skip |
| Kotlin | 120 | 120 passed | 114 companions, 6 open |
| Generated JavaScript | 1,095 | 1,094 passed, 1 skipped | 1,094 matched, 1 matching skip |
| Handwritten JavaScript | 37 | 37 passed | 36 companions, 1 open |
| Fixture generator | 3 | 3 passed | 3 companions |

The [full inventory](flexbox-bindings.md) has 3,370 enabled generated
matches, 625 companions, 3 preserved skips and 48 open registrations.
That covers 3,995 registrations. It does not establish behavioral parity.
Repeated inputs in different suites count once per registration. The
Linux binding results use OpenJDK 17 with JNI and Node 22 with WebAssembly.
Jest also runs four benchmark entries. They stay outside the 4,046 tests.

The native XML has zero disabled tests. `grid_percent_items_nested_moderate`
is skipped in C++, Java and JavaScript. The JNI checks use OpenJDK headers
on Linux. Android and Windows need separate validation of logging, default
config and exception behavior. Check death tests with exceptions enabled
and disabled. Compile-time checks outside registration cover LP64 non-ASan
CachedMeasurement (28 bytes), LayoutResults (396) and Node (688, without
debug vectors), LP64 or Win64 Style (at most 160), pointer-sized
GridStyleStorage and the non-Windows default config address. Tower storage
has a different representation. These checks remain open for equivalent
size and identity contracts.

Each HTML input supplies a tree, styles and configuration.
For enabled cases the Tower reader checks recorded left, top, width and height in both
directions against the generated expectations and compares every node
with the live C++ library. The result includes raw dimensions, all four
positions, published dimensions, six margin, padding and border getters,
direction, overflow, dirty and new-layout flags, text type, presence of a
measure and baseline callbacks, reference baseline, order, owner and
ordered children. Two NaNs compare
equal. Other numbers must match exactly. The first mismatch identifies
the case, pass, one-based node and field. Numeric results are printed as
binary32 bits. `UNSUPPORTED` and
`DIFF` both fail the command. `companion` identifies an independent test
in the owner suite. `open` has no credited equivalent.

- [x] Run all 33 top-level files. 723 matches across 6,174 node visits.
  The generated `YogaTest.test1` in `YGDisplayContentsTest.cpp` has no
  HTML input at this revision. A direct Tower test checks its rectangles
  for both directions, including the zero-sized wrapper.
- [x] Compare seeds 1 through 65,536 across initial layout, reuse, a child
  width edit, RTL and scale change. 2,947,005 node visits, zero differences.
  Includes reverse flow, wrapping, gaps, order, nested percentages,
  hidden and absolute children. Also 43,218 pixel samples including NaNs,
  infinities and large magnitudes. Reductions of seeds 4, 298 and the
  cache boundary from seed 8570 live in `flexbox_test.tower`.
- [x] Compare 64 measured trees over six passes each. 768 visits and 236
  reference calls matched including modes, available space and counts.
  The callback bridge uses the Linux x64 SysV return convention.
- [x] Cover all eight native measurement cache histories in
  `measure.tower`. Compare another 29 visits and nine C++ calls,
  including exact, bounded and unbounded constraints, a fractional
  inset, a change in alignment and percentage padding on resize.
- [x] Cover the 27 ordinary cases in `YGMeasureTest.cpp` and all 14
  cases in `YGRelayoutTest.cpp` in
  [sizing_test.tower](../scaffolding/library/flexbox/sizing_test.tower).
  Include changes in the containing block, a standalone child layout,
  transitions between definite and indefinite heights and cached flags
  through static ancestors. The two measurement death tests remain open.
- [x] Cover the five rounding cases with custom measurement, three
  additional rounding function cases and two more scale change cases.
  Check raw sizes, repeated layout, node-local scales, configuration
  replacement and the stretch-basis policy.
- [x] Compare eight passes in each of 1,179,648
  [reflow histories](../scaffolding/tests/flexbox/reflow.tower) per x64
  mode. Vary the units on conflicting limits, growth in nested boxes,
  percentage heights and absolute text in static ancestors. Each mode
  matched C++ on 33,028,440 node visits and 774,144 calls. The library
  tests include reductions of seeds 1, 12, 18 and 47. A two-node
  case from minimum history 1,022,115 checks how fractional padding
  and borders are grouped when applying a content-box maximum.
- [x] Cover all nine direct cache cases in `flexbox/sizing_test.tower`.
  Compare 1,296,000 additional decisions against the public C++ cache
  query in `cache_cases.tower`. Vary width mode, limits, signed margins,
  scale and measured width while holding height exact. Include NaNs,
  infinities and finite extremes.
- [x] Compare scalar and three-worker layouts on 1,024 trees per run.
  Switch fused sizing, move and dirty measured leaves and change baseline
  participation. Each run checks 132,538 node visits, 4,692 measurements
  and 6,144 baseline calls. Compare geometry, flags, order, links and
  callback traces. Five runs confirmed work outside the caller thread.
- [x] Check 23 native cases for single-owner changes, dirty propagation,
  callbacks and reset. Check 10 JavaScript cases for notifications and
  new layouts, plus JVM construction and reset. The reset test separately
  checks native undefined sizes and the JVM fallback to zero.
- [x] Compare 1,179,648 ten-node histories per rounding mode over
  the three ranges below. Each mode checked 37,204,076 edits,
  54,004,240 dirty notifications and 666,952,760 node visits without
  differences. Check all nodes immediately after each operation and
  after layout, including detached nodes. During notifications also
  compare the owner, first child, order and flags. Regressions for
  seeds 1 and 3 pin the order read by a listener and the overflow flag
  when the last child leaves. The latter adds eight live visits per run.
- [x] Cover all 42 cases in `YGAspectRatioTest.cpp` and the three
  configuration tests for revision changes, layout inputs and errata
  flags. The library tests include child-specific settings, explicit
  and intrinsic dimensions, margins, insets, stretch and measurement.
  Negative scale rejection returns false. The C++ exception case
  remains open.
- [x] Exercise shared and per-child configs in [aspect.tower](../scaffolding/tests/flexbox/aspect.tower).
  Check all nodes before and after eight layouts, including a change
  to a different revision with equivalent settings, an RTL edit and
  changes to shared settings. Include both box-sizing modes, stretch,
  limits, reverse axes, grow and shrink. In each rounding mode the x64
  runs matched 1,179,648 histories with 66,060,304 visits. Under Arm64
  QEMU the three 65,536-seed ranges starting at 1, 2,147,450,880 and
  4,294,901,760 matched 11,010,064 visits per mode. Each invocation
  first checks 21 more visits for margin transfer, cross limits, zero
  basis, shrink weights, frame reservation and cached alignment.
- [x] Cover all 43 automatic-minimum registrations in
  [minimum_test.tower](../scaffolding/library/flexbox/minimum_test.tower).
  Include static sizes, dedicated and fallback probes, frame changes,
  width-dependent reuse, dirty propagation, directions and shallow copies.
  Explicit validity replaces a reserved generation number. The counter
  wrap regression exercises the config revision.
- [x] Exercise all 5 first-child minimum-width cases and distinguish
  their running-total policy from the identically named automatic-minimum
  policy test. Cover the 7 all-frozen cases, 4 fractional-factor cases
  and the zero-basis border regression in
  [distribution_test.tower](../scaffolding/library/flexbox/distribution_test.tower).
  The hosted minimum program first compares 48 rows under three
  successive masks, including separate starting sizes and total
  weights for clamped bases. These 288 visits are counted separately.
- [x] Cover the 5 persistence and 9 persistent-cloning cases plus
  2 config callbacks, 3 shared ownership cases, 3 absolute descendant
  cases and a web-basis change during cloning in
  [children_test.tower](../scaffolding/library/flexbox/children_test.tower).
- [x] Compare nested automatic minima and two live branches in
  [minimum.tower](../scaffolding/tests/flexbox/minimum.tower) on Linux x64.
  Each of 1,179,648 seeds per mode has eight passes. Check both trees
  before and after layout, including identities, owners, published and
  raw boxes, callback order, target, mode and exact arguments. Vary the
  container width, edit measured content, set and remove a static
  minimum, clone and resize. Without contraction the run checked
  123,149,595 visits and 3,508,487 calls. With contraction it checked
  123,149,905 visits and 3,509,948 calls. Each mode matched its own C++
  build. Rounding affects cache hits and the number of cloned nodes.
  Rebuilding with `--numeric-semantics deterministic` produced identical
  logs for each of the 36 batches.
- [x] Reproduce raw width, overflow and published width differences on
  a single shrinking child. Check both rounding modes and switching on
  a clean tree. Verify 16,909,017 results against the host's `fmaf` in
  each of Tower's native and deterministic modes. Comparisons use exact
  bits including signed zero, with two NaNs accepted as equal.
- [x] Run both Clang 19 x64 builds below over 1,179,648 seeds per
  generator, including the first 65,536. All 2,359,296 trees matched
  in each mode. Each run checked 53,090,705 flex node visits and
  56,018,040 grid node visits. Both builds matched the 1,182 enabled
  fixtures, the measurement histories and the direct cache sweep.
- [x] Cross-compile with Clang 19 for Linux Arm64 with default contraction
  and with `-ffp-contract=off`. Under QEMU 7.2.22 the original C++ suite
  passed 1,685 tests with one skip in each mode. At `dd34d696` the
  Tower modes matched all enabled fixtures, 1,179,648 trees each for
  flex, grid and child edits, pixel samples and direct cache queries.
  On x64, both C++ exception modes passed the 29 measurement tests.
  The measurement trace bridge remains specific to x64. Native Arm64
  hardware is untested.
- [x] Run all 206 grid files. Across all 239 files combined there were
  1,182 matches, 1 skip and 10,878 visits, including the extra six
  comparisons against live C++ on the skipped input.
  All 28 grid-lanes cases and 7 template-area cases matched.
  For complete diagnostics rerun a file with `FLEXBOX_TRACE=all` or set
  the variable to one fixture name. Use the standard log for inventory.
- [x] Cross-check the disabled HTML attribute against the C++ skip
  and the XML result by name. Preserve `SKIP` even when the extra
  live comparison succeeds. A difference in that comparison fails
  the run. The unreachable browser assertions earn no coverage.
- [x] Validate the exact node path on every enabled HTML assertion.
  Rebuild each generated Java and JavaScript case from its own inputs
  in Tower. Each suite matched 40,024 enabled assertions in both
  directions combined and 10,012 live node visits including six
  supplemental visits on the skipped case. Compare both directions on
  the same tree, including Java's explicit change to root style.
- [x] Match file, name and disposition to JUnit and Jest reports for
  every generated and handwritten binding registration. Verify both
  rounding modes against Clang 19 on x64 and under Arm64 emulation.
- [x] Cover the 26 native alignment cases and the baseline context
  test. Check reference selection on the first line, hidden and absolute
  children, margins, padding and clean measured rows. The independent
  `baselines.tower` generator compares callback order, dimensions,
  counts and layout through edits and cache hits.
- [x] Check all 87 Kotlin style property registrations and the six
  native default-value cases. Compare the 16 layouts in each
  `properties.tower` history against the C++ API, including all authored
  edge slots, dirty state, size limits, direction and changes to the
  numeric shorthand and its overrides. The hosted length queries rely
  on the little-endian Linux x64 and Arm64 aggregate return convention.
- [x] Check 14 optional-number cases, ordinal iteration, six edge
  cases and the negative gap layout. Cover five grid value cases and
  five node style copies. Exercise equality, a rejected copy, transfer
  and independent edits of track storage. The 18 passes in
  [edge_cases.tower](../scaffolding/tests/flexbox/edge_cases.tower)
  compare clearing, overwriting and copying overlapping edge declarations
  in both directions, including negative space and automatic margins.
  Each x64 arithmetic mode matched 1,179,648 histories and 123,863,040
  node visits. Emulated Arm64 matched 196,608 histories per mode.
- [x] Check five flattened child lists, two removal and reuse cases,
  four dirty propagation cases and all three contents publication cases.
  Include the empty in-flow spacing case and 100 wrapping samples.
  [publication.tower](../scaffolding/tests/flexbox/publication.tower)
  compares every node through ten passes with cached static ancestors,
  transparent groups, a direction change and visibility changes.
  Each x64 mode matched 1,179,648 histories and 156,906,389 node visits.
  Emulated Arm64 matched 196,608 histories per mode.
- [x] Check six percentage height cases, two percentage bounds cases
  and the content-sized width and row sizing policy round trips.
  [percentages.tower](../scaffolding/tests/flexbox/percentages.tower)
  changes three policy bits individually, then checks cache reuse,
  direction and restoration. Include percentage minima and maxima,
  finite height limits and pixel scales. In each x64 mode all 1,179,648
  histories matched on 108,527,616 visits.
- [x] Check the other 14 flex basis cases including a clone made by a
  measurement callback before a fractional item's basis is refreshed.
  [row_basis.tower](../scaffolding/tests/flexbox/row_basis.tower)
  checks the difference between contribution and final basis, overflow
  and publication through eight layouts. The x64 runs each matched
  1,179,648 histories and 106,168,320 visits.
- [x] Check 12 parameterized fit-content cases and the cache invalidation
  case. In [scroll_fit.tower](../scaffolding/tests/flexbox/scroll_fit.tower)
  remove and reattach a child, reverse direction, resize the column
  and switch measurement policy. The x64 runs each matched 1,179,648
  histories and 162,791,424 visits. For these three new generators,
  emulated Arm64 matched 196,608 histories per generator and mode.
- [x] Exercise all 17 native style pool cases and 11 of the 12 small
  buffer cases with [value tests](../scaffolding/library/flexbox/values_test.tower).
  Check reservation and membership with both Stronghold interpreters.
  [packed_values.tower](../scaffolding/tests/flexbox/packed_values.tower)
  varies nine margins, width and flex, including signed zero, subnormals,
  NaNs, infinities and keywords. Each x64 mode matched 1,179,648 histories,
  42,467,328 write steps and 89,653,248 visits. Emulated Arm64 matched
  196,608 histories per mode. Inputs are finite for the final layout.
- [ ] Provide catchable errors for a copied buffer queried with a later
  handle and for two invalid operations on measured nodes. The Linux
  [process checks](../scaffolding/tests/flexbox/rejections.tower) verify
  nonzero exit and the diagnostic. In C++ the two measurement cases also
  passed in a separate build with exceptions disabled.
- [x] Cover all 11 native overflow registrations and four JavaScript
  counterparts. Exercise nested items, grid limits and 88 combinations
  of width and track count plus a grid too narrow for its minima.
- [x] Run the four legacy and fourteen grid benchmarks by name in
  Yoga's CMake benchmark targets. Replay all six recorded inputs with
  ten repetitions and `--relayout --no-measure-delay`. Relayout needed
  the driver's 10 by 10 fallback in chat-mac, profile-ios and
  rendering-sample-mac. These are reference-only results.
- [x] Check the fixture generator's three tests and 41 declarations
  against the original input and Node TAP report.
- [ ] Reproduce four Kotlin exception and two logger tests. Tower
  rejects nested minmax without changing the grid. Matching the JavaScript
  exception itself remains open.
- [x] Cover 56 cases in `tests/grid` by name. The line,
  track and placement matrices in `flexbox/grid_test.tower` check
  origins, extreme spans, implicit bounds and track types. Whole-tree
  checks in `flexbox_test.tower` cover excluded
  children, absolute percentage sizing, measurement and rounding.
- [x] Cover five more native grid cases in `tests/YGGrid*Test.cpp`.
  Check capped and invalid repeats, clearing an area name and a
  zero-fraction row with an explicit zero minimum.
- [x] Compare another 65,536 generated grids across initial layout,
  reuse, a visibility change, an edited line with RTL and a scale
  change. All 3,114,485 visits matched C++. The generated tracks use
  definite fractional lengths and repeating implicit patterns.
  Two small regressions cover document order and the sparse cursor.
  The same command first checks eight more node visits for the
  10,000-column repeat cap and an extreme span changed in place.
- [ ] Extend grid testing to large and intrinsic track sets, nested
  grids with changing measurements, invalid input and repeated edits.
  Compare callback order and constraints across cached layouts.
- [ ] Implement remaining API and configuration semantics, callbacks,
  lifecycle, events, error paths and complete observable state checks.
  Reconcile every binding, platform guard, generated skip and benchmark.
- [ ] Extend generated work to deeper trees, arbitrary edits, invalid
  inputs and extreme layout dimensions. Verify dirty propagation and
  cache eviction across mixed layout and measurement queries. Check
  shared subtrees with arbitrary edits and callbacks. Strengthen storage
  lifetimes with proofs and reduce the per-node cost of unused cache slots.
- [ ] Extend allocation, memory and throughput checks to irregular, measured
  and grid trees. After
  correctness, implement compute shaders and validate on supported hardware.

## Reproduction on Linux x64

Start in Tower. Keep the read-only reference next to it. This example
uses a separate build directory and an evidence directory. The recorded
run used `../yoga-baseline.4MsuRH`, GCC 12.2, GTest 1.12.1, OpenJDK 17,
LLVM 19 and a source-built Linux compiler. Use the source compiler
for the hexadecimal binary32 literals in the library tests.

```sh
test "$(git -C ../yoga rev-parse HEAD)" = d2023f775376c1e8bf7895983a0f2d34052d22c1
base="$PWD/../yoga-baseline.4MsuRH"
out="$PWD/../flexbox-evidence"
mkdir -p "$out"
cmake -S ../yoga/tests -B "$base" -G Ninja -DCMAKE_BUILD_TYPE=Debug -DYOGA_USE_SYSTEM_GTEST=ON
cmake --build "$base" --parallel 8
"$base/yogatests" --gtest_list_tests > "$base/list.txt"
"$base/yogatests" --gtest_output="xml:$base/yoga.xml"
(
  cd "$out" || exit 1
  c++ -std=gnu++20 -DDEBUG -I../yoga ../yoga/test/AssertFatalTest.cpp "$base/yoga/libyogacore.a" -lgtest_main -lgtest -pthread -o asserts
  ./asserts --gtest_output=xml:asserts.xml
  jdk=/usr/lib/jvm/java-17-openjdk-amd64/include
  c++ -std=gnu++20 -DDEBUG -include cstdint -DJNINativeInterface=JNINativeInterface_ -DJNIInvokeInterface=JNIInvokeInterface_ \
    -I"$jdk" -I"$jdk/linux" -I../yoga -I../yoga/java/jni ../yoga/java/jni/{tests/corefunctionsTest,corefunctions,YogaJniException,common}.cpp \
    "$base/yoga/libyogacore.a" -lgtest_main -lgtest -pthread -o jni
  ./jni --gtest_output=xml:jni.xml
)
```

Run the 234 library test groups and the executable example without Yoga.

```sh
export PATH=/usr/lib/llvm-19/bin:"$PATH"
b="$out/native"
cmake -S . -B "$b" -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PROJECT_scaffolding_INCLUDE="$PWD/cmake/TowerBackend.cmake" \
  -DTOWER_NATIVE=ON -DTOWER_DRIVER_TESTS=ON -DTOWER_EXECUTION_TESTS=ON -DTOWER_FORMAT_TESTS=ON \
  -DTOWER_BOOTSTRAP_COMPILER="$PWD/bootstrap/linux-x64/towerc" -DCMAKE_C_COMPILER=/usr/lib/llvm-19/bin/clang \
  -DCMAKE_CXX_COMPILER=/usr/lib/llvm-19/bin/clang++ -DLLVM_DIR=/usr/lib/llvm-19/lib/cmake/llvm
cmake --build "$b" --target tower-language-tests --parallel 7
tc="$b/towerc"
src=scaffolding/tests/flexbox
"$tc" --test scaffolding/library/flexbox.tower --test-details --jobs 4
for jobs in 1 4; do
  "$tc" --test scaffolding/library/flexbox.tower --test-details --jobs "$jobs" \
    --test-native-runtime "$b/guest-native-test.o" --link "$b/tower-compiler-bytes.o" \
    --link "$b/tower-compiler-utf8.o" --link "$b/libtower-compiler-memory.a" || exit 1
done
"$tc" "$src/layout_smoke.tower" --numeric-semantics deterministic --interpret
"$tc" "$src/layout_smoke.tower" --numeric-semantics deterministic --cc clang-19 -o "$out/smoke"
"$out/smoke"
```

For the independent comparisons use the hosted runtime's allocation and
trap functions. The comparison programs each supply their own entry point.
The HTML test uses an independent Tower word wrapping callback and links
the baseline test utility for the reference callback. Its symbol spelling
requires the pinned Linux C++ ABI.

```sh
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_trap,tower_allocate,tower_deallocate \
  bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o - | clang-19 -O2 -x ir -c - -o "$out/host.o"
for name in differential measure cache_cases fixtures bindings mutations aspect minimum reflow edge_cases publication percentages row_basis scroll_fit packed_values baselines properties inventory; do
  "$tc" "$src/$name.tower" --library --emit object --jobs 4 -o "$out/$name.o" || exit 1
done
for name in differential measure cache_cases mutations aspect minimum reflow edge_cases publication percentages row_basis scroll_fit packed_values baselines properties; do
  clang++-19 "$out/$name.o" "$out/host.o" "$base/yoga/libyogacore.a" -o "$out/$name" || exit 1
done
for name in fixtures bindings; do
  clang++-19 "$out/$name.o" "$out/host.o" "$base/CMakeFiles/yogatests.dir/util/TestUtil.cpp.o" \
    "$base/yoga/libyogacore.a" -o "$out/$name" || exit 1
done
clang-19 "$out/inventory.o" "$out/host.o" -o "$out/inventory"
"$out/differential"
"$out/differential" 298
"$out/measure"
"$out/cache_cases"
"$out/mutations"
"$out/mutations" 3
"$out/aspect"
"$out/aspect" 39109
"$out/minimum" 1 65536
"$out/minimum" 11741
"$out/minimum" 1022115
"$out/reflow" 1 65536
"$out/reflow" 47
"$out/baselines" 1 65536
"$out/properties" 1 65536
"$out/properties" 401
"$out/edge_cases" 1 65536
"$out/edge_cases" 4
"$out/publication" 1 65536
"$out/percentages" 1 65536
"$out/percentages" 4
"$out/row_basis" 1 65536
"$out/row_basis" 1
"$out/scroll_fit" 1 65536
"$out/packed_values" 1 65536
for mode in --interpret --interpret-fast; do
  "$tc" "$src/slots_profile.tower" --profile stronghold "$mode" > "$out/$mode.log" || exit 1
  grep -Fxq '1' "$out/$mode.log" || exit 1
done
"$tc" "$src/rejections.tower" --library --emit object --jobs 2 -o "$out/rejections.o" || exit 1
clang-19 "$out/rejections.o" "$out/host.o" -o "$out/rejections" || exit 1
"$out/rejections" || exit 1
cd ../yoga
"$out/fixtures" gentest/fixtures/*.html > "$out/top-level.log"
"$out/fixtures" gentest/fixtures/*.html gentest/fixtures/grid/*.html gentest/fixtures/grid/taffy/*.html > "$out/fixtures.log"
"$out/bindings" java java/tests/generated/com/facebook/yoga/*.java > "$out/java.log"
"$out/bindings" js javascript/tests/generated/*.test.ts > "$out/js.log"
```

The full run should report 1,183 cases, 1,182 passes, zero failures,
zero unsupported inputs and one skip for HTML. Each binding should
report 1,095 cases, 1,094 passes and one skip. The native-only
inventory below deliberately leaves all bindings open. To reproduce
the full table, [run the binding and generator suites](flexbox-bindings.md)
and provide the four binding reports and generator TAP file.
The reader rejects incomplete logs,
duplicate or missing names and inconsistent skips.

```sh
"$out/inventory" "$out/fixtures.log" "$base/yoga.xml" "$out/asserts.xml" "$out/jni.xml" \
  $(git ls-files 'java/tests/*.java' 'java/tests/*.kt' 'javascript/tests/*.test.*' 'benchmark/*.c' 'fuzz/*.cpp') > "$out/native-only.tsv"
cut -f1,2,6 "$out/native-only.tsv" | sort | uniq -c
```

Return to Tower for the independent worker check. The counter reports
how many requests ran on threads other than the caller. That count can
vary across runs. The test requires actual worker participation.

```sh
cd ../tower
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_trap,tower_allocate,tower_deallocate,tower_reallocate,tower_strict_float_from_integer,tower_strict_float_to_integer \
  bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o - | clang-19 -O2 -x ir -c - -o "$out/worker-host.o"
for unit in work_linux work_dispatch memory; do
  "$tc" "scaffolding/host/$unit.tower" --library --emit object --jobs 2 -o "$out/$unit.o" || exit 1
done
"$tc" "$src/threads.tower" --numeric-semantics deterministic --emit object --library --jobs 3 -o "$out/threads.o"
clang-19 "$out"/{threads,work_linux,work_dispatch,memory,worker-host}.o \
  -Wl,--export-dynamic-symbol=work_thread_entry -pthread -ldl -o "$out/threads"
"$out/threads"
```

## Wider corpus and single-thread measurements

Build a separate Clang 19 Release archive. On Debian 12 the warning
exception applies to the upstream code against libstdc++ 12. The archive
links only to the comparison tools. Check both engines on 10, 137 and
1,057 nodes before timing them. Alternate process order and use a CPU
in the host's affinity mask.

```sh
cmake -S ../yoga/yoga -B "$out/release" -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CXX_COMPILER=clang++-19 -DCMAKE_C_COMPILER=clang-19 \
  -DCMAKE_EXE_LINKER_FLAGS=-fuse-ld=lld -DCMAKE_CXX_FLAGS=-Wno-error=deprecated-declarations
cmake --build "$out/release" --target yogacore -j 3
clang++-19 -fuse-ld=/usr/bin/ld.lld-19 "$out"/{differential,host}.o "$out/release/libyogacore.a" -o "$out/wide"
"$out/wide" 1 65536
"$tc" "$src/grid_cases.tower" --library --emit object --jobs 4 -o "$out/grid_cases.o"
clang++-19 -fuse-ld=/usr/bin/ld.lld-19 "$out"/{grid_cases,host}.o "$out/release/libyogacore.a" -o "$out/grid_cases"
"$out/grid_cases" 1 65536
"$tc" "$src/benchmark.tower" --emit object --jobs 2 -o "$out/bench.o"
clang++-19 -fuse-ld=/usr/bin/ld.lld-19 "$out"/{bench,host}.o "$out/release/libyogacore.a" \
  -Wl,--wrap=tower_allocate,--wrap=_Znwm,--wrap=_ZnwmRKSt9nothrow_t -o "$out/benchmark"
"$out/benchmark" check
for n in 1 2 3 4 5; do
  order='tower cpp'
  if ((n % 2 == 0)); then order='cpp tower'; fi
  for mode in $order; do
    /usr/bin/time -v taskset --cpu-list 12 "$out/benchmark" "$mode" > "$out/benchmark-$mode-$n.log" 2>&1 || exit 1
  done
done
```

The benchmark counts requested bytes from Tower allocation and the two
wrapped forms of C++ scalar new. It excludes allocator overhead, stacks,
other allocation entry points and the reference handle table. Setup includes
the first layout. The change loop alternates a cell width between 21 and
16 points. Each process runs all sizes. Peak RSS includes the executable,
libraries and the temporary input tree used to configure the C++ run.

On worker 6, five alternating runs on CPU 12 with 1,057 nodes gave
the following median wall times in milliseconds. Both loops used
1,024 iterations. Process peak RSS is the median across those runs.

| Implementation | Setup | Cached | Width edits | Setup calls / bytes | Edit calls / bytes | Peak KiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Tower | 0.797 | 0.072 | 73.102 | 1 / 1,116,192 | 0 / 0 | 4,448 |
| C++ | 0.798 | 0.122 | 69.165 | 1,289 / 752,344 | 2,048 / 524,288 | 5,204 |

Both cached loops made zero counted allocations. The node grew from
768 bytes at `ee38411b` to 1,056 bytes including the measurement history,
intrinsic caches and sharing state. The width edit loop processed
14,008 edits per second in Tower and 14,805 in C++. Results cover this
one tree shape on a shared host.

## Reproducing the two rounding modes

Use an x64 CPU with FMA for this comparison. With Clang 19 the default
x64 build above uses two roundings. Compiling the same revision with
`-mfma` changes the result of flex distribution. The comparison drivers
accept `FLEXBOX_FUSED_SIZES=0` (the default) or `1`. They never infer
this setting from a test result. Using the opposite mode on seed 19
must produce a raw-width mismatch for node 2 on pass zero.

From Tower, use the same `out`, `src` and compiler as above. The separate
arithmetic check links libm as a test oracle. The library has no libm
dependency.

```sh
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_trap,tower_allocate,tower_deallocate,tower_reallocate,tower_strict_float_from_integer,tower_strict_float_to_integer,tower_strict_float_binary,tower_strict_float_convert \
  bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o - | clang-19 -O2 -x ir -c - -o "$out/precision-host.o"
for numeric in native deterministic; do
  "$tc" "$src/fused_cases.tower" --numeric-semantics "$numeric" --library --emit object --jobs 4 -o "$out/fused_cases.o" || exit 1
  clang-19 "$out"/{fused_cases,precision-host}.o -lm -o "$out/fused_cases" || exit 1
  "$out/fused_cases" || exit 1
done
cmake -S ../yoga/yoga -B "$out/fma" -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CXX_COMPILER=clang++-19 -DCMAKE_C_COMPILER=clang-19 \
  -DCMAKE_EXE_LINKER_FLAGS=-fuse-ld=lld -DCMAKE_CXX_FLAGS="-Wno-error=deprecated-declarations -mfma"
cmake --build "$out/fma" --target yogacore --parallel 6
clang++-19 -std=gnu++20 -O2 -DNDEBUG -I../yoga -mfma -c ../yoga/tests/util/TestUtil.cpp -o "$out/text-util.o"
for mode in 0 1; do
  flags=()
  lib="$out/release/libyogacore.a"
  if [ "$mode" = 1 ]; then flags=(-mfma); lib="$out/fma/libyogacore.a"; fi
  for name in differential grid_cases fixtures bindings mutations aspect minimum reflow edge_cases publication percentages row_basis scroll_fit packed_values properties baselines cache_cases measure; do
    clang++-19 -fuse-ld=lld "${flags[@]}" "$out/$name.o" "$out"/{precision-host,text-util}.o "$lib" -o "$out/$name-$mode" || exit 1
  done
  (
    export FLEXBOX_FUSED_SIZES="$mode"
    cd ../yoga || exit 1
    "$out/fixtures-$mode" gentest/fixtures/*.html gentest/fixtures/grid/*.html gentest/fixtures/grid/taffy/*.html > "$out/fixtures-$mode.log" || exit 1
    "$out/bindings-$mode" java java/tests/generated/com/facebook/yoga/*.java > "$out/java-$mode.log" || exit 1
    "$out/bindings-$mode" js javascript/tests/generated/*.test.ts > "$out/js-$mode.log" || exit 1
    "$out/cache_cases-$mode" && "$out/measure-$mode" || exit 1
    for name in differential grid_cases mutations aspect minimum reflow edge_cases publication percentages row_basis scroll_fit packed_values properties baselines; do
      "$out/$name-$mode" 1 1048576 || exit 1
      "$out/$name-$mode" 2147450880 2147516415 || exit 1
      "$out/$name-$mode" 4294901760 4294967295 || exit 1
    done
  ) || exit 1
done
```
