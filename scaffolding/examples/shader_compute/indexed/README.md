# One indexed read/write storage buffer

An offline compute package can bind the pointer parameter of an exported
`fn(u32*): void` to a runtime array of four-byte unsigned words. Supply the decimal group and
binding to the selected Vulkan, WebGPU or D3D12 target with `--indexed-storage G:B`.
The package records those coordinates and `addressing=indexed` in its pinned
manifest. Use `shader_storage_matches` with the expected `IndexedWordStorage`
when checking it at installation. Omitting the option selects the existing scalar
`fn(u32): u32` transform, including its implicit global-X load and store.

[The fixture](words.tower) uses the resource shape reported by Draw. Its test
arithmetic reads word 3 once and writes `x + 1`, `x ^ 255`, and `x * 17` to
words 0, 1 and 2. All operations wrap in u32. The [dispatch header](../dispatch_header/README.md) exercises the unsigned quotients and clamps. The fixture's device entry is `main`, local size is (1,1,1), and the
caller dispatches (1,1,1). Bind exactly 16 bytes at offset zero in the 28-byte
buffer at group 3, binding 23. The final three words are unbound guards.

Supported addresses include word literals representable in u32, checked u32
index expressions, copies of the storage pointer and dereferences of saved
element addresses. Reads observe preceding stores. The caller must supply all
accessed elements and avoid concurrent conflicting accesses. Indexing relative
to a saved interior pointer, arbitrary pointer arithmetic and multiple resources are
outside this profile. Word arithmetic includes wrapping addition, subtraction,
multiplication, bitwise XOR and division by a nonzero u32 literal. Ordered
unsigned comparisons can select between word expressions. The selected arm
executes before its result is consumed.

## Emit and inspect

Use the Linux x64 development build, the checked-in provider catalog and
SPIRV-Tools. From the checkout root with Bash, select an SDK containing
`bin/spirv-as` and `bin/spirv-val`. For Debian system tools use `SDK=/usr`.

```bash
set -eu
root=$PWD
bash playground/scripts/build_linux_x64.sh build/indexed-compiler
TC="$root/build/indexed-compiler/towerc"
SDK=${SDK:-/usr}
S="$root/scaffolding"
ex="$S/examples/shader_compute/indexed"
work=$(mktemp -d)
cd "$work"
stage=("$ex/words.tower" --emit shader --providers "$S/library/graphics/providers/catalog.tower"
       --shader-stage compute --entry scatter_words --shader-asset words --indexed-storage 3:23 --jobs 1)
"$TC" "${stage[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o words.spv
"$TC" "${stage[@]}" --target wasm32-unknown-unknown --webidl -o words.wgsl
"$SDK/bin/spirv-val" --target-env vulkan1.1 words.spv
"$SDK/bin/spirv-dis" words.spv
cat words.wgsl words.*.manifest
```

The SPIR-V has one StorageBuffer, array stride 4, descriptor set 3 and binding
23. Four access chains select the block's member zero followed by array indices
3, 0, 1 and 2. The first chain feeds a load and the others feed stores.

## Run both inputs

The Linux fixture uses Tower's Vulkan libraries, a host-visible storage buffer,
a transfer upload and a compute-to-host barrier. The checked fence precedes
mapping and noncoherent invalidation when required. The host keeps all submitted
resources live through completion. Install the Vulkan validation layer, loader
and matching Clang. Install the Playground's pinned Playwright dependencies
and Chromium headless shell for the WebGPU replay (`npm ci` followed by
`npx playwright install chromium-headless-shell` in `playground`).
Run the following from the same temporary directory and shell.

```bash
cc=${CC:-clang}
"$cc" -O2 -ffunction-sections -fdata-sections -c "$(dirname "$TC")/share/tower/runtime-host-linux-x64.ll" -o runtime.o
objcopy --localize-symbol main runtime.o
for name in cpu vulkan; do
  "$TC" "$ex/$name.tower" --jobs 1 --library --target x86_64-pc-linux-gnu \
    --bedrock "$S/bedrock.tower" --foundation "$S/foundation.tower" -o "$name.o"
done
"$cc" -Wl,--gc-sections cpu.o runtime.o -o cpu
"$cc" -Wl,--gc-sections vulkan.o runtime.o -l:libvulkan.so.1 -latomic -o vulkan
for k in a b; do
  ./cpu "$k" input > "$k.input"
  ./cpu "$k" expected > "$k.cpu"
  ./vulkan words.spv "$k.input" "$k.vulkan"
  cmp "$k.cpu" "$k.vulkan"
  node "$ex/webgpu.mjs" words.wgsl "$k.input" "$k.cpu" "$k.webgpu"
  cmp "$k.cpu" "$k.webgpu"
done
```

