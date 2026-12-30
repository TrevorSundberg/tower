# Indexed dispatch header

`dispatch_header` runs once with workgroup size (1,1,1). Bind the full list of
u32s at group 3, binding 23. The kernel reads word 3, writes the three dispatch
dimensions at words 0 through 2, and leaves the count and tail intact. The
consumer copies 16 bytes from byte zero to its indirect argument buffer. The
fixture puts the destination at byte 8 in a 32-byte buffer, with eight guard
bytes on either side. Each test binds all 256 storage bytes.

Indexed division accepts a checked u32 literal divisor in 1 through 4294967295.
The package command diagnoses zero and runtime divisors before writing either
artifact. Tower traps on division by zero. The supported predicates compare
u32 values with `<`, `<=`, `>` and `>=`. Initialized u32 locals can receive
assignments on either edge. A selected arm can read or write storage, introduce
locals or perform another selection. A return inside a selection is unsupported.

| Fourth word | Output header, including the copied count |
| ---: | --- |
| 0 | 0, 1, 1, 0 |
| 17 | 2, 1, 1, 17 |
| 1048560 | 65535, 1, 1, 1048560 |
| 1048561 | 65535, 2, 1, 1048561 |
| 8294400 | 65535, 8, 1, 8294400 |
| 2147483632 | 65535, 2049, 1, 2147483632 |
| 2147483633 | 0, 1, 1, 2147483633 |

## Build and emit

Use the [Linux development build](../../../../bootstrap/README.md) on Debian
with LLVM 19 and a GNU x86-64 SDK. The Vulkan tool directory must have
`bin/spirv-as`, `bin/spirv-val` and `bin/spirv-dis`. These commands start in
the repository root. Set `TC` to an extracted development compiler to replay
with its adjacent runtime resources.

```bash
set -eu
root=$PWD
S=$root/scaffolding
D=$S/examples/shader_compute/dispatch_header
SDK=${VULKAN_SDK:-/usr}
if test -z "${TC:-}"; then
  bash playground/scripts/build_linux_x64.sh build/header-compiler
  TC=$root/build/header-compiler/towerc
fi
work=$(mktemp -d)
cd "$work"
emit() {
  local src=$1 entry=$2 asset=$3
  local stage=("$D/$src.tower" --emit shader --shader-stage compute --entry "$entry"
    --shader-asset words --indexed-storage 3:23 --providers "$S/library/graphics/providers/catalog.tower" --jobs 1)
  "$TC" "${stage[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$asset.spv"
  "$TC" "${stage[@]}" --target wasm32-unknown-unknown --webidl -o "$asset.wgsl"
}
emit words dispatch_header header
emit controls branch_effect control
for k in header control; do
  "$SDK/bin/spirv-val" --target-env vulkan1.1 "$k.spv"
  "$SDK/bin/spirv-dis" "$k.spv" -o "$k.spvasm"
  cat "$k.spvasm" "$k.wgsl" "$k.spv.manifest" "$k.wgsl.manifest"
done
```

The header has two unsigned quotients, two ordered unsigned comparisons and
two structured selections. The result local receives the chosen arm's value
before the indexed store. The control saves the destination index before
incrementing one of two storage words. It also compares values across the sign
bit, executes nested arms and divides the full-width count by seven.

## Compare completed buffers

Install the native Vulkan loader, synchronization validation layer, and a
hardware ICD. For the browser, run `npm ci` in `playground` and install the
matching Playwright Chromium headless shell. Set `CHROMIUM` for an existing
installation and supply a working X display. From the same shell and work
directory run the following.

