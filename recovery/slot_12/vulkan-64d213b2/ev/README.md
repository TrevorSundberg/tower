# Single-checkout Vulkan SDK qualification · slot 12

Assignment 64d213b2-4e9e-42e8-bbbe-21e7d4e7f1bf. Review HEAD
`de19116929589d7a9377030b9659e12ec69feaf0`, tree
`22c176daff52f5ef564789e7afdfda59561af862`. The bundle advertises HEAD
and requires only the published SDK commit e42a7e438536cab25e2e1248babfb32e507e92c6.
The Linux recipe is the identical executable blob fe8bcbcb from
6bccf64d78232a5940d621e537d2ecafd938a50d. All public type definitions,
13 provider units, both client modules, and the Win64 build script are
unchanged from the SDK. The diff contains seven files.
The manager owns publication. No push, deployment, CI/worker change,
Draw change or compiler change was made. Slot 11's command-import work
is separate. The initial pull on shared main refused its prior unstaged
readback_v1.md edit. Both local commits are in a detached worktree.
The final pull/rebase against the assigned SDK ref found HEAD up to date.

## Restore the exact source

From the unpacked evidence directory on a Linux x64 host with read access,
use a fresh directory for the following commands.

```bash
set -euo pipefail
e=$PWD
sha256sum --quiet --check SHA256SUMS
t=$(mktemp -d)
git -C "$t" init -q
git -C "$t" fetch --depth=1 https://github.com/TrevorSundberg/tower refs/heads/rendering/vulkan-image-lifecycle-0849da80
test "$(git -C "$t" rev-parse FETCH_HEAD)" = e42a7e438536cab25e2e1248babfb32e507e92c6
git -C "$t" bundle verify "$e/single-tree-vulkan.bundle"
git -C "$t" fetch "$e/single-tree-vulkan.bundle" HEAD
test "$(git -C "$t" rev-parse FETCH_HEAD)" = de19116929589d7a9377030b9659e12ec69feaf0
git -C "$t" checkout -q --detach FETCH_HEAD
cd "$t"
```

The production recipe is scaffolding/library/graphics/vulkan/graphics_so_linux.md.
It works with an installed Linux/Windows SDK. The final test ran its Bash
blocks in order, exporting the restored Git tree without .git. The external
application directory is a direct sibling of that export. The two standalone
objects each contain the two application entries, with only seven undefined
graphics functions. The additional image_smoke translation unit imports both
unmodified modules and builds the executable entry with their bodies.
The final build verified the exact set of nine source dependencies on each
standalone target and rechecked both external source files byte-for-byte.
There are no prior-checkout symlinks or private test inputs to the builds.

Slot 12 used an extracted Debian 12 system toolchain. The packaged towerc,
Foundation, provider and application sources all came from the single export.
env.sh names the original OS tool and ICD paths. provenance/packages.txt and
os-packages.sha256 identify the Debian packages. With the packages installed
system-wide, use /usr/lib/llvm-19/bin on PATH, /usr/lib/x86_64-linux-gnu/libvulkan.so.1,
/usr/x86_64-w64-mingw32, /usr/lib/gcc/x86_64-w64-mingw32/12-posix and the
Windows SDK's x64 loader import library. For a matching full import library
using only public toolchain inputs, the exact alternative on slot 12 was

```bash
curl -fsSL https://raw.githubusercontent.com/KhronosGroup/Vulkan-Loader/v1.3.239/loader/vulkan-1.def -o vulkan-1.def
echo '166014c0b24e6d6b728a05fed1ea4b6a123ed2ac5d98f63f3a176da4e93ed75d  vulkan-1.def' | sha256sum -c
llvm-dlltool -m i386:x86-64 -d vulkan-1.def -l vulkan-1.lib
export VULKAN_IMPORT_LIB="$PWD/vulkan-1.lib"
```

final_from_docs.sh, final/doc-commands.sh and final/build.log show the
literal commands and paths. The only changes to the commands for the
extracted SDK were the Linux loader path and cc's sysroot/GCC/LLD options.
The two libraries, both standalone objects and all three smoke/recording
executables from the first and final exported builds compared identical.
The standard Clang/GNU ld application links also ran (clean/gnu.log).
An early auxiliary GNU ld attempt lacked libm.so.6 in the extracted sysroot;
using the host glibc libm completed that check. The recorded main and recorder
build use LLD for the executable, GNU ld for the DSO. clean/with-consumer.log
is the additional original --with-consumer command with glslangValidator,
MinGW and the full SDK import library. All requested production links passed.

