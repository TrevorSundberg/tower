# Intgine standalone port

The reference is the standalone C# solution at revision `5dee413fc366e7fd30d2958c08d57198a05d19e8`. These modules are importable through ordinary Tower entry points. The complete world update, standalone native ABI and whole-game tick comparison are still in progress.

| Tower module | Behavior |
| --- | --- |
| `abstractions`, `metadata`, `selection` | Entity and spawn identity, match and level selection, protocol names and packed match customizations. |
| `match_start` | Match settings, eight squad and bot slots, character settings, deterministic round seeds and the 192-byte little-endian startup record. |
| `inputs` | The seven-byte per-player replay input, including signed movement, little-endian aim, shooting flags and world-space aim. |
| `random`, `bot_axis`, `bot_controller` | Seeded input decisions, held targets, spring response, button hysteresis and changes in behavior during a match. |
| `allocator`, `containers`, `entity_store` | Arena and bounded-array operations, generation-checked entity handles, parent and sibling links, subtree clone, enable restoration and deferred destruction. The entity store uses a fixed capacity and one writer. |
| `animation_curve`, `animation_sampling`, `animation_rotation`, `fixed_trig` | Fixed-point curve baking, step and frame lookup, clamp/loop/ping-pong time, integer and vector interpolation, angle and quaternion interpolation. |
| `asset_bytes` | Standalone immutable-asset envelope, SHA-256 validation, root bytes and checked relative array ranges. The caller supplies the expected schema fingerprint. |
| `transform_store`, `component_metadata` | Local and world transforms, optional lifecycle callbacks and component reference remapping after subtree identity allocation. Transform rows grow with component count. The generation-checked index grows separately with the highest transformed slot. Enabled rows form the dense prefix. |
| `event_payload`, `event_store`, `event_dispatch`, `event_abi` | Built-in typed payloads, bounded event retention, ordered prediction and authority delivery, and the packed 76-byte bridge output on little-endian Linux x64. |

## Run the checks

From the repository root on Linux x64 with Clang 19, compile each checker as an ordinary program. The compiler follows its imports.

```sh
set -eu
port=scaffolding/benchmarks/intgine/crude_port
out=$(mktemp -d)
trap 'rm -r -- "$out"' EXIT
for entry in "$port"/*_check.tower; do
  ./bootstrap/linux-x64/towerc "$entry" --target x86_64-pc-linux-gnu \
    --cc clang-19 --jobs 1 -o "$out/check"
  "$out/check"
done
```

The match-start checker compares every byte with a synthetic match configuration encoded by the pinned managed assembly, including the bot in slot seven. The bot checker runs five sequences of 256 ticks against reference checksums. With `INTGINE_BOT_COMMANDS=1` it writes the commands for the private reference binding. With `INTGINE_BOT_REFERENCE=1` it reads the original observations on stdin and diagnoses the first differing tick and field. The observations cover axis position, velocity, held target, inertia, decision timer, button state, the next random sample and encoded movement. The animation fixtures use managed reference samples for value, timing, rounding and rotation boundaries.

The fixed-point trigonometry and quaternion code follows FixedMathSharp as distributed in the pinned source. Its license is in [LICENSE_fixed_math.txt](LICENSE_fixed_math.txt).

The [session clock](../../../library/intgine/clock_sync.tower) takes monotonic timestamps from the host. Its request result identifies a timed-out request, and its status distinguishes stale replies, errors, scheduled starts and unsynchronized starts. The clock checker covers 10,304 transitions and compares its output with the pinned C# clock driven by the same counter readings. Set `INTGINE_CLOCK_SYNC_INPUTS=1` to emit the requests or `INTGINE_CLOCK_SYNC_TRACE=1` to emit the return values and clock state.

The event dispatch checker covers the four delivery modes, repeated dispatch, and a frame correction that changes the source entity slot while preserving spawn identity. With `INTGINE_EVENT_TRACE=1` it writes the six packed deliveries to stdout. The matched managed output has SHA-256 `ebf9e30ace75f6a3e4d224be9d1086bf658beb701997f3c1252449547c62b43b`. Custom event schemas and full simulation integration remain open.

