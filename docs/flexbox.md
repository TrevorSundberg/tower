# flexbox

This is a partial, standalone Tower implementation of flex layout under
the [MIT license](../scaffolding/library/flexbox/LICENSE). The reference
is [Yoga at d2023f775376c1e8bf7895983a0f2d34052d22c1](https://github.com/react/yoga/tree/d2023f775376c1e8bf7895983a0f2d34052d22c1).
The [style overview](https://www.yogalayout.dev/docs/styling/),
[flex factors](https://www.yogalayout.dev/docs/styling/flex-basis-grow-shrink)
and [incremental layout guide](https://www.yogalayout.dev/docs/advanced/incremental-layout)
describe the intended usage. Resolve differences against the pinned C++.
Many routines follow Yoga's code, so the license names Yoga's owner too. A line above
those that were compared with it names their source, see [ported code](ported-code.md).
Only the hosted comparison programs link a separate reference archive.

## Using the library

See [the executable example](../scaffolding/tests/flexbox/layout_smoke.tower)
for the imports relative to a test directory. Give `flex_tree` a caller-owned
array of `FlexNode` and its capacity. Keep this storage live and stationary
until the last use of the tree. Use `flex_add` with parent 0 for a root,
then add children by ID. IDs start at one. A tree is a non-owning view.
Separate trees need separate writable storage.

Use `flex_layout_checked` with the same arguments as `flex_layout` when
a shallow copy can encounter a newly transparent child. If the copy
still places that child directly, it can request an exact dimension
without a finite basis. The checked entry reports the missing width
or height through the logger and returns a `FlexError` of kind `Logic`.
The ordinary entry traps on that error. A rejected pass can leave
completed siblings and private copies. Use `flex_child_at` on the
copy to locate the child before correcting its constraints. The
unfinished parent retains its previous raw dimensions. No layout
end event is sent for the rejected pass.

Both layout entries take the next nonzero 32-bit generation,
including a cached layout. Roots in one tree share this sequence.
To model Yoga's process-wide sequence across several trees on one
thread, create a stationary `var counter: u32 = 0;` and assign
`tree.generations = &counter;` on each tree before its first layout.
Keep the counter live through the final call. Give concurrent workers
separate counters. Leaving the pointer null keeps the sequence local
to the tree, so calls on unrelated trees cannot change its cache hits.

An ordinary measurement or clone callback can synchronously lay out
a disjoint root in the same arena. The inner call has its own generation,
measurement context and event totals. The outer call resumes with
its original state. The next layout advances past both calls. Keep
the roots and their descendants separate, including borrowed children.
Leave the active subtree untouched. This does not extend to the
rollback API or concurrent use of one arena.

One consequence matters for long-lived interfaces. When two
visits are exactly 4,294,967,295 layout calls apart, a dirty node
can see its previous generation and reuse an old measurement.
An incompatible request, changed direction or configuration revision
can still require layout. Use the same sequence for all participating
roots to reproduce this behavior across arenas.

Call `flex_edit` to start a batch of edits. It dirties the ancestor
chain before returning writable storage. A callback can therefore see
the old style even when an assignment repeats the current value.
For single changes, `flex_set_direction`, `flex_set_axis`,
`flex_set_wrap`, `flex_set_justify_content`, `flex_set_align_items`,
`flex_set_align_content`, `flex_set_align_self`, `flex_set_position_type`,
`flex_set_overflow` and `flex_set_content_box` skip equal writes and
publish the new value before invoking the dirtied callback.
Justification rejects `FlexAlign.Baseline` and returns false.
For several fields together, edit a detached style and use
`flex_copy_style` to compare and publish the result.
Finish edits before calling `flex_layout` and reacquire the style pointer
for the next edit. A style pointer exposes only the final display of a
session. Use `flex_set_display` for each transition through
`FlexDisplay.Contents` when a shared list must observe both changes,
even if the final display is unchanged. Read it with `flex_display`.
Both functions belong to `flexbox.model`.
The edge, order, dimension, flex, grow, shrink and aspect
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
Point and percentage constructors and the dimension, edge and gap
setters treat a non-finite numeric length as absent. The ratio setter
clears zero and non-finite ratios. Zero and infinity can invalidate
an already clean node whose stored ratio is absent.

Use the typed setters to reproduce the sign of zero in Yoga's style
storage. A small integer stored inline loses the sign. A field that
has held a fraction or a large number can retain negative zero.
Copying a changed style carries its storage history. Resetting the node
clears it. Direct assignments through a raw pointer store the supplied
bits and cannot track intermediate assignments.

Use `flex_set_gap(tree, id, key, length)` with `FlexGutter.Column`,
`Row` or `All`. The three authored lengths are independent. Calling
`flex_gap(style, key)` reads that declaration. Layout uses the
shorthand on each axis without its own declaration. An explicit
zero still overrides it. Clearing an axis makes the current shorthand
visible again, including after a style copy.

Use `FlexAlign.Start` and `FlexAlign.End` for flex-start and flex-end.
Use `LogicalStart` and `LogicalEnd` for the logical keywords. A reversed
axis can distinguish the two pairs. For grid justification read
`flex_grid_items(grid)` and assign with `flex_grid_set_items(grid, align)`.
An omitted value stretches items. Explicit auto has its own value.
Edit through the tree before changing the grid so cached owners see the
change. Adapters map justification and alignment ordinals separately.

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

For diagnostic strings, import `flexbox.enum_names` and use
`flex_enum_name(group, code)` with the public numeric code. Use
`FlexEnum.Unit` and code 5 for `fit-content`, for example. Internal
storage can use a different order. Treat the returned string as
read-only. Unsupported codes return `unknown`.

Use `flex_value_equal` for raw native values and `flex_negate_value`
to negate a payload while preserving its unit. Numeric values with
NaN compare unequal and both zeros compare equal. Keyword comparisons
ignore payloads. Style invalidation treats two missing values as stable.
For the JVM rules see [Java values and layout getters](flexbox-bindings.md#tower-host-checks).

The store holds four local words. For more, set `extra` to a private
array of `u32` and `capacity` to its word count before writing. Keep
the array alive and stationary. Each store addresses at most 4,095
words including its local four. Failed reservations preserve the
previous value. A write to a wide value also checks the word that
would be cleared when shrinking it. A short source or destination
makes a copy fail before it modifies any destination word. A mutable packed handle belongs to one field and its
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
An unset shrink factor follows the destination config on copy. Use
`flex_set_shrink` to author a factor equal to the current default.
Direct field assignment alone cannot express that distinction.

Pass `FlexUndefined` for unconstrained dimensions. Coordinates are relative to
the parent. Read `layout.size` for published dimensions, `layout.raw` for
unrounded dimensions and `layout.position` for the four edges. Check
`flex_has_new_layout(tree, id)` and call `flex_mark_layout_seen(tree, id)`
after consuming a result. This clears only that node's `new_layout` flag.
Acknowledging a result leaves its dirty flag alone.
Measured leaves take a context
and two constraints. Assigning a measure callback does not dirty a
clean node. Use `flex_mark_dirty` to request another measurement.
It returns false for a node without a measure callback. Use `flex_dirty`
for general invalidation. When a clean node becomes dirty, its optional
`dirtied` callback receives the node's context and ID before propagation
to its parent. A listener that calls
`flex_clone` on its own node sees the new style and the previous
computed flex basis. The owner listener sees the child's cleared basis.
The callbacks share one context per node. Keep the tree
stable during measurement. The callback can read `tree.measuring` to
identify the leaf. Node storage includes line scratch, a layout record
and space for eight measurements. Cache lookup uses outer constraints.
Callbacks receive content dimensions. The cached result includes padding
and border. Recursion uses the host stack.

For synchronous notifications import `flexbox.events`. Call
`flex_events` with an array of `FlexListener` and its capacity,
then point `tree.events` to that stream. Attach a context and a
function taking the context and a `FlexEvent` with `flex_listen`.
Registration returns false for a null callback or a full stream.
Keep the stream, listeners and contexts alive and stationary through
delivery. Use one stream per independent tree or worker. Avoid layout
reentry and mutations of the tree from event handlers.

Listeners run newest first. Additions take effect on the next delivery.
`flex_disconnect` detaches the entire list, including any remaining
listeners for the current event. Created and released nodes carry
their configuration handle. A null handle selects the tree defaults.
During creation a new child is still detached and its parent has yet
to receive the edit. During cloning the listener can see the source
owner on the copy. The clone becomes detached before return. During
ordinary release the node has no owner or children. Snapshot finalization
retains the borrowed list during the notification. In both cases the ID
is readable until delivery finishes. Freeing a child while attached
preserves its last layout and dirty state through the parent and
release notifications. Explicitly removing it first invalidates its
layout before the parent notification.
End events carry visit counts and measurement callback totals for
that pass. The numeric reason labels are available through
`flex_reason_name`. Attach before building the tree for a complete
history. In-flow and absolute empty leaves retain their measurement
history even when a listener attaches after the first layout.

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
size. The callback still participates in measuring that case. For an
automatic root, a resolved maximum replaces the owner's offer on
that axis. A root with a maximum width of 13 can choose 7 even in
a 9-point owner. Its callback receives a limit of 13. A definite
root width reaches the callback before final bounds apply. With
`FlexStretchBasis`, a content-sized box can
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
a change of web defaults. The checked variant
`flex_try_set_config` in `flexbox.checked` returns the diagnostic.
It uses the global logger for a null configuration and the incoming
logger for a change of defaults. A rejected call leaves the old
configuration installed. Equal layout settings preserve both caches
across the switch. Changing settings through `flex_config_scale`,
`flex_config_errata`, `flex_config_web_basis`, `flex_config_fit_content`
or `flex_config_grid_lanes` updates a revision checked during layout. A shared
configuration change in place does not dirty clean ancestors. Call
`flex_dirty` on affected nodes if their parents could reuse a cached
layout. Do not modify a config during layout. The compiler does not
check the lifetime of a config pointer stored in a node.

The errata operations have distinct revision rules. Setting an identical
mask or removing zero leaves the revision alone. Adding a mask with any
bit already present skips the entire addition. Adding zero overlaps no
bits and advances the revision on every call, forcing a fresh layout
when the node is visited.

`flex_default_config()` returns the shared default. Treat the pointer
as read-only. Use a value copy or `flex_config()` for edits. A node with
an unset config inherits the tree settings even though `flex_node_config`
returns the default pointer. Setting a logger or changing its context
leaves layout caches intact. At layout entry the tree records changes
to the inherited scale, errata, web basis and lane settings. This also
invalidates old measurements on branches skipped by a failed pass. Use
a versioned configuration when intermediate writes between passes matter.

Import `flexbox.logging` for diagnostic callbacks. Pass `flex_set_logger`
a function or null to clear it. With no custom logger, `flex_log` sends
errors and fatal messages to standard error and other levels to standard
output. The format accepts `%s`, `%d`, `%f` and `%%`. Messages and
arguments are borrowed for the call. Layout keeps host I/O optional.
The portable `flex_tree` reports invalid measurement results to an
installed logger. With a host writer available, construct the tree
with `flex_hosted_tree(storage, count)` from `flexbox.logging` to use
the default writer when a logger is absent or cleared. An installed
logger takes priority. The warning contains the original values.
A measurement end event reports the corrected size.

`flexbox.checked` provides recoverable forms of assertions, scale,
insertion, measurement and grid edits. Use `flex_try_mark_dirty` for
a measured leaf and `flex_try_reset` for a detached node without
children. Use `flex_try_layout_edge` for one computed margin, border
or padding value. A shorthand leaves the output untouched.
`flex_try_set_template_area` distinguishes a missing name or index
outside the declared count from insufficient Tower storage. The
first two errors log a fatal diagnostic on the node's configuration.
A short buffer returns an argument error. Check `FlexError.kind` for
`None`, `Logic` or `Argument` and read the borrowed message on failure.
`flex_try_read32` and `flex_try_read64` in `flexbox.values` leave the
destination unchanged on an invalid handle. Live node and pointer
requirements still apply. [Hosted tests](flexbox-bindings.md#tower-host-checks)
exercise the optional Java and JavaScript error adapters.

For fallible measurement, minimum and baseline callbacks, import
`flexbox.try_layout` and pass `flex_try_layout` a check plus one separate
`FlexBackup` per occupied arena slot, including released slots. The
inspector returns zero on success or a cause code after each callback.
After the first failure the wrapper suppresses further sizing callbacks,
restores the previous nodes and caches, and returns the kind, node ID and
cause. Leave `tree.events` unset and exclude other callers during layout.
Keep callbacks non-reentrant. Only a clone policy may prepare its detached
replacement. The advance of the layout generation and external callback
effects survive rollback. Ordinary layout needs no backup array.

Shared lists can remain live. The full rollback also restores child links,
recycled links and the occupied node count. The ID in a fault identifies
the receiver at the instant it failed. A full rollback can remove a newly
created copy. Reacquire children before reading them. A missing exact
offer returns `MissingWidth` or `MissingHeight` with the receiving child
and a zero cause. Reserve node and link space as for ordinary cloning.

Use `flex_try_layout_keep_completed` for retries that must see the work
Yoga completed before a failure. Pass the same arguments as
`flex_try_layout` followed by a separate event stream or `null`.
The same exclusive access and backup requirements apply. Completed
children keep their layout. A claimed copy stays attached and a later
sibling can still be borrowed. Use the current node count when allocating
backups for the next attempt. The retained path grows its temporary
backup if cloning exceeds the supplied slots. The full path copies the
used link pool at entry. The retained path copies it on callback failure.
An unfinished parent can expose its new direction
and resolved edges alongside its previous rectangle. On a cache hit at
the previous width, those edges can still reflect the failed resize.
Keep a separate copy of the last successful result for display.

To observe an attempt, pass `flex_try_layout_with_events` the same
arguments, followed by a hook for an invalid baseline (or `null`) and
a separate `FlexEvents` pointer. Leave `tree.events` unset. The stream
receives each event synchronously up to the first fault. Earlier calls
and their counters remain visible even after rollback. A thrown callback
has no end event. A callback returning an invalid baseline has already
finished when validation fails. Neither fault ends the layout pass
normally. The caller's node contexts stay in place. The receiver of
a failed callback can be a newly acquired private copy.

When a JVM caller keeps a separate published view of the last good
layout, use `flex_java_layout_keep_completed` from `flexbox.jvm_layout`.
After a failed attempt, read geometry from the published view and
dirty flags from the native tree. Successful measurements can still
affect the next retry. See the [binding checks](flexbox-bindings.md#tower-host-checks).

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
bounds or a transparent child can change the sizing rule. Under
the default policy a column without a height or height limit uses
the child's own height even if the child declares a point basis.

Import `flexbox.children` to change a single-owner tree. Create a
detached subtree with parent 0 and attach its root at a zero-based
index with `flex_insert_child`. Use `flex_remove_child` for one child
or `flex_remove_children` for all. Direct removals invalidate detached
layouts and silently dirty those children. Use `flex_set_children`
with a separate array of IDs and a count to replace or reorder a list.
Supply a link pool with `flex_share_storage` before repeating an ID.
For example, the two slots for A in A, B, A share A's layout and
cache. Each has its own successor, line and grid placement. Removing
A removes its first slot and detaches the node. The remaining slot
can still reference A. Keep A alive until that slot is removed or
layout claims a private copy, even when A has no parent.
Retained nodes keep their layout. Excluded nodes lose their layout
and keep their dirty flag. Changing a list dirties its owner. Even an
identical nonempty replacement does this. A rejected insertion or
replacement returns false without changing the tree. As with layout,
use valid IDs from the same arena.

With shared storage, a new list can also take children directly from
other parents. Those parents keep their original lists and can make
private copies when laid out. A later edit to the transferred child
dirties its new owner. Supply enough links for every affected source
list, including siblings that stay in place. A source that already
uses links needs no extra space. For a new list with any repeated ID,
also reserve one link per slot in the whole new list.

On a shallow copy, replacing the list transfers ownership of retained
children to the copy. It clears the layout and owner of excluded
children even when the source still lists them. The source keeps its
child order and can make private copies at the next layout. Keep those
IDs alive. The link pool must fit each affected source list, counting
slots recycled from the replaced list. Insufficient space returns false.
Use `flex_remove_children` to clear a copy while preserving borrowed
children and their original owners.

To inspect the layout children, use
`flex_layout_children(tree, parent, pending, capacity)` from the same
module. Pass a pointer to a separate array of `FlexCursor` for each
reader. Keep the tree and scratch storage stable while reading.
`flex_read_layout_child(&reader, &id)` writes the next ID or zero at the
end. It follows document order through transparent groups, including
shared lists. Each repeated slot yields its own result. Hidden children
are returned. The style's `order` does
not change this sequence. For Yoga's layout child count, call
`flex_count_layout_children(tree, parent, pending, capacity, &count)`.
The count and the number of IDs returned by the reader can differ.
For example, a copy made with no transparent children remembers that
fact. If a borrowed child becomes transparent, the copy can still report
one direct child while the reader visits its descendants. An empty
transparent child then yields zero IDs. Read to the end to enumerate
the current sequence. Do not size an output array from the count alone.

Each suspended sibling list needs one slot. Empty groups and a chain
of only children need none. `tree.count` slots suffice for a valid tree.
With too little scratch either operation returns false and leaves its
output untouched. Restart with more space. Neither operation allocates
nodes, changes ownership or computes layout.

A plain value copy of a leaf preserves the parent ID. It does not add a
child to the tree. To move a node and its children between arena slots
before sharing any lists, import `flexbox.relocate`. Call
`flex_move_node(tree, source, destination)` between layouts with valid
IDs. The destination must be a detached leaf whose contents can be
overwritten. Success updates the incoming link and each direct child's
owner and resets the old slot. Update any IDs held outside the tree.
The call returns false for the same slot, an occupied destination or
an arena that has allocated shared links. Release or reattach any
displaced children before moving their owner or the displaced node.

For a separate operation on the owner field of a detached leaf, import
`flexbox.owner` and link Tower's worker support. Pass a fresh
`FlexOwnerAccess` to `flex_owner_open` and check the result before
spawning workers. Call `flex_owner_set` and `flex_owner_get` through
that one guard. It serializes these operations with a host semaphore.
A temporary owner ID does not modify the child lists. Keep the entire
tree stationary, with no other access to it, until every worker has
joined. Then call `flex_owner_close` to restore the detached state and
free the semaphore. Use the child list functions for permanent changes.

`flex_reset` accepts a detached leaf, clears its style and callbacks
and restores the initial flags. To share subtrees, supply a stationary
array of `FlexLink` to `flex_share_storage` before cloning. Allocate
one link per slot of each simultaneously shared, mixed or repeated
list. Keep the pool stationary even after every link has been recycled.
Reserve node slots for copies too. `flex_clone` returns a detached shallow
copy with its own list. Use `flex_child_at`, `flex_child_count` or
`flex_front` and `flex_next` for traversal. A shared child's parent
still identifies its original owner.

Use `flex_config_clone(tree, config, source, owner, index)` to ask
a separate configuration for a copy without inserting it. The owner
and index describe the prospective slot. The callback must return a
live detached node in the same tree or zero for a shallow copy.
A null config also selects the shallow copy. The caller is responsible
for inserting or releasing the result.

Keep shared nodes immutable. To edit one branch, clone the nodes on
the path and use `flex_swap_child` to replace each shared child with
its equivalent detached copy before editing. An owned slot can also
be replaced with a detached copy. The swap keeps a clean parent clean.
Swapping out the last slot for a child displaces it. It retains its
owner for notifications and leaves layout. A child still in another
slot remains active. To undo a swap, pass the displaced child back
to the same owner while the two children are still equivalent. The
replacement then becomes the displaced child. Swapping a displaced
child into another owner transfers future notifications to that owner.
This requires no storage for links because the former owner has already
replaced the child in its list. Freeing a displaced child dirties its
current owner and leaves the active child in place. Release displaced
children before their owners.

A swap can also take a child still listed by a different owner.
The old owner keeps its list and borrows the child. The new owner
receives future dirty notifications. Reserve enough links for the
old owner's entire list unless it already uses links. Cycles, duplicate
entries and insufficient storage reject the swap without changing the
tree. Keep the transferred child alive until all borrowers release it.

Use `flex_insert_shared` to add a subtree already owned elsewhere.
Inserting into a linked list needs one free link. When `flex_insert_shared`
converts an ordinary list, it also needs one link per existing child.
Recycled links count as free. If space is insufficient, `flex_insert_child`
and `flex_insert_shared` return false without changing the tree.
For an otherwise valid insertion, `flex_try_insert_child` reports
`Argument`. Reserve capacity before calling `flex_add` or `flex_clone`,
which can trap on exhaustion.

During layout the library
copies shared children on demand. The owner's optional `config.clone`
receives its context, source ID, owner ID and index. Return a detached
copy or zero for the library copy. An owned list with distinct IDs
can return to sibling links. Repeated IDs keep their slots.

After a successful repeated assignment the tree checks linked lists
for per-slot layout work until the arena is reset. Flex and grid passes
can allocate temporary order storage for these lists. The storage is
released on return. Keep the tree stationary and the active child
lists unchanged. Avoid concurrent layout on one tree. The exception
for synchronous calls from measurement and clone callbacks requires
disjoint roots as described above. A clone policy can prepare its
detached replacement.

`flex_release(tree, id, recursive)` detaches a node and
retires its ID. Recursive release follows owned children only. Removing
a child can trigger a dirtied notification while its former parent is
still live. Keep callback storage available during teardown. Release
copies before their sources and keep all shared IDs live while referenced.
Slots remain reserved until the caller resets the arena.
The compiler does not prove that a link, node array or callback context
outlives its last use. This includes a shared subtree on another branch.

Use `flex_finalize_snapshot(tree, id)` for a detached leaf or a detached
copy whose children are all borrowed. A release listener sees the
borrowed children and their existing owners before the links are recycled.
The call returns false for a missing or released ID, an attached node,
a node with owned children or one still referenced by a snapshot. Rejection
leaves the graph unchanged. The incoming reference check can scan all
shared lists in the arena. Keep the caller's ownership checks in place for
references stored outside the tree.

Use `flex_finalize_group(tree, ids, count)` when several nodes become
unreachable together. Supply a separate, stable array of distinct live
IDs. Include each member’s owner and all its owned children. No surviving
list may refer to a member. Members may borrow surviving children. The
library checks the entire boundary before sending release events in
array order. It keeps the group readable until the last callback returns,
then recycles its links and retires the IDs. Keep external references
and other readers out of the group. Release listeners may inspect the
graph and must leave it unchanged.

For individual finalizer calls in any order, start a default
`FlexFinalization` with `flex_begin_finalization(&session, tree, ids, count)`.
It checks the same boundary for a nonempty group. Call
`flex_finalize(&session, id)` once per member. The last call releases
the group and clears the session. A repeated ID, an outsider or a
recursive finalization fails. Give the session exclusive access to the
tree, keep its ID array immutable, and finish every member. Do not copy
the session. The caller determines reachability outside the arena.

The default computes the flexible size with a separately rounded
multiply and add. For a reference built with contraction at this step,
set `tree.fused_sizes = true`. This rounds the product plus the starting
size once. A change invalidates cached layouts. Choose by compiler
settings, since even two builds on the same CPU can disagree. This
option covers flex distribution only. It does not change other arithmetic.

A host view can create a containing block for absolute descendants,
for example by applying a transform. Call
`flex_set_always_forms_containing_block(tree, id, true)` even when
the frame is static. Read this setting with
`flex_always_forms_containing_block(tree, id)`. This metadata starts
false, survives a clone and clears on reset. Like Yoga, the setter
leaves cached layout valid. If a transform change needs immediate
layout, invalidate the frame with `flex_dirty(tree, id)`.

For grid layout set `style.display_grid` and optionally point `style.grid`
at a `FlexGrid`. Its two axes hold explicit and implicit tracks and the
item's start and end lines. Positive lines start at 1. Negative lines
count from the trailing edge. The `flex_grid_line` constructor in
`flexbox.grid` bounds signed input to ±10,000 before arithmetic.
Set its second argument to true for a span. Use the default
`FlexLineIndex` for automatic placement. `flex_grid_line(0, false)`
records an explicit integer zero. Both place alike, but changing
between them can invalidate a clean tree. Layout applies the same
limit to raw line declarations. Keep the declarations, track arrays and
tree alive while attached. Shared styles are read-only during layout.
After changing a shared declaration, dirty every node that uses it.
Use `flex_set_grid_justify` for items or self, `flex_set_grid_flow` for
the auto-placement policy and `flex_set_grid_line` for either end of a
row or column. These leave equal values alone. Use `flex_set_grid_repeat`,
`flex_set_grid_area`, `flex_resize_areas` and `flex_set_template_area`
for repeat groups, area names and rectangles. These dirty the node on
every accepted write. Supply private grid storage. Area names stay
borrowed and immutable. Pass an exclusive array of area records on
resize or replacement of a rectangle. After cloning, use disjoint
records even if the grid header is already private. The first change
copies the retained entries. Insufficient capacity, an invalid index
or a null rectangle name returns false without changing either node.

Use `flex_replace_tracks` from `flexbox.grid` to replace an explicit
or automatic list in one operation. Supply private `FlexGrid` storage for
the edited node. A shared grid can be the source if the destination is
distinct. A nested minmax or fit-content bound fails without changing
the node. The typed API accepts a fractional minimum. It retains the
fraction for style comparison and uses a zero floor for sizing. The
CSS fixture reader rejects fractional minima.

For a single attached track, use
`flex_set_track(tree, id, columns, automatic, index, value)` with
a zero-based index. Give that node exclusive writable storage for
the grid and its track list. The operation preserves a template's
repeat pattern and dirties the node on successful assignment.
A negative or non-finite fit-content limit behaves as auto. A zero
limit remains distinct.

Use `flex_set_raw_track` with the same arguments to match Yoga's
numeric track setters. A bare minmax tag, or a minmax or fit-content
tag on either side of a range, becomes auto. Use `flex_set_track`
to reject these malformed declarations. The setters, resize and list
replacement publish the updated grid before notifying dirty listeners.

Use `flex_resize_tracks(tree, id, storage, columns, automatic, list)`
to change the count while retaining the common prefix and repeat.
Provide private `FlexGrid` storage and writable space for `list.count`
entries. Reuse the same unshared array in place or pass a disjoint
array. The data pointer can be null for a count of zero. Keep this
storage and any unchanged lists alive while attached. Growing the list
leaves new entries without sizing functions. Assigning an explicit
`auto` track with `flex_set_track` can then change the layout.
Shrinking and regrowing a list discards the removed values.
The raw track interface accepts finite negative point and percentage
values. They can position a later cell before the start of the grid.

For named rectangles, fill the parent's `grid.areas` with one-based
lines, exclusive ends and the template dimensions. Set the child's
`grid.area` to a zero-terminated name. Keep names alive with the tracks.
A null or empty name reveals any underlying line selection. After
each write, including a repeated clear, call `flex_dirty` for the
child so the next layout sees the change.
Set `tree.grid_lanes` and `style.display_lanes` together to enable
shortest-lane placement. See [the library tests](../scaffolding/library/flexbox_test.tower)
for both modes, dense packing, repetition, spans, absolute overlays and RTL.

Grid track bands use a local array for up to 16 total tracks and one
temporary allocation per larger grid pass. Repeated child slots can
use additional order storage. Auto-repetition stops at 10,000 groups.
Only groups after the first add tracks. Explicit tracks, repetitions
and implicit tracks share a signed line index. Reserve one more line
than there are tracks, so a strip can represent at most 2,147,483,646
tracks. Practical limits are much lower. A layout must be able to
allocate all row and column bands at once.

The [bounds checks](../scaffolding/library/flexbox/slots.tower) use
64-bit intermediates for repeated counts and implicit ends. Both
the borrowed lists and combined band storage must fit the target
address space. Resize and replacement reject invalid list storage
before reading entries, changing the grid or dirtying the node.
Checked replacement reports `FlexErrorKind.Argument`. Expansion past
the line range or inability to allocate the bands traps during layout.
Yoga uses signed line arithmetic too. Equivalence near the signed
ceiling and under allocation failure remains unverified.
The comparison reader accepts at most 256 nodes per tree and 32 authored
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
own row. The 796 test source files contain 4,037 declarations. These
expand to 4,046 registrations, including skips. Four more files supply
22 benchmarks and one fuzz entry. Counts refer to the pinned source.

| Suite | Cases | Reference on Linux x64 | Tower evidence |
| --- | ---: | --- | --- |
| C++ handwritten | 502 | 502 passed | 502 companions |
| C++ generated top-level HTML | 723 | 723 passed | 723 matched |
| C++ generated without HTML | 1 | 1 passed | 1 companion |
| C++ generated grid | 460 | 459 passed, 1 skipped | 459 matched, 1 matching skip |
| AssertFatal and JNI outside tests/CMakeLists.txt | 10 | 5 + 5 passed separately | 5 checked errors, 5 JNI companions |
| Generated Java | 1,095 | 1,094 passed, 1 ignored | 1,094 matched, 1 matching skip |
| Kotlin | 120 | 120 passed | 120 companions |
| Generated JavaScript | 1,095 | 1,094 passed, 1 skipped | 1,094 matched, 1 matching skip |
| Handwritten JavaScript | 37 | 37 passed | 37 companions |
| Fixture generator | 3 | 3 passed | 3 companions |

The [full inventory](flexbox-bindings.md) has 3,370 enabled generated
matches, 673 companions and 3 preserved skips. All 4,043 enabled
registrations map to a Tower check. Registration coverage alone
does not establish behavioral parity. The native companions for throws
test recoverable Tower errors, diagnostics and state after failure.
The stale buffer handle also checks C++ type identity on Linux with
libstdc++. The [node diagnostic comparison](../scaffolding/tests/flexbox/node_diagnostics.tower)
checks the exact type and message of native logic errors in isolated
children on Linux x64. Its `--registered` run reports nine names
individually. The terminate handler checks the failing process's node
state and point scale before exiting. Checking the parent's copy alone
would miss a mutation made before throwing. Portable unwinding, catching and resuming in Tower, and
implementation-specific container messages remain outside the comparison.

For 603 of the 673 companions the ledger cites both a Tower unit test
and a comparison driver. For the other 70 it cites the driver. Related
unit assertions can overlap these checks, as with the two measured-node
conflicts in [errors_test.tower](../scaffolding/library/flexbox/errors_test.tower).
Some drivers check recorded host results or checked errors. A driver
entry does not imply direct access to every original C++ assertion.
Live C++ replays include the 42 handwritten
aspect-ratio tests, 21 grid cases, 47 ownership and child cases and
30 relayout, scrolling and rounding cases. Another 17 check shrinkage
and minimum sizes. Another 103 cover automatic minimums, measurements
and baseline alignment. A further 118 cover flex bases, percentages,
grid placement, rounding, computed edges, overflow and cache reuse.
The final 110 include 44 value and storage registrations, 26 style
and default registrations, 25 event and callback registrations and
15 configuration and ownership registrations.
A companion can verify an assertion while missing an observable side
effect. For example, the [public style comparison](../scaffolding/tests/flexbox/native_style.tower)
uses copy and reset to model a transfer. The [grid style comparison](../scaffolding/tests/flexbox/native_grid_style.tower)
also calls the native move constructor and move assignment and reads
both moved-from objects. Count the registration once.

Classifying the 673 companions by their main comparison gives 346
public C++ checks, 151 internal or event checks, nine checked
errors, seven other host checks, 120 JVM checks, 37 Node checks
and three generator contracts. Each registration now has an explicit
comparison or a checked contract. A comparison can still miss an
assertion or a side effect. Review the evidence for each case before
drawing conclusions about untested inputs or platforms.

The 120 Kotlin registrations have 114 checks with both a Tower unit
test and a live host comparison, plus six driver cases for errors and
logger lifetime. Two of the latter now exercise independent live Kotlin
logger proxies, including removal and reachability after collection.
See the [JVM checks](flexbox-bindings.md#tower-host-checks)
for the methods and observable state covered. The automatic minimum
test forces both layout counters to roll over, then compares the
resulting generation, width, calls and observable tree state. A
separate Tower test changes a configuration revision from the maximum
value to zero.
Repeated inputs in different suites count once per registration. The
Linux binding results use OpenJDK 17 with JNI and Node 22 with WebAssembly.
Jest also runs four benchmark entries. The `layout` rows cover those
four workloads and 18 native workloads outside the 4,046 tests.
The remaining entry, `fuzz/FuzzLayout.cpp`, also has a separate
`layout` row. It covers a fixed set of numeric inputs.

The native XML has zero disabled tests. `grid_percent_items_nested_moderate`
is skipped in C++, Java and JavaScript. The JNI checks use OpenJDK headers
on Linux. Android and Windows need separate validation of logging, default
config and exception behavior. Both C++ exception modes passed the
Linux measurement tests. Compile-time checks outside registration cover LP64 non-ASan
CachedMeasurement (28 bytes), LayoutResults (396) and Node (688, without
debug vectors), LP64 or Win64 Style (at most 160), pointer-sized
GridStyleStorage and the non-Windows default config address.
[Configuration tests](../scaffolding/library/flexbox/config_test.tower)
check default identity at compile time and with new and cloned nodes.
Tower uses different storage. Equivalent size contracts remain open.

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
  through static ancestors. See the separate checked and trapping paths below.
- [x] Cover the five rounding cases with custom measurement, three
  additional rounding function cases and two more scale change cases.
  Check raw sizes, repeated layout, node-local scales, configuration
  replacement and the stretch-basis policy.
- [x] Compare eight passes in each of 1,179,648
  [reflow histories](../scaffolding/tests/flexbox/reflow.tower) per x64
  mode. Vary the units on conflicting limits, growth in nested boxes,
  percentage heights and absolute text in static ancestors. Each mode
  matched C++ on 33,028,440 node visits and 774,144 calls across
  three seed ranges. A single range from 1 through 1,179,648 has
  33,026,832 node visits and the same number of calls. The library
  tests include reductions of seeds 1, 12, 18 and 47. A two-node
  case from minimum history 1,022,115 checks how fractional padding
  and borders are grouped when applying a content-box maximum.
- [x] Compare a fixed reply against Yoga with
  `reflow --fixed 1 1179648`. Only the 294,912 limit histories
  apply. In each x64 mode compare 2,359,296 layouts, 4,718,592
  nodes and 758,914 calls. In the two-layout reduction of seed 12,
  an 11-point reply equals the maximum. After resizing to 249×200,
  the 11% minimum yields 22 and the label receives a third call.
  A reply of 19.5 exceeds the maximum, so the height remains 11 and
  two calls suffice. The same strict comparison applies to width.
- [x] Cover all nine direct cache cases in `flexbox/sizing_test.tower`.
  Compare 1,296,000 additional decisions against the public C++ cache
  query in `cache_cases.tower`. Vary width mode, limits, signed margins,
  scale and measured width while holding height exact. Include NaNs,
  infinities and finite extremes.
- [x] Compare scalar and three-worker layouts on 1,024 trees per run.
  Switch fused sizing, move and dirty measured leaves and change baseline
  participation. Each run checks 132,538 node visits, 5,224 measurements
  and 6,144 baseline calls. Compare geometry, flags, order, links and
  callback traces. Seed half the trees with a private counter and
  half with a borrowed one. Check for rollover when dirtying a label,
  then compare layout and minimum generations on every node. Five
  runs confirmed work outside the caller thread.
- [x] Check 23 native cases for single-owner changes, dirty propagation,
  callbacks and reset. Check 10 JavaScript cases for notifications and
  new layouts, plus JVM construction and reset. The reset test separately
  checks native undefined sizes and the JVM fallback to zero.
- [x] Check [all 113 Kotlin getter registrations](flexbox-bindings.md#kotlin-layout-getters-on-fresh-nodes)
  by name, with fresh input trees, against the original public methods
  and authored outcomes. This includes a construction-only case.
  The nested reference baselines use the received height and check
  all 16 positions. Deliberate mistakes in order, copy, baseline and
  child identity each reject exactly one name.
- [x] Compare [JVM layout getters](../scaffolding/tests/flexbox/java_getters.tower)
  on original Kotlin nodes against separate caller-owned Tower snapshots.
  Check reset, missing results, style copies, the last published direction
  and consumers marking a result seen. Exercise cloned readers of one
  publication, direction during measure, minimum and baseline callbacks,
  and six rejected callbacks with retries. All 1,848 snapshots and
  49,896 edge queries matched, including 4,416 rejected shorthands.
  In `resetAlsoResetsLayoutSeen`, acknowledge a fresh node and check
  that reset restores its new-layout flag before the first layout.
  For `testMeasure`, invoke the integer overload of `YogaMeasureOutput.make`
  through JNI. Compare the packed bits, supply the returned dimensions
  to the original callback and check the 100 by 100 result.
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
  Negative scale rejection returns false. `flex_try_scale` logs the
  requested failure and returns a logic error.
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
  Exercise layout and configuration rollover independently. The
  layout sequence skips zero. Configuration revisions can use it.
- [x] Exercise all 5 first-child minimum-width cases and distinguish
  their running-total policy from the identically named automatic-minimum
  policy test. Cover the 7 all-frozen cases, 4 fractional-factor cases
  and the zero-basis border regression in
  [distribution_test.tower](../scaffolding/tests/flexbox/distribution_test.tower).
  The hosted minimum program first compares 48 rows under three
  successive masks, including separate starting sizes and total
  weights for clamped bases. These 288 visits are counted separately.
- [x] Retain the intrinsic basis when a sole flexible child has either
  factor strictly between −0.0001 and 0.0001. A nonzero factor still
  counts when a second child participates. Check both endpoints and
  the height of a measured child after detaching its sibling from a
  shallow copy in [distribution_test.tower](../scaffolding/tests/flexbox/distribution_test.tower).
  At scale one a growth factor of 0.00001 gives the label 11 pixels.
  With growth 0.5 and shrinkage 0.00001 it gets 55 pixels.
- [x] Cover the 5 persistence and 9 persistent-cloning cases plus
  2 config callbacks, 3 shared ownership cases, 3 absolute descendant
  cases and a web-basis change during cloning in
  [children_test.tower](../scaffolding/tests/flexbox/children_test.tower).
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
  The [Arm64 test adapter](../scaffolding/tests/flexbox/measure_arm64.tower)
  now covers the packed measure callbacks on Linux under QEMU. The
  separate and fused runs of the original 22 such programs each matched
  their x64 reports. Native Arm64 hardware is untested.
- [x] Run all 206 grid files. Across all 239 files combined there were
  1,182 matches, 1 skip and 10,878 visits, including the extra six
  comparisons against live C++ on the skipped input.
  All 28 grid-lanes cases and 7 template-area cases matched.
  For complete diagnostics rerun a file with `FLEXBOX_TRACE=all` or set
  the variable to one fixture name. Use the standard log for inventory.
- [x] Verify [generated setup](#checking-generated-fixture-setup)
  independently of layout. The 74 C++ style setter names in the
  enabled HTML cases and 68 in each binding have receiver and value
  checks. The `normal` grid fixture exposed a difference hidden by
  equal rectangles. All 17 HTML controls catch the expected names.
- [x] Replay [nine Kotlin methods](flexbox-bindings.md#kotlin-layout-getters-on-fresh-nodes)
  on fresh roots. Check indexed child lookups, inherited physical
  edges, right-to-left layout and the seen flag. Keep all nine
  inside the existing 120 Kotlin registrations.
- [x] Check 753 track lists on 414 nodes in 413 enabled HTML cases
  against 2,435 setters from the pinned C++ files. Match the receiver,
  count and ordered tracks within each list, including fractional sizes,
  min/max bounds and repeat mode, start and count. Allow independent
  lists in either order. Swapping only the emitted auto-fill and
  auto-fit modes fails exactly 29 cases, even when their rectangles
  agree. These are additional checks on existing registrations.
- [x] Cross-check the disabled HTML attribute against the C++ skip
  and the XML result by name. Preserve `SKIP` even when the extra
  live comparison succeeds. A difference in that comparison fails
  the run. The unreachable browser assertions earn no coverage.
  In separate diagnostic copies, removing just the skip from each
  original runner exposed the same assertion. The grandchild in the
  first left-to-right layout has width 39 in C++, Java and JavaScript,
  while the recorded width is 38. Checking all 24 recorded fields
  through each Tower reader in both sizing modes found that same
  single difference. Keep the C++ layout behavior and the three skips.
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
- [x] Exercise all 17 native style pool cases and all 12 small buffer
  cases with [value tests](../scaffolding/library/flexbox/values_test.tower)
  and [error tests](../scaffolding/library/flexbox/errors_test.tower).
  Check reservation, membership and visible lengths with both Stronghold
  interpreters. A shortened overflow buffer can invalidate the second
  word of a pair. A failed write or copy must preserve the visible prefix.
  [The borrow check](../scaffolding/tests/flexbox/slots_profile.tower)
  uses separate source and destination counts. The backing storage
  and callback lifetimes still rely on the caller.
  [packed_values.tower](../scaffolding/tests/flexbox/packed_values.tower)
  varies nine margins, width and flex, including signed zero, subnormals,
  NaNs, infinities and keywords. Each x64 mode matched 1,179,648 histories,
  42,467,328 write steps and 89,653,248 visits. Emulated Arm64 matched
  196,608 histories per mode. Inputs are finite for the final layout.
- [x] Check a copied buffer queried with a later handle, both measured
  node violations, scale errors, logger reset and all five assertion
  cases. [Checked calls](../scaffolding/tests/flexbox/checked_errors.tower)
  verify recovery and seven lines of C++ diagnostics. The Linux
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
  against the original input and Node TAP report. Compare 16 emitted
  strings including setter order and empty output. Catch 25 errors
  and test the source patterns in V8. The serializer is test-only.
  The [live generator check](../scaffolding/tests/flexbox/generator_host.tower)
  compares the original CSS parser and emitter on every declaration.
  All 25 thrown messages must match both the source patterns and
  the full reference strings. The reader keeps the original spelling
  through line splitting, nested functions and declaration replacement.
  Nine extra live comparisons cover a non-ASCII area, priority,
  partial replacement, shorthands, invalid repeat counts and track
  bounds. In `fit-content(1em)` the error names the inner `1em`.
  A valid length of the wrong kind rejects the whole function. The [host commands](flexbox-bindings.md)
  include a control that changes only a rejected number's spelling.
- [x] Resolve grid line declarations in order in the fixture reader.
  A later `grid-area: auto` replaces `grid-row-end: 0`. Reversing
  those declarations leaves an invalid line. Reject extra separators
  and priority syntax immediately, even when the next declaration
  would replace them. Preserve setter order after automatic and named
  areas. Treat form feed as CSS whitespace and preserve vertical tab.
  The ten placement checks supplement the 41 generator inputs.
- [x] Expand counted grid repeats in the fixture reader. Compare the
  setters for two repeated minmax tracks with the explicit pair.
  Require a separator after a minmax track, including inside a repeat.
  Validate the inner range before rejecting the count. Exercise a
  full 32-track pool, overflow of that pool and an oversized decimal
  count. This test storage limit can reject larger valid Yoga inputs.
- [x] Reject negative point, percent and fractional grid tracks
  in the [fixture reader](../scaffolding/tests/flexbox/styles.tower).
  The [generator regression](../scaffolding/tests/flexbox/generator.tower)
  checks seven invalid inputs including fit-content, both sides of
  minmax and a later invalid track. Reject the declaration before
  emitting any text. Keep negative margins and signed zero valid.
  These supplemental checks add no upstream registrations.
- [x] Check the shared default, logger selection, copied arguments and
  benign config replacement in [config tests](../scaffolding/library/flexbox/config_test.tower)
  and [logging tests](../scaffolding/library/flexbox/logging_test.tower).
  [Host output](../scaffolding/tests/flexbox/logger_output.tower) checks
  ten records and 65,536 float renderings against glibc.
- [x] Require a stable default configuration address and copy at
  compile time in [ownership case 7](../scaffolding/tests/flexbox/registered_ownership.tower).
  Compare the staged address with the runtime getter, both default
  configurations with a fresh instance, then the node and clone over
  six pixel scales. Changing the staged address or copy must prevent
  compilation. The native constexpr assertion applies outside Windows.
- [x] Compare invalid measurement warnings with an installed logger,
  including format, severity,
  node ID, order and rendered bytes in
  [logger_warnings.tower](../scaffolding/tests/flexbox/logger_warnings.tower).
  Each x64 run compared 1,179,648 histories, 14,155,776 node visits,
  4,718,592 callbacks, 2,654,871 ordinary and 883,828 minimum warnings.
- [x] Compare [hosted measurement warnings](../scaffolding/tests/flexbox/default_warnings.tower)
  with the default, custom and reset logger. The Linux x64 runs
  checked 11 histories, 55 passes and 210 node observations per mode.
  Check both ordinary and minimum callbacks.
- [x] Interrupt ordinary and minimum measurements in
  [rollback.tower](../scaffolding/tests/flexbox/rollback.tower).
  Observe the previous layout before retrying. Compare the retry with
  a successful C++ call, including constraints, modes, callback kind,
  dirty flags and geometry through repeated edits and a direction
  change. Each x64 mode passed 1,179,648 histories, 21,233,664 visits
  and 9,437,184 C++ calls. The wrapper recovered from 2,359,298
  ordinary failures and 2,359,294 minimum failures.
- [x] Exercise five JNI cases, four Kotlin exception cases and two logger
  cases through [OpenJDK](../scaffolding/tests/flexbox/java_errors.tower).
  The [native comparison](../scaffolding/tests/flexbox/jni_contracts.tower)
  checks all five JNI contracts against the original objects on Linux x64.
  Initialize the same VM twice with a fresh output each time. Both
  calls must return JNI 1.6 and the same environment pointer. Suppress
  the second write to check that the version alone cannot pass.
  [Node-API](../scaffolding/tests/flexbox/node_errors.tower) catches a
  JavaScript Error for either nested minmax side, preserves the
  previously published track and accepts the next valid replacement.
- [x] Compare [Java values](../scaffolding/tests/flexbox/java_values.tower)
  with the original Kotlin class. Check three constants, seven units,
  equality of 115,712 pairs and 231,424 hash codes through OpenJDK.
  Only Undefined and Auto ignore the payload in equality. Check 63
  native size reads including copy and reset. The Java ordinals for
  FitContent and Stretch are reversed relative to FlexUnit.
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
- [x] Check the 14 layout and lifecycle events, three publisher cases
  and two reason label cases in
  [events_test.tower](../scaffolding/tests/flexbox/events_test.tower).
  Exercise listener replacement during delivery, repeat layouts, cached
  measurements and baseline callback order. Compare empty and measured
  items in a fractional row. A height-dependent item must grow from its
  intrinsic 10 points to 50 when the row resolves to 100.
- [x] Compare [grid_measure.tower](../scaffolding/tests/flexbox/grid_measure.tower)
  with Yoga on x64. The six passes cover reuse, height changes and
  restoration, invalidation and RTL. Check callback count, constraints
  and modes in order as well as raw and rounded dimensions. Odd seeds
  enable the event stream. Seeds 1 and 2 use the same initial 100-point
  row and check both settings. Each x64 mode matched 1,179,648 histories,
  14,155,776 node visits and 12,924,226 C++ measurement calls.
- [x] Cover copying a node with an owner, moving a node with children
  and reading the owner field during concurrent writes. The
  [component tests](../scaffolding/tests/flexbox/children_test.tower)
  also edit and relayout the moved branch.
  [owner_access.tower](../scaffolding/tests/flexbox/owner_access.tower)
  checks two distinct workers and 100,000 operations per worker. Ran ten
  native trials, five with TSan and five with ASan.
  The [paired owner test](../scaffolding/tests/flexbox/owner_pair.tower)
  compares seven synchronized states with C++ on two workers, including
  detach and reset. Then check 100,000 unsynchronized reads against the
  allowed owners in each engine as a second thread alternates writes.
  The two interleavings can differ. Concurrent layout
  and structural mutation of the same tree remain unsupported.
- [x] Compare the inputs of all 22 benchmarks with
  [workloads.tower](../scaffolding/tests/flexbox/workloads.tower).
  Cover the native and JavaScript tree sizes and their different
  measurement callbacks. Reuse and RTL follow the initial layout.
  Each x64 mode matched 63,942 visits and 8,370 C++ calls, including
  the 11,111-node native flex tree and a grid of 1,000 items on 20
  explicit columns and 50 explicit rows. Check call order across leaves
  as well as within each leaf. Swapping two ordinals in a private copy
  failed all seven measured workloads.
- [x] Vary axis, stretch, scrolling and wrapping with three measured
  siblings in [peers.tower](../scaffolding/tests/flexbox/peers.tower).
  Reuse the layout, resize, restore, dirty the middle sibling and switch
  to RTL. Each x64 mode matched 1,179,648 histories, 28,311,552 visits
  and 18,232,705 C++ callbacks. The direct regression checks the
  initial cross-axis offer and the order of queries across lines.
- [x] Vary nine column and nine row types independently in
  [grid_constraints.tower](../scaffolding/tests/flexbox/grid_constraints.tower).
  Include fixed and height-dependent measurements, cached layout,
  resizing, restoration, explicit dirtying and RTL. Each mode matched
  1,179,648 histories with 14,155,776 visits and 5,288,970 C++ calls.
  Two small tests in `events_test.tower` check the exact third-column
  offer after distributing 580 points and the raw height of a 33.33%
  row. Fixed tracks in both axes can skip measurement entirely.
- [x] Compare global callback order across siblings, modes and exact
  constraints in [grid_mixed.tower](../scaffolding/tests/flexbox/grid_mixed.tower).
  Include spans, changed measurements, fractional tracks and feedback
  from the opposite axis. Each x64 mode matched 1,179,648 histories,
  29,491,200 node visits and 21,098,508 C++ callbacks. Regression tests
  in `grid_test.tower` pin the sibling order and a one-bit offer error.
- [x] Run the same driver with `--placements`. Vary definite, partly
  fixed and automatic cells, change direction and clear the lines.
  Check callback order across siblings in both row and column flow,
  each with dense placement enabled and disabled. Each x64 mode
  matched 4,718,592 histories, 141,557,760 node visits and 116,763,570
  C++ callbacks. The direct tests check placement order, restored
  sibling links and the child chosen for a fallback baseline.
- [x] Cross five track types on four axes of two nested single-cell
  grids in [grid_nested.tower](../scaffolding/tests/flexbox/grid_nested.tower).
  Exercise width and height feedback, an unchanged cell on resize,
  zero available size, a changed callback and return to the original
  constraints. Each x64 mode matched 45,000 histories, 675,000 visits
  and 98,389 C++ calls. Seed 639 checks an intrinsic contribution that
  depends on the opposite track. Seed 3230 fills the measurement cache.
- [x] Compare [childless boxes](../scaffolding/tests/flexbox/grid_leaf.tower)
  at the root, in a grid and in a flex container. A measurement
  callback takes precedence over grid tracks. An empty grid without
  a callback still uses its tracks. Each mode matched 24 histories,
  200 visits and 40 C++ callbacks with lanes enabled and disabled.
- [x] Compare flex subtrees inside nested grids in
  [grid_visits.tower](../scaffolding/tests/flexbox/grid_visits.tower).
  Change fixed tracks to intrinsic tracks, resize, dirty a measured
  descendant and reverse direction. Include two sibling branches,
  a second level of flex layout, indefinite sizes and percentage heights.
  Each x64 mode matched 78,750 histories, 3,510,000 node checks and
  651,711 C++ measurement calls. A size query must leave an 80 by 80
  cached child in place even if its content measures 20 by 10.
  Compared all 9,934,263 ordered visits in 630,000 passes, plus
  8,178,838 visits with the listener attached on the third pass.
  The silent run checks the same states and callbacks. Replaying
  these listener settings adds no new tree configurations.
  Minimum and maximum track queries can reuse one cached measurement.
  With indefinite space, collect the flexible minima across siblings
  before checking the growth targets.
- [x] Use `grid_visits --spans` with no modifier, `--hidden`,
  `--minimum` and `--sized`. Include items sharing one to three
  tracks, both document orders and direction changes. Stage
  contributions from equal spans together before a longer span
  can use them. Compute fractional demand after overlapping tracks
  settle. Per x64 mode, 300,000 histories matched over 2,400,000
  passes, 9,120,000 node checks, 5,099,143 native callbacks and
  31,340,428 ordered visits. Late attachment compared 25,306,247
  visits. Repeat with the listener off.
- [x] Keep two [direct regressions](../scaffolding/tests/flexbox/grid_test.tower)
  for contributions to multiple tracks. In `grid_mixed --placements
  4294929654`, redistributing a rounding remainder changes the raw
  width. Check the exact bits. An occupied cell with zero width can
  still set a growth limit. A 45-point label across a five-point gap
  in an 80-point grid leaves its empty sibling 17.5 points wide for
  two automatic columns and zero when the first minimum is max-content.
- [x] Compare two measured leaves under mixed flex and grid parents with
  `grid_visits --interleaved`. Include capped rows with a fit-content
  height and a percentage column with an indefinite width. Each x64
  mode matched 30,000 histories, 1,200,000 node checks, 531,023 callbacks
  and 10,091,111 listener visits. Repeat with late and disabled listeners.
  The first version missed state or calls in 768 histories and listener
  order or statistics in 8,700.
- [x] Exercise absolute children of reversed grids with
  [grid_direction.tower](../scaffolding/tests/flexbox/grid_direction.tower).
  Start in either direction. Repeat with inset edits and with a flex
  layout before the grid. Across all four settings each x64 mode
  matched 1,920 histories, 19,200 layouts and 48,000 node checks.
  The two axes can update different edges. Retain a published edge
  when the new placement leaves that edge alone.
- [x] Copy [authored lines and tracks](../scaffolding/tests/flexbox/grid_copy.tower)
  between clean nodes. Nine histories exercise 154 copies and 634 node
  checks. A fraction alone and the same fraction with an automatic
  minimum are equivalent. A zero-point minimum changes the style.
- [x] Compare [style defaults and teardown](../scaffolding/tests/flexbox/copy_release.tower).
  Check 28 copy histories and 112 layouts crossing both default shrink
  factors and explicit values. Nine teardown histories compare the
  order of dirtied notifications, the owner and the children that
  remain during recursive release.
- [x] Check [indexed grid edits](../scaffolding/tests/flexbox/grid_tracks.tower)
  and invalid fit-content limits for explicit and implicit rows and
  columns. Each mode on x64 and QEMU Arm64 matched 52 histories and
  888 visits. Bulk replacement and an indexed assignment can leave
  different repeats.
- [x] Sweep [auto-fill and auto-fit](../scaffolding/tests/flexbox/repeat_precision.tower)
  on both axes. At a width of 73 points, raising a one-point gutter
  by 16 binary32 steps moves the last cell from about 41 to 8. Cross
  two-group thresholds over 65 nearby gap values. Repeat with longer
  grids up to the 10,000-group cap. Each x64 mode matched 2,600 plus
  1,080 histories with 18,400 layouts and 55,200 node checks.
- [x] Copy a [content-box grid](../scaffolding/tests/flexbox/grid_test.tower)
  with a 25.6-point maximum, 8 points of padding and a repeated 12.8-point
  column. Adding the padding and subtracting it again in single precision
  leaves room for one column. The final cell stays at 8 after auto-fill.
- [x] Reuse the measured item in a 100% grid lane when its width
  changes from 100 to 99.99994. Its published top margin stays at
  12.5, but both positions use the new track width. Check both
  directions and a repeat in the [lane tests](../scaffolding/tests/flexbox/lane_test.tower).
- [x] Place the same child in two different columns. A 12.5% top margin
  gives a final top of 10 for columns of 40 and 80, and 5 when reversed.
  Compare both orders and equal widths on initial layout, cache reuse
  and a direction change. All nine layouts matched in both modes.
- [x] Vary the margins, padding, direction, measurement and width
  of [repeated lane items](../scaffolding/tests/flexbox/lane_slots.tower).
  Of 112 histories, 78 previously differed. Both x64 modes matched
  896 layouts, 1,792 node checks, 480 callbacks and 3,360 visits each.
  Pass the mode and then the seed to inspect a single history.
- [x] Keep the original percentage width when a row lane only assigns
  height. With 12.5% top padding on a 16-point label the reported
  padding is zero in an auto column and four in a 32-point column.
  The [portable test](../scaffolding/tests/flexbox/lane_test.tower)
  checks the padding, a logical margin and the number of cache hits.
- [x] Fit [a fixed sibling and a measured label](../scaffolding/tests/flexbox/fixed_peer.tower)
  in either order, including shared grid slots, wrapping columns and
  a row with a percentage maximum. Resize, change direction and dirty
  the label. In both x64 modes the original 1,184 failing histories
  fell to zero out of 5,120. Each mode compares 30,720 layouts, 125,952
  node observations, 48,248 C++ measurements and 260,444 event visits.
  Use seeds 155 and 156 to contrast a wrapping parent with a capped row.
- [x] Fit a wrapping column when the row supplies only one dimension.
  [Fixed peer](../scaffolding/tests/flexbox/fixed_peer.tower) with
  `--wrap` compares 5,120 histories, 30,720 layouts, 132,096 nodes,
  69,312 reference measurements and 250,248 visits per x64 mode.
  Both modes went from 1,600 failing histories to zero. Seed 19 keeps
  the height offer undefined. Seed 40 takes 62.5% of 17 once to get
  10.625. On seed 2960, step 4, a cached peer retains its earlier
  percentage margin when a fused width changes by one float step.
- [x] Keep the height and width offers of a capped row through shrink,
  stretch and non-stretch alignment. The same driver with `--cap`
  compares 3,456 histories, 20,736 layouts, 117,504 nodes, 39,252
  reference measurements and 309,534 visits per x64 mode. Both modes
  went from 1,764 failing histories to zero. Seed 948 has a loose row
  with a fixed sibling and a column capped at 62.5%. A separate
  80-history comparison verifies alignment through transparent groups.
  These counts overlap other drivers. The [portable checks](../scaffolding/library/flexbox/sizing_test.tower)
  exercise the height offer, line stretch, occupied width and resizing.
- [x] Keep a cached percentage margin when a new width is within the
  cache tolerance. Place each repeated slot using the current width.
  The two widths can differ by one float step. In both x64 modes the
  2,304 nearby-width histories match across 23,040 layouts, 69,120
  node observations, 15,164 reference measurements and 98,288 visits.
  The portable repeated-child regression distinguishes the published
  four-point margin from the slightly smaller placement offset.
- [x] Check [absolute descendants and percentage margins](../scaffolding/tests/flexbox/absolute_edges.tower)
  under constrained and unconstrained ancestors. Both x64 modes now
  match all 15,360 histories, 153,600 layouts and 583,680 node
  observations. In each mode 4,384 histories previously differed.
  The overlay can sit inside a static child with a different writing
  direction. Seed 5188 needs a 96-point basis despite the narrower
  final row. In seed 7200 the column width is initially indefinite
  and the in-flow child's percentage margin resolves to zero.
  The separate 16-history cache check covers 160 layouts and 736
  visits, including a width change of one binary32 step.
- [x] Combine [two shrinking measured columns](../scaffolding/tests/flexbox/dual_columns.tower)
  in a row. Alternate the child order and shrink factors, change the
  offered width and direction, and dirty just one label. Each x64 mode
  matched 384 histories, 2,304 layouts, 13,056 node observations,
  5,274 reference measurements and 43,240 visits. Previously 74
  histories differed. The [portable cases](../scaffolding/library/flexbox/sizing_test.tower)
  also check the first offer, which can use the row's exact height
  even when its final lines occupy a different height.
- [x] Apply the line and container limits independently when the
  minimum width exceeds the maximum. With a 120-point minimum and
  a 96-point maximum, a stretched label can use 15 points of margin
  and 81 points of width. In each x64 mode 2,016 histories with
  12,096 layouts matched. A further 160 measured controls check
  960 layouts including right-to-left placement and cache reuse.
- [x] Keep the first stretch in child order in a wrapping column
  with automatic widths. A ratio can transfer the measured height
  before final alignment. The [event tests](../scaffolding/tests/flexbox/events_test.tower)
  check both cross-size policies and the additional cached visit.
  The 72 adjacent-item, 48 mixed-sibling and 80 ratio histories
  matched in both x64 modes. These comparisons overlap.
- [x] Compare [repeated slots and measured siblings](../scaffolding/tests/flexbox/slot_directions.tower)
  across resizing, dirty labels, direction changes and cached repeats.
  In a 48 by 24 row with slots A, B, A, the second measurement
  of B already sees A at 30. The [portable cases](../scaffolding/tests/flexbox/children_test.tower)
  check this intermediate position and the pending layout flag.
  Seeds 1 through 1536 vary wrapping, direction, alignment, spacing
  and percentage limits. Seeds 1537 through 1620 combine ordinary
  columns with grids and aspect ratios. In each x64 mode, 622
  histories previously differed on 2,330 layouts. All 1,620 histories
  now match over 12,960 layouts, 70,944 node observations, 22,039
  measurement requests, 122,289 node reads during callbacks and
  210,079 visits. Each callback checks dirty and new-layout flags
  as well as geometry. Separate controls corrupt a saved coordinate,
  dirty flag and new-layout flag. This includes the original 96 histories.
- [x] Preserve the natural stretch order in a wrapped row even if
  both items fit on a single line. The [event checks](../scaffolding/tests/flexbox/events_test.tower)
  cover a cached empty child before a grid and a grid with ratio
  two. The grid measures its label with an undefined height,
  then at 11.5 and again at 31 after the sibling has laid out.
  A max-content basis also respects a definite main size before
  transferring a ratio, including 50% of a 56-point row.
- [x] Compare [nested lane containers in repeated lists](../scaffolding/tests/flexbox/inner_slots.tower).
  A lane panel holds two measured labels and can repeat the first.
  A row or an outer set of lanes holds the panel and a measured peer.
  Compare AB, ABA, AAB and BAA, with and without rounding, on cold
  layout, repeats, resizes, two dirty edits and a direction change.
  In both x64 modes the 32 histories originally differed in callback
  reads or visits. Six of 256 layouts also had incorrect geometry.
  The corrected version matches 1,280 final node observations, 480
  measurements, 3,104 visits and 2,400 callback snapshots per mode.
  The [three-node regression](../scaffolding/tests/flexbox/children_test.tower)
  places a repeated box at 12 after a shorter measured sibling.
  Resolve logical margins at the first intrinsic lane width query.
  The 3,840 [lane offer histories](../scaffolding/tests/flexbox/lane_queries.tower)
  cover both direct labels and nested labels.
- [x] Toggle the attached panel configuration in the same 32 histories.
  The two extra requests keep the root cached. A sibling edit exposes
  the disabled feature. A wider RTL layout exposes the re-enable.
  With lanes disabled the panel takes the ordinary column path. In
  seed 6 its labels must finish their stretch before the measured
  sibling. In seeds 5 and 21 the row fits. Its overflow comes from
  the exact fit before layout changes the column’s overflow. The
  next callback can read this flag before placement. Both x64 modes
  matched 320 layouts, 1,600 final node states, 614 measurements,
  3,626 visits and 3,070 callback-time node observations. Skipping
  the re-enable changes both configuration and geometry.
- [x] Read one label’s percentage margin from another label’s
  [measurement callback](../scaffolding/tests/flexbox/inner_slots.tower).
  With slots A, B, A, dirty B and retain both offers for A. Stack
  advancement uses the current lane width. B reads A’s edges from
  the last actual measurement. The [three-node test](../scaffolding/tests/flexbox/children_test.tower)
  observes 1.71875 points, giving B height 15 instead of 5. Changing
  track widths, edit timing, slot order, direction and scale exposed
  72 failing histories of 128 per x64 mode on 49ffd538. Restoring the
  measured edges after stacking left two histories with incorrect
  callback reads after a direct layout hit. Both paths now agree on
  1,024 layouts, 5,120 final nodes, 1,999 measurements, 13,726 visits
  and 9,995 node observations at measurement start per mode.
- [x] Exercise the same [sibling reads](../scaffolding/tests/flexbox/children_test.tower)
  in an ordinary grid and a flex row. In an automatic grid row with
  columns 8, 10 and 14, the repeated first label contributes one
  point of margin to the first cell. On a cached retry the middle
  label sees 1.75. Its height and the row height become 15. In a
  flex row, increase width 22 by one binary32 step. The cached label
  still exposes 2.75. Widen to 24 and it exposes 3. Preserve these
  reads while resolving percentages against the current width for
  line breaks, free space and placement. Both x64 modes matched C++
  on four grid histories and the row history, including the cold
  layout, the clean repeat, stretch and distinct-child controls.
- [x] Give the second label a fixed width so that it reads its
  sibling during line fit. [The row regression](../scaffolding/tests/flexbox/children_test.tower)
  checks start and stretch alignment, including a second offer at
  the same width. Use current margins when constructing the natural
  wrapped offer and positioning the child. A cache hit preserves
  the measured edges for callbacks. The eight layouts and 24 node
  observations matched the C++ reference per mode. The resize and
  scale windows below exercise different widths for those two roles.
- [x] Reuse a measured column in 80 and 8 point slots. The
  [two-label case](../scaffolding/tests/flexbox/children_test.tower)
  checks that the narrow slot charges one point of top padding
  even when the last measurement exposed ten. A cold panel measures
  16 by 14. Changing the first label gives 12 by 13. Each x64 mode
  matched C++ on 896 histories with 8,960 layouts and 128 smaller
  histories with 256 layouts. The sibling histories also appear
  in the custom corpus.
- [ ] Extend interrupted callbacks to more lines and arbitrary failures.
  A Linux x64 diagnostic stopped at the third baseline in final
  alignment. Both sides retained provisional tops 7.5 and 31.
  A retry produced 8 and 16. The unchanged repeat made no baseline
  calls. This checks one native logic error and retained state.
  Java callback exceptions and general rollback remain open.
- [x] Resolve [near ties across lanes](../scaffolding/tests/flexbox/lane_ties.tower).
  Three positions can each be close to the next while the first and
  last are too far apart to tie. Select in cursor order relative to
  the global minimum. Both x64 modes matched 768 histories, 3,840
  layouts and 28,800 node checks on rows and columns.
- [x] Add padding and border to the lane origin before resolving the
  [item offset](../scaffolding/tests/flexbox/lane_offsets.tower).
  With a first track 8,192 points wide, start padding 0.25048828125
  and item margin 0.2490234375, the left edge is 8192.4990234375.
  Adding padding last changed it to 8192.5 and moved it one pixel.
  Check seed 1 for tracks and 65 for the stacking axis. Both x64
  modes match all 80 histories at scales zero and one, with 160
  layouts and 432 node observations per mode.
- [x] Compare [signed lane positions](../scaffolding/tests/flexbox/lane_margins.tower)
  across two to five tracks with gaps, leading and trailing margins,
  automatic and fixed items, spans, edits, replays and RTL. A ten-point
  child with a −15 trailing margin can place the next item at −5.
  Changing the margin to −10 makes the cursor decide a tie at zero.
  In each arithmetic mode on Linux x64 and QEMU Arm64, 2,864 of 4,096
  histories failed before the fix. All 24,576 layouts and 129,024 node
  comparisons per configuration now match. Run `lane_margins 129` for
  the automatic-placement regression.
- [x] Clear a [named area](../scaffolding/tests/flexbox/grid_area.tower)
  with and without an explicit line beneath it. Check both directions,
  empty and null names, the previous rectangle and dirtied callbacks.
  Each x64 mode matched 44 writes, 44 layouts, 176 node checks and
  72 notifications.
- [x] Compare [public names](../scaffolding/tests/flexbox/enum_labels.tower)
  for all 21 enum families, including sparse errata codes, grid
  keywords and out-of-range values. Each x64 mode matched 110
  named codes and 173,182 unknown results.
- [x] Vary [track responses](../scaffolding/tests/flexbox/track_responses.tower)
  on three measured cells with a spanning item. Change all three
  responses, resize, reverse direction and undo in reverse notification
  order. Cross ten column choices on each side with four row pairs,
  placement, constraints, overflow and explicit minimums. Each x64
  mode matched 19,200 histories, 134,400 layouts, 691,200 node checks,
  502,091 callbacks and 1,656,396 ordered visits. A fixed minimum can
  still have an intrinsic growth limit. A fit-content cap can limit
  growth while leaving an automatic content minimum above it.
- [x] Compare [overlapping spans](../scaffolding/tests/flexbox/span_intrinsic.tower)
  across three or more tracks. Change three measured responses, resize,
  reverse direction and undo. An unresolved percentage minimum replaces
  the automatic minimum. A cached margin can survive a change of area.
  Allocate growth in track order and account for overlapping intrinsic
  floors before giving the remaining space to flexible tracks.
  The three single-axis variants and their `--cross` counterparts on
  both axes cover 36,864 histories and 294,912 layouts per x64 mode.
  The two-axis cases originally failed in 438 histories.
  In seed 75 at step 3 a measured item retained earlier margins.
  Place it using margins resolved against the current area, preserving
  the published cache entry. This fixed 32 histories with `--edges`
  and 25 with `--cross --edges` in each mode. All six profiles now
  match 3,391,488 node checks and 13,243,928 visits per mode.
- [x] Compare [fractional spans](../scaffolding/tests/flexbox/weighted_spans.tower)
  across both axes, three scales, reversed ranges, changes of direction
  and two definite sizes. A 40-point item spanning auto and 0fr gives
  all 40 points to the fractional track. A fixed seven-point minimum
  with a 1fr maximum can still grow to 40. Test the raw binary32 start
  of the second track when five points are split 1fr to 2fr. With
  tracks of 0.2fr, 0.3fr and 0.5fr, a 60-point item over the first
  two gives them floors of 24 and 36. Only 18 points go to the last
  track. This also checks the generated Taffy case in all three
  readers. Empty cells use the placed track constraints for measurement.
  Check that row sizing makes no extra width query for an empty leaf
  without an aspect ratio. Each x64 mode matched 1,440 histories,
  8,640 layouts, 25,920 node checks and 42,000 visits.
- [x] Exercise [three nested grids](../scaffolding/tests/flexbox/grid_cascade.tower)
  with implicit tracks, five measured labels, direction changes and a
  temporary second explicit track. Of 4,096 histories, 384 originally
  differed in measurement offers and 192 also differed in node state.
  Each x64 mode now matches 40,960 layouts, 458,752 node observations,
  254,955 calls and 3,273,782 visits.
- [x] Reduce the failure to [a single occupied track](../scaffolding/tests/flexbox/grid_single_fraction.tower)
  and an empty 1fr sibling. A 13.25-point label in a row with a 7.5-point
  minimum and 0.5fr maximum leaves the grid 15.75 points high including
  the gap. Once all the flexible tracks in an item's area reach their
  minimum, leftover demand can still size a track outside the area.
  Compare 256 combinations of weights, sizes, axes, gaps and callbacks.
- [x] Replay 16,384 nested grid histories with fractional factors and
  exact restoration of edited label sizes using `grid_cascade --subpixel`.
  Each x64 mode originally failed 4,449 histories. The amended track
  minimum and factor sum match 163,840 layouts, 1,835,008 node states,
  1,159,271 calls and 17,191,542 visits. In 640 two-node cases with
  `grid_single_fraction --subpixel`, 84 originally failed. At 1.5×
  scale the 1,539-point label in a 0.7fr row now produces 2,308
  physical pixels and three callbacks, matching Yoga.
- [x] Compare [leftover track space](../scaffolding/tests/flexbox/track_residual.tower)
  in 2,848 layouts per mode. A rounded equal share can leave a small
  positive remainder even without hitting a track maximum. Repeat
  the distribution when it makes progress. The direct arithmetic
  checks include subnormals, the tolerance boundary and huge offers.
- [x] Resolve [grid placement](../scaffolding/tests/flexbox/grid_bidi.tower)
  using the parent's direction while reporting margins in the child's
  direction. A 10-point right-to-left child with start and end margins
  of 7 and 2 now lands at 7 in a left-to-right cell. Check 3,072
  histories with direction changes in grids and lanes, plus 92,160
  [alignment and bound histories](../scaffolding/tests/flexbox/grid_limits.tower).
  These compare 53,760 and 1,612,800 node states per arithmetic mode.
- [x] Run `grid_bidi --from-flex` with each initial flex axis. A grid
  or lane sets left and top while the item retains the other two
  edges. In seeds 1 and 769 the item keeps right 7 and bottom 3.25.
  In seed 2 the LTR column puts a 10-point RTL child at x=90
  before switching to grid. The old placement put it at zero.
  Matched 12,288 histories, 98,304 layouts and 276,480 observations
  per mode. Each history exposed a difference on `49244912`.
- [x] Compare [large lists, templates and implicit placement](../scaffolding/tests/flexbox/large_tracks.tower)
  above and below 1,048,576 tracks on both axes. One new implicit track
  past that count starts at 2,097,154 with a three-point first track,
  one-point automatic tracks and one-point gaps. Include shrinking and
  regrowing an authored list, then repeat the layout without edits.
  The 32 histories matched 112 layouts and 384 node observations per
  x64 mode. On 49ffd538 six count changes failed and two layouts trapped.
- [x] Resize [auto-fill groups](../scaffolding/tests/flexbox/large_repeat.tower)
  across the old limit. Repeat 105 tracks with an optional 45-track
  prefix and a trailing seven-point track. Test 10,001 requested groups
  against the 10,000-group limit. The four histories matched 24 layouts
  and 192 node observations per mode, through 1,050,046 tracks. Run
  these two native drivers one axis at a time outside the portable suite.
- [x] Compare [fractional grid tracks](../scaffolding/tests/flexbox/grid_fractional.tower)
  across 1,536 histories per mode, including 5,536 callbacks and
  40,160 visits. Keep the initial offer and the later track size
  separate when deciding whether intrinsic measurements can be reused.
- [x] Compare [lane queries](../scaffolding/tests/flexbox/lane_queries.tower)
  with flat items and with measured grandchildren. The two groups
  each have 1,920 histories. They check 120,960 node states and
  61,546 callback entries together in each arithmetic mode. Measure
  the stack before publishing the final layouts of its children.
- [x] Compare [lane spans](../scaffolding/tests/flexbox/lane_spans.tower)
  with one or three items, both directly measured and nested. Cover
  fixed and automatic placement, repeated lanes, percentage gaps,
  aspect ratios and an indefinite stacking axis. Across 6,144 histories
  per mode, check 36,864 layouts, 147,456 node states, 54,896 callback
  entries and 371,516 visits. The [three-node regression](../scaffolding/tests/flexbox/lane_test.tower)
  catches an extra cached measurement and a lost 22-point height cap.
- [x] Measure a [nested lane stack](../scaffolding/tests/flexbox/lane_descendants.tower)
  inside lanes, a regular grid or a flex parent. Include one or two
  tracks, both axes, a sibling, direction changes, repeat requests and
  an edited grandchild. Per Linux x64 sizing mode, 12,800 histories
  matched 89,600 layouts, 358,400 node checks, 140,014 callback entries
  and 1,385,004 visits. Seed `1105` needs two 8.5-point grandchildren.
  Reusing an earlier height of 9 moves the next sibling. With
  `--start --one 5`, resizing the offered width must invalidate the
  fitted lane even when its own measured width stays the same.
- [x] Compare [transparent wrappers](../scaffolding/tests/flexbox/lane_wrappers.tower)
  inside a measured child. Read the wrapper, child and grandchild during
  the sibling callback on a cold layout and after dirtying both leaves.
  Four histories with three passes check 60 final node states. These
  alone missed eight differences in the callback-time observations.
- [x] Interrupt lane panels under lanes and regular grids in the
  [JVM driver](../scaffolding/tests/flexbox/java_getters.tower).
  All 224 histories matched, including a throw in a later item, retry
  and a callback-free cached repeat. The earlier library failed 152.
- [x] Compare [regular grids in lanes](../scaffolding/tests/flexbox/lane_grid.tower)
  across both axes, two grid depths, percentage and fixed offers, scale
  edits, spanning labels and mixed min/max tracks. Each Linux x64 mode
  matched 3,840 histories, 46,080 layouts, 188,928 node checks, 78,720
  checks before layout, 67,220 callback entries and 835,524 visits.
  The previous version differed on 1,302 histories. Of those, 262
  differed only in the event trace. Run seed `3` to see a 16-point grid
  keep its width as the lane changes from 60 to 24 points. Seed `243`
  also needs the percentage pass after a width clamp.
- [x] Interrupt a [measurement inside a grid](../scaffolding/tests/flexbox/events_test.tower)
  during final placement in a lane. Changing to RTL then retrying
  can reuse the completed grid preview. Restoring LTR cannot. Run
  [the native retry comparison](flexbox-bindings.md#events-during-interrupted-layouts)
  with `--inner-grid` for 132 events, 30 snapshots and 810 edge reads.
- [x] Align a [half-height panel beside an icon](../scaffolding/tests/flexbox/grid_test.tower).
  Its label contributes a baseline of 4 against the icon's 12. In a
  fixed row the panel moves down 8 points. A percentage row can join
  on the second sizing pass. An auto row anywhere in the span
  prevents participation. Repeat the layout without another callback.
- [x] Interrupt a [two-column grid](../scaffolding/tests/flexbox/shared_retry.tower)
  while its spanning panel reads a nested label's baseline. Check the
  failed layout, the retry and the repeat with and without a parent.
  The original and attempted widths resolve different start padding.
- [x] Change scale between 1 and 2 on a grid and a row with a
  [half-width label](../scaffolding/tests/flexbox/events_test.tower).
  Check the measurement before placement, both cached visits and the
  number and order of baseline calls at each scale. A grid capped at
  60 gets two baseline calls per fresh pass. Under a 144 by 40 owner,
  max-content on both axes keeps the full owner size and a row's
  label is 72 points wide.
- [x] Apply a percentage maximum to the first of two growing items.
  The row measures 200 before allocating 40 and 160. Changing the
  maximum from 20% to 30% moves the split to 60 and 140. Unchanged
  layouts reuse both the measurement and placement.
- [x] Read a [sibling's position](../scaffolding/library/flexbox/errors_test.tower)
  from a baseline callback. A completed label in a grid panel is
  already at (7, 3). In a reverse-wrapped RTL row, a sibling's
  provisional top changes from 0 to 32 to 7. Its final position
  is (84, 28). Check all four edges before and after alignment.
- [x] Read [two wrapped lines](../scaffolding/library/flexbox/errors_test.tower)
  from the last child's baseline. The first line can contain no
  baseline items. Vary five alignments, direction, row reversal and
  wrap reversal. Compare 360 child snapshots during 120 calls and
  all 160 final nodes. The final positions alone missed 32 failures.
- [x] Change scale during a [failed grid resize](../scaffolding/library/flexbox/errors_test.tower).
  Restore the previous width and scale together. Compare the callback
  count, the last attempted padding and overflow. Repeat with a fixed
  scale to distinguish a hit on the old layout from a fresh calculation.
- [x] Hide a [tile beside measured text](../scaffolding/tests/flexbox/events_test.tower)
  in a grid, a lane and a flex column. Grid text sees the previous
  widths of 28 and 20 while an absolute badge sees zeros. In flex
  the text sees zeros too. The hidden tile's dirty and publication
  flags change with its dimensions. Check the cached repeat. All
  nine layouts and 45 node observations now match C++ on Linux x64.
- [x] Compare [edited nested grid baselines](../scaffolding/tests/flexbox/grid_baseline_edits.tower)
  in eight blocks of 1,024 histories. Hide an item while changing a
  sibling's span, edit the measured text, reverse the grid, restore it
  and move its ancestor. Include negative CSS order, ties, a reference
  child, fallback when no label aligns to a baseline, fixed height
  and maximum height. Each run checked 81,920 layouts, 983,040 node
  observations, 177,296 measurements and 544,256 baseline calls.
  Listeners starting immediately, starting at pass 2 and staying off
  observed 4,944,768, 4,208,000 and zero visits. Results agreed on
  Linux x64 and QEMU Arm64 in both arithmetic modes. Swapping two
  baseline ordinals broke all 8,192 histories without changing a box.
  Seed `7185` keeps a published width of 49.25. Its baseline callback
  sees the most recent measured width of 47.5 through a cached parent.
- [x] Repeat with `--wrapper`, `--lanes` and `--wrapper --lanes`.
  For each shape run the same 8,192 histories. A transparent wrapper
  adds one node and brings the count to 1,146,880 node checks. Follow
  transparent ancestors when finding the containing grid. The inner
  panel can also use grid lanes. Preserve its chosen baseline before
  lane placement. In `--lanes 1025` the outer grid measures 14.75
  high and the sibling starts at 1.75. Using the full panel height
  instead produced 17.5 and 4.5. In each lane run with the listener
  enabled from the start, compare 210,272 measurements, 118,784
  baseline calls and 4,381,056 visits.
- [x] Run [clone_visits](../scaffolding/tests/flexbox/clone_visits.tower)
  with `--grid`. The 128 histories compare 1,152 layouts, 21,120 node
  observations, 512 clone requests and 2,584 measure calls per mode.
  In 320 layouts two counted children coexisted with three measured
  participants. Moving the display change from the clone callback to
  the attached child changes the count and callback order. Seed `2`
  restores the count before the stale 90.5-point box is finally cleared.
- [x] Repeat each of the four shapes with `--levels` for three panels
  and `--row` for a flex row between the grids. Edit sibling order,
  span, text height and the middle panel's maximum height. In each
  plain three-grid run, check 1,310,720 node states and 1,234,304
  baseline calls. The row variant has 1,525,184 baseline calls.
  In `--row 137` the old result on pass 2 was 26.75 instead of 37.75.
  The [five-node regression](../scaffolding/tests/flexbox/grid_test.tower)
  isolates the cause. In an 84-point grid, the 35% track makes the
  first label wrap. Resolve the width before fixing the row height.
  Both the row and its parent must grow from the old 15 to 20.
- [x] Resize the viewport alone with `--window` after the shape flags.
  Include fractional changes, a narrow width, a wide width, a height
  change and two returns to the original size. Compare each original
  and restored rectangle, including its visibility, against the same
  C++ history. The old solver differed in 112 of 8,192 histories in
  each of `--row` and `--row --wrapper`. In `--row --window 6162`,
  pass 4 inherits a label top of 0.5 from the previous publication.
  Using 0.75 produced a raw height of 46.25 instead of 46.5.
  A [four-node regression](../scaffolding/tests/flexbox/grid_test.tower)
  covers both a grid and a column at scale one. A wider window takes
  the displayed row height from 46 to 47. The column must also keep
  its leaf's consumed layout flag clear.
- [x] Check the [baseline event stream](../scaffolding/tests/flexbox/visit_trace.tower)
  for synchronous, nonrecursive callbacks. Match each pair's node,
  preceding visits and completed measurements, order among ties and
  count at layout end. The grid driver checks the active node from
  inside each observed callback. A late listener sees passes 2–9.
  With no Tower listener, compare boxes, state and calls only.
  In `event_minimum --markers` detect a displaced visit in case 1,
  an incorrect end node in case 3 and a displaced measurement in
  case 4. All eight cases retain identical geometry.
- [x] Compare the [shared three-panel scene](../scaffolding/tests/flexbox/shared_grids.tower)
  in a shallow copy and directly with `--original`. Repeat both
  with `--row` for a flex row between two grids. Edit an original
  height, then change the copy's order, span and height. Visit both
  roots through direction changes, resize and restoration. Infer
  baselines from fixed boxes. Across the four runs, 8,192 histories
  matched in 86,016 layouts and 1,958,720 node observations per mode.
  Check screen positions by following each displayed path, including
  any still-shared child. A wrong layout flag on the untouched root
  failed all 64 controls in each copied shape with unchanged geometry.
- [x] Repeat those four [panel comparisons](../scaffolding/tests/flexbox/shared_grids.tower)
  with `--text`. Five labels measure the offered space, wrap to
  two lines and supply baseline positions. Preserve the context
  of shared labels. Install a new context on the edited node and
  explicitly mark it dirty. Each target and arithmetic mode matched
  8,192 histories, 86,016 layouts, 1,958,400 node observations,
  364,080 measurements and 2,109,536 baseline calls.
- [x] Keep the original and two shallow copies alive together with
  `--versions`. Edit the two copies independently, revisit the
  original and check each displayed path at every step. Across a
  grid or a row in the middle, 4,096 histories matched with 67,584
  layouts, 2,851,328 node observations, 221,008 measurements and
  1,348,096 baseline calls. The `--swap` control exchanges only the
  ordinals of the first available pair of baselines after the initial
  step. Require 64 failing histories and 128 differences for each of
  the six measured scenes. A cached step can have no baseline calls.
- [x] With `--versions --chain`, clone the edited copy while it
  owns the measured label. Verify that neither survivor still borrows
  from the original before freeing it. The two copies still share the
  edited label in all 4,096 histories. Edit the younger copy, resize
  both and restore the older text. Per target and mode, 67,584 layouts
  matched at 2,075,136 node observations and 1,097,728 displayed
  positions, with 207,776 measurements and 1,382,848 baseline calls.
  After retirement, changing an acknowledgment on the older copy or
  swapping two baseline ordinals must fail all 64 control histories
  per shape. Releasing a source with outstanding borrows is outside
  this test.
- [x] Check [grid alignment at pixel midpoints](../scaffolding/tests/flexbox/grid_offsets.tower).
  With four equal columns and a 0.8-point gap, rounding the sum of
  track sizes leaves a small negative remainder. Applying it to the
  quarter-point inset in `grid_offsets 1` loses a pixel at scale two.
  Ignore remainders within the grid alignment tolerance, add the
  inset before the track offset and apply the margin before aligning
  the item. Cases 15309 and 67599 distinguish the last two additions
  without snapping. In each x64 arithmetic mode the number of failing
  trees fell from 15,219 to zero out of 262,144.
- [x] Distinguish a [stretch length in a nested grid](../scaffolding/tests/flexbox/nested_tracks.tower)
  from stretch alignment. In `nested_tracks 1`, a start-aligned panel
  in a 100-point cell fits its 20-point and 10-point tracks. The dot
  starts at 20. Stretch alignment moves the dot to 90 unless an auto
  margin absorbs the space. Test both axes, growth limits, percentages,
  ratios and equal minimum and maximum sizes. Both x64 modes went from
  2,664 failing trees to zero out of 16,384.
- [x] Size [overlapping fractional tracks](../scaffolding/tests/flexbox/crossing_tracks.tower)
  with three crossing items and four empty cells exposing the track
  boundaries. Change the offer, direction and gap, then return to the
  original constraints. Check every node after seven layouts and
  immediately after each gap edit. Per x64 mode, 131,072 histories,
  917,504 layouts and 8,388,608 node comparisons matched. For all
  three programs pass one seed for details or two for an inclusive range.
- [x] Extend overlapping spans to three levels with `shared_grids --spans`.
  Copy zero through three descendants before editing the original.
  Vary direction, scale, track weights, percentage caps, absolute
  siblings, gaps, span and visibility. Check both trees before and
  after every layout, including the one-to-one mapping between Tower
  IDs and live C++ nodes. Across 8,192 histories the old solver had
  3,072 differences by history. All 77,824 layouts, 2,064,384 node
  states and 1,060,864 screen positions matched after preserving the
  trailing edges. Seed 1281 keeps right 2.75 and bottom 1.25.
- [x] Run [numeric_layout.tower](../scaffolding/tests/flexbox/numeric_layout.tower)
  on the pinned numerical entry point. Compare authored inputs, the
  tree and every node before the C++ tree is released. The default
  5,292 cases cover four directions, 0 through 20 children, paths up
  to 21 edges, negative lengths and finite values whose sum overflows.
  The default run matched 302,389 visits per mode on x64 and emulated
  Arm64. Extending x64 to seeds 1 through 65,536 and the final 5,292
  unsigned seeds gave 70,828 distinct entries and 3,981,565 visits
  per mode, including the default set. The reductions cover a zero offer with
  and without scrolling, a measurement that must leave descendant
  overflow unpublished, infinite totals, and fractional gaps.
- [x] Check [absolute_events.tower](../scaffolding/tests/flexbox/absolute_events.tower)
  against the original C++ event publisher. Exercise 608 absolute
  configurations and 32 in-flow controls with and without listeners.
  The seven passes cover repeated layout, changed space, direction
  and stale measurements. Each x64 mode matched 8,960 passes. Check
  node state and callbacks throughout, then compare ordered visits,
  counts, cache use and measurement reasons when listening.
- [x] Use `--boxes` to check absolute aspect ratios and automatic grid sizes
  at initial layout, cache hits and resizes. A 100-point width with a
  60-point maximum and an aspect ratio of two gives a 60 by 50 box.
  A grid can need a measurement visit even if both of its tracks have
  fixed sizes. Each x64 mode matched 8,960 layouts, 19,712 node
  observations, 256 native callback calls and 12,592 observed visits.
- [x] Run the same program with `--empty`, `--flow` and `--sibling`,
  with and without `--stretch`. Run all seven matrices again with
  `--late` to attach the listener on the third pass. Each history has
  a second execution with no listener. Compare both native streams
  throughout, including callback order across siblings. Check that
  a fixed child gets its layout before the next stretch measurement.
  A minimum can enlarge a box while leaving the offer unchanged.
  A maximum can make two offers equivalent. Repeat all 14 runs with
  `--ltr` and `--rtl` on the children. Even with a fixed direction,
  the parent's direction determines cache validity and absolute
  inline insets. Each x64 mode matched 376,320 passes across these 42
  runs, including the original absolute matrix. They checked 860,160
  nodes, 170,112 measurement calls and 528,000 ordered visits.
- [x] Compare [columns with measured leaves](../scaffolding/tests/flexbox/nested_visits.tower)
  in a row using all combinations of `--one`, `--thin`, `--nowrap`
  and `--late`. The 512 seeds per combination cover gaps, reverse
  wrapping, fractional widths, flexible items, direction changes,
  resizing and dirty callbacks. Each x64 mode matched 163,840 passes,
  778,240 node checks, 256,064 measurement calls and 621,720 ordered
  visits under observation. A column with children 30 by 38 and
  22 by 43 wraps at height 72 and fits one column at 104.
- [x] Check the first measurement of a child with width 40 and minimum
  width 70. It sees 40 and its final box is 70. Check the exact bits
  of the offer when a percentage maximum includes fractional space.
- [x] Exercise a growing, baseline-aligned leaf at widths 100, 150
  and 100. Measure the final height when fitting the line. On return
  to width 100 the basis is cached and a fresh layout callback runs.
- [x] Compare [automatic roots](../scaffolding/tests/flexbox/root_limits.tower)
  with limits on one or both axes. Exercise empty roots, measured
  roots, fixed and measured children, content boxes, percentage
  limits, margins, resizing, RTL and two compatibility policies.
  Each x64 mode matched 2,048 histories, 10,240 passes, 15,360
  node checks and 3,432 calls. The listener now checks every visit,
  counter and callback payload. Previously 448 histories diverged.
- [x] Exercise [measured root responses](../scaffolding/tests/flexbox/root_responses.tower)
  under finite offers and exact sizes, including a return to an
  earlier constraint. Compare the calls independently of the emitted
  events. Per x64 mode, 32,768 histories matched 327,680 node checks,
  129,600 measurement calls and 129,592 event pairs across 163,840 layouts.
- [x] Compare [alignment during resize](../scaffolding/tests/flexbox/resize_trace.tower)
  with the native event stream. The inherited and explicit choices
  matched 384 and 1,536 histories respectively, with 52,608 node
  checks in total per x64 mode. To inspect one seed, pass 1 for the
  inherited group or 2 for the explicit group followed by the seed.
- [x] Vary the containing block, axes, percentage margins and
  [absolute offsets](../scaffolding/tests/flexbox/trailing.tower).
  Check the initial edge offer as well as the final layout through a
  static panel. All 2,048 histories matched 73,728 node checks in
  each x64 mode. The direct reductions keep seeds 257, 267 and 513.
- [x] Exercise [column wrapping](../scaffolding/tests/flexbox/wrap_controls.tower)
  and [percentage heights](../scaffolding/tests/flexbox/wrap_percent.tower)
  during resize. All 64 and 128 histories matched, respectively,
  with 5,088 node checks per x64 mode. Also check both directions
  with [implicit grid tracks](../scaffolding/tests/flexbox/implicit.tower)
  before and after the explicit grid.
- [x] Walk [fractional lines](../scaffolding/tests/flexbox/fractional_lines.tower)
  in both directions. Check raw and rounded bounds and overflow
  before and after editing the first child. A leading inset affects
  rounding as the cursor advances. Reuse the order of line collection
  to budget gaps. Each x64 mode matched 65,536 histories and 1,310,040
  node checks. Seeds 1 and 2 preserve the two-child reductions.
- [x] Exercise a [growing column](../scaffolding/tests/flexbox/column_growth.tower)
  with a percentage child, fractional insets and a changing height.
  Preserve the finite offer while the basis is measured. Start
  stretch from the measured size even when the requested size is a
  float step away. Each x64 mode matched 23,400 histories and 351,000
  node checks. Direct tests keep seeds 6 and 65.
- [x] Repeat all 16 column runs with `nested_visits --configs`.
  Change a shared policy in place and replace it with an equivalent
  policy before layout. Keep the cached results and adopt the new
  keys. Per x64 mode, 311,296 passes matched 1,478,656 node checks,
  397,504 measurement calls and 1,159,720 ordered visits.
- [x] Compare [three live branches](../scaffolding/tests/flexbox/clone_visits.tower)
  under custom cloning, policy changes and edits to shared children.
  Each x64 mode matched 4,096 histories, 36,864 layouts, 363,488 node
  observations, 24,064 clone callbacks, 39,010 measurements and
  192,702 ordered visits. Late attachment compared 73,454 visits.
  Check both branches and the original without a listener too.
- [x] Change an absolute child's display during cloning or while it is
  shared. In [the small regression](../scaffolding/tests/flexbox/children_test.tower)
  the borrowed panel keeps its 26 by 38 box and stays dirty without a
  new layout. [The display comparison](../scaffolding/tests/flexbox/clone_display.tower)
  checks 1,024 histories, 6,144 layouts and 72,264 node observations.
  It covers style copies, direct edits, clone callbacks, removal and
  reattachment. Run `clone_visits --absolute-contents` too. Each mode
  matched 512 histories, 4,608 layouts and 99,840 node observations
  with 21,184 visits, 7,424 with late attachment and zero with no
  listener. Leaving the Tower clone opaque must fail all 512 histories.
- [x] Fit [direct children of shallow copies](../scaffolding/tests/flexbox/shared_boxes.tower)
  with point and percentage limits. When a shared child becomes
  transparent, the original skips it during basis measurement. A copy
  made before this edit can still place it as a direct child. Keep
  both previously processed lengths. Resolve the cross dimension
  against the new owner even after a change of axis. The current
  style and the last clipped request can both give the wrong answer.
  Apply reverse trailing offsets to the flattened descendants.
  Exercise 4,096 histories across four axes, both directions,
  initial and retained layouts, three resizes, repeats, restoration,
  axis changes, overlapping physical and logical margins and edits
  through the original. Each arithmetic policy on Linux x64 and
  emulated Arm64 matched 51,200 layouts and 265,216 node observations.
- [x] Repeat with `shared_boxes --ordinary` to keep the panel visible.
  The same 4,096 histories matched 51,200 layouts and 264,736 node
  observations in each configuration. A panel capped at 42 by 42 can
  keep its leaf shared across a resize from 80 by 76 to 100 by 100.
  The copy acquires its own leaf when narrowed to 27. A change of
  owner size can still invalidate a percentage maximum.
- [x] Check the [three-node RTL panel](../scaffolding/tests/flexbox/resize_axes.tower).
  The low 11 bits select which earlier steps precede a final resize.
  Bit 11 selects a point or percentage maximum. Mask 533 keeps five
  layouts. Changing the narrow column to a row must preserve the
  ten-point measurement. The last wide layout clears the panel's
  overflow but retains the root's. Across 4,096 histories per target
  and arithmetic mode, 26,624 layouts, 79,872 node observations and
  128,680 native visits agreed. Each node check includes raw and
  rounded geometry, overflow, direction and publication state.
- [x] Compare [automatic margins on three buttons](../scaffolding/tests/flexbox/auto_lines.tower)
  across wrap, reverse wrap and `--nowrap`. Change alignment,
  direction, which margin is automatic and the offered size. Each
  of the two runs covers 65,536 histories, 524,288 layouts and
  2,621,440 node states per mode. The old solver failed 47,232
  wrapped and 14,720 single-line histories. All now match.
  In seed 1 the next button wraps but still claims half of the
  first line's 20 free points. Count claims using the incoming
  direction and distribute space using the resolved container
  direction. Seed 8787 distinguishes those directions. Seed 8721
  even exposes an automatic edge with zero claims. At scale zero
  the last item's left and right positions are negative and positive
  infinity in both engines. The four small tests in
  [distribution](../scaffolding/tests/flexbox/distribution_test.tower)
  and [children](../scaffolding/tests/flexbox/children_test.tower)
  cover these rules and the switch to grids and lanes.
- [x] In [mixed siblings](../scaffolding/tests/flexbox/mixed_siblings.tower)
  place a capped panel next to two boxes. Change its order and axis,
  grow the trailing box, wrap and center the line, switch direction,
  mix logical and physical margins, and repeat narrower offers. Check a
  shallow copy with and without an initial layout, then the same
  edits directly on the original. Every configuration on x64 and
  emulated Arm64 matched 8,192 histories, 77,824 layouts and 617,344
  node observations. Masks 0 through 4,095 operate on a copy. Add
  4,096 to operate directly on the root. Pass one mask to see the
  differences for that history. The first 4,096 had 2,176 differing
  histories before the fix. The direct half was added afterward.
  Six small examples in the children tests check the sibling's
  position, both wrapping directions, overflow, sharing and reuse.
- [x] Give [a panel in a shallow copy](../scaffolding/tests/flexbox/shared_caps.tower)
  a maximum on the main axis alone or on both axes. Keep it visible
  or make it transparent through the source. Vary axis, order, sibling
  count, margins, gap, earlier layout, point or percentage limits,
  alignment, wrapping and a direction change. On a resize a point
  cap can keep the effective offer unchanged. In that case a cached
  panel can still share its leaf. Wrapped alignment replaces the old
  leading cross position. Reverse wrapping reflects the live flattened
  child, including when its own panel is cached.
  All 24 profiles on Linux x64 and emulated Arm64 matched 98,304
  histories, 344,064 layouts and 3,782,400 node observations per
  arithmetic mode. Seed 3 checks widths 42, 21 and 42 with a single
  percentage limit. Use `--wrap 2062` for a stale 66-point left edge
  and `--both --reverse --start 33` for the cached child's top offsets
  of 88, 68 and 88. Moving the trailing box by one point must fail
  all 64 control histories.
- [x] Check [4,096 capped snapshots](../scaffolding/tests/flexbox/shared_bounds.tower)
  against Yoga on Linux x64. All 59,392 node observations matched.
  Centering and end alignment can leave the rounded size undefined
  even though a cap determines the raw size. In seed 3697 the RTL
  leaf moves from 101 to 86 when its padded owner shrinks. In seed
  667 a zero width cap leaves the column overflowing and its row
  clear. In seed 1539 the stretched item ends at 42 by 21.
- [x] Recover from a rejected exact size in a shallow copy. The
  [comparison](../scaffolding/tests/flexbox/shared_retry.tower) uses
  [Yoga's C++ exception handler](flexbox-bindings.md#tower-host-checks).
  For each direction and Tower arithmetic mode, 96 histories succeed
  immediately and 928 fail on the same axis in both engines. Compare
  every node in the diagnostic, after unwinding and after applying
  maxima to the private item. All 928 retries agree, with 28,416 node
  observations over all 1,024 histories. A one-point shift on retry
  must fail only seed 2. The [portable checks](../scaffolding/tests/flexbox/children_test.tower)
  also verify the previous size of a parent above an absolute child.
  On an unedited retry the prior offer can hit after a failed resize.
  Changing the owner direction during a failed preview retires it.
  With 25% left padding, a failed resize from 150 to 112 leaves
  28 points on Left and Start even on a cache hit back at 150.
- [x] Replace the [label behind a transparent wrapper](../scaffolding/tests/flexbox/children_test.tower)
  on a clean shallow copy. A one-point edit to its peer changes the
  panel's top from 8 to 3. All three baseline calls must go to the
  new label. Exercise both orders of installing the copied wrapper
  and its child. The native comparison covers the wrapper-first order.
- [x] Change the [cloned labels](../scaffolding/tests/flexbox/children_test.tower)
  while a transparent wrapper is being copied. Give the second label
  priority by reference or order, or hide the first. Each edit moves
  the panel top from 8 to 3. The unchanged copy stays at 8. All 24
  baseline calls and 72 node observations matched on Linux x64.
- [x] Let a [shallow copy](../scaffolding/tests/flexbox/children_test.tower)
  adopt a detached child in its existing slot. A second slot would
  duplicate the child and must fail. Changing the child's height from
  10 to 21 dirties the new parent and moves its sibling to 21.
- [x] Retry a [shared baseline row](../scaffolding/tests/flexbox/children_test.tower)
  after a wrapper becomes transparent. An earlier sibling 23 points
  wide moves the wrapper once. Keep the previous opposite edge in
  RTL. Before the fix, four LTR and 12 RTL histories were wrong.
  Both directions now match across 2,048 histories per mode.
- [x] Round only the owned children of a [cached shallow copy](../scaffolding/tests/flexbox/children_test.tower).
  A label of width 10.75 rounds to 11 while the borrowed sibling
  remains at 10.75. Keep displaced children outside the walk. Check
  release and reinsertion below transparent and hidden wrappers.
- [x] Restore a live child to a shallow copy with a [slot swap](../scaffolding/tests/flexbox/children_test.tower).
  Check both child lists, the two owner pointers and the dirty and
  new-layout flags. With enough links the original list borrows
  the child. A subsequent edit dirties only the new owner. Without
  enough links both lists remain intact.
- [x] Transfer a [displaced child](../scaffolding/tests/flexbox/children_test.tower)
  to an equivalent slot of another owner. Editing its height from
  10 to 23 updates only the receiving branch and root. Check both
  the transfer and undo when the list already uses all its links.
- [ ] Extend the shallow copy comparison to more sibling groups,
  cross-only constraints, mixed callbacks and deeper shared ancestors.
- [x] Use `clone_display --row` to check the same panel beside a
  growing or wrapping item. Six of 16 histories failed before the
  row fixes. With web flex basis the item contributes 40 points when
  the copy predates the display change and zero otherwise. With a
  90-point item and a 20-point gap, wrapping promotes the 100-point
  cap to a definite width only in the first case. Check both directions.
- [x] Resize a [content-sized row and column](../scaffolding/tests/flexbox/distribution_test.tower)
  with a 60% maximum and 10.4 points of right margin. The width at
  4,096 is one float below 2,047.5 and rounds to 2,047. Check the raw
  widths of both the root and its percentage child. An explicit width
  and height of 2,047.5 with the same margins also round to 2,047.
- [x] Compare unmeasured roots with a minimum of 100 and a maximum of
  50. An explicit 100 publishes 50, while a child at 50% uses 100
  as its basis. A fixed child of 100 overflows an auto-sized root.
  Check both axes with an undefined owner size and an offer of 200.
- [x] Give a [measured root](../scaffolding/tests/flexbox/distribution_test.tower)
  the same conflicting limits. A return value of 80 publishes 50.
  Exactly 50 lets the minimum apply and publishes 100. An attached
  node selected as the root still gets an exact offer of 100 for
  an explicit length of 100. Compare both axes and a cached repeat.
  The attached cases begin before the parent has been laid out.
- [x] Select a [capped panel](../scaffolding/tests/flexbox/distribution_test.tower)
  before and after placing it in a 40-point grid. Ignore the old grid
  fit when calculating this root directly. A maximum of 100 lets a
  90-point label keep its size even with a 60-point owner. Exercise
  width, height and both limits together.
- [x] Check [wrapped roots](../scaffolding/tests/flexbox/root_caps.tower)
  without cloning. Combine four axes, reverse wrapping, a resize,
  fractional frames and gaps, percentage and point limits, and
  absolute, hidden, transparent or ordinary siblings. The cap can
  decide a column's wrap without resolving a child's percentage height.
  The initial build failed 3,712 of 8,192 histories. Separating the
  remaining column limit from the percentage basis fixed the last 928.
  Check 24,576 layouts and 73,728 nodes per run.
- [x] Exercise [shared child order](../scaffolding/tests/flexbox/shared_order.tower)
  in 576 histories and vary the clone callback during layout with
  `clone_visits --live`. The latter checks 782,848 nodes through 36,864
  layouts. Repeat with late and silent listeners. Retire dirty preview
  measurements below a cached ancestor and retain the distinct roles of
  basis samples and final measurements.
- [x] Run `shared_order --peers` on 12,288 histories per mode.
  Equivalent nonzero growth copied between a setter and a field write
  used to dirty a clean branch in 1,536 histories. Compare both orders,
  keep explicit zero distinct from a missing factor and read each
  branch inside callbacks. Check 3,723,264 node states and 61,440
  snapshot finalizations. Swapping callback records must fail all
  12,288 histories.
- [x] Compare [clone and release order](../scaffolding/tests/flexbox/lifetime.tower)
  through transparent wrappers up to ten levels deep. Hide the copy
  before or after acknowledging the prior layout. A zeroed wrapper can
  stay shared until a fresh notification is needed. Select the empty
  leaf path before a callback changes the borrowed subtree. The 16,384
  histories include 131,072 layouts and 11,653,440 node checks. Swapping
  the release order must fail every history.
- [x] Read [synchronous child and owner state](../scaffolding/tests/flexbox/clone_edges.tower)
  during creation, cloning and release. Compare the owner of the
  borrowed child and when the parent becomes dirty. All 18 snapshots
  across six histories matched per x64 mode. An altered owner must
  break all six. These observations cover ordinary and recursive free.
  Separately, the shared-order driver checks the children and owner
  at the instant Yoga finalizes a detached copy. All 576 histories
  previously saw an empty list in Tower. Each x64 mode now matches
  12,384 stages, 175,680 nodes, 2,880 dirty calls and 9,792 releases.
  Reversing release order must break all 576 histories.
- [x] Compare individual measurement events with the [native listener](../scaffolding/tests/flexbox/visit_trace.tower).
  Check identity, order relative to layout visits, both inner sizes
  and modes, both results and reason. Per x64 mode the 93 flag sets
  for flat, nested, configuration, clone, root limit and grid histories
  matched 10,308,427 live pairs. Separately, compare 411,840 pairs between
  two native runs in the listener-off controls. The [small probe](../scaffolding/tests/flexbox/measurement_payloads.tower)
  catches a swapped reason pair and a single result bit even when
  the visit sequence and totals still match.
- [x] Compare three absolute panels separated by static frames in
  [absolute_deep.tower](../scaffolding/tests/flexbox/absolute_deep.tower).
  The initial 256 seeds exposed 1,720 differing passes out of 5,120.
  The larger probe crosses 4,096 seeds with and without listeners.
  It varies which of three frames establish containing blocks and
  toggles the middle frame during the history. Each x64 mode matched
  81,920 passes, 737,280 node checks and 76,272 reference calls.
- [x] Toggle the containing block across flex and grid in
  [containing_blocks.tower](../scaffolding/tests/flexbox/containing_blocks.tower).
  Each mode runs 64 histories with 1,152 node checks. A clean tree
  can still use the old layout after the flag changes. A later edit
  makes the width of an absolute child use its new percentage basis.
  Check clone and reset behavior separately.
- [x] Move an [absolute badge](../scaffolding/tests/flexbox/overlay_edits.tower)
  through two nested frames. Change a margin, resize, switch between
  static and relative positioning, edit an inset, reverse direction
  and undo. Each ancestor can independently use flex or grid. Compare
  all five nodes before and after every layout, including two clean
  repeats. All 16,384 histories matched per mode on x64 and emulated
  Arm64, with 163,840 layouts and 1,638,400 observations each.
  Run `overlay_edits 33` to see the local left change from 10.78125 to
  2.28125 as the inner margin grows by 8.5. Adding one point to the
  last badge position with `--wrong 1 64` must fail all 64 controls.
- [ ] Extend the listener comparison to arbitrary clone callbacks and
  more mixtures of absolute, static and relative ancestors.
- [x] Read the [retiring node](../scaffolding/tests/flexbox/release_state.tower)
  during both parent invalidation and release. Across 32 histories,
  16 direct releases had stale or missing state during notification.
  Explicit removal first was already correct. All 70 callback
  snapshots and 404 other observations now agree per mode on x64
  and QEMU Arm64. Flipping one dirty bit must fail exactly one case.
- [x] Repeat all 37 handwritten cases against the live JavaScript
  and WebAssembly wrapper with Node 22. Include the original website
  helper, computed edges, conversions, insert order and collection.
  In [the layout comparison](../scaffolding/tests/flexbox/node_layout.tower),
  acknowledge a parent, the older child twice and its sibling.
  After each call, compare the new-layout and dirty flags of all three
  nodes. Acknowledging one node leaves the other flags unchanged.
  Compare all six acknowledgement cases through the public accessors
  and inspect the stored flags independently, including fresh and clean
  roots and a reset.
  Another 24 failed setters check 72 layouts, including eight
  preflight rejections and 16 throwing getters after resize.
  Spans and automatic grid lines both read back as zero. On the
  same attached child, replace either the start or end lines with
  two-track spans and copy a plain style to reset them. Six layouts
  check the size changes from 55 by 155 to 110 by 310 and back.
  Six [ordered getter cases](../scaffolding/tests/flexbox/node_grid.tower)
  compare conversion order, a changed type or value after preflight,
  and the identity of three thrown objects across 12 layouts.
  Six more comparisons cover a hole, null and undefined in the track
  array before or after validation. Compare five TypeErrors, a skipped
  write, retained track storage, dirty state and 12 layouts. Rejecting
  the initial hole preserves width 100. A late deletion leaves width 40.
  On the first edit to justify-items or justify-self, check that
  each callback sees the new alignment on the node. Numeric comparisons
  for JavaScript identity distinguish the signs of zero and treat two
  NaNs as equal. Flipping a margin or baseline position from positive
  to negative zero must fail. See the
  [host checks](flexbox-bindings.md#tower-host-checks).
- [x] Compare all six authored alignment and justification getters in
  [alignment_values.tower](../scaffolding/tests/flexbox/alignment_values.tower).
  Check distinct ordinal sequences, logical and flex-relative values,
  omitted defaults and explicit auto. Each x64 mode matched 9,072
  histories, 96,768 node checks and 217,728 getter reads. A getter
  match alone missed 1,413 geometry failures in the first run.
- [x] Compare 15 paired measurements and dirtied notifications in
  [node_layout.tower](../scaffolding/tests/flexbox/node_layout.tower).
  A child can inspect its owner before the owner publishes a layout.
  Check both flags during the callback and again at publication.
- [x] Replay [all 42 handwritten aspect-ratio cases](../scaffolding/tests/flexbox/registered_ratios.tower)
  against the live C++ library, including an extra cold run for the
  percentage height limit. Six names initially matched the boxes but
  differed in their ordered measurement or layout events. Check
  intrinsic bases, row shrinkage, ratio transfer and capped columns
  with loose percentages. The 49 layouts compare 228 node states,
  171 visits and one callback. With `--edit` the same histories grow
  to 565 layouts, 2,628 states, 1,136 visits and five calls per mode.
  Perturbing the final child's left position must fail all 43 runs.
- [x] Compare [21 native grid registrations](../scaffolding/tests/flexbox/native_grid.tower)
  in 110 histories with 117 layouts, 788 node observations and 2,791
  visits per size policy. Check the original height offer before
  limiting an item's width. Observe measurement and baseline order,
  including the intrinsic queries for a grid with no visible children.
  Exercise [256 grid offers](../scaffolding/tests/flexbox/grid_offers.tower),
  [256 baseline histories](../scaffolding/tests/flexbox/baseline_pairs.tower)
  and [eight reduced cases](../scaffolding/tests/flexbox/event_minimum.tower).
- [x] Replay [47 child and ownership registrations](../scaffolding/tests/flexbox/registered_children.tower)
  and three reductions. The 345 stages include 77 layouts and 1,648
  observations of live nodes. Match retired IDs without dereferencing
  them. Check 265 releases, 18 clones, three dirtied callbacks and
  354 visits. Changing the first release ID must fail all 50 runs.
  In cases 28 through 30, release the original before the absolute
  clone, then verify the surviving copy before its own release.
  Verify the wrapper identity of each source in cases 39 through 42,
  45 and 47. This covers the transparent leaf and reverse wrapping.
  In case 41, each clone callback must read the previous hidden
  wrapper from the source context. The second resize must see the first copy.
  Seven C++ construction and iterator cases have separate Tower
  checks outside this probe.
- [x] Replay [30 relayout, fit and scale registrations](../scaffolding/tests/flexbox/relayout_pairs.tower)
  with 31 trees, 56 layouts, 271 node observations and 334 visits.
  Preserve a cached child's unrounded dimensions when it becomes
  the layout root. Separate percentage resolution from the space
  available for an intrinsic measurement in a scrolling parent.
  Omitting a height edit on the Tower side must fail the selected replay.
  The [32 resize histories](../scaffolding/tests/flexbox/column_ceiling.tower)
  check eight passes and 2,880 observations per arithmetic policy.
- [x] Compare [17 distribution registrations](../scaffolding/tests/flexbox/registered_deficit.tower)
  with live C++ on x64 and emulated Arm64. Four fractional shrink cases
  exercise tiny factors, clamping and freezing. Five check the first
  pass with different minimum widths and policy bits. Seven cover frozen
  items and one covers rounding at a border. The flag round trip needs
  no tree. The other cases use 53 trees in each arithmetic mode.
  With `--edit`, changes to direction and width give 636 layouts,
  4,704 observations, 2,536 visits and 51 measurements. Changing a
  single observed width must fail all 53 trees.
- [x] Compare [256 nested measurement histories](../scaffolding/tests/flexbox/scroll_offer.tower).
  Vary row direction, scrolling, stretch, panel axis, alignment,
  maximum width, text width and errata. Repeat a clean pass, dirty the
  label, narrow the viewport in RTL and restore LTR. Check the width
  mode as well as the value. Each policy covers 1,280 layouts, 7,680
  node observations, 1,024 measurements and 8,192 visits. Altering
  only the first recorded width mode must fail every history.
- [x] Compare [2,048 scrolling and visible column histories](../scaffolding/tests/flexbox/viewport.tower).
  Vary the ancestor chain, basis, growth, shrinkage, percentage height,
  scale, sibling, overflow and errata. Retain the tree across a clean
  repeat, two edits, a smaller window, RTL and restoration. Each
  arithmetic mode covers 16,384 layouts, 165,120 node observations
  and 164,840 ordered visits. Seed 1033 fits a 93-point body into a
  71-point scrolling column. Seed 9 leaves it at 93 without the
  stretch-basis erratum. Corrupting one copied height and changing one
  recorded visit must each fail independently.
- [x] Exercise all twelve min/max keyword setters in the
  [native comparison](../scaffolding/tests/flexbox/native_keywords.tower).
  In 48 histories alternate maximum content, fit content or stretch
  with points, percentages and an undefined reset. Check that repeating
  a keyword keeps the tree clean. Include a detach and reattach cycle
  for the parent getter and check undefined values on each side of
  layout. The driver checks 385 layouts, 1,932 node observations,
  3,072 bound reads, 10 parent results and 13 float classifications.
  Seeds 34–36 caught stale overflow on a 37-point body when a
  29-point maximum followed a keyword.
- [x] Check [automatic columns with height limits](../scaffolding/library/flexbox/sizing_test.tower).
  A nonstretch row can limit a label to 29 points without supplying
  a percentage height to the label. Changing the maximum to an
  equivalent percentage reuses the measurement. A scrolling wrapper
  releases the height limit and keeps the 160-point width offer.
  With a zero maximum and exact width, the panel preview precedes
  the first label request and the layout records one measurement hit.
- [x] Check a shrinking scroller and its shrinking label. With a
  160-point row, a 29-point column limit and a 73-by-37 label, the
  ordinary callback precedes minimum queries at widths 160 and 73.
  Also resize a 160-point column to 144. The two 5% margins must
  leave the callback height limit at exactly 29 points.
- [x] Check [card width and label wrapping](../scaffolding/tests/flexbox/events_test.tower)
  with automatic end margins. At width 72 the start margin leaves 63,
  but the minimum gives the label 64.8 and it fits one line. Under a
  conflicting maximum, the stretched line and the card have separate
  bounds. A wider sibling can stretch the line past the card's cap.
  The label still measures at 60 and needs two lines with either a
  60-point or 50% maximum in a 120-point parent. Compare these
  offers, callback order and resulting heights with C++ in both modes.
- [x] Move the [label and card](../scaffolding/tests/flexbox/events_test.tower)
  to a second line by adding one point of bottom margin to their peer.
  The card grows from 72 to 88. A six-point column gap reduces its
  width to 82. Switching to space-around and space-evenly gives 73
  and 70. Yoga and Tower agreed on all seven calls to measure text.
- [x] Mix direction changes and logical padding on the wrapped card.
  With start and end padding 4 and 2 on the owner and 5 and 1 on
  the card, its local left changes from 88 to −4 and back. The
  label moves from 5 to 1 and back. Pinning just the card to RTL
  lets it reuse the label when the owner changes direction. Both
  x64 sizing modes matched C++ on 11 layouts, 44 node observations
  and 19 text measurements apiece.
- [x] Check the [maximum of a scrolling column](../scaffolding/library/flexbox/sizing_test.tower)
  with the stretch-basis erratum. In a 100-point parent with a 120%
  maximum on the column, content heights of 180, 120, 119, 120 and
  180 yield column heights of 120, 100, 100, 100 and 120. Only
  content strictly taller than the maximum selects that limit.
- [x] Check an [inner width below zero](../scaffolding/library/flexbox/sizing_test.tower)
  when a row's 25% maximum is smaller than its 14 points of padding.
  At owner widths 48 and 55 the parent reports overflow. At 56 and
  57 it does not. The stretched panel fits its final box in all four
  cases. Check both directions, with and without a measured leaf.
  With a 17-point frame, a minimum of 20 and a maximum of 18,
  compare the 20-point allocated width with the 18-point result
  of fitting the same content in a centered column. A 2-point
  label leaves the centered panel below the minimum, so neither
  box reports overflow. At 3 points both do. When both bounds
  fall one point below the frame, a child with a margin of −3
  receives a 2-point offer.
- [x] Resolve the height of a scrolling column inside an automatic
  column. In a 160 by 100 window, give the scrolling pane 75% height
  and its child 180 points. Enable only the stretch-basis erratum.
  The wrapper takes 100 and the pane 75. At window height 64 they
  take 64 and 48. Only the restored window reports root overflow.
- [x] Wrap a scrolling column with a 120% maximum in a 100-point
  parent. Children of height 60, 50 and 20 form lines of 60 and 70.
  With two children of height 60 and 50, point bases of 43 fit
  together in 86. Percentage bases of 45% retain the natural
  heights during the intrinsic measurement and wrap in 100.
- [x] Check the interaction between overflow and percentage bases.
  With the stretch-basis erratum and 50% bases, two children in an
  automatic scrolling pane keep their measured heights of 60 and
  40. Enabling percentage resolution against an indefinite height
  gives each 50 of the available 100. Check the signed height left
  by a 75% maximum when the frame alone needs 20. The wrapper
  reports overflow even when the final pane fits its contents.
- [x] Refit a scrolling column inside an automatic row below a
  60-point header. Editing the growing body from 20 to 9 reduces
  the panel height from 80 to 69. The row stays at the height of
  its body, including after a clean repeat.
- [x] Compare a stretch-height column in a row with indefinite height,
  root overflow above a shrinking scroller and a measured child when
  its column maximum changes from 29 to zero. The [height limit
  comparison](../scaffolding/tests/flexbox/height_limits.tower) checks
  20 node observations over six layouts. It now checks the callback
  sequence from the first measurement by default. `--all-calls` is
  an alias. The scroller passes a width limit of 160 to the label.
  With the stretch-basis erratum the other label gets a height limit
  of 29 on the first call. Neither needs a corrective call.
- [x] Exercise [scrolling columns](../scaffolding/tests/flexbox/scroll_columns.tower)
  in 1,024 eight-layout histories. Check all nodes before and after
  layout, callback arguments and order, visit kinds, counters and
  event payloads. The first 256 put the viewport in a row, the next
  256 let it shrink inside a capped column and the last 512 vary viewport and
  label widths, bounds and negative margins. History 257 includes
  both steps of the small scroller check above. These comparisons
  run separately from the 649 unit tests.
  Each arithmetic mode matched 61,440 node observations, 4,384 Yoga
  measurements and 79,412 visits on x64 and under QEMU Arm64.
  Wrong widths, stale layout flags and bad visit order each fail
  every history. On a 51-point line in RTL, a 73-point label starts
  at −22. Limiting the viewport to 60 leaves 51 visible and moves
  the label to −9. When the viewport minimum is 54 and the maximum
  is 25, the viewport keeps 54 while the content line stretches to 25.
- [x] Check scrolling columns with a width of 70% or 100% under
  point and percentage maximums. Both arithmetic modes on x64 and
  QEMU Arm64 matched
  8,192 histories, 81,920 layouts, 47,202 callbacks and 590,568
  visits. Include a resize to 224 with 5.5% and 12% horizontal margins.
  Apply the outer limit before removing margins, then bound the
  descendant width separately from the measurement cache key.
- [x] Run `scroll_columns --edges` with 16 width rules, eight edge
  configurations, both box models, direct and nested viewports,
  two flex settings, four label cases and default or zero errata.
  All 8,192 histories match, up from 7,820. Each arithmetic mode
  on x64 and QEMU Arm64 checks 65,536 layouts, 458,752 node
  observations, 37,304 Yoga callbacks and 546,100 visits. Replay
  seeds 52 and 148 for opposite rounding directions at a 61.5%
  maximum on a 51-point RTL line. In seed 138 a 54-point minimum
  holds the viewport open, but its label stretches to 40.
- [x] Repeat both comparisons with `--legacy` before the other
  arguments. This replaces the default and zero policies with the
  stretch-basis erratum alone and all errata. The 1,024 regular
  histories and 8,192 edge histories now match, up from zero and
  1,536 respectively. The counts of observations, callbacks and
  visits are unchanged. In `--legacy 321` a row stretches the parent
  of a single scrolling column. The first layout needs 15 visits.
  Refit the column at the height assigned to its parent.
- [x] Keep the final layout of a shrinking column while measuring its
  point-sized leaf under a height cap. In a 160 × 100 row, switching
  from a 29-point maximum to 29% reuses the inner column. Its leaf
  stays at 73 × 29 without a new layout flag. With WebFlexBasis on,
  no errata and a rigid sibling, changing the column to a 19-point
  basis still requires a stretch measurement. A 35% basis under
  an indefinite ceiling still needs a content query. Both edits
  reuse the leaf measurement.
- [x] Preserve the layout of a zero-sized column containing a fixed
  absolute leaf. A parent height change leaves the leaf alone.
  A change to the leaf itself still publishes its new size. In both
  x64 modes the 256 retained-leaf histories match across 2,560
  layouts, including percentage widths and changes in direction.
  The [sizing tests](../scaffolding/library/flexbox/sizing_test.tower)
  also cover horizontal percentage margins and a wrapped column
  changing from two lines to one as its maximum height rises.
- [x] Match all 384 nested column histories across 3,072 layouts
  in both x64 modes. These include 25,920 node observations,
  2,418 callback invocations and 37,750 visits per mode. Apply the
  column's maximum during the initial measurement. Keep the height
  assigned to a stretched child even when descendant percentages
  cannot resolve. A capped row child with a definite height can
  still need its width measured. The 35% basis now agrees on
  visit order under explicit heights of 29 and 65.
- [x] Match 4,096 histories of ten layouts for a fixed leaf
  inside a shrinking column in both x64 modes. When an automatic
  basis is restored, measurement at 160 can publish a 16-point
  margin while placement in 89 points uses 8.9. An exact stretch
  can also retain overflow when a definite basis skips measurement.
- [x] Measure a flexible viewport before distributing space if
  either factor is below one with fractional shares enabled, or
  if a second flexible sibling shares the line. A half shrink
  factor takes the viewport from 37 to 33 under a 29-point cap.
  A sibling of height 17 instead splits the 29 points in the
  ratio of the two bases. All 384 variations now agree with Yoga
  across 3,072 layouts per x64 mode, up from 316 histories.
- [x] Match all 6,144 mixed scrolling and wrapping histories, up
  from 4,468. The 49,152 layouts include 368,640 node observations,
  33,028 callbacks and 461,160 visits per x64 mode. The
  [regressions](../scaffolding/library/flexbox/sizing_test.tower)
  check that a wrapped 73-point viewport and its 13-point sibling
  need 86 points, and that a zero basis can skip measurement until
  the allocated height is available. A label receives a 29-point
  ceiling before line breaking even with stretch basis enabled.
- [x] Match 4,096 histories of a scrolling viewport inside an
  inset column. The two x64 modes each cover 24,576 layouts with
  393,216 node observations and 22,656 callbacks. The 34-point
  inset leaves room for a 940-point label at height 974. Reducing
  the height to 973 sets overflow. Reuse the overflow sample when
  restoring the earlier width. Respect the point basis supplied by
  flex shorthand under a finite height offer, even when a percentage
  cannot resolve. Without a height offer the web basis calculation
  also accounts for the content contribution of the child.
- [x] Match the height-limit comparison in both x64 modes. Each
  of three settings covers 8,192 histories, 40,960 layouts and
  337,920 node observations. With stretch basis alone, all errata
  or none the previous failures numbered 478, 511 and 191.
  Scrolling releases the limit while preserving the percentage
  owner. A 140-point minimum raises the offer for a measured label.
  A max-content column still offers the available height. The
  [regressions](../scaffolding/library/flexbox/sizing_test.tower)
  check overflow before and after a 180-point leaf shrinks to 70,
  including the move back to a cached width.
- [x] Fit a shrinking row to its maximum before publishing its
  width. In a 64-point column, give a row a 20-point minimum and
  a 25% maximum. Offer the text at most 20, then exactly 16.
  The row finishes at 20 and the text at 16. Without shrink the
  widths reverse and the row overflows. The five tests in
  [events_test.tower](../scaffolding/tests/flexbox/events_test.tower)
  include a 16-point maximum and an empty shrinking leaf whose
  negative margin consumes three points of the row's 17-point inset.
  Keep the occupied width signed until both insets are counted.
  Wrapping can turn a content measurement into an exact size.
  Retain that width even when a fixed-size child overflows.
  The separate growing case in `registered_basis 12` keeps its
  40-point width, including after edits.
- [x] Match the 27,648 capped-row layouts in the x64 comparison.
  Both arithmetic modes now agree with C++ on node state, callback
  arguments and visit order, up from 18,483 matching layouts.
  Keep the inner width signed when explicit bounds fall inside the
  padding. Apply the child's negative margin before clamping its
  measure constraint. A row with equal point bounds still measures
  its children before placement. Finish each wrapped line before
  placing the next one, including with the stretch-basis erratum.
- [x] Match horizontal scrolling across 2,048 histories in each x64
  mode. The 10,240 frames compare 71,680 node observations, 8,192
  callbacks and 68,600 visits. There were 1,136 differing histories.
  The [row regressions](../scaffolding/tests/flexbox/events_test.tower)
  check baseline reuse, line order and panel height under stretch.
- [x] Match all 22,960 public node observations and the original
  geometry digests on the four nongrid recordings in each x64 mode.
  The [sizing tests](../scaffolding/library/flexbox/sizing_test.tower)
  cover the retained content basis in chat, the 22-point rendering
  row, an absolute overlay, label constraints, zero-width allocation
  and an unchanged icon after a text edit. All 311 measure calls
  agreed on sequence, node, reason, inputs and results. The driver
  used the benchmark fallback on 51 calls in each engine.
- [x] Match the toolbar's public state over 44 histories in both x64
  modes. At a 48-point offer a half-height child stays at 24 when
  its sibling changes. An assigned row height of 35 or 32
  produces 17.5 or 16. The 8,448 node observations cover a percentage
  at four depths, a maximum, a fixed wrapper and a narrow first frame.
- [x] Compare percentage widths during allocation and reuse. A
  100% column inside a 60% maximum must allow a loose label query
  after its basis is known. All 32 histories match the callbacks,
  layout flags and visits across 96 layouts per x64 mode.
- [x] Measure a ratio grid before publishing its cells. Row and
  column parents each match 192 layouts and 688 visits per x64 mode.
  The [resize check](../scaffolding/tests/flexbox/events_test.tower)
  verifies the parent can reuse the grid without marking the cell.
- [x] Keep a shrinking row's height offer under its maximum and
  restore a reused label's measured percentage edges after placement.
  The [row regressions](../scaffolding/library/flexbox/sizing_test.tower)
  cover both directions, a fractional width, negative margins and
  a scrolling viewport. All 3,072 histories and 18,432 layouts in
  the horizontal-row comparison match state, calls and visits in
  both x64 modes. The column case at 137.5 points measures the label
  once at up to 134.0625 points and gives its row 76.4375 points.
- [x] Remeasure percentage labels after assigning the column width.
  Direct and nested columns match all 960 layouts in 320 histories
  per x64 mode, including measurement arguments and visit order.
- [x] Use the row maximum for both allocation and scrolling when a
  rigid item exceeds it. The [viewport and label regressions](../scaffolding/library/flexbox/sizing_test.tower)
  check width 150 in a 100-point column and both RTL offsets.
- [x] Retain the width offer under a percentage cap through automatic
  wrappers and use exact stretch for the initial measurement of an
  auto-margin card. In 256 histories all 768 layouts agree on public
  state and measurement calls, including the new-layout flags.
- [x] Match the visit order, cache statistics and callback positions
  on the four nongrid recordings. All 54,069 visits agree in each
  x64 mode, including 47,753 in chat. The same result holds for
  the 207 visits in the seven-node reduction, all 44 toolbar histories
  and all 24,488 visits in the percentage comparison. Its 256 parameter
  combinations give 224 distinct configurations. Two wrapper options
  coincide in 32 pairs without the card.
  The [event regressions](../scaffolding/tests/flexbox/events_test.tower)
  exercise the peak cache count, a start-aligned column and a
  percentage-height icon with a growing label column.
- [x] Put a fixed sibling before a percentage wrapper and then
  directly before a 50% label. Each comparison covers 256 histories
  with 768 layouts. Retain the sibling's completed layout when the
  owner and both requested dimensions are unchanged on refitting.
- [x] Fit a label that wraps just below 64 points. With a 128-point
  parent, a 50% cap, a 0.2-point start margin and an automatic end
  margin, apply the cap before subtracting the margin. The exact
  width and the later upper bound both have bits `0x427fffff`.
  The [regression](../scaffolding/tests/flexbox/events_test.tower)
  checks both calls and the two-line height of 16 for unset,
  zero and 32-point minimum widths. A 2.5% start margin with either
  25% or 32 points as the minimum also produces two lines.
- [x] Check the [measured root](../scaffolding/library/flexbox/sizing_test.tower)
  at scale 2 with a 100% width maximum. Increasing the width by
  1/16384 to 63.25 changes the rounded limit and triggers a new
  measurement. Increasing it again by the same amount reuses that result.
- [x] Compare [replacing a shared list](../scaffolding/tests/flexbox/children_test.tower)
  before a copy receives its first layout. Check owner transfer,
  invalidated dimensions, dirty propagation, both sibling identities
  after a resize and rejection when storage falls one link short.
- [x] Preserve 10% left padding when installing a measure callback
  on a childless grid. The [callback regression](../scaffolding/tests/flexbox/events_test.tower)
  also removes the callback, doubles the owner width, then restores
  both. Grid and flex report 10, 20 and 10 with no callback calls.
- [x] Exercise the [JS flex basis getter](../scaffolding/tests/flexbox/node_style.tower)
  for Auto, 10 points and Auto again. Compare the host unit and value
  independently of the node's stored fields. The four assertions reject
  a wrong initial unit, the width in place of the basis, a changed
  point count and a wrong unit after reset. Also check the public
  getters for signed basis values, gaps and width after a rejected
  write. After laying out Start margins, borders and padding in both
  directions, read all nine authored edges on each property. A
  computed fallback must leave the authored longhand unset.
- [x] Compare [JS style copies](../scaffolding/tests/flexbox/node_style.tower)
  after assigning a fractional basis. Four copies verify the sign of
  a subsequent zero and whether the destination needs layout. Copy
  [grid settings](../scaffolding/tests/flexbox/node_grid.tower),
  change the destination row and copy a plain style to reset the grid.
  Compare 12 getters and check that the source remains independent.
- [x] Compare [text measurement calls](../scaffolding/tests/flexbox/text_calls.tower)
  in all three generated readers. They share the same 49 text cases.
  In each reader, 57 measured leaves produce 202 calls across the two
  directions. One case fixes both dimensions and needs no calls. Check
  the node, order, modes, offered sizes and both returned dimensions.
  Compare zero counts too. The traces match in both sizing modes on
  Linux x64 and emulated Arm64. Keep the setup and rectangle checks.
- [ ] Verify the remaining host contracts. Some companions read a Tower
  style or layout field directly. Exercise more wrapper conversions,
  clone policies, host error transport and platform logging.
  Validate platform guards on Android and Windows. Keep all three
  upstream skips visible when comparing reference revisions.
- [x] Match native dirtiness and completed measurements after a
  [JVM callback fails](../scaffolding/tests/flexbox/java_getters.tower).
  With separate Java publications a failed baseline can leave a dirty
  parent and a clean child whose 17 by 11 measurement is reused. The
  601 retry histories include hidden siblings, later throws, direction
  changes, narrowed offers, nested lane items, interrupted grid panels
  and configuration edits. Compare 14,826 snapshots and 400,302 edge
  queries. The default checked
  layout still restores every node. The binding has a separate entry
  point for retaining completed work.
- [x] Compare [JVM callback entries and exits](flexbox-bindings.md#tower-host-checks).
  The retry histories compare 4,148 calls including 584 throws.
  Another 22 histories compare 138 calls including 26 dedicated minimum
  measurements. Record receiver, argument bits, modes, order and result
  bits or exception identity. Distinguish a normal return of NaN from
  an exception raised by the callback.
- [x] Compare [signed JVM measurements](flexbox-bindings.md#packed-measurements)
  with raw results on 112 histories. Compare the constructor, accessors,
  layouts, warnings and callback traces. Unsigned packing changed
  geometry in 12 histories.
- [x] Compare [native events during interrupted JVM layouts](flexbox-bindings.md#events-during-interrupted-layouts).
  Across the eight retry groups, two logger attempts and 288 minimum
  histories, 27,621 events matched over 3,273 attempts. Check node
  identity, visit type, callback inputs and outputs, reason and pass
  totals. Adding an end event must fail all 891 interrupted attempts.
  A failed minimum can leave just the pass start. A successful one
  can survive a later throw. The comparison caught 54 differing grid
  retries and 14 minimum histories before the cache fixes.
- [x] Compare a nested label's [minimum and baseline retry](flexbox-bindings.md#events-during-interrupted-layouts).
  After a direction change and a failed baseline, Yoga reuses the
  completed measurement. The retry calls four baselines and makes no
  new width queries. An immediate repeat has no callbacks. Check all
  five nodes across the four attempts and their initial state.
- [x] Run [the grid baseline retry](flexbox-bindings.md#tower-host-checks)
  with a flex panel inside a grid. Across 52 histories on Linux x64,
  compare 204 attempts, 896 node observations and 172 baseline calls.
  At constant scale, a resize back to 140 after a failed attempt at
  100 keeps 10 points of start padding, even on an attached grid.
  A change of scale retires the old layout on entry. Check both
  per-tree settings and versioned configurations.
- [x] Reject the [first measurement](../scaffolding/library/flexbox/errors_test.tower)
  of a label in a 100-point grid column. Both engines keep the
  resolved direction and 10 points of padding on failure. An immediate
  retry measures once and a repeat reuses the answer.
- [x] Fail either label in [a two-column grid](flexbox-bindings.md#tower-host-checks).
  Across 64 histories, check 224 layout attempts, 1,344 nodes and
  428 callback offers per mode. A completed measurement can leave
  padding of 5 and 4.5 on the first panel and its label. A scale
  change and reversal forces fresh queries on both panels, even if
  the first failure prevented the second panel from being visited.
- [x] Preserve the [new layout flag](../scaffolding/library/flexbox/errors_test.tower)
  if a measurement is followed by a layout hit before a sibling's
  baseline fails. Keep an unrelated shared list intact on rollback.
- [x] Compare [retries on a live shallow copy](flexbox-bindings.md#tower-host-checks).
  The 32 additional baseline histories exercise 112 attempts, 872 node
  observations, 76 baseline queries and 54 measurements. The copied
  two-column grid adds 64 histories with 224 attempts, 2,436 node
  observations and 428 queries. Check actual clone receivers.
  Replaying the 1,024 offer histories in both directions through the JVM
  backup path gives the same node and diagnostic logs as direct layout.
  The portable tests cover policy replacements, link recycling and
  failure during minimum measurement before another branch is cloned.
- [x] Query the [baseline](../scaffolding/library/flexbox/baseline_test.tower)
  of two measured children before layout, as in
  `calculate_baseline_ignores_children_after_first_line`. The first
  child's top of 4 and height of 20 give 24. The second line's
  reference callback receives no calls.
- [x] Compare an [RTL lane](../scaffolding/tests/flexbox/lane_test.tower)
  at the end of an 8,193-point strip. Mirroring before the relative
  inset preserves the unrounded left of −0.500244140625. It snaps
  to −1 at scale 1. Both values match the C++ getters.
- [x] Check the first sibling from a nested grid baseline before and
  after placement. Compare direction and left position on all four
  calls in a cold layout. On shallow copies, 16 histories with two
  consecutive baseline failures matched C++ across 1,440 observations,
  118 baselines and 36 measurements. Twelve histories alternating
  rejected labels matched 876 observations and 127 measurements in
  each x64 sizing mode. The [two portable regressions](../scaffolding/library/flexbox/errors_test.tower)
  check the intermediate position and padding inside callbacks.
- [x] Keep the last completed [nested grid](../scaffolding/library/flexbox/errors_test.tower)
  when a second visit rejects the fourth baseline. Before retry the
  clean panel is 60 by 18. Two more calls place it at 60 by 20.
  Also match 24 histories with two failures, sibling edits and
  replacement callbacks. Check 4,992 node states, 348 baseline
  and 102 measurement calls including intermediate observations.
- [x] Retry a copied grid with measured labels inside nested panels.
  Change a private callback after the first rejection and reject
  another offer. Compare changes of width and direction in 32
  histories. Check the [ordinary callback](../scaffolding/tests/flexbox/events_test.tower)
  too. After direction reverses, the first label's end padding must
  move before the second label reads it.
- [ ] Extend shared retries to deeper mixed grids and arbitrary clone
  policies, including changes to callback state across multiple failures.
  Validate exception handling on additional hosts.
- [x] Replay [43 automatic minimum tests](../scaffolding/tests/flexbox/registered_minimum.tower)
  against C++ at 183 checkpoints, including 58 layouts, 595 node
  observations and 75 callbacks. Distinguish ordinary measurements,
  fallback minimums and dedicated minimum callbacks. Force the native
  generation counter to wrap. In case 40 compare the cached width on
  the original item before and after the resize (300) and on the copy
  (290). Check that the child and leaf stay shared. Changing the width
  observation must fail once. Changing a callback must fail all 30
  cases that call one.
- [x] Run `registered_minimum --retained`. Start a live eight-node tree
  at generation 4,294,967,293. After two layouts mark its measured
  leaf dirty and let the native counter roll over. Alternate four
  new widths with clean replays. Both engines agree on 10 layouts,
  160 node observations, 140 visits and 10 callbacks. The negative
  control `--wrong-call --retained` must report one difference.
- [x] Use [public_cycle](../scaffolding/tests/flexbox/public_cycle.tower)
  to compare seven measured roots and an unrelated fixed box in
  separate arenas on one sequence. At a distance of 4,294,967,295
  calls, both engines reuse width 30 and skip a measurement that
  would return 47. Visits one call earlier or later, a direction
  change and an incompatible width all cause a fresh measurement.
  The fast test advances both counters. `--short` uses 23 public
  layouts per engine. `--wrong` detaches one tree and must report
  six differences on two roots despite matching total call counts.
  On Linux x64 the optimized `--full` run made 4,294,967,302
  public layouts per engine with no counter edits. The 92 snapshots
  and 13 measurements per engine matched. The fixed root accounts
  for 64 snapshots. Its intervening layouts run without inspection.
- [x] Cross the old and new caps of a measured root with
  `public_cycle --limits`. Of 4,096 histories, 207 previously
  accepted the wrong width or height. Removing a width cap of
  20 at seed 257 must produce the new intrinsic width of 47.
  Match 16,384 layouts, 32,768 node observations and 12,197
  measurements. Include a clean repeat and a new invalidation.
- [x] Run `registered_minimum --cycle` with four nested histories.
  Vary whether a clean replay leaves the root and its descendants
  on different generations, then dirty the measured leaf with and
  without a simultaneous resize. Match 18 layouts, 288 node
  observations, 172 visits and ten measurements. Changing one
  callback per history must fail all four.
- [x] Run `registered_minimum --directions`. Shrink, expand, shrink
  again and repeat. Cross row and column, direct and nested text,
  direction on each visit and a dedicated or fallback minimum callback.
  Keep or change the minimum callback after expansion. Before the fix,
  32 of 128 histories failed. In case 113, changing from LTR to RTL
  when the row expanded from 20 to 200 points invalidated its previous
  minimum. After removing the dedicated callback and restoring the
  narrow LTR row, Yoga used 30 and Tower kept 45. Clear older minima
  even when the expanded layout does not request them. Check 512
  layouts, 3,584 node observations, 2,624 visits and 392 callbacks.
- [x] Compare [37 measurement registrations](../scaffolding/tests/flexbox/measure_pairs.tower)
  with 36 layouts and a setter-only case. Check offers, reasons, result
  words, callback order, cache hits and visit order. Test a change to a
  dimension, a returned word and an offer as separate negative controls.
  [3,072 histories](../scaffolding/tests/flexbox/measure_controls.tower)
  include 15,360 layouts, 42,240 observations, 56,512 visits and 9,840
  calls. An automatic cross margin can change placement without relaxing
  the stretch offer during basis calculation. Subtract margins before
  applying border and padding minimums, including for a negative balance.
- [x] Preserve [first-line baseline selection](../scaffolding/library/flexbox/baseline_test.tower)
  when a wrapping flex panel becomes a grid. In a baseline-aligned row,
  a reference child that was on the second flex line stays out of the
  baseline calculation. The panel stays at top 20, including on reuse.
  A fresh grid with the same styles sits at top 10. The two histories
  matched 30 C++ node observations in each x64 arithmetic mode.
- [x] Replay [23 baseline tests](../scaffolding/tests/flexbox/native_baselines.tower)
  with 25 layouts, 120 observations and four direct helper calls.
  The second-line case constructs a real wrapped line before asking the
  native helper. The original sets the private line index directly.
  The edited run includes the original 25 layouts and 132 more.
  Another 32 nested columns check 256 layouts and 408 baseline answers.
  A width change can leave a child unchanged. Measure the baseline row
  before publishing the final layout so that a provisional query does
  not mark a cached descendant as new.
- [x] Replay [25 basis, percentage and errata registrations](../scaffolding/tests/flexbox/registered_basis.tower).
  Exercise 27 histories, 57 layouts and 127 original assertions. Extra
  edits take the run to 197 layouts, 1,595 observations and 959 visits.
  In a content-sized row with conflicting bounds, check the **row**
  as well as its children. The first child can be 40 even if the parent
  wrongly reports 80. Distribute against the minimum, then consider the
  fitted line when capping the published width. Another 30 histories
  exercise conflicting limits and cache reuse through 180 layouts.
- [x] Compare [51 native grid registrations](../scaffolding/tests/flexbox/native_placement.tower)
  across auto placement, track creation, grid limits and line resolution.
  Observe signed and resolved placement, 179 tracks, 22 line results
  including spans, and 114 nodes. Keep the no-op and neighboring setter
  checks. For `GridLineLimits.setters_clamp_lines_and_spans`, the
  [style reader](../scaffolding/tests/flexbox/native_grid_style.tower)
  now reads the four stored declarations after each set of line and span
  writes. Compare tags and signed limits before layout normalizes spans.
  A single altered end span must fail exactly one check. The inline line
  predicates still use the resulting indices. The additional 224 variants include empty
  grids. Even without an in-flow child, the first automatic track can
  give a grid a nonzero size on its flow axis.
- [x] Compare [33 rounding, edge, overflow and gap registrations](../scaffolding/tests/flexbox/rounded_pairs.tower)
  with 49 scalar checks, 185 trees, 199 layouts, 664 node observations,
  2,145 visits and 215 callbacks.
  [4,096 pixel histories](../scaffolding/tests/flexbox/pixel_edits.tower)
  check eight successive layouts with a measured leaf and changes near
  a line break. [1,024 smaller histories](../scaffolding/tests/flexbox/intrinsic_peers.tower)
  test visit order when a fixed sibling can finish before stretch.
  Delay that choice when an earlier panel still needs to be fitted.
- [x] Compare the [nine cache registrations](../scaffolding/tests/flexbox/cache_cases.tower)
  against both their expected decisions and Yoga's cache query.
  Check negative widths and heights separately. Combine the 20 axes
  as horizontal and vertical constraints, use nine offsets on each
  axis and six pixel scales. Of 194,400 extra decisions, 44,627 allow
  reuse. Keep the original 1,296,000-decision sweep separate.
- [x] Compare [44 internal value registrations](../scaffolding/tests/flexbox/internal_values.tower)
  with 58,465 checks covering optional floats, edge iteration, word
  storage and the style value pool. Read the earlier handles after
  writing subsequent keywords and large numbers. Detect six deliberate
  errors, including one overwrite of each kind.
  The original buffer test expects a `std::logic_error` on a handle
  added after copying. The pinned Linux C++ build throws the derived
  `std::out_of_range`. Call the native getter on the stale handle in
  a child process and require that exact type in its terminate handler.
  Compare with the Tower logic error and unchanged output. A signal or
  a normal return fails the comparison. A second call in a child must
  return normally once both copies have the ordinal.
  Append a distinct word to each copy at the same ordinal and
  verify the handle resolves to its own value in each store. Copy
  a wide value and its narrow neighbor at six offsets spanning the
  local storage boundary. Narrow and widen both copies independently,
  checking all values and the reuse of the original slots.
- [x] Compare [26 style and default registrations](../scaffolding/tests/flexbox/native_style.tower)
  through 71 snapshots, 143 node comparisons and 35 layouts. The
  [grid record reader](../scaffolding/tests/flexbox/grid_records.tower)
  is shared with the placement probe. It reads C++ results in tests only.
  Perturbing one input in each history must fail all 26.
  Set line 2 before returning to auto. Clone each detached leaf to
  preserve the difference between allocated and untouched defaults.
  Independently compare [19 grid assertions](../scaffolding/tests/flexbox/native_grid_style.tower)
  in the first six registrations, including borrowed line tags, empty
  implicit rows, equality in both orders, copies, transfers and clearing.
  Exercise 8,192 additional variations with 26,624 checks. Verify that
  a deliberate change breaks every history. The seventh registration
  already compares the two track records.
  Compare the [native predicates](../scaffolding/tests/flexbox/native_predicates.tower)
  before layout. The 4,900 value pairs cover all seven units and ten
  payloads in each position. The 30,002 grid lines cover integers
  −10,000 through 10,000, spans 1 through 10,000 and auto. Detect one
  altered unit and one altered line.
  For six of these cases compare [20 native edge queries](../scaffolding/tests/flexbox/native_edges.tower)
  in 12 contexts against Tower and check all 26 fixed expectations.
  Another 2,048 histories apply and clear edge declarations, including
  automatic margins and positions, percentages and negative gaps.
  Check four axes and both directions for 5,898,240 paired results.
- [x] Compare [25 event and callback registrations](../scaffolding/tests/flexbox/event_contracts.tower).
  Check 123 subscriber deliveries, 13 layouts, 29 node states and six
  callback invocations. Verify removal and reset as well as delivery.
  Test ten independent faults. This exercises a single calling thread.
- [x] Compare [direction writes](../scaffolding/tests/flexbox/model_test.tower)
  on a clean root. An equal assignment leaves it clean. A real change
  invokes the callback once with the new declaration and the previous
  published direction. Check the new direction after layout.
- [x] In the [fractional inset cache case](../scaffolding/tests/flexbox/measure.tower)
  count the single measurement through recursive release of both trees.
- [x] Compare [15 configuration, child and ownership registrations](../scaffolding/tests/flexbox/registered_ownership.tower)
  with 35 layouts, 161 node samples and 109 ordered visits. Include the
  generated display-contents case without a matching HTML file.
  Changing one input must fail all 15 histories. Inspect native versions
  after changes and repeated writes. Adding zero twice to a nonempty
  mask forces two new layouts. Removing zero and adding an overlapping
  mask each reuse the cached result. Check the default config at runtime
  and dispatch through a copy with its original logger and arguments.
  Compare a component copy directly with the native node copy constructor.
  Clearing its owner must leave the source attached. Separately observe
  the copied owner during public clone notification and the detached result.
  Invoke a separate clone policy on detached nodes. Compare callback
  inputs, supplied identity, fallback creation with the default config,
  and the empty owner after return. The C++ compile-time assertion
  stays in the reference suite.
  Attach the copied config to a clone. Change its pixel scale through
  1, 2, 2, 0, 4 and 1. Compare both nodes after each fractional layout,
  including the unchanged original, versions and ordered visits.
- [x] Check the five [layout child sequences](../scaffolding/tests/flexbox/native_children.tower)
  directly against the C++ iterator and count before layout. Include
  4,096 generated trees with shared branches for 286,725 lists and
  256,272 child IDs in total. Check a missing child and a permutation
  with no count change. Read the correct list when sizing a borrowed
  empty group with a different successor under each parent.
  With `--snapshots`, compare 92 additional lists and 198 IDs in
  22 trees, including edits under two owners with no read between
  them. The native count differed from the iterator length 36 times.
- [x] Bound [attached subtree layout](../scaffolding/tests/flexbox/attached_layout.tower)
  at the requested parent, including a transparent parent with an
  outer sibling. In seed 1 the 11 by 7 child participates. The 17 by 13
  sibling keeps its dirty bit and undefined raw size until root layout.
  Compare 4,096 histories across 26,624 layouts and 153,088 node checks.
  With `--grid`, switch between inner and outer grids while resizing,
  reversing direction and editing both sides of the subtree boundary.
  The 8,192 histories cover 69,632 layouts, 16,384 checks before
  layout and 688,128 node observations. Changing the outer sibling's
  notification must fail every history.
- [x] Keep a [measured child](../scaffolding/library/flexbox/sizing_test.tower)
  at its parent-assigned left inset when a direct call reuses its
  exact size. Both 64 and 64 + 1/16384 preserve the 10-point inset
  without calling the measurement function.
- [x] Compare [native track storage](../scaffolding/tests/flexbox/native_grid_style.tower)
  in both axes and both list kinds. Read both bounds after each of
  12,768 raw setters. Check every pair of seven tags with eight payloads
  including signed zeros, negative values, NaN and infinities. A changed
  fractional minimum must fail once in each list.
- [x] In [track edits](../scaffolding/tests/flexbox/grid_tracks.tower)
  copy a resized or replaced grid from a dirtied callback. Four histories
  check 128 node observations. Another 128 histories check copy, equality,
  reset and independent storage after indexed writes and direct edits.
  Four deliberately altered copies must fail.
- [x] Keep the [intrinsic and signed fraction cases](../scaffolding/tests/flexbox/grid_witness_test.tower)
  small. A max-content minimum of 60 beats a fixed maximum of 45.
  With indefinite width a 0.5fr maximum can instead yield a 30-point
  grid. With a 25% minimum the panel then gets 15. In a 100-point grid,
  two factors of −1 and 1 can still give the second child 20 or 100,
  depending on the first minimum. Compare the final sizes after freezing
  tracks, including a negative rate. An 80-point child with a 12-point
  minimum takes 80 in a zero-weight column. Across two auto floors
  with 20-point ceilings the same child can push both columns to 40.
  A nested child can also raise a max-content minimum on the second pass.
- [x] Distinguish a [missing track size from auto](../scaffolding/tests/flexbox/model_test.tower).
  In a 100 by 40 grid with a nested 13 by 7 leaf the grid child
  must be zero wide when its column has no sizing functions.
  Sixteen resize histories cover explicit and implicit tracks, copied
  styles, indexed edits, shrinkage and regrowth with 1,664 node checks.
- [x] Preserve [rounded track sizes](../scaffolding/tests/flexbox/grid_test.tower)
  when a distribution reaches a limit. In a 48 by 48 grid the middle
  of three columns of 15.96 points, minmax(0, 15.96 points) and 15.96
  points must have raw width `0x417f5c2b`. With rows ending in 16
  points, losing two floating-point steps falsely marked a wrapper
  and the root as overflowing. Add the actual increment and freeze a
  track when its next share would exceed the limit. An exact fit still
  participates in the next division.
- [x] Compare [grid stretch and reuse](../scaffolding/tests/flexbox/grid_overflow.tower)
  through ten updates per history. Cover all four flex directions,
  both writing directions, fixed main sizes, point bases and intrinsic
  sizes. Test an empty grid and a grid with a resized item. Each
  configuration exercises 30,720 histories, 307,200 layouts and
  1,536,000 before and after node observations. Seed 1 keeps a
  40-point track inside a 16-point panel. A parent that measures
  with exact dimensions can observe the grid's previous overflow
  before final stretch. With wrapping enabled, seed 6145 lets the
  panel take its natural width of 40. In seed 18441, start alignment
  preserves that width while a changed offer renews the child's layout
  flag. See the [direct regressions](../scaffolding/tests/flexbox/grid_test.tower).
  Inverting the parent overflow comparison after the fourth layout
  must expose exactly 64 differences across 64 histories.
- [x] Put a [grid beside another item](../scaffolding/tests/flexbox/peer_wrap.tower).
  Resize, repeat, change the sibling, undo and reverse direction.
  Per configuration, 40,960 histories exercise 573,440 layouts and
  8,028,160 node observations. Some parameter combinations produce
  identical styles. Seed 513 grows a zero-basis grid. Seed 1043
  revisits its children as a wrapped column stretches to the same
  final width. Seed 17409 reuses a measurement after a smaller
  box overflowed. The parent observes the grid's current flag
  before the grid takes its final size. A five-node check also
  covers a line with a wider sibling. The first stretch already
  accounts for that sibling. A change in the owner's height alone
  need not cause the grid's descendants to receive another layout.
- [x] Compare the [ordered visits and pass summaries](../scaffolding/tests/flexbox/observe_grid.tower)
  on the same two grid sets. The node checks alone missed 6,144
  single-grid histories and 37,824 sibling histories with event
  differences on `3f729673`. Seed 12321 requires separate intrinsic
  and allocated measurements. Seed 18433 uses the declared main size
  and start alignment. It needs no measurement before layout. The
  empty grid in 12289 can reuse its natural layout on a new offer.
  In sibling seed 1, moving the second child onto another line changes
  when its layout occurs. Finish the first line's stretch before
  fitting the second. Extra space can stretch both lines again later.
  Check 928,768 and 2,680,224 visits respectively per configuration.
  Each driver's `--wrong-event` control changes a reported node and
  cache maximum on 64 histories. Require 64 order and 64 summary
  failures with the original layout inputs.
- [x] Cross [track resizes and content edits](../scaffolding/tests/flexbox/grid_tracks.tower)
  with percentages, fractions, minmax, spans, nesting and direction.
  The first resize implementation failed 42 of 4,096 histories per
  x64 mode. After the rounding correction both modes on x64 and QEMU
  Arm64 matched all 860,160 before and after observations per run.
  All 32 corruptions of a retained entry failed. Use `--stress 970`
  for a verbose overflow example or pass two inclusive seed bounds.
- [x] Test 28,672 [track limits](../scaffolding/tests/flexbox/grid_tracks.tower)
  with `--caps`. Cross ordinary and half-pixel endpoints with the exact
  first share and both neighboring values. Seed 3319 exposed a
  published width of 1,095 instead of 1,094. Also split tiny remaining
  space with a large fixed track. At seed 2321 the last share rounds
  away on a 16,777,216-point track but still consumes space. The
  other two tracks each receive two thirds of a point. The first
  correction failed 1,076 cases per x64 mode, then 896 after fixing
  exact ties alone. All 57,344 node observations now agree per mode
  on x64 and QEMU Arm64. Do not carry an infinite share into a
  second division. With three tracks an unbounded limit and offer
  had produced a NaN in the internal arithmetic checks.
- [x] Keep [signed track sizes](../scaffolding/tests/flexbox/grid_tracks.tower)
  through growth and shrinkage. With a negative ten-point column
  before it, the second column starts at minus ten. The `--signed`
  sweep covers fixed values, percentages, both zeros, nonfinite
  values and a prefix outside an auto-fill repeat. Clamping to zero
  had failed 40 of the 224 histories. Each mode on x64 and QEMU
  Arm64 now matches all 5,376 node observations.
- [x] Compare [nested edits](../scaffolding/tests/flexbox/deep_edits.tower)
  and their [visit streams](../scaffolding/tests/flexbox/deep_visits.tower).
  Each [history](../scaffolding/tests/flexbox/panel_cases.tower) runs nine
  layouts on three to eight panels. Toggle fractional lengths, axes,
  wrapping, alignment, padding, absolute children, static parents,
  percentages, limits and flex factors independently. Keep the line
  breaks chosen at fit time even if the container grows. Carry the
  occupied size to the next line when a content-based budget changes.
  Check all 1,024 masks in both x64 modes. Each mode matched
  4,456,448 histories, 40,108,032 layouts and 521,588,736 node
  checks across seeds 1 through 4,352. These totals exclude replays
  and the separate listener-off checks. The earlier all-feature
  failures on 3,758 of 4,096 seeds and 13 of 60
  [small wrap histories](../scaffolding/tests/flexbox/small_wrap.tower)
  are resolved. A single mask can miss a defect that only occurs
  with one feature turned off.
- [x] Use the resolved height of a [percentage row](../scaffolding/tests/flexbox/distribution_test.tower)
  when measuring and placing a wrapping column. In an 80-point
  row the two children need separate columns even though their
  combined height of 82 fits the outer 100-point limit. After a
  later change to nested offers, mask 1023 failed 17 of the first
  4,096 histories, six with layout differences. Recheck masks
  644, 1019, 1021 and 1023 with listeners. All 16,384 histories
  and 1,918,728 node checks per x64 mode match. The larger result
  above predates this correction.
- [x] Fit a [scrolling column](../scaffolding/tests/flexbox/scroll_nested.tower)
  in a row of 50% height. With wrapping enabled, two children 48
  points tall need separate columns under a 100-point root limit.
  At 220, they fit together unless a 72-point cap intervenes. Four
  more histories disable wrapping. Match all eight histories in both
  x64 modes with 40 paired layouts and 200 node reads per mode.
- [x] Compare [stretch measurements](../scaffolding/tests/flexbox/constraint_visits.tower)
  across 2,496 histories, 80,896 node checks and 19,968 streams per
  x64 mode. Include a resolved flex basis with a definite cross size.
  Preserve a measured size on an [exact stretch](../scaffolding/tests/flexbox/release_panel.tower)
  and reuse a nearby [second stretch](../scaffolding/tests/flexbox/second_stretch.tower).
  Check one change on each side of the cache tolerance.
- [x] Exercise a [row exhausted by padding](../scaffolding/tests/flexbox/narrow_row.tower).
  Wrapping again when no content width remains can replace a cached
  layout and change listener order. For an exhausted cross offer the
  [intrinsic extent](../scaffolding/tests/flexbox/fitted_extent.tower)
  still includes the measured main dimension. Preserve the four-node
  reduction of seed 2,123 on masks 952 and 1016.
- [x] Run [irregular.tower](../scaffolding/tests/flexbox/irregular.tower)
  on seeds 1 through 65,536. Grow or shrink two measured branches, vary
  wrapping and direction, change text and its sibling, resize, reorder
  and reinsert a subtree, then undo the edits. Each x64 mode matched
  1,114,112 layouts, 18,934,396 node checks, 1,416,852 measurement
  calls and 24,840,379 listener visits. Even after all geometry matched,
  the listener found 4,473 histories where Tower visited a later line
  too early. A four-node regression checks both callback order and
  the height the first line reserves before its child stretches.
- [x] With `--branches`, add up to nine containers at random depths.
  Change four measured leaves together, first in forward order and then
  in reverse. With `--minimums`, give both new labels a 32.5% width floor.
  In each variant, seeds 1 through 65,536 cover 1,114,112 layouts and
  26,738,382 node comparisons per arithmetic mode. The parent panel and
  occupied row can have different widths. Keep the maximum on the offer
  separate from the minimum on the resulting box, including cache hits.
- [x] Replay the resize and reordering cases that failed with width
  floors on cf30f0ce. In 89 of the first 16,384 histories the layout,
  callbacks or visits disagreed. Check that a three-point wrapping panel
  keeps its child's layout across a width-only resize and updates it
  after the offered height changes. A nested row with a sole flexible
  child can assign the final width without an extra measurement visit.
  Check the visit stream even when the final boxes agree.
- [x] Check [measured row widths](../scaffolding/tests/flexbox/width_minimums.tower)
  with percentage peers, fractional margins, a minimum alone and a
  simultaneous maximum. The 27,648 histories include 165,888 layouts,
  423,016 measurement calls and 1,815,808 ordered visits per x64 mode.
  A 100-point panel can offer exactly 64 points to a measured label
  that finally occupies 70 points.
- [x] Compare 64 to 128 nodes with `--large` and `--wide`, each with
  and without `--minimums`. Large trees can grow a new branch from any
  unmeasured node. Wide trees choose from the first 24 eligible parents.
  Each of the four variants checks 4,096 histories, 69,632 layouts and
  6,672,126 node observations per x64 mode. The larger trace buffers
  keep every call on seeds 1,051 and 1,557. Overflow fails the check.
- [x] Reduce wide seed 209 to [a stretched row](../scaffolding/tests/flexbox/fitted_cursor.tower).
  Widen a 16-point row by one binary32 step as its height becomes
  automatic. The first leaf can reuse a cached four-point box while
  the second starts at the newly fitted width. Fixed-height siblings
  finish layout before the stretch. Check the warm and fresh results
  and visit order across 32 cases, 48 layouts and 168 nodes.
  Aspect-ratio transfer can still enlarge the final box to fit its
  padding. Check another 64 configurations with a second child after
  the stretched item. When the first allocation shrinks to zero the
  second child must still start after the seven-point frame.
- [ ] Combine larger irregular trees with shared branches, grid placement
  and more callback responses.
- [x] Exercise [non-finite inputs](../scaffolding/tests/flexbox/finite_inputs.tower)
  across dimensions, edges and aspect ratio. Each x64 mode compared
  78 histories with 1,560 edits and 6,396 node checks. Every edit
  now includes layout, including the six extreme finite inputs.
- [x] Cross the overflow boundary in
  [line_range.tower](../scaffolding/tests/flexbox/line_range.tower).
  Vary size, minimum, basis, margin and the sum of finite siblings.
  Include the adjacent floats on both sides of a threshold, the
  smallest positive subnormal and an undo. Each x64 mode matched
  40,960 histories with 1,474,560 node checks.
- [x] Resize through surplus and deficit in
  [share_limits.tower](../scaffolding/tests/flexbox/share_limits.tower).
  Vary eight combinations of basis, running totals and fractional
  factor policies. Compare both the point matrix and the decimal
  factors with padding and percentage bounds. Each x64 mode matched
  524,288 histories with 17,311,572 node checks. A constrained child
  can receive a capped offer while the line still accounts for its
  basis. See the [direct reductions](../scaffolding/tests/flexbox/distribution_test.tower)
  of minimum seed 2,147,484,124 and shares seed 2,147,471,264.
- [x] Check [negative constraints](../scaffolding/tests/flexbox/signed_bounds.tower)
  on maximum sizes, basis and aspect ratio through a direction change
  and undo. Each mode checks 1,792 histories and 21,504 visits. A
  maximum can cap the child after the line has distributed space.
- [x] Vary [point and percentage bases](../scaffolding/tests/flexbox/auto_basis.tower)
  with each axis, sizing policy and box model. With no height offer, a
  child 14 points high and its seven-point sibling produce a 21-point
  column even after setting a negative point basis. Each x64 mode
  matched 576 histories and 8,640 node checks.
- [x] Copy [authored gaps](../scaffolding/tests/flexbox/gutter_edits.tower)
  with both overrides present. Clear each in turn and compare the
  three getters, dirty state and resulting layout. The 512 histories
  exercise 35,840 node checks per x64 mode.
- [x] Alternate size changes, removal and reattachment of a callback
  across [measurement cache rollover](../scaffolding/tests/flexbox/rollover.tower).
  Reuse one tree across 25 passes. Seed 2180 retained a 22-point
  panel after removal where Yoga used zero. Initially 576 of 4,096
  histories differed. Each x64 mode now matches 102,400 layouts,
  716,800 before and after node reads, 605,696 visits and 84,480
  measurements. The cache peak reaches nine on 14,472 passes.
  Run `rollover --wrong 1 8` to check that changing only the
  reported peak fails all eight histories.
- [x] Change [callback identity](../scaffolding/tests/flexbox/callback_changes.tower)
  during cached layouts. Repeat assignments, remove and reattach
  functions, then invalidate independently. Each x64 mode matched
  4,096 histories with 143,360 layouts, 777,216 node observations,
  28,512 measure calls, 55,296 baseline calls and 78,848 dirty calls.
  Repeat with equal answers. Deliberate misrouting must fail all
  3,648 histories that actually use the second function.
  A later change sent a capped label through the container preview.
  All 32 affected histories now match. Seed 1551 checks that a
  stretched 29 by 18 label reuses a measurement and publishes a
  layout visit even though the callback never ran on that pass.
- [x] Compare a [transfer from a second parent](../scaffolding/tests/flexbox/clone_display.tower)
  to a shallow copy with a retained child. Resize the three parents
  after editing the incoming child. Compare 52 node observations for
  the transfer and 49 more when detaching first. Check both ownership
  and position. The transferred child stays at width 76 and top 10.
  Another 13 observations cover replacing an owned slot, editing its
  clone and freeing the displaced child. Check both ordinary lists and
  shared lists in the [ownership tests](../scaffolding/tests/flexbox/children_test.tower).
- [x] Compare [three release orders](../scaffolding/tests/flexbox/finalize_group.tower)
  for a group with an owner, a borrower and a branch with two children.
  Check 15 release events, 48 node observations and zero dirty callbacks.
  Repeat in individual mode. Tower also refuses a partial group while
  a live copy points into it.
- [x] Edit a private child of a [copied list](../scaffolding/tests/flexbox/children_test.tower),
  release the copy and child separately, then resize the surviving
  original. Finish the pending display edit before detaching children.
  A second comparison with a swapped child matched C++ at five stages.
- [x] Compare [21 style and grid edits](../scaffolding/tests/flexbox/keyword_edits.tower)
  in both directions, with and without a shallow copy. Include inherit,
  LTR and RTL on the retained panel. Each arithmetic mode checked
  84 histories, 1,256 writes, 644 writes with a notification and
  11,640 node observations. Capture the declaration before the owner
  becomes dirty, then repeat each write on a clean layout. Early
  invalidation must fail. Check detachment of a cloned template's area
  records in the [model tests](../scaffolding/tests/flexbox/model_test.tower).
- [x] Compare a measured child's position after sibling removal and a
  peer's direction and padding during a resize. Include an absolute
  peer whose initial top offset uses the inner height. All three
  [reductions](../scaffolding/tests/flexbox/children_test.tower) previously
  gave height 29 instead of 11. Check 72 retained sibling histories and
  the rollback comparison with 65,536 histories.
- [x] Exercise [signed flex factors and percentage caps](../scaffolding/tests/flexbox/distribution_test.tower).
  Check nonzero growth and shrinkage on an intrinsic axis, opposing
  weights, measured and fixed widths and reversed rows. Independent
  Linux x64 comparisons covered 120 intrinsic and 72 nested cases.
  Check another 24 cases around cancellation of signed shrink factors.
  With two 8-point bases in a 15.5-point row, factors −1.0625 and 1
  produce widths 16.5 and 0 when both minima are zero.
- [x] Take a [copy during a dirty callback](../scaffolding/tests/flexbox/dirty_clone.tower)
  and another after propagation. Vary the listening node, axis, direction,
  original basis, edit, subsequent writes and web basis configuration.
  Both x64 modes matched 256 histories with 15,360 node observations.
  Moving the copy after propagation breaks 56 histories.
- [x] Verify [86 node and configuration errors](../scaffolding/tests/flexbox/node_diagnostics.tower)
  in both modes. Compare the C++ exception type and message, custom
  logger calls, valid edge reads and node state on recovery. A wrong
  log and a wrong message each fail four histories independently.
  The nine named cases on fresh state cover two conflicts between
  measurement and children, two scale and logger checks, and all five
  fatal assertion tests. The wrong scale fails exactly one case.
  Compare the [default logger](../scaffolding/tests/flexbox/registered_ownership.tower)
  on a shared config, a copy, a null logger and a cleared logger.
  Both streams must equal the same 26-byte record in each case.
  The [five child iterators](../scaffolding/tests/flexbox/native_children.tower)
  each check the expected IDs, count and end in both engines.
- [x] Exercise [49 numeric style slots](../scaffolding/tests/flexbox/signed_values.tower)
  through fractional values, small integers and signed zeros. Resolve
  negative percentage padding against zero width. The native comparison
  now checks zero signs and accepts different NaN payloads.
- [x] Resize a [nested grid in a wrapping flex container](../scaffolding/tests/flexbox/grid_visits.tower)
  across 2,048 retained histories. Each x64 mode checked 32,768 layouts,
  163,840 node observations, 36,031 callbacks and 549,695 visits.
  An unstretched wrapped line can take a 27-point natural width under
  a 24-point offer. The 50% column then occupies 13.5 points.
- [x] In the same driver, use `--sibling` to move a taller sibling
  onto its own line. The capped grid keeps its height but a measured
  label reports new layout. Each mode checked eight histories, 96
  layouts, 384 node observations, 54 callbacks and 1,052 visits.
- [x] Check both signs of zero in the [optional maximum](../scaffolding/tests/flexbox/internal_values.tower)
  and [gap queries](../scaffolding/tests/flexbox/native_edges.tower).
  Equal operands keep the first. All 5,898,240 edge queries across
  2,048 edit histories matched, including negative percentages
  resolved against zero.
- [x] Return exact integral coordinates directly at unit scale. Check
  both zero signs, all three policies and the last integers before the
  binary64 cutoff. Recheck the 33 rounding cases and 4,096 retained
  pixel histories in both x64 arithmetic modes.
- [x] Compare [repeated children](../scaffolding/tests/flexbox/occurrences.tower)
  in both arithmetic modes. Check 108 histories, 822 stages and 3,654
  whole-node observations per mode. Include AAB, ABA and BAA before
  and after a distinct list, a width edit, removal of the first matching
  slot, claiming the remaining slot, shallow copies and clearing the
  list. Run `--wrong` to detect a one-point position error.
- [x] Check a wrapped 20 by 25 row containing A, B, A. The two 10 by 8
  leaves put B at top 17 with one baseline query. At width 30, B moves
  to top zero with three queries. Clean repeats issue none. Exercise
  the exact link budget for transfers and one link short.
- [x] Fill a two-link pool with a repeated pair. Reject detached and
  shared insertions without changing order, dirty flags or ownership.
  Retry with recycled links. Include conversion from an ordinary list
  with room for the existing children but no space for the new one.
- [x] Skip redundant rounding on clean, unvisited, non-text leaves
  when the endpoints are exact integers. Keep the usual path for
  linked trees, fractional coordinates, negative zero, other scales
  and large offsets. Check a one-point box at an offset of 2^53.
  Test the shared absolute origin once per sibling list and check
  each leaf's edges before skipping the recursive call. The unit-scale
  test uses a 2 KiB table built at compile time. All 2^32 binary32
  encodings agreed with the prior test on Linux x64.
- [x] Check for a null owner after releasing a clone, and follow
  wrapper slots and contexts after cloning or revealing children.
  Reject measure assignment on both a fresh and a reused parent.
  Check collection at the first JVM logger detach and independent
  grid line, span and justification values in the Node comparison.
- [x] Exercise repeat ranges and named area removal through the
  [grid setters](../scaffolding/tests/flexbox/native_grid.tower).
  Check dirty state before layout, including recovery from an
  overflowing range. Leave new-layout flags pending in the six
  [two-layout cache cases](../scaffolding/tests/flexbox/measure.tower).
  Recheck both config versions after dispatch through a copied logger.
  For the two JVM logger cases use both the adapter and the paired
  [Yoga and Tower logger histories](../scaffolding/tests/flexbox/java_getters.tower)
  with `--logger`. Count each upstream name once.
- [x] Read every node from [baseline callbacks](../scaffolding/tests/flexbox/callback_rows.tower)
  in AB, ABA, AAB and BAA. Vary the caller, direction, wrapping,
  padding, gaps, alignment, edges, scale and fractional sizes. Include
  a row that determines its own width. In the first 512 histories the
  old code missed 5,696 fields even though the final rectangles agreed.
  Run all 6,144 histories both directly and inside a transparent
  wrapper. Repeat 64 edge histories both ways. AAB asks twice for
  A's baseline while B still shows its previous direction and edges.
  At width 23, switching to RTL with physical and logical margins
  leaves B at 15 with width 6. In 48 more histories, vary the order
  so B can ask for a baseline before A gets its own line. The first
  call sees A's initial direction and zero margin and padding. Across
  the 12,464 histories, check 62,656 layouts, 191,128 baseline calls
  and 975,492 node observations in each arithmetic mode.
- [x] Let a [grid label](../scaffolding/tests/flexbox/grid_test.tower)
  choose its height from the next item's top margin. Its first call
  sees zero and the grid finishes at 14, down from 21. A fractional
  column with a 90-point minimum and 20-point margin still uses 110.
  Check previous edges and direction across 340 calls in 98 layouts.
  In two fixed columns, changing the bottom margin of a 40 by 20
  ratio item from 7 to 11 grows the row from 27 to 31. Its shorter
  baseline-aligned neighbor stays at 8 in both directions. Compare
  48 histories on fixed and intrinsic columns. In an auto column a
  25% top margin grows from 10 to 18 as the grid grows from 80 to
  112. The neighbor moves from 18 to 26.
- [x] Interrupt a [measured row](../scaffolding/library/flexbox/errors_test.tower)
  after the basis pass resets the label's left edge from 38 to zero.
  A cached retry at the old width keeps zero. A dirty retry at width
  19 places the label at 9. Compare 18 histories with 33 exceptions,
  including consecutive failures, shared children and grid parents.
- [x] Read overflow from a [clone callback](../scaffolding/tests/flexbox/children_test.tower)
  after transferring a row's old child. With fit-content enabled the
  callback sees the cleared flag and chooses width 11. With the feature
  off it sees the previous overflow and chooses 7. Check both a single
  slot and a repeated child.
- [x] Combine repeated placements, transparent branches and aspect
  ratios with a baseline that depends on a sibling's position. At
  width 23, a 10-point child with ratio 1.25 reserves 8 points,
  measures zero, then stretches to its neighbor's height. On its own
  line it stays at zero. Keep gaps separate from line heights during
  alignment. The `--ratio` run adds 10,416 histories, 52,416 layouts,
  159,384 calls and 814,212 node comparisons in each mode.
- [x] Vary the natural height of a measured leaf, nested flex container
  and nested grid during ratio edits. In a wrapped row with baselines,
  each reserves the fitted height, exposes its natural height to the
  next baseline query and stretches to the line. The [portable cases](../scaffolding/tests/flexbox/children_test.tower)
  cover heights of 0, 4.25 and 11.25 both together and on separate lines.
- [x] In `callback_rows --stretch` vary physical, logical and percentage
  edges in 16 combinations on measured, nested flex and grid children.
  In RTL a left margin of 4 and a start margin of 2 leave a 1-point
  content offer on the first loose measurement. With a grid, the
  remaining width is 6. Grid layout uses logical margins after the
  first fit. Check repeated slots, baseline and measure order, and
  overflow before stretch. This covers 49,152 histories, 245,760
  layouts, 732,672 baseline calls, 62,064 measurements and 4,998,400
  node observations per arithmetic mode.
- [x] Repeat the edge combinations on a single baseline line with
  `callback_rows --nowrap`. Recompute the line height before final
  stretch even when the parent is taller. Preserve direction at
  earlier reads, the overflow sampled at fit and cached heights
  within a repeated item. Each arithmetic mode checks 24,576 histories,
  122,880 layouts, 405,504 baseline calls and 2,662,400 node observations.
  The exact requests need no intrinsic measurements. The [portable
  regression](../scaffolding/tests/flexbox/children_test.tower)
  changes the neighbor from 5 to 12 to 60 and back to 5 in a
  52-point row.
- [x] Choose the baseline from a sibling's published height during
  [measurement and grid edits](../scaffolding/tests/flexbox/baseline_edits.tower).
  A tall sibling can move a subsequent line without changing the
  parent width. Compare 2,048 histories, 16,384 layouts, 43,008
  baseline calls, 5,248 measurements and 416,768 node observations
  per arithmetic mode. In 3,888 edits a later child's top changes.
- [x] Change the number and sizes of grid columns between baseline
  callbacks. When an exact fit retains overflow, the row sees it
  before placement can recompute the grid. The [portable regression](../scaffolding/tests/flexbox/children_test.tower)
  checks a three-column RTL grid, a shrink to two columns and an
  equal track write. The direct comparison covered 9,216 layouts
  and 25,984 baseline calls per x64 arithmetic mode.
- [x] Change both grid templates in 1,024 retained histories per
  arithmetic mode. Compare 21,504 edits, 12,288 layouts, 37,120
  baseline calls and 401,280 node observations. Repeat with a measured
  two-row span across implicit and explicit rows in 128 additional
  histories, including 1,168 measurements and 1,920 baseline calls.
- [x] Read a later sibling while [measuring a child](../scaffolding/tests/flexbox/children_test.tower).
  A fixed main size can postpone the sibling's first fit. An intrinsic
  size can require its direction earlier. In the four height-sensitive
  cases, compare 12, 12, 24 and 12 points for a leaf, a flex panel
  and two grids. Verify the leading offset changes from zero to 40
  during stretch in both row directions and both column directions.
  Both x64 modes matched 144 initial layouts and 256 retained histories
  with 2,560 layouts and 3,072 measurements.
- [x] Let a grid label read its [column siblings](../scaffolding/tests/flexbox/callback_columns.tower)
  while the column has no assigned width. Verify both directions and
  both main-axis orders with and without wrapping. Across 8,192 retained
  histories per arithmetic mode, compare 65,536 layouts, 78,192 callback
  offers and 837,056 node visits before, during and after layout. The
  first label in the automatic-height sibling case sees a resolved
  direction and chooses 24 points. Giving that sibling a definite
  height changes the label's choice to 12.
- [x] Use `callback_columns --repeat` with a measured grid and a
  sibling in three slots. Repeating the grid across a line break
  leaves the middle sibling at zero width in a 48-point column.
  A second visit to a sibling with a two-point margin can raise
  its height to four. A [portable case](../scaffolding/tests/flexbox/children_test.tower)
  also checks the RTL edge and a cached label after a height edit.
  Check each callback's view before the next stretch, including the
  9.75-point leading edge of a centered earlier sibling. In RTL,
  overlapping left and start margins leave the grid at 24 points.
  With a 4.2-point end margin, the third measurement sees the
  end-aligned peer at `0x4174cccc` before rounding. In a column
  widening from 100 to 120, the sibling between two occurrences of
  the same grid stays at 24 points. Between distinct grids or ahead
  of the repeated grid it grows from 50 to 60. Each x64 mode
  compares 16,544 histories, 132,352 layouts, 161,936 measurements
  and 1,706,560 node observations.
- [x] Run `callback_columns --lines` with six line alignments, both
  directions, reversed wrapping, fractional gaps and repeated boxes.
  A label can read its sibling before the lines are redistributed.
  In case 546 that sibling is at 90 points, so the label and grid
  finish at 29 points. Each x64 mode checks 12,288 histories, 98,304
  layouts, 158,848 measurements and 1,421,824 node observations.
- [x] Run `callback_columns --pair` with a grid followed by a distinct
  peer and no shared child list. The third measurement in the
  [centered case](../scaffolding/tests/flexbox/children_test.tower)
  sees the grid at 38.5, its peer at 103 and no parent overflow.
  After dirtying the label and growing the container from 48 to 64
  points high, it sees the grid at zero, its peer at 90 and parent
  overflow from the previous grid. Each x64 mode compares 3,072
  histories, 24,576 layouts, 38,016 measurements and 348,672 node
  observations before, during and after layout.
- [x] Run `callback_columns --margins` with automatic start, end
  or both margins on the grid or its sibling. A 40-point grid with
  one automatic margin and a one-point end margin stretches to 41
  when its two slots straddle a line break. A skipped sibling with
  an automatic start margin retains zero width. Each x64 mode checks
  99,264 histories, 794,112 layouts, 957,856 measurements and
  10,184,320 node observations. A separate portable check clears
  `FlexOverrideCross` on a repeated square peer. Its automatic
  start margin takes the full 15 points before the grid measurement,
  even when the peer requests centering.
- [x] Check [grid overflow on resize](../scaffolding/tests/flexbox/grid_test.tower).
  An automatic row height, a tight height of 18, then the original
  automatic height make the parent and grid overflow flags change from
  both clear to grid only to parent only. A cached query can expose
  the preceding overflow before stretch updates the grid.
- [x] Compare six writes across shallow copies of a two-panel tree
  with measured leaves. In each mode, 14,400 histories covered 86,400
  writes. All 43,200 equal writes stayed silent, including 29,280
  targeting shared nodes or roots with shared children.
- [x] Compare [writes inside a clone callback](../scaffolding/tests/flexbox/shared_writes.tower)
  on a measured leaf four edges below two shallow copies. A changed
  width dirties the original ownership chain. A copy taken just
  before that write retains 17 points while the original and the
  later copy reach 31. Each x64 mode checks 256 histories, 2,048
  layouts, 40,576 node observations and 896 silent equal writes.
- [x] Check [nested root measurements](../scaffolding/tests/flexbox/nested_layout.tower)
  during ordinary and minimum queries. Each x64 mode checks 128 histories
  and 1,344 inner calls including 768 cache hits. In 64 histories with
  listeners, compare visit order and totals separately for each pass.
  A separate clone callback driver checks 288 disjoint-root histories.
- [x] Check [absolute margins](../scaffolding/tests/flexbox/absolute_margins.tower)
  when a child overrides its parent's direction. Keep the outer width
  through ratio transfer, then resolve the child's physical margins.
  Each mode compares 4,608 histories, 82,944 nodes and 11,520 callback
  offers across flex and grid parents, inset choices and resizes.
- [x] Verify [transparent clones](../scaffolding/tests/flexbox/children_test.tower)
  when a copied row adds a child or an absolute panel becomes transparent.
  A reversed basis visit moves both fixed and measured leaves. Only the
  measured leaf updates its published direction.
- [x] Check a ratio item with an automatic cross margin on a baseline
  line. The margin absorbs the spare height before baseline placement.
- [x] Size an [automatic column](../scaffolding/tests/flexbox/grid_test.tower)
  with a right margin of seven and a logical start margin of two.
  The track adds nine even when the RTL child resolves both edges
  on the same side. Move the seven-point margin from right to left.
  Check the ratio projection and a specified width smaller than
  the physical margins.
- [x] Give a [measured grid item](../scaffolding/tests/flexbox/grid_test.tower)
  width 20 and height 10. The ratio has no missing size to supply.
  With the right and start margins above, the RTL item's track stays at
  36 and the item stays at 27. Moving the seven points to the left
  gives 15 and 13. Neither change calls the measure function.
- [x] Compare [absolute insets across a static parent](../scaffolding/library/flexbox/sizing_test.tower).
  A 100-point RTL block with a left border of two and start border
  of ten uses 90 as the default percentage basis. Explicit insets
  follow the immediate parent's direction. Check both offsets and
  the 45-point percentage margin.
- [x] Compare [grid ratio transfer](../scaffolding/tests/flexbox/grid_test.tower)
  on explicit and implicit tracks. Test the floating-point values just
  below, at and above 0.0001 against C++. A ratio just below this
  threshold leaves an otherwise empty grid item's height at zero.
  A flex row still projects a definite height into the basis before
  resolving its [directional margins](../scaffolding/library/flexbox/sizing_test.tower)
  at the final size.
- [x] Compare [5,120 absolute-position histories](../scaffolding/tests/flexbox/absolute_offers.tower).
  With the inner-size erratum, a 96-point cap and 52 points of content
  give a 50% child width 48. An indefinite height leaves its percentage
  unresolved. A specified percentage inset still selects its edge.
  Check static ancestors, opposing insets, resizes, cache hits, both
  writing directions and all four flex directions. Each x64 mode
  checks 30,720 layouts and 116,736 node observations.
- [x] Compare [446 grid, lane and resize histories](../scaffolding/tests/flexbox/absolute_grid.tower)
  across 3,354 layouts and 14,844 node observations per x64 mode. A fitted
  80 by 40 grid in a 160 by 96 area gives a 50% absolute child 80 by 48.
  The same grid in a flex column gives 80 by 20 and in a row gives
  40 by 48. Check a loose stretch against its actual wrapped line.
- [x] Check [when a baseline reader sees a later sibling](../scaffolding/library/flexbox/baseline_test.tower).
  A six-node nested row calls the reader nine times. On the first four
  calls the peer still inherits its direction. A repeat hits the cache.
  Compare a height edit on stretched and start-aligned panels with
  automatic or definite width.
- [x] Check [cached rows and callback positions](../scaffolding/library/flexbox/sizing_test.tower).
  A transparent wrapper supplies no line constraint. Changing a sibling
  width leaves the cached row's label alone. A stretch callback sees
  its panel's leading offset before the parent finishes placement.
- [x] Add a 50% overlay to a 200-point minimum-width row inside a
  300-point column. Both rules place the second 50-point item at 150
  in LTR. The overlay alone changes width from 100 to 150. With the
  inner-size erratum, resizing the parent to 260, unbounded and 300
  yields 130, zero and 150. An identical repeat reuses the descendants.
  Seeds 151–270 exercise minimum widths, track limits, logical margins
  and both writing directions. At seed 269, the unbounded RTL row
  starts five points from the left. Its percentage margin resolves to zero.
  Seeds 251–270 check all five dirty flags after each of nine width
  writes, including two repeated values, before recalculating layout.
- [x] Measure an [automatic row](../scaffolding/library/flexbox/sizing_test.tower)
  with minimum width 80 and maximum width 40 in a start-aligned column.
  A 40-point child leaves both ancestors at 80. With a 60-point child
  both measure 40. Compare both directions and check the row origin.
- [x] Match fractional growth inside [minimum-width rows](../scaffolding/tests/flexbox/absolute_grid.tower).
  Seeds 271–414 compare 144 resize histories. With a 120-point
  minimum and children of width 32 and 24 growing in a 1 to 2 ratio,
  Yoga can publish the next float above 120 and report overflow.
  At 60% of 140 the positive remainder rounds away before justification.
  Seeds 415–446 compare fixed and fitted widths, centered and
  space-between alignment, padding, borders and fractional growth.
  Centering the first example gives width 120 and still reports overflow.
- [x] Fit a [wrapped pair](../scaffolding/library/flexbox/sizing_test.tower)
  inside a column capped at 100. The first child has width 110 and
  basis 70. The row grows to its minimum-content width of 110 before
  choosing line breaks. The 20-point gap and 20-point peer then fit
  alongside the first child. The peer starts at 90 on the same line.
- [x] Measure a [growing label](../scaffolding/library/flexbox/sizing_test.tower)
  with a zero point basis, 50% width and a fixed 20-point sibling.
  With web flex basis enabled, a row with a 70-point minimum offers
  up to 200 before resolving the percentage. Changing the measured
  width from 20 to 80 moves the row from 70 to 100 and the label
  from 50 to 80. Wrapping adds a minimum-content measurement.
  An unchanged repeat calls neither measurement.
- [x] Keep a wrapping row at 90 when a 70-point flexible basis
  contributes 90 and an absolute sibling follows. No 20-point gap
  separates these items in the intrinsic width. The generated case
  is `flex_basis_length_flexes_in_wrapping_row_within_max_width`.
- [x] Compare [fitted text rows](../scaffolding/tests/flexbox/fitted_labels.tower)
  with the C++ implementation. Run 72 shapes at widths 0, 35, 90, 110
  and 181 with eight combinations of direction, height caps, alignment
  and web flex basis. Each tree runs LTR then RTL. Per arithmetic mode,
  all 5,760 layouts matched 25,600 node observations, 13,336 measurement
  calls and 72,728 ordered visits. Changing the first width offer by one
  point must produce one difference.
- [x] Check [percentage and fixed-height queries](../scaffolding/library/flexbox/sizing_test.tower).
  A column can first offer 90 and later assign 70 to a label at 50% of
  its 140-point natural width. A wrapped row whose padding exhausts its
  width keeps that column and its label at zero. A definite-height row
  can fit the label at its assigned width without repeating the basis.
- [x] Check [clipped panels with an 80-point basis](../scaffolding/library/flexbox/sizing_test.tower).
  An unstretched panel can wait for its assigned width to measure height.
  At parent widths 185, 184 and 184 the column takes 13, 9 and 1 visits.
  A row with a 24-point height cap takes 14, 9 and 1. Each history calls
  the label once. Flexible web contributions can need an earlier query.
- [x] Compare [nested panel histories](../scaffolding/tests/flexbox/clip_histories.tower).
  The 288 histories use root widths of 185, 184, 184, 90 and 185 points.
  Both x64 modes matched Yoga on all 1,440 layouts, including 8,640
  node observations, 656 measurement callbacks and 13,912 visits.
  Use `--detail` to print the pairs. The `--wrong` control changes one
  visit on the clean repeat and must report exactly one failure.
- [x] Check visit order across transparent wrappers. With
  `clip_histories --wrappers`, all 8,640 layouts matched in both
  x64 modes. This includes the 1,440 direct cases above, one and
  two wrappers, both depths with a leading sibling and an absolute
  wrapper. The previous build differed on visits or counters in 480
  layouts. Node state and measurement calls already matched.
- [x] On a resize from 185 to 184 through a transparent wrapper,
  reuse the 80-point panel and lay out the row. The direct regression
  observes 9, 5 and 1 visits over the initial layout, resize and
  repeat. Check a cloned group with a borrowed first child and a
  private panel at the end. A width query must leave ownership intact.
- [x] Compare inner wrapping on either side of a 24-point maximum
  with `margin_heights --wrap`. All 3,456 layouts matched in both
  x64 modes. With a conflicting 40-point minimum, a 24-point tile
  yields a wrapped panel height of 40. A 25-point tile yields 24.
  Without wrapping, the line and panel are bounded separately.
- [x] Compare multiple lines in both wrapping directions with
  `margin_heights --lines`. The two tiles occupy 84 points at first.
  A narrower second tile rejoins the first line before the gap changes.
  All 74,880 layouts matched per x64 mode, including 299,520 node
  observations and 219,624 visits. On 2a8608eb, 6,578 layouts differed.
  The control alters one visit on a clean repeat.
- [x] Compare a borrowed panel before and after its clone callback
  with `clone_visits --rebind`. The source changes independently of
  the copy. All 32 histories matched through 224 layouts and 216
  callbacks per mode. A deliberate change of clone policy fails one
  history. A separate portable test checks a replacement label that
  grows from 30 to 50 while the original stays 30 high.
- [x] Exercise the public repeat setters on both engines in
  [grid_cases](../scaffolding/tests/flexbox/grid_cases.tower) with
  `--repeat`. Check the bounded column at 9,999, invalid repeat ranges
  followed by a valid repeat, and an out-of-range auto-fit.
  These are the same three grid registrations as before.
- [x] Compare [nested height bounds](../scaffolding/tests/flexbox/margin_heights.tower).
  Across 72 histories, both x64 modes matched all 432 layouts, 1,296
  node observations and 924 visits. A minimum of 40 and maximum of
  24 give a 10-point line a height of 40 and the panel a height of 24.
  The control changes a single visit and must report one failed layout.
- [x] Check [reuse across a change to exact height](../scaffolding/library/flexbox/sizing_test.tower).
  With the same 20-point height available, a clean panel reuses its
  layout. A one-point resize revisits the tile. With a 60% minimum,
  making the parent height definite changes the panel from 10 to 12.
- [x] Compare [scrolling panel measurements](../scaffolding/tests/flexbox/events_test.tower).
  In a 37-point row, an 80% maximum uses the occupied height of 19.
  The label and column each finish at 15.2, and a clean repeat reuses
  the layout.
- [x] Check 900 additional layouts with margins or padding on a row.
  Preserve the fit at the width assigned by the line, including wrapped
  columns with an empty content box. The 324 narrow cases match 3,080
  visits and 322 callbacks per mode.
- [x] Check wrapped rows with two siblings, including reversed and scrolling
  rows, percentage caps, fixed bases and nested siblings. Both x64 modes
  match all 864 layouts and 996 callbacks. The initial width can remain
  the percentage owner after the row fits a narrower line.
- [x] Check 441 layouts with width caps and repeated measurements.
  When a minimum resolves, padding can leave negative inner space even
  though the border box stays nonnegative. Check callback arguments,
  cached visits and overflow as well as dimensions.
- [x] Compare percentage-height policies independently on the root,
  panel and tile with [mixed_heights](../scaffolding/tests/flexbox/mixed_heights.tower).
  The 1,536 histories cover automatic and explicit heights, matching
  limits, clipping, stretch and one repeated layout. Both x64 modes
  match all 9,216 layouts, 36,864 node checks and 28,456 reference
  visits. The previous library differed on 2,646 layouts.
- [x] Resize the main axis, then edit an item's basis with
  [basis_offers](../scaffolding/tests/flexbox/basis_offers.tower).
  Each x64 mode matches 12,288 histories, 86,016 layouts and 344,064
  node checks including the state before relayout after the edit.
  Keep the initial contribution for a non-web item when the main
  size becomes definite. A positive width cap can supply an earlier
  limit, including on the first pass through a nested row. The
  second half repeats the edits with StretchFlexBasis enabled. A capped column can
  constrain measurement without resolving the percentage basis.
  With both WebFlexBasis and FlexIndefinitePercentHeight off the
  10-point child stays at 10 as the column changes from automatic
  height to 80. A real child edit releases its cached basis.
- [x] In [intrinsic_rows](../scaffolding/tests/flexbox/intrinsic_rows.tower),
  compare the width contribution, placement, node flags, visit order and
  cache counters of rows nested in rows and columns. Run `--auto` and
  `--fixed` with 1,536 histories each. Both x64 modes match on all
  21,504 layouts, 118,272 node observations and 138,248 reference visits.
  A fixed-size measurement can return after bounding both dimensions.
  An intrinsic row can instead need to distribute against its own
  minimum or maximum before its owner knows the final width.
- [x] Resize a 50% maximum against 120 then 60 points under a 40-point
  minimum. The first row measures 56 and the next one measures 30.
  Its children still use the 40-point line budget in the second layout.
- [x] Run `intrinsic_rows --resize` with simultaneous axis changes,
  percentage margins, wrap changes and measured children. Both x64
  modes matched 12,288 histories, 86,016 layouts, 473,088 node
  observations, 740,124 visits and 28,187 measurement calls each.
  In seed 11528 the label retains height 16.3 and top 2.2 after
  reverse wrapping. Its published top margin changes to 3.8.
  All 446 absolute-grid histories match after changing edge reuse.
- [x] Run `intrinsic_rows --scaled` in both directions at scale 1 and
  with changing scales. Seed 5779 reuses a measurement at width 6 for
  an offer of 6.32 at scale 1. Repeating the query added a cache event.
  Each mode matched 49,152 histories, 344,064 layouts, 1,892,352 node
  observations, 3,069,000 visits and 166,490 calls.
- [x] Run `intrinsic_rows --label-caps` with a measured row item
  that has a point basis and a 7-point height limit. Change the
  row size and wrapping, introduce percentage padding and switch
  box sizing. In seed 579 an 18-point row leaves 9.2 for the label
  after the other item and the Start margin. With top margin 0.9
  the label stretches to 6.1. Seed 1046 checks the previous padding
  on a hit. Both x64 modes matched 3,072 histories, 21,504 layouts,
  107,520 node observations, 173,384 visits and 20,563 calls each.
- [x] Run `intrinsic_rows --caps` for the same six row shapes with a
  7-point or 25% maximum, directly on the measured label or on a
  column around it. Check both box sizes with and without percentage
  padding. The 12,288 histories include all the direct point cases.
  Each x64 mode matched Yoga on 86,016 layouts, 473,088 node
  observations, 872,924 visits and 89,127 measurement calls. Old
  `--label-caps` keys 579 and 1046 replay as `--caps` 1091 and 3606.
  Key 1736 tests the inner height after subtracting margins. Key
  2696 distinguishes a cached stretch from a new layout.
- [x] Run `intrinsic_rows --row-caps` to turn the nested column into
  a row while preserving the point basis and the measured label.
  The routine sweep leaves the direct cases to `--caps` and keeps
  the original seed numbers. Both x64 modes match 6,144 histories,
  43,008 layouts and 258,048 node observations. In 145 the parent
  refits the row without another cached layout. In 3200 the initial
  offer governs percentage padding. In 5815 step 5 the line loses
  one binary32 step after removing and restoring the frame.
- [x] Use `--scaled-row-caps` to repeat the nested rows in both
  directions, first at scale 1 and then with changing scales.
  Both x64 modes match 172,032 layouts and 1,032,192 node
  observations. In 1992 and 4748 wrapping triggers the same
  placement twice. The intervening measurement retires eight
  samples. Recheck the height even when the offer is identical.
  The second placement yields height 3 in 1992 and 0 in 4748.
  Run `--scaled-caps` for the companion labels and columns.
- [x] Reverse just the nested panel with `--reverse-row-caps` and
  `--scaled-reverse-row-caps`. The parent still fits the panel
  before placement. Both x64 modes matched 43,008 unscaled and
  172,032 scaled layouts. In key 128 check the undefined width
  offer, four measure calls and the overflow flag.
- [x] Read panel and parent overflow inside a sibling measurement
  with [overflow_reads](../scaffolding/tests/flexbox/overflow_reads.tower).
  Each x64 mode covers 1,024 histories, 4,096 layouts, 18,432 node
  observations and 3,072 calls. In key 242 the reversed column fits
  the line. In 114 the line does not wrap. Restoring the six-point
  tile can clear the panel flag while the parent retains its sample.
  Use a numeric key for one history or `--all` for all traces.
- [x] Add an outer row with `overflow_reads --nested`. Repeat the
  1,024 histories with a nested automatic basis. Each x64 mode
  compares 4,096 layouts, 22,528 nodes and 3,072 callback reads.
  In key 528 the label must see the nested overflow before the
  row finishes measuring, including when restoring the tile.
- [x] Change only the outer width with `overflow_reads --rows`.
  The first 1,792 histories cover flex and grid panels, seven height
  offers, both web-basis settings and both percentage-height modes.
  Add 1,792 times a four-bit mask for the outer and inner reverse
  axes, RTL and wrap-reverse. Compare 28,672 histories, 114,688
  layouts, 573,440 nodes and 28,672 calls per mode.
  In key 50 the vertical padding exhausts the offer. The label
  measures once while the row takes 13 points and the panel seven.
  In key 59 a percentage height remains loose. In keys 1571 and
  1575 the percentage maximum binds before placement.
- [x] Use `overflow_reads --slots` with a single or repeated panel,
  including a label before both copies. The first 48 histories run
  with both axes and text direction varied independently. Repeat
  the 40 wrapped keys with wrap-reverse. Across 704 histories check
  2,816 layouts, 14,080 node observations and 2,112 calls per mode. In key 7
  the label reads the grid's previous overflow during a resize.
  Keys 16–47 vary the height left after padding, the minimum row
  width and the percentage-height mode. In key 18 the same grid
  appears twice before the label. The grid's maximum resolves to
  zero even though the label makes the line five points tall.
  Only the grid overflows on the first layout. After its basis
  changes from 6 to 12, both ancestors also report overflow.
  For each group, follow the option with a numeric key, `--all`,
  `--wrong` to change a read, or `--wrong-final` to change a
  published flag without affecting the next frame.
- [x] Compare assignment of a measurement callback before layout
  and after acknowledging a clean layout. Run
  [measure_assignment](../scaffolding/tests/flexbox/measure_assignment.tower)
  for 2,560 single-label histories and add `--peer` for 2,048 with
  a second fixed or measured child. Each history has seven layouts.
  Compare the new-layout flag, calls and visit order after an edit
  in a separate row, after marking the label dirty and on clean
  repeats. Check single key 1024 for a percentage width and peer
  keys 1280 and 1536 for shrinking and width-capped panels.
- [x] Run `intrinsic_rows` with a ratio of two (`--ratio`), a
  12-point minimum height (`--minimum`) and both together (`--both`).
  Each option compares 12,288 histories, 86,016 layouts and 473,088
  node observations per x64 mode. The respective visit counts are
  841,897, 872,408 and 841,370. The callback counts are 50,602,
  81,875 and 45,941. The frame, percentage margins, cache hits and
  exact offers all matter. Replay `--ratio 0` for an automatic row
  of width 24 and `--ratio 1027` for a label of width 9.2 after
  wrap reversal. Use `--both 129` for a measured column and
  `--both 1410` for the margin round trip at a conflicting maximum.
- [x] Run [grid_labels](../scaffolding/tests/flexbox/grid_labels.tower)
  with a one-track grid before, between or after two measured labels.
  Vary widths, basis and the height offer. Key 4 distinguishes layout
  from a cached measurement during line fitting. In each mode the
  192 histories check 1,536 layouts, 9,216 nodes, 14,664 ordered visits,
  768 callback offers and the overflow flags read by each label.
- [x] Reverse the inner row at scale 1.5. Use `--reorder` to move the
  grid on the second 12-point layout and restore it at width 20.
  Those 1,536 layouts check 9,216 nodes and 19,944 visits. Run
  `--reorder-axes` for the other 15 combinations of owner axis,
  direction and grid ratio. Each arithmetic mode checks 23,040 more
  layouts, 138,240 nodes, 402,808 visits and 16,832 callback offers.
  Key 196 checks the row's overflow during a label read. Keys 206 and
  207 separate an assigned height from a percentage reference. Key
  1344 lets a grid grow from a ratio offer of 3 to its tile's natural
  height of 10. Key 1732 keeps the two labels cached after a resize.
- [x] Apply conflicting main-axis limits to a measured ratio in a
  column. With basis 8, minimum 12, maximum 7 and top padding 7,
  the label's width is 10.5 before rounding and 11 afterwards. Its
  height stays 12 while its growing sibling gets 93 of 100 points.
  Shrinking to 24 and returning to 100 also checks the cached result.
- [x] Run [rounding_limits](../scaffolding/tests/flexbox/rounding_limits.tower)
  at ten scales including zero, subnormal and maximum finite values.
  Compare 570 scalar samples and 240 retained histories in each mode.
  The 2,160 layouts check 6,480 nodes and 632 measurements. At scale
  one a box of width 6.25 at absolute left −2 rounds to width 6.
  Text rounds to 7 whether measured or marked manually.
- [x] Keep an exact cross size of 6 in the measured cache even when
  a minimum of 12 and maximum of 7 yield a box of size 12. The first
  pass has one callback, one layout, one cached layout and a peak
  cache size of one. Check the clean pass too, in all four axes with
  both points and percentages in a 100-point owner.
- [x] Resolve a measured column child's 6% width against the parent's
  100-point maximum when transferring a ratio of 1.5. Its raw size
  is 6 by 4 without calling the label. For a separate RTL label, cap
  the outer width before removing its physical margins. Reversing
  the left and right margins changes the exact callback width from
  9 to 5 and the box width from 7 to 12. Check both across a resize.
- [x] Check loose and exact width limits for RTL labels. A 7% limit
  on a 12-point line with five points of logical margins and three
  physical points leaves a raw width of 2.84. The fitted row rounds
  to 8, the label to 3. No extra cached visit or overflow occurs.
- [x] Keep the measured basis for shrink weights when the hypothetical
  size has already reached a conflicting bound. Test a 100-point row
  with two growing and shrinking children. After resizing to 24, the
  second child's raw width is 9, 7 or 20.5 depending on direction,
  ratio and the first child's limits. Recheck after restoring width.
- [x] Check the case where padding equals a conflicting maximum. The
  basis is 8, the maximum and padding are 7, and the minimum is 12.
  A measured child with ratio 1.5 uses 7 to calculate its height.
  Its width is 12 and its height rounds to 5.
- [x] Check the real deficit after shrinking a measured label and
  an unmeasured leaf with a point basis. In a 25-point container
  with four points of padding the children finish at 12 and 14.
  Count overflow in both axes. When the line already used the
  smaller bound, applying the difference a second time loses the
  overflow flag.
- [x] Compare a point and a percentage basis with a 44.5% minimum
  and a 7% maximum. At 23.25 points the margin can round the
  offer just past the maximum. Check the frame of 6.5 and the
  following child's position in a reversed column. When only the
  maximum limits the parent, the sibling shrinks from 20 to 15.
  Exercise a return to an indefinite size and check layout visits.
- [x] Exercise a repeated grid before and after a dirty label in
  a wrapping row. Reduce the outer width from 20 to 12. The grid
  stays two points high and the tile ten, yet the tile must have
  a new layout. Compare each occurrence's visits in order.
- [x] Reorder a shared grid in a row with explicit dimensions.
  Compare the position of each occurrence and whether it receives
  a new layout when its neighbor changes.
- [x] Fit a wrapping row with automatic width under a finite parent
  offer. The row can measure under that limit before its final layout.
  Compare the tile's new-layout flag when a dirty label moves between
  two occurrences of the grid.
- [x] At width 12, remove the last occurrence of the six-point grid
  after a seven-point label. Finish the grid's cached stretch before
  laying out the next line. Check those two visits and a row height
  of 15 under default errata with WebFlexBasis.
- [x] With all errata off, fit a wrapping row once at its specified
  width. Keep the finite height offer separate from the reference
  height for percentages. Stretch a grid with a ratio at its measured
  height before line alignment. When the label returns between two
  grids, it must see the row's overflow during measurement.
- [x] Check six repeated child lists over ten steps, at automatic and
  explicit widths, under seven combinations of row and tree errata.
  Compare every visit and the flags observed by the label. Also check
  the 130-point wrapping row and its 14 visits under strict sizing.
- [ ] Vary percentage minima and ratios beyond the six row shapes.
  Exercise deeper shared grid occurrences with a changed child list.
- [x] Leave a measured label's 10% Start margin unresolved in an
  automatic row with FlexLegacyPercentWidth. A single 10-point label
  fits without overflow. Removing that flag resolves the margin to 1
  on the second pass. After a resize to 44 both policies use 4.4.
  Exercise both directions for the label and its owner.
- [x] Wrap a measured item with mixed logical and physical point margins.
  With Left 3, Right 9 and Start 8 the line counts 17 in either text
  direction. A 10-point label and its 20-point sibling wrap at width 44.
  Exchanging the physical margins leaves both on the first line. Test
  both parent directions and both label directions.
- [x] Compare [wrapped contributions](../scaffolding/tests/flexbox/signed_wrap.tower)
  with a trailing negative margin in both directions. A row of width
  90 still fits a 100-point offer even when the first two contributions
  sum to 120. Floors at 70 and 85 leave the width at 90. A floor at
  95 raises it to 95. All eight layouts match in each mode.
- [x] Change the height of a [capped column](../scaffolding/tests/flexbox/stretch_column.tower)
  and its owner. Exercise both column directions, percentage and
  point bases, caps and a sibling. Stretching can supply a line budget
  while leaving percentage heights unresolved. Both modes matched
  2,048 histories, 14,336 layouts and 79,872 node observations.
- [x] Keep one [pending label](../scaffolding/tests/flexbox/pending.tower)
  while acknowledging its neighbor. Check placement, dirty state,
  pending flags, callbacks and visit order. Both modes matched 256
  histories, 1,280 layouts, 15,488 node checks, 5,280 visits and
  416 calls. In seed 64 a taller offer remeasures both labels but
  only the previously pending label stays flagged.
- [x] Swap an owned, detached clone with a different reference baseline.
  Leave its column clean, then resize only its peer. Both choices of
  reference child and both after-insertion controls match Yoga. The
  [portable check](../scaffolding/tests/flexbox/children_test.tower)
  observes the peer at 1 or 11 points.
- [x] Stretch a [ratio grid](../scaffolding/tests/flexbox/grid_test.tower)
  before the baseline peer on the next line. Check its height on one
  line and the deferred layout when the top margin is automatic.
  In both x64 modes, 1,280 histories of ten calls matched 48,000
  node observations and 90,384 visits after changes to margins,
  direction and available width.
- [x] Combine physical and logical margins in RTL. Check a
  [lane panel](../scaffolding/tests/flexbox/lane_test.tower) with
  and without a ratio. With Start 1 and Left 2 the first stretch
  uses width 4. An automatic top margin bypasses it at width 6.
  In a stretched row, disabling lanes uses the ordinary flex rules
  and can reduce the final width to zero.
- [ ] Extend baseline readers to other nested lines. Check
  child-list changes and callbacks with overlapping ownership. Proving
  the absence of external readers and discovering
  unreachable groups automatically remain outside the group operation.
- [ ] Extend generated work to arbitrary edits, invalid inputs and
  extreme layout dimensions. Verify dirty propagation and
  cache eviction across mixed layout and measurement queries. Check
  shared subtrees with arbitrary edits and callbacks. Strengthen storage
  lifetimes with proofs and reduce the per-node cost of unused cache slots.
- [x] Measure 1,024 width edits in 1,057-node regular, uneven,
  measured and grid rows. The [grid comparison](../scaffolding/tests/flexbox/grid_overflow.tower)
  came from separately resizing those rows. See the journal for the
  timing protocol, allocation limits and sample results.
- [x] Reuse a positive plain-row check in its immediate basis
  preview. On the 1,057-node workload the two consecutive checks
  inspected 2,048 children per regular edit and 2,050 per measured
  edit. Reuse reduced these to 1,024 and 1,025. The result is local
  to the query and expires before callbacks. In a separate timing
  run, reusing the check reduced median paired CPU time per width
  edit by 7.28% and 7.34% on regular and measured rows. Unchanged
  calls cost roughly 1.4 ns more. These results compare two Tower
  builds on this one tree.
- [ ] Vary tree depth, numbers of measured cells and edits per frame.
  Measure allocation and throughput under simultaneous updates.
  After correctness, implement compute shaders and validate CPU and
  GPU parity on supported hardware.

## Future Temporal integration

Finish the Yoga behavior and test port first. The longer-term goal is a
React-like UI in which a change updates only the affected UI outputs.
Temporal is developing a heuristic to choose between replaying the
affected history and running the whole computation again. A window
resize can change nearly every box. Either path must produce the same
UI for the same edits. Flexbox has no integration with that heuristic
yet.

Keep the input edit, the work performed and the output changes separate.
One label can move its siblings or change an ancestor's size. A cached
subtree can move in screen space even when its local coordinates stay
fixed. The dirty and new-layout flags describe Yoga's layout protocol.
They cannot by themselves identify the minimal UI update. In particular,
a changed root can still lead `flex_publish` through its descendants.

Scale changes can also affect an unvisited child. On a cached row a
grandchild with raw width 11 stays at 11 when its scale changes from
1 to 1.25 and the root hits its cache. An edit to the row's sibling
causes publication. Both engines now report 11.2 without setting the
grandchild's new-layout flag. In RTL the screen x can change from 89
to 88.8 as well. Retain scale changes across cache hits. Compare
published screen rectangles by stable UI identity after layout,
including removals, before acknowledging flags. Use this full
comparison to validate any selective traversal.

Use the same committed layout state for both strategies. On a root
with automatic width and a pixel scale of one, a resize from
10.4998779296875 to 10.49993896484375 can hit the sizing cache.
The retained root stays 10 pixels wide. A new root at the second
width rounds to 11. Tower and Yoga agree on both paths. The reverse
resize reverses the difference. Test loss of layout history separately
from rerunning application code with retained layout state.

The [nested baseline comparison](../scaffolding/tests/flexbox/grid_baseline_edits.tower)
gives another small example. Pass 1 leaves every screen rectangle
unchanged while the root reports a new layout. In seed `6145`, pass 8
moves the outer grid down 9.25 points. All six rectangles move and
only three nodes report new layouts. Both engines agree on each flag
and on the change to each screen rectangle. A renderer that moves a
whole cached layer can apply that shift once. These observations
measure layout outputs and do not count renderer writes.

With `--row --window`, narrowing by a quarter point on pass 2
changed 32,168 of 65,536 boxes on x64. Of those, 2,016 had no new
layout flag. Another 30,008 flags belonged to unchanged boxes.
Across the two returns to the original viewport, 1,120 of 131,072
node observations differed from the first layout in both engines.
Compare selective and full replay with the same retained layout
history, and track fresh construction as a separate control.

- [ ] Give each UI element stable identity across insertion, removal,
  reordering, cloning and slot reuse. Record authored inputs, text and
  font revisions, external constraints, direction and pixel scale.
- [ ] Replay identical edits with a full rerun, with minimal replay where
  valid and with Temporal choosing automatically. Check retained layout
  state against the incremental C++ oracle. Compare the final UI and
  every node's geometry against a full run. Keep a separate record of
  callback arguments, ordering and any observable side effects.
- [ ] Derive expected UI changes from complete before and after snapshots.
  Include content changes with equal dimensions, ancestor motion,
  visibility, clipping and removed elements. Check the actual updates for
  missed changes and redundant writes. A no-op should publish no UI changes.
- [ ] Exercise one leaf edit, a wrap across lines, a list reorder, repeated
  edits and reversals, and narrow and wide window resizes. Test transitions
  in both directions between replay and a full run. Include invalid or
  unavailable history and check the full rerun fallback.
- [ ] Record which path Temporal chose, work visited or replayed, measured
  leaves, UI writes, retained bytes, allocations and latency. Compare
  against always rerunning for both local and widespread edits. Preserve
  failing traces as small Tower regressions.

[Publication histories](../scaffolding/tests/flexbox/publication.tower)
already check consumed layout flags, visibility and width changes against
Yoga. Include [a fitted lane](../scaffolding/tests/flexbox/lane_descendants.tower)
with `--start --one 5`. Shrinking a 70-point owner to 29 points and
restoring it can require a fresh layout notification for a grandchild
whose rectangle stays the same. Also replay `--lane-panels` from the
[JVM tests](flexbox-bindings.md#tower-host-checks). No intermediate
layout should reach the UI when a later callback throws. Some earlier
measurements can be reused on the successful retry. Validation of actual
Temporal replay, the heuristic and UI updates remains open.

The retained-list experiment recorded in the journal uses stable keys,
visible order, clipped rectangles and paint values. Over 34 frames,
skipping publication when visible colors and boxes matched
missed 20 writes, including additions and removals. Rewriting made 71
redundant writes. A second replay varied color and clipping with
fixed layout over 30 frames. Losing an edit while a child was clipped
left stale paint on six frames despite matching write counts and kinds.
Check the complete ordered output as well as the writes. These CPU
experiments scan the list on every frame. Temporal and an actual
renderer have yet to run this comparison.

### CPU baseline for the future UI tests

[ui_changes.tower](../scaffolding/tests/flexbox/ui_changes.tower)
uses a 65-node list with 16 rows. It checks the retained tree against
Yoga after every pass and compares raw dimensions and screen rectangles
with a fresh Tower layout. The rows contain a label with an explicit
width and two flexible neighbors. Each history includes idle passes,
a label width edit, a window resize and both reversals.

Run `ui_changes 65536` for the complete sequence. An optional second
argument gives the first seed. For example, `ui_changes 1024 1025`
covers seeds 1,025 through 2,048. The count defaults to 4,096 and
the first seed to one. A range must stay within the nonzero 32-bit
seed space. Each history has private trees, so ranges can run on
separate workers. Compare all seven rows per range before adding the
totals. The x64 and emulated Arm64 checks use 64 ranges of 1,024
histories per arithmetic mode.

| Operation | Changed screen rectangles | New-layout flags | Layout events excluding cache hits |
| --- | ---: | ---: | ---: |
| No change | 0 | 1 | 0 |
| Widen one label | 3 | 20 | 5 |
| Resize, left to right | 49 | 65 | 49 |
| Resize, right to left | 65 | 65 | 49 |

On these inputs the right-to-left resize also moves each fixed-width
label. A layout event count excludes visits during publication and
cannot predict the number of UI writes. These are layout results only.

## Reproduction on Linux x64

Start in Tower. Keep the read-only reference next to it. This example
uses a separate build directory and an evidence directory. The recorded
run used `../yoga-baseline.4MsuRH`, GCC 12.2, GTest 1.12.1, OpenJDK 17,
LLVM 19 and a source-built Linux compiler. Use the source compiler
for the hexadecimal binary32 literals in the library tests.

Some hosted comparisons need extra linker inputs. Install libffi
development files for the Linux grid probe. Its calls use the pinned
libstdc++ result layouts and the platform calling convention. The
generation rollover tests use libatomic and a linker alias for the
reference counter. These dependencies apply only to test executables.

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

Run the 412 library tests, the 304 checks in the
[observer suite](../scaffolding/tests/flexbox/observer_suite.tower),
the 72 [grid tests](../scaffolding/tests/flexbox/grid_test.tower),
six [grid regressions](../scaffolding/tests/flexbox/grid_witness_test.tower),
and twelve [lane tests](../scaffolding/tests/flexbox/lane_test.tower)
without Yoga. Run the executable example separately. The observer suite groups
104 lifecycle tests, 38 distribution tests, 108 event tests, 49 style tests
and five JVM tests. Separate grid discovery keeps the inputs within the
compiler's semantic memory budget. CTest runs these 806 declarations with one and
four compiler jobs. Two pairs share compilation of the Flexbox library.
Each pair has 120 seconds, the combined allowance of its two former groups.
Add each new companion to exactly one group.

- [Layout](../scaffolding/tests/flexbox/layout_suite.tower) includes 131 layout checks
  and 353 [sizing, distribution, baseline and value checks](../scaffolding/tests/flexbox/sizing_suite.tower).
- [Style](../scaffolding/tests/flexbox/style_suite.tower) includes 169 style, configuration and event checks
  and 153 [tree ownership and model checks](../scaffolding/tests/flexbox/component_suite.tower).

Include new test-side imports in the relocated kit in `cmake/TowerLanguageTestSuite.cmake`.
Update its count in `cmake/TowerLanguageTests.cmake.in` and compare the
combined file and line list against all five local entries.

With four build jobs the language runner gives CTest three slots.
Each single-worker Flexbox check runs alone in that queue, with layout and sizing
first. The four-worker checks share a lock and can run alongside one
independent language check. Other release stages can run concurrently.

```sh
export PATH=/usr/lib/llvm-19/bin:"$PATH"
b="$out/native"
cmake -S . -B "$b" -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PROJECT_scaffolding_INCLUDE="$PWD/cmake/TowerBackend.cmake" \
  -DTOWER_NATIVE=ON -DTOWER_DRIVER_TESTS=ON -DTOWER_EXECUTION_TESTS=ON -DTOWER_FORMAT_TESTS=ON \
  -DTOWER_BOOTSTRAP_COMPILER="$PWD/bootstrap/linux-x64/tower" -DCMAKE_C_COMPILER=/usr/lib/llvm-19/bin/clang \
  -DCMAKE_CXX_COMPILER=/usr/lib/llvm-19/bin/clang++ -DLLVM_DIR=/usr/lib/llvm-19/lib/cmake/llvm
cmake --build "$b" --target tower-language-tests --parallel 7
ctest --test-dir "$b" --no-tests=error --output-on-failure -R '^tower-selected-flexbox-(layout-sizing|components-style)-jobs-(1|4)$'
tc="$b/tower"
src=scaffolding/tests/flexbox
for unit in scaffolding/library/flexbox.tower "$src"/{observer_suite,grid_test,grid_witness_test,lane_test}.tower; do
  flags=()
  if [ "$unit" != scaffolding/library/flexbox.tower ]; then flags=(--test-suffix _ci_test.tower); fi
  "$tc" --test "$unit" "${flags[@]}" --test-details --jobs 4 || exit 1
  for jobs in 1 4; do
    "$tc" --test "$unit" "${flags[@]}" --test-details --jobs "$jobs" \
      --test-native-runtime "$b/guest-native-test.o" --link "$b/tower-compiler-bytes.o" \
      --link "$b/tower-compiler-utf8.o" --link "$b/libtower-compiler-memory.a" || exit 1
  done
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
for name in differential measure cache_cases fixtures bindings mutations aspect minimum reflow edge_cases publication percentages row_basis scroll_fit packed_values grid_measure grid_constraints grid_mixed grid_nested grid_leaf peers fractional_lines column_growth implicit trailing wrap_controls wrap_percent small_wrap deep_edits nested_bounds display_switch deep_percent short_panel loose_insets percent_flex chain_cost wrap_width zero_content bounded_padding panel_alignment fitted_extent wrapped_size offer_sample wrapped_position root_limits root_responses resize_trace nested_sharing constraint_visits cached_stretch eviction_visits rollover scroll_nested extent_overflow replay_wrap line_limits narrow_row release_panel second_stretch deep_visits absolute_deep irregular alignment_values grid_direction containing_blocks overlay_edits grid_copy copy_release line_range share_limits track_responses callback_changes shared_order finalize_group lifetime clone_edges weighted_spans grid_cascade grid_single_fraction track_residual registered_ratios registered_deficit fitted_cursor relayout_pairs native_grid grid_offers baseline_pairs grid_baseline_edits resize_axes event_minimum span_intrinsic width_minimums finite_inputs repeat_precision lane_ties lane_offsets lane_margins grid_offsets nested_tracks crossing_tracks grid_tracks gutter_edits signed_bounds auto_basis grid_area enum_labels default_warnings absolute_events nested_visits grid_visits clone_visits measurement_payloads logger_warnings rollback workloads ui_changes baselines properties column_ceiling registered_children registered_minimum native_baselines measure_pairs measure_controls registered_basis rounded_pairs pixel_edits intrinsic_peers native_placement release_state inventory; do
  "$tc" "$src/$name.tower" --library --emit object --jobs 4 -o "$out/$name.o" || exit 1
done
for name in differential measure cache_cases mutations aspect minimum reflow edge_cases publication percentages row_basis scroll_fit packed_values grid_measure grid_constraints grid_mixed grid_nested grid_leaf peers fractional_lines column_growth implicit trailing wrap_controls wrap_percent small_wrap deep_edits nested_bounds display_switch deep_percent short_panel loose_insets percent_flex chain_cost wrap_width zero_content bounded_padding panel_alignment fitted_extent wrapped_size offer_sample wrapped_position logger_warnings rollback workloads ui_changes baselines column_ceiling properties; do
  clang++-19 "$out/$name.o" "$out/host.o" "$base/yoga/libyogacore.a" -o "$out/$name" || exit 1
done
for name in fixtures bindings alignment_values grid_direction containing_blocks overlay_edits grid_copy copy_release line_range share_limits finite_inputs repeat_precision lane_ties lane_offsets lane_margins grid_offsets nested_tracks crossing_tracks grid_tracks gutter_edits signed_bounds auto_basis grid_area enum_labels; do
  clang++-19 "$out/$name.o" "$out/host.o" "$base/CMakeFiles/yogatests.dir/util/TestUtil.cpp.o" \
    "$base/yoga/libyogacore.a" -o "$out/$name" || exit 1
done
"$tc" scaffolding/host/guest_posix.tower --library --emit object --jobs 4 -o "$out/guest-writer.o" || exit 1
clang++-19 "$out/default_warnings.o" "$out/guest-writer.o" "$out/host.o" \
  "$base/yoga/libyogacore.a" -o "$out/default_warnings" || exit 1
clang-19 "$out/inventory.o" "$out/host.o" -o "$out/inventory"
event=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE
for name in grid_bidi shared_grids auto_lines grid_limits grid_fractional lane_queries lane_spans lane_descendants lane_grid lane_wrappers; do
  "$tc" "$src/$name.tower" --library --emit object --jobs 4 -o "$out/$name.o" || exit 1
  wrap=()
  case "$name" in grid_fractional|lane_spans|lane_descendants|lane_grid) wrap=(-Wl,--wrap="$event") ;; esac
  clang++-19 -fuse-ld=lld "$out/$name.o" "$out/host.o" "${wrap[@]}" \
    "$base/CMakeFiles/yogatests.dir/util/TestUtil.cpp.o" "$base/yoga/libyogacore.a" -o "$out/$name" || exit 1
  "$out/$name" || exit 1
done
"$out/grid_bidi" --from-flex || exit 1
"$out/auto_lines" --nowrap || exit 1
"$out/shared_grids" --row || exit 1
"$out/shared_grids" --original || exit 1
"$out/shared_grids" --row --original || exit 1
"$out/shared_grids" --spans || exit 1
for scene in "" --row; do
  for labels in "--text" "--original --text" "--versions" "--versions --chain"; do
    "$out/shared_grids" $scene $labels || exit 1
    rc=0
    log="$out/shared$scene-${labels// /-}-order.log"
    "$out/shared_grids" $scene $labels --swap 1 64 > "$log" || rc=$?
    test "$rc" = 1 || exit 1
    grep -q 'failures=64 differences=128$' "$log" || exit 1
  done
  rc=0
  log="$out/shared$scene-chain-control.log"
  "$out/shared_grids" $scene --versions --chain --wrong 1 64 > "$log" || rc=$?
  test "$rc" = 1 && grep -q 'failures=64 differences=64$' "$log" || exit 1
done
for scene in "" --row --spans; do
  rc=0
  "$out/shared_grids" $scene --wrong 1 64 > "$out/shared$scene-control.log" || rc=$?
  test "$rc" = 1 || exit 1
  grep -q 'failures=64 differences=64$' "$out/shared$scene-control.log" || exit 1
done
"$out/lane_queries" 1921 3840 || exit 1
"$out/lane_spans" --one || exit 1
"$out/lane_spans" --nested || exit 1
"$out/lane_spans" --nested --one || exit 1
"$out/lane_descendants" --one || exit 1
for parent in --grid --flex; do
  "$out/lane_descendants" "$parent" || exit 1
  "$out/lane_descendants" "$parent" --one || exit 1
done
"$out/lane_descendants" --start || exit 1
"$out/lane_descendants" --start --one || exit 1
"$out/lane_descendants" --grid --start || exit 1
"$out/lane_descendants" --grid --start --one || exit 1
status=0
"$out/lane_grid" --omit 1 480 > "$out/lane_grid-control.log" || status=$?
test "$status" = 1 || exit 1
grep -q 'streams=480 failed=480$' "$out/lane_grid-control.log" || exit 1
clang++-19 -fuse-ld=lld "$out/registered_children.o" "$out/host.o" \
  "$base/CMakeFiles/yogatests.dir/util/TestUtil.cpp.o" -Wl,--wrap="$event" \
  "$base/yoga/libyogacore.a" -o "$out/registered_children" || exit 1
"$out/registered_children" || exit 1
"$out/column_ceiling" || exit 1
clang++-19 -fuse-ld=lld "$out/native_placement.o" "$out/host.o" \
  "$base/CMakeFiles/yogatests.dir/util/TestUtil.cpp.o" "$base/yoga/libyogacore.a" \
  /usr/lib/x86_64-linux-gnu/libffi.a -o "$out/native_placement" || exit 1
"$out/native_placement" || exit 1
"$out/native_placement" --variants || exit 1
"$tc" "$src/shared_boxes.tower" --library --emit object --jobs 2 -o "$out/shared_boxes.o" || exit 1
clang++-19 -fuse-ld=lld "$out/shared_boxes.o" "$out/host.o" \
  "$base/CMakeFiles/yogatests.dir/util/TestUtil.cpp.o" "$base/yoga/libyogacore.a" \
  -o "$out/shared_boxes" || exit 1
"$out/shared_boxes" || exit 1
"$tc" "$src/mixed_siblings.tower" --library --emit object --jobs 2 -o "$out/mixed_siblings.o" || exit 1
clang++-19 -fuse-ld=lld "$out/mixed_siblings.o" "$out/host.o" \
  "$base/CMakeFiles/yogatests.dir/util/TestUtil.cpp.o" "$base/yoga/libyogacore.a" \
  -o "$out/mixed_siblings" || exit 1
"$out/mixed_siblings" || exit 1
"$out/shared_boxes" --ordinary || exit 1
"$tc" "$src/shared_caps.tower" --library --emit object --jobs 2 -o "$out/shared_caps.o" || exit 1
clang++-19 -fuse-ld=lld "$out/shared_caps.o" "$out/host.o" \
  "$base/CMakeFiles/yogatests.dir/util/TestUtil.cpp.o" "$base/yoga/libyogacore.a" \
  -o "$out/shared_caps" || exit 1
for limits in "" --both; do
  for display in "" --ordinary; do
    for wrap in "" --wrap --reverse; do
      for align in "" --start; do
        "$out/shared_caps" $limits $display $wrap $align 1 4096 || exit 1
      done
    done
  done
done
rc=0
"$out/shared_caps" --both --wrong 1 64 > "$out/caps-control.log" || rc=$?
test "$rc" = 1 && grep -q 'failures=64 differences=64$' "$out/caps-control.log" || exit 1
"$tc" "$src/shared_bounds.tower" --library --emit object --jobs 1 -o "$out/shared_bounds.o" || exit 1
clang++-19 -fuse-ld=lld "$out/shared_bounds.o" "$out/host.o" \
  "$base/yoga/libyogacore.a" -o "$out/shared_bounds" || exit 1
"$out/shared_bounds" > "$out/shared_bounds.log" || exit 1
tail -1 "$out/shared_bounds.log"
"$out/cache_cases" --replay || exit 1
for name in registered_minimum native_baselines measure_pairs measure_controls registered_basis rounded_pairs pixel_edits intrinsic_peers; do
  extra=()
  if [ "$name" = registered_minimum ]; then
    extra+=("$base/CMakeFiles/yogatests.dir/util/TestUtil.cpp.o" -latomic
      -Wl,--defsym=oracle_generation=_ZN8facebook4yoga23gCurrentGenerationCountE
      -Wl,--export-dynamic-symbol=oracle_generation)
  fi
  if [ "$name" = measure_pairs ] || [ "$name" = measure_controls ] || [ "$name" = registered_basis ]; then
    extra+=("$out/guest-writer.o")
  fi
  clang++-19 -fuse-ld=lld "$out/$name.o" "$out/host.o" "${extra[@]}" \
    -Wl,--wrap="$event" "$base/yoga/libyogacore.a" -o "$out/$name" || exit 1
  "$out/$name" || exit 1
done
for name in absolute_events nested_visits grid_visits grid_baseline_edits resize_axes track_responses callback_changes shared_order finalize_group lifetime clone_edges weighted_spans grid_cascade grid_single_fraction track_residual registered_ratios registered_deficit fitted_cursor relayout_pairs native_grid grid_offers baseline_pairs event_minimum span_intrinsic width_minimums clone_visits measurement_payloads root_limits root_responses resize_trace nested_sharing constraint_visits cached_stretch eviction_visits rollover scroll_nested extent_overflow replay_wrap line_limits narrow_row release_panel second_stretch deep_visits absolute_deep irregular release_state; do
  clang++-19 -fuse-ld=lld "$out/$name.o" "$out/host.o" -Wl,--wrap="$event" \
    "$base/yoga/libyogacore.a" -o "$out/$name" || exit 1
  if [ "$name" != deep_visits ]; then "$out/$name" || exit 1; fi
done
for name in alignment_values containing_blocks overlay_edits grid_copy copy_release line_range share_limits finite_inputs repeat_precision lane_ties lane_offsets lane_margins grid_offsets nested_tracks crossing_tracks grid_tracks gutter_edits signed_bounds auto_basis grid_area enum_labels; do
  "$out/$name" || exit 1
done
"$out/finite_inputs" --negative || exit 1
"$out/share_limits" --decimal || exit 1
"$out/repeat_precision" --wide || exit 1
"$out/callback_changes" --equal || exit 1
"$out/span_intrinsic" --pair || exit 1
"$out/span_intrinsic" --edges || exit 1
"$out/span_intrinsic" --cross || exit 1
"$out/span_intrinsic" --cross --pair || exit 1
"$out/span_intrinsic" --cross --edges || exit 1
"$out/irregular" --branches 1 4096 || exit 1
"$out/irregular" --minimums 1 4096 || exit 1
for shape in --large --wide; do
  "$out/irregular" "$shape" 1 4096 || exit 1
  "$out/irregular" "$shape" --minimums 1 4096 || exit 1
done
"$out/clone_visits" --live || exit 1
"$out/clone_visits" --rebind || exit 1
"$out/clone_visits" --live --late || exit 1
"$out/clone_visits" --live --silent || exit 1
"$out/clone_visits" --absolute-contents || exit 1
"$out/clone_visits" --grid || exit 1
"$out/grid_baseline_edits" --wrapper || exit 1
"$out/grid_baseline_edits" --lanes || exit 1
"$out/grid_baseline_edits" --wrapper --lanes || exit 1
"$out/grid_baseline_edits" --levels || exit 1
"$out/grid_baseline_edits" --row || exit 1
"$out/default_warnings" || exit 1
for edits in "" --edits; do
  "$out/grid_direction" $edits || exit 1
  "$out/grid_direction" $edits --from-flex || exit 1
done
"$out/grid_visits" --interleaved || exit 1
"$out/grid_nested" || exit 1
"$out/grid_leaf" || exit 1
for name in implicit trailing wrap_controls wrap_percent small_wrap nested_bounds display_switch deep_percent short_panel loose_insets percent_flex chain_cost wrap_width zero_content bounded_padding panel_alignment fitted_extent wrapped_size offer_sample wrapped_position; do "$out/$name" || exit 1; done
"$out/wrap_width" --columns || exit 1
for mask in 4 8 12 98 150 311 535 644 952 1019 1021 1023; do
  "$out/deep_edits" 1 4096 "$mask" || exit 1
  "$out/deep_visits" 1 4096 "$mask" || exit 1
done
"$out/fractional_lines" || exit 1
"$out/column_growth" || exit 1
"$out/measurement_payloads" --invalid || exit 1
"$out/peers" 1 65536 || exit 1
clang++-19 -std=c++20 -O2 -ffp-contract=off -I../yoga -c ../yoga/fuzz/FuzzLayout.cpp -o "$out/original.o" || exit 1
"$tc" "$src/numeric_layout.tower" --library --emit object --jobs 4 -o "$out/numeric_layout.o" || exit 1
clang++-19 -fuse-ld=lld "$out"/{numeric_layout,host,original}.o -Wl,--wrap=YGNodeFreeRecursive \
  "$base/yoga/libyogacore.a" -o "$out/numeric_layout" || exit 1
"$out/numeric_layout" > "$out/numeric.log" || exit 1
"$out/numeric_layout" 13574 || exit 1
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
"$out/reflow" --fixed 12 || exit 1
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
"$out/grid_measure" 1 65536
"$out/grid_measure" 1
"$out/grid_constraints" 1 65536
"$out/grid_constraints" 42
"$out/grid_mixed" 1 65536
"$out/grid_mixed" 323146
"$out/grid_mixed" --placements 1 65536
"$out/logger_warnings" 1 65536
"$out/rollback" 1 65536
"$out/workloads" > "$out/workloads.log" || exit 1
"$out/ui_changes" 65536
for target in wasm32-unknown-unknown x86_64-unknown-linux-gnu; do
  for mode in --interpret --interpret-fast; do
    "$tc" "$src/slots_profile.tower" --profile stronghold --target "$target" "$mode" --jobs 1 > "$out/$target$mode.log" || exit 1
    grep -Fxq '1' "$out/$target$mode.log" || exit 1
  done
done
"$tc" "$src/rejections.tower" --library --emit object --jobs 2 -o "$out/rejections.o" || exit 1
clang-19 "$out/rejections.o" "$out/host.o" -o "$out/rejections" || exit 1
"$out/rejections" || exit 1
cd ../yoga
"$out/fixtures" gentest/fixtures/*.html > "$out/top-level.log"
"$out/fixtures" gentest/fixtures/*.html gentest/fixtures/grid/*.html gentest/fixtures/grid/taffy/*.html > "$out/fixtures.log" || exit 1
rc=0
"$out/fixtures" --swap-repeat gentest/fixtures/*.html gentest/fixtures/grid/*.html \
  gentest/fixtures/grid/taffy/*.html > "$out/swap-repeat.log" || rc=$?
test "$rc" = 1 && test "$(grep -c '^DIFF .* track-setup mismatch$' "$out/swap-repeat.log")" = 29 &&
  grep -Fxq 'fixtures cases=1183 pass=1153 fail=29 unsupported=0 visits=10878 skipped=1' "$out/swap-repeat.log" || exit 1
"$out/bindings" java java/tests/generated/com/facebook/yoga/*.java > "$out/java.log"
"$out/bindings" js javascript/tests/generated/*.test.ts > "$out/js.log"
```

The full run should report 1,183 cases, 1,182 passes, zero failures,
zero unsupported inputs and one skip for HTML. Each binding should
report 1,095 cases, 1,094 passes and one skip. The native-only
inventory below deliberately leaves all bindings open. To reproduce
the full table, [run the binding and generator suites](flexbox-bindings.md)
and provide the four binding reports, JVM callback log, three workload
logs, numeric layout log and generator TAP file.
Provide the successful fixture log. The reader checks the count,
names and skip status of fixture outcomes against the native report.

```sh
"$out/inventory" "$out/fixtures.log" "$base/yoga.xml" "$out/asserts.xml" "$out/jni.xml" \
  $(git ls-files 'java/tests/*.java' 'java/tests/*.kt' 'javascript/tests/*.test.*' 'benchmark/*.c' 'fuzz/*.cpp') > "$out/native-only.tsv"
cut -f1,2,6 "$out/native-only.tsv" | sort | uniq -c
```

Return to Tower for the independent worker check. The counter reports
how many requests ran on threads other than the caller. That count can
vary across runs. The caller waits in each batch until a worker has
started a request, so every batch has more than one thread at work.

The complete check runs both programs on Windows, Linux and macOS with
the checker for data races. For only these two, run
`sh .githooks/check "threads/races: batches of Flexbox" "threads/races: owner of a Flexbox leaf"`.
The commands here build them without that checker on Linux.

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
"$tc" "$src/owner_access.tower" --numeric-semantics deterministic --library --emit object --jobs 2 -o "$out/owner_access.o"
clang-19 "$out"/{owner_access,work_linux,work_dispatch,memory,worker-host}.o \
  -Wl,--export-dynamic-symbol=work_thread_entry -pthread -ldl -o "$out/access"
for trial in {1..10}; do timeout 45s "$out/access" || exit 1; done
```

### Checking generated fixture setup

The [fixture reader](../scaffolding/tests/flexbox/fixtures.tower)
builds each tree from HTML. The [setup checks](../scaffolding/tests/flexbox/fixture_setup.tower)
compare the parsed inputs with the generated C++ as text. For the
1,182 enabled cases that includes 16,323 style calls across 74 setter
names, the configuration, 5,436 node declarations, 4,254 insertions
and 57 text and measurement pairs. Track and area lists preserve
their internal order. Independent properties may appear in either
order. A two-value gap and equal longhands can represent the same
effective axis values. The checks cover the pinned syntax. They do
not establish browser acceptance of arbitrary CSS.

The readers attach a trace after checking the inputs. A row can
assign a height for stretching without using it to resolve percentages.
The last width query can then have an exact height, even when earlier
queries had no height constraint. Conversely, repeating a fitted row
at the width it just selected can add a spurious query to a nested
label. Both mistakes can leave every rectangle unchanged.

Set `FLEXBOX_TRACE=1` to print the calls and replies for both engines.
Each side allows 256 calls per layout. The reference configuration
context must be free. A full run with `--wrong-text-call` before the
file arguments in each reader changes one recorded reply per case
after layout. Each reader must report 48 failures. In `bindings`,
place the flag after `java` or `js`. The separate `--wrong-text` control
below checks the text itself, including the case with no calls.

In `grid_content_alignment_normal` the old parser selected Stretch
for both content properties. Yoga's generator emits Auto on both.
The child still filled the 120 × 100 grid in both directions. Check
the settings before layout, including the distinction between a
missing property and a declared default. Resolve `align-content: normal` after reading `display`. It must still stretch the flex lines
in `align_content_normal_stretches_flex_lines`.

The four runs use x64 and emulated Arm64, each with separate and
fused sizing. Each run visits 10,878 nodes, including six visits
in the skipped input. Only enabled fixtures earn setup or rectangle
credit. The 17 controls below change comparisons and leave layout
inputs untouched. Their 3,742 failing pairs cover the same 1,182
enabled names. These are overlapping checks.

| Diagnostic | Changed expectation | Failing cases |
|---|---|---:|
| `shape-setup` | `--wrong-insert` increments the child index | 1,157 |
| `shape-setup` | `--wrong-text` appends `!` to the text | 49 |
| `box-setup` | `--wrong-position` exchanges absolute and static | 1,182 |
| `box-setup` | `--wrong-number` adds one to a flex factor, ratio or order | 275 |
| `box-setup` | `--wrong-normal` substitutes Stretch for Auto | 1 |
| `dimension-setup` | `--wrong-dimension` adds one percentage point, including a shorthand 0% basis | 216 |
| `edge-setup` | `--wrong-edges` reads logical Start as physical Left | 25 |
| `track-setup` | `--swap-repeat` exchanges auto-fill and auto-fit | 29 |
| `style-setup` | `--drop-spans` treats spans as line numbers | 38 |
| `style-setup` | `--wrong-area` extends the first area’s right boundary | 7 |
| `style-setup` | `--wrong-flow` changes the flow axis | 15 |
| `style-setup` | `--wrong-display` exchanges grid and grid lanes | 459 |
| `style-setup` | `--wrong-lanes` disables GridLanes | 28 |
| `style-setup` | `--wrong-justify` reads flex-end as end on items or self | 2 |
| `style-setup` | `--wrong-gap` exchanges point and percent units | 107 |
| `style-setup` | `--wrong-web` disables WebFlexBasis | 22 |
| `style-setup` | `--wrong-errata` changes the errata selection | 130 |

```bash
# From the Tower root after linking the separate-sizing fixtures executable.
(
  set -euo pipefail
  export LC_ALL=C FLEXBOX_FUSED_SIZES=0
  unset FLEXBOX_TRACE
  out=$(realpath "${out:-../flexbox-evidence}")
  test -x "$out/fixtures"
  logs=$(mktemp -d "$out/fixture-controls.XXXXXX")
  echo "$logs"
  cd ../yoga
  test "$(git rev-parse HEAD)" = d2023f775376c1e8bf7895983a0f2d34052d22c1
  files=(gentest/fixtures/*.html gentest/fixtures/grid/*.html gentest/fixtures/grid/taffy/*.html)
  test "${#files[@]}" = 239
  "$out/fixtures" "${files[@]}" > "$logs/fixtures.log"
  grep -Fxq 'fixtures cases=1183 pass=1182 fail=0 unsupported=0 visits=10878 skipped=1' "$logs/fixtures.log"
  for flag in --swap-repeat --drop-spans --wrong-{area,flow,display,lanes,justify,gap,web,errata} \
              --wrong-{insert,text,normal,position,number,dimension,edges}; do
    case "$flag" in
      --swap-repeat) group=track ;;
      --wrong-insert|--wrong-text) group=shape ;;
      --wrong-normal|--wrong-position|--wrong-number) group=box ;;
      --wrong-dimension) group=dimension ;;
      --wrong-edges) group=edge ;;
      *) group=style ;;
    esac
    log="$logs/${flag#--}.log"
    rc=0
    "$out/fixtures" "$flag" "${files[@]}" > "$log" || rc=$?
    test "$rc" = 1
    n=$(grep -c "^DIFF .* $group-setup mismatch$" "$log")
    test "$n" = "$(grep -c '^DIFF ' "$log")"
    grep -Fxq "fixtures cases=1183 pass=$((1182-n)) fail=$n unsupported=0 visits=10878 skipped=1" "$log"
    awk -v flag="$flag" '/^DIFF / {print flag, $2}' "$log" >> "$logs/pairs"
    echo "$flag $n"
  done
  for log in "$logs"/*.log; do grep -Fxq 'SKIP grid_percent_items_nested_moderate' "$log"; done
  # Match the union against the successful run, then verify every flag and case pair.
  awk '/^PASS / {print $2}' "$logs/fixtures.log" | sort > "$logs/enabled"
  cut -d' ' -f2 "$logs/pairs" | sort -u | cmp - "$logs/enabled"
  test "$(wc -l < "$logs/pairs")" = 3742
  test "$(sort "$logs/pairs" | sha256sum | cut -d' ' -f1)" = \
    b62867178cc0daf1823ce55ea9dc9a234e5e6b1b2e9a74e539e194ee3312f865
)
```


### Generated Java and JavaScript inputs

[The two binding readers](../scaffolding/tests/flexbox/bindings.tower)
compare the generated settings with each corresponding C++ case.
Each binding has 1,094 enabled cases, 15,203 style calls across 68
setter names and one skip. Each run retains 40,024 enabled geometry
assertions and 10,012 node visits. This checks source data in Tower.
The [original host suites](flexbox-bindings.md) run separately.

The binding readers retain a single All gap slot. Check the slot on
the original node, then expand it on a copy for the two-axis comparison.
The layout uses the original tree. Supply a control after the language
and before the files. From the Yoga root, a run of
`"$out/bindings" java --raw-gaps java/tests/generated/com/facebook/yoga/*.java`
must exit 1 with 59 differences. Use
`"$out/bindings" js --raw-gaps javascript/tests/generated/*.test.ts`
for the JavaScript equivalent. Replace `--raw-gaps` with `--drop-spans`,
`--wrong-normal`, `--wrong-position`, `--wrong-number`,
`--wrong-dimension` or `--wrong-edges` to catch 20, 1, 1,094, 275,
217 or 25 cases respectively per binding.

### Retained measurements across layout generations

Use the x64 host object and debug archive built above. Each command
starts its own process. The default test skips the unrelated calls by
advancing both counters. `--limits` varies old and new width and
height caps, direction, scale, owner width and reuse of the previous
generation. `--short` exercises actual intervening calls.

```bash
"$tc" "$src/public_cycle.tower" --library --emit object --jobs 2 -o "$out/public_cycle.o" || exit 1
clang++-19 -fuse-ld=lld "$out/public_cycle.o" "$out/host.o" \
  "$base/CMakeFiles/yogatests.dir/util/TestUtil.cpp.o" -latomic \
  -Wl,--defsym=oracle_generation=_ZN8facebook4yoga23gCurrentGenerationCountE \
  -Wl,--export-dynamic-symbol=oracle_generation "$base/yoga/libyogacore.a" \
  -o "$out/public_cycle" || exit 1
"$out/public_cycle" || exit 1
"$out/public_cycle" --short || exit 1
"$out/public_cycle" --limits || exit 1
"$out/registered_minimum" --retained || exit 1
"$out/registered_minimum" --cycle || exit 1
"$out/registered_minimum" --directions || exit 1
rc=0
"$out/public_cycle" --wrong > "$out/cycle-control.log" || rc=$?
test "$rc" = 1 && grep -q 'failed_roots=2 differences=6' "$out/cycle-control.log" || exit 1
```

For the much longer run use `"$out/public_cycle" --full`. It makes
4,294,967,302 public layout calls per engine. It never reads or
overwrites the native counter. Prefer the optimized C++ archive
described below for this run. The test prints progress and compares
the unrelated root every 67,108,864 calls and at the end.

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
event=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE
for name in grid_overflow peer_wrap; do
  "$tc" "$src/$name.tower" --library --emit object --jobs 4 -o "$out/$name.o" || exit 1
  clang++-19 -fuse-ld=/usr/bin/ld.lld-19 "$out/$name.o" "$out/host.o" \
    -Wl,--wrap="$event" "$out/release/libyogacore.a" -o "$out/$name" || exit 1
  FLEXBOX_FUSED_SIZES=0 "$out/$name" || exit 1
  rc=0
  FLEXBOX_FUSED_SIZES=0 "$out/$name" --wrong-event > "$out/$name-events.log" || rc=$?
  test "$rc" = 1 && grep -q 'order=64 stats=64 payload=0$' "$out/$name-events.log" || exit 1
done
"$tc" "$src/scroll_offer.tower" --library --emit object --jobs 4 -o "$out/scroll_offer.o" || exit 1
clang++-19 -fuse-ld=/usr/bin/ld.lld-19 "$out"/{scroll_offer,host}.o \
  -Wl,--wrap="$event" "$out/release/libyogacore.a" -o "$out/scroll_offer" || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/scroll_offer" || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/scroll_offer" 1 || exit 1
rc=0
FLEXBOX_FUSED_SIZES=0 "$out/scroll_offer" --wrong > "$out/scroll-control.log" || rc=$?
test "$rc" = 1 && grep -q 'failures=256$' "$out/scroll-control.log" || exit 1
"$tc" "$src/scroll_columns.tower" --library --emit object --jobs 2 -o "$out/scroll_columns.o" || exit 1
clang++-19 -fuse-ld=/usr/bin/ld.lld-19 "$out"/{scroll_columns,host}.o \
  -Wl,--wrap="$event" "$out/release/libyogacore.a" -o "$out/scroll_columns" || exit 1
for group in regular edges legacy legacy-edges; do
  args=()
  count=1024
  seeds=(257 321)
  if [[ "$group" == legacy* ]]; then args+=(--legacy); fi
  if [[ "$group" == *edges ]]; then
    args+=(--edges)
    count=8192
    seeds=(52 138 148 1002)
  fi
  FLEXBOX_FUSED_SIZES=0 "$out/scroll_columns" "${args[@]}" || exit 1
  for seed in "${seeds[@]}"; do
    FLEXBOX_FUSED_SIZES=0 "$out/scroll_columns" "${args[@]}" "$seed" || exit 1
  done
  for control in width flag event; do
    rc=0
    log="$out/column-$group-$control.log"
    FLEXBOX_FUSED_SIZES=0 "$out/scroll_columns" "${args[@]}" "--wrong-$control" > "$log" || rc=$?
    test "$rc" = 1 && grep -q "failures=$count$" "$log" || exit 1
  done
  grep -q "order=$count stats=$count payload=0$" "$out/column-$group-event.log" || exit 1
  for seed in 0 "$((count+1))" -1 1x 2.0 99999999999999999; do
    rc=0
    FLEXBOX_FUSED_SIZES=0 "$out/scroll_columns" "${args[@]}" "$seed" || rc=$?
    test "$rc" = 2 || exit 1
  done
done
"$tc" "$src/viewport.tower" --library --emit object --jobs 4 -o "$out/viewport.o" || exit 1
clang++-19 -fuse-ld=/usr/bin/ld.lld-19 "$out"/{viewport,host}.o \
  -Wl,--wrap="$event" "$out/release/libyogacore.a" -o "$out/viewport" || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/viewport" || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/viewport" 1033 || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/viewport" 9 || exit 1
rc=0
FLEXBOX_FUSED_SIZES=0 "$out/viewport" --wrong > "$out/viewport-height.log" || rc=$?
test "$rc" = 1 && grep -q '^ROW viewport 9 1 0 flags-heights 0 0$' "$out/viewport-height.log" || exit 1
rc=0
FLEXBOX_FUSED_SIZES=0 "$out/viewport" --wrong-event > "$out/viewport-visit.log" || rc=$?
test "$rc" = 1 && grep -q 'order=1 stats=1 payload=0$' "$out/viewport-visit.log" || exit 1
"$tc" "$src/native_keywords.tower" --library --emit object --jobs 1 -o "$out/keywords.o" || exit 1
clang++-19 -fuse-ld=/usr/bin/ld.lld-19 "$out"/{keywords,host}.o \
  "$out/release/libyogacore.a" -o "$out/keywords" || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/keywords" || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/keywords" 34 || exit 1
for control in keyword parent undefined; do
  rc=0
  FLEXBOX_FUSED_SIZES=0 "$out/keywords" "--wrong-$control" > "$out/keywords-$control.log" || rc=$?
  test "$rc" = 1 || exit 1
done
"$tc" "$src/height_limits.tower" --library --emit object --jobs 1 -o "$out/height_limits.o" || exit 1
clang++-19 -fuse-ld=/usr/bin/ld.lld-19 "$out"/{height_limits,host}.o \
  "$out/release/libyogacore.a" -o "$out/height_limits" || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/height_limits" || exit 1
for control in height overflow count; do
  rc=0
  FLEXBOX_FUSED_SIZES=0 "$out/height_limits" "--wrong-$control" > "$out/limits-$control.log" || rc=$?
  test "$rc" = 1 && test "$(grep -c '^DIFF ' "$out/limits-$control.log")" = 1 || exit 1
done
FLEXBOX_FUSED_SIZES=0 "$out/grid_overflow" 6145 || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/peer_wrap" 1043 || exit 1
rc=0
FLEXBOX_FUSED_SIZES=0 "$out/grid_overflow" --wrong > "$out/grid-control.log" || rc=$?
test "$rc" = 1 && grep -q 'failures=64 differences=64$' "$out/grid-control.log" || exit 1
"$tc" "$src/benchmark.tower" --library --emit object --jobs 2 -o "$out/bench.o"
clang++-19 -fuse-ld=/usr/bin/ld.lld-19 "$out"/{bench,host}.o "$out/release/libyogacore.a" \
  -Wl,--wrap=tower_allocate,--wrap=_Znwm,--wrap=_ZnwmRKSt9nothrow_t -o "$out/benchmark"
"$out/benchmark" check
for n in 1 2 3 4 5 6 7; do
  order='tower cpp'
  if ((n % 2 == 0)); then order='cpp tower'; fi
  for mode in $order; do
    /usr/bin/time -v taskset --cpu-list 12 "$out/benchmark" "$mode" > "$out/benchmark-$mode-$n.log" 2>&1 || exit 1
  done
done
```

The external linker starts at the exported C entry point. Compile the
object with `--library` so its allocation counter is initialized in the
object itself. The executable does not call Tower’s startup function.

The benchmark counts requested bytes from Tower allocation and the two
wrapped forms of C++ scalar new. It excludes allocator overhead, stacks,
other allocation entry points and the reference handle table. Setup includes
the first layout. The change loop alternates a cell width between 21 and
16 points. Each process runs all sizes. Peak RSS includes the executable,
libraries and the temporary input tree used to configure the C++ run.

On worker 6, seven alternating pairs on CPU 12 with 1,057 nodes gave
the following median wall times in milliseconds. This run used LLVM 19
and the compiler built from `e3c9d191`. Both loops used
1,024 iterations. Process peak RSS is the median across those runs.

| Implementation | Setup | Cached | Width edits | Setup calls / bytes | Edit calls / bytes | Peak KiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Tower | 1.158 | 0.142 | 119.928 | 1 / 1,166,928 | 0 / 0 | 4,460 |
| C++ | 0.867 | 0.142 | 73.248 | 1,289 / 752,344 | 2,048 / 524,288 | 5,688 |

Both cached loops made zero counted allocations. Tracking generations
increased each Tower node from 1,088 to 1,104 bytes on Linux x64.
The width edit loop processed 8,538 edits per second in Tower and
13,980 in C++. Another seven pairs under heavier test load measured
5,439 and 7,802 respectively. Results cover one tree shape on a shared
host.

## Reproducing the two rounding modes

The 20 seed-based programs at the end of the loop, the four placement
variants and the 65,536 UI histories together matched 28,377,088
histories per x64 mode. The two modes repeat the same inputs. Separate
rounding gave 2,233,156,667 node visits and fused sizing gave
2,233,156,977. The difference comes from automatic minimum sizing.
The nested grid, grid leaf and absolute event matrices are additional.
The counts exclude fixture playback, numerical entry points, benchmark
workloads and reruns. On emulated Arm64 the 12 primary programs with
three 65,536-seed windows matched 2,359,296 histories and 297,372,148
node visits per mode.

Use an x64 CPU with FMA for this comparison. With Clang 19 the default
x64 build above uses two roundings. Compiling the same revision with
`-mfma` changes the result of flex distribution. The comparison drivers
accept `FLEXBOX_FUSED_SIZES=0` (the default) or `1`. They never infer
this setting from a test result. Using the opposite mode on seed 19
must produce a raw-width mismatch for node 2 on pass zero.

From Tower, use the same `out`, `src` and compiler as above. The separate
arithmetic check links libm as a test oracle. The library has no libm
dependency.

The hosted minimum test calls the pinned C++ layout getter. The debug
archive already exports it. For release runs, emit the inline methods
from the original node translation unit. Before changing the pin, ABI
or toolchain, check the layout with Clang's `-Xclang -fdump-record-layouts`.
On both Linux targets the two float optionals occupy four bytes each
and the owner width array begins at byte 20 of `LayoutResults`.

```bash
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_trap,tower_allocate,tower_deallocate,tower_reallocate,tower_strict_float_from_integer,tower_strict_float_to_integer,tower_strict_float_binary,tower_strict_float_convert \
  bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o - | clang-19 -O2 -x ir -c - -o "$out/precision-host.o"
"$tc" scaffolding/host/guest_posix.tower --library --emit object --jobs 4 -o "$out/guest-writer.o" || exit 1
for name in keyword_edits dirty_clone node_diagnostics signed_values grid_visits occurrences lane_slots fixed_peer absolute_edges dual_columns slot_directions inner_slots large_tracks large_repeat callback_rows callback_columns baseline_edits shared_writes nested_layout absolute_margins absolute_offers absolute_grid fitted_labels clip_histories margin_heights mixed_heights basis_offers intrinsic_rows grid_labels reflow rounding_limits overflow_reads measure_assignment pending stretch_column signed_wrap; do
  "$tc" "$src/$name.tower" --numeric-semantics deterministic --library --emit object --jobs 5 -o "$out/$name.o" || exit 1
done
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
clang++-19 -std=c++20 -O0 -femit-all-decls -ffunction-sections -fdata-sections -ffp-contract=off \
  -I../yoga -c ../yoga/yoga/YGNode.cpp -o "$out/YGNode.o" || exit 1
for mode in 0 1; do
  flags=()
  lib="$out/release/libyogacore.a"
  if [ "$mode" = 1 ]; then flags=(-mfma); lib="$out/fma/libyogacore.a"; fi
  clang++-19 -fuse-ld=lld "${flags[@]}" -Wl,--gc-sections,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE \
    "$out"/{lane_slots,precision-host,text-util}.o "$lib" -o "$out/lane_slots-$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/lane_slots-$mode" "$mode" || exit 1
  rc=0
  FLEXBOX_FUSED_SIZES=$mode "$out/lane_slots-$mode" "$mode" --wrong > "$out/lane_slots-negative-$mode.log" || rc=$?
  test "$rc" = 1 && grep -Fxq "slots state=1 calls=0 events=0 failures=1 fused=$mode" "$out/lane_slots-negative-$mode.log" || exit 1
  clang++-19 -fuse-ld=lld "${flags[@]}" -Wl,--gc-sections,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE \
    "$out"/{fixed_peer,precision-host,text-util}.o "$lib" -o "$out/fixed_peer-$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/fixed_peer-$mode" "$mode" || exit 1
  rc=0
  FLEXBOX_FUSED_SIZES=$mode "$out/fixed_peer-$mode" "$mode" --wrong > "$out/peer-negative-$mode.log" || rc=$?
  test "$rc" = 1 && grep -Fxq "columns state=1 calls=0 events=0 failures=1 fused=$mode" "$out/peer-negative-$mode.log" || exit 1
  for group in wrap cap; do
    FLEXBOX_FUSED_SIZES=$mode "$out/fixed_peer-$mode" "$mode" "--$group" || exit 1
    rc=0
    FLEXBOX_FUSED_SIZES=$mode "$out/fixed_peer-$mode" "$mode" "--$group" --wrong > "$out/$group-negative-$mode.log" || rc=$?
    test "$rc" = 1 && grep -Fxq "columns state=1 calls=0 events=0 failures=1 fused=$mode" "$out/$group-negative-$mode.log" || exit 1
  done
  FLEXBOX_FUSED_SIZES=$mode "$out/fixed_peer-$mode" "$mode" --wrap 2960 || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/fixed_peer-$mode" "$mode" --cap 948 || exit 1
  clang++-19 -fuse-ld=lld "${flags[@]}" -Wl,--gc-sections \
    "$out"/{absolute_edges,precision-host,text-util}.o "$lib" -o "$out/absolute_edges-$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/absolute_edges-$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/absolute_edges-$mode" 7200 || exit 1
  rc=0
  FLEXBOX_FUSED_SIZES=$mode "$out/absolute_edges-$mode" --wrong > "$out/absolute-negative-$mode.log" || rc=$?
  test "$rc" = 1 && grep -Fxq "TOTAL absolute histories=1 layouts=10 visits=30 fields=1 failures=1" "$out/absolute-negative-$mode.log" || exit 1
  clang++-19 -fuse-ld=lld "${flags[@]}" -Wl,--gc-sections,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE \
    "$out"/{dual_columns,precision-host,text-util}.o "$lib" -o "$out/dual_columns-$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/dual_columns-$mode" "$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/dual_columns-$mode" "$mode" 12 || exit 1
  rc=0
  FLEXBOX_FUSED_SIZES=$mode "$out/dual_columns-$mode" "$mode" --wrong > "$out/dual-negative-$mode.log" || rc=$?
  test "$rc" = 1 && grep -Fxq "dual state=1 calls=0 events=0 failures=1 fused=$mode" "$out/dual-negative-$mode.log" || exit 1
  clang++-19 -fuse-ld=lld "${flags[@]}" -Wl,--gc-sections,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE \
    "$out"/{slot_directions,precision-host,text-util}.o "$lib" -o "$out/slot_directions-$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/slot_directions-$mode" "$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/slot_directions-$mode" "$mode" 1613 || exit 1
  for control in --wrong --wrong-dirty --wrong-new; do
    rc=0
    FLEXBOX_FUSED_SIZES=$mode "$out/slot_directions-$mode" "$mode" "$control" > "$out/slots-$control-$mode.log" || rc=$?
    test "$rc" = 1 && grep -Fxq "TOTAL slots state=0 requests=0 events=0 reads=1 failed=1" "$out/slots-$control-$mode.log" || exit 1
  done
  clang++-19 -fuse-ld=lld "${flags[@]}" -Wl,--gc-sections,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE \
    "$out"/{inner_slots,precision-host,text-util}.o "$lib" -o "$out/inner_slots-$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/inner_slots-$mode" "$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/inner_slots-$mode" "$mode" 4 || exit 1
  rc=0
  FLEXBOX_FUSED_SIZES=$mode "$out/inner_slots-$mode" "$mode" --wrong > "$out/inner-negative-$mode.log" || rc=$?
  test "$rc" = 1 && grep -Fxq "TOTAL lanes state=0 calls=0 events=0 reads=1 failed=1" "$out/inner-negative-$mode.log" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/inner_slots-$mode" "$mode" --toggle || exit 1
  rc=0
  FLEXBOX_FUSED_SIZES=$mode "$out/inner_slots-$mode" "$mode" --toggle --wrong > "$out/toggle-negative-$mode.log" || rc=$?
  test "$rc" = 1 && grep -Fq 'local-lanes mismatch' "$out/toggle-negative-$mode.log" || exit 1
  grep -Eq '^DIFF view seed=6 pass=8 .* (left|top|width|height) ' "$out/toggle-negative-$mode.log" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/inner_slots-$mode" "$mode" --sibling || exit 1
  rc=0
  FLEXBOX_FUSED_SIZES=$mode "$out/inner_slots-$mode" "$mode" --sibling --wrong > "$out/sibling-negative-$mode.log" || rc=$?
  test "$rc" = 1 && grep -q '^DIFF state seed=6 pass=1 node=3 left ' "$out/sibling-negative-$mode.log" || exit 1
  for name in large_tracks large_repeat; do
    clang++-19 -fuse-ld=lld "${flags[@]}" -Wl,--gc-sections \
      "$out/$name.o" "$out/precision-host.o" "$out/text-util.o" "$lib" -o "$out/$name-$mode" || exit 1
  done
  for axis in columns rows; do
    for list in template automatic areas implicit; do
      for size in small below at above; do
        FLEXBOX_FUSED_SIZES=$mode "$out/large_tracks-$mode" "$axis" "$list" "$size" || exit 1
      done
      rc=0
      log="$out/large-$mode-$axis-$list.log"
      FLEXBOX_FUSED_SIZES=$mode "$out/large_tracks-$mode" "$axis" "$list" small --wrong > "$log" || rc=$?
      case "$list" in
        template|automatic)
          test "$rc" = 1 && grep -Fxq "TOTAL $axis target=8 observations=18 errors=8 $list fused=$mode wrong=1" "$log" || exit 1;;
        *) test "$rc" = 2 || exit 1;;
      esac
    done
    for shape in plain exact; do
      FLEXBOX_FUSED_SIZES=$mode "$out/large_repeat-$mode" "$axis" "$shape" || exit 1
      rc=0
      log="$out/large-$mode-$axis-$shape.log"
      FLEXBOX_FUSED_SIZES=$mode "$out/large_repeat-$mode" "$axis" "$shape" --wrong > "$log" || rc=$?
      test "$rc" = 1 && grep -Fxq "TOTAL $axis layouts=6 visits=48 errors=6 $shape fused=$mode wrong=1" "$log" || exit 1
    done
  done
  clang++-19 -fuse-ld=lld "${flags[@]}" -Wl,--gc-sections "$out/overflow_reads.o" \
    "$out/precision-host.o" "$lib" -o "$out/overflow_reads-$mode" || exit 1
  for group in matrix nested rows slots; do
    args=()
    if [[ $group != matrix ]]; then args=("--$group"); fi
    FLEXBOX_FUSED_SIZES=$mode "$out/overflow_reads-$mode" "${args[@]}" || exit 1
    for fault in wrong wrong-final; do
      rc=0
      reads=1
      final=0
      if [[ $fault = wrong-final ]]; then reads=0; final=1; fi
      log="$out/overflow-read-$group-$fault-$mode.log"
      FLEXBOX_FUSED_SIZES=$mode "$out/overflow_reads-$mode" "${args[@]}" "--$fault" > "$log" || rc=$?
      test "$rc" = 1 && grep -Fxq "BAD $group reads=$reads offers=0 final=$final" "$log" || exit 1
    done
  done
  clang++-19 -fuse-ld=lld "${flags[@]}" -Wl,--gc-sections \
    -Wl,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE \
    "$out/measure_assignment.o" "$out/precision-host.o" "$lib" -o "$out/measure_assignment-$mode" || exit 1
  for group in single peer; do
    args=()
    if [ "$group" = peer ]; then args=(--peer); fi
    FLEXBOX_FUSED_SIZES=$mode "$out/measure_assignment-$mode" "${args[@]}" || exit 1
    rc=0
    log="$out/assignment-$group-negative-$mode.log"
    FLEXBOX_FUSED_SIZES=$mode "$out/measure_assignment-$mode" "${args[@]}" --wrong > "$log" || rc=$?
    test "$rc" = 1 && grep -Fxq "FAIL $group state=1 offers=0 events=1" "$log" || exit 1
  done
  for name in grid_labels rounding_limits; do
    wrap=()
    if [[ "$name" = grid_labels ]]; then
      wrap=(-Wl,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE)
    fi
    clang++-19 -fuse-ld=lld "${flags[@]}" "${wrap[@]}" -Wl,--gc-sections "$out/$name.o" "$out/precision-host.o" "$lib" -o "$out/$name-$mode" || exit 1
    selectors=(default)
    if [[ "$name" = grid_labels ]]; then selectors+=(--reorder --reorder-axes); fi
    for selection in "${selectors[@]}"; do
      args=()
      if [[ "$selection" != default ]]; then args=("$selection"); fi
      FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" "${args[@]}" || exit 1
      rc=0
      log="$out/$name-$selection-negative-$mode.log"
      FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" "${args[@]}" --wrong > "$log" || rc=$?
      test "$rc" = 1 && grep -Eq '^TOTAL .* (bad|errors)=1$' "$log" || exit 1
    done
  done
  for name in mixed_heights basis_offers intrinsic_rows pending stretch_column signed_wrap; do
    wrap=()
    if [[ "$name" != basis_offers && "$name" != stretch_column && "$name" != signed_wrap ]]; then
      wrap=(-Wl,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE)
    fi
    clang++-19 -fuse-ld=lld "${flags[@]}" "${wrap[@]}" "$out/$name.o" "$out/precision-host.o" "$lib" -o "$out/$name-$mode" || exit 1
    cases=(default)
    if [ "$name" = intrinsic_rows ]; then cases=(--auto --fixed --resize --scaled --caps --ratio --minimum --both --row-caps --scaled-caps --scaled-row-caps --reverse-row-caps --scaled-reverse-row-caps); fi
    for selection in "${cases[@]}"; do
      args=()
      if [ "$selection" != default ]; then args=("$selection"); fi
      FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" "${args[@]}" || exit 1
      rc=0
      if [ "$name" = signed_wrap ]; then continue; fi
      log="$out/$name-$selection-negative-$mode.log"
      FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" "${args[@]}" --wrong > "$log" || rc=$?
      test "$rc" = 1 && grep -Eq '^TOTAL .* (failures|failed)=1( |$)' "$log" || exit 1
    done
  done
  for name in nested_layout absolute_margins absolute_offers absolute_grid fitted_labels clip_histories margin_heights; do
    wrap=()
    check='^TOTAL mixed histories=4608 failures=1$'
    if [ "$name" = nested_layout ]; then
      wrap=(-Wl,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE)
      check='^TOTAL nested .*failed=1 events stats=1 order=0$'
    elif [ "$name" = fitted_labels ]; then
      wrap=(-Wl,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE)
      check='^TOTAL fitted fields=1$'
    elif [ "$name" = clip_histories ]; then
      wrap=(-Wl,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE)
      check='^COUNTS clip layouts=1440 visits=13912 callbacks=656 pairs failures=1 wrong=1$'
    elif [ "$name" = margin_heights ]; then
      wrap=(-Wl,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE)
      check='^TOTAL height layouts=432 nodes=1296 visits=924 pairs failures=1 wrong=1$'
    elif [ "$name" = absolute_offers ] || [ "$name" = absolute_grid ]; then
      check='^TOTAL .* fields=1 failures=1$'
    fi
    clang++-19 -fuse-ld=lld "${flags[@]}" "${wrap[@]}" "$out/$name.o" "$out/precision-host.o" "$lib" -o "$out/$name-$mode" || exit 1
    FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" || exit 1
    rc=0
    log="$out/$name-negative-$mode.log"
    FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" --wrong > "$log" || rc=$?
    test "$rc" = 1 && grep -q "$check" "$log" || exit 1
    if [ "$name" = clip_histories ] || [ "$name" = margin_heights ]; then
      if [ "$name" = clip_histories ]; then
        sweep=--wrappers
        expected='COUNTS wrappers layouts=8640 visits=75016 callbacks=2736'
      else
        sweep=--wrap
        expected='TOTAL wrap layouts=3456 nodes=10368 visits=7392'
      fi
      log="$out/$name-sweep-$mode.log"
      FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" "$sweep" > "$log" || exit 1
      grep -Fxq "$expected pairs failures=0 wrong=0" "$log" || exit 1
      rc=0
      log="$out/$name-sweep-negative-$mode.log"
      FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" "$sweep" --wrong > "$log" || rc=$?
      test "$rc" = 1 && grep -Fxq "$expected pairs failures=1 wrong=1" "$log" || exit 1
    fi
    if [ "$name" = margin_heights ]; then
      expected='TOTAL lines layouts=74880 nodes=299520 visits=219624'
      FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" --lines > "$out/lines-$mode.log" || exit 1
      grep -Fxq "$expected pairs failures=0 wrong=0" "$out/lines-$mode.log" || exit 1
      rc=0
      FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" --lines --wrong > "$out/lines-bad-$mode.log" || rc=$?
      test "$rc" = 1 && grep -Fxq "$expected pairs failures=1 wrong=1" "$out/lines-bad-$mode.log" || exit 1
    fi
  done
  clang++-19 -fuse-ld=lld "${flags[@]}" "$out"/{shared_writes,precision-host}.o "$lib" -o "$out/shared_writes-$mode" || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/shared_writes-$mode" || exit 1
  for control in wrong late; do
    rc=0
    log="$out/shared-writes-$control-$mode.log"
    FLEXBOX_FUSED_SIZES=$mode "$out/shared_writes-$mode" "--$control" > "$log" || rc=$?
    test "$rc" = 1 && grep -q '^DIFF shared ' "$log" && grep -q 'retained=0 failed=1$' "$log" || exit 1
  done
  for name in occurrences callback_rows callback_columns baseline_edits; do
    clang++-19 -fuse-ld=lld "${flags[@]}" "$out/$name.o" "$out/precision-host.o" "$lib" -o "$out/$name-$mode" || exit 1
    FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" || exit 1
    rc=0
    FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" --wrong > "$out/$name-negative-$mode.log" || rc=$?
    test "$rc" = 1 || exit 1
    if [ "$name" = callback_columns ]; then
      for variant in repeat lines margins pair; do
        FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" "--$variant" || exit 1
        rc=0
        log="$out/$name-$variant-negative-$mode.log"
        FLEXBOX_FUSED_SIZES=$mode "$out/$name-$mode" "--$variant" --wrong > "$log" || rc=$?
        test "$rc" = 1 && grep -Fxq 'TOTAL errors before=0 during=0 after=0 fields offers=1 widths=0' "$log" || exit 1
      done
      grep -Fxq 'TOTAL errors before=0 during=0 after=0 fields offers=1 widths=0' "$out/$name-negative-$mode.log" || exit 1
    else
      grep -Eq '^(TEST|TOTAL) .*errors=1( |$)' "$out/$name-negative-$mode.log" || exit 1
    fi
  done
  for kind in ratio stretch nowrap; do
    FLEXBOX_FUSED_SIZES=$mode "$out/callback_rows-$mode" "--$kind" || exit 1
    rc=0
    FLEXBOX_FUSED_SIZES=$mode "$out/callback_rows-$mode" "--$kind" --wrong > "$out/$kind-negative-$mode.log" || rc=$?
    test "$rc" = 1 && grep -Eq '^TOTAL .*errors=1( |$)' "$out/$kind-negative-$mode.log" || exit 1
  done
  for name in keyword_edits dirty_clone node_diagnostics signed_values; do
    clang++-19 -fuse-ld=lld "$out/$name.o" "$out"/{precision-host,guest-writer}.o "$lib" -o "$out/$name-$mode" || exit 1
  done
  (
    export FLEXBOX_FUSED_SIZES=$mode
    "$out/dirty_clone-$mode" && "$out/node_diagnostics-$mode" && "$out/signed_values-$mode" || exit 1
    rc=0
    "$out/dirty_clone-$mode" --late > "$out/late-clone-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failed=56 errors=1452' "$out/late-clone-$mode.log" || exit 1
    "$out/node_diagnostics-$mode" --registered || exit 1
    rc=0
    "$out/node_diagnostics-$mode" --wrong-scale > "$out/wrong-scale-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q '^CASE config_point_scale_factor_negative_throws .* errors=1$' "$out/wrong-scale-$mode.log" || exit 1
    for field in log message; do
      rc=0
      "$out/node_diagnostics-$mode" --wrong-$field > "$out/wrong-$field-$mode.log" || rc=$?
      test "$rc" = 1 && grep -q 'errors=4 control=' "$out/wrong-$field-$mode.log" || exit 1
    done
    rc=0
    "$out/signed_values-$mode" --wrong > "$out/wrong-zero-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failures=1' "$out/wrong-zero-$mode.log" || exit 1
  ) || exit 1
  FLEXBOX_FUSED_SIZES=$mode "$out/keyword_edits-$mode" || exit 1
  rc=0
  FLEXBOX_FUSED_SIZES=$mode "$out/keyword_edits-$mode" --early > "$out/early-$mode.log" || rc=$?
  test "$rc" = 1 && grep -Fq 'dirty-order mismatch' "$out/early-$mode.log" || exit 1
  for name in grid_bidi shared_grids auto_lines differential grid_cases fixtures bindings mutations aspect minimum reflow edge_cases publication percentages row_basis scroll_fit packed_values grid_measure grid_constraints grid_mixed grid_nested grid_leaf peers fractional_lines column_growth implicit trailing wrap_controls wrap_percent small_wrap deep_edits nested_bounds display_switch deep_percent short_panel loose_insets percent_flex chain_cost wrap_width zero_content bounded_padding panel_alignment fitted_extent wrapped_size offer_sample wrapped_position logger_warnings rollback workloads ui_changes properties baselines cache_cases measure alignment_values grid_direction containing_blocks overlay_edits grid_copy copy_release line_range share_limits finite_inputs repeat_precision lane_ties lane_offsets lane_margins grid_offsets nested_tracks crossing_tracks grid_tracks gutter_edits signed_bounds auto_basis grid_area enum_labels column_ceiling; do
    clang++-19 -fuse-ld=lld "${flags[@]}" "$out/$name.o" "$out"/{precision-host,text-util}.o "$lib" -o "$out/$name-$mode" || exit 1
  done
  clang++-19 -fuse-ld=lld "${flags[@]}" "$out"/{default_warnings,guest-writer,precision-host}.o \
    "$lib" -o "$out/default_warnings-$mode" || exit 1
  clang++-19 -fuse-ld=lld "${flags[@]}" "$out"/{numeric_layout,precision-host,original}.o \
    -Wl,--wrap=YGNodeFreeRecursive "$lib" -o "$out/numeric_layout-$mode" || exit 1
  clang++-19 -fuse-ld=lld "${flags[@]}" "$out"/{registered_children,precision-host,text-util}.o \
    -Wl,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE \
    "$lib" -o "$out/registered_children-$mode" || exit 1
  clang++-19 -fuse-ld=lld "${flags[@]}" "$out"/{native_placement,precision-host,text-util}.o \
    "$lib" /usr/lib/x86_64-linux-gnu/libffi.a -o "$out/native_placement-$mode" || exit 1
  for name in registered_minimum native_baselines measure_pairs measure_controls registered_basis rounded_pairs pixel_edits intrinsic_peers; do
    extra=()
    if [ "$name" = registered_minimum ]; then
      extra+=("$out/text-util.o" "$out/YGNode.o" -Wl,--gc-sections -latomic
        -Wl,--defsym=oracle_generation=_ZN8facebook4yoga23gCurrentGenerationCountE
        -Wl,--export-dynamic-symbol=oracle_generation)
    fi
    if [ "$name" = measure_pairs ] || [ "$name" = measure_controls ] || [ "$name" = registered_basis ]; then
      extra+=("$out/guest-writer.o")
    fi
    clang++-19 -fuse-ld=lld "${flags[@]}" "$out/$name.o" "$out/precision-host.o" \
      "${extra[@]}" -Wl,--wrap="$event" "$lib" -o "$out/$name-$mode" || exit 1
  done
  for name in absolute_events nested_visits grid_visits grid_baseline_edits resize_axes track_responses callback_changes shared_order finalize_group lifetime clone_edges weighted_spans grid_cascade grid_single_fraction track_residual registered_ratios registered_deficit fitted_cursor relayout_pairs native_grid grid_offers baseline_pairs event_minimum span_intrinsic width_minimums clone_visits measurement_payloads root_limits root_responses resize_trace nested_sharing constraint_visits cached_stretch eviction_visits rollover scroll_nested extent_overflow replay_wrap line_limits narrow_row release_panel second_stretch deep_visits absolute_deep irregular release_state; do
    clang++-19 -fuse-ld=lld "${flags[@]}" "$out/$name.o" "$out/precision-host.o" \
      -Wl,--wrap=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE "$lib" -o "$out/$name-$mode" || exit 1
  done
  (
    export FLEXBOX_FUSED_SIZES="$mode"
    cd ../yoga || exit 1
    "$out/fixtures-$mode" gentest/fixtures/*.html gentest/fixtures/grid/*.html gentest/fixtures/grid/taffy/*.html > "$out/fixtures-$mode.log" || exit 1
    "$out/bindings-$mode" java java/tests/generated/com/facebook/yoga/*.java > "$out/java-$mode.log" || exit 1
    "$out/bindings-$mode" js javascript/tests/generated/*.test.ts > "$out/js-$mode.log" || exit 1
    "$out/cache_cases-$mode" && "$out/measure-$mode" || exit 1
    "$out/ui_changes-$mode" 65536 || exit 1
    "$out/workloads-$mode" > "$out/workloads-$mode.log" || exit 1
    for name in root_limits root_responses resize_trace nested_sharing constraint_visits cached_stretch eviction_visits rollover scroll_nested extent_overflow replay_wrap line_limits narrow_row release_panel second_stretch implicit trailing wrap_controls wrap_percent small_wrap nested_bounds display_switch deep_percent short_panel loose_insets percent_flex chain_cost wrap_width zero_content bounded_padding panel_alignment fitted_extent wrapped_size offer_sample wrapped_position; do
      "$out/$name-$mode" || exit 1
    done
    "$out/wrap_width-$mode" --columns || exit 1
    "$out/absolute_deep-$mode" || exit 1
    for name in alignment_values containing_blocks overlay_edits grid_copy copy_release finite_inputs repeat_precision lane_ties lane_offsets lane_margins grid_offsets nested_tracks crossing_tracks grid_tracks gutter_edits signed_bounds auto_basis grid_area enum_labels; do
      "$out/$name-$mode" || exit 1
    done
    "$out/grid_bidi-$mode" --from-flex || exit 1
    "$out/auto_lines-$mode" || exit 1
    "$out/auto_lines-$mode" --nowrap || exit 1
    "$out/shared_grids-$mode" || exit 1
    "$out/shared_grids-$mode" --row || exit 1
    "$out/shared_grids-$mode" --original || exit 1
    "$out/shared_grids-$mode" --row --original || exit 1
    "$out/shared_grids-$mode" --spans || exit 1
    for scene in "" --row; do
      for labels in "--text" "--original --text" "--versions" "--versions --chain"; do
        "$out/shared_grids-$mode" $scene $labels || exit 1
      done
    done
    "$out/finite_inputs-$mode" --negative || exit 1
    "$out/line_range-$mode" || exit 1
    "$out/repeat_precision-$mode" --wide || exit 1
    for first in 1 65537 2147450880 4294901760; do
      last=$((first+65535))
      "$out/share_limits-$mode" "$first" "$last" || exit 1
      "$out/share_limits-$mode" --decimal "$first" "$last" || exit 1
    done
    "$out/track_responses-$mode" || exit 1
    "$out/callback_changes-$mode" || exit 1
    "$out/callback_changes-$mode" --equal || exit 1
    rc=0
    "$out/callback_changes-$mode" --misroute > "$out/misroute-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failed=3648$' "$out/misroute-$mode.log" || exit 1
    "$out/default_warnings-$mode" || exit 1
    "$out/irregular-$mode" 1 65536 || exit 1
    "$out/irregular-$mode" --branches 1 65536 || exit 1
    "$out/irregular-$mode" --minimums 1 65536 || exit 1
    for shape in --large --wide; do
      "$out/irregular-$mode" "$shape" 1 4096 || exit 1
      "$out/irregular-$mode" "$shape" --minimums 1 4096 || exit 1
    done
    "$out/fitted_cursor-$mode" || exit 1
    "$out/grid_cascade-$mode" || exit 1
    "$out/grid_single_fraction-$mode" || exit 1
    "$out/grid_single_fraction-$mode" --subpixel || exit 1
    "$out/grid_cascade-$mode" --subpixel || exit 1
    "$out/track_residual-$mode" || exit 1
    "$out/registered_ratios-$mode" || exit 1
    "$out/registered_ratios-$mode" --edit || exit 1
    for name in registered_minimum native_baselines measure_pairs measure_controls registered_basis rounded_pairs pixel_edits intrinsic_peers; do
      "$out/$name-$mode" || exit 1
    done
    "$out/cache_cases-$mode" --replay || exit 1
    "$out/grid_tracks-$mode" --resize || exit 1
    for kind in notice raw-copy direct-copy; do
      "$out/grid_tracks-$mode" "--$kind" || exit 1
    done
    rc=0
    log="$out/grid-copy-wrong-$mode.log"
    "$out/grid_tracks-$mode" --raw-copy-wrong > "$log" || rc=$?
    test "$rc" = 1 && grep -Fx 'grid-tracks visits=40 errors=16 failures=4' "$log" || exit 1
    "$out/grid_tracks-$mode" --signed || exit 1
    "$out/grid_tracks-$mode" --stress || exit 1
    "$out/grid_tracks-$mode" --caps || exit 1
    rc=0
    log="$out/grid_tracks-wrong-$mode.log"
    "$out/grid_tracks-$mode" --stress-wrong 1 32 > "$log" || rc=$?
    test "$rc" = 1 && grep -Fx 'track_stress histories=32 visits=6720 failures=32 errors=3390 control=1' "$log" || exit 1
    "$out/native_placement-$mode" || exit 1
    "$out/native_placement-$mode" --variants || exit 1
    "$out/registered_basis-$mode" --edit || exit 1
    "$out/registered_basis-$mode" --bounds --edit || exit 1
    for control in 'cache_cases --wrong-height' 'native_placement --wrong' \
      'registered_basis --wrong-width' 'registered_basis --bounds --edit --wrong-width' \
      'rounded_pairs --down' 'rounded_pairs --scale' 'rounded_pairs --shrink' 'rounded_pairs --rigid'; do
      read -r -a args <<< "$control"
      rc=0
      log="$out/${control// /_}-$mode.log"
      "$out/${args[0]}-$mode" "${args[@]:1}" > "$log" || rc=$?
      test "$rc" = 1 && grep -Eq 'failed=[1-9]|errors=[1-9]|other=[1-9]' "$log" || exit 1
    done
    "$out/native_baselines-$mode" --edits || exit 1
    "$out/native_baselines-$mode" --columns || exit 1
    rc=0
    "$out/registered_minimum-$mode" --wrong-call > "$out/minimum-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failed=30 errors=30' "$out/minimum-bad-$mode.log" || exit 1
    rc=0
    "$out/registered_minimum-$mode" --wrong-owner 40 > "$out/minimum-owner-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failed=1 errors=1' "$out/minimum-owner-$mode.log" || exit 1
    "$out/registered_minimum-$mode" --directions || exit 1
    rc=0
    log="$out/direction-bad-$mode.log"
    "$out/registered_minimum-$mode" --wrong-call --directions > "$log" || rc=$?
    test "$rc" = 1 && grep -q 'failed=128 errors=128' "$log" || exit 1
    "$out/registered_minimum-$mode" --cycle || exit 1
    rc=0
    "$out/registered_minimum-$mode" --wrong-call --cycle > "$out/cycle-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failed=4 errors=4' "$out/cycle-bad-$mode.log" || exit 1
    "$out/registered_minimum-$mode" --retained || exit 1
    rc=0
    "$out/registered_minimum-$mode" --wrong-call --retained > "$out/retained-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failed=1 errors=1' "$out/retained-bad-$mode.log" || exit 1
    for control in basis word height; do
      rc=0
      log="$out/measure-bad-$control-$mode.log"
      "$out/measure_pairs-$mode" "--$control" > "$log" || rc=$?
      test "$rc" = 1 && grep -q 'TOTAL measure failed=1 .*payloads=1' "$log" || exit 1
    done
    "$out/registered_deficit-$mode" || exit 1
    "$out/registered_deficit-$mode" --edit || exit 1
    rc=0
    "$out/registered_deficit-$mode" --wrong-width > "$out/deficit-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'layouts=53 failed=53' "$out/deficit-bad-$mode.log" || exit 1
    for name in column_ceiling registered_children release_state relayout_pairs native_grid grid_offers baseline_pairs event_minimum; do
      "$out/$name-$mode" || exit 1
    done
    rc=0
    "$out/release_state-$mode" --wrong-dirty > "$out/dirty-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -Fx 'release-state histories=32 callbacks=70 observations=404 failed=1 errors=1' "$out/dirty-bad-$mode.log" || exit 1
    rc=0
    "$out/registered_children-$mode" --wrong-release > "$out/release-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failed=50 errors=50' "$out/release-bad-$mode.log" || exit 1
    rc=0
    "$out/relayout_pairs-$mode" --stale-owner > "$out/relayout-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failed=1 nodes=12' "$out/relayout-bad-$mode.log" || exit 1
    rc=0
    "$out/registered_ratios-$mode" --wrong-left > "$out/ratio-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failures=43$' "$out/ratio-bad-$mode.log" || exit 1
    "$out/width_minimums-$mode" || exit 1
    "$out/weighted_spans-$mode" || exit 1
    "$out/clone_edges-$mode" || exit 1
    rc=0
    "$out/clone_edges-$mode" --wrong-owner > "$out/owner-bad-$mode.log" || rc=$?
    test "$rc" = 1 || exit 1
    grep -Fx "clone-edges histories=6 snapshots=18 errors=6" "$out/owner-bad-$mode.log" || exit 1
    "$out/shared_order-$mode" || exit 1
    "$out/shared_order-$mode" --peers || exit 1
    "$out/finalize_group-$mode" --individual || exit 1
    rc=0
    "$out/finalize_group-$mode" --individual --wrong-owner > "$out/individual-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -Fxq 'TOTAL individual errors=1' "$out/individual-bad-$mode.log" || exit 1
    "$out/finalize_group-$mode" || exit 1
    rc=0
    "$out/finalize_group-$mode" --wrong-owner > "$out/group-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -Fxq 'TOTAL group errors=1' "$out/group-bad-$mode.log" || exit 1
    rc=0
    "$out/shared_order-$mode" --peers --misorder > "$out/peers-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q 'failed=12288$' "$out/peers-bad-$mode.log" || exit 1
    "$out/lifetime-$mode" || exit 1
    for name in shared_order lifetime; do
      rc=0
      "$out/$name-$mode" --misorder > "$out/$name-bad-$mode.log" || rc=$?
      test "$rc" = 1 || exit 1
    done
    grep -F "failed=576" "$out/shared_order-bad-$mode.log" || exit 1
    grep -F "failed=16384" "$out/lifetime-bad-$mode.log" || exit 1
    "$out/resize_axes-$mode" || exit 1
    "$out/clone_visits-$mode" --live || exit 1
    "$out/clone_visits-$mode" --rebind || exit 1
    rc=0
    "$out/clone_visits-$mode" --rebind --wrong-clone > "$out/rebind-bad-$mode.log" || rc=$?
    test "$rc" = 1 && grep -q '^TOTAL rebind .* failures=1$' "$out/rebind-bad-$mode.log" || exit 1
    "$out/clone_visits-$mode" --live --late || exit 1
    "$out/clone_visits-$mode" --live --silent || exit 1
    rc=0
    log="$out/markers-$mode.log"
    "$out/event_minimum-$mode" --markers > "$log" || rc=$?
    test "$rc" = 1 || exit 1
    test "$(grep -c 'states=0 stream=0' "$log")" = 5 || exit 1
    for key in 1 3 4; do
      grep -Eq "^SUMMARY .* seed=$key .* states=0 stream=[1-9]" "$log" || exit 1
    done
    for depth in "" --levels --row; do
      for shape in "" --wrapper --lanes "--wrapper --lanes"; do
        "$out/grid_baseline_edits-$mode" $depth $shape --window || exit 1
        rc=0
        log="$out/grid-window-$mode$depth${shape// /}.log"
        "$out/grid_baseline_edits-$mode" $depth $shape --window --swap 1 128 > "$log" || rc=$?
        test "$rc" = 1 && grep -q 'callbacks=256 events=0$' "$log" || exit 1
        for delay in "" --late --silent; do
          "$out/grid_baseline_edits-$mode" $depth $shape $delay || exit 1
          log="$out/grid-mark-$mode$depth${shape// /}$delay.log"
          rc=0
          "$out/grid_baseline_edits-$mode" $depth $shape --swap $delay > "$log" || rc=$?
          test "$rc" = 1 && grep -q 'callbacks=16384 events=0$' "$log" || exit 1
        done
      done
    done
    for delay in "" --late --silent; do
      "$out/clone_visits-$mode" --grid $delay || exit 1
      rc=0
      "$out/clone_visits-$mode" --grid --misorder $delay > "$out/grid-order-$mode$delay.log" || rc=$?
      test "$rc" = 1 && grep -q 'visits=.* failures=128$' "$out/grid-order-$mode$delay.log" || exit 1
    done
    for delay in "" --late --silent; do
      "$out/clone_visits-$mode" --absolute-contents $delay || exit 1
      rc=0
      "$out/clone_visits-$mode" --keep-box $delay > "$out/keep-box-$mode$delay.log" || rc=$?
      test "$rc" = 1 && grep -q 'failures=512$' "$out/keep-box-$mode$delay.log" || exit 1
    done
    rc=0
    "$out/clone_visits-$mode" --wrong-clone > "$out/clone-bad-$mode.log" || rc=$?
    test "$rc" = 1 || exit 1
    grep -F "failures=4096" "$out/clone-bad-$mode.log" || exit 1
    for axis in "" --cross; do
      for items in "" --pair --edges; do
        "$out/span_intrinsic-$mode" $axis $items || exit 1
      done
    done
    for edits in "" --edits; do
      "$out/grid_direction-$mode" $edits || exit 1
      "$out/grid_direction-$mode" $edits --from-flex || exit 1
    done
    for mask in 4 8 12 98 150 311 535 644 952 1019 1021 1023; do
      "$out/deep_edits-$mode" 1 4096 "$mask" || exit 1
      "$out/deep_visits-$mode" 1 4096 "$mask" || exit 1
    done
    "$out/fractional_lines-$mode" || exit 1
    "$out/column_growth-$mode" || exit 1
    "$out/measurement_payloads-$mode" || exit 1
    "$out/measurement_payloads-$mode" --invalid || exit 1
    for control in --flip-result --swap-reasons; do
      rc=0
      "$out/measurement_payloads-$mode" "$control" > "$out/control-$mode-$control.log" || rc=$?
      test "$rc" = 1 || exit 1
      errors=1
      if [ "$control" = --swap-reasons ]; then errors=2; fi
      grep -Fx "TOTAL probe errors=$errors order=0 stats=0" "$out/control-$mode-$control.log" || exit 1
    done
    for delay in "" --late; do
      for direction in "" --ltr --rtl; do
        "$out/absolute_events-$mode" --absolute $delay $direction || exit 1
        "$out/absolute_events-$mode" --boxes $delay $direction || exit 1
        for family in --empty --flow --sibling; do
          for stretch in "" --stretch; do
            "$out/absolute_events-$mode" "$family" $stretch $delay $direction || exit 1
          done
        done
      done
      for wrap in "" --nowrap; do
        for branch in "" --one; do
          for leaf in "" --thin; do
            "$out/nested_visits-$mode" $wrap $branch $leaf $delay || exit 1
            "$out/nested_visits-$mode" --configs $wrap $branch $leaf $delay || exit 1
          done
        done
      done
      "$out/grid_visits-$mode" $delay || exit 1
    done
    "$out/grid_visits-$mode" --silent || exit 1
    for delay in "" --late --silent; do
      "$out/clone_visits-$mode" $delay || exit 1
      "$out/grid_visits-$mode" --retained $delay || exit 1
      "$out/grid_visits-$mode" --sibling $delay || exit 1
      "$out/grid_visits-$mode" --interleaved $delay || exit 1
      for group in "" --hidden --minimum --sized; do
        "$out/grid_visits-$mode" --spans $group $delay || exit 1
      done
    done
    "$out/grid_nested-$mode" || exit 1
    "$out/grid_leaf-$mode" || exit 1
    "$out/numeric_layout-$mode" > "$out/numeric-$mode.log" || exit 1
    "$out/numeric_layout-$mode" 5293 65536 || exit 1
    "$out/numeric_layout-$mode" 4294962004 4294967295 || exit 1
    "$out/grid_mixed-$mode" --placements 1 1048576 || exit 1
    "$out/grid_mixed-$mode" --placements 2147450880 2147516415 || exit 1
    "$out/grid_mixed-$mode" --placements 4294901760 4294967295 || exit 1
    "$out/reflow-$mode" --fixed 1 1179648 || exit 1
    rc=0
    "$out/reflow-$mode" --wrong 12 > "$out/reflow-wrong-$mode.log" 2>&1 || rc=$?
    test "$rc" = 1 && grep -Fq "call-count got=40000000 ref=3f800000" "$out/reflow-wrong-$mode.log" || exit 1
    for name in differential grid_cases mutations aspect minimum reflow edge_cases publication percentages row_basis scroll_fit packed_values grid_measure grid_constraints grid_mixed peers logger_warnings rollback properties baselines; do
      "$out/$name-$mode" 1 1048576 || exit 1
      "$out/$name-$mode" 2147450880 2147516415 || exit 1
      "$out/$name-$mode" 4294901760 4294967295 || exit 1
    done
  ) || exit 1
done
```

For the complete nested comparison, use the two compiled
[listener drivers](../scaffolding/tests/flexbox/deep_visits.tower).
Run the following after the two-mode build. A mismatch exits nonzero.
To trace a single history, pass the same seed twice followed by the
mask, for example `2123 2123 952`. Use `deep_edits` with the same
arguments to compare without a listener.

```bash
for mode in 0 1; do
  for mask in {0..1023}; do
    for range in '1 4096' '4097 4352'; do
      read -r first last <<< "$range"
      FLEXBOX_FUSED_SIZES=$mode "$out/deep_visits-$mode" "$first" "$last" "$mask" || exit 1
    done
  done
done
```

## Native value, style, ownership and callback checks

On Linux x64 use the debug reference from the earlier steps, built
with GCC 12 and system GTest. These test programs use native objects
for method symbols, including inline functions that an optimized
archive may omit. The Tower programs never invoke a GTest body.
The native runner exercises the original tests separately. All
native and libffi dependencies stay outside the library.
The stale-handle comparison uses Linux `fork`, libstdc++ RTTI and
the Itanium C++ ABI. Only the child changes its terminate handler.
The independent GTest checks the exception with a C++ catch.
For the config probe, retain the copy constructor, version getter,
default getter and its constant from the pinned translation unit.
Use weak linkage to share the default with the GCC debug archive.

```bash
g="$base/CMakeFiles/yogatests.dir"
yoga="$base/yoga/libyogacore.a"
event=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE
y=../yoga
g++ -std=c++20 -O0 -I"$y" -fno-inline -fno-elide-constructors -fkeep-inline-functions \
  -ffunction-sections -fdata-sections -fno-gnu-unique -c "$y/tests/YGConfigTest.cpp" -o "$out/config-all.o" || exit 1
llvm-objcopy-19 -j .text._ZN8facebook4yoga6ConfigC2ERKS1_ -j .text._ZNK8facebook4yoga6Config10getVersionEv \
  -j .text._ZN8facebook4yoga6Config10getDefaultEv -j .rodata._ZN8facebook4yoga6Config14defaultConfig_E \
  -j .rela.text._ZN8facebook4yoga6Config10getDefaultEv "$out/config-all.o" "$out/config-api.o" || exit 1
test -z "$(llvm-nm-19 -u "$out/config-api.o")" || exit 1
for name in native_style registered_ownership internal_values event_contracts; do
  "$tc" "$src/$name.tower" --library --emit object --jobs 2 -o "$out/$name.o" || exit 1
done
for name in native_style registered_ownership; do
  extra=()
  if [ "$name" = registered_ownership ]; then
    extra+=("$out/config-api.o" "$out/guest-writer.o" -Wl,--wrap="$event")
  fi
  clang++-19 -fuse-ld=lld "$out/$name.o" "$out/host.o" "${extra[@]}" \
    "$g/util/TestUtil.cpp.o" "$yoga" /usr/lib/x86_64-linux-gnu/libffi.a \
    -o "$out/$name" || exit 1
done
clang++-19 -fuse-ld=lld "$out/internal_values.o" "$out/host.o" \
  "$g"/{FloatOptionalTest,SmallValueBufferTest,StyleValuePoolTest,OrdinalsTest}.cpp.o \
  "$yoga" -lgtest -pthread -o "$out/internal_values" || exit 1
clang++-19 -fuse-ld=lld "$out/event_contracts.o" "$out/host.o" \
  "$g/util/TestUtil.cpp.o" "$yoga" -o "$out/event_contracts" || exit 1
for name in native_style registered_ownership internal_values event_contracts; do
  FLEXBOX_FUSED_SIZES=0 "$out/$name" || exit 1
done
"$out/registered_ownership" --default-log || exit 1
rc=0
"$out/registered_ownership" --wrong --default-log > "$out/wrong-logger.log" || rc=$?
test "$rc" = 1 && grep -q '^CASE null_logger_resolves_default_when_logging records=4 errors=1$' "$out/wrong-logger.log" || exit 1
for control in 'native_style --wrong' 'registered_ownership --wrong' \
  'internal_values --overwrite-keyword' 'internal_values --overwrite-number' \
  'internal_values --reverse' 'internal_values --stale' \
  'internal_values --truncate' 'internal_values --keyword' \
  'event_contracts -1' 'event_contracts -2' 'event_contracts -3' \
  'event_contracts -5' 'event_contracts -10' 'event_contracts -17' \
  'event_contracts -18' 'event_contracts -19' 'event_contracts -22' 'event_contracts -25'; do
  read -r -a args <<< "$control"
  rc=0
  log="$out/${control// /_}.log"
  FLEXBOX_FUSED_SIZES=0 "$out/${args[0]}" "${args[1]}" > "$log" || rc=$?
  test "$rc" = 1 && grep -Eq '^TOTAL .*failed=[1-9]' "$log" || exit 1
done
```

The argument to the event driver is a signed case number. A negative
argument selects a deliberate fault. Other drivers compare the full
set by default. The x64 value driver uses the same debug input in
both precision runs. It has no layout arithmetic.

Use the Clang 19 Release archive above for the direct iterator, edge,
style and subtree probes. The unoptimized objects make inline methods
available. The iterator probe uses the pinned libstdc++ layout and
the Linux calling convention. Recheck the three-word iterator and
eight-byte style length if changing the toolchain. The move test
reserves the LP64 upper bound of 160 bytes from Yoga's StyleTest.
Check that bound and the libstdc++ vector representation when
changing the pin. Getter references belong to the original object.
For `GridStyle.moving_a_style_hands_over_the_grid_style`, read the
row end on both objects immediately after C++ move construction
and again after move assignment. Each destination has span three
and each source is auto. Keep this under the existing registration.

```bash
flags=(-std=c++20 -I"$y" -O0 -ffunction-sections -fdata-sections -ffp-contract=off)
clang++-19 "${flags[@]}" -c "$y/yoga/algorithm/CalculateLayout.cpp" -o "$out/iterator.o" || exit 1
clang++-19 "${flags[@]}" -femit-all-decls -c "$y/yoga/YGNodeStyle.cpp" -o "$out/edges.o" || exit 1
for unit in node/Node YGNode algorithm/grid/LinePlacement; do
  clang++-19 "${flags[@]}" -femit-all-decls -c "$y/yoga/$unit.cpp" -o "$out/${unit##*/}.o" || exit 1
done
"$tc" "$src/owner_pair.tower" --numeric-semantics deterministic --library --emit object --jobs 2 -o "$out/owner_pair.o" || exit 1
clang++-19 -fuse-ld=lld -Wl,--gc-sections "$out"/{owner_pair,work_linux,work_dispatch,memory,worker-host,Node}.o \
  "$out/release/libyogacore.a" -Wl,--export-dynamic-symbol=work_thread_entry -pthread -ldl -o "$out/owner_pair" || exit 1
"$out/owner_pair" || exit 1
rc=0
"$out/owner_pair" --wrong > "$out/owner-negative.log" || rc=$?
test "$rc" = 1 && grep -q 'phases=7 errors=1$' "$out/owner-negative.log" || exit 1
for name in native_children native_edges native_grid_style native_predicates attached_layout clone_display root_caps; do
  "$tc" "$src/$name.tower" --library --emit object --jobs 2 -o "$out/$name.o" || exit 1
  extra=()
  case "$name" in
    native_children) extra=("$out/iterator.o" /usr/lib/x86_64-linux-gnu/libffi.a) ;;
    native_edges) extra=("$out/edges.o") ;;
    native_grid_style) extra=("$out/Node.o" "$out/YGNode.o" "$out/edges.o") ;;
    native_predicates) extra=("$out/LinePlacement.o" "$out/edges.o") ;;
  esac
  clang++-19 -fuse-ld=lld -Wl,--gc-sections "$out/$name.o" "$out/host.o" "${extra[@]}" \
    "$out/release/libyogacore.a" -o "$out/$name" || exit 1
  FLEXBOX_FUSED_SIZES=0 "$out/$name" || exit 1
done
"$out/native_edges" --edits || exit 1
"$out/native_grid_style" --move || exit 1
rc=0
"$out/native_grid_style" --move --wrong > "$out/grid-move-bad.log" || rc=$?
test "$rc" = 1 && grep -Fxq 'CASE GridStyle.moving_a_style_hands_over_the_grid_style seed=5 checks=4 errors=1' "$out/grid-move-bad.log" || exit 1
"$out/native_grid_style" --limits || exit 1
rc=0
"$out/native_grid_style" --limits --wrong > "$out/grid-limit-bad.log" || rc=$?
test "$rc" = 1 && grep -Fxq 'TOTAL limits seed=33 checks=8 errors=1' "$out/grid-limit-bad.log" || exit 1
"$out/native_grid_style" --tracks || exit 1
rc=0
"$out/native_grid_style" --tracks --wrong > "$out/track-bound-bad.log" || rc=$?
test "$rc" = 1 && grep -Fxq 'TOTAL track writes=12768 bounds=25536 errors=4' "$out/track-bound-bad.log" || exit 1
"$out/native_grid_style" --variants || exit 1
rc=0
"$out/native_grid_style" --variants --wrong > "$out/grid-style-bad.log" || rc=$?
test "$rc" = 1 && grep -Fxq 'TOTAL grid-style histories=8192 checks=26624 failed=8192' "$out/grid-style-bad.log" || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/native_children" --snapshots || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/clone_display" --row || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/clone_display" --transfer || exit 1
rc=0
FLEXBOX_FUSED_SIZES=0 "$out/clone_display" --transfer --wrong > "$out/transfer-bad.log" || rc=$?
test "$rc" = 1 && grep -q 'nodes=114 comparison failures=1$' "$out/transfer-bad.log" || exit 1
FLEXBOX_FUSED_SIZES=0 "$out/attached_layout" --grid || exit 1
rc=0
FLEXBOX_FUSED_SIZES=0 "$out/clone_display" --row --wrong > "$out/row-bad.log" || rc=$?
test "$rc" = 1 && grep -q 'failures=16$' "$out/row-bad.log" || exit 1
rc=0
FLEXBOX_FUSED_SIZES=0 "$out/attached_layout" --grid --wrong > "$out/attached-grid-bad.log" || rc=$?
test "$rc" = 1 && grep -q 'failures=8192$' "$out/attached-grid-bad.log" || exit 1
for control in 'native_children --wrong 5' 'native_children --reorder 5' \
  'native_grid_style --wrong 6' 'native_predicates --wrong 2' \
  'native_edges --wrong 6' 'attached_layout --wrong 4096' 'clone_display --wrong 1024' \
  'root_caps --wrong 8192'; do
  read -r name arg count <<< "$control"
  log="$out/$name-$arg.log"
  rc=0
  FLEXBOX_FUSED_SIZES=0 "$out/$name" "$arg" > "$log" || rc=$?
  test "$rc" = 1 && grep -Eq "^TOTAL .* (failed|failures)=$count( |$)" "$log" || exit 1
done
```

On Linux Arm64 the [additional event adapter](../scaffolding/tests/flexbox/event_measure_arm64.tower)
imports the measurement adapter below. Use its object in place of
`arm-measure_arm64.o` for the event program. Wrap the direct C++
`Node::measure` result as well as the three symbols shown below.
The mangled symbol in the pinned build is
`_ZN8facebook4yoga4Node7measureEfNS0_11MeasureModeEfS2_`.
Case 25 checks both floats. The callback can receive the right
arguments even when only one result register is passed back.
The style and ownership programs link libffi directly. Only
ownership needs the event wrapper and guest writer. The internal
value program needs unoptimized native template instantiations.
Do not use these test declarations as a portable C++ ABI.

## Running packed measurement probes on Linux Arm64

The [comparison adapter](../scaffolding/tests/flexbox/measure_arm64.tower)
handles the two-float callback result on little-endian Linux Arm64.
The x64 drivers place both words in one register. [AAPCS64](https://github.com/ARM-software/abi-aa/blob/main/aapcs64/aapcs64.rst)
uses a separate floating-point register for each member of this return
type. The Tower test adapter uses [libffi closures](https://www.chiark.greenend.org.uk/doc/libffi-dev/html/The-Closure-API.html)
for that one boundary. The same callback keeps its address across
assignments, and node contexts remain owned by the test. Each comparison
process runs on one thread. The library and its callers have no libffi
dependency.

For an example, use the Linux x64 setup above with the Arm64 versions
of the runtime object and the two pinned Yoga archives. Set `arm` to
their directory, with `host.o`, `test-util.o`, `no-contract/libyogacore.a` and
`build/libyogacore.a`. Set `ffi` to the static archive from Debian
12's [libffi-dev for Arm64](https://packages.debian.org/bookworm/arm64/libffi-dev/download)
3.4.4-1. The tested cross toolchain has Arm64 C++ and libc development
files, libatomic and QEMU user mode. Build `test-util.o` from the pinned
`tests/util/TestUtil.cpp` with the Arm64 C++ toolchain and Yoga includes.
Use the standard C++ library for that target. If the Arm64 GCC 12
headers are unpacked locally, set `arm_headers` to their
`usr/aarch64-linux-gnu/include/c++/12` directory.

```bash
target=aarch64-unknown-linux-gnu
event=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE
"$tc" scaffolding/host/guest_posix.tower --target "$target" --library --emit object \
  --jobs 2 -o "$out/arm-writer.o" || exit 1
includes=()
if [ -n "${arm_headers:-}" ]; then
  includes=(-nostdinc++ -isystem "$arm_headers" -isystem "$arm_headers/aarch64-linux-gnu" -isystem "$arm_headers/backward")
fi
clang++-19 --target="$target" "${includes[@]}" -std=c++20 -O0 -femit-all-decls -ffunction-sections -fdata-sections \
  -ffp-contract=off -I../yoga -c ../yoga/yoga/YGNode.cpp -o "$out/arm-YGNode.o" || exit 1
for name in native_placement measure_arm64 height_limits scroll_columns shared_grids track_responses callback_changes span_intrinsic width_minimums grid_cascade grid_single_fraction registered_ratios registered_deficit baseline_pairs grid_baseline_edits resize_axes clone_visits relayout_pairs grid_offers event_minimum native_grid registered_minimum native_baselines measure_pairs measure_controls registered_basis rounded_pairs pixel_edits intrinsic_peers; do
  "$tc" "$src/$name.tower" --target "$target" --library --emit object --jobs 2 \
    -o "$out/arm-$name.o" || exit 1
done
for mode in 0 1; do
  lib="$arm/no-contract/libyogacore.a"
  if [ "$mode" = 1 ]; then lib="$arm/build/libyogacore.a"; fi
  clang++-19 --target="$target" -fuse-ld=lld -L"$arm/lib" \
    "$out/arm-native_placement.o" "$arm/host.o" "$arm/test-util.o" "$lib" "$ffi" \
    -o "$out/arm-$mode-native_placement" || exit 1
  for option in "" --variants; do
    args=()
    if [ "$option" != "" ]; then args+=("$option"); fi
    FLEXBOX_FUSED_SIZES="$mode" qemu-aarch64 -L /usr/aarch64-linux-gnu \
      "$out/arm-$mode-native_placement" "${args[@]}" || exit 1
  done
  exe="$out/arm-$mode-height_limits"
  clang++-19 --target="$target" -fuse-ld=lld -L"$arm/lib" \
    "$out/arm-height_limits.o" "$out/arm-measure_arm64.o" "$arm/host.o" \
    -Wl,--wrap=main,--wrap=YGNodeSetMeasureFunc,--wrap=YGNodeSetMinContentMeasureFunc \
    "$lib" "$ffi" -o "$exe" || exit 1
  FLEXBOX_FUSED_SIZES="$mode" qemu-aarch64 -L /usr/aarch64-linux-gnu "$exe" || exit 1
  exe="$out/arm-$mode-scroll_columns"
  clang++-19 --target="$target" -fuse-ld=lld -L"$arm/lib" \
    "$out/arm-scroll_columns.o" "$out/arm-measure_arm64.o" "$arm/host.o" "$arm/test-util.o" \
    -Wl,--wrap="$event" -Wl,--wrap=main,--wrap=YGNodeSetMeasureFunc,--wrap=YGNodeSetMinContentMeasureFunc \
    "$lib" "$ffi" -o "$exe" || exit 1
  FLEXBOX_FUSED_SIZES="$mode" qemu-aarch64 -L /usr/aarch64-linux-gnu "$exe" || exit 1
  FLEXBOX_FUSED_SIZES="$mode" qemu-aarch64 -L /usr/aarch64-linux-gnu "$exe" --edges || exit 1
  FLEXBOX_FUSED_SIZES="$mode" qemu-aarch64 -L /usr/aarch64-linux-gnu "$exe" --legacy || exit 1
  FLEXBOX_FUSED_SIZES="$mode" qemu-aarch64 -L /usr/aarch64-linux-gnu "$exe" --legacy --edges || exit 1
  exe="$out/arm-$mode-shared_grids"
  clang++-19 --target="$target" -fuse-ld=lld -L"$arm/lib" \
    "$out/arm-shared_grids.o" "$out/arm-measure_arm64.o" "$arm/host.o" "$arm/test-util.o" \
    -Wl,--wrap=main,--wrap=YGNodeSetMeasureFunc,--wrap=YGNodeSetMinContentMeasureFunc \
    "$lib" "$ffi" -o "$exe" || exit 1
  for scene in "" --row; do
    for labels in "--text" "--original --text" "--versions" "--versions --chain"; do
      FLEXBOX_FUSED_SIZES="$mode" qemu-aarch64 -L /usr/aarch64-linux-gnu \
        "$exe" $scene $labels || exit 1
    done
  done
  for name in track_responses callback_changes span_intrinsic width_minimums grid_cascade grid_single_fraction registered_ratios registered_deficit baseline_pairs grid_baseline_edits resize_axes clone_visits relayout_pairs grid_offers event_minimum native_grid registered_minimum native_baselines measure_pairs measure_controls registered_basis rounded_pairs pixel_edits intrinsic_peers; do
    exe="$out/arm-$mode-$name"
    options=()
    if [ "$name" = registered_minimum ]; then
      options+=("$arm/test-util.o" "$out/arm-YGNode.o" -Wl,--gc-sections
        -Wl,--defsym=oracle_generation=_ZN8facebook4yoga23gCurrentGenerationCountE
        -Wl,--export-dynamic-symbol=oracle_generation "$(aarch64-linux-gnu-gcc -print-file-name=libatomic.so)")
    fi
    if [ "$name" = measure_pairs ] || [ "$name" = measure_controls ] || [ "$name" = registered_basis ]; then
      options+=("$out/arm-writer.o")
    fi
    clang++-19 --target="$target" -fuse-ld=lld -L"$arm/lib" \
      "$out/arm-$name.o" "$out/arm-measure_arm64.o" "$arm/host.o" "${options[@]}" \
      -Wl,--wrap=main,--wrap=YGNodeSetMeasureFunc,--wrap=YGNodeSetMinContentMeasureFunc \
      -Wl,--wrap="$event" "$lib" "$ffi" -o "$exe" || exit 1
    FLEXBOX_FUSED_SIZES="$mode" qemu-aarch64 -L /usr/aarch64-linux-gnu "$exe" || exit 1
    if [ "$name" = registered_minimum ]; then
      for option in --retained --cycle --directions; do
        FLEXBOX_FUSED_SIZES="$mode" qemu-aarch64 -L /usr/aarch64-linux-gnu "$exe" "$option" || exit 1
      done
    fi
  done
done
```

The grid placement probe uses libffi directly to receive native structs.
Use the measurement adapter only for the packed callback.
The fixture and binding readers also call the native text helper while
recording its result. Link [text_measure_arm64.tower](../scaffolding/tests/flexbox/text_measure_arm64.tower)
in place of the ordinary adapter. It imports the adapter and wraps the
helper in both directions. The event wrapper is separate and only
applies to programs that import the reference event trace.

```bash
symbol=_ZN8facebook4yoga4test20IntrinsicSizeMeasureEPK6YGNodef13YGMeasureModefS5_
for name in fixtures bindings text_measure_arm64; do
  "$tc" "$src/$name.tower" --target "$target" --library --emit object --jobs 2 \
    -o "$out/arm-$name.o" || exit 1
done
for mode in 0 1; do
  lib="$arm/no-contract/libyogacore.a"
  if [ "$mode" = 1 ]; then lib="$arm/build/libyogacore.a"; fi
  for name in fixtures bindings; do
    clang++-19 --target="$target" -fuse-ld=lld -L"$arm/lib" \
      "$out/arm-$name.o" "$out/arm-text_measure_arm64.o" "$arm/host.o" "$arm/test-util.o" \
      -Wl,--wrap=main,--wrap=YGNodeSetMeasureFunc,--wrap=YGNodeSetMinContentMeasureFunc,--wrap="$symbol" \
      "$lib" "$ffi" -o "$out/arm-$mode-$name" || exit 1
  done
  (
    set -e
    export FLEXBOX_FUSED_SIZES="$mode"
    out=$(realpath "$out")
    cd ../yoga
    qemu-aarch64 -L /usr/aarch64-linux-gnu "$out/arm-$mode-fixtures" \
      gentest/fixtures/*.html gentest/fixtures/grid/*.html gentest/fixtures/grid/taffy/*.html
    qemu-aarch64 -L /usr/aarch64-linux-gnu "$out/arm-$mode-bindings" java \
      java/tests/generated/com/facebook/yoga/*.java
    qemu-aarch64 -L /usr/aarch64-linux-gnu "$out/arm-$mode-bindings" js javascript/tests/generated/*.test.ts
  )
done
```
