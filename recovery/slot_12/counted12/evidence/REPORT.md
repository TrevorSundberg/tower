# Host 12 counted-draw receipt

Assignment 03fb9339-f3ab-4142-9fb2-ce706b94d307. The original workspace
remains at 9d4f7286 with its pending exact-span documentation edit. The
initial pull refused that dirty checkout. Work took place on local main
in a separate copy. The worker has read access and produced a local handoff.
Rendering owns publication. Slot 11 owns the original command wrapper and
ABI tests. No wrapper change was required.

## Revisions and replay

- Bundle prerequisite cf53212cf8b7299916e98971555e844058a30e61.
- Source dependency 62323bbe30d9674495563e7396a5f8bc22745151 came from
  rendering/indexed-indirect-62323bbe at 87952f72950d8168fc29449d9f0e0bc516e4a7a7.
- The complete frozen wrapper tree was a05f4082884a9dcc5475b05eb601a447ae04d4ec.
- Last implementation commit b4c2fb1ca4429e37f686b36e224192d430645222,
  parent 1f470fd9cf39ade6e59a4c262a6202f3cb753d5c.
- Tested bundle HEAD fb49e79732e41a69a8080acbc39f4a34077d6e53, direct parent
  b4c2fb1ca4429e37f686b36e224192d430645222. HEAD adds the contract and journal.
  The seven commits and real parent chain appear in commits.txt.
- After fetching the bundle into a clean checkout containing its prerequisite,
  recompiling produced identical runner/shader hashes and both adapter logs
  matched byte for byte.

From a separate local copy containing the prerequisite, set packet to the
absolute path of this extracted directory. The normal deployment SDK and
the host-12 SDK both use the public, committed Tower bootstrap.

```bash
set -eu
git bundle verify "$packet/counted.bundle"
git fetch "$packet/counted.bundle" HEAD
git switch --detach FETCH_HEAD
sha256sum -c "$packet/source-sha256.txt"
# On a freshly provisioned Debian host with the same NVIDIA driver mounts:
# bash "$packet/prepare_host.sh"
# apt-get download glslang-tools=12.0.0-2 spirv-tools=2023.1-2 time=1.9-0.2
# Extract the latter packages into a private prefix; see environment.txt for hashes.
source "$packet/host.env"
export PATH=/tmp/counted12/tools/usr/bin:$PATH
export TOWER_SDK_ROOT=/tmp/tower12/sysroot OUT=$(mktemp -d)
bash "$packet/build.sh"
(cd "$OUT" && sha256sum -c "$packet/runner-shaders.sha256" && bash "$packet/run.sh")
(cd "$OUT" && VK_ICD_FILENAMES=/tmp/tower12/lvp.json bash "$packet/run.sh")
```

Run `"$OUT/counted_fixture" draw14` separately for the expected refusal.
From repo root run `bash "$packet/sanitize.sh" address` or
`bash "$packet/sanitize.sh" thread` with OUT set as above.
To isolate address checks, run the instrumented binary with detect_leaks=0
in ASAN_OPTIONS and the clang runtime library directory in LD_LIBRARY_PATH.
The unfiltered run reported 4075 bytes in 14 allocations. Layer-resident
diagnostics, the missing-fragment control and both link maps are included.
TSan could not start. See the journal at HEAD for measurements and limits.

## Evidence

contract.md records the contract, shader hashes, declarations, adapter identities,
verified output and exact compile commands. The pinned public runtime is in
environment.txt. build.log, hardware.log, software.log and strict.log are
the final results. first-hardware.log was an earlier experiment that also
enabled multiDrawIndirect. In the final run only drawIndirectCount and
dynamicRendering were enabled. Missing and wrong shader inputs exit 1 before
submission, with zero validation warnings/errors.

The observed command/count bytes, guarded caller bytes and active pixels
from each final GPU log are in outputs/. Shader GLSL, validated SPIR-V,
the producer disassembly and the tested executable are included. The
software run is a separate reference. Shaderless v1 was rebuilt from its
frozen files before implementation. v1.log includes the CPU row marker,
invalid range checks and the original shaderless image. v1-input-sha256.txt
identifies these reference files. No original Draw C/shader or standalone
compiler-manager CPU fixture was available through the configured reader.

The .time files contain elapsed/user/system seconds, peak KiB RSS,
voluntary and involuntary context switches. Compile samples were sequential
at jobs 1 and 4 on identical frozen source; the two object hashes matched.
Runtime samples interleaved one fresh v1 and one fresh counted process with
warm inputs. Each ran and checked its own outputs. These are process costs.

The default-resource wrapper build failed to resolve the additional library.
With --foundation pointing to the source checkout, it compiled without
edits. The complete consuming build used the latter command. No browser,
additional worker, rental, deployment or external publication was involved.
