# Host 12 shader-module SDK qualification

Assignment 7c2e71da-2b40-4166-9c91-c34abd0eb321. The bundle advertises
ff81b83fcbb3622e24e5c48c867ff66077657e38. The bundle requires the assigned
a6a021876a4ea1e6855c52f71ebef76c5de0c1e5 and its existing command ancestor
663437f8594f321a60bd9816db5cfb008a88bfd8. A depth-one fetch of the base
alone omits that ancestor. The replay fetches both. The rendering branch advanced
during the run. Two published upload commits through b52de45a are included
for restoration from that prerequisite. Review b52de45a..HEAD for shader
scope. The implementation is 6f465e271798e2b65e1538380762466a7105778b.
The final commit records the rebuilt combined tree. The manager owns
publication. All compilation and device execution here used host 12.

## Restore and run

Use an authorized Tower repository with the original SDK and oracle refs.
On this x64 Debian worker, the OS SDK under /tmp/tower12/sysroot supplies
LLVM 19.1.7, Clang runtimes, binutils, glibc development objects, the Vulkan
1.3.239 loader, and the Khronos synchronization validation layer. The NVIDIA
driver and hardware are host mounts. The SDK's Debian version/hash inventory
is in provenance. The packet contains the three compiled GLSL controls and
builds them again using glslang 12.0.0 and SPIRV-Tools 2023.1.

From the unpacked archive, with the host SDK available:

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
git -C /home/agent/projects/tower bundle verify "$PWD/typed-shader.bundle"
git bundle list-heads typed-shader.bundle
w=$(mktemp -d)
bash prepare_extra.sh "$w/tools"
export SDK_ROOT=/tmp/tower12/sysroot EXTRA_TOOLS="$w/tools" SHADER_TOOLS="$w/tools/usr/bin"
bash replay.sh /home/agent/projects/tower "$w/replay"
```

For an installed system SDK, set SDK_ROOT=/ and place the LLVM 19 and GNU
tools on PATH. The host-specific hardware recipe in tools.sh selects the
NVIDIA ICD. The application verifies the Vulkan device and refuses a
different Draw feature profile. Replaying the peer's original shaders or
shipping binary requires Draw's inputs. The two-target build instructions
in the source guide also work independently of this packet.

## What to inspect

- app contains the external sources and objects, the sixteen entries in
  each caller depfile, symbol lists, disassembly/relocations, linked ELF/PE
  and the complete library export and import tables. The import-only
  depfiles contain eight files each. No Vulkan driver function or provider
  body enters through a public module. The sole raw application import is
  its own vkDestroyShaderModule. All twelve expected public imports were
  cross-linked, including Win64 shader ordinal 2. Win64 was link-tested.
- baseline contains both provider objects from before the handle move.
  logs/check_abi and logs/abi_rebased compare each to its rebuilt target.
  app/products.sha256 contains the same-tree library and caller digests.
- gpu/common is the external counted fixture. Both arms share its complete
  source, raw Vulkan raster pipeline, count/oracle and fencing. Only app_ops
  and the linker inputs differ. The raw arm speaks the SDK ABI directly.
  The typed arm links the exact app/elf.o. It calls shader create and the
  begin, end-for-submit and asynchronous submit APIs. Image lifecycle and
  blocking finish are linked in the example and unused in this capture.
- logs/{raw,typed}.argv, *.ld.*, *.gdb and gpu/{raw,typed}/link.map locate
  the libraries and calls. logs/public.gdb shows called/result and the
  queue-submit tail jump. logs/{raw,typed}.gdb pair every created and
  destroyed handle and identify a successful wait on the submitted fence
  before mapping. The debugger ran separately from measured samples.
- gpu/raw.bin and gpu/typed.bin match the independently specified oracle
  in gpu/oracle.hex, including all counts, first command records, texels
  and row/outer guards. Their SHA-256 is
  a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6.
  The retained slot-12 pre-import counted captures also matched these bytes.
  Both arms selected a discrete NVIDIA GeForce RTX 3090, 10de:2204,
  Vulkan 1.3.289, driver 565.57.01, device/family/queue 0/0/0.
  No warnings or errors were reported by the enabled validation layer.
  draw14 exited 1 on the Vulkan 1.4 gate. The assets were the repository's
  produce.comp, triangle.vert and color.frag, 438/273/95 words.
- logs/{raw,typed}.{missing,wrong} and logs/clobber.gdb contain the first
  shader failures. The synthetic second create scribbled 0x1234 before
  returning −2. The public return was 1, result −2, owner still null.
  Only the first module was destroyed. logs/vk*.gdb show the injected
  first command failures. None submitted actual work after refusal.
- record, san and logs/sanitize* contain the release and instrumented CPU
  runs, hooks and link maps. Four pthreads ran 64 independent suites each.
  ASan with leak checking passed for the application and shader provider.
  TSan linked after adding libgcc_s and failed during runtime startup on
  all five launches (139, ADDR_NO_RANDOMIZE denied). No TSan execution or
  native Tower UBSan coverage is claimed.
- profile/measured carries wall/user/system seconds, peak KiB and exits
  for each alternating sample. Sample 0 warmed each arm. Compile profiles
  compared equivalent private and SDK declarations at one/four jobs and
  checked identical outputs. GPU runs used one application submission
  thread and one queue. Timing includes setup/validation/teardown. Three
  measured runs gave median wall 0.32 s in both arms. CPU, memory and
  full sample details are in the journal and the timing file.
- oracle and logs/oracle_rebased hold the independent clear fixture's
  pitch, span and short-source refusals. Inputs equal the Git blobs at
  3dd5f11f. The earlier a580e70a predates those files. logs/gpu_build_initial
  retains the failed forwarding-module experiment. Logs preserve early
  sanitizer link errors separately from the completed ASan run.

The initial git pull --rebase in shared main refused its existing edit
to readback_v1.md. All implementation commits, reconciliation and final
checks were made in a detached private worktree. The final pull against
the rendering SDK branch reported up to date. No push or deployment.