```bash
cc=${CC:-clang-19}
"$cc" -O2 -ffunction-sections -fdata-sections -c "$(dirname "$TC")/share/tower/runtime-host-linux-x64.ll" -o runtime.o
objcopy --localize-symbol main runtime.o
for f in cpu vulkan; do
  "$TC" "$D/$f.tower" --library --target x86_64-pc-linux-gnu --jobs 1 \
    --bedrock "$S/bedrock.tower" --foundation "$S/foundation.tower" -o "$f.o"
done
"$cc" -Wl,--gc-sections cpu.o runtime.o -o cpu
"$cc" -Wl,--gc-sections vulkan.o runtime.o -l:libvulkan.so.1 -latomic -o vulkan
for k in header control; do
  for mode in input guest expected; do ./cpu "$k" "$mode" > "$k.$mode"; done
  cmp "$k.guest" "$k.expected"
  VK_LAYER_VALIDATE_SYNC=1 ./vulkan "$k.spv" "$k.input" "$k.vulkan"
  cmp "$k.vulkan" "$k.expected"
  node "$D/webgpu.mjs" "$k.wgsl" "$k.input" "$k.expected" "$k.webgpu"
  cmp "$k.webgpu" "$k.expected"
done
```

The native CPU reference uses a widened numerator, an explicit low-word mask,
a shift, and quotient/remainder rounding. The fixed counts repeat with different
initial storage and indirect guard bytes. Another 128 deterministic full-width
inputs bring each batch to 160. Each backend builds one pipeline and submits
the batch once. Vulkan maps the storage snapshots and guarded argument records
after its fence. WebGPU waits for queue completion and maps the combined
readback. Each comparison covers 46,080 bytes. This fixture has no render target.

## Use the qualified compiler

The [Linux x64 development archive](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/bc743d83-linux-x64.tar.gz)
contains the compiler, the provider catalog, runtime resources and
`development.json` with the build inputs. It uses Debian LLVM 19.1.7.
From the checkout root, extract it into a new directory and check every member.

```bash
pkg=$PWD/distributions/bc743d83-linux-x64.tar.gz
printf '%s  %s\n' 54f726bffc709c0eada5ba315f7ea62acdfdefadba39df3557c1dc3a092065da "$pkg" | sha256sum -c
install_dir=$(mktemp -d)
tar -xzf "$pkg" -C "$install_dir"
(cd "$install_dir/linux-x64" && sha256sum -c SHA256SUMS)
export TC="$install_dir/linux-x64/towerc"
```

For offline shader emission with just the extracted archive and the shader
source, use `$(dirname "$TC")/share/tower/library/graphics/providers/catalog.tower`
as the provider catalog. The package pins the following module and manifest
hashes for the `words` asset name and `dispatch_header` entry.

| Format | Module SHA-256 | Manifest SHA-256 |
| --- | --- | --- |
| SPIR-V | `aca980edbcf272c2d4368f0561928f2d9e36f1cd5e35f469e13ee13155bca9f8` | `a70e46de42c06a7327ca13ec0700526666720751d57da6fc55535f075e3bb0ff` |
| WGSL | `0e370e89aa98b56fbbf70169882de6d34bbbdb2e647ac8120463232aa70631f0` | `60efffee8e80412477bbcac0d59e76846212e4244eeced292d74bb5de50b3025` |

