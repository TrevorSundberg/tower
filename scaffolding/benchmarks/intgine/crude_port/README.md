# Intgine standalone port

The reference is the standalone C# solution at revision `5dee413fc366e7fd30d2958c08d57198a05d19e8`. These modules are importable through ordinary Tower entry points. The project builds a match-stream CLI, a replay CLI and a native archive. The engine parity audit below lists the completed forward-match comparisons and the outstanding full-game recovery checks.

| Tower module | Behavior |
| --- | --- |
| `abstractions`, `metadata`, `selection` | Entity and spawn identity, match and level selection, protocol names and packed match customizations. |
| `match_start` | Match settings, eight squad and bot slots, character settings, deterministic round seeds and the 192-byte little-endian startup record. |
| `customizations_compat` | Managed `Customizations` and `Enhancement` names, packed bitfield accessors, target metadata and validity forwarding over the existing match-start representation. |
| `inputs` | The seven-byte per-player replay input, including signed movement, little-endian aim, shooting flags and world-space aim. |
| `inputs_compat` | Managed `Inputs` and `InputFlags` names and property-shaped accessors over the same seven-byte replay input layout and quantization routines. |
| `library.intgine.event_store_compat`, `events_compat`, `standalone_surface_compat` | Generic ECS-library event history plus the managed `EventStore`, `FixedAllocator`, `ComponentMetadata`, lifecycle, collision, ghost-state, sudden-death and simulation-limit names over the existing ECS records. The event ring grows to the fixed C# capacity, then preserves logical order while evicting the oldest frame. |
| `library.intgine.replay_recovery_compat` | Pure Tower names for the managed `ReplayRecovery` owner, progress, phase, opcode, preview, write and input contracts. The ECS-backed worker and Temporal splice behavior remain in the gameplay recovery implementation; this façade keeps the public owner opaque and requires completion before recovered-state reads. |
| `protocols_compat` | Pure Tower protocol, authenticator, relay, server-layout and Seq limits from the standalone abstractions, with immutable command and environment names. |
| `native_metadata_compat` | Typed metadata slots keyed by value and context, and arrays with generation-checked handles. Keep the registry at a stable address until every job and handle finishes. Allocate and release on the coordinator with readers drained. |
| `random`, `bot_axis`, `bot_controller` | Seeded input decisions, held targets, spring response, button hysteresis and changes in behavior during a match. |
| `library.intgine.fixed_allocator`, `library.intgine.dynamic_array`, `allocator`, `containers`, `entity_store`, `library.intgine.entity_store_compat`, `library.intgine.entity_lifecycle_compat` | Arena and bounded-array operations, generation-checked entity handles, parent and sibling links, authored-enable state, subtree clone with creator/frame identity, immediate and deferred destruction, and enable restoration. The fixed allocator now lives in the reusable library with an explicit caller-owned arena. The generic inline `DynamicArray6<T>` now owns the former crude fixture facade and matches the managed `FixedArray6<T>` layout. The entity store uses a fixed capacity and one writer. The compatibility facade exposes the standalone C# `EntityStore` operations over the same ECS-backed generation store, including retained spawn identities for destroyed slots. Optional lifecycle rows now provide generation-checked created and destroyed transforms, retired entity state, dense destroyed-index lookup, subtree capture and lifecycle-aware destruction. Worlds without transform history do not allocate these rows. |
| `library.intgine.component_array_compat` | ECS-backed `ComponentArray<T>` compatibility with sparse membership, enabled dense-prefix indexing, capacity checks, default/awake/destroy lifecycle callbacks, raw clone remapping, load-time insertion, get-or-add, dense-index access, snapshot iteration and removal. Component payloads stay in ECS-owned allocations while type queries provide the C# dense ordering. |
| `library.intgine.component_schema_compat` | Compile-time typed component schema values with enabled and total capacities plus lifecycle callbacks. Numeric capacity arguments are part of the schema type and are validated against Intgine limits. |
| `library.intgine.component_metadata_compat` | ECS-independent `ComponentMetadata` schema records with sparse and enabled capacities, lifecycle callbacks, validated `i16` entity-reference offsets, and generation-map remapping. The crude caller now imports this library implementation instead of carrying a second metadata helper. |
| `library.intgine.component_reference_remapper` | Registered-offset `ComponentReferenceRemapper<T>` for ECS prefab clones. It preserves invalid and external references, remaps only in-subtree `ObjectReference` fields, and exposes stable metadata count/offset accessors. |
| `library.intgine.component_schema_types` | Dependency-free shared lifecycle operation and callback types used by the ECS component array and metadata schema. |
| `library.intgine.fixed_array` | `FixedArray(T, capacity)` keeps structs inline with a compile-time element count. The six- and eight-element names are aliases. `DynamicArray6` also retains its live count. |
| `library.intgine.math.fixed64_conversions` | `Fixed64Decimal` carries a 96-bit unsigned coefficient, a decimal scale from 0 through 28 and a sign. Simulation values stay in Q32.32. |
| `library.intgine.math.fixed64_compat` | Vector constructors, directions, editing and arithmetic. Pass `vector2d_splat` or `vector3d_splat` to an in-place method for the scalar overload. The method returns a copy of the edited vector. The 3D relational operators compare every lane. `vector3d_compare` orders squared magnitudes. |
| `library.intgine.immutable_schema`, `library.intgine.immutable_asset_compat` | Typed builders, signed offset and length descriptors, checked copies, leases and independently retained array views. |
| `library.intgine.simulation_compat` | Generic simulation updates, threaded ECS jobs, prefab cloning, pose history, deferred retirement and event emission. Initialization is idempotent. A second start fails. |
| `library.intgine.transform_compat` | Managed `Transform` local/world reads and writes, parent changes that preserve world pose, enabled-prefix packing, generation-checked membership and removal over the ECS-bound transform rows. |
| `library.intgine.world_operations_compat` | Load, save, clear and clone the declared component arrays of a bound identity. Update enabled rows in disjoint worker ranges. |
| `library.intgine.layout_compat` | Borrowed record descriptors and recursive validation for packed layouts, enum storage, fixed buffers and immutable array handles. |
| `library.intgine.runtime_compat` | Pure runtime and recovery entry names for the standalone `IIntgineRuntime` lifecycle, typed input and progress records, and opaque-owner join/dispose helpers. Unity synchronization is outside this library. |
| `library.intgine.runtime_bridge_compat` | Packed Tower records matching the standalone `IntgineRuntime.Bridge.cs` entity, global, transform and presentation state, with conversion helpers over the ECS presentation records. |
| `animation_curve`, `animation_sampling`, `animation_rotation`, `fixed_trig` | Fixed-point curve baking, step and frame lookup, clamp/loop/ping-pong time, integer and vector interpolation, angle and quaternion interpolation. `animation_compat` now exposes the managed sampler entry names over these routines. |
| `asset_bytes` | Standalone immutable-asset envelope, SHA-256 validation, root bytes and checked relative array ranges. The caller supplies the expected schema fingerprint. |
| `immutable_asset_api` | `intgine_immutable_load` acquires a four-byte asset ID after checking the envelope. `intgine_immutable_copy` copies a checked payload range. Release each acquisition once. |
| `external_timeline_compat` | Simulation-owned external streams with 20-bit slot handles, heterogeneous storage, input correction, and release of all streams for one owner. Typed owners remain available for a single element type. |
| `transform_store`, `component_metadata` | Local and world transforms, optional lifecycle callbacks and component reference remapping after subtree identity allocation. Transform rows grow with component count. The generation-checked index grows separately with the highest transformed slot. Enabled rows form the dense prefix. |
| `event_payload`, `event_store`, `event_dispatch`, `event_abi` | Built-in and registered payloads, bounded event retention, ordered prediction and authority delivery, and the packed 76-byte bridge output on little-endian Linux x64. |

`entity_lifecycle_compat` is an optional companion to the identity store. Call
`intgine_entity_lifecycle_mark_created_subtree` after a prefab allocation and
`intgine_entity_lifecycle_capture_created` after transforms are available. The
created and destroyed queries return a generation-checked `CrudeTransform` and
frame. `intgine_entity_lifecycle_flush_destroy` records pending rows before
retiring them, while `intgine_entity_lifecycle_clear_reused` removes history
when a slot is authored again. This mirrors the C# transform lifecycle without
putting transform arrays in worlds that do not use presentation data.

## Building and reading an immutable asset

`immutable_asset_compat_check.tower` builds a recursive tree. Import
`library.intgine.layout_compat` for the descriptor types and constructors
and `library.intgine.immutable_schema` for fingerprinting. Register a
single `IntgineAssetLayout` per type. Supply managed record and field names
in declaration order and use `offsetof` on the Tower record. Set
`explicit_size` only for a declared size. Use `intgine_asset_array_layout`
for an array descriptor and `fixed_count` for an inline fixed buffer.
The schema writer accepts these explicit registrations for packed records,
primitive values, enums, Fixed64 and nested immutable arrays. It hashes
the type name on every reference and describes each type's fields once.
Keep the descriptor graph alive through each call that uses it.
Call `intgine_layout_validate_record(T, &layout)` to check the root type,
size, little-endian storage and packed field spans before using a record.
The caller supplies the field types and offsets. Validation follows inline
fields and stops at array handles. This allows a tree to contain arrays of
its own type. The asset writer also checks the array element descriptors.
Only an explicit record size permits unused tail bytes.

Start a zeroed `IntgineImmutableAssetBuilder(T)` with
`intgine_immutable_builder_open`. Add the leaves first with
`intgine_immutable_builder_add`. It copies the elements and returns the
descriptor to store in the parent. An empty leaf accepts a null source
and a count of zero. `intgine_immutable_builder_build` writes the root
and the appended ranges into a separate `ByteBuffer`. Release the builder
with `intgine_immutable_builder_dispose` and the buffer with `bytes_dispose`.

Each successful load owns one lease. To keep reading a range after
releasing it, open an `IntgineImmutableView(E)` before releasing the lease.
Use `intgine_immutable_view_read` for unaligned elements. Closing the last
lease invalidates the ID immediately. The bytes survive until the last
view closes. Call `intgine_immutable_view_close` once per open view.
Keep builders, leases and open views in their own storage without copying
the owner records.

## Updating a generic ECS world