The generic simulation fixture compares 1,025 original standalone updates on generated input with the Tower world callback, including entity generation reuse and 3,075 ordered events. The health fixture invokes the shipping gameplay health setters, and the clone and timeline fixtures compare the original subtree identities and lane observations. Set `INTGINE_WORLD_TRACE`, `INTGINE_HEALTH_TRACE`, `INTGINE_CLONE_TRACE` or `INTGINE_TIMELINE_TRACE` respectively to emit their binary observations. These checks leave whole-game tick equivalence and performance open.

The gameplay roster checks squad selection, echo identities and scoring modes with `INTGINE_MATCH_ROSTER_TRACE=1`. The navigation bundle checker emits the complete generated version 4 bundles and their selected mesh slices with `INTGINE_NAVIGATION_BUNDLE_TRACE=1`. Packed mesh admission uses `mesh_open` with an `AssetBytesView`: callers keep the input alive while using a successful view. Run `navigation_mesh_check.tower` with `INTGINE_MESH_INPUTS=1` to emit the size-prefixed synthetic payloads and end marker, or with `INTGINE_MESH_TRACE=1` to emit one admission byte per payload.

Native point location, segment traversal, routing-table construction and fixed-capacity paths are checked on generated meshes. The path fixture exercises both the typed query and the packed native result. [Navigation API, wire layout and reproduction commands](../../../library/intgine/navigation.md)

The gameplay projectile module registers an optional switchable component. It preserves authored direction and step through default initialization, computes the fixed-point step, assigns ownership and collision masks, tests team membership, advances the local transform, and requests retirement through the world coordinator. The path for resolving projectile contacts and the weapon firing system still need integration. The projectile checker emits its generated inputs with `INTGINE_PROJECTILE_INPUTS=1` and its observations with `INTGINE_PROJECTILE_TRACE=1`.

The match parameters checker exercises the 336-byte packed gameplay settings record, format-specific targets, clock overflow, seeded sudden-death modifiers and team-score winners. Its 2,705 cases include bytewise changes to every offset and ties between eligible teams. Run `match_parameters_check.tower` with `INTGINE_SETTINGS_INPUTS=1` for generated inputs or `INTGINE_SETTINGS_TRACE=1` for packed observations. The checked-in checksum covers the complete output from the pinned C# assemblies.

Match startup applies roster overrides and validates the match duration and spawn after creating world-owned input and position timelines. A gameplay component can retain typed timeline keys while other streams are added. The session checker compares defaults, repeated initialization, errors and partial updates on 384 matches. Set `INTGINE_SESSION_INPUTS=1` or `INTGINE_SESSION_TRACE=1` to emit its inputs or observations.

The same checker exercises the component registration path and its enabled singleton across 258 input steps. It records all eight player lanes, replaces earlier frames and verifies both successful and rejected reads, including reads while the controller is disabled.

Echo playback maps the current frame into the source round and reads the recorded input for the echo's source player. Before and after the source interval, the getter returns a neutral input. The standalone Release engine uses match width to map the echo ID and the allocated eight-lane timeline to bound the read. The echo checker covers 2,112 requests across all 11 match modes, including skipped frames, clock overflow, invalid indices and disabled controllers. Set `INTGINE_ECHO_INPUTS=1` or `INTGINE_ECHO_TRACE=1` to emit the generated requests or the observed results.

A persistent world can set `sim.retire_entity` to release the ECS node, transform and other components owned by each simulation entity. The callback receives the live generation, once per removed leaf, after child retirement and before slot reuse. Use `simulation_destroy` for immediate removal. The regular simulation tick flushes pending removals after the world update, and `simulation_dispose` retires remaining live roots. The coordinator must drain borrowed views and workers before structural removal and keep the hierarchy stable during the callback. The circle world and projectile world register this callback. They own their ECS nodes through `library/intgine/entity_nodes.tower`. A system borrows the value of `simulation_node` until that generation retires. After slot reuse, an old handle returns null and cannot remove its replacement. Worlds with additional row owners release them in the same callback.

