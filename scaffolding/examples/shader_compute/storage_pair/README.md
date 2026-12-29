# Checked storage parameters for compute

`WordStoragePair` binds the function's first and second pointer parameters in declaration order. Both descriptors expose read/write storage with four-byte word stride. The shader may use a descriptor solely for loads, as Draw does for control at group 0 binding 1. The command buffer uses group 1 binding 2. The device entry is `main`, workgroup size 1×1×1. Dispatch once, with sufficient storage for all accessed indices. The caller owns the bindings, pipeline and buffers through completion.

```tower
import tower;
import library.graphics.compute_parameters;

[init(WordStoragePair){first_group: 0, first_binding: 1, second_group: 1, second_binding: 2}]
export fn finalize_particle_commands(control: u32*, commands: u32*): void
```

Use the ordinary shader packager and pass the first parameter's coordinate to `--indexed-storage`. The checked attribute supplies the second coordinate. The manifest's `layout` describes parameter 0 and `parameter1` describes parameter 1. Repeated binding numbers across groups are supported. An exact coordinate collision, mismatched CLI coordinate, incorrect arity or incompatible pointee fails compilation. Single-buffer packages retain their existing interface and manifest.

The [word entry](words.tower) reads three control counts, compacts up to 32 commands in slot/emitter order and preserves inactive destination rows. Saved addresses retain their original storage parameter. A parameter can also point to a word-layout record of u32 fields, nested records and fixed arrays. Field offsets and element strides come from the checked Tower types.

## Use the precompiled Draw particle shader

The [offline shader ZIP](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-particle-final-fed9d073-shaders.zip) contains the two ordinary outputs for Draw's `PARTICLE_FINAL` from compiler `fed9d073`. Use `structured.wgsl` for WebGPU or `structured.spv` for Vulkan 1.1. Both expose compute entry `main` with control at group 0 binding 1 and commands at group 1 binding 2. Each output has its original compiler manifest. Draw generates its compact layout separately.

For offline reuse, match the exact source bytes against `INPUTS.sha256`. The first hash identifies Draw's authored `tower/shaders/particle_draw_list.tower` at `1af01d1635a23edc1ee268f2c86a701e63ff51d9`. The second identifies `structured.tower` after [check.sh](check.sh) adds the import and binding attribute. Both source digests use LF line endings. Recompile when the source or binding contract changes.

From the Tower root on Windows, verify the archive before extracting to a fresh directory.

```powershell
$zip = 'distributions/tower-particle-final-fed9d073-shaders.zip'
if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne 'adc6c1e78ab3acb932ac908fc294c213fa720af754cf2e10c73e8d7cdb2f1904') {
    throw 'PARTICLE_FINAL shader ZIP checksum mismatch'
}
Expand-Archive -LiteralPath $zip -DestinationPath 'particle-final'
```

## Build and inspect

Use Linux x86-64 with LLVM 19.1 and SPIRV-Tools. Run from the repository root in Bash.

```bash
set -euo pipefail
kit=$(mktemp -d)
archive=distributions/tower-storage-pair-fed9d073-linux-x64.tar.gz
echo "78928426ac6fa49cdad29ae060a4e992f0db53a2e895ea6cb6243790b6bb1c5e  $archive" | sha256sum -c
tar xzf "$archive" -C "$kit"
(cd "$kit" && sha256sum -c --quiet SHA256SUMS)
export TC="$kit/compiler/towerc" SDK=${VULKAN_SDK:-/usr}
d=$PWD/scaffolding/examples/shader_compute/storage_pair
stage=("$d/words.tower" --emit shader --shader-stage compute --entry finalize_particle_commands
       --providers "$kit/compiler/share/tower/library/graphics/providers/catalog.tower"
       --workgroup-size 1x1x1 --shader-asset words --indexed-storage 0:1 --jobs 1)
"$TC" "${stage[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$kit/words.spv"
"$SDK/bin/spirv-val" --target-env vulkan1.1 "$kit/words.spv"
"$TC" "${stage[@]}" --target wasm32-unknown-unknown --webidl -o "$kit/words.wgsl"
cat "$kit/words.wgsl.manifest"
```

The development kit was built from `fed9d073d80e060c250adaaa8a3b84a4ad938d17` with the checked-in bootstrap. Its compiler SHA-256 is `579e0034be7c1e6ed88c97da1d72e2168f194be2ac78ac1e7982958435c109ed`. The following commands recover the exact source from a full checkout of this main revision. The [halo source bundle](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-halo-0fc04d68-source.bundle) supplies the shared water-mip ancestor. The [storage pair source bundle](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-storage-pair-fed9d073-source.bundle) then supplies the remaining compiler changes.

