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
| `library.intgine.fixed_allocator`, `library.intgine.dynamic_array`, `allocator`, `containers`, `entity_store`, `library.intgine.entity_store_compat`, `library.intgine.entity_lifecycle_compat` | Arena and bounded-array operations, generation-checked entity handles, parent and sibling links, authored-enable state, subtree clone with creator/frame identity, immediate and deferred destruction, and enable restoration. The fixed allocator now lives in the reusable library with an explicit caller-owned arena. The generic inline `DynamicArray6<T>` backs the crude fixture facade and stores six inline slots followed by a signed 16-bit count. A six-integer value occupies 26 bytes. Use `dynamic_array6_items` for a typed copy of all six slots. The entity store uses a fixed capacity and one writer. The compatibility facade exposes the standalone C# `EntityStore` operations over the same ECS-backed generation store, including retained spawn identities for destroyed slots. Optional lifecycle rows now provide generation-checked created and destroyed transforms, retired entity state, dense destroyed-index lookup, subtree capture and lifecycle-aware destruction. Worlds without transform history do not allocate these rows. |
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

For circle contacts, rectangle sweeps and broadphase queries without a
gameplay world, use the [standalone physics modules](../../../library/intgine/physics/README.md).
The fixed-point operators and trigonometry live in `library.intgine.math`.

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

The standalone gameplay world uses `entity_store_create_pooled()`. This
store reuses empty component and buffer pages until disposal. It pools
small coordinator indexes through 16 components and the first four rows
of narrow tables. Workers with a lease keep the old index intact until
publication or discard. Ordinary stores still release empty pages and
budgeted stores keep separate receipts for index growth.

For a known population, `entity_query_reserve_result(kind, capacity)`
reserves space for component pointers. Call it on the coordinator
after registration and before opening a view. It preserves row order,
payload addresses and the enabled count. Setup streams use it for
identity, transform, enable, prefab and map owner indexes. Spawn points
and player clones share the map owner index. Its reservation is bounded
by both the schema and the world capacity. Reserving timeline
space for the countdown and prediction window leaves every frame
unobserved until the simulation writes it.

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

Both the compatibility simulation and `Simulation(GameplayWorld)` own a
zero-initialized `IntgineFixedAllocator`. The first call to
`intgine_fixed_allocator_allocate_array(T, &sim.allocator, count)` acquires
the 580,000-byte backing store and returns a byte offset. ECS storage uses
its own pages. Offset zero stays reserved. Elements must be a multiple of
four bytes and the final head must remain strictly below capacity.

Use `intgine_fixed_allocator_index_type(T, &sim.allocator, base, index)`
to borrow a row. Pass `u8` and a byte index for a member inside the array.
The caller keeps the array length and element type. Bounds checks cover
the occupied arena as a whole. Allocate on the coordinator, give workers
disjoint indices, and join them before disposing the simulation.
`intgine_world_close` releases the arena after entity retirement. A
generic world releases it in `simulation_dispose`. For a standalone
allocator call `intgine_fixed_allocator_dispose` explicitly. Rebuild
Tower callers that embed the simulation by value after this layout change.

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

The Intgine platform checks compile `gameplay/world.tower` as a Linux x64
library object. This checks the combined ECS and gameplay specializations
against the compiler's template budget. Linking the whole engine and
running match inputs require the standalone build below.

From the Tower repository root on Linux x64, compile and run the build driver.

```sh
mkdir -p build/intgine-standalone
bootstrap/linux-x64/tower scaffolding/benchmarks/intgine/crude_port/project.tower \
  --cc clang-19 -o build/intgine-standalone/build-project
build/intgine-standalone/build-project
```

The build produces `build/intgine-standalone/libintgine.a` and links the stream driver `build/intgine-standalone/intgine` against that archive. Set `INTGINE_OUTPUT` to select the executable path. The archive is written beside it. The build uses Clang 19 and LLVM 19 ar and objcopy. Each compilation unit contains Tower source. The archive also exposes the existing versioned local-input, polygon-clipping and circle/rectangle contact functions.

`project.tower` compiles the source-only modules individually so ordinary
Tower callers can import them directly. Only the units that own public
symbols go into the native archive and the linked LLVM modules. This keeps
transitive imports from exporting duplicate copies of the same functions.

On Linux x64 the driver builds a native SHA-256 compression routine when
it finds both the LLVM 19 shared library and LLD. Set `LLVM_SHARED` and
`LLVM_LLD` to their absolute paths if they are installed elsewhere, and put
the library's directory on `LD_LIBRARY_PATH`, because the emitter records only
the library's name. The defaults are `/usr/lib/llvm-19/lib/libLLVM-19.so` and
`/usr/bin/ld.lld-19`.
Set `INTGINE_NATIVE_SHA256=0` for a portable build or
`INTGINE_NATIVE_SHA256=1` to require the native routine at build time.

The constructor checks for SHA and SSSE3 on the running CPU. A store on
an unsupported CPU uses the portable implementation, as do the recorded
LLVM programs. Both paths use the same padding, schema checks and
ownership rules. Callers use `intgine_immutable_open` or
`intgine_world_open` in either build.

Set `INTGINE_EMIT_BITCODE=1` to produce `<executable>.bc` for the stream CLI and `<executable>-recovery.bc` for the native opcode session. The third module, `<executable>-interval.bc`, advances a borrowed world by one recorded gameplay tick. The recovery entry requires the tagged match header and reads eight input lanes and an authority mask per tick. The build compiles the library units once for all three bitcode entries, links each entry’s dependencies and verifies all three modules with LLVM 19. The recovery module retains `tower_main` and `work_thread_entry`, and passes that worker function directly to the Linux thread launcher. A named pool can still request its own entry. Pass this ordinary module directly to the temporal backend for scalar optimization and instrumentation. Its gate, counting-signal and worker-capacity imports bind to the Linux host. Recording retains each gate’s lifetime and ordered acquisitions and releases, the post consumed by each successful wait, and the CPU capacity observed at each query. A correction that needs different synchronization bindings still requires recorder support. The compiler assigns sites to linked worker bodies and their arguments. For a callback loaded from a job slot, it compares the live function pointer with compatible stored targets, including player motion, bot controls and sweep ordering. The Linux recording host starts the compiled worker on a platform thread, retains its argument and SSA definitions, and records the join against its return.

When linking a custom Linux executable that uses the named worker pool,
export `work_thread_entry` for dynamic symbol lookup. For example, pass
`-Wl,--export-dynamic` to the compiler driver. Exercise the executable with
at least two workers to verify the lookup. A single worker can run inline.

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

To clone a registered subtree, use
`registered_clone(source, destination, enabled)` in the setup rows before
or after start data. The source must already exist. The ECS chooses the
next free slot for the clone. Supply that slot as `destination` so a change
in allocation order fails registration before later rows can refer to the
wrong instance. The recorded request reserves parent -3 and sets both slot
and root to the expected destination. The resulting entities keep their
normal ECS source and clone-root metadata. Omit the prefab name and payload.
This encoding applies only to recorded registrations. See the subtree
checks in `recorded_scene.tower`.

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
Begin a revised frame even if it has no events. The frame marks where to
remove old history. Replacement events carry their own frame numbers and
can occur later. Submit them in order. Once the original frame becomes
authoritative, the dispatcher rejects a missing prediction if its delivery
mode requests a rejection. A moved event can then be delivered separately.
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

Use `library.intgine.navigation_grid.nav_grid_cell(position, minimum, size)`
for signed cell coordinates. The mesh supplies a positive Q32.32 cell size.
The function subtracts the origin with saturation, rounds the quotient to
Q32.32 with ties away from zero, then floors each axis. Coordinates can fall
outside the grid. Projection includes exact outer edges and first checks a
previous polygon. Visibility falls back to a linear search for an exterior
endpoint.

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

The standalone archive exposes fixed-point orientation operations through
`intgine_rotation_*_v1`. The implementations live in
`library.intgine.math.orientation` and `library.intgine.math.rotation_matrix`.
Euler constructors take pitch, yaw and roll. Euler extraction returns roll,
pitch and yaw in degrees. The point transform accepts a point of any length
without normalizing it.