## Engine parity audit

The reference revision is pinned above. The archived live-match comparison ran two 2,400-tick games with C# coordinating the match and consuming collision results from Tower. A fresh match in which Tower drives each tick still needs an oracle for states, ordered events, poses, and contacts. The standalone spring DLL and its Unity-style import tests exercise their own ABI.

| Area | Running today | Remaining comparison |
| --- | --- | --- |
| Simulation | Generic Tower tick, match/gameplay systems and binary observations for individual modules | Compose the persistent gameplay schedule, native match ABI and recorded-input comparison. |
| Entities | Stable generations, prefab mappings, hierarchy, registered ECS rows, enabled ordering and leaf retirement | Migrate remaining hand-maintained component stores, then measure dynamic world growth under a real match. |
| Physics | Fixed-point collision, ordered sweeps and contact publication run in Tower. Disjoint workers sort collider groups in the persistent collision test and the ECS circle path. | Compare the threaded full-match schedule with C# on recorded input. |
| Prediction | Temporal input repair and event delivery run in dedicated fixtures | Repair a persistent match through instrumented operations and check the corrected effects. |
| Performance | Managed spring and Tower hierarchy workloads have repeatable measurements | Time complete matching C# and Tower games on the same idle host and report peak memory. |

The archived Release coverage run exercised 5,375 of 8,831 sequence points, 2,961 of 5,183 branches and 819 of 1,429 methods. Those counts describe 77 observed groups in the reference. They do not measure the percentage of the engine ported. The original standalone project, assets and recordings stay outside this repository.


Match preparation and generator and pylon victory checks borrow the world's ECS
identity index for the lifetime of their update. The index grows as simulation
slots are bound and caps its allocation at the world's slot limit. A retired
objective can be replaced at the same index with a new generation. The objective
check exercises that transition, including the interval before the replacement
is bound and the ordered round-end and game-end events after it is bound.

## Threaded collision preparation

Open a `SweepOrderWorkers` with `open_sweep_workers(&workers, 4)`. Pass
`sweep_worker_order(&workers)` to `update_collision_world_with_order` on
each tick. Call `close_sweep_workers(&workers)` after the last tick. The
serial entry point is `update_collision_world`.

Workers sort disjoint group indices. Equal left bounds preserve incoming ECS
row order, including after a component is disabled and re-enabled. The
coordinator joins the workers before writing contacts or correcting poses.
A group with at least eight colliders can skip an initial range by binary
search when its right bounds are also ordered. Groups with crossing right
bounds retain the forward scan.

When the moving and obstacle groups each contain at least 1,024 rows, the
coordinator sends the obstacle sort to a persistent worker, sorts the moving
rows itself and joins the worker before the contact walk. Smaller groups and
hosts without worker support use the same stable insertion sort serially.
Set `CircleWork.serial_order` to request serial sorting for a world.
`circle_workers_check.tower` requires a Linux worker and checks the original
128-tick trace with 2,048 distant bodies added to exercise both sorts.

On Linux, compile `collision_tick_workload.tower` and run it with
`INTGINE_SWEEP_THREADS=1` for up to four lanes. The default input contains
2,048 shuffled entities. Set `INTGINE_ORDERED_INPUT=1` for ordered input,
`INTGINE_SMALL_GROUPS=1` for 24 entities, or `INTGINE_MIXED_WIDTHS=1` for
overlapping wide and narrow obstacles. It prints elapsed tick nanoseconds
and a digest of pair counts, hit counts and ordered contact payloads.

Compile `circle_worker_workload.tower` for a 1,024-mover and 1,024-obstacle ECS
sort workload. Run it once with `INTGINE_CIRCLE_SERIAL=1` and once without
that variable. Both runs must print the same digest. The elapsed value covers
64 collision ticks after two warmups and includes the coordinator join.

## Generic ECS worker batches