## Receipts

* products/prior.sha256 contains the five complete release digests. From
  products, run `sha256sum -c prior.sha256`. final/products.sha256 also
  identifies the newly linked executables. clean/ordinals gives the verified
  complete 1–16 PE map, clean/exports.elf the same sixteen strings, and
  clean/library.dynamic the SONAME and sole dependency. clean/smoke.pe
  shows six driver imports from vulkan-1.dll and seven public calls from
  tower_graphics.dll. clean/callers.asm, calls.elf and the target maps
  record direct calls and their link origins.
* clean/recording.bindings and cpu-driver.bindings identify the DSO for the
  seven public calls and the executable for all nine driver callbacks. The
  clean CPU executable ran with VK_ICD_FILENAMES=/dev/null. Each of the two
  owners passed ten cases including driver clobbers, bind failures, a
  wide allocation charge and a second retirement. clean/image_smoke.bindings
  and driver.bindings show seven calls to the DSO and nine direct calls to
  the Debian loader on the selected hardware, without recording hooks.
* hardware/device/log, argv.log, smoke.argv and run_device.sh identify the
  exact device, environment and argv. The previous ordinary application
  (SHA-256 117744a7…fe2a, issued from 96620d2c on the Linux topic) took
  no arguments. Reused fixture and compatibility binaries are inputs to
  hardware qualification only. The previous application, 5-shape setup,
  SPIR-V, raw reference, verifier binaries and traces are identified by
  SHA256SUMS. hardware/original-fixture.check checked the historical input
  manifest. All 103,158,144 bytes from the five textures and sixteen reads
  matched the independent SDK reference. hardware/device/pixels.gz is the
  actual guarded capture. lifetime, views.check, images.check, properties
  and binary event streams verify completion and retirement. Both compressed
  loader traces are included. The observed hardware binary sent driver
  calls through its trace hooks; retained-loader.bindings identifies
  forwarding to the actual Linux loader. An initial check for direct
  DSO-to-loader calls in the interposed trace exited 1; check_abi.sh uses
  the two appropriate paths. That check and the hardware checks exited 0.
* compat/sdk-client is the earlier SDK executable. It matched its frozen
  stdout against the fresh library (512 live bytes before bind, zero after
  release, zero validation warnings/errors). The unchanged old ordinary
  consumer's seven bindings are independently captured in application.bindings.
* oracle records a separate raw Vulkan reference run, argv `clear 0`. The
  publicly retrievable rows/oracle blobs on cf53212c match the SDK. The
  a580e70a tree does not contain the rendering fixture. Its literal byte
  contract is reproduced by the later rendering sources. The two rows
  were 112233ff112233ff each with pitch 12, guards intact, fence signaled,
  zero validation callbacks; three short-input controls preserved every
  byte. This raw run is separate from the linked DSO capture.
* Both real-device checks selected the discrete RTX 3090 at 0000:81:00.0,
  UUID cd3d9791fe794e0b3ec29fc16b74d31c, Vulkan 1.3.289, NVIDIA
  565.57.01, physical index 0, graphics family/queue 0/0. Shell scripts record
  full hardware argv including observers and redirections. The offscreen
  executable enabled Khronos synchronization validation; zero warnings/errors.
* clean/build.time records wall/user/system seconds and RSS KiB, one worker,
  default optimization. profile holds three warmed process trials with the
  same recorder and the measured old/new DSO files. Time rows are wall ns,
  user/system µs and peak RSS KiB. No changed runtime implementation or GPU
  timing comparison. sanitizer contains the actual instrumented smoke,
  recorder and hook checks. Linux ASan with leak detection passed both.
  The first hook check incorrectly required a load/store hook in the
  delegating recorder main. record_create contains the verified accesses.
  The twelve thread sanitizer attempts failed before main at the denied
  ADDR_NO_RANDOMIZE request. No native Tower UBSan profile. The release DSO
  and vendor driver are uninstrumented. Neither Wine nor physical Windows
  was run for this assignment.

To replay the retained hardware comparison separately on slot 12 with the
matching ICD/layer installed, set the variables from env.sh for your SDK,
export lib, unpack this packet, and run from its root:

```bash
./run_device.sh /absolute/new-result-directory /absolute/fresh-linux-output-directory
```

This replay expects the recorded RTX UUID and has no device fallback.