The two Euler constructors, Euler extraction, angle, angle-axis,
direction and point transform matched the pinned engine's C# assembly
on 4,096 sets of raw fixed-point inputs. Matrix conversion and look
rotation are additional helpers outside that comparison. The matrix
interfaces use row-major Q32.32 values. The 4×4 constructor reads the
upper-left 3×3 block. These operations follow the
[FixedMathSharp revision attributed by the engine](https://github.com/mrdav30/FixedMathSharp/tree/df8d45c2b2e9eb0235c49471bfc0222e3d56b0d5).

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

The project also builds a sibling `-replay` executable. Set
`INTGINE_REPLAY_MANIFEST` to the exported scene manifest and pass one
recorded match as JSON on standard input. The executable writes its match
result as JSON on standard output. The library exposes the same forward
playback through `match_replay_api.tower`, with a caller-selected ECS worker
count and optional diagnostic sink. The Linux x64 executable has been
checked against saved results for six input streams and three directory
recordings. A missing manifest produces a `scene-manifest-missing` result.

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

From the repository root on Linux x64 with Clang 19, compile each checker as an ordinary program with the deterministic numeric profile, which the reference traces assume. The compiler follows its imports.

```sh
set -eu
port=scaffolding/benchmarks/intgine/crude_port
out=$(mktemp -d)
trap 'rm -r -- "$out"' EXIT
for entry in "$port"/*_check.tower; do
  ./bootstrap/linux-x64/tower "$entry" --target x86_64-pc-linux-gnu \
    --cc clang-19 --numeric-semantics deterministic --jobs 1 -o "$out/check"
  "$out/check"
done
```

The match-start checker compares every byte with a synthetic match configuration encoded by the pinned managed assembly, including the bot in slot seven. The bot checker runs five sequences of 256 ticks against reference checksums. With `INTGINE_BOT_COMMANDS=1` it writes the commands for the private reference binding. With `INTGINE_BOT_REFERENCE=1` it reads the original observations on stdin and diagnoses the first differing tick and field. The observations cover axis position, velocity, held target, inertia, decision timer, button state, the next random sample and encoded movement. The animation fixtures use managed reference samples for value, timing, rounding and rotation boundaries.

The fixed-point trigonometry and quaternion code follows FixedMathSharp as distributed in the pinned source. Its license is in [LICENSE_fixed_math.txt](LICENSE_fixed_math.txt).

The [session clock](../../../library/intgine/clock_sync.tower) takes monotonic timestamps from the host. Its request result identifies a timed-out request, and its status distinguishes stale replies, errors, scheduled starts and unsynchronized starts. The clock checker covers 10,304 transitions and compares its output with the pinned C# clock driven by the same counter readings. Set `INTGINE_CLOCK_SYNC_INPUTS=1` to emit the requests or `INTGINE_CLOCK_SYNC_TRACE=1` to emit the return values and clock state.

The event dispatch checker covers the four delivery modes, repeated dispatch, an event moved to a later frame, and a frame correction that changes the source entity slot while preserving spawn identity. With `INTGINE_EVENT_TRACE=1` it writes the six packed deliveries to stdout. The historical matched managed output has SHA-256 `ebf9e30ace75f6a3e4d224be9d1086bf658beb701997f3c1252449547c62b43b`. That trace covers built-in events. A managed comparison of custom schemas and full simulation delivery remains open.

The generic simulation fixture compares 1,025 original standalone updates on generated input with the Tower world callback, including entity generation reuse and 3,075 ordered events. The health fixture invokes the shipping gameplay health setters, and the clone and timeline fixtures compare the original subtree identities and lane observations. Set `INTGINE_WORLD_TRACE`, `INTGINE_HEALTH_TRACE`, `INTGINE_CLONE_TRACE` or `INTGINE_TIMELINE_TRACE` respectively to emit their binary observations. These checks leave whole-game tick equivalence and performance open.

The gameplay roster checks squad selection, echo identities and scoring modes with `INTGINE_MATCH_ROSTER_TRACE=1`. The navigation bundle checker emits the complete generated version 4 bundles and their selected mesh slices with `INTGINE_NAVIGATION_BUNDLE_TRACE=1`. Packed mesh admission uses `mesh_open` with an `AssetBytesView`: callers keep the input alive while using a successful view. Run `navigation_mesh_check.tower` with `INTGINE_MESH_INPUTS=1` to emit the size-prefixed synthetic payloads and end marker, or with `INTGINE_MESH_TRACE=1` to emit one admission byte per payload.

Native point location, segment traversal, routing-table construction and fixed-capacity paths are checked on generated meshes. The path fixture exercises both the typed query and the packed native result. [Navigation API, wire layout and reproduction commands](../../../library/intgine/navigation.md)

The gameplay projectile module registers an optional switchable component. It preserves authored direction and step through default initialization, computes the fixed-point step, assigns ownership and collision masks, tests team membership, advances the local transform, and requests retirement through the world coordinator. The world now calls the firing and impact systems. Their combined behavior still requires comparison against the original. The projectile checker emits its generated inputs with `INTGINE_PROJECTILE_INPUTS=1` and its observations with `INTGINE_PROJECTILE_TRACE=1`.

The match parameters checker exercises the 336-byte packed gameplay settings record, format-specific targets, clock overflow, seeded sudden-death modifiers and team-score winners. Its 2,705 cases include bytewise changes to every offset and ties between eligible teams. Run `match_parameters_check.tower` with `INTGINE_SETTINGS_INPUTS=1` for generated inputs or `INTGINE_SETTINGS_TRACE=1` for packed observations. The checked-in checksum covers the complete output from the pinned C# assemblies.

Match startup applies roster overrides and validates the match duration and spawn after creating world-owned input and position timelines. A gameplay component can retain typed timeline keys while other streams are added. The session checker compares defaults, repeated initialization, errors and partial updates on 384 matches. Set `INTGINE_SESSION_INPUTS=1` or `INTGINE_SESSION_TRACE=1` to emit its inputs or observations.

The same checker exercises the component registration path and its enabled singleton across 258 input steps. It records all eight player lanes, replaces earlier frames and verifies both successful and rejected reads, including reads while the controller is disabled.

Echo playback maps the current frame into the source round and reads the recorded input for the echo's source player. Before and after the source interval, the getter returns a neutral input. The standalone Release engine uses match width to map the echo ID and the allocated eight-lane timeline to bound the read. The echo checker covers 2,112 requests across all 11 match modes, including skipped frames, clock overflow, invalid indices and disabled controllers. Set `INTGINE_ECHO_INPUTS=1` or `INTGINE_ECHO_TRACE=1` to emit the generated requests or the observed results.

A persistent world can set `sim.retire_entity` to release the ECS node, transform and other components owned by each simulation entity. The callback receives the live generation, once per removed leaf, after child retirement and before slot reuse. Use `simulation_destroy` for immediate removal. The regular simulation tick flushes pending removals after the world update, and `simulation_dispose` retires remaining live roots. The coordinator must drain borrowed views and workers before structural removal and keep the hierarchy stable during the callback. The circle world and projectile world register this callback. They own their ECS nodes through `library/intgine/entity_nodes.tower`. A system borrows the value of `simulation_node` until that generation retires. After slot reuse, an old handle returns null and cannot remove its replacement. Worlds with additional row owners release them in the same callback.

A stationary player faces its aim offset, a pair of signed 16-bit
coordinates on the 1/64 grid. `player_facing` computes that angle with the
same two rounded range reductions as `intgine_atan2` and a narrowed
arctangent series, and calls `intgine_atan2` for any other offset.
`player_facing_check.tower` keeps a copy of the arctangent as first
ported and compares both functions with it over every offset within the
original level limits, both axes and the diagonals out to the edge of the
grid, a coarse lattice and 400,000 pseudo-random pairs. It compares the
narrowed series with the original over the 4,194,304 smallest raw values,
a stride through the rest of its range, both sides of one half and a
million pseudo-random values. A private comparison over all 4,295,098,369
grid pairs and four million off-grid values also matched. The checker
stops if `InputAimUnits` is not 64, because the grid it covers is fixed.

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
bootstrap/linux-x64/tower scaffolding/benchmarks/intgine/crude_port/prefab_scene.tower \
  --cc clang-19 --link build/intgine-standalone/libintgine.a \
  --link "$(clang-19 -print-file-name=libm.so.6)" -o build/intgine-standalone/prefab-scene
build/intgine-standalone/prefab-scene
```

For separately registered, independently copyable components, use
`include_prefab_value` or `include_prefab_switchable` on `world.prefab_schema`.
A finish callback receives the complete subtree map and the clone frame.
Components that own external resources need their own copy and lifetime operations.

Use `intgine_immutable_load_view` to validate an encoded asset, acquire a
lease and read the store's payload in one call. Pass a zero lease ID and
an output `AssetBytesView`. On success the caller may discard the original
buffer. The view borrows the immutable copy until the lease is released.
Loading another copy still checks its schema, root size and payload digest,
even if a matching lease already exists. Failure leaves both outputs intact.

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

To inspect a completed world between input corrections, call
`intgine_reflection_serialize_entity(sim, slot, &json)` after joining the
workers. Keep the world stable during the call. It writes the same JSON
as `intgine_reflection_save_entity` and preserves the clone root, source,
default enabled state and pose history. Start with an empty `ByteBuffer`
or reuse an owned one. Release it with `intgine_reflection_dispose_json`.

Use `intgine_bridge_write_pose(reader, slot, local, transform)` to set a
transform through the same live, recovery or network handle. Set `local`
to true for parent space or false for world space. The call joins any
scheduled tick and returns false for a slot without a transform. A guest
uses its preview table to check the slot in the accepted revision. The
write takes effect before the next tick and leaves pending authority
edits queued. Rebuild both host and guest for this operation.

Call `intgine_runtime_open_commands` or `intgine_recovery_open_commands`
to record tagged ticks from the start. Supply the match start and opcode
module, plus the human mask for recovery. The last two arguments select
a scene or a registration list. Pass null for both to use the default
world. Supplying both is invalid. This form records a zero count of
untagged frames, so a later pose write or save can append its command
without replacing the recorded header. Incremental setup already uses
this format.

For an untagged stream, the first pose write or entity save sets bit 31
of the IGR or IGC marker and inserts an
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
The default command below generates the general recording interface used
by `native_opcode_entry.tower`. Only use `--serial` with
`native_opcode_serial.tower`, as in the complete tick example below.
With `--generic` it runs the generic temporal lowering
(`tower.temporal.opcodes.v2`) instead; see
[the generic temporal host](#the-generic-temporal-host-towertemporalopcodesv2).

Both Linux recording entries import `work_ticket_portable` and
`work_callbacks_portable` alongside the linked worker. The former keeps
batch ticket claims in the guest so the recorder handles the underlying
semaphore calls. The latter selects the dedicated pool for independent
work, just as the ordinary Linux host does. Both decisions must be visible
when instrumenting the guest, before linking the final host.

Inspect both bitcode files with `llvm-nm-19 --undefined-only
"$out/intgine-recovery.bc" "$out/intgine-interval.bc"`. Expect
`work_signal_try` and `work_signal_wait`. An unresolved
`work_signal_ticket` or `work_host_callbacks` prevents instrumentation.

From the repository root, set `kit` to that resource directory and
`out` to the directory containing `intgine-recovery.bc` and
`libintgine.a`. The example uses the LLVM 19 tools.

```sh
src=scaffolding/benchmarks/intgine/crude_port
tc=bootstrap/linux-x64/tower
"$tc" "$src/instrument_recovery.tower" --library --emit object \
  --target x86_64-pc-linux-gnu -o "$out/record.o"
llvm-objcopy-19 --keep-global-symbol=main "$out/record.o" "$out/main.o"
opt-19 -internalize-public-api-list=runtime_format_value,tower_allocate,tower_reallocate,tower_deallocate,tower_trap \
  -passes='internalize,globaldce' "$kit/runtime-host-linux-x64.ll" -o "$out/runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$out/runtime.bc" -o "$out/runtime.o"
clang-19 -Wl,--export-dynamic "$out/main.o" "$out/runtime.o" "$kit/dynamic-linux-x64.a" \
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

To retain several input intervals over one live heap, use
`scaffolding/host/native_opcode_intervals.tower` as the host library
entry in the build above. The [interval API](../../../../docs/temporal-opcode.md#linking-recordings-that-share-a-heap)
returns the byte changes to pass into the next recording. The stock
scene uses one recording and needs only the ordinary entry.

For serial validation of a single-lane guest or a stable worker schedule,
use `scaffolding/host/native_opcode_serial.tower`. It keeps a record for
each dynamic visit to a compiled site and reuses a visit only when its
selected control path and consumed inputs still agree. Link the same
instrumented guest and call `tw_native_record_next` for the first interval,
then `tw_native_heap_image`, `tw_native_accept` or `tw_native_discard`, and
`tw_native_project_heap` for later revisions. Pass the projected edits to
the next interval and apply only the last interval's edits to the live
heap. `scaffolding/benchmarks/intgine/crude_port/match_intervals.tower`
contains the shared ECS input-window coordinator used by the standalone
integration clients. With either interval host, call `tw_native_read_heap`
inside the observation callback to copy a component from the projected
interval into a private buffer. This includes changes still in transit
to the next tick.
Use the same interval and revision for every pointer and payload in the
query. A direct pointer read can see a later tick in the live world.

The serial coordinator uses `tw_native_project_heap_view` to borrow the
accepted recording's edit list. Pass the view directly to the next
`tw_native_heap_image` call. Discarding that proposal permits a retry.
Accepting the next revision can free the previous list. Consume the tail
before changing or closing its session. Callers that need their own
copy can still use `tw_native_project_heap` with a destination buffer.

On Linux this host records the guest's native workers. The coordinator
owns the streams and starts and joins the workers inside the tick. Jobs
must be data-race free. A correction scans the active trace serially in
the recorded synchronization order. It can change the job's data and
control flow. A change to the synchronization sites or their operands
fails the preview. The caller can retry against the accepted revision.
The journal records paired timings of the original 195-frame replay on this
path. The concurrent recovery host and `native_opcode_entry.tower` remain
separate.

Before a transfer the serial host checks which live allocation owns the
entire range. Each session uses 128 bytes to remember candidate table
positions by 4 KiB page. The host checks the current bounds on every
hit and searches the full table on a miss. Reusing an address therefore
uses the new allocation's size and generation.

The serial host uses the preceding interval's counts to reserve empty
storage for touched memory lines and byte writers. It builds a new index
for each interval. The initial index reservation is capped at 16 KiB and
can grow as needed. After the workers return, a shorter interval can
release excess storage. The host leaves some room for a preview to touch
new lines. Use the reported history size after each revision to measure
retained capacity, which can change even if a preview is discarded.

An interval that reads exactly two input records, writes no stream output
and holds no fresh allocation also keeps the slice of visits that consume
those inputs (`Serial.plan`). A later `tw_native_heap_image` on the
adjacent accepted revision that changes only loaned bytes first evaluates
that slice, taking the operands of both arms of every select, and
publishes only the bytes the slice changes. A changed branch, address,
effect, synchronization operand, projection or consumed initial byte, an
interval of another length, edits that are not the predecessor's
projection, or edits that name a byte the interval knows by another value
return to ordinary validation. The preview does not read the host's memory.
The host passes the predecessor's projection of each revision, in order, and
leaves the loaned bytes as that projection left them. A refused or discarded
preview leaves the accepted revision as it was. `tw_native_metrics` reports the
length of the slice as `inspected` and the visits it evaluated as
`executed`. `scaffolding/tests/native_opcodes/serial_preview.tower` drives
the fast changes, each refusal and two-interval chains at six offsets,
including revisions that change nothing, a predecessor revision accepted
late and edit lists that must not be previewed, against an independent
model and a fresh execution of the guest on both targets.

For a gameplay match, load the scene and initialize the reflection catalog
with `intgine_reflection_component_count`. Set the simulation, input stream
and player lanes on a zero-initialized `MatchIntervals`. Call
`prepare_match_intervals` once before collecting the heap regions. It
reserves event and presentation buffers, component indexes and unused
entity descriptors. A new projectile also acquires a creation pose. The
window holds one reference to each destination table so that an edit can
remove its last row without releasing the table. Preparation leaves the
live entities, IDs, enabled rows and events unchanged. Keep the heap and
simulation alive until the worker has joined and `close_match_intervals`
has released the recordings and table references.

The interval setup clears the unused tail of the already reserved node
index. Its length then describes the addressable slots, including null
entries. The identity query counts actual bindings. Spawning a projectile
changes its own slot without changing the bounds used by other players.
This setup adds no slots to a world that grows its index on demand.

Motion, bot inputs and swept collision queries hold caller-owned ECS pins
until their workers join. This keeps query bookkeeping out of the shared
allocation pool. With two zero movement axes a player keeps the same
position without reading the speed or cooldown. Aim and facing still
update, and combat still checks the cooldown when deciding whether to fire.

Submit confirmed packets with `intgine_input_submit` or authoritative
packets with `intgine_input_authoritative` before calling
`advance_match_intervals`. The coordinator applies both kinds of change
before the input ring retires a frame. If an advance fails, close the
window and the match. Some changes may already be visible.

To run the same advance on a worker, import `match_interval_worker`.
Pass a zero-initialized `MatchIntervalWorker` and the window to
`schedule_match_interval`. Until `complete_match_interval` returns, leave
the job, window, simulation, input stream, callback and buffers at fixed
addresses and exclusively available to that job. The observation callback
runs on the job's thread. Check completion even when scheduling succeeds.
`close_match_interval_worker` joins a pending job before releasing the
pool. Platforms without a background worker execute the job inline.

After joining, `gameplay.world_membership` can read component owners
and their exposed fields without changing the recorded heap. Open a
separate `MembershipWorkers` pool with `open_membership_workers`, and use
`gameplay_membership_size` to size the flat array of `CrudeEntityHandle`
values. Give `gameplay_membership` a `ComponentRange` per registered kind
and a separate buffer for the handles. Keep both buffers disjoint from the
world and keep the world unchanged from sizing through completion. Each
range starts at `first`, contains `count` owners in ECS order and has
`enabled` active rows at the front. Use the results only on success.
For field values, use `gameplay_component_sizes` to get the number of
owners and the number of `i64` values. Pass buffers for both, together
with the ranges, to `gameplay_component_values`. A job reads one kind
in dense order, including disabled rows. Within a range, row `r` starts
at `first_value + r * members` in the value buffer. Members follow the
reflection catalog order. Signed references retain their sign, fixed-point
values keep their raw bits and booleans use zero or one. Keep all three
output buffers separate. The call joins all jobs before returning.
Call `close_membership_workers` when done.

### Checking the input window on Linux x64

The small `match_interval_scene` fixture links an instrumented two-lane
accumulator, the serial host and the standalone archive. It covers direct
confirmation, superseding authority at ring wrap, repeated correction,
worker ownership and a failed observation. When a caller passes
`correct_match_intervals` as the repair sink, a successful publication
consumes the pending changes in its range. The next tick can advance
without repairing them a second time. An earlier deferred edit stays
pending until a repair covers it. The fixture also clones nine projectiles
from a scene with two prefabs of the same layout and checks the table,
pending poses and creation index for relocation. From the repository root, set
`out` to the absolute directory containing `libintgine.a`. Use a compiler
built from the same checkout so its instrumentation and host agree.

```sh
src=scaffolding/benchmarks/intgine/crude_port
TOWER_BUILD_JOBS=4 bash playground/scripts/build_linux_x64.sh "$out/compiler"
tc="$out/compiler/tower"
"$tc" scaffolding/tests/native_opcodes/configured/project.tower \
  --target x86_64-pc-linux-gnu --cc clang-19 -o "$out/guest-builder"
guest="$PWD/$src/match_interval_guest.tower"
(cd "$out" && PATH="/usr/lib/llvm-19/bin:$PATH" TOWERC="$tc" TOWER_FIXTURE="$guest" ./guest-builder)
opt-19 -passes=verify -disable-output "$out/retained.cells.ll"
llvm-objcopy-19 --wildcard '--keep-global-symbol=tower_native_*' "$out/retained.o" "$out/guest.o"
"$tc" scaffolding/host/native_opcode_serial.tower --library --emit object \
  --target x86_64-pc-linux-gnu --cc clang-19 -o "$out/serial.o"
llvm-objcopy-19 --wildcard '--keep-global-symbol=tw_native_*' \
  '--keep-global-symbol=tower_native_*' "$out/serial.o" "$out/interval-host.o"
"$tc" "$src/match_interval_scene.tower" --target x86_64-pc-linux-gnu \
  --cc clang-19 --link "$out/guest.o" --link "$out/interval-host.o" \
  --link "$out/libintgine.a" --link /lib/x86_64-linux-gnu/libm.so.6 \
  -o "$out/interval-scene"
"$out/interval-scene"
```

### Recording a complete gameplay tick on Linux x64

The optional `intgine-interval.bc` entry reads a borrowed simulation
pointer followed by all eight input slots. Use `first_lane = 0` and
`lanes = CrudeMaxPlayers` in the window. The guest calls
`intgine_world_tick` once. The coordinator can inspect that tick by
calling `tw_native_read_heap` on its projected revision. The guest
leaves the streams free for custom observations. A guest with a smaller
input record can call `read_match_interval(first, count)` with the same
range as its window.

`match_interval_game.tower` builds two teams, each with a human and a
bot, on the stock level. After four predicted frames it changes both
humans' inputs for frame one. The callback checks the revised inputs
on that frame and the frame number on every visit. A separate ordinary
world checks movement and event counts through the fifth tick and
again after the recorded world resumes live play.

To run the example, use the Linux x64 build above with
`INTGINE_EMIT_BITCODE=1`. Set `out` to its absolute output directory,
`src` to the standalone source directory, `tc` to the matching compiler
and `kit` to its `share/tower` directory. Build `instrument-recovery` as
shown above. Run the following steps from the repository root.

`--serial` selects the recording calls for the serial validation host.
It still supports worker threads. Once the compiler has built the table of
instruction widths, producers and repair callbacks, scalar and load steps
pass just the lane, site and observed value. The host checks the opcode
at that site and records each step under the same worker gate.

Consecutive ordinary phi transfers on one lane can share a call when
the guest does not consume the return values. The host checks the first
site and length, checks each opcode and records each transfer separately.
All transfers read their sources on the incoming edge. A loop can thus
exchange two values even when the first transfer rebinds a source of the
second. When splitting a large recorder, a selector left without users
needs no storage between parts. Other steps keep six arguments, including
the callback and first producer needed at thread boundaries.
The compiler encodes constant producer sites directly. When a phi chooses
between constant sites and only the operand hook uses the result, the
compiler encodes each incoming site. The executed branch still chooses
the producer. Shared and dynamic selectors keep the operand hook.
Link the matching host for `tower_native_serial_scalar_v1`,
`tower_native_serial_load_v1`, `tower_native_serial_phis_v1` and
`tower_native_serial_step_v1`.
Omit the flag to use the general interface with that host.

With `--serial`, a single-use address immediately before a load can
share its dynamic visit. The compiler leaves a byte offset at the old
address site and makes the load depend on the base pointer. Only a
positive constant byte offset that fits in 32 bits qualifies. A shared
address or variable index still has its own visit. The host checks the
observed word against the tracked bytes at the effective address and
retains the current writers. Build the host and the guest together.

Use `llc-19 -O1` for repeated x64 gameplay runs. For a shorter local
build, use `-O0` on the same bitcode. With `--serial` the compiler keeps
the replay switch on the direct lowering path when its block count
exceeds the recorder's per-function budget. This avoids spending most
of the `-O1` build on one large dispatcher. In the 195-frame comparison,
the smaller guest improved median correction and whole-window times.
The four-worker run took slightly more total CPU time.

To check the size boundary separately, reuse `runtime.o` and `kit` from
the instrumentation tool build.

```sh
"$tc" scaffolding/tests/native_opcodes/serial_codegen.tower --library --emit object \
  --target x86_64-pc-linux-gnu -o "$out/limits.o"
llvm-objcopy-19 --keep-global-symbol=main "$out/limits.o" "$out/check-main.o"
clang-19 -Wl,--export-dynamic "$out/check-main.o" "$out/runtime.o" "$kit/dynamic-linux-x64.a" \
  -lLLVM-19 -ldl -lm -lpthread -o "$out/check-serial-codegen"
"$out/check-serial-codegen"
```

Build and run the complete tick with the serial validation host.

```sh
"$out/instrument-recovery" "$out/intgine-interval.bc" "$out/tick.bc" --serial
opt-19 -passes=verify -disable-output "$out/tick.bc"
llc-19 -O1 -relocation-model=pic -filetype=asm -asm-verbose=false "$out/tick.bc" -o "$out/tick.s"
/usr/bin/as --64 -o "$out/tick-all.o" "$out/tick.s"
llvm-objcopy-19 --localize-symbol=work_thread_entry "$out/tick-all.o" "$out/tick.o"
ld.lld-19 -shared -soname interval-tick.so "$out/tick.o" -o "$out/interval-tick.so"
"$tc" scaffolding/host/native_opcode_serial.tower --library --emit object \
  --target x86_64-pc-linux-gnu --cc clang-19 -o "$out/serial.o"
llvm-objcopy-19 --wildcard '--keep-global-symbol=tw_native_*' \
  '--keep-global-symbol=tower_native_*' "$out/serial.o" "$out/interval-host.o"
"$tc" "$src/match_interval_game.tower" --target x86_64-pc-linux-gnu \
  --cc clang-19 --emit object -o "$out/game.o"
exports=main,platform_read,platform_write,tower_allocate,tower_print,tower_trap
exports=$exports,tower_reallocate,tower_deallocate,runtime_format_value
opt-19 "-internalize-public-api-list=$exports" -passes='internalize,globaldce' \
  "$kit/runtime-host-linux-x64.ll" -o "$out/game-runtime.bc"
llc-19 -filetype=obj -relocation-model=pic "$out/game-runtime.bc" -o "$out/game-runtime.o"
clang-19 -fuse-ld=lld-19 -Wl,-E \
  -Wl,--wrap=tower_allocate,--wrap=tower_reallocate,--wrap=tower_deallocate \
  "$out/game.o" "$out/interval-host.o" "$out/game-runtime.o" "$out/libintgine.a" \
  -Wl,-rpath,'$ORIGIN' "$out/interval-tick.so" -lm -lpthread -ldl -o "$out/interval-game"
(ulimit -s 131072 && exec "$out/interval-game")
```

The allocation wrappers in `match_interval_loans` are for an isolated
loader. They collect all live Tower allocations made during setup into
the caller's fixed region buffer. Open the input stream before collection.
Call `begin_match_loans` before allocating the world and its assets. Keep
unrelated allocators and jobs out of the process during collection.
Call `release_interval_workers` after setup, then `prepare_match_intervals`
and `finish_match_loans`. The recorded tick starts and joins its own
workers. No thread handle survives the tick. Callers that already own a
complete list of regions can provide it directly without the wrappers.

For a recorded tick, the caller handles the last movement range and the
last bot job. The two stages share the same pool and join separately.
With more than two lanes available, size the pool from the larger of the
enabled bot count and the number of pairs of enabled players, rounding
up. Keep at least two lanes when threading was requested, so players
activated during the tick can run alongside the caller. Each stage reads
the current roster again before dividing the work. On Linux a two-lane
tick needs only one background thread. An inline slot still runs on the
caller alone. Sweep ordering keeps its original budget.

Join the scheduled job and close the interval window before calling
`resume_match_workers` to restore the requested lanes for live play. Keep the borrowed
world alive until the last job and recording have closed. The example
requires at least two available CPUs and the Linux worker transport.

### Calling the retained match from a native client

`retained_match.tower` exposes the retained C API on Linux x64. See the
declarations and executable example in `retained_client.tower`. Use one
owner per loaded library and serialize calls. The 64-bit handle is a
generation scoped to that library's lifetime. The library rejects
overlapping calls and stale handles. All buffer sizes are bytes. No
borrowed buffer or thread handle passes back to the client.

* `intgine_retained_open_v1` takes the exact IGR3 setup block from
  `intgine_input_open_registered`, its length, a worker count from 1
  through the available pool capacity and a nonnegative delay shorter
  than the history window (0 through 194 by default).
  Use the current simulation version. Setup ends after the registration
  payload, before any tick. A zero result means open failed. The caller
  can release the input bytes when the call returns.
* `intgine_retained_input_v1` takes the handle, kind, frame, human lane
  mask, data and length. Frames range from the oldest editable tick
  through the next tick. Kind 0 confirms selected slots in a 56-byte
  block of eight lanes. Kind 1 copies one 7-byte local sample for the
  next tick. Kind 2 supplies one 7-byte authoritative sample. Both
  single-lane calls use a one-bit mask. Results follow `FrameInputWrite`
  (0 unchanged, 1 changed, 2 conflict, 3 invalid). A late confirmation
  can publish immediately. Authority updates the input bytes first
  and batches propagation and repair for the next tick.
* `intgine_retained_tick_v1` takes the handle and a 0 for direct execution
  or 1 to schedule the tick and wait for completion. It returns 1 on
  success. A result of -1 means the window is full. Submit the missing
  authority for the oldest tick and retry. A zero indicates failure.
  A failed recording or repair can leave a partially published world.
  Only close is then accepted.
* `intgine_retained_read_v1` takes the handle, kind, index, destination
  and capacity. It returns the full byte count or -1 without writing.
  Read the accepted state after a confirmation or completed tick. An
  event index addresses the current ordered ring. Reread the ring after
  a repair. Delivery callbacks and rejection notifications are separate
  from this interface.
* `intgine_retained_close_v1` joins the worker, disposes the recordings
  and releases the world. It returns 1 once for a live handle, else 0.

| Read kind | Index | Little-endian output |
| --- | --- | --- |
| 0 | 0 | Five 32-bit words for oldest editable tick, next tick, authority through, event count and cumulative repaired interval visits |
| 1 | 0 | 76-byte global bridge record |
| 2 | Entity slot | 55-byte entity and 79-byte pose with the same generation |
| 3 | First requested tick | 56 bytes per tick through the last completed tick |
| 4 | Event index | 76-byte `EventWire` |

The Temporal host owns at most 195 editable recordings. It compacts the input
wire every full rotation after the first. Recording memory depends on
the executed work. This build budgets 16,384 live regions during setup.
The open call fails if the region list does not fit. Projected byte edits
use the recorder's own storage and have no separate transfer limit.
The ECS reserves pooled component pointer indexes along with destination
tables for projectile clones. New surviving allocations outside the
registered regions can still cause an edit to fail. Close a failed
window before releasing the world.

Reuse the instrumented `tick.o`, `interval-host.o`, `libintgine.a` and
`game-runtime.o` built above. The library has its own worker entry and
uses the platform's thread creation and join functions. Link the Linux
transport separately so its dynamic entry lookup stays local. Keep
`main` out of the shared runtime. The export list isolates the recording
allocator and worker symbols from other libraries in the process.

```sh
"$tc" "$src/retained_match.tower" --target x86_64-pc-linux-gnu --cc clang-19 \
  --emit object -o "$out/retained.o"
"$tc" scaffolding/host/work_linux.tower --library --emit object \
  --target x86_64-pc-linux-gnu --cc clang-19 -o "$out/linux.o"
llvm-objcopy-19 --localize-symbol=work_thread_open "$out/linux.o" "$out/threads.o"
exports=platform_read,platform_write,tower_allocate,tower_print,tower_trap
exports=$exports,tower_reallocate,tower_deallocate,runtime_format_value
opt-19 "-internalize-public-api-list=$exports" -passes='internalize,globaldce' \
  "$kit/runtime-host-linux-x64.ll" -o "$out/retained-runtime.bc"
llc-19 -filetype=obj -relocation-model=pic "$out/retained-runtime.bc" -o "$out/retained-runtime.o"
printf '{ global: intgine_retained_*; local: *; };\n' > "$out/exports.map"
clang-19 -shared -fuse-ld=lld-19 -Wl,-z,defs,-Bsymbolic,--gc-sections \
  -Wl,--version-script="$out/exports.map",-soname,libtower_intgine_intervals.so \
  -Wl,--wrap=tower_allocate,--wrap=tower_reallocate,--wrap=tower_deallocate \
  "$out/retained.o" "$out/threads.o" "$out/interval-host.o" "$out/retained-runtime.o" \
  "$out/libintgine.a" "$out/tick.o" -lm -lpthread -ldl -o "$out/libtower_intgine_intervals.so"
"$tc" "$src/retained_client.tower" --target x86_64-pc-linux-gnu --cc clang-19 \
  --emit object -o "$out/retained-check.o"
clang-19 -fuse-ld=lld-19 "$out/retained-check.o" "$out/game-runtime.o" "$out/libintgine.a" \
  -L"$out" -ltower_intgine_intervals -Wl,-rpath,'$ORIGIN' -lm -lpthread -ldl -o "$out/retained-check"
"$out/retained-check"
```

At compiled depths of 64 and above, this client also tests two consecutive
corrections at the oldest retained tick. It caps that test at 195 ticks.
The first correction sends the player right past a circle. The next keeps
one step right and reverses the remaining prediction past another circle.
Horizontal input alone must produce opposite lateral deflections. Two
on-time matches supply the expected player records at both endpoints and
on the next live tick. The same check runs in the copy client below.

### Choosing the rewind implementation

The native retained match has two builds. The default build uses Temporal.
It repairs instrumented operations and ordered effects and never restores
a world copy. For conventional rollback, compile `retained_match.tower`
with `--define IntgineCopyRewind=true`. It uses the same gameplay, ECS,
input submission, scheduling and observation API. Only the conventional
build owns full, pre-tick copies. A correction restores the oldest affected
copy, runs the ordinary world tick through the corrected suffix and replaces
every copy it crosses. Both builds batch authority before the next tick.

Use the current compiler with `--define` support. Reuse the uninstrumented
`libintgine.a`, `threads.o`, `retained-runtime.o` and export list above.
The copy build needs neither `tick.o` nor `interval-host.o`. For example,
build a library with a 64-tick default and run a client against it.

```sh
"$tc" "$src/retained_match.tower" --define IntgineCopyRewind=true \
  --define IntgineRewindCopies=64 --target x86_64-pc-linux-gnu --cc clang-19 \
  --emit object -o "$out/copies.o"
clang-19 -shared -fuse-ld=lld-19 -Wl,-z,defs,-Bsymbolic,--gc-sections \
  -Wl,--version-script="$out/exports.map",-soname,libtower_intgine_copies.so \
  -Wl,--wrap=tower_allocate,--wrap=tower_reallocate,--wrap=tower_deallocate \
  "$out/copies.o" "$out/threads.o" "$out/retained-runtime.o" \
  "$out/libintgine.a" -lm -lpthread -ldl -o "$out/libtower_intgine_copies.so"
"$tc" "$src/retained_client.tower" --define CheckCopies=true --define CheckDepth=64 \
  --target x86_64-pc-linux-gnu --cc clang-19 --emit object -o "$out/copies-check.o"
clang-19 -fuse-ld=lld-19 "$out/copies-check.o" "$out/game-runtime.o" "$out/libintgine.a" \
  -L"$out" -ltower_intgine_copies -Wl,-rpath,'$ORIGIN' -lm -lpthread -ldl -o "$out/copies-check"
"$out/copies-check"
```

`intgine_retained_open_v1` uses the compiled default of 195 copies unless
overridden. `intgine_retained_open_v2` adds a final positive `i32` count
per match. The input delay must be smaller than that count. The copy
build sizes the input ring to match and can go above 195. The Temporal
build accepts only its original 195-frame window. The count is a maximum.
Both builds retire acknowledged inputs and return -1 on advance if the
oldest frame still needs authority when full. A registration must fit
the selected history in memory. Storage grows as slots are used and
retains their high-water capacities for reuse until close.

For other simulations, import `intgine.rewind` from the library and
start a zeroed `IntgineRewind` with `intgine_rewind_open_default` or
`intgine_rewind_open(&history, copies)`. Allocate every mutable block,
including the root, with `intgine_rewind_allocate`. Resize and retire
them through the matching `intgine_rewind_resize` and `intgine_rewind_free`.
Save before each tick from zero. Restore only within `[first,end)` and
save again before rerunning each tick with the corrected input. The
generic ring evicts its oldest copy when full. Use `intgine_rewind_retire`
for early release and `intgine_rewind_close` for final disposal.

Each saved tick owns a full copy. During replay the native match checks
large blocks against bytes left in the discarded slot. It skips a write
only when the entire destination span already matches. It always rebuilds
the list of live pointers and pins them again. Ordinary forward saves and
ring turnover do no comparisons. The Temporal build uses its existing
recordings.

Generic histories copy unconditionally by default. To enable this check,
set `history.compare = libc.memcmp` just after opening the history, before
the first allocation, and leave it fixed. The callback must return zero
only for identical bytes and must leave both buffers untouched. With a
comparator, allocations and newly grown tails start zeroed. Keep every
byte defined, including spare capacity and padding copied from elsewhere.
Leave the callback null for heaps that cannot guarantee this.

These are same-process images. Each image pins its allocations so internal
pointers, entity generations and parent links remain valid across growth
and deletion. Only capture a quiescent world. Join workers first and keep
OS resources, inputs, shared assets and external effect delivery outside
the copied heap. Use the same allocator for each block's entire lifetime.
The isolated retained match enforces these boundaries during registration,
play and teardown. The generic test is [rewind_check.tower](rewind_check.tower).

### The generic temporal host (`tower.temporal.opcodes.v2`)

The generic lowering records every function of the linked module,
including the archive's worker bodies, and its hosts implement the same
`tw_native_*` calls. To use it in the recorded example above, pass
`--generic` to `instrument-recovery`, compile
`scaffolding/host/native_generic_entry.tower` in place of
`native_opcode_entry.tower`, and keep `tower_generic_*` in place of
`tower_native_*` when extracting the host runtime. For several input
intervals over one live heap, use
`scaffolding/host/native_generic_intervals.tower` as the host library
entry. Call `tw_native_read_heap` inside the observation callback to
copy a component from the projected interval into a private buffer.

The generic host records the guest's workers as cooperative fibers in a
deterministic schedule. The coordinator owns the streams, and the tick
starts and joins its workers inside the interval. Jobs must be data-race
free. A correction can change a job's data, its control flow and the
schedule itself; the repair starts at the first changed decision. See
[a changed thread schedule](../../../../docs/temporal-opcode.md#a-changed-thread-schedule).
The fibers take turns on the recording thread, so a recorded tick does
not use extra cores. This path has no performance qualification.

The input-window check with the generic interval host:

```sh
src=scaffolding/benchmarks/intgine/crude_port
TOWER_BUILD_JOBS=4 bash playground/scripts/build_linux_x64.sh "$out/compiler"
tc="$out/compiler/tower"
printf 'tower.temporal.opcodes.v2\n' > "$out/profile"
flags=(--target x86_64-pc-linux-gnu --emit object --foundation scaffolding/foundation.tower)
"$tc" "$src/match_interval_guest.tower" "${flags[@]}" --numeric-semantics deterministic \
  --execution-profile "$out/profile" -o "$out/guest-all.o"
llvm-objcopy-19 --wildcard '--keep-global-symbol=tower_generic_*' '--keep-global-symbol=tower_native_*' \
  "$out/guest-all.o" "$out/guest.o"
"$tc" scaffolding/host/native_generic_intervals.tower --library "${flags[@]}" -o "$out/host-all.o"
llvm-objcopy-19 --wildcard '--keep-global-symbol=tw_native_*' '--keep-global-symbol=tower_generic_*' \
  "$out/host-all.o" "$out/interval-host.o"
"$tc" "$src/match_interval_scene.tower" --target x86_64-pc-linux-gnu \
  --cc clang-19 --link "$out/guest.o" --link "$out/interval-host.o" \
  --link "$out/libintgine.a" --link /lib/x86_64-linux-gnu/libm.so.6 \
  -o "$out/interval-scene"
"$out/interval-scene"
```

A complete gameplay tick with the generic interval host, from the same
starting point as the serial example above:

```sh
"$out/instrument-recovery" "$out/intgine-interval.bc" "$out/tick.bc" --generic
opt-19 -passes=verify -disable-output "$out/tick.bc"
llc-19 -O0 -relocation-model=pic -filetype=asm -asm-verbose=false "$out/tick.bc" -o "$out/tick.s"
/usr/bin/as --64 -o "$out/tick-all.o" "$out/tick.s"
llvm-objcopy-19 --localize-symbol=work_thread_entry "$out/tick-all.o" "$out/tick.o"
ld.lld-19 -shared -soname interval-tick.so "$out/tick.o" -o "$out/interval-tick.so"
"$tc" scaffolding/host/native_generic_intervals.tower --library --emit object \
  --target x86_64-pc-linux-gnu --cc clang-19 -o "$out/intervals.o"
llvm-objcopy-19 --wildcard '--keep-global-symbol=tw_native_*' \
  '--keep-global-symbol=tower_generic_*' "$out/intervals.o" "$out/interval-host.o"
"$tc" "$src/match_interval_game.tower" --target x86_64-pc-linux-gnu \
  --cc clang-19 --emit object -o "$out/game.o"
exports=main,platform_read,platform_write,tower_allocate,tower_print,tower_trap
exports=$exports,tower_reallocate,tower_deallocate,runtime_format_value
opt-19 "-internalize-public-api-list=$exports" -passes='internalize,globaldce' \
  "$kit/runtime-host-linux-x64.ll" -o "$out/game-runtime.bc"
llc-19 -filetype=obj -relocation-model=pic "$out/game-runtime.bc" -o "$out/game-runtime.o"
clang-19 -fuse-ld=lld-19 -Wl,-E \
  -Wl,--wrap=tower_allocate,--wrap=tower_reallocate,--wrap=tower_deallocate \
  "$out/game.o" "$out/interval-host.o" "$out/game-runtime.o" "$out/libintgine.a" \
  -Wl,-rpath,'$ORIGIN' "$out/interval-tick.so" -lm -lpthread -ldl -o "$out/interval-game"
(ulimit -s 131072 && exec "$out/interval-game")
```

The allocation wrappers in `match_interval_loans` are for an isolated
loader. They collect all live Tower allocations made during setup into
the caller's fixed region buffer. Open the input stream before collection.
Call `begin_match_loans` before allocating the world and its assets. Keep
unrelated allocators and jobs out of the process during collection.
Call `release_interval_workers` after setup, then `prepare_match_intervals`
and `finish_match_loans`. The recorded tick starts and joins its own
workers. No thread handle survives the tick. Callers that already own a
complete list of regions can provide it directly without the wrappers.

Join the scheduled job and close the interval window before calling
`resume_match_workers` to return to ordinary ticks. Keep the borrowed
world alive until the last job and recording have closed. The example
requires at least two available CPUs and the Linux worker transport.

### Linking worker symbols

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

The first tick on that historical build returned
`Changed native branch requires a new path`. The current recorder passes
the stock scene and the authored input corrections in the parity audit
below. Longer archived matches still need comparison.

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

Import `roster_api` and `roster_types` for the standalone player-profile JSON and relay command-line formats. A profile holds the same `BotSettings` used by a match-start slot, followed by one nullable pointer to an owned UTF-8 byte buffer. The pointer belongs to the Tower process. Pass the JSON or relay representation between runtimes. Use `intgine_roster_player_copy` for an independent copy. `intgine_roster_parse` takes either the squads format or the player-profiles format. Duplicate keys update their original slot. Names are URI-escaped in both the JSON and command-line forms. Start owners and output buffers at `default` and call the corresponding clear or dispose function when finished.

### Standalone host operations

On Linux x64, `intgine-replay --level-catalog` prints the level
catalog from `TT_REPLAY_SCENE_DIR` or the `SceneManifests` directory
next to the executable. The command reads its arguments and executable
path through procfs. A caller using the cache should treat a failed
refresh as an error even though the previous allocation stays live.

For a matchmaker, import `squad_roster` and `squad_queue`. A successful
`squad_open` transfers the human roster to the queue. Keep its address
stable until all operations have completed. Hold on to the generation
returned by a successful start while reserving the relay. A cancellation
invalidates that generation. Call `squad_close` after the last user exits.

For an assigned match, import `relay_session`, `relay_history` and
`relay_wire`. A successful `relay_session_open` takes ownership of
the profiles. Serialize calls for this session. Use endpoint zero for
the connection handshake and a distinct nonzero handle per datagram
endpoint. Call `relay_begin` when the human connections are ready.
Pass client acknowledgements to `relay_receive`. For input bundles and
heartbeats, call `relay_input_reply` once and send its five-byte reply
back to the sender if the returned length is nonzero. A reply can report
frame -1 before the first input commits. A bundle with a different record
width receives the current frame without changing the input history.
Call `relay_deadline` with the current server frame on every tick.
Resend outstanding inputs with `relay_packet` to each human recipient,
including the sender, then send any nonempty `relay_deadline_ack` to each
registered human endpoint. This lets a silent client learn which inputs
the deadline has supplied.

Call `relay_disconnect` for the current connection when it closes.
Pass `true` only for an explicit departure. Send the `relay_player_dropped`
document to the other clients in that case. A departed player keeps
their slot for deadline fills and cannot open a new connection in this
match. A transport failure permits a new handshake.
On reconnect, `relay_rejoin` returns the last
shared committed frame. Pass the same result to `relay_message` with
`RelayMessage.Rejoin` and to `relay_rejoin_inputs`. Use separate
zero-initialized byte buffers. Once both calls succeed, send the two
JSON documents in that order with a newline after each. The second
contains the human input streams through the shared frame, or an empty
players object when the shared frame is -1. Dispose both buffers with
`bytes_dispose`. Free session storage with `relay_session_close`.

A Linux loopback test sent two human streams through frame 719. The
test discarded 266 client and 1,534 server datagrams after delivery,
checked 113,379 duplicate records and rejoined on a new port through
frame 234. Both clients recovered all 720 frames. After an explicit
departure, simulated deadline ticks filled the missing inputs through
frame 725. Replaying the same requests and ticks against the standalone
managed relay produced identical replies and reconnect records across
1,237,814 bytes. Separate checks covered one and seven bots.

The optional `relay_build` module chooses a build slot. Supply the
active slot index, or -1 for a missing manifest or legacy root.
The host owns locks, timers, directory access and atomic publication.
Its scan callback sends one relative UTF-8 path and file body at a time
to `relay_build_add`. Slot -1 designates the incoming build. A missing
directory has zero files. A failed scan returns an error. A candidate
is published only after its contents match a second scan of the source.
Serialize updates per install root. Supply monotonic milliseconds to
`relay_build_watch`, `relay_build_changed` and `relay_build_due`.
Stop the schedule and drain host callbacks before releasing storage.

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

The queue accepts requests before the worker checks the lane. A conflicting
authoritative value for a previously confirmed frame leaves the original
value in place. The worker processes later requests in the same batch,
including future inputs that travel with the runtime on handoff.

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

`intgine_recovery_open_world` takes an exclusive borrow of a started, frame-zero network world for forward catch-up on complete human authority. `intgine_recovery_open_guest` takes the native opcode module for the matching level. The stock entry accepts the tagged recovery header followed by eight player lanes and their authority mask per frame. Correcting either an input value or its authority edits the accepted stdin of the same guest. `intgine_recovery_writes` visits its accepted effects after the worker finishes. `recovery_native_opcodes` binds to Tower's native recorder, splice, accept and effect APIs. The instrumented stock world links with the Linux recording host. The
tests below cover tick-by-tick edits, recovery and transfer back to live play.

## Engine parity audit

The reference revision is pinned above. The archived live-match comparison ran two 2,400-tick games with C# coordinating the match and consuming collision results from Tower. A private per-frame comparison now runs the C# and Tower worlds independently. The recovery stream reserves its initial event ring, event delivery buffer, input timeline and ECS collision scratch space at setup. A native allocation trace of the stock one- and two-tick inputs confirmed that the first two ticks used the reserved storage. Later frames can grow these buffers as needed. With generated movement and firing inputs, every captured byte matched for the first 1,200 frames of each of the seven eligible levels at one, two and four Tower workers. Captures include match state, entity identity and hierarchy, poses, health, weapons, ammunition, pickups, ordered events and contacts. The eighth level declares an empty match-format mask. Its two authored entities load through `intgine_replay_open_authored_level`, which opens the level section in an unstarted world. The caller closes the world with `intgine_world_close`. The standalone capacity fixture also matched the enabled and total counts of all 17 ECS component types on each of its six playable maps. The standalone spring DLL and its Unity-style import tests exercise their own ABI.

| Area | Verified on the standalone port | Remaining comparison |
| --- | --- | --- |
| Simulation | Across 32 configurations from the original bot fixtures, C# and Tower matched the observed state on all 1,020,319 forward frames at one, two and four Tower workers. Ten 3v3 late-input configurations matched at each of three delays. The original late-human setup also matched through five rounds at each delay. | Extend full-length delayed play to more game modes. |
| Entities | All 17 gameplay component registrations match the managed names and order. Enabled and total population peaks matched in the six sustained-fire scenarios. The delayed input checks cover every dense owner and generation, 279 exposed members and the packed component records described below. | Compare five-round threaded games in other modes. |
| Physics and navigation | Ordered contacts matched in forward play and on the delayed wall map. All 470 movement segments and 92 wall contacts matched the 1,200-tick map audit at one, two and four workers. Baking the 19 eligible shipped level and mode combinations produced the same 20,011,158 bytes as the managed fixture. The five-round comparison at a 120-frame delay matched all 25,561 visits at both two and four workers. | Compare the same delay in additional multi-round modes. |
| Prediction | All 13 recorded comparisons matched, including seven input cases, both projectile ID reuse cases, event replacement, the late shot, the thin-wall rewind and 234 ticks of direction changes. The stock recorded scene also passed. The single-lane guest matched 222,366 visits across the 48 delayed cases below. | Compare the retained histories on other supported hosts. |
| Profiles | The public roster and replay functions matched 12 player profile cases and five saved replay cases, including older records with no profile. Both reconnect messages matched for three mid-match rosters, including legacy profiles. | Repeat the loss and reconnect checks across independent machines. |
| Performance | On Linux x64 at `88f9b3d61` the paired medians favored Tower for bot input, fixed-array access, swept points, all three hill workloads, all 77 navigation metrics and the 195-frame correction. C# finished the complete windows faster. | Reduce the cost of constructing prediction history and compare full validation across more workloads. |

On an i7-12700KF, each replay process ran nine fresh 195-frame windows.
The table gives medians across four alternating pairs per mode.
Both programs used the same CPU with
one Tower worker and .NET 8 tiered compilation disabled. Elapsed
time includes startup, history construction, correction and teardown.
The correction column measures just the submission of three late inputs
in one batch or separately. For each process it uses the median of
windows four through eight.

| Replay at `88f9b3d61` | Nine windows, s | Peak KiB | Correction, ms |
| --- | ---: | ---: | ---: |
| C# batch | 1.680 | 945,182 | 12.359 |
| Tower batch | 3.440 | 548,256 | 5.803 |
| C# separate | 1.905 | 945,658 | 36.933 |
| Tower separate | 3.495 | 544,936 | 12.617 |

The managed navigation test failed its zero-allocation check in seven
of 42 attempts with default garbage collection. Both sides of each
affected pair were excluded. Three to six pairs remained per level.
A separate three-round run with blocking
collection passed on all seven levels. The project journal records
the ordinary validation measurements separately.

The playback comparison also covered a 2,235-frame bot match and two
3,000-frame matches with recorded human inputs, one with bots and one
without. Each frame matched the managed reference at one, two and four
workers. The checks included the ordered transform, player, bot, health
and projectile rows, public bridge state, contacts and input authority.
The comparison encoded fields in managed order to account for the
different native layouts. It supplied archived inputs before each tick.

Three saved-directory checks also ran for 3,000 frames each at one,
two and four Tower workers. They reused the recorded human inputs with
and without bots and added a legacy variant with empty profiles. Players
appeared out of slot order. Profile names included Unicode and reserved
URI characters. Both loaders read the level settings, team indices and
bot assignments from the saved files. The 192-byte startup record and
all eight serialized profiles matched C# before and after play. Public
state and dense component digests matched on every frame. These checks
validate the same two gameplay sequences with file-based setup.

The 29 bot stress cases exercise 438 rewinds across those 32 match
configurations. They resubmit unchanged inputs. At each rewind the
standalone test compared all eight lanes and three input masks for the
194 retained frames. A recorded input reader supplied these frames to
the live ECS world. A one-byte preview changed one output byte. After
discarding it, replacing the window with Tower's generated inputs
dispatched zero operations. The public state and component digests
matched C# before and after each rewind at one, two and four workers.
These checks cover unchanged inputs. The gameplay world ran outside the
recorded input reader.

A separate replay check used two independently initialized ECS worlds.
One paused at the start of each 194-frame window while the other
advanced. The paused world then executed the entire window and took
over as the live world. Both checked the eight lanes and three masks
against the same captured inputs before every step in the window.
At each of one, two and four workers, all 84,972 replayed ticks matched
the C# public state and event digests. The component digests agreed at
the end of all 438 windows. The two worlds also agreed with C# at the
end of each match. This checks execution from an independently reached
state. Restoring an earlier state inside a running world is a separate
operation.

In the 3v3 late human input case, the public state and component digests
matched at all 751 on-time ticks with one, two and four simulation workers.
On the wall map both input lanes matched at all 1,200 on-time visits.
The following delayed cases compare the observation emitted by the
instrumented guest on each visit, including every correction. The bot
cases also compare authority at each tick. The wall cases include
projectile segments and wall hits.

| Match | Delay in frames | Published ticks | Edits | Visits including corrections | Output bytes |
| --- | ---: | ---: | ---: | ---: | ---: |
| Bot | 1 | 751 | 13 | 764 | 4,711,944 |
| Bot | 30 | 751 | 13 | 1,141 | 7,024,868 |
| Bot | 100 | 751 | 12 | 1,941 | 12,019,068 |
| Wall | 7 | 1,207 | 141 | 2,194 | 86,680 |
| Wall | 120 | 1,320 | 141 | 18,240 | 718,224 |

After each of the 4,780 advances the private comparison checked the live
world against C#. It covered the public bridge, ordered contacts, retained
events, spawn identities, generations, hierarchy, clone and source links,
flags, pending destruction, and the enabled prefix and complete owner
order of all 17 ECS kinds. A second check covered inputs, global state and
enabled transforms, players, bots, health and projectiles. Intermediate
corrections have the guest output check only.

The same world bytes matched with one and two reader lanes after a direct
advance and with four reader lanes after a scheduled advance. The reader
pool runs after each join. Simulation and correction inside the instrumented
guest still use a single lane.

The five cases above populated 13 kinds. The two reflection APIs agreed
on all 16,357,492 exposed values, including values on disabled rows.
Two more levels exercised portals, animation runners and moving platforms.
An additional fixture added a dynamic rectangle to a parented transform
in level 0 with collisions disabled. At both 7 and 120 frames of delay,
each added scene had 141 edits. The resulting eleven cases covered 12,361
published ticks and 85,582 visits. All 41,794,298 field values matched
with one or two reader lanes after direct advances and four reader lanes
after scheduled advances. The same checks covered 4,727,127 enabled and
4,817,470 disabled component rows across the eleven cases.

A second, independently authored rectangle fixture enabled player contacts
without separation. The ordered contact records matched for 1,427 contacts
at delay 7 and 1,580 at delay 120. Across the two runs, 930 published
ticks had multiple rectangle contacts. Both rectangle variants use edited
scene data and are counted separately from the shipped levels.

The full scheduled comparison used four reader lanes. Each worker read
owners and field values together. The coordinator compared each value to
the typed getter and then checked the ordered bytes against C#. The bot
cases include the original late-human case and nine variants that reuse
bot settings and modes from 3v3 stress reports 1 through 9. In each
variant, human input replaces the sixth bot for 751 ticks. These are
separate from the full all-bot runs. The two-player cases use the same
generated movement and firing sequence on each of the seven playable
levels, with Deathmatch on level 1 and Destroy the Generator elsewhere.

| Scheduled comparison | Cases | Published ticks | Edits | Visits | Reflected values |
| --- | ---: | ---: | ---: | ---: | ---: |
| Original bot and nine two-player scenes | 21 | 24,996 | 2,576 | 187,752 | 92,465,514 |
| Nine additional bot configurations | 27 | 20,277 | 342 | 34,614 | 56,485,642 |
| Total | 48 | 45,273 | 2,918 | 222,366 | 148,951,156 |

All cases matched. Together they cover 17 component kinds and 279 exposed
members. The workers read 16,531,856 enabled rows and 16,625,105 disabled
rows. These totals count a row again on each tick it is present. The
guest still executes one lane at a time. These checks establish
correctness for the listed observations and do not measure speed.

### Packed component checks and delayed matches through game end

After each advance, a separate reader checked the packed C# record for
every component in dense order, including disabled rows. Tower wrote
fields in the managed layout, omitting native alignment gaps. For the
two game system timeline handles the comparison used handle validity.
The Tower reader resolved each key against its owner and generation.
The managed reader checked for a nonzero handle. The five-round
comparison below also checked the contents of both timelines.

This exposed stale contact data on both dynamic collider types. The
collision pass now clears all six slots of each enabled circle and
rectangle before it adds new contacts. The regression in
`collision_world_check.tower` starts with full buffers on one circle and
one rectangle. A second circle has zero live contacts and a stale entry
in the last slot. The check compares ordered live contacts and verifies
that every unused slot is clear after each update.
After the fix, all 48 cases above matched across 33,156,961 packed
component records containing 979,560,876 payload bytes.

The five-round 3v3 deathmatch used five bots and one human. The human
input reverses horizontal direction every 60 frames. Both engines
applied the last batch of authoritative inputs at tick 8,550. The game
ended at tick 8,009 in all three runs, with team scores of 10 and 5.
The remaining ticks check late inputs after game end.

| Delay in frames | Published ticks | Edits | Visits including corrections | Guest output bytes |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 8,551 | 143 | 8,694 | 74,891,708 |
| 30 | 8,551 | 143 | 12,841 | 110,594,588 |
| 100 | 8,551 | 142 | 22,741 | 196,023,716 |

Guest output matched C# on all 44,276 visits. After each of the 25,653
advances, the public state, events, ownership, exposed fields and packed
records matched as well. These runs used the same scheduled worker,
single-lane simulation and four reader lanes as the 48 shorter cases.
Their totals are separate.

After each tick the timeline reader checked the active match's eight
player slots from the oldest frame due for confirmation through the
current frame. On the last tick it checked the entire history from
frame zero. At each slot it compared the presence flags, the seven input
bytes and the two fixed-point position coordinates. A missing position
and a stored zero position have distinct flags. All 9,326,696 slot
observations matched, including 2,516,624 with no stored position.
This total counts repeated reads of earlier frames.

An additional comparison read each accepted visit, including the
intermediate frames within a correction. The first interval reader
matched the C# component stream in all 51 scheduled games above.
There were 70,926 published ticks and 195,716 corrected visits over
3,346 edits. The four readers compared 109,014,643 enabled rows and
107,285,858 disabled rows, including their owners and 6,313,430,516
payload bytes. The same timeline handle convention applies. The
simulation ran on a single lane. These counts overlap the preceding
checks and include repeated visits to the same frame.

The three original 751-tick bot cases also ran with **two and four
simulation workers** inside the recorded guest. The scheduled coordinator
and four component readers were separate from those workers. At each
worker count the 1-, 30- and 100-frame delays matched C# on 2,253 published
ticks and 1,593 intermediate corrections. The checks covered input authority,
live state, events and the guest output, plus 2,117,566 enabled and disabled
component rows across all visits. The two worker counts produced identical
streams. These corrections used serial validation with the original worker
handoffs. The 51-game totals above count only the single-lane runs.

The nine additional 3v3 configurations also matched at both worker
counts with a one-frame delay. Each worker count covered 6,759 published
ticks, 117 corrections and 3,794,085 component rows.

The same threaded comparison on the seven-frame wall case matched all
2,194 visits at both worker counts, including 987 corrected visits over
141 edits. At each count the comparison covered 1,985,576 component rows,
the 1,207 published worlds and the projectile observations on both sides
of collision processing. The two-worker run also passed with the Tower
allocation wrappers used in the stock example.

The packaged eight-slot gameplay entry also matched the fourth additional
3v3 configuration with a 100-frame delay on two and four workers. The
comparison checked 751 published worlds and 1,072,044 component rows
across all 1,941 visits. This entry produces no diagnostic stream. A
separate two-worker run forced reuse of an earlier temporary allocation
during correction and checked the observation guest output as well.

The packaged tick at `262ffe0c1` passed **51 delayed-input cases** with
two and four simulation workers. These include all ten short bot setups
and the five-round match at delays of 1, 30 and 100 frames, nine wall and
obstacle configurations at seven frames and the same nine at 120 frames.
At each worker count, 70,926 published frames and 195,716 corrected
visits matched C#. The comparison covered 216,300,501 component rows.
These totals count each case once per worker count and include cases
from earlier comparisons.

The serial recorder with input previews passed the same 51 cases at
both worker counts. The 48 shorter cases and three five-round cases
used identical recorder, runtime and instrumented guest binaries. At
each worker count the five-round runs contributed 44,276 visits. The
checks compared every visit, the published world and the component
payloads with the earlier C# results.

At `dd1525420` and `22b085429`, the five-round case also ran with a 120-frame delay.
The two-worker and four-worker runs each matched the C# reference on
8,551 published frames and 17,010 corrected visits. The 142 corrections
covered 141 full windows and a final 90-frame window. Changes arrived
every 60 frames, so 8,460 frames reached a third revision. The checks
compared all 15,827,940 component rows, live world bytes and each dense
payload's length and digest. The complete visit, payload and world
streams were byte-identical between worker counts. This additional
case is outside the earlier 51-case totals.

The 195-frame detailed replay used both direct and scheduled predictions
at one, two and four workers. For each of those six configurations one
submission of three lanes corrected the window once. Three separate
submissions corrected it three times. Both paths matched all eight input
lanes across all retained frames, global state and the four player
observations before and after correction.

### Other recorded input checks

Two first-round input corrections at delays of 135 and 194 frames
matched the managed reference at ticks 361 and 420. The on-time and late
runs compared every retained input, all 36 live entities and all 25 and
28 events, respectively. These runs used an instrumented guest with a
read-only state query.

The detailed replay probe captured 612 bytes of predicted world and
player state and another 612 bytes after changing frame zero. The full
195-tick run matched C# on one CPU. A separate recording started with
setup only. The runtime appended inputs for 1, 5, 10, 20 and 50 ticks
and applied the same correction. The five-tick and longer cases ran
with four CPUs available. Every snapshot matched.

Thirteen additional authority comparisons covered a future input,
four match modes, the oldest frame in the rewind window, incomplete
recovery input and confirmed and rejected shots, kills and generator
wins. The event checks compared delivery order and payloads. Replaying
a confirmed kill left one point, and rejecting it removed the point.
Rejecting the generator shot restored the round and generator health.

Two-player and eight-player recovery runs compared transforms and event
records at ticks 500, 695 and 706, with human input and with one bot.
Each run corrected ten predicted frames in a single batch. Both worker
handoffs matched at tick 700 and after eleven more live ticks. A separate
recovery waited at tick 10 for missing authority, caught up to tick 500
and requested a restart after a correction outside retained history.

The archived Release coverage run exercised 5,375 of 8,831 sequence points, 2,961 of 5,183 branches and 819 of 1,429 methods. Those counts describe 77 observed groups in the reference. They do not measure the percentage of the engine ported. The original standalone project, assets and recordings stay outside this repository.


Match preparation and generator and pylon victory checks borrow the world's ECS
identity index for the lifetime of their update. The index grows as simulation
slots are bound and caps its allocation at the world's slot limit. A retired
objective can be replaced at the same index with a new generation. The objective
check exercises that transition, including the interval before the replacement
is bound and the ordered round-end and game-end events after it is bound.

## Threaded collision preparation

The shared collision world resolves its layer and interaction masks before
enumerating circle pairs. For normal gameplay, a linear scan can exclude
the entire dynamic circle sweep. Each row must target a layer already seen
and be targeted by an earlier mask. The two matches can come from different
bodies, so a possible match still runs the original ordered checks. The
swept point pass, rectangle and obstacle checks and clearing of contact
buffers remain in the same order. No per-world index is allocated.

When only mobile circles are present, gameplay can also avoid building
their spatial index. The ECS pin stabilizes the enabled point count, so a
disabled projectile prefab does not request a cast. With no other shapes
registered and fewer than 32 mobile rows, the gather leaves the rows in
dense order and omits the group bounds. The first live cast or a possible
circle pair triggers sorting by left edge and dense row. Larger groups
keep their existing order reuse and worker scheduling. Every active
receiver still clears its contacts, including unused slots.

During the discrete sweep, circles are visited in order of increasing
left edge. With no mobile rectangles, a circle strictly past the farthest
right edge of both active static groups cannot be pushed back into them.
The remaining circles can then skip static searches. Each group's bounds
cover its widest reach even when a wide obstacle sorts before a narrow one.
Touching edges still qualify. Circles beyond the limit can still contact
one another. A mobile rectangle can act as a door that moves a circle,
so its presence keeps the full ordered walk.

Public collision queries and gameplay worlds with diagnostic storage
continue counting spatial candidates before applying masks. A disabled
capture can retain its storage, in which case gameplay keeps counting too.
`collision_world_check.tower` exercises both routes in one scene.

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

During a pinned collision pass, the gather reads each local transform
after the filter returns. The filter can select a different transform
kind or reparent a collider. A published column can serve the next
owner when both the transform kind and archetype table match. Each
lookup reads the current owner's row, checks the slot and generation,
and applies the current parent transforms. Independent transform
stores use their own slot lookup.

Each sweep group reserves column storage for registered colliders, including
disabled components. Its allocated capacity controls column spacing. Removing
a component and adding it back within that capacity leaves the columns in
place when the shape and contact fields stay the same. The current registered
count still limits writes. A query may read only the gathered rows and must
release its view before the next gather. Column addresses give no guarantee
about which entity occupies a row or whether a previous order is valid.

The gather uses one dense row for a collider, its contact receiver and
any requested response flags. A disabled owner or component consumes no
row. Before a circle filter runs, the receiver and response lengths cover
the accepted rows preceding that circle. On success the coordinator
publishes the final lengths before workers can sort the groups. Static
circles have no response column. Opening a sweep without responses leaves
the response length at zero even if the buffer was used on the last tick.
Contact IDs use signed 16-bit storage, so a collider needs a slot in the
range 0 through 32,767. The gather checks this before narrowing the index.

Static circles can reuse the group bounds and left-edge order starting
at eight live rows. Static rectangles use a threshold of 32. Both need
the same column layout, populated bounds and no pending sort.
The gather checks each world center, including parent motion, and
compares the radius for circles or both signed half sizes for rectangles.
It requires the same live count. Even if the geometry matches, a new
owner can occupy the same dense row. The gather refreshes owner handles,
receivers and filters, plus rectangle rotation and any response flags.
Contact resolution can move mobile circles after computing their bounds,
so this geometry check applies only to static shapes.

If geometry or the live count changes, the gather rebuilds the bounds and
checks whether the old order still works. With the same live count,
an invalidated order can be repaired in place. The ordering pass
compares the left edge first and the dense row second, including
when two edges become equal. A group of n live rows can shift at most
n indices in total. If another shift is needed, or a row is out of
range or repeated, the pass discards the partial index and sorts from
dense order. A count change starts directly from dense order.

When a group of 256 or more live rows needs sorting, it uses the usual
worker or serial sort. The worker owns the repair attempt and its fallback. A
failed worker batch leaves the sort pending, so the next gather cannot
reuse an unsorted view.

The contact search can also reuse a successful check that the right
edges increase or stay equal in that order. A wider box can break this
property even if its position in the sorted list stays the same. The
gather clears the search flag before filling any rows. An interruption
during insertion can leave a sorted prefix with valid bounds whose
right edges still need checking. Only a complete match restores the
previous check. Otherwise the contact pass checks the current right
edges after sorting and falls back to a scan if they cross.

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

### Standalone workload programs

From the repository root on Linux x64, use the archive built above.
The two physics workloads now link the same gameplay world and physics
entry points as the standalone driver. They require the matching archive.

```sh
port=scaffolding/benchmarks/intgine/crude_port
out="$PWD/build/intgine-standalone"
for name in bot_input fixed_array hill swept_point; do
    links=()
    case "$name" in
        hill|swept_point) links=(--link "$out/libintgine.a" --link /lib/x86_64-linux-gnu/libm.so.6) ;;
    esac
    bootstrap/linux-x64/tower "$port/${name}_workload.tower" \
        --target x86_64-pc-linux-gnu --cc clang-19 "${links[@]}" -o "$out/$name"
done
"$out/bot_input"
"$out/fixed_array"
"$out/swept_point"
INTGINE_HILL_PIECES=0 INTGINE_HILL_READS=0 "$out/hill"
INTGINE_HILL_PIECES=8 INTGINE_HILL_READS=1 "$out/hill"
INTGINE_HILL_PIECES=8 INTGINE_HILL_READS=2 "$out/hill"
```

Run each program on one pinned core after holding that core busy for
about 150 ms, for example with `taskset -c 8 bash -c 'for ((i=0;i<150000;++i)); do :; done; exec "$@"' warm "$out/bot_input"`.
The managed runtime's startup and JIT already do this before its timed region,
while a native program that runs for a few milliseconds is otherwise timed
while the core is still leaving its idle frequency. Without it the same bot
input binary took 0.68 ms or 1.6 ms from one launch to the next.

Times are nanoseconds per complete sample. Bot input reports the best
of four samples after one warmup, followed by a digest and the first
axis value. Each sample updates 64 controllers over 195 ticks. The
fixed-array case uses the seeded sequence for one million indices and
starts each pass with zero counters. It prints the best of five after
one warmup and the operation count. Swept points report the best of
three after one warmup and a contact digest. A pass teleports and casts
100 points across alternating circles and rotated rectangles for 1,000
frames. Hill warms up for 100 frames, then reports the median, minimum
and maximum of five 1,000-frame samples, followed by the team count.

Separate checks with timers removed matched the managed index stream,
all six counters on each pass, 1,920 controller axis values and the
400,000 contacts including normals and overlap. All eight team counts
matched on each frame of the three hill cases. These checks establish
agreement on the observations above. See the project journal for the first paired measurements and remaining gaps.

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

The world keeps the default prefab creator's frame and ordinal inline.
Ordinary worlds allocate explicit creator sequences on demand. The recovery
stream calls `reserve_creator_sequences` before registration so an edit can
change the creator without relocating its counters. This reserves 15,872
bytes for 1,984 slots. The reservation preserves existing ordinals. Creating
an entity in a recycled slot resets that slot's counter.

The generation-reuse check instantiates a second prefab from a recycled slot
in the same frame. At 65,536 slots the empty store reserved 3,211,448 bytes with the lazy sequence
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

For repeated component lookups inside a pinned view, start with a
default `ViewColumn` from `library.intgine.components`. Pass its address,
the current owner and the required kind to `view_component`. Owners in
the same table can share a column. Each read follows the owner's own
row. A different table or kind requires a new lookup. Private rows on
staged owners still use the ordinary component lookup. Discard the
column when closing the view or before a callback that can change table
storage. Projectile movement follows the same rule during exclusive
traversal and drops its columns before disabling an entity.

In a standalone match, each local pose lives on its entity as an ordered ECS
component. Physics, threaded player movement, hierarchy operations and animation
use that same row. The prefab schema copies the local pose to the newly bound
entity and sets its enabled state from the destination hierarchy. A source without a transform produces no transform
row. `match_place_player_at_spawn` applies the selected map point's world pose
to an existing player. A missing point places the player at the origin and
returns `SpawnLookup.Missing`. Invalid map ownership returns
`SpawnLookup.Invalid` before writing the player pose.

Player motion partitions the enabled rows in query order. Each remote
worker gets at least two adjacent rows. The caller owns the last range
and moves one or two players locally when the entire batch is that small.
It waits for all submitted ranges before processing contacts.

A host moving a swept point discontinuously can call
`intgine_physics_teleport_swept_point` with its generation handle and a
world-space pose. The next collision pass sweeps from the resulting world
position, including parent rotation. `intgine_physics_reset_sweep` clears
the previous hit and starts a new segment at the current world pose.
Both calls require a transform and an attached swept-point component.
Call them between updates after joining scheduled work.

For collision alone, use `intgine_physics_collide`. Gameplay calls
`intgine_physics_collide_for_impacts(sim, &empty)` to decide whether
it needs to visit projectiles for contact resolution. Only read
`empty` on success. When `empty` is true, every enabled swept point
participated and every cast missed. Otherwise use the usual
scan, including when an enabled row has a disabled owner or profiling
is active. Use the result before any external callback or change to
point membership or contacts. It applies only to that collision pass.
