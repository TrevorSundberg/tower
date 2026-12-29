# Checked ALLOCATE compute entry

Tower source `26f7769f701d23a6242a2160d3e6f25af6742c0a` implements the resource interface and entry below. The algorithm follows Draw's shipping WGSL at release `06ea8951355614a640dbd156e695d18447255e31`. Draw's authored CPU input has a separate identity at `36c311c71c7663dbbbf4a02b4991efd2c4ad0f21`. [Typed entry](allocate.tower) · [Draw fixture provenance](../../../../docs/temporal-opcode-research-journal.md#draw-allocate-fixture-identity-and-replay)

```tower
[init(ComputeParameters){push_bytes: 128, uniform_group: 0, uniform_binding: 30,
    storage_group: 0, storage_binding: 1, storage_offset: 0}]
export fn allocate_effect_slot(frame: Frame*, words: u32*): void
```

`Frame` is a nominal record. The scalar members start at bytes 0, 4, 8 and 12. Time uses f32 at byte 4 and generation uses u32 at byte 12. The trailing 28 reserved words complete the 128-byte block. The driver resolves the attribute by its nominal witness, checks the record size and member types, and lowers reads through aliases of the first parameter. Vulkan receives the block through compute push constants starting at byte zero. WebGPU reads a 128-byte uniform buffer at group 0 binding 30. The field offsets used in both modules come from the checked record. Taking a writable field address fails. The profile supports scalar u32 and f32 field reads and fixed u32 array storage for reserved words.

Bind the read/write storage range at an aligned arena base. The ordinary descriptor uses group 0 binding 1 and a member offset of zero. For compact storage set the attribute's binding to 951, set its byte offset to 126626256 and pass `--indexed-storage 0:951`. Include the prefix in the descriptor range. The shader addresses the control member relative to the bound arena. Both targets use a four-byte word stride. Within the 11,200-byte logical block, 128 header words precede 16 records of 120 words each, followed by 752 untouched words. Duration, start time and occupancy are record words 3, 115 and 117. Dispatch one workgroup. The changed path stores logical words 124 then 123. The equal path performs zero external stores.

## Import into an application

The Linux and Wasm applications import the same declaration. This attribute
on the consuming accessor binds a checked function value. The frame type is
inferred from the function signature. The selected producer's
`ComputeParameters` supplies the storage coordinates and parameter layout.

```tower
import tower;
import allocate as kernel;
import library.graphics.compute_parameters;

[parameter_shader(kernel.allocate_effect_slot)]
extern fn allocation_bytes(size: usize*): u8*;
```

The driver installs a read-only byte span in the application image. The native
caller borrows aligned SPIR-V through shader-module creation. The browser
copies the bounded UTF-8 from live guest memory at module creation. The
ordinary CPU function is retained when an application also calls it. The
example uses the producer's `allocation_layout()` for descriptor setup.
Its fixture host supports group zero and a frame-sized push or uniform block.
[Shared import](linked.tower) · [Linux consumer](native.tower) · [Wasm consumer](browser.tower)

From the Tower checkout on Linux x64, use the packaged driver and an SDK
containing SPIRV-Tools. The example uses GNU Make, Clang 19, GNU binutils,
Vulkan with Khronos validation and the repository's Playwright installation.
Set `CHROMIUM` to a hardware-capable Chromium binary. Set `CC`,
`VULKAN_LOADER`, `VK_LAYER_PATH` and `ATOMIC_LIBRARY` for a relocated SDK.
[Development compiler](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-parameter-compute-bf381984-linux-x64.tar.gz) · [96-case replay packet](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/docs/evidence/parameter_compute_bf381984.tar.gz)

```bash
set -euo pipefail
r=$PWD
d=$r/scaffolding/examples/shader_compute/allocation
out=$(mktemp -d)
mkdir "$out/evidence" "$out/app"
tar xzf distributions/tower-parameter-compute-bf381984-linux-x64.tar.gz -C "$out"
tar xzf docs/evidence/parameter_compute_bf381984.tar.gz -C "$out/evidence"
(cd "$out/linux-x64" && sha256sum -c SHA256SUMS)
(cd "$out/evidence" && sha256sum -c SHA256SUMS)
export TC=$out/linux-x64/towerc SDK=${VULKAN_SDK:-/usr}
ref=$out/evidence/reference
make -C "$out/app" -f "$d/Makefile" TOWERC="$TC" CC="${CC:-clang}"
"$out/app/allocation" "$ref/input.bin" "$out/native.bin"
node "$d/webgpu.mjs" "$out/app/allocation.wasm" "$ref/input.bin" "$out/web.bin"
cmp "$ref/expected.bin" "$out/native.bin"
cmp "$ref/expected.bin" "$out/web.bin"
"$d/check_linked.sh" "$ref" "$out/qualification"
```

The qualification changes only the producer layout for compact binding 951,
then changes the age multiplier for the arithmetic edit. It rebuilds via the
depfiles, checks both emitted modules against the independent packet, compares
the edited CPU result and restores both application images. A bad push range
and incompatible byte accessor must fail while the previous products remain
usable. The standalone shader emitter and the caller-supplied shader-file
harness below are independently runnable.

## Emit with the pinned compiler

Use Linux x64 with Debian LLVM 19.1.7 and its dynamic dependencies. For SPIR-V use SPIRV-Tools with `bin/spirv-as`, `bin/spirv-dis` and `bin/spirv-val` below `SDK`. Run these commands from the Tower checkout with this delivery.

```bash
set -euo pipefail
archive=distributions/26f7769f-linux-x64.tar.gz
echo "243ca999fec98c61492daae0fa2463df38ad211cde728a43ed7b0a830a2da9b8  $archive" | sha256sum -c
kit=$(mktemp -d)
tar xzf "$archive" -C "$kit"
(cd "$kit/linux-x64" && sha256sum -c SHA256SUMS)
export TC="$kit/linux-x64/towerc" SDK=${VULKAN_SDK:-/usr}
d=$PWD/scaffolding/examples/shader_compute/allocation
catalog="$kit/linux-x64/share/tower/library/graphics/providers/catalog.tower"
stage=(--emit shader --entry allocate_effect_slot --shader-stage compute --shader-asset words
       --providers "$catalog" --indexed-storage 0:1 --jobs 1 --workgroup-size 1x1x1)
"$TC" "$d/allocate.tower" "${stage[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o allocate.spv
"$SDK/bin/spirv-val" --target-env vulkan1.1 allocate.spv
"$TC" "$d/allocate.tower" "${stage[@]}" --target wasm32-unknown-unknown --webidl -o allocate.wgsl
sha256sum allocate.spv allocate.wgsl
```

The compiler SHA-256 is `796a080e36c3c980b12b80119e93a7f64376a692af2dcf4dddc763bb5bb64b7a`. The development archive includes all 108 checksummed members, the provider catalog, and the build provenance. The ELF uses the standard LLVM 19 library search path. The normal source build uses `bash playground/scripts/build_linux_x64.sh NEW_DIRECTORY`. [Linux x64 development compiler](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/26f7769f-linux-x64.tar.gz)

| Layout or edit | Vulkan 1.1 SPIR-V SHA-256 | Direct WGSL SHA-256 |
| --- | --- | --- |
| Ordinary | `1b6ead2de003c3d511fc41dd9808a2cafd8e534062dcfacb1d2476427d5bed33` | `0a30a0feecd2352ffb63f5f821b2a9f1e5f4dcc66e2098f5f3340d49f150c2c7` |
| Compact | `0a8b97a42e05d314255930ad450f975a9cc1539bc00f3df7c7b8e6bc5889f71e` | `2363d3b6db7e31b730339651fb993daf7e5eec969439f33f34fbd131b5865dd8` |
| Ordinary with multiplier 29 | `9e8e7fd141a90e6acda03dcb84076ffaa2b571a4d52a65fa054ab28864f0d5f3` | `088bbfe7168a301bdde38983f37996614d482d3dc1f5de085a8d65fb3b754d86` |

## Function-valued compute request

The direct-shader SDK built from `65a173e2` and the SDK built from
`0bdcc832` both reject ALLOCATE as a function argument to `gpu_shader`.
The working byte accessor is defined in [linked.tower](linked.tower). The
following fixture tests the requested function-valued API with the real
compute pipeline consumer. Save it as `$out/compute_stage.tower`.

```tower
import tower;
import library.graphics.gpu as gfx;
import {gpu_shader} from library.graphics.direct_shader;
import {allocate_effect_slot} from examples.shader_compute.allocation.allocate;

export fn allocation_pipeline(frame: gfx.GpuFrame*): gfx.GpuComputePipeline* {
    return gfx.gpu_create_compute_pipeline(frame, gpu_shader(frame, allocate_effect_slot));
}
```

From the Tower root at `2821892df1d8f64d8e778adcea8379980fd93e0c`, set
`tc` to the extracted compiler, `SDK` to the SPIRV-Tools prefix, and `out`
to the fixture directory. Run each command separately in Bash.

```bash
s="$PWD/scaffolding"
common=("$out/compute_stage.tower" --library --foundation "$s/foundation.tower"
        --providers "$s/library/graphics/providers/catalog.tower" --jobs 1 --emit llvm)
"$tc" "${common[@]}" --target wasm32-unknown-unknown --webidl -o "$out/web.ll"
"$tc" "${common[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$out/native.ll"
```

Both commands with the `65a173e2` kit exited 1 at `allocate.tower:27:1`
with `A direct shader requires one vertex or fragment stage attribute`.
In the linked bound-color application, changing only the function argument
to the annotated vertex compiled on both targets. The existing ALLOCATE
accessor embedded 2,788 bytes of SPIR-V and 1,774 bytes of WGSL there.
Rendering assignment `3363eebf-b93a-4c75-b3be-5bffae5ef2b5` tracks
the direct declaration and its use in a compute pipeline on each provider.
[Direct-shader SDK and installation](../../playground_vertex_color/README.md)

## Replay and inspect

Use LLVM FileCheck on PATH, Clang 19, Vulkan with synchronization validation, and the repository's Chromium/Playwright installation in `playground/node_modules`. Run the following in the same shell. Set `CC`, `VULKAN_LOADER`, `ATOMIC_LIBRARY` and `TOWER_SYSROOT` for a relocated native SDK.

```bash
export PATH=/usr/lib/llvm-19/bin:$PATH
"$d/check.sh" "$kit/replay"
"$d/diagnostics.sh" "$kit/negative"
```

The replay compares both modules at one and four frontend workers, validates all three SPIR-V modules and checks their store instructions and the WGSL branches. The device harnesses retain resources through the queue completion or fence, then compare the mapped storage and guards. Output includes the selected adapters and drivers. The independent packet expectations cover every slot. Ordinary and compact returned the guarded stream SHA-256 `555892fc97457b6bededa2e616460ae6b0c951a6ae6ddede86992b11d9c24b7a` for the 96 local cases. The positive source edit returned `232235775a39a5c0641d07704f7f4e385b46c05762130b17d437b8223d1366aa` on CPU, Vulkan and WebGPU. [Tower cases](cases.tower) · [Store checks](stores.check)

For Draw's fixture, pass `allocate-cases.bin` as the second argument to `check.sh`. The runner checks Draw's SHA-256 for its local copy before compiling. Tower reads the records in file order and writes the following streams. The runner checks each against Draw's receipt before scoring the CPU or GPU results.

Draw publisher `24a11cc3` sealed the ordered fixture in `allocation-vectors.tar.gz`
(SHA-256 `9ef2b94dc0f2cac1f04d961f7485e83291aa879e1debb771d610e1c26ab4b7f7`).
For regeneration from a Draw checkout, set `DRAW` to its absolute path and
build `allocation.wasm` with the pinned host recipe. In a scratch directory
containing that Wasm, the commands below retain the original oracle's assertions
and save the guarded input and two expected words immediately before each call.
[Draw host build recipe](https://github.com/TrevorSundberg/draw/blob/b4113b817800b576ba4dae93d2e9b79a2365335c/journals/2026-12-02-124.md)

```bash
set -euo pipefail
git -C "$DRAW" show b4113b817800b576ba4dae93d2e9b79a2365335c:tests/shaders/effect-slot-allocation.mjs > oracle.mjs
sha256sum -c <<'HASHES'
e39584b617fd84b5310b922939536e72121e3d2cf16894caa8f459260946d7fb  allocation.wasm
5c53fc3e8795dba72acf6f54a3240879faef098280ac7c26d2ff5104108a082f  oracle.mjs
HASHES
awk 'BEGIN { print "import {writeFileSync} from \"node:fs\";" }
     /allocate_effect_slot\(frame,control\);/ {
       print "  writeFileSync(3, bytes.subarray(base,end));"
       print "  writeFileSync(3, wanted.subarray(control-base+492,control-base+500));"
     }
     { print }' oracle.mjs > emit.mjs
node emit.mjs allocation.wasm 3>allocate-cases.bin
echo 'a9f2342d38fb0ce4db3fc8ace432ad3a1773a8ad3b78d5d2bb6a753f3c06a216  allocate-cases.bin' | sha256sum -c
```

| File or stream | Bytes over 336 cases | SHA-256 supplied by Draw |
| --- | ---: | --- |
| Complete fixture, including the expected words | 3,841,152 | `a9f2342d38fb0ce4db3fc8ace432ad3a1773a8ad3b78d5d2bb6a753f3c06a216` |
| Frame followed by control | 3,806,208 | `0428fbb0f96fa5c855cf01a625055bf2fee2c556abb20c8f431347267067c503` |
| Guarded inputs | 3,838,464 | `d816545a1a38aabad8ec1ddcf3980439458eb031725fb220392666b7b190823d` |
| Guarded expected outputs | 3,838,464 | `5ac79aa9b91fe7082d85b2f75c5b40ba9a2c0ea59ab29b5908cef5c8173a8093` |

Each 11,432-byte record has guard, frame, guard, control and guard in byte ranges [0,32), [32,160), [160,192), [192,11392) and [11392,11424). The last eight bytes hold the expected slot and generation as little-endian u32 values. Only the expected-output pass copies them to window bytes 684 and 688. The browser receives packed 11,424-byte input windows and hashes the mapped staging buffer before dispatch. Vulkan pushes the frame and uploads the guarded logical control.

| Address origin | Generation store | Slot store |
| --- | ---: | ---: |
| Logical control start, in words | 124 | 123 |
| Ordinary descriptor base, in bytes | 496 | 492 |
| Compact descriptor base, in bytes | 126,626,752 | 126,626,748 |

The device receipts record the bound arena base separately. Add it once to the descriptor-relative offsets to obtain allocation-relative addresses. The equal-generation branch skips both stores. Draw owns island integration and the game-device comparison. The published candidate runs used local cases.

Draw's stock RTX 5070 Ti comparison (NVIDIA 595.91.07) covers native Vulkan with a 128-byte frame push range and both WebGPU layouts. Draw reports full guarded output `5ac79aa9…` for the 336 directed and seeded cases and `2f0cb6d6…` for 22 captured island cases. PREP reads the selected slot from logical control word 123, byte 492. The journal gives both full digests and the receipt. [Draw's stock readbacks](../../../../docs/temporal-opcode-research-journal.md#draw-stock-allocate-readbacks-on-rtx-5070-ti)
