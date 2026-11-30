# Win64 image-format consumer replay

Host 11, job 24c4d39f-e28e-4e49-8b5e-8a17d61327bd. Tested HEAD and
refs/jobs/24c4d39f-e28e-4e49-8b5e-8a17d61327bd both name
45944492c11079f44e0c896ba006f5b06b8de813. The incremental bundle requires
the assigned public base 8c55c0bc7ed7d4a155a4a03bb91536ee6bde3bed and
includes the concurrent README receipt at 3b94687b. From a checkout with
that base, fetch the bundle's HEAD and check out FETCH_HEAD. The final
test used a separate repository populated from only the prerequisite and
this actual bundle. Git status there was clean before and after the run.

## Reproduce

On a Debian Linux x64 host with LLVM/LLD 19, MinGW-w64 x64 GCC/CRT, Vulkan
headers and a functional Win64 Wine prefix, run from the repository root:

```bash
export PATH="/usr/lib/llvm-19/bin:/usr/lib/wine:$PATH"
export MINGW_SYSROOT=/usr/x86_64-w64-mingw32
export MINGW_GCC_LIB="$(dirname "$(x86_64-w64-mingw32-gcc -print-libgcc-file-name)")"
export VULKAN_INCLUDE=/usr/include
check=scaffolding/library/graphics/vulkan/osd_checks/check_preflight.sh
"$check" "$(mktemp -d)/sdk"
```

Append an external C source defining tower_vk_image_format_preflight_v1
to run and compare the external provider. To reproduce the external transport
control without a provider checkout, include the existing SDK function
under the public symbol (also see replay_control.c):

```bash
d=$(mktemp -d)
printf '#define osd_check_preflight tower_vk_image_format_preflight_v1\n#include "%s/%s/preflight_sdk.c"\n' \
  "$PWD" "$(dirname "$check")" > "$d/transport.c"
"$check" "$d/compare" "$d/transport.c"
```

The exact package paths on host 11 are in host.env. Wine 8 ran from a
relocated Debian package tree. Init with an empty prefix missed zlib1.dll
and the first PE launch exited 53. A fresh x64 prefix with the target
package's zlib1.dll copied to drive_c/windows/system32 before
`WINEDEBUG=-all wine64 wineboot -u` ran both PEs. The Win32 syswow64
helper diagnostic from the 64-bit-only Wine installation is in logs/init.log.

## ABI evidence

The SDK PE imported observer registration and vkGetPhysicalDeviceImageFormatProperties
from the freshly built vulkan-1.dll. The external PE imported the public C
function from preflight_provider.dll. Its provider imported the query from
the same recording DLL as the executable's registration. The final COFF
symbol owners, import/export tables, native Wine load paths and LLD maps
are in logs/final-symbols.txt and abi/. The new SDK recording PE and
external C transport PE each exited 0 with 28 queries, one per row. Their
5,277-byte outputs have SHA-256
4dae8702be561d826041176fcd6996c0285bf6304843799d561d83c5a7564419.
No path or newline substitutions were needed.

Both zero-width calls reached the driver. The successful query published
limits and false; the clobbered −11 error preserved both output canaries.
+5 and −1000001004 propagated exactly. The 4294967296 and UINT64_MAX
rows retained all 64 bits, with both support decisions for UINT64_MAX.
All successful rows passed the C observer's input/output guard checks.
A control forcing VK_SUCCESS on a failed external query exited 4 at the
third row, as did the wrapper. Its SDK baseline exited 0.

The pre-rebase implementation e06d9ef3d0baee608fac80d1eab7d7e22315a7d2
ran from a separate shallow checkout with strace -f -qq -e trace=%file -s 512.
frozen/build.files and the empty prior-path-matches show that the trace
contains no 2b729d40 or evidence directory path. We froze the product
and row hashes before opening that archive. Only its manifest plus the SDK
recording rows and exits from original/clean were extracted for comparison.
Verify the selected archived members with (cd frozen && sha256sum -c selected.sha256).
logs/oracle.log records all four checks and both byte comparisons.
The final bundle-based replay repeated the default command and both arms.
Commands and statuses are in logs/ and abi/.

The production DLL and import library were separately regenerated using
scaffolding/library/graphics/vulkan/build_graphics_dll.sh. Both matched
the ordinal-11 release byte for byte. release/eleven.tables contains all
imports and the eleven named ordinals. Linking the new C client to that
import library failed solely on the missing public preflight function.

The earlier SDK device PE ran on the Quadro with ordinal-11 create. Its
two prospective hint-12 PEs were linked against a contract import fixture.
This job ran the new recording PEs on Wine with one caller, without GPU
dispatch. The external C test DLL includes the original SDK function.
No reviewed slot-12 provider ref had been delivered for this handoff.
The real release link, frozen external device/recording PE replay,
rejection traces, five supported queries, lifecycle and guarded GPU stream,
eleven-entry client regression runs, production costs and sanitizers
remain open for ordinal 12. Physical Windows remains untested.

Host CPU, quota, affinity, GPU inventory, versions, flags and source
hashes are in logs/inputs.txt and logs/final-compare.log. This job
measures ABI and behavior only. Bundle and raw evidence stay with the
rendering manager for review.
