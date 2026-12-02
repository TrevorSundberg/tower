# Metal frames on arm64 macOS

A build entry imports the application and `library.graphics.metal.frame_arm64`.
The application imports `library.graphics.gpu` and, for buffer diagnostics,
`library.graphics.gpu_readback`. Link the Tower object, the matching Darwin
runtime, and `frame_abi.m` with Foundation, CoreGraphics, Metal and libobjc.
The [native fixture](../../../tests/metal_frame/native.tower) shows a complete
compute, draw, indirect draw, copy and readback on one command buffer.

## Resources and commands

- `gpu_begin_frame` selects the system default device and a shared, single-sample
  RGBA8 offscreen texture. A window host can start a frame with
  `metal_begin_drawable` in `frame_objects`. The host lends its current
  single-sample BGRA8/RGBA8 UNORM drawable. The provider derives its texture
  and device, uses the texture's format for the pipeline and presents on submit.
- `gpu_shader(frame, "draw")` looks up `draw.metallib` in the current asset
  directory's `SHA256SUMS`. It verifies the file and passes a copy of the
  verified bytes to the device's `newLibraryWithData:error:` method.
  Supply the vertex, fragment and kernel entry names at
  pipeline creation. Each frame creates its queue, command buffer, libraries
  and pipeline states. Resource creation can return null. Inspect the log for
  package, device compatibility and pipeline errors.
- Vertex streams map to slots 0–15. The supported four-byte attributes are
  short2, uint and float. Group zero's render binding `n` maps to fragment
  buffer `n` and vertex buffer `16+n` for `n` from 0 to 14. Compute binding
  `n` uses Metal buffer `n` for `n` from 0 to 30. Binding validates the
  declared byte range. Metal receives an offset, so the shader must honor the
  declared extent and alignment. The provider allocates shared, tracked buffers.
  The caller supplies compatible uses for each buffer.
- A neutral compute pipeline starts at one thread per workgroup. When the MSL
  asset needs another local size, call `metal_set_pipeline_local_size` in
  `frame_encoding` before binding. It checks the device axes and pipeline
  total. Binding the pipeline installs that size for subsequent dispatches.