`simulation_compat_check.tower` is a standalone example. Start with a zeroed
`IntgineSimulation(W)`. The first start or update initializes it. Call
`intgine_simulation_initialize` first to select a smaller entity capacity.
Attach a borrowed store with `intgine_simulation_attach_ecs`. If the world
uses transform history, call `intgine_simulation_enable_transforms` before
binding owners. Keep the simulation and its store alive until all workers
have joined. Dispose the simulation before disposing the store.

Use `intgine_simulation_bind_entity` to associate each authored identity with
an ECS owner. Register plain value components with
`intgine_simulation_register_authored` and their typed field visitor. This
walks a zero value once to discover serialized object references. Visit
every serialized field independently of the current value. For explicit
offsets use `intgine_simulation_register_value`. With a record descriptor use
`intgine_simulation_register_record(rows, kind, &layout, finish)`.
It collects nested `ObjectReference` offsets in declaration order and skips
transient fields and fixed buffers. The standalone remapper accepts the
same descriptor through `intgine_component_reference_remapper_register`.
The simulation registration paths copy offsets
and accept an optional initialization function. Owned resources need their
own copy and disposal hooks.
Switchable kinds use `include_prefab_switchable` and `include_entity_enable`
on the simulation's two schemas. Transform registration does both.

`intgine_simulation_clone` binds the entire subtree before copying registered
rows. It remaps internal references before calling each component's finish
function. External references keep their original indices. The caller owns
the frame number. Inside `intgine_simulation_update`, assign disjoint ECS
rows to `IntgineSimulationWorkItem(W)` descriptors. The call to
`intgine_simulation_run_workers` joins them before returning. Publish events
in simulation order on the coordinator with `intgine_simulation_add_event`
or `intgine_simulation_add_event_to`. The former defaults to predictive
delivery without a target.

After the update returns, the simulation captures the new clones' world
poses and flushes pending destruction in child-first order. Use
`intgine_simulation_set_enabled` and `intgine_simulation_destroy_immediate`
for structural changes to bound owners. The lower-level identity store alone
cannot release ECS rows.

`intgine_simulation_attach` and `intgine_simulation_detach` preserve the
world pose when transforms are registered. For a local pose, use
`intgine_simulation_set_parent` with `preserve_world` set to false.
Worlds without transform registration can use the same calls to change
links alone. Direct worker batches hold an ECS view until the join.
Make hierarchy and membership changes on the coordinator after the join.
`intgine_simulation_update_profiled` takes an optional caller-owned sink
for the entire update, the world callback and pending destruction.

### Fixed allocator offsets

The simulation owns a zeroed `IntgineFixedAllocator`. The first call to
`intgine_fixed_allocator_allocate_array(T, &sim.allocator, count)` acquires
the 580,000-byte backing store and returns a byte offset. ECS storage uses
its own pages. Offset zero stays reserved. Elements must be a multiple of
four bytes and the final head must remain strictly below capacity.

Use `intgine_fixed_allocator_index_type(T, &sim.allocator, base, index)`
to borrow a row. Pass `u8` and a byte index for a member inside the array.
The caller keeps the array length and element type. Bounds checks cover
the occupied arena as a whole. Allocate on the coordinator, give workers
disjoint indices, and join them before disposing the simulation. For a
standalone allocator call `intgine_fixed_allocator_dispose` explicitly.

### Recording external inputs

Keep a zeroed `ExternalTimelineRegistry` at a stable address for the lifetime
of the simulations that share it. A handle is valid only in its issuing
registry. Keep the registry and its type values in one compiled module.
Pass ordinary data across the native boundary. The linked gameplay modules
use explicitly typed keys and share the same frame writer.

Call `intgine_simulation_record_inputs(&sim, &registry, &handle)` on the
coordinator with a zeroed handle the first time. It records all eight lanes
from `sim.external_inputs` at `sim.current_frame`. Recording the same frame
again updates those observations in place. The caller controls the frame.
On allocation failure a prefix of lanes may already have been written.
These are input observations. Rewind repair belongs to Temporal.

Use `intgine_simulation_create_timeline` for a fresh stream of another type
or `intgine_simulation_ensure_timeline` to create or validate a handle.
An existing handle keeps its original owner. Values must be plain data
with initialized bytes. `SameOrThrow` traps on a conflicting observation.
`SetLatest` replaces it. A failed `external_timeline_registry_try_read`
clears its output for a missing observation or stale handle.

Run writes and owner changes between joined batches. Workers can read
the shared stream via `sim.external_timelines` until the batch returns.
Disposing the simulation releases its streams. To detach earlier, call
`intgine_simulation_release_timelines`. Retired slots stay invalid.
Dispose the registry with `external_timeline_registry_dispose` after
detaching every simulation, including those borrowing another owner's
handle. The disposed registry cannot issue new handles.

### Loading a generic world

Declare the total and enabled limits once in the component type. For
example, the settings fixture permits four stored rows, of which at most
three can be enabled.

```tower
var schema: IntgineComponentSchema(Settings, 4, 3) = {
    lifecycle: {callback: setup, context: bits(void*, &sim.world)}};
var field = intgine_world_register(sim.rows, "Settings", &sim.world.settings, schema, visit_settings);
```

The schema stores only the lifecycle. Replace the former `capacity` and
`enabled_capacity` initializer fields with the numeric arguments above.
Read the counts with `intgine_component_limits(schema)`. Use the same
declaration with `intgine_component_array_register` for an independent
array or `intgine_component_metadata_register` for reference offsets and
lifecycle metadata. The default schema enables all 64 slots. Registration
requires a positive enabled limit at most equal to the total, which is
capped at 1,984.

A packed component can use a descriptor for the same steps. Pass
`intgine_world_register_record(sim.rows, "Binding", &sim.world.bindings, limits, &layout)`
to the field table. The simulation copies reference offsets for subtree
cloning. The field table borrows the descriptor graph for loading and saving.
Keep that graph alive and unchanged while using the table. Both kinds of
field share lifecycle callbacks, enable handling and the worker pool.

Build a member catalog with
`intgine_world_build_schema(sim.rows, &fields[0], countof(fields), &reflection)`.
Start with a zeroed `IntgineWorldSchema`. The schema copies the field table
and owns the member paths. It borrows kind handles, declared names and
record layouts. Keep them alive and unchanged until calling
`intgine_world_schema_dispose(&reflection)` before releasing the kinds.
Component IDs follow the field table. Each component's `first` and `count`
select its members in `reflection.catalog.members`. Packed records use
increasing byte offset. JSON aliases do not add IDs.

Use `intgine_world_read_member(&sim, &reflection, id, member, &value)` and
`intgine_world_write_member(&sim, &reflection, id, member, value)` on the
coordinator after joining workers. These calls accept `u8`, `i32`, `i64`
and `bool`. A signed short or object reference uses `i32` and rejects
out-of-range writes. Raw fixed-point values use `i64`. A field marked
`read_only` protects its entire subtree from member edits. Set `flags` on
the enum layout for a flags descriptor. Disabled rows remain accessible.
A missing row, expired generation or active ECS view rejects access.

For component membership, use the component ID from the same catalog.
`intgine_world_has_component(&sim, &reflection, id, component)` includes
disabled rows. With the same arguments, `intgine_world_add_component`
initializes defaults and uses the bound entity's enabled state. It leaves
`Awake` for the caller after authoring. `intgine_world_remove_component`
invokes the destroy callback before releasing the row. Duplicate additions
and missing removals return false without invoking callbacks.

Use `intgine_world_default_json(&reflection, component, &json)` on the
coordinator to generate a single component object. It initializes a
temporary payload, leaves the ECS untouched and replaces the output
buffer on success. Release the result with `bytes_dispose(&json)`.

Import `library.intgine.entity_registration` and use
`intgine_world_register_entity(&sim, &reflection, &row)` for a
`RegisteredEntity` from the standalone setup stream. It binds the slot
and reads the declared components. The caller can release the JSON
and prefab name after the call. An empty span supplies an empty entity.
A failure during component loading can leave earlier rows applied.

- A named prefab uses its slot as its source. The template remains
  disabled. Its default enable bit controls the child in the new subtree.
- A scene row uses the supplied source and root. Its enable bit and
  parent decide initial membership. It runs `Awake` in document order.
  Both scene and prefab rows accept a parent slot that will be loaded
  later. Register them at frame zero.
- A row from `registered_replacement(slot, json, length, enabled)`
  detaches the slot and resets its root and source before start data.
  This operation defers `Awake`.

The same descriptor works before opening a world. Use
`intgine_create_default_record_json("Binding", lifecycle, &layout, &json)`
for defaults and `intgine_entity_json_read_record(&doc, "Binding", &value, &layout)`
to read one component from a parsed entity. Import
`library.intgine.component_reference_remapper` and call
`intgine_component_metadata_register_record(&metadata, limits, &layout)` to
retain independent reference metadata. Release it with
`intgine_component_metadata_dispose(&metadata)`.

Gameplay uses `SwitchableSchema(T, enabled, disabled)` to mirror the
component attribute. Its last argument is the number of extra slots for
disabled rows. For example, `SwitchableSchema(Settings, 3, 1)` gives the
same limits as the example above. Disabling a row keeps its storage.
The transform column continues to take its capacity from the world.

To serialize defaults before opening an ECS store, import
`library.intgine.entity_json_surface` and call
`intgine_create_default_component_json("Settings", lifecycle, settings_fields, &json)`.
Pass the `IntgineComponentLifecycle(Settings)` used for registration and
a visitor taking `AuthoredField` and `Settings*`. The helper zeroes a
temporary value, calls `SetDefaults` once if present and writes the
component's type and value. It never attaches or awakens a row. The
visitor must provide the value and set `*field.valid = false` on failure.
Initialize the output `ByteBuffer` to `default` and release it with
`bytes_dispose`. A failure leaves its previous contents intact.

`world_reflection_compat_check.tower` registers a settings array and the
simulation's transform column. Keep an ordered `IntgineWorldField` array
for the world. Use `intgine_world_transform` for the built-in transform
and `intgine_world_field` for an existing `IntgineComponentArray(T)`.
Register each kind once. Keep the kind, its name and its lifecycle context
alive until all its rows have been cleared or retired. The visitor receives
the address of a `T` payload and walks the same members on load, save and
object reference discovery. Use value types with no owned pointers.

