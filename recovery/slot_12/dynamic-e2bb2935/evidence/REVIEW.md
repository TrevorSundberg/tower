# Typed Vulkan pipeline dynamic state

Host 12, assignment `e2bb2935-a253-4480-ab02-c0aa029b4f9b`.
Review commit `794dcdb0884dd1c365fd8c44324047c557cff883` has one parent,
`d5b5de138311d0f222e3c8b21c5d2a23cc76e523`, verified at the public
`rendering/vulkan-sdk-64d213b2` ref. The source bundle is incremental
against that parent. The isolated main contains the local commit. The
shared checkout was seven commits ahead with an existing readback guide
edit at entry and exit. The rendering manager owns publication.

## Reproduce the recording boundary

From the unpacked evidence directory, on Linux x86-64 with the SDK,
Clang/LLVM/LLD 19.1.7, binutils 2.40, MinGW x64 GCC 12-posix libraries
and Khronos Vulkan headers 1.3.239, use Bash. The commands below assume
the standard Debian installations. The worker's extracted paths, tool
hashes, package versions and exact executed commands are in the logs.

```bash
set -euo pipefail
packet=$PWD
sha256sum -c SHA256SUMS
work=$(mktemp -d)
export ROOT=$work/src OUT=$work/record
base=d5b5de138311d0f222e3c8b21c5d2a23cc76e523
git init -b main "$ROOT"
git -C "$ROOT" pull --depth=1 --rebase https://github.com/TrevorSundberg/tower "$base"
git -C "$ROOT" bundle verify "$packet/source.bundle"
git -C "$ROOT" pull --ff-only "$packet/source.bundle" main
test "$(git -C "$ROOT" rev-parse HEAD)" = 794dcdb0884dd1c365fd8c44324047c557cff883
(cd "$ROOT/bootstrap/linux-x64" && sha256sum -c --quiet SHA256SUMS)
export TOWER_SDK_ROOT=/ WIN_TOOLS=/ MINGW_COMMON=/usr/share/mingw-w64/include
bash "$packet/recorder.sh"
bash "$packet/sanitize.sh"
```

The Linux recorder runs as part of `recorder.sh`. The same command
cross-compiles the Tower and header translation units and links the
PE32+ AMD64 console executable against the MinGW CRT. The PE imports
KERNEL32 and msvcrt. Its Vulkan symbol is supplied by the recording
test. For an installed 64-bit Wine, run `WINEPREFIX="$work/prefix"
wine64 "$OUT/hud.exe"`. The extracted Wine 8 setup used here is recorded
in `wine.sh` and `wine.log`. Both executions exited zero with
`dynamic state: layout, absent descriptor, viewport/scissor, null and borrowed pNext passed`.
A second clean checkout recovered from the bundle built byte-identical
Linux and Win64 executables and passed the Linux recorder.

Both targets measured the following byte layout, in Khronos field order.

| sType | pNext | flags | dynamicStateCount | pDynamicStates | size | alignment | enum width / stride |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 8 | 16 | 20 | 24 | 32 | 8 | 4 / 4 |

The C11 checks confirm the header's `const VkDynamicState *`, `const void *`
and parent `const VkPipelineDynamicStateCreateInfo *`. Tower checks the
nominal parent pointer, `u32*` array and `void*` chain. Each pointer
is eight bytes. The Tower caller owns the viewport/scissor array and
passes the populated descriptor to its parent by address. The C recorder
checks the actual SDK view, both tags, counts, pointer identity, element
order and zero flags. The chain token is used only for identity.

## Counted consumers and binary compatibility

The `consumers.sh` command ran on the frozen predecessor and candidate
at one and four jobs. `compiler-measurements.tsv` has wall/user/system
seconds and peak RSS in KiB, one process per sample, on the same host.
Each revision's outputs were byte-identical across widths. Whole object
hashes differed between revisions. `compare.sh` compared imports and
re-emitted IR, using LLVM's numeric SSA names and comparing all
instructions after normalizing only source offsets at trap calls.
Each `build/compare/*.sites` contains the full numbered-IR difference,
five offsets increasing by 105. The packet retains the original IR.

`link-counted.sh` linked raw and SDK consumers on both targets using the
existing published graphics binaries. Win64 SDK called the same five DLL
functions at hints 1 through 5. Local verification builds using
`provider-build.sh` matched the existing SO, DLL and import library
byte for byte. Both export lists contained the same sixteen public
names. `provider-inputs.sh` found the changed module in one of thirteen
provider depfiles, for `buffer_upload_record`. No release was packaged.

To repeat the consumer comparisons following the recording check, use
the same shell and an empty work directory for outputs.

```bash
export BASE=$work/base OBJECTS=$work/objects
mkdir -p "$BASE"
git -C "$ROOT" archive "$base" scaffolding bootstrap | tar -x -C "$BASE"
ROOT="$BASE" OUT="$OBJECTS/before" bash "$packet/consumers.sh"
OUT="$OBJECTS/after" bash "$packet/consumers.sh"
OUT="$work/compare" bash "$packet/compare.sh"
export RELEASE=$packet/inputs/release VULKAN_IMPORT_LIB=$packet/inputs/vulkan-1.lib
OUT="$work/providers" bash "$packet/provider-inputs.sh"
OUT="$work/provider-build" bash "$packet/provider-build.sh"
OUT="$work/linked" bash "$packet/link-counted.sh"
RECORDER="$work/record/sdk.x86_64-linux-gnu.o" OUT="$work/negative" bash "$packet/negative.sh"
```

One on-device control ran the Linux counted SDK entry. With the host 12
NVIDIA ICD and validation available, copy `inputs/*.spv` to the linked
output directory and run `OUT="$work/linked" bash "$packet/counted-device.sh"`.
The RTX 3090 used driver 565.57.01, Vulkan 1.3.289, UUID
`cd3d9791fe794e0b3ec29fc16b74d31c`, family/queue 0/0. One submit and
one signaled fence covered both counts. The four pixels in each 2×2 capture
were `112233ff` and `4080bfff`, respectively, and all guards matched.
The 112 bytes extracted from the four actual blocks in `counted-device.log`
are in `counted.112`. Its SHA-256 is
`a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.
This exercises the counted consumer's existing static pipeline.

## Diagnostics and limits

The opaque predecessor rejected `sType`. Injected flags/count reversal
reported offset 20 against SDK 16. Reversing viewport/scissor failed case
1 in the recording call. The check using the short LLVM triple faulted
in ASan shadow setup in main. The full Linux triple selected the Linux
shadow offset and passed ASan including leaks for both units and UBSan
for the C side. The pinned Tower compiler lacks source-level UBSan.
The descriptor adds no shared worker state or allocator. The compiler
timings support no speedup claim.

Initial Wine startup needed the Debian wineserver wrapper resolved to its
64-bit binary. Initial prefix creation printed a missing 32-bit rundll32
message. Wine64 then executed the recorder successfully. The two failed
IR comparisons in the logs preceded SSA renaming and conversion from
text to bitcode. A first provider audit stopped at a transitive import,
which prompted the two scratch library builds. Native Windows, driver
execution of a HUD dynamic pipeline and Draw adoption remain open.
The counted Win64 applications were cross-linked only.