For diagnostic regressions, emit `controls.tower:lesser` and
`controls.tower:quotients` with the same options. Both formats accept a
division-free conditional and the two ends of the supported divisor range.
Repeat each target command with `--entry zero_divisor` or
`--entry runtime_divisor` and the same output path. Each must exit nonzero,
report `indexed u32 division requires a nonzero u32 literal divisor`, and
preserve the accepted module and manifest. The [worker qualification](../../../../docs/temporal-opcode-research-journal.md#dispatch-header-release-and-completed-device-comparisons)
records timings, hardware identities, readback hashes and sanitizer limits.

## Execute the saved Playground project

The [saved compatibility fixture](../../../../playground/tests/fixtures/dispatch-header.zip)
captures a project from the Playground's named-asset API. Its legacy
stage descriptors and compiled WGSL are part of the test input. The editable
shader sources are [words.tower](words.tower) and [controls.tower](controls.tower).
The archive SHA-256 is
`b472930910b19103df40e0b3462be032785a3e802362f53e8515c67b12332924`.
The recorded cache hit requires the matching shader registry and compiler.
Receipt `a59801b1-a23a-4449-b722-909d6c0abb2b` contains the tested
Pages bundle at `9103ddd576c7b532d45b15d5f83352e05dbc79f3` and its replay commands.

On that distribution, use **Open** to load the fixture, turn off automatic
execution and press **Execute**. One
submission runs each entry against the first 16 fixed inputs from the CPU
fixture. Each dispatch binds all 256 storage bytes at 3:23 and copies 16
bytes into a separate 32-byte indirect buffer at offset 8. After queue
completion, the provider maps all 288 bytes of each result. The application
checks them against its Tower calls. The browser replay additionally compares
all 9,216 bytes against the native CPU oracle.

In `controls.tower`, change `count / 7` to `count / 9`. At count 17 the
second output word changes from 2 to 1. Word 7 increments and word 5 keeps
its input value. At count 2147483648 word 5 increments and word 7 stays at
zero. Replacing the divisor with `words[4]` produces a diagnostic on Execute.
Repair the edit and reload to reopen the persisted project.

For the automated editor check, run the native **CPU** build above once
with the checked sources and once with a temporary copy containing the
divide-by-nine edit in both `controls.tower` and the widened control quotient
in `cpu.tower`. Save each CPU program's `header expected` and `control expected`
as `header.expected` and `control.expected` in its own directory. Also save
the stock CPU program's `header input` and `control input` as `header.input`
and `control.input`. With the frozen stage served on loopback, run from the
checkout root using Bash. Supply the two CPU output directories and an empty
evidence directory.

```bash
set -eu
mkdir -p "$evidence"
for stage in header control; do
  head -c $((16 * 288)) "$stock/$stage.input" >> "$evidence/input.bin"
  head -c $((16 * 288)) "$stock/$stage.expected" >> "$evidence/original.cpu"
  head -c $((16 * 288)) "$edited/$stage.expected" >> "$evidence/edited.cpu"
done
check=scaffolding/examples/shader_compute/webgpu_check.mjs
zip=playground/tests/fixtures/dispatch-header.zip
# Serve 9103ddd5 on 4173 and b08e7bee on 4174. Give each run its own receipts.
for arm in matching successor-desktop successor-pixel7; do
  mkdir "$evidence/$arm"
  cp "$evidence"/{input.bin,original.cpu,edited.cpu} "$evidence/$arm/"
done
node "$check" http://127.0.0.1:4173/ "$zip" "$evidence/matching" --dispatch-header
node "$check" http://127.0.0.1:4174/ "$zip" "$evidence/successor-desktop" --dispatch-header successor
node "$check" http://127.0.0.1:4174/ "$zip" "$evidence/successor-pixel7" --dispatch-header successor --pixel-7
```

The stage defaults to `matching`. Each arm verifies the ZIP, deployment manifest,
shader registry and installed LLVM before opening the archive. A successful
rebuild must activate the selected stage's LLVM. A rejected compiler edit must
leave generation 1 and all three hashes active.

| Stage | Pages revision | Shader invocations for original, edit, malformed, runtime divisor, repair, saved reopen, stock restoration |
| --- | --- | --- |
| matching | `9103ddd576c7b532d45b15d5f83352e05dbc79f3` | 0, 2, 2, 2, 2, 2, 0 |
| successor | `b08e7bee61549c9eab80fa592655e395716eeda7` | 2, 2, 2, 2, 2, 2, 2 |

Both bundles require Pages parent `9cdf1b716b9e6d0ca683aea7b6ee2140a9428d84`.
The successor has a different compiler and registry. The original source
and stock restoration therefore recompile both historical modules. On each
stage five successful phases compare 32 maps each with the native CPU oracle.
The two diagnostics must precede GPU module creation and submission. Receipts
include browser and device profile, adapter, compiler invocations, generation,
bindings, dispatches, copy ranges, submissions, completions and raw mappings.

## Open the single checked compute declaration

Open [checked_compute.zip](../../../../playground/tests/fixtures/checked_compute.zip)
on the editor candidate from assignment 432c04a4. Its five authored files are
Tower. [The selector](select.tower) returns the imported `branch_effect`
declaration. The archive's build request specifies the selector, the browser
application target, WebIDL ABI, compute stage and indexed storage at 3:23.
That combination selects WGSL with device entry `main` and workgroup size
1×1×1. [The application](selected_app.tower) dispatches 16 packets and checks
the entire storage and guarded indirect buffers after submission.

Edit `count / 7` to `count / 9` in `controls.tower` and press **Execute**.
Replacing the divisor with `words[4]` gives a compiler diagnostic. Restore the
division by nine to use the previous successful payload. **Save** includes
the last completed payload and the current source, including unfinished edits.
Execution checks the ordered source namespace, selector, target, binding,
compiler digest and code digest before using a cached result. A fresh ZIP
import authenticates code against an installation receipt or invokes the
checked compiler. The browser database can reuse its own successful receipt.
An imported ZIP cannot grant itself that receipt.

For a local stage with the checked-symbol reactor, the following commands
package the project and exercise Open, Execute, Save and reopen. Put the three
original a59801b1 files `input.bin`, `original.cpu` and `edited.cpu` in
`$evidence`. Run from the repository root with the stage served on loopback.
Use `--pinned-compute-symbol` when the stage has the fixture's independently
pinned shader receipt. The queue packet includes the exact staging commands.

```bash
node scaffolding/examples/shader_compute/dispatch_header/saved/package.mjs "$stage" "$evidence/compute.zip"
node scaffolding/examples/shader_compute/webgpu_check.mjs http://127.0.0.1:4324/ \
  "$evidence/compute.zip" "$evidence" --compute-symbol
```

The expected output for each valid run is the final 4,608 bytes of the
corresponding 9,216-byte oracle. They comprise the 16 `branch_effect` packets.
Each mapped packet includes all 256 storage bytes and the 32-byte indirect
buffer with its eight-byte guards on both sides.

## Edit the compute shader on a live WebGPU device

The [live example](live/index.html) opens the Tower application once. Its
selector declares `import dynamic "../controls.tower" as kernel;` and returns
`kernel.branch_effect`. The worker obtains the editable path from the checked
application graph. Each **Compile edit** uploads the observed text to the
compiler VFS and invokes the WebGPU declaration service for the selector.
**Dispatch accepted shader** runs the current generation on 16 guarded packets.
After a diagnostic the accepted revision and pipeline handle are still visible.
**Close session** releases the slot and drains outstanding device work.

Serve the checkout on loopback with a browser compiler built with
`tw_llvm_compute_symbol` at `playground/dist/tower-llvm.wasm.gz`.
Use a reactor built from the reconciled sources. The first edit resolves both
declaration owners from the application, and later edits use the reported
selector module. The historical qualification packet used a named selector. A static HTTP server
suffices for this single-worker example.

```sh
python3 -m http.server 45182 --bind 127.0.0.1
```

Open `http://127.0.0.1:45182/scaffolding/examples/shader_compute/dispatch_header/live/`.
The stock selector divides by 7. Change the divisor to 32, then 9. Enter
`words[1] = );`, compile, and dispatch again before restoring the original
text. Temporal recording is off throughout. The standalone page uses the
checkout's Tower modules and leaves Playground project storage alone.

For the hardware check, install the locked Playground Node dependencies.
Supply a hardware Chromium through `CHROMIUM` and the packet's three CPU
files (`original.cpu`, `div32.cpu`, `edited.cpu`) in the oracle directory.

```sh
dir=scaffolding/examples/shader_compute/dispatch_header/live
node "$dir/check.mjs" "http://127.0.0.1:45182/$dir/" "$oracle_directory" "$output_directory"
```

The check records the actual compiler export calls, worker and device
identities, created and bound pipelines, ordered queue completions and
whole mapped packets. It also forces a device pipeline refusal and closes
the worker with a pipeline request outstanding.