`intgine_world_load_entity` accepts borrowed UTF-8 for a live bound identity.
It clears the declared rows, applies flags and enabled state, then reads
the input components in order. Defaults run at insertion and again before
reading fields. Pass `false` for `awake` to defer callbacks to the caller.
`intgine_world_save_entity` replaces an owned or empty byte buffer on
success and emits present components in schema order. A failed load or
copy can leave earlier components applied.

`intgine_world_clone_entity` copies the declared rows onto another bound
identity. Supply a source-to-destination slot map or null with zero slots.
The destination keeps its hierarchy, generation and enabled state. For a
new prefab subtree use `intgine_simulation_clone`. Both paths remap object
references before invoking `Awake`. Clear registered rows and flags with
`intgine_world_clear_entity` before reusing an owner.

`intgine_world_update_enabled` lends one contiguous `EntityQuery` to each
job. The caller supplies a simulation worker pool. Workers may write their
own payloads. Change membership and publish events on the coordinator
after the call joins. The example splits three enabled rows across two
jobs and leaves a fourth row disabled.

## Compile the standalone library and driver

From the Tower repository root on Linux x64, compile and run the build driver.

```sh
mkdir -p build/intgine-standalone
bootstrap/linux-x64/towerc scaffolding/benchmarks/intgine/crude_port/project.tower \
  --cc clang-19 -o build/intgine-standalone/build-project
build/intgine-standalone/build-project
```

The build produces `build/intgine-standalone/libintgine.a` and links the stream driver `build/intgine-standalone/intgine` against that archive. Set `INTGINE_OUTPUT` to select the executable path. The archive is written beside it. The build uses Clang 19 and LLVM 19 ar and objcopy. Each compilation unit contains Tower source. The archive also exposes the existing versioned local-input, polygon-clipping and circle/rectangle contact functions.

`project.tower` compiles the source-only modules individually so ordinary
Tower callers can import them directly. Only the units that own public
symbols go into the native archive and the linked LLVM modules. This keeps
transitive imports from exporting duplicate copies of the same functions.

Set `INTGINE_EMIT_BITCODE=1` to produce `<executable>.bc` for the stream CLI and `<executable>-recovery.bc` for the native opcode session. The recovery entry requires the tagged match header and reads eight input lanes and an authority mask per tick. The build compiles the library units once for both bitcode entries, links each entry’s dependencies and verifies both modules with LLVM 19. The recovery module retains `tower_main` and `work_thread_entry`, and passes that worker function directly to the Linux thread launcher. A named pool can still request its own entry. Pass this ordinary module directly to the temporal backend for scalar optimization and instrumentation. Its gate, counting-signal and worker-capacity imports bind to the Linux host. Recording retains each gate’s lifetime and ordered acquisitions and releases, the post consumed by each successful wait, and the CPU capacity observed at each query. A correction that needs different synchronization bindings still requires recorder support. The compiler assigns sites to linked worker bodies and their arguments. For a callback loaded from a job slot, it compares the live function pointer with compatible stored targets, including player motion, bot controls and sweep ordering. The Linux recording host starts the compiled worker on a platform thread, retains its argument and SSA definitions, and records the join against its return.

Query `intgine_runtime_version`, `intgine_runtime_max_entities` and
`intgine_runtime_input_byte_count` before opening a live match. They
describe the standalone runtime (version 5, 1,984 entity slots, seven
bytes per input). A network world takes its own capacity at preparation.
The live, recovery and network adapters stamp the current version onto
their copy of the start data. Raw `MatchStart` reads and writes preserve
the supplied version. A replay with a nonzero, incompatible recorded
version still fails validation.

Use `intgine_runtime_get_delay` to read the remote input delivery delay
in frames without joining a scheduled tick. The default is one frame.
`intgine_runtime_set_delay` accepts 0 through 194 inclusive. A rejected
value leaves the previous delay in place.

For an authored level, pass a `RecoverySceneInput` from `runtime_input_format`
to `intgine_runtime_open_scene` or `intgine_recovery_open_scene`. Set `level` to
the level index and supply the version 8 manifest as a byte span. Opening the
session copies those bytes. Use the same selected game mode and match format
as the level. The supplied `MatchStart` determines the seed, squads and timer.
The guest uses the replay loader for filtered prefabs, scene entities,
animation and navigation. An invalid level fails during loading.

The existing stock session uses `IGR1`. The authored session uses `IGR2`,
the same 192-byte match start, a little-endian signed 32-bit level index,
an unsigned 32-bit byte count and that many manifest bytes. Both formats
end in the same frame records. Input edits use offsets from the first frame
so the scene remains part of the original Temporal recording.

To supply individual registrations, use `intgine_runtime_open_registered`
or `intgine_recovery_open_registered`. Pass a `RegisteredScene` with rows
in call order. Give a prefab a terminated name and leave `prefab_name`
null for a scene entity. Use the original slot, parent, clone root, source,
enabled flag and JSON span. Set `parent` to -1 for a root. A prefab uses its
own slot as the source. Set `start_after` to the number of rows registered
before start data. Zero starts an empty ECS world first. Setting it to
`count` starts after the last row. Opening copies the rows and asset bytes,
so caller storage can be released when the call returns.

The `IGR3` guest installs optional animation sources first, applies the
registrations and start data, then binds the optional navigation bundle.
Slot numbers are preserved. Only the original setup inputs and subsequent
frame records enter Temporal. A correction edits the affected input bytes
after the setup block. See `recorded_scene.tower` for a player registered
before start and a controller registered afterward.

To replace the components of a slot during setup, add the result of
`registered_replacement(slot, json, length, enabled)` to the rows before
`start_after`. The replacement runs in registration order, makes the slot
its own source and root, and detaches it from its previous parent. The
guest uses the same pre-start loader as `network_replace_entity`. Parent
-2 is reserved for this operation. Ordinary scene roots still use -1.

### Incremental startup

Use `intgine_runtime_open_setup(&module)` when the host needs to inspect
or change the world between registrations. Keep this owner and its
`intgine_live_reader(owner, &preview)` through startup and the first tick.

1. Call `intgine_runtime_register_entity(owner, &row)` for each scene or
   prefab row. A replacement is valid only before start data.
2. Call `intgine_runtime_set_start(owner, &start)` once. You can register
   more rows, such as a controller, before the first tick.
3. Optionally call `intgine_runtime_set_navigation(owner, data, length)`
   once after start data. The runtime accepts one call to
   `intgine_runtime_set_animation_sources(owner, clips, count)` anywhere
   during setup, including an empty list.
4. Schedule or run the first tick to finish setup. A tick requested before
   start data returns false and leaves setup open. Close with
   `intgine_runtime_close(owner)`.

Setup calls copy their inputs. The guest applies them to one ECS world
in call order. Rebuild the guest and host together for this format.
`IGR4` and its raw event variant `IGC4` set the command bit and start with
zero untagged frames. Tag 4 precedes the 192-byte match start. Tags 5, 6
and 7 each precede a little-endian u32 byte length and a payload. The
payload is one registered row, a u32 count followed by animation sources,
or a navigation bundle, respectively. These four tags apply only before
the first tick. Tick, pose and save commands keep their existing layouts.

To inspect the current geometry, pass the owner, preview, settings and
output to `intgine_runtime_navigation_hash` or `intgine_runtime_bake_navigation`.
Each call joins pending work and discards the preview. The hash includes
the terminating zero. For a bake, pass an initialized `ByteBuffer` and
release it with `bytes_dispose`. A failed bake leaves the buffer intact.
Use its length because mesh bytes can contain zeros. The preview reads
the ECS geometry at the accepted frame. After discarding the preview,
the coordinator runs the same offline contour and mesh builder as the
network world. Installation still requires `intgine_runtime_set_navigation`.
See `recorded_scene.tower` for a bake before start and a late registration.

### Raw frame events

Use `IntgineEventSink` from `gameplay.world_event_types` to observe simulation
events before prediction and authority filtering. Install it after opening a
live runtime with `intgine_runtime_set_event_sink`, on a recovery guest with
`intgine_recovery_set_event_sink`, after network preparation with
`intgine_network_set_event_sink`, or on an open playback reader with
`intgine_events_set_sink`. Supply both callbacks or pass null to detach.
Installation is allowed only before the first tick. Keep the context alive
until close and avoid reentering the owner from a callback.

The coordinator calls `begin_frame(context, frame)` once per captured frame,
even when empty. Replace that frame's previous entries. Each `add_event`
receives a borrowed copy of one packed `EventWire` in store order. A scheduled
forward frame publishes on join. The live coordinator publishes corrections
to previous frames before it schedules that forward frame. Each correction
replaces all frames from its starting frame through the last simulated frame.

A packet that first confirms one or more past lanes causes one replacement,
even if the predicted values match. Duplicate confirmations are silent.
At tick start the runtime flushes pending authority edits, releases due
packets in frame order, then flushes any new authority edits from the batch.
Each flush starts at the earliest changed authoritative value. Authority
bits alone leave raw events untouched. Each changed remote prediction for
a past lane then publishes in frame and player order. Observers can see
several replacements for the same frame before the next forward tick.

For direct Tower delivery, import `library.intgine.events_compat` and open
an `IntgineEventDispatcher`. After the ECS workers join, call
`intgine_dispatcher_capture_frame(&observer, &sim.events, frame)` once
per completed frame, including empty frames. For a runtime that publishes
wire records, install `intgine_dispatcher_sink(&observer)` before the
first tick. Keep the observer at a stable address until the last callback.
If supplying individual events yourself, call `intgine_dispatcher_begin_frame`
and submit the ordered events with `intgine_dispatcher_add_event`.
Dispatch with the highest contiguous authoritative frame, a borrowed
context and a callback taking the context pointer and an `IntgineEvent`.
Begin a revised frame even if it has no events. Once that frame becomes
authoritative, the dispatcher can reject an outstanding prediction.
Close the dispatcher after the last callback. See
`event_data_compat_check.tower` for a custom payload correction.

`intgine_event_create` defaults to predictive delivery. Use
`intgine_event_create_with_delivery` to choose another mode without a
target, or `intgine_event_create_to` to include the target and spawn IDs.
Payload equality and hashing cover the length and all sixteen data bytes.
The dispatcher also uses the frame, event ID, source ordinal, delivery
mode and both identities to match a prediction.

