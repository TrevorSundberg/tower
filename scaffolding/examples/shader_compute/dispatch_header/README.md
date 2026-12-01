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

The [Linux x64 development archive](../../../../distributions/bc743d83-linux-x64.tar.gz)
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