- End the active encoder before starting a blit or another pass. A device-owned
  tracked buffer written by compute can be used as indirect input by the next
  encoder on the same command buffer. [Apple resource synchronization](https://developer.apple.com/documentation/metal/resource-synchronization)
- Native code can borrow the typed render/compute encoder, buffer, shader
  library and pipeline states. `metal_native_frame` exposes the owning device,
  queue, command buffer and target. Use the frame on one recording thread.
  The pass borrow ends at end-encoding. The frame owner controls submission
  and disposal. The fixture mixes a native scissor with portable draws.

## Completion and ownership

The framework export `MTLCreateSystemDefaultDevice` returns a retained device.
Method calls use the Objective-C runtime. Each creation scope drains its local
autorelease pool. The frame takes ownership of new resources and retains borrowed
objects that must survive those pools. Each active encoder holds a reference
until end-encoding. A command buffer retains encoded resources through execution.

`gpu_present` commits once, waits for completed status, checks readbacks and
releases the frame. A failed void operation reports the error and terminates.
A native host needing a recoverable submit result can call `metal_submit`,
inspect the command buffer or read the completed offscreen texture, then call
`metal_dispose`. The latter also discards a partially recorded frame. Each
expectation snapshots its CPU bytes at registration. Pixel readback checks
capacity and pitch before copying. Padded destinations receive only active
bytes, even at odd pitches. [Apple texture readback](https://developer.apple.com/documentation/metal/mtltexture/getbytes(_:bytesperrow:from:mipmaplevel:))

## Reproduce the qualification

From the repository root on Linux x64 with the checked-in compiler and LLVM
19, SPIRV-Tools and the pinned SPIRV-Cross library, prepare the Mach-O
objects, generated MSL and LLVM instrumentation inputs. On the arm64 Mac,
compile and extract the SDK package before running the checks.
[Full build and transfer commands](../../../examples/native_metal/README.md#build-and-run)

```sh
PATH="/usr/lib/llvm-19/bin:$PATH" scaffolding/tests/metal_frame/package.sh build/metal-package
# On the SDK host
out=build/metal-package
scaffolding/examples/native_metal/package_libraries.sh "$out"
mkdir -p "$out/libraries"
tar -xzf "$out/macos-arm64-metal.tar.gz" -C "$out/libraries"
scaffolding/tests/metal_frame/check_native.sh "$out" "$out/libraries"
```

The [workflow](../../../../.github/workflows/macos_metal.yml) packages on
Ubuntu and links against the installed SDK on macOS. It records the selected
device name and registry ID, OS and SDK versions, display/driver inventory,
SDK assembly, link dependencies, release and sanitizer logs. A missing device
fails the run. The native checks require all of the following.

| Check | Expected result |
| --- | --- |
| 2×2 clear | `112233ff` four times, caller pitch 12, guards and padding `a5`. Reject span 19 and pitch 7 before writing. |
| Compute and copy | Two workgroups of two threads change the four indirect words to `3,1,0,0`. Both surrounding guard words survive the blit. |
| Direct and indirect draws | Fragment binding 1 reads four bytes at offsets 0 and 256 of one palette. Each row contains `ff0000ff 00ff00ff` after the direct red draw and the scissored indirect green draw. |
| Public indirect application, flat | Load `draw.metallib` with `vertex_count`, `flat_vertex` and `flat_fragment`. The 720×450 RGBA SHA-256 is `e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d`. |
| Public indirect application, uniform | Set the example's `flat_color` switch to false. The same library supplies `uniform_vertex` and `uniform_fragment`. The four-byte fragment uniform uses group 0, binding 1, offset 0. RGBA SHA-256 is `2006e2dde3b82170c733d17bd4f8e72dbe634cebc7e175b675a070b706b9dfb3`. |
| Failure and lifetime | Reject overlapping encoders and repeat submission. Dispose an open pass, detect a missing shader and reject mismatching completed bytes. |

Both application modes bind the count at group 0, compute binding 0, byte
offset 256, length 4. One workgroup of one thread updates the count. The
indirect draw consumes the 16-byte packet there before a blit copies the
entire allocation. After completion the test saves the actual texture and
284 staging bytes. The CPU packet has 256 bytes of `a5`, little-endian
words `3,1,0,0` and 12 bytes of `5a`. Its SHA-256 is
`4517dfe9dea6c8ad7ff2cf883dbdcadbcedf77b7c2e16e3552d7447f872f5584`.
The expected files come from the [Tower CPU fixture](../../../examples/shader_indirect/fixture.tower)
invoked with `flat-zero 720 450`, `triangle 720 450` and `three`.

Only after release and AddressSanitizer executions pass does the workflow run
four alternating pairs of 1,024 direct draws, using one CPU recording thread
and the same Metal registry ID. Each sample checks its output before printing
Mach absolute-time ticks. The timed loop excludes pipeline creation, submit,
wait and readback. The script keeps the OS time/RSS report separately. A native
run needs its own adapter classification before its ticks support a physical
hardware claim. Drawable presentation, Intel macOS and
GPU execution time fall outside this offscreen fixture.

The [native Metal window](../../../examples/native_metal/README.md) selects
a drawable for the same three published application entry points, captures
its pixels and checks its presentation receipt.

## Indexed offscreen compute

The host opens an indexed batch with `metal_indexed_command_frame(package, receipt_pin)`.
The batch copies the descriptor and borrows its static strings. Its verified library,
pipelines and storage buffers live through command completion. The indexed package
selects one compute entry and one read/write u32 buffer. The application supplies
the logical group, binding, byte offset and size. The encoder uses the argument
index from the packaged MSL after Metal pipeline reflection confirms its type, access
and index. The caller must provide the shader's full accessed range. Metal binds a
base offset and the compiler-generated shader determines the subsequent accesses.

From the checkout root run the existing Linux preparation with LLVM 19, SPIRV-Tools
and the pinned SPIRV-Cross library, then on arm64 macOS with Xcode run the second
command on the downloaded object package from that exact revision.

```sh
scaffolding/tests/metal_frame/package.sh build/metal-package
scaffolding/tests/metal_frame/check_indexed.sh build/metal-package
```

The selector is `indexed/static/select.tower --symbol selected_words`. Linux checks
the StorageBuffer decorations, indexed compiler receipt and translated mutable MSL
argument. The SDK builds a metallib for each assignment and pins its receipt into
the executable. The host also verifies the compiler manifest digest from the guest
package. The stock guest source is byte-identical. The other trials substitute only
the alternate word or the logical coordinates, as in the Windows fixture.

| Logical group and binding | Generated Metal buffer index | Bound and copied bytes |
| --- | --- | --- |
| 3, 23 | 23 | Bind 16 at offset zero, copy 28 |
| 1, 7 | 7 | Bind 16 at offset zero, copy 28 |

Both release and ASan runners wait for completion, compare all 28 mapped bytes
with the retained D3D12 controls and check the unchanged input word and three
guard words. Each coordinate also exercises a swapped package, an incorrect
manifest pin, wrong group or binding, short and oversized ranges and missing
storage usage. The check saves the SDK inputs, device inventory, reflection logs and actual
readbacks under the indexed package directory.

## Surface-free nine-word dispatch

`gpu_begin_commands()` opens the default device, a queue and a command
buffer. Compute and blit encoders use the frame-owned buffers. Opening a
render pass on this batch returns null. End the encoder before
`gpu_submit(commands)`, which waits for completed status, checks the
snapshotted expectations and releases the batch. A host that needs the
mapped bytes can supply a synchronous observer to `metal_finish_commands`.
The staging mapping expires when that observer returns.

The normal `macos_metal` workflow also runs the unchanged
[guarded word guest](../../../examples/shader_compute/webgpu/main.tower).
Linux prepares three guests for `arm64-apple-macos11` with the selected
`metal` provider, validates the intermediate SPIR-V, and translates
`transforms.mix_word` to MSL with device entry `main`. The SDK package
builds a separate `webgpu/mix_word.metallib` for each variant using MSL
2.2. Each executable carries the digest of its SDK-generated receipt.
The provider checks this pin on the same receipt bytes it uses to verify
the library. The stock executable rejects both a truncated library and
the complete edited package at shader lookup before any encoder opens.

Run the Linux `package.sh` and SDK packaging commands above, then run on
the arm64 Mac from the same checkout:

```sh
scaffolding/tests/metal_frame/check_words.sh "$out" "$out/libraries"
```

Stock, the documented 17-to-19 edit and the restored source each bind nine
u32s at byte 256 and submit nine one-thread workgroups. The release and
ASan checks save the completed 304-byte copy, compare it to the corresponding
Tower CPU packet and compare the 256-byte prefix and 12-byte suffix to the
input. The CPU references are pinned to the native D3D12 results. Each trial
records its actual OS, default Metal device name and registry ID under
`words/results`. The linked SDK and display inventory are in `words/device.txt`.
[Windows device receipt](https://github.com/TrevorSundberg/tower/actions/runs/46716790667)

### Loading a resident metallib

Import `library.graphics.shader_code` and `library.graphics.metal.memory_shader`
in a Metal-specific caller. Supply a live frame and the exact initialized
range of a finalized macOS metallib compatible with the selected device.

```tower
var code: MacMetalLibraryCode = {data: bytes, size: length};
var shader = metal_shader_from_memory(frame, &code);
```

The caller owns the descriptor and its bytes until the call returns. The
loader checks the MTLB signature and declared size, then uses the default
copying destructor in `dispatch_data_create`. It releases the dispatch data
after the synchronous device call. A null result indicates rejection or
allocation failure. On success the frame adopts the library. The caller may
overwrite or free its source immediately, before looking up `main` with
`gpu_compute_pipeline`. The function lookup gets its own temporary reference
and the frame owns the resulting pipeline state through queue completion.
The caller chooses the provenance of resident code. The named entry verifies
its package and receipt before reaching the same device call.

The existing `check_words.sh` command runs both entries in release and ASan.
For memory trials the fixture stages bytes from an absolute path outside the
working directory, overwrites them with `memset_s` and releases them before
returning the shader to the guest. The SDK must reject a malformed payload,
and the range checks must reject SPIR-V and a one-byte truncation. After the
completed packets and guards pass, `words/results/load-cost.tsv` records four
alternating pairs of release loads on the same registry ID. Each sample has
a fresh process and a single recorder. The interval includes the provider's
named lookup or memory load. Fixture staging, pipeline creation, execution
and readback fall outside that interval. Each run also retains its input
hashes and process wall time, CPU time and maximum RSS.

### Indexed compute from a selected memory package

The SDK build pins the named receipt and a second SHA-256 over the **64 lowercase
hex digits** of the compiler manifest digest immediately followed by the exact
metallib. The manifest comes from the checked Tower selector. The SDK compiles
the corresponding translated kernel for arm64 macOS and links both pins into
the host. Keep the selected package's strings and these pins in static storage
through frame disposal. An application can then submit a bounded resident
library with the same logical coordinates and translated argument index.

```tower
var frame = metal_indexed_memory_frame(selected, receipt_pin, memory_pin);
var request: MetalIndexedShader = {package: selected, stage: WordShaderStage.Compute,
    code: {data: bytes, size: size}};
var shader = metal_indexed_shader_from_memory(frame, &request);
```

Check both handles before use. Keep the request and its bytes readable and
unchanged through the call. A successful load belongs to the frame. The
caller can immediately release its request, metadata and byte storage.
Validation precedes cache reuse. A failed request returns null and preserves
the accepted handle. Pipeline creation still checks the entry and Metal's
actual reflected read/write buffer index.

From the tested checkout on Linux, `scaffolding/tests/metal_frame/package.sh
build/metal-package` produces the complete Apple inputs. Transfer that directory
as a unit and run the following from the matching checkout on the Apple executor.

```sh
scaffolding/tests/metal_frame/check_indexed.sh --verify-inputs build/metal-package
scaffolding/tests/metal_frame/check_indexed.sh build/metal-package
```

The first command also runs on Linux. For a CPU-only check of the memory policy,
run `scaffolding/tests/metal_frame/check_indexed_policy.sh build/metal-package/indexed SDK.metallib`
with LLVM 19, Linux x64 startup objects, libasan and a real SDK library.
On macOS the second command builds each layout's own library with Xcode.
The named trials have their receipt and library in the working directory.
The memory trials receive bytes on stdin in an empty working directory,
overwrite and free them, then execute the stock guest. Results include all
seven mapped words, guard bytes, reflection and completion logs for each
input, layout, loader and instrumentation mode.