To inspect a retained event through `library.intgine.runtime_bridge_compat`,
call `intgine_bridge_try_get_event` with a reader, index and output pointer.
Use `intgine_bridge_try_prepare_event_for_dispatch` on the delivery copy to
refresh health, ammo or weapon state. If its source has disappeared or
the spawn has changed, the call returns false and leaves the copy intact.

To receive the same effects from the packed gameplay bridge, import
`gameplay.event_observer`. Open an `IntgineEventDispatcher` with
`intgine_dispatcher_open` and install the value returned by
`intgine_dispatcher_sink` on the source. The dispatcher must stay at a
stable address until the source closes. Call `intgine_dispatcher_dispatch`
with the highest contiguous authoritative frame and a `GameplayEventSink`.
Delivery preserves the original predicted identity when a spawn moves to
another slot. An empty replacement frame can reject an earlier prediction.
`intgine_dispatcher_skip_history` suppresses effects through the latest
captured frame on rejoin. `intgine_dispatcher_clear` starts a new timeline.
Use `intgine_dispatcher_close` to release the owned queues.

Capture requires a matching guest. The live runtime selects `IGC1` for stock,
`IGC2` for manifests, `IGC3` for batch registrations or `IGC4` for incremental
startup. Each uses the corresponding
recovery layout.
Guest stream 2 records each tick's diagnostics, a four-byte frame number
and one 76-byte write per raw event. A diagnostic is a 396-byte `IGL1`
record containing the frame, byte count, severity, one reserved zero byte
and up to 384 bytes of message text. The coordinator reads accepted effects
in order and keeps stream 2 private. Normal delivery on stream 1 and existing `IGR1` and
`IGR2` inputs are unchanged. Rebuild direct users of `GameplayEventReader`,
`GameplayNetworkMatch` and `MatchInputStream` for the added fields.

Use `intgine_runtime_set_log` or `intgine_recovery_set_log` with a non-null
`IntgineLogSink` before or after ticking a guest. Both calls join pending
work. Attaching the first observer after play starts accepts a four-byte
edit to the capture marker. It leaves queued authority changes pending.
Only subsequent publications, including corrections, deliver diagnostics
to the new sink. Replacing an active logger leaves the revision unchanged.
Raw event callbacks still require frame zero. The callback borrows the
message for the duration of the call. A corrected frame can produce a
new message before its replacement events. With only an event callback,
diagnostics go to the host's default logger. For a direct network world
install its logger through `intgine_network_set_log` before lending it
to recovery. Rebuild the instrumented guest together with its host.

The stream entry accepts a match header followed by blocks of eight player inputs. It advances a recorded frame after all human lanes are authoritative. The `runtime_input_stream` module produces this format from local, confirmed and authoritative inputs, including delayed delivery and edits within the 195-frame input window. It retains input records and exposes the edited bytes. Repairing the running world from those bytes still requires temporal execution.

`intgine_runtime_tick_replay` joins outstanding work and consumes one frame.
It returns false without advancing if an earlier frame lacks authority or
any current human lane lacks authoritative input. Bot lanes need no input.
After a successful replay tick, the wire still includes the published frame.
Only subsequent ordinary ticks can be edited. Recovery uses replay ticks for
the authoritative prefix before its retention boundary.
`intgine_runtime_complete_replay` publishes pending edits without ticking.
Rebuild direct `MatchInputStream` clients with the new ring origin field.

For local fixture runs, follow `playground/scripts/check-language-ci.sh`.
Set `TOWER_FIXTURE_RUNNER` to the compiled `check-intgine` tool when
configuring CMake. Check for the `--run-built` command and the list of
executed fixtures in the log. The presence of `.ready` files alone only
establishes compilation.

Import `library.intgine.math.scalar` for the Q32.32 power, binary exponent, binary and natural logarithms, tangent, and cosine magnitude from sine. The standalone archive exports these as `intgine_fixed_{pow,pow2,log2,ln,tan,sin_to_cos}_v1` and exports the unchecked, truncating multiply as `intgine_fixed_fast_multiply_v1`. Every argument and result in these seven ABI functions is a signed 64-bit raw Q32.32 value. The natural logarithm rounds to an integral fixed-point result after scaling the binary logarithm.

The companion module `library.intgine.math.scalar_interpolation` provides clamped linear interpolation, smooth step, cubic Hermite interpolation, signed movement toward a target, sign copying and component tolerance comparisons. Its native functions use the same raw Q32.32 arguments.

The `library.intgine.math.fixed64_compat` module is the standalone C# math surface in Tower. `Fixed64` is the eight-byte Q32.32 value used by the ECS rows, while `Vector2d`, `Vector3d` and `FixedQuaternion64` aliases preserve the managed names. It includes the scalar extension operations, angle conversion, vector projections and quaternion constructors used by the standalone source. The crude build includes this unit and exports the raw `intgine_fixed64_*_v1` entry points. Exact managed edge-case comparison remains a later correctness stage.

Use `fixed64_precision()` for one raw step and `fixed64_epsilon()` for
the geometry tolerance of 4,096 raw steps. `vector3d_angle` returns degrees.
`fixed64_quaternion_lerp` normalizes the linear blend. For shortest-arc
interpolation use `fixed64_quaternion_slerp`.

For vector interpolation, `vector2d_lerp` scales the difference between
endpoints. `vector2d_lerped` and `vector2d_lerp_in_place` weight each
endpoint separately. The two products can round differently at a single
raw step. `vector3d_slerp` takes unit directions and an unclamped fraction.
`vector3d_are_almost_parallel` compares a signed dot product to a cosine
threshold, so opposite unit directions fail a positive threshold.

`vector2d_to_vector3d` maps planar coordinates to X and Z with a separate
height in Y. `vector3d_to_vector2d` drops the height. Both `vector3d_rotate`
and `vector3d_inverse_rotate` rotate a point about the origin before adding
the supplied translation. Use `fixed64_quaternion_rotate` for a normalized
direction. The indexed lane functions return pointers into the supplied
value. For ECS rows keep the borrow within the current iteration.

Import `library.intgine.math.fixed64_conversions` to read and write
raw signed integer text. For example, `fixed64_parse("4294967296")`
returns one whole unit. `fixed64_try_parse` clears the destination on
failure. It follows the original sign handling, including removal of
a leading minus before parsing the signed suffix. A positive suffix
outside i64 range is rejected. `fixed64_raw_to_string` takes a pointer
to a caller-owned `DecimalText` from `library.decimal_text`.

For display, import `library.intgine.math.fixed64_text` and pass a
pointer to a `Fixed64Text` buffer to `fixed64_to_string`,
`fixed64_to_formatted_string`, `vector2d_to_string`, `vector3d_to_string`
or `fixed64_quaternion_to_string`. Writers append a zero byte and return
the length excluding it. Two-dimensional vectors round ties to even at
two decimal places. Three-dimensional vectors round them away from zero.
The text API uses a decimal point and handles the default scalar display
and the two-place custom display. Localized and arbitrary managed format
strings remain outside this API. See `layout_compat_check.tower` for
examples that use the same packed primitive as the ECS.

The `library.intgine.fixed_array` module provides generic inline `FixedArray6(T)` and `FixedArray8(T)` values with the managed capacity and checked indexing contract. These are value components and stay outside worker scheduling until a world system explicitly borrows them.

The `library.intgine.navigation_baker_compat` module preserves the managed
`NavigationBaker.GetGameMode`, `GetSourceHash`, and `Bake` entry points. It
delegates to the ECS scene baker and source hasher already used by the world
API.

The `library.intgine.constants` module carries the managed entity, event,
component-capacity, and invalid-index limits with their original widths.

The `library.intgine.dynamic_array` and `library.intgine.core_compat` modules
expose the managed `DynamicArray6<T>`, deterministic random, game-mode,
match-format, match-mode, entity-flag, simulation-limit, and version names.
They are inline or forwarding value APIs and do not introduce a second ECS
store or a second random stream.

The `library.intgine.animation_compat` module keeps the managed curve,
sampling, track, property, clip, and library names available to source
importers. It forwards sampling to the existing fixed-point animation code and
leaves decoded assets and animated ECS rows owned by the gameplay library.

The `library.intgine.events_compat` module provides event constructors,
typed reads, writes and dispatch. Pass a null registry for built-in events.
For a custom packed record, initialize the simulation and call
`intgine_simulation_register_payload(Payload, World, &sim, width, &ids[0], countof(ids))`
before starting or updating it. The simulation owns the registration,
seals it on start or first update and frees it on disposal. Its workers
can read that registry and fill disjoint event slots. Publish those slots
in order after joining, as in `simulation_compat_check.tower`.

Outside a simulation, start with a zeroed `IntgineEventSchemas` from
`library.intgine.event_data_compat`, register types with
`intgine_event_register_payload`, then call `intgine_event_schemas_seal`
before use and `intgine_event_schemas_dispose` after the last reader.
Every ID must be positive. The simulation reserves the twenty built-in
IDs and rejects an entire registration if any ID belongs to another type.
The supplied packed width must equal `sizeof(Payload)` and fit in sixteen
bytes. Supply a concrete unmanaged record without pointers or padding.
Tower checks the declared width and type identity. It cannot infer all
managed marker, generic or packing restrictions from a type alone.
Each receiver needs the same declaration. Only the event ID, length and
payload bytes describe the payload on the wire.

To share declarations between simulations, call
`native_metadata_get(NativeMetadataArray(i32), Payload, &owner)` during
setup. Copy the supported IDs into the returned slot with
`native_metadata_copy`. Register them with
`intgine_event_register_metadata(Payload, &schemas, width, &owner)`.
This copies the declaration into the receiving registry. The registry
then owns its IDs independently of the metadata. Use
`native_metadata_find` for a lookup that never allocates.
Typed copies remain valid until `native_metadata_release_all` even if the
slot receives another copy. Release after readers have joined.
See `native_metadata_compat_check.tower` for a complete example.

The simulation and standalone store use the same `IntgineEventStore(T)`.
Records supply a `frame` field. The checked store refuses to evict an
event from the incoming frame. The release initializer permits that
eviction and retains the newest 2,048 events.

The `library.intgine.filter_definition` module owns the two serialized filter
masks and their zero-selection matching rule. Match-mode-to-format resolution
stays in the gameplay selection table, so the metadata record does not carry a
second catalog or hidden global state.