```bash
set -euo pipefail
halo=distributions/tower-halo-0fc04d68-source.bundle
pair=distributions/tower-storage-pair-fed9d073-source.bundle
echo "e0e73f0aee5167a71778edb99b13361ea486329c65fa4be2d87f1616baf8f715  $halo" | sha256sum -c
echo "96485a64e00e6130e42ce228c1e4852b37c78cbefec9410b49b3076296d5219c  $pair" | sha256sum -c
git bundle verify "$halo"
git fetch "./$halo" refs/kinmen/verified-halo/compiler:refs/kinmen/verified-halo/compiler
git bundle verify "$pair"
git fetch "./$pair" refs/kinmen/verified-storage-pair/compiler:refs/kinmen/verified-storage-pair/compiler
test "$(git rev-parse FETCH_HEAD)" = fed9d073d80e060c250adaaa8a3b84a4ad938d17
src=$(mktemp -d)
git worktree add --detach "$src" FETCH_HEAD
(cd "$src" && bash playground/scripts/build_linux_x64.sh "$src/build/paired-sdk")
```

[Pinned development kit](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-storage-pair-fed9d073-linux-x64.tar.gz)

## Reproduce the 196-case comparison

Use an authorized Draw checkout with revision `1af01d1635a23edc1ee268f2c86a701e63ff51d9`. Install the Vulkan loader and validation layer, Clang/LLD 19 with Wasm support, binutils, Node, and the Playground's Playwright and Chromium dependencies. Set `CHROMIUM` to select a browser executable. The following commands check the source hashes before running. Use the recovered compiler checkout for the native harness and its matching library sources. Install the locked Playground dependencies in that checkout before the browser run. The test applies the binding attribute to Draw's published `finalize_particle_commands(controlWords: u32*, commands: ParticleCommandBuffer*): void` and retains its body.

```bash
published_receipt="$d/receipt.sha256"
d="$src/scaffolding/examples/shader_compute/storage_pair"
ref=1af01d1635a23edc1ee268f2c86a701e63ff51d9
git -C "$DRAW_TREE" show "$ref:tower/shaders/particle_draw_list.tower" >"$kit/draw.tower"
git -C "$DRAW_TREE" show "$ref:tests/shaders/particle-draw-list.mjs" >"$kit/oracle.mjs"
"$d/check.sh" "$kit/draw.tower" "$kit/oracle.mjs" "$kit/replay"
```

| Candidate source | Vulkan 1.1 SPIR-V SHA-256 | Direct WGSL SHA-256 |
| --- | --- | --- |
| Word pointers | `170cf1b55c91c1722836ee2da5c5d8193412e98ca6e3303d714bee9674f5d39a` | `7cbec2a79edb221110c5febdfeacc8374cc243d8e06c1cb1a9f0afd7078816c6` |
| Draw body and record pointer | `17660dec5a802bd9790c9dd4696383a5fa5659a35cda099a2be1d343c109e6bd` | `a37abdc9ffbb2788f0e51708d6f9219f0b319b979083b3fcc1f298fbb34cdc38` |

The two device harnesses upload each 11,200-byte control span and 3,624-byte command span with 32 bytes of guard data on either side. They compare every byte after the Vulkan fence or WebGPU queue completion and mapping. Cases include empty/full masks, single enables and disables, seeded masks, and division boundaries around 24. The count at word 896 and the dispatch triples at 897–905 are part of the comparison. Reusing binding 1 in both groups and swapping the parameter order/coordinates preserve the stock result. Editing the body to write 1025 at the dispatch X coordinate changes the result for the same inputs. The stock oracle rejects that shader.

Draw owns the compact projection (g0/b951, byte bases 126626256 and 126637456), scene integration and island measurements. This compiler emits the ordinary two-descriptor form. The checkout's detailed hardware, regression and sanitizer results are in the [rendering journal](../../../../docs/temporal-opcode-research-journal.md#two-word-addressable-storage-parameters-on-linux-host-9).

For the pinned compiler and fixture, run `(cd "$kit/replay" && sha256sum -c "$published_receipt")` to compare source, packages, manifests and all ten device streams against the [worker receipt](receipt.sha256).