Chromium compiles the emitted WGSL and checks its compilation messages before
creating the pipeline. The fixture requests four bind groups and a binding
limit of at least 24. It submits one dispatch and a full-buffer copy, waits
for queue completion and maps the copy. It prints the adapter, granted limits
and bytes. On headless Linux supply a working display such as Xvfb and set
`CHROMIUM` to select a local headless-shell executable if needed.

| Input word 3 | Expected words 0, 1, 2 in hex | Full 28-byte SHA-256 |
| --- | --- | --- |
| fffffff0 | fffffff1, ffffff0f, fffffef0 | `42109dece82f475fa1dd6d34fc120b201409f4be7a2c9f9ca36d0954814906d9` |
| 12345678 | 12345679, 12345687, 3579bdf8 | `888bcc640485c6b0f5f18f88b0c6decec2ad4a1b4403534da9c291a04a2a4b6e` |

Words 0–2 initially hold 11, 22 and 33. Both outputs retain word 3 and
`deadbeef a5a5a5a5 5a5a5a5a`. The native CPU oracle, Vulkan and Chromium
WebGPU on host 11 produced the listed hashes. The replay is compute-only.
[Device, validation and compiler measurements](../../../../docs/temporal-opcode-research-journal.md#indexed-compute-storage-for-the-draw-resource-fixture)

## Dispatch through the native GPU provider

The [neutral application](main.tower) creates a pipeline for the packaged
`words.scatter_words`, binds the four-word payload, and copies and checks the
whole packet. The [headless Vulkan runner](../webgpu/vulkan.tower) compares the
manifest to the application's pin and the canonical manifest for those exact
SPIR-V bytes. The package owns the logical entry name and coordinates. The
Vulkan device entry is `main`.

From the Bash shell used in **Emit and inspect**, with `words.spv` and
`words.spv.manifest` in the current directory, run the following. The native
prerequisites and `CC`, `VULKAN_LOADER`, and `ATOMIC_LIBRARY` overrides are
the same as for the [scalar application](../webgpu/README.md#verify-on-linux-x64).

```bash
set -eu
pkg=$PWD
site=$ex/../webgpu
mkdir native
cd native
make -f "$site/Makefile" -j2 compute guest="$ex/main.tower"
./compute --indexed "$pkg/words.spv" "$pkg/words.spv.manifest" \
  53d9fc9a8fe6211aab7480b4ac525ef66e37d535cc209567bbd8551704c2c74b words scatter_words
sha256sum readback.bin
```

The stock input produces `42109dece82f475fa1dd6d34fc120b201409f4be7a2c9f9ca36d0954814906d9`
after the compute fence. To exercise another assignment, emit the same checked
source with `--indexed-storage 1:7`, change the guest bind to `1, 7`, and use
manifest pin `9a2e72a500e53968c0387d199264641a94bbfd827ef41430e2dce385511a84cc`.
Both assignments produce the two CPU packet hashes above. The worker packet
contains the generated packages and a four-case replay with Vulkan call traces
and refusal controls.

## Dispatch the same guest on Windows D3D12

The target-selected packager maps group to UAV register space and binding to
register number. For `--target x86_64-pc-windows-msvc --api d3d12`, use the
same compute stage options as above, the DXC shader SDK and a `.dxil` output.
The original guest and shader bind u23 in space 3. The second fixture binds
u7 in space 1. Both use a raw view of elements 0 through 3, dispatch (1,1,1)
and copy all 28 bytes. The sample checks the DXIL binding and the serialized
root table before submitting. The existing word preparation and Windows check
exercise both CPU packet hashes above and reject mismatched packages, spaces
and registers. [Linux preparation and Windows replay](../../../library/graphics/d3d12/README.md#surface-free-command-batches)

## Open the indexed project in the Playground

A full Playground build packages `indexed-words.zip` alongside `examples.json`.
Download it from the same installation, choose **Open**, and press **Execute**.
The archive contains the [application](main.tower), [editable shader](words.tower)
and [stage manifest](words.shader.json). The package receipt carries the generated
WGSL. The application computes its expected packet by calling the Tower function,
binds the first four words and submits one workgroup through the browser provider.
Change `input * 17` to `input * 19` in the editor. Both the reference and the
device result change. An invalid expression reports a location in `words.tower`.

Version 3 selects `applicationTarget: "wasm32-unknown-unknown"` and
`graphicsApi: "webgpu"`. Each stage declares an indexed compute function,
`workgroupSize: [1,1,1]` and `indexedStorage` with unsigned 32-bit `group` and
`binding` coordinates. Changing coordinates requires the same change at the
application's bind call. The browser passes both coordinates and the shape to
`tw_llvm_wgsl_indexed`. The receiver checks the selected function and invokes
the same layout emitter as the native packager. Version 2 explicitly sized
stages and older array manifests use their existing reactor entries.

To run the editor check on a staged installation, put the native CPU fixture's
`a input` and `a expected` in an evidence directory as `input.bin` and
`original.cpu`. Build the oracle again in a separate directory using the
multiply-by-19 edit and save its `a expected` as `edited.cpu`. From the repo root:

```sh
node scaffolding/examples/shader_compute/webgpu_check.mjs http://127.0.0.1:4173/ \
  playground/dist/indexed-words.zip "$evidence" --indexed
node --test playground/tests/shader-grid.test.mjs
```

The editor check observes compilation, group and binding, dispatch, submission,
queue completion and all 28 mapped bytes. It repeats after repair and after
reopening the persisted project. An archive edited to another binding can be
checked with `--edited-binding`, which requires a cache miss on every cold run.

## Build two static artifacts for one WebGPU application

The [selector](static/select.tower) returns the imported function value.
With `--symbol selected_words`, the native driver checks the program, runs
that parameterless export in the strict Tower interpreter and passes its
resolved declaration to the stage emitter. Its return type can be any function
signature. The shader producer checks the selected export against its stage
and layout. The direct `--entry scatter_words` interface remains available.

The [build](static/Makefile) makes two requests. Its Wasm32 WebIDL target
inherits WGSL from the checked provider catalog, with no explicit API. The
second request supplies the supported desktop target tuple
`x86_64-pc-linux-gnu` and `vulkan`, producing SPIR-V 1.3 for Vulkan 1.1.
Each gets a separate depfile, binary and canonical receipt. The [fixture
packager](static/embed.tower) checks the receipt against the exact bytes
and indexed interface, then generates a typed data module. Both modules
are compiled into one Wasm application. The SPIR-V file is independently
usable. The browser constructor accepts `BrowserWgslCode`; passing the
standalone `VulkanSpirvCode` to it gives a Tower type error at the call.

From the checkout root, use a Linux x64 build containing `--symbol`,
GNU Make 4.3 or later and the SDK from **Emit and inspect**. Run in a new
directory. Set `SYSROOT` for an extracted Linux SDK.

The [Linux x64 development compiler](../../../../distributions/tower-linux-x64-0323b8ae.tar.gz)
contains the driver built at `0323b8ae`, its runtime resources and the
two-file selector example. The archive SHA-256 is
`adbcc68cc67e7994a4b2088005bc707691192b4efbc489cae4b3e24211b64269`.
To use it in the recipe below, set `tc` to the extracted `tower-linux-x64/towerc`
and start at the `ex=` line after setting `root` to your checkout.

```bash
set -eu
root=$PWD
bash playground/scripts/build_linux_x64.sh build/static-symbol-compiler
tc="$root/build/static-symbol-compiler/towerc"
ex="$root/scaffolding/examples/shader_compute/indexed"
cd "$(mktemp -d)"
make -f "$ex/static/Makefile" -j2 TOWERC="$tc" SDK="${SDK:-/usr}" SYSROOT="${SYSROOT:-/}" CC=clang
"${SDK:-/usr}/bin/spirv-val" --target-env vulkan1.1 words.spv
# Point oracle at the cpu executable built above in Run both inputs.
for k in a b; do
  "$oracle" "$k" input > "$k.input"
  "$oracle" "$k" expected > "$k.cpu"
  node "$ex/webgpu.mjs" app.wasm "$k.input" "$k.cpu" "$k.webgpu" words.spv
done
```

The browser reads both ranges from guest memory. It checks the complete
cross-produced range against the standalone file and checks the GPU packet
against the CPU result after queue completion. To reproduce the type error:

```bash
"$tc" "$ex/static/cases/incompatible.tower" --target wasm32-unknown-unknown \
  --foundation "$root/scaffolding/foundation.tower" --emit foundation -o refused.foundation
```

Expect a nonzero exit and `Expected BrowserWgslCode, got VulkanSpirvCode`.
In the stage invocations printed by Make, substitute
`static/cases/aliases.tower` for `static/select.tower`.
Selectors `alias_words` and `staged_words` reproduce the original
bytes. The latter uses a forward reference through `comptime`.
`private_words`, `no_words` and `noisy_words` exercise the non-export,
null and compile-time effect refusals. The checked-in bootstrap predates
the option. This slice supports static shader packages. CPU symbol
artifact production, live script requests and retained per-declaration
artifact caching remain open.

## Run the indexed application with resident Vulkan code on Linux

Build the source compiler on Linux x86-64 with LLVM/Clang 19.1, GNU binutils,
SPIRV-Tools, the Vulkan loader and the Khronos validation layer. From the
checkout root run the following in a fresh build directory.

```bash
./playground/scripts/build_linux_x64.sh
rules=$PWD/scaffolding/examples/shader_compute/indexed/native/Makefile
out=$PWD/build/native-indexed
mkdir -p "$out"
make -C "$out" -j1 -f "$rules" check
```

The two application entries each return the imported `kernels.scatter_words`
from a typed selector. Its `indexed_word_artifact` attribute supplies the
bound accessor and the same `IndexedWordStorage` used for recording. The
ordinary object build selects Linux GNU x86-64 and the Vulkan provider.
The compiler evaluates the selector and compiles the returned declaration.
Set `SDK` to the SPIRV-Tools prefix and `TOWERC` to the source-built driver
if using custom paths. [Draw layout](native/main.tower) · [Alternate layout](native/alternate.tower)

| Executable | Group | Binding | Expected .tower.spirv SHA-256 |
| --- | ---: | ---: | --- |
| linked | 3 | 23 | `975577b098f1afadc35300f793a458c53132dbb4131a501336da3e52c4bc0622` |
| alternate | 1 | 7 | `966a47ee7116a73520a71e0454f9359ec2f482477aaa2bb062c4ec06eeca3613` |

Copy either executable to an empty directory and launch it with packet
argument `a` or `b`. The accessor borrows 644 read-only bytes from the
process image. The provider creates the module synchronously and keeps
the pipeline and descriptor layouts alive through the submission fence.
The app dispatches one invocation, binds the first 16 bytes, compares all
28 bytes with the selected CPU function, and writes `readback.bin`.
The check target also validates the ELF section and compares both complete
packet hashes against the archived CPU results. The standalone package
build and the installed-project replay commands appear above.

## Run the indexed application with resident WGSL

Build the Linux compiler with the published bootstrap and compile the two
ordinary wasm32 applications. Their selectors, CPU oracle call, descriptor
layouts and command recording are shared with the native Vulkan application.
The small backend-specific modules in `native/linked.tower` and
`browser/linked.tower` pass the linked bytes to their respective in-memory
constructors. Vulkan receives SPIR-V with the layout needed for its pipeline.
WebGPU obtains the layout from the generated WGSL and binds the same range
through the selected browser provider.

```bash
root=$PWD
ex=$root/scaffolding/examples/shader_compute/indexed
tc=$root/build/linux_x64/towerc
playground/scripts/build_linux_x64.sh
out=$root/build/browser-indexed
mkdir -p "$out"/{main,alternate}
make -C "$out" -f "$ex/browser/Makefile" TOWERC="$tc"
"$tc" "$ex/cpu.tower" --target x86_64-pc-linux-gnu --library --emit object \
  --foundation "$root/scaffolding/foundation.tower" -o "$out/oracle.o"
clang --sysroot="${SYSROOT:-/}" -no-pie "$out/oracle.o" -o "$out/oracle"
for packet in a b; do "$out/oracle" "$packet" expected > "$out/$packet.cpu"; done
(cd playground && npm ci && npx playwright install chromium-headless-shell)
node "$ex/browser/check.mjs" "$out/main.wasm" 3 23 "$out" "$out/main"
node "$ex/browser/check.mjs" "$out/alternate.wasm" 1 7 "$out" "$out/alternate"
```

On Linux use a working hardware Vulkan ICD and Chromium WebGPU. Set
`CHROMIUM` to a matching executable if needed. Each check captures the
counted Wasm range, compares its text with the actual module descriptor and
locates it in the finished binary. It observes the bind group layout,
single buffer binding, pass group, dispatch, submission, completion and
mapped readback. Both layouts must reproduce all seven CPU words for both
inputs. The browser opens the ordinary graphics host with an empty asset list.