The `library.intgine.bot_input_compat` module exposes the managed bot-axis and
bot-controller names over the deterministic spring and random stream already
used by the ECS bot workers.

The `library.intgine.selection_compat` module exposes the managed
`FilterDefinition` and `LevelModes` records and forwards level-mode selection
to the existing deterministic selection implementation.

Use `library.intgine.serializer_compat` for standalone values. Call
`intgine_serialize(SerializerDirection.Save, &value, &buffer, visit_sample)`
with a default-initialized or owned `ByteBuffer`. Save replaces the buffer
on success. Load borrows its UTF-8 and updates fields in place. A failed
load may have applied earlier members. Initialize defaults before loading
and use a temporary destination if partial updates must be discarded.

With a packed descriptor, call
`intgine_serialize_record(SerializerDirection.Save, &value, &buffer, &layout)`
or use `SerializerDirection.Load`. JSON follows byte offsets even when
declaration order differs. Set `transient` for nonserialized members and
`aliases` and `alias_count` for former names. Those members still occupy
storage and contribute to the asset schema under their declared names.
Use ASCII names without quotes or backslashes. The record overload supports
signed 16, 32 and 64-bit integers, bytes, booleans, enums with supported
JSON storage, object references, Fixed64 raw values and nested records.
It rejects `u64` JSON values. Array handles serialize their offset and
length. Inline buffers support `i16`, `i32` and `u8` elements.

The typed visitor lists serialized fields in layout order using ASCII
identifier names. Use `authored_visit` for scalars, enum bits, aliases and
inline `i16`, `i32` or `u8` arrays. `authored_values` shares the ECS transform,
identity and fixed-point vector visitors with gameplay. `serializer_reference`
reads and writes the signed two-byte entity index. Missing or null members
preserve defaults. An alias applies only when the current key is absent.
To read several components from one document, call `entity_json_open` once
on a default `AuthoredJson`, then use `intgine_entity_json_read` for each
component and dispose the token vector. See `serializer_compat_check.tower`.

The `library.intgine.navigation_compat` module exposes the managed navigation
mesh, polygon, link, occluder, corner, path, view, bundle, and query names over
the packed immutable mesh representation. Bundle deduplication, wire validation,
and visibility continue to use the existing deterministic implementations.

The `library.intgine.mode_compat` module exposes the managed mode/format info,
match-mode, and game-mode selector methods over the existing protocol IDs and
level capability filters. It does not duplicate the selection tables.

The `library.intgine.standalone_surface_compat` module exposes the remaining
pure standalone collision, component-lifecycle, ghost-state, sudden-death,
weapon, replay-limit, and simulation-version names over the ECS records and
deterministic masks already used by gameplay.

The `library.intgine.entity_json_surface` module provides read-only
schema-aware byte-span inspection for component presence, flags, integer
members, and boolean members. Entity creation remains owned by the ECS
`world_assets` loader, and JSON mutation plus Unity object-reference resolution
remain bridge work.

`match_start.tower` exposes `BotAssignments` and `SquadAssignments` aliases over the ECS-compatible inline player slots, with the managed mask and fill operations retained.

The gameplay collision layer module also retains the managed 32-bit layer values, and the diagnostics library accumulates collision counters by coordinator merge after worker contact passes. `MatchPhase` is exposed as the `GameState` layout and the starting weapon value remains stable.

The standalone archive also exposes fixed-point orientation operations through the `intgine_rotation_*_v1` functions. The Tower implementations are in `library.intgine.math.orientation` and `library.intgine.math.rotation_matrix`. Euler constructors take pitch, yaw and roll. Euler extraction yields roll, pitch and yaw in degrees. The point transform rotates a point of any length without normalizing it. The matrix interfaces use row-major Q32.32 values, and the 4×4 constructor reads the upper-left 3×3 block. The algorithms follow the public FixedMathSharp revision attributed by the pinned engine. Comparison with the engine's own copies is pending. [FixedMathSharp df8d45c](https://github.com/mrdav30/FixedMathSharp/tree/df8d45c2b2e9eb0235c49471bfc0222e3d56b0d5)

The stream driver reads one 192-byte match header, then a 56-byte block of eight player input lanes for each tick. It confirms completed frames and writes ordered event deliveries as consecutive 76-byte records. The included level has a controller and player, weapon and projectile prefabs. An embedding Tower program can call `gameplay_open_level` from `gameplay.world_scene` with decoded entity slots, poses, parent links and a typed component loader. The loader attaches ECS components after all identities exist. It can call `gameplay_scene_ensure_slot` to revisit a live slot and update its prefab provenance while retaining its existing components. The caller supplies the memory and worker providers used in `main.tower` and closes the world after the match. The navigation binder retains its own copy of the selected mesh.

For networked play, zero-initialize a `GameplayNetworkMatch` at a stable address and import `gameplay.world_network_api`. A host can schedule a server start before or after preparing its level. The host exchanges clock requests and replies and polls with monotonic milliseconds. Polling starts the prepared ECS world at the mapped time, or after the grace period when no clock reply has arrived. Each call to `intgine_network_tick` takes one forward input block and captures that frame's events. Pass the last confirmed frame to `intgine_network_deliver`, using `-1` while all frames are predictions. Closing the session releases the world and preserves the next request ID.

To overlap a forward tick with host work, call `intgine_network_schedule_tick`. The session copies the eight input lanes before returning. Call `intgine_network_complete_tick` before reading or editing the ECS world. The next tick, event delivery and session close also join pending work. The coordinator captures the completed frame's events once. On hosts with a single execution lane or a bounded worker set, the same update executes on the caller and completion publishes its events.

A level importer can call `intgine_gameplay_load_player` with one 72-byte packed player and `intgine_gameplay_load_match` with the controller’s two prefab references and its 336-byte packed settings. Both attach a row to an existing scene slot before match startup. Player fields retain their authored values until the normal clone and awake operations.

An authored world can install its map of signed clip keys and UTF-8 source documents with `intgine_animation_set_sources` before its first tick. A successful call installs the whole map once, including an empty map. The world owns the decoded sample data and resolves component handles against its own ECS schema. Network callers use `intgine_network_set_animation_sources`, which joins any pending tick. For tools, `intgine_animation_source_decode` and `intgine_animation_source_encode` convert between source JSON and an owned `AuthoredAnimationClip`. Release decoded data with `intgine_animation_source_clear`.

`intgine_animation_encode_library` accepts unique signed clip keys and tracks in authored order. It writes the standalone clip schema, packed tables, raw samples and payload digest. `intgine_animation_load_library` opens that envelope, maps playable tracks to the supplied ECS fields, and replaces the world's clip table only when every clip binds. The world owns the new sample bytes. The single-clip APIs continue to borrow sample bytes from the caller. The packed writer preserves raw track data, while playback requires a single constant sample or one sample per frame including the endpoint.

An importer can hash or bake navigation directly from a registered ECS world through `gameplay.world_navigation_api`. `intgine_world_navigation_hash` writes a Base64 SHA-256 fingerprint of the settings and eligible geometry. `intgine_world_bake_navigation` returns a caller-owned mesh in a `ByteBuffer`. It expands static collider outlines by the agent radius and clearance, connects walkable cell polygons and directed portals, and retains the regions reachable from spawn points. It writes the route table and projectile visibility grid into the mesh. A network session exposes the same operations after joining its pending tick.

The geometry-level `intgine_navigation_bake_level` takes decoded ground, expanded blocking footprints, portals and occluders. `intgine_navigation_bake_bundle` takes geometry for the five game modes and six match formats. Variants with identical mesh bytes share an entry offset in the version 4 bundle. Supply that bundle to `intgine_world_set_navigation` after match startup and before the first tick.

The standalone build links the live and echo roster, bot input, ECS-backed bot target selection and navigation, threaded movement and aim/fire control, ordered swept and discrete contacts, pickups, scoring, animation, moving platforms and weapon and projectile handling. The original entity JSON loader now has a schema-aware inspection surface, and external timeline names map to the owner-keyed rewind storage. Exact bot, JSON, temporal-correction and whole-match behavior still require the later correctness pass. Each pellet uses the fixed-point spread and inherits velocity from the moving platform under its launch position. A player or generator hit emits an event from the shooter and one from the projectile. Pylon hits change ownership during rounds. The fixed-point C# comparisons below describe earlier isolated fixtures.

At round start the match queues the previous roster for destruction and clones a live player for each lane, followed by the echoes from each earlier round in order. A live player starts at its team spawn. An echo starts at the recorded position of its source player on that round's first frame. Clone identity, firing cooldown, speed, health and starting equipment are initialized for each new entity. Position history is sampled before the match controller advances and before animation or player movement. The controller applies sudden-death objective progress and echo damage ahead of hill scoring and the round timer. These paths are compiled into the standalone library. Tick-by-tick comparison of the integrated match is pending.

The live input interface is in `gameplay.live_runtime_api`. It takes a retained TemporalOpcodesV1 module for the match, builds local controls, accepts confirmed eight-lane frames and authoritative seven-byte lane inputs, and supports scheduled ticks. `intgine_runtime_complete_replay` submits pending edits to the session. `intgine_runtime_writes` enumerates effects from the accepted revision.

The project also builds a sibling `-replay` executable. Set `INTGINE_REPLAY_MANIFEST` to the exported scene manifest and pass one recorded match as JSON on standard input. The executable writes its match result as JSON on standard output. The library exposes the same forward playback through `match_replay_api.tower`, with a caller-selected ECS worker count and optional diagnostic sink. The port currently has compile and link evidence for this path. Comparison with original recordings is pending.

For forward playback of a directory recording, set `INTGINE_REPLAY_DIRECTORY`
to the directory described below and run `intgine-replay`. It reads the
manifest and player input files from that directory, advances the same
four-lane ECS world, and writes the same result JSON as the stdin command.

### Play a directory recording through Temporal