The `simulation_workers` boundary uses the same `WorkPool` transport for
simulation systems. `SimulationWorkItem(W)` carries an explicit world,
simulation, stable index and payload. The caller owns the descriptors and
keeps their payloads live until `simulation_workers_run` joins the batch.
A caller consumes results by item index, preserving deterministic publication
even when worker completion order varies. Items must own disjoint component
rows. Entity creation, destruction, enable changes and view closure stay in
the surrounding `SimulationStage` callback.

`simulation_workers_check.tower` exercises 32 joined batches over eight
independent rows and rejects reuse after pool close. This is a scheduling and
ownership boundary. It does not claim whole-match C# parity or a complete-game
speedup.

`simulation_update_worker_stages` validates all descriptors before starting a
tick. Each stage runs its structural callback and joins its disjoint row batch
before the next callback. Marked entities remain available to later stages
until the retirement callback runs at the end of the tick.

`simulation_workers_stage_check.tower` uses four native workers and eight ECS
rows. On each of 1,025 ticks a worker updates the current event source's row
after it has been marked for destruction. The next stage reads the joined
rows and publishes three events. The fixture checks the source's retirement
before its slot is reused. Set `INTGINE_WORLD_TRACE=1` to emit the same
254,200-byte trace as the original standalone custom-world fixture.

## Entity slot allocation and prefab cloning

A new world allocates entity slots in ascending order. While free slots
remain in that order, the store calculates the next slot from the free count.
An out-of-order return creates a 32-bit slot table. Explicitly reserving
a slot below the free-stack top also creates an inverse index, so that
reservation can move the top slot into the hole. Reuse keeps the original
generation and free-stack rules.

A prefab clone reserves the complete subtree before invoking component
callbacks. It assigns slots in preorder, so a child's remapped parent and
inherited enable state are available when its hierarchy link is created.
Each invocation owns its traversal and remapping allocation through the
component callback. A callback can clone another subtree while reading
its own map.

Build `entity_slots_workload.tower` to measure the cost of a world lifecycle.
Set `SLOTS` to 1984, 32768 or 65536 and `SCENARIO` to 0 for one creation,
1 for sequential creation and retirement, or 2 for shuffled slot reservations
followed by reverse reauthoring. The executable prints elapsed nanoseconds
and a deterministic digest. `hierarchy_workload.tower` measures repeated
subtree cloning and retirement at 9 or 257 members. Run it with
`INTGINE_WIDE_PREFAB=1` for 257 members and `INTGINE_LARGE_WORLD=1`
for 32,768 slots.

Component schemas and payload access are available through the generic
`library.intgine.components` module. Each `ComponentKind(T)` identifies the
registration in its owning store. `try_add_sim_component` preserves the
first payload on a duplicate, and `find_sim_component` returns null for an
absent owner or component. The enable and hierarchy paths use these accessors
on the same ECS rows as the existing simulation component API.

The world keeps the default prefab creator's frame and ordinal inline and
allocates explicit creator sequences on demand. The generation-reuse check
instantiates a second prefab from a recycled slot in the same frame. At
65,536 slots the empty store reserved 3,211,448 bytes with the lazy sequence
table. The preceding compact-slot version reserved 3,735,736 bytes. With a
creator at the highest slot, both reserved 4,260,024 bytes. These counts
include the store header and its live requested allocations on Linux x64.

The generic entity store and prefab hierarchy live in
`library.intgine.simulation_entities`. It uses `library.intgine.entity_identity`
for signed replay IDs and 128-bit spawn IDs. Import `library.intgine.entity_nodes`
to bind a simulation handle to an ECS node and retire that binding on destruction.
The gameplay flags live in `library.intgine.gameplay.entity_flags`. Existing
projects can still import the original `entity_store` and `abstractions` modules.

One allocation holds the fixed identity, enable, generation and hierarchy
columns. A second holds the aligned flag bytes. Free-slot tables and creator
sequences remain lazy. Prefab cloning assigns every destination identity in
parent-first order and completes the hierarchy before invoking the component
callback. `entity_store_check.tower` checks this ordering by cloning again
inside the callback and verifying both mappings.