## Check the ordinary compiler

Build the current driver from the repository root. The package check covers
the word-pointer source, cross-group binding reuse, swapped parameters,
the 1025 edit, one and four jobs, and rejection with the last output intact.
The [Tower record fixture](record.tower) exercises nested record and array offsets
and reproduces the published structured particle shader on both targets.
The check compares each module and manifest against `receipt.sha256`.
To include the original structured entry, append the absolute path to the
annotated `structured.tower` from the worker receipt.

```bash
set -eu
out=$(mktemp -d)
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TC="$out/compiler/towerc" SDK=${VULKAN_SDK:-/usr}
bash scaffolding/examples/shader_compute/storage_pair/check.sh --packages "$out/packages"
```

## Run the linked particle application

Both builds select the imported `finalize_particle_commands` at compile time. The
indexed selector takes the control coordinate from `particle_layout()`, the
same value used by the producer's `WordStoragePair` attribute and the host
bindings. Parameter order is control at g0/b1 and commands at g1/b2. Vulkan
takes the immutable SPIR-V span from the ELF. WebGPU creates a shader module
on the caller's device from the linked Wasm span. The native application also
calls the imported function directly on the original input after GPU readback.
[Producer](record.tower) · [Selector](linked.tower) · [Linux](native.tower) · [WebGPU](browser.tower)

The two storage ranges have 11,200 and 3,624 logical bytes. Each has a 32-byte
prefix and suffix. One dispatch per case uses one invocation. Both resources
and their pipeline live through submission. Vulkan waits for its fence and
maps the snapshot with the selected memory visibility policy. WebGPU awaits
queue completion and maps the readback buffer. Each comparison covers all
14,952 bytes per case, including inactive records and padding.

From the repository root on Linux x64, use Clang/LLVM 19, GNU Make and ld,
binutils, GDB, SPIRV-Tools, the Vulkan loader and validation layer, and the
Playground's installed Playwright and WebGPU-capable Chromium. Set `SDK` to
the SPIRV-Tools prefix and `CHROMIUM` to the browser executable if needed.
The replay archive contains the seven checksummed b176663d inputs. The
development compiler and the streams are available from this Tower checkout.

```bash
set -euo pipefail
out=$(mktemp -d)
d=$PWD/scaffolding/examples/shader_compute/storage_pair
kit=distributions/tower-array-mip-webgpu-5c166149-linux-x64.tar.gz
cases=distributions/tower-storage-pair-b176663d-replay.tar.xz
echo "3e052d052ad7939990500dd2fd3d1ff8ce5451c089afc304fa1b167700029ca7  $kit" | sha256sum -c
echo "c7c19b0ce029cecf666e0cb2b043e4cc052bcc0aa4c745b89fbc9d14b64b9f79  $cases" | sha256sum -c
tar xzf "$kit" -C "$out"
(cd "$out/linux-x64" && sha256sum --quiet -c SHA256SUMS)
mkdir "$out/replay"
tar xJf "$cases" -C "$out/replay"
export TOWERC="$out/linux-x64/towerc" SDK=${SDK:-/usr}
bash "$d/check_linked.sh" "$out/replay" "$out/results"
```

For a single application build and run with those inputs, use the same shell.

```bash
mkdir "$out/build" "$out/work"
make -C "$out/build" -f "$d/Makefile"
(cd "$out/work" && "$out/build/particle" "$out/replay/original/input.bin" "$out/vulkan.bin" "$out/cpu.bin")
cmp "$out/vulkan.bin" "$out/replay/original/expected.bin"
cmp "$out/cpu.bin" "$out/vulkan.bin"
(cd "$out/work" && node "$d/webgpu.mjs" "$out/build/particle.wasm" "$out/replay/original/input.bin" \
    "$out/replay/original/expected.bin" "$out/webgpu.bin")
```

On host 12, the stock and restored CPU, Vulkan and WebGPU results all matched
`06cc9acd13b991318d525d66e34d96497f4c6ed72c2f4a58d1c23b5c2ed6777f`.
Editing dispatch X to 1025 produced
`b9e86f8c663c4c7d00e604988b4e3079fa833ae131d3a5084b3a623acf04767b` on all
three paths. A descriptor collision failed both builds and preserved the
accepted artifacts. The check saves the provider bytes, target images,
depfiles, device logs and mapped streams outside the empty working directory.
The earlier file-driven Vulkan and WGSL command lines are documented above.