Build [the recorded example](#linking-the-recorded-example-on-linux-x64).
Set `TT_PROJECTILE_AUDIT_DIR` to a private directory containing
`replay.json`, `intgine-scene-manifest.json` and a binary `player-N.tt` for
each listed slot, including bots. Each file contains consecutive seven-byte
inputs. An empty file is valid. Missing files fail the load. A short final
sample gives a neutral input for that frame. The directory reader ignores
embedded input strings.

```sh
TT_PROJECTILE_AUDIT_DIR="$directory" "$out/recorded-scene"
TT_PROJECTILE_AUDIT_DIR="$directory" INTGINE_AUTHORITY_DELAY=7 "$out/recorded-scene"
```

The first command opens independent live sessions with delays of 0, 7 and
120 ticks. The second runs one delay within the retained input window.
At tick `t`, the host submits the samples for `t - delay` when due, schedules
one forward tick and joins it. It runs exactly `frameCount + delay` ticks.
The delay controls delivery of authority. It leaves the runtime's remote
prediction setting alone. Unset `TT_PROJECTILE_AUDIT_DIR` to run the
original examples.

Tower hosts can import `recorded_match` and `recorded_inputs`. Start with
a zero-initialized `RecordedMatch`, call `load_recorded_match` and open
each session with `open_recorded_match`. The caller can install event
and profile sinks before the first `recorded_tick` and read ECS data
after each successful tick. Keep the recording, delay and opcode module
fixed until `intgine_runtime_close`, then release the recording with
`clear_recorded_match` after the last session.

The example reports the next frame, last authoritative frame, accepted
revision and number of edits to previously published input. Those counts
do not measure projectile segments, wall hits or gameplay equivalence.
The runtime fixture uses generated input and observes the opcode boundary.
Comparison against a complete private recording is pending.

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

The event dispatch checker covers the four delivery modes, repeated dispatch, and a frame correction that changes the source entity slot while preserving spawn identity. With `INTGINE_EVENT_TRACE=1` it writes the six packed deliveries to stdout. The historical matched managed output has SHA-256 `ebf9e30ace75f6a3e4d224be9d1086bf658beb701997f3c1252449547c62b43b`. That trace covers built-in events. A managed comparison of custom schemas and full simulation delivery remains open.

The generic simulation fixture compares 1,025 original standalone updates on generated input with the Tower world callback, including entity generation reuse and 3,075 ordered events. The health fixture invokes the shipping gameplay health setters, and the clone and timeline fixtures compare the original subtree identities and lane observations. Set `INTGINE_WORLD_TRACE`, `INTGINE_HEALTH_TRACE`, `INTGINE_CLONE_TRACE` or `INTGINE_TIMELINE_TRACE` respectively to emit their binary observations. These checks leave whole-game tick equivalence and performance open.

The gameplay roster checks squad selection, echo identities and scoring modes with `INTGINE_MATCH_ROSTER_TRACE=1`. The navigation bundle checker emits the complete generated version 4 bundles and their selected mesh slices with `INTGINE_NAVIGATION_BUNDLE_TRACE=1`. Packed mesh admission uses `mesh_open` with an `AssetBytesView`: callers keep the input alive while using a successful view. Run `navigation_mesh_check.tower` with `INTGINE_MESH_INPUTS=1` to emit the size-prefixed synthetic payloads and end marker, or with `INTGINE_MESH_TRACE=1` to emit one admission byte per payload.

Native point location, segment traversal, routing-table construction and fixed-capacity paths are checked on generated meshes. The path fixture exercises both the typed query and the packed native result. [Navigation API, wire layout and reproduction commands](../../../library/intgine/navigation.md)

The gameplay projectile module registers an optional switchable component. It preserves authored direction and step through default initialization, computes the fixed-point step, assigns ownership and collision masks, tests team membership, advances the local transform, and requests retirement through the world coordinator. The world now calls the firing and impact systems. Their combined behavior still requires comparison against the original. The projectile checker emits its generated inputs with `INTGINE_PROJECTILE_INPUTS=1` and its observations with `INTGINE_PROJECTILE_TRACE=1`.

The match parameters checker exercises the 336-byte packed gameplay settings record, format-specific targets, clock overflow, seeded sudden-death modifiers and team-score winners. Its 2,705 cases include bytewise changes to every offset and ties between eligible teams. Run `match_parameters_check.tower` with `INTGINE_SETTINGS_INPUTS=1` for generated inputs or `INTGINE_SETTINGS_TRACE=1` for packed observations. The checked-in checksum covers the complete output from the pinned C# assemblies.

Match startup applies roster overrides and validates the match duration and spawn after creating world-owned input and position timelines. A gameplay component can retain typed timeline keys while other streams are added. The session checker compares defaults, repeated initialization, errors and partial updates on 384 matches. Set `INTGINE_SESSION_INPUTS=1` or `INTGINE_SESSION_TRACE=1` to emit its inputs or observations.

The same checker exercises the component registration path and its enabled singleton across 258 input steps. It records all eight player lanes, replaces earlier frames and verifies both successful and rejected reads, including reads while the controller is disabled.

Echo playback maps the current frame into the source round and reads the recorded input for the echo's source player. Before and after the source interval, the getter returns a neutral input. The standalone Release engine uses match width to map the echo ID and the allocated eight-lane timeline to bound the read. The echo checker covers 2,112 requests across all 11 match modes, including skipped frames, clock overflow, invalid indices and disabled controllers. Set `INTGINE_ECHO_INPUTS=1` or `INTGINE_ECHO_TRACE=1` to emit the generated requests or the observed results.

A persistent world can set `sim.retire_entity` to release the ECS node, transform and other components owned by each simulation entity. The callback receives the live generation, once per removed leaf, after child retirement and before slot reuse. Use `simulation_destroy` for immediate removal. The regular simulation tick flushes pending removals after the world update, and `simulation_dispose` retires remaining live roots. The coordinator must drain borrowed views and workers before structural removal and keep the hierarchy stable during the callback. The circle world and projectile world register this callback. They own their ECS nodes through `library/intgine/entity_nodes.tower`. A system borrows the value of `simulation_node` until that generation retires. After slot reuse, an old handle returns null and cannot remove its replacement. Worlds with additional row owners release them in the same callback.

Declare a prefab world's copy operations in a `PrefabSchema(World, count)`
in the order their awake handlers should run. Pass the schema and the map from
the entity store's clone callback to `clone_prefab_components`. It binds every
destination identity through the world’s binding callback before the first component runs. `clone_prefab_values`
copies attached value components into independent ECS rows. Its optional
callback receives the new row and the complete map for reference remapping
and awake. Supply a custom copy operation for components that own resources.
The portal fixture clones a clone and resolves sibling references. The
metadata fixture checks sparse membership, callback ordering and unaligned references. Awake observes each new row in its owning ECS entity.

When a gameplay world opens, `authored_schema` supplies the same 17 component
kinds to prefab cloning, entity enablement and animation. The field visitor
records the offsets of serialized object references, including those inside
the controller's sudden-death settings. A clone remaps references inside the
subtree, keeps external references intact, and runs the component's awake
handler after publishing its enabled state. A controller cloned before startup
receives its match settings in `intgine_world_start`.

For a host that owns the clock, open a world, set `sim.frame` and
`sim.inputs`, and call `intgine_world_update(&sim)`. It runs the gameplay
systems, captures created poses and retires pending entities without
incrementing the frame. A physics scene can run before match startup with
no controller. A player still needs the match data used by its systems.
For a started match, `intgine_world_tick(&sim, &inputs)` supplies the inputs
and increments the frame after the same update succeeds.

For a standalone session with its own scheduled worker, zero-initialize a
`GameplayNetworkMatch` and call `intgine_network_open_standalone` with
the desired entity capacity and worker count. No clock messages are needed.
Use `network_register_scene_entity` and `network_register_prefab` from
`gameplay.network_bridge`. Both operations join pending work and accept
registration until the first tick. Use `intgine_network_set_start` once.
It installs a versioned copy of the start data and initializes any enabled
controller. A controller registered later uses that same start data.
`network_replace_entity` remains a pre-start operation.

The first tick can run without a controller in a physics-only scene.
A player needs a controller to record its input history. Use
`intgine_network_tick` or `intgine_network_schedule_tick` plus
`intgine_network_complete_tick`, then `intgine_network_close` when done.
The direct session consumes forward inputs. Use the Temporal guest API for
corrections to past frames.

The standalone example first advances a controllerless scene. In a second
world it creates a disabled prefab and a child, clones both, then toggles
the clone. Build it after the archive from the repository root.

```sh
bootstrap/linux-x64/towerc scaffolding/benchmarks/intgine/crude_port/prefab_scene.tower \
  --cc clang-19 --link build/intgine-standalone/libintgine.a \
  --link "$(clang-19 -print-file-name=libm.so.6)" -o build/intgine-standalone/prefab-scene
build/intgine-standalone/prefab-scene
```

For separately registered, independently copyable components, use
`include_prefab_value` or `include_prefab_switchable` on `world.prefab_schema`.
A finish callback receives the complete subtree map and the clone frame.
Components that own external resources need their own copy and lifetime operations.

A host with multiple simulations can open one store with `intgine_immutable_open` and pass it to each `intgine_world_open_with_assets`. Each world retains the store. A single-world caller can use `intgine_world_open` to create a private store. Matching navigation and animation payloads share bytes within a store. Clip descriptors retain their world-specific ECS bindings. Replacing or closing a world releases its leases. Release the host's own store reference with `intgine_immutable_close`.

Generic simulations import `library.intgine.simulation_assets`. After initialization and before the first tick, call `intgine_simulation_load_animations` with an encoded animation library. For navigation, set the start data first and pass the complete mesh bundle to `intgine_simulation_load_navigation`. Each loader validates the asset and installs it once. A failed load leaves the handle available for a retry. The simulation holds its own leases until disposal.

To read a clip's samples or a mesh's nested tables, open an `IntgineImmutablePayload` with the matching store, schema and typed handle. Its byte view retains the packed image across simulation disposal. Close it with `intgine_immutable_payload_close` after the last read.

## Reading a scheduled frame

Keep the `GameplayNetworkMatch` at a stable address while a tick is pending.
Import `gameplay.world_network_api` and call
`network_entity_data(&session, id, &health)` or
`network_global_data(&session, &state)` from the coordinator. The first read
joins the pending worker and captures events before reading ECS rows.
Later reads reuse the completed frame. The destination type selects the
reader. An expired generation returns false and clears the destination.

For the same queries as the live and recovery readers, import
`gameplay.network_bridge` and `library.intgine.runtime_bridge_compat`.
Pass `intgine_network_reader(&session)` to the `intgine_bridge_*` readers.

The same typed reads work with a network, live or recovery reader.

```tower
var health: HealthData;
var hill: TeamHillOccupantsData;
var has_health = intgine_bridge_entity_data(reader, id, &health);
var has_hill = intgine_bridge_global_data(reader, &hill);
```

The entity reader accepts `HealthData`, `AmmoData`, `WeaponData`,
`PickedUpData`, `IntgineEntityState` and `IntgineEntityPresentationState`.
Keep the full ID including its generation. A disabled entity can still
provide data. A missing value or stale identity clears the destination
and returns false. Use `intgine_bridge_presentation_state` to include a
retained pose after destruction. The global reader accepts
`IntgineGlobalState` and `TeamHillOccupantsData`.

Use `network_write_pose` with a local or world transform and
`network_set_debug_draw` with a caller-owned `NetworkDebugDraw` for
`network_draw_entity`. These calls join pending work before accessing rows.
The typed `network_read_member` and `network_write_member` accept `u8`,
`i32`, `i64` or `bool`. Writes require an existing authoring scope.
`network_replace_entity` accepts an authored JSON byte span before startup.
Keep the session and callback contexts alive until the final join. A
recovery owner borrowing the session has exclusive access until close.
It queues raw frame markers and events for delivery at each successful join.

Build `scheduled_scene.tower` with the same archive and math library as
`prefab_scene.tower`. It reads a disabled player prefab after one scheduled
tick, then reads the match state and hill occupants after another. The
third tick exercises debug drawing and world and local transform access.
It also drives recovery over the 195-frame boundary on a two-lane ECS
world, including a missing human input and a destroyed entity.

Import `library.intgine.runtime_bridge_compat` to read the standalone
presentation records. Borrow a reader with `intgine_live_reader(owner, &preview)`
or `intgine_recovery_reader(owner, &preview)`. Direct ECS recovery accepts a
null preview. Keep the owner and its preview table alive for every call.
Reads wait for the worker and clear the destination if no value is available.
`intgine_bridge_destroyed_state` takes an entity slot and
`intgine_bridge_destroyed_at` takes a position in the destruction list.
`intgine_bridge_presentation_state` requires the matching generation, including
when the only remaining transform is the one captured at destruction.

To inspect components, import `gameplay.world_reflection_api`. Open an
independent descriptor table with `intgine_reflection_open_schema()` and
release it with `intgine_reflection_close_schema(schema)` after using the
borrowed names. For example, `reflection_find_member(schema, "Health",
"Current", &member)` gives the component and member IDs for this build.
Use `intgine_bridge_has_component(reader, slot, member.component_id)` to
check presence even when the entity is disabled. Check its enabled state
separately with `intgine_bridge_is_enabled(reader, slot)`. The type passed
to `intgine_bridge_read_member(reader, slot, member.id, &value)` must match
the descriptor. Signed short fields and object references use `i32`.

For gameplay defaults, use `reflection_find_component(schema, "Owner", &component)`
and copy `component.id` before closing the schema. Calling
`intgine_reflection_create_default_json(id, &json)` needs only the ID from
this build. It works before creating a simulation and while a worker runs.
It writes a single component object suitable for the entity's `components`
array. Invalid IDs leave the output unchanged. The older
`intgine_reflection_default_json` still requires an open simulation.
Both calls use the same ownership rules as saving an entity.
When adding a component in an authoring scope, the ECS row receives
the same defaults and inherits the entity's enabled state. Loading
defers `Awake` until references are ready.

Pass an initially empty `ByteBuffer` to
`intgine_bridge_save_entity(reader, slot, &json)`. The returned UTF-8
length excludes the final zero. Release it with
`intgine_reflection_dispose_json(&json)`. Saving a nonempty entity
can change its authored identity. The guest returns the JSON in a
discarded preview, then accepts a separate command to preserve that
operation across earlier input edits. The command stores only the slot.

Use `intgine_bridge_write_pose(reader, slot, local, transform)` to set a
transform through the same live, recovery or network handle. Set `local`
to true for parent space or false for world space. The call joins any
scheduled tick and returns false for a slot without a transform. A guest
uses its preview table to check the slot in the accepted revision. The
write takes effect before the next tick and leaves pending authority
edits queued. Rebuild both host and guest for this operation.

The first pose write or entity save sets bit 31 of the IGR or IGC marker and inserts an
i32 count of preceding untagged frames immediately after the marker.
The original setup and those frames follow unchanged. Subsequent records
start with a u32 tag. Zero precedes a complete tick. One and two precede
a world or local pose, respectively, with an i32 slot and three f32 values
for X, Z and rotation in degrees. Three precedes an i32 slot for an
entity save. IGQ1 remains a temporary query at EOF. Its fourth word
holds the component or member ID for reflection reads.
Retained lane offsets let Temporal repair an earlier input across these
commands. If a corrected history has no transform at the requested slot,
the setter leaves that world unchanged. No pose command advances the clock.

## Reading an accepted Temporal frame

Import `gameplay.recovery_native_binding` alongside
`gameplay.live_runtime_api` or `gameplay.recovery_api`. Obtain both
tables from the same loaded guest and keep it resident until close.
Call these readers on the coordinator. They join scheduled work.
A queued authority edit becomes visible after
`intgine_runtime_complete_replay` or the next publication.

```tower
var preview = recovery_native_preview();
var health: HealthData;
var state: PresentedMatch;
var has_health = runtime_entity_data(owner, &preview, id, &health);
var has_state = runtime_global_data(owner, &preview, &state);
```

Recovery owners use `recovery_entity_data` and `recovery_global_data`.
A direct recovery world accepts a null preview. The entity readers
support health, ammo, weapon identity, pickups, entity state and pose.
Global readers support match state and team hill occupancy. A stale
generation or absent component returns false and clears the typed value.

The accepted-frame bridge also exposes the retained data that the standalone
`IntgineRuntime.Bridge` uses after a completed tick. Read `EventCountData` and
`DestroyedCountData` with `runtime_global_data` or `recovery_global_data`.
Use `runtime_entity_state` or `recovery_entity_state` when a caller has only a
slot and needs the current live state. This slot-only query resolves the
generation inside the accepted frame. Generation-bearing reads remain strict
and reject stale identities.
Use `runtime_event_data` or `recovery_event_data` with a zero-based logical
event index to obtain the packed `EventWire`. `runtime_destroyed_data` and
`recovery_destroyed_data` select a retained entity by slot and generation,
while `runtime_destroyed_at_data` and `recovery_destroyed_at_data` select its
position in the retained list. Missing events, expired generations and out of
range retained positions return false without mutating the destination.

A recorded read appends a 16-byte `IGQ1` header at the accepted input
length in a temporary splice. Navigation requests also append 32 bytes
of settings. `NavigationSources` returns a u64 count followed by
88-byte source records in ECS capture order. Each record contains nine
raw Q32.32 lanes, two signed collision masks, the shape kind and a
zero or one occlusion flag. A zero count describes a valid empty scene.
An absent payload means capture failed. The old `NavigationBake` tag
is reserved. Rebuild both sides together. Only the recovery guest recognizes this
short final record. It reads the selected ECS data without ticking.
The coordinator copies the pending reply and discards the splice.
The accepted input, events and revision stay in place. Subsequent
publications can skip ticket numbers consumed by previews. The native
`intgine_runtime_read` and `intgine_recovery_read` calls return a
`MatchReply` with length zero for an absent value.

To draw a completed frame, pass a `DebugDraw(void)` to
`intgine_runtime_set_debug_draw` or `intgine_recovery_set_debug_draw`.
All three callbacks are required. Keep the context alive through the last
draw, including any transfer to a live runtime. Call
`intgine_runtime_draw_entity(owner, &preview, slot)` or
`intgine_recovery_draw_entity(owner, &preview, slot)`. A borrowed network
world accepts a null preview. These calls join pending work and return
false for an unconfigured sink, missing slot or no drawable components.

The drawing request uses the same temporary splice with a separate
`MatchDrawing` reply. It holds one command for each attached drawable
component, including disabled components. The six slots cover swept points,
mobile and static circles, mobile and static rectangles, and moving
platforms. The coordinator discards the preview and checks every command
before invoking the sink in component order. Coordinates, radii, half sizes
and angles retain their raw signed fixed-point values.

### Linking the recorded example on Linux x64

Build the standalone archive with `INTGINE_EMIT_BITCODE=1`. Use the
`share/tower` resources from a native build of the matching compiler.
`instrument_recovery.tower` runs the same TemporalOpcodesV1 backend
on the linked module so it can see calls across compilation units.

The recorded entry imports `work_ticket_portable` alongside the linked
worker. This keeps batch ticket claims in the guest and lets the recorder
handle the underlying semaphore calls. When inspecting undefined symbols
with `llvm-nm-19 --undefined-only --just-symbol-name "$out/intgine-recovery.bc"`,
expect `work_signal_try` and `work_signal_wait`. An unresolved
`work_signal_ticket` prevents instrumentation.

From the repository root, set `kit` to that resource directory and
`out` to the directory containing `intgine-recovery.bc` and
`libintgine.a`. The example uses the LLVM 19 tools.

```sh
src=scaffolding/benchmarks/intgine/crude_port
tc=bootstrap/linux-x64/towerc
"$tc" "$src/instrument_recovery.tower" --library --emit object \
  --target x86_64-pc-linux-gnu -o "$out/record.o"
llvm-objcopy-19 --keep-global-symbol=main "$out/record.o" "$out/main.o"
opt-19 -internalize-public-api-list=runtime_format_value,tower_allocate,tower_reallocate,tower_deallocate,tower_trap \
  -passes='internalize,globaldce' "$kit/runtime-host-linux-x64.ll" -o "$out/runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$out/runtime.bc" -o "$out/runtime.o"
clang-19 -Wl,--export-dynamic "$out/main.o" "$out/runtime.o" -Wl,--start-group \
  "$kit/script-native-linux-x64.a" "$kit/script-linux-x64.a" -Wl,--end-group \
  -lLLVM-19 -ldl -lm -lpthread -o "$out/instrument-recovery"
"$out/instrument-recovery" "$out/intgine-recovery.bc" "$out/guest.bc"
opt-19 -passes=verify -disable-output "$out/guest.bc"
llc-19 -O0 -relocation-model=pic -filetype=obj "$out/guest.bc" -o "$out/full-record.o"
llvm-objcopy-19 --localize-symbol=work_thread_entry "$out/full-record.o" "$out/guest.o"
"$tc" scaffolding/host/native_opcode_entry.tower --library --emit object \
  --target x86_64-pc-linux-gnu --cc clang-19 -o "$out/host.o"
llvm-objcopy-19 --wildcard '--keep-global-symbol=tw_native_*' '--keep-global-symbol=tower_native_*' \
  "$out/host.o" "$out/guest-runtime.o"
"$tc" "$src/recorded_scene.tower" --cc clang-19 --target x86_64-pc-linux-gnu \
  --link "$out/guest.o" --link "$out/guest-runtime.o" --link "$out/libintgine.a" \
  --link /lib/x86_64-linux-gnu/libm.so.6 -o "$out/recorded-scene"
```

Localizing the guest's `work_thread_entry` keeps its recorded jobs
separate from the host worker pool, which resolves its entry dynamically.
The Linux x64 recovery tool partitions the initial recording function
when it exceeds 65,536 basic blocks. Each internal function handles up
to 2,048 original blocks. The caller keeps the stack slots and passes
live values between functions in a private allocation for that call.
This happens after instrumentation so the opcode sites and repair
functions stay intact. The full module is still large. Run LLVM verification
and native code generation one at a time.

The Linux x64 recorded entry built at `f466a8ca3` reserved about 45 MiB
on the calling thread's stack. Its first call faulted with an 8 MiB
stack. A 128 MiB process stack allowed the initial recording to complete.
To run the example from a shell with that limit, use this command.

```sh
(ulimit -s 131072 && exec "$out/recorded-scene")
```

On that build, appending the first captured tick returned
`Changed native branch requires a new path`. Full-match incremental
corrections remain open.

## Standalone diagnostics

Enable collision counters on a prepared match with
`intgine_network_capture_collisions`. Read a `CollisionCapture` through
`intgine_network_collision_diagnostics`. Its `last` and `accumulated`
rows count completed collision passes. Static query counts reflect the
groups that overlapped the broadphase bounds. Hit counts can exceed the
number of contacts that fit in a receiver. Disabling capture preserves
both rows. `intgine_network_reset_collision_diagnostics` clears both
and retains the capture setting. All three operations join a scheduled
tick first. Each world owns its counters from first enable until close.
Direct world owners can use the corresponding `intgine_world_` calls
between updates. Rebuild callers that embed `GameplayWorld`.

A native host can install `IntgineLogSink` and `IntgineProfileSink` through `intgine_network_set_log` and `intgine_network_set_profile`. The network match joins any pending tick before replacing its callbacks. A log callback receives a level and borrows the UTF-8 message bytes for the duration of the call. The default console sink writes ordinary messages to stdout and warnings and errors to stderr.

Profiling is optional. Supply begin and end callbacks and leave the clock fields zero to measure in monotonic nanoseconds on Linux. A host clock supplies both `now` and `ticks_per_second`. Profiling callbacks run on the thread that performs the work. Pass a null profile sink to detach it. A recovery worker inherits its borrowed world's profiler, can temporarily override it, and restores it when closed. Keep callback contexts alive until the owner joins the work using them.

### Player profiles and relay rosters

Import `roster_api` and `roster_types` for the standalone player-profile JSON and relay command-line formats. A profile owns its optional UTF-8 name and carries the same `BotSettings` used by a match-start slot. Use `intgine_roster_player_copy` for an independent copy. `intgine_roster_parse` takes either the squads format or the player-profiles format. Duplicate keys update their original slot. Names are URI-escaped in both the JSON and command-line forms. Start owners and output buffers at `default` and call the corresponding clear or dispose function when finished.

### Seq log shipping on Linux x64

Import `seq_api` and `seq_types`. Pass an explicit server URL, API key (empty for anonymous ingestion), positive per-queue capacity and optional problem callback to `intgine_seq_open`. Strings are UTF-8 byte spans. Enqueue copies the message, exception and current properties. A null property value removes the property. Warning and higher levels release held messages during a pause. Optional repeat suppression uses the level and message with ASCII digits omitted.

A dedicated thread sends CLEF batches to the configured server’s `/ingest/clef` endpoint using `/usr/bin/curl`. Credentials and events travel through an anonymous descriptor. `intgine_seq_flush` takes a millisecond timeout and returns whether the queue drained. `intgine_seq_stop` requests cancellation from any thread. After all external callers have returned, `intgine_seq_close` joins the sender and releases its storage.

## Background recovery

If a live runtime already has its level and start data, call
`intgine_recovery_open_runtime(&runtime, human_mask)` before the first tick.
The Tower wrapper is `replay_recovery_open_runtime`. The call joins pending
work and returns null if the runtime is unconfigured or has advanced. On
failure the caller still owns the runtime.

On success the call clears `runtime` and transfers the guest, input buffers
and callbacks to the recovery owner. Discard any readers of the old handle.
Create a recovery reader with the same preview table. Keep the module and
callback contexts alive. The worker uses the accepted Temporal session,
including setup edits and preview ticket numbers. See `read_setup` in
`recorded_scene.tower` for the transfer in both directions.

`intgine_recovery_input` copies a frame, player lane and input into the worker's queue. Set the target frame, then call `intgine_recovery_start`. Input producers can continue to enqueue while the worker runs. The coordinator polls `intgine_recovery_progress`, joins with `intgine_recovery_complete` and may start it again after more inputs arrive. Closing cancels the worker and joins it before releasing storage.

For stock and authored opcode guests, call `intgine_recovery_set_event_sink`
before advancing the first frame. The worker queues a copy of each raw
event and the frame numbers in publication order. Joining delivers those
frames to the coordinator, including empty frames and repeated corrections.
A failed batch delivers no partial events. The public write iterator hides
the private capture stream. A borrowed network world uses the sink installed
on that world before opening recovery. It regains the sink on close.

To continue normal play on a recovered guest, call
`intgine_recovery_take_runtime(owner)`. This joins the worker and returns
null unless it has caught up and no input remains queued. If an input
arrived after the worker finished, start recovery again before retrying.
The successful call transfers the existing Temporal session, input history,
future input queue and callbacks. The old handle reports `Transferred`.
Stop its producers and close it with `intgine_recovery_close`. The new
handle accepts the ordinary `intgine_runtime_*` calls, including scheduled
ticks and late corrections. Keep the module and callback contexts alive
until `intgine_runtime_close`. A borrowed network world stays with its owner.

`intgine_recovery_open_world` takes an exclusive borrow of a started, frame-zero network world for forward catch-up on complete human authority. `intgine_recovery_open_guest` takes the native opcode module for the matching level. The stock entry accepts the tagged recovery header followed by eight player lanes and their authority mask per frame. Correcting either an input value or its authority edits the accepted stdin of the same guest. `intgine_recovery_writes` visits its accepted effects after the worker finishes. `recovery_native_opcodes` binds to Tower's native recorder, splice, accept and effect APIs. The full instrumented stock-world module compiles and links with the Linux recording host. Tick-by-tick execution and corrections across worker boundaries still need verification.

## Engine parity audit

The reference revision is pinned above. The archived live-match comparison ran two 2,400-tick games with C# coordinating the match and consuming collision results from Tower. A private per-frame comparison now runs the C# and Tower worlds independently. The recovery stream reserves its initial event ring, event delivery buffer, input timeline and ECS collision scratch space at setup. A native allocation trace of the stock one- and two-tick inputs confirmed that the first two ticks used the reserved storage. Later frames can grow these buffers as needed. With generated movement and firing inputs, every captured byte matched for the first 1,200 frames of each of the seven eligible levels at one, two and four Tower workers. Captures include match state, entity identity and hierarchy, poses, health, weapons, ammunition, pickups, ordered events and contacts. The eighth level declares an empty match-format mask. Its two authored entities load through `intgine_replay_open_authored_level`, which opens the level section in an unstarted world. The caller closes the world with `intgine_world_close`. The standalone capacity fixture also matched the enabled and total counts of all 17 ECS component types on each of its six playable maps. The standalone spring DLL and its Unity-style import tests exercise their own ABI.

| Area | Verified on the standalone port | Remaining comparison |
| --- | --- | --- |
| Simulation | Across 32 configurations from the original bot fixtures, C# and Tower matched the observed state on all 1,020,319 forward frames at one, two and four Tower workers. | Repeat the comparison with archived player inputs and late authority. |
| Entities | All 17 gameplay component registrations match the managed names and order. Their enabled and total population peaks matched in the six sustained-fire scenarios. | Exercise component lifetimes and registration through full recorded-match correction. |
| Physics and navigation | Ordered contacts matched in forward play. Baking the 19 eligible shipped level and mode combinations produced the same 20,011,158 bytes as the managed fixture. | Compare the corrected projectile contacts for the recorded-map tests. |
| Prediction | Reduced native opcode fixtures check frame appends, edits, deletion and output against fresh runs. | The full stock guest still needs to accept a first tick and repair late inputs through the same session. |
| Performance | Forward and corrected behavior have separate measurement fixtures. | Run the original performance workloads on both engines after full recovery correctness is established. |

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

The standalone bot input stage uses the movement worker pool. The coordinator resolves targets, paths and aim against the current ECS world. Each worker advances one bot’s movement axes, aim axes and shooting button with that bot’s own random state. The coordinator joins the workers and writes the resulting seven-byte inputs in ECS query order before the match records the frame. Single-lane worlds run the same control function on the coordinator.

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

In a standalone match, each local pose lives on its entity as an ordered ECS
component. Physics, threaded player movement, hierarchy operations and animation
use that same row. The prefab schema copies the local pose to the newly bound
entity and sets its enabled state from the destination hierarchy. A source without a transform produces no transform
row. `match_place_player_at_spawn` applies the selected map point's world pose
to an existing player. A missing point places the player at the origin and
returns `SpawnLookup.Missing`. Invalid map ownership returns
`SpawnLookup.Invalid` before writing the player pose.

A host moving a swept point discontinuously can call
`intgine_physics_teleport_swept_point` with its generation handle and a
world-space pose. The next collision pass sweeps from the resulting world
position, including parent rotation. `intgine_physics_reset_sweep` clears
the previous hit and starts a new segment at the current world pose.
Both calls require a transform and an attached swept-point component.
Call them between updates after joining scheduled work.
