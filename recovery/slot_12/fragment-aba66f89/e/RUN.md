# Replay on Linux x64

The bounded source.bundle requires Tower 54587a7a. Use a clean isolated main.
The two assigned inputs in inputs/manifest.json supply the rc-source.bundle
over a580e70a and the preceding source.bundle over 4208fcb6. Verify the
archive and individual member SHA-256 values before extracting. The prior
Linux kit provides the existing editable window, LLVM libraries, spirv-as
and spirv-val. Source revision cf554cf2 identifies that window.

Set PACKET to this extracted evidence directory, KIT to a writable extraction
of the supplied window kit, and run from the Tower repository root. The first
command verifies the packet. A fresh release build uses the repository's
checked-in Linux x64 compiler and its verified resources, with CMake, Ninja,
Clang and LLVM 19.

```sh
(cd "$PACKET" && sha256sum -c --quiet SHA256SUMS)
git bundle verify "$PACKET/source.bundle"
git pull --ff-only "$PACKET/source.bundle" main
TOWER_BUILD_JOBS=1 bash playground/scripts/build-native.sh
export TOWERC="$PWD/build/native/towerc"
export LD_LIBRARY_PATH="$KIT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export PATH="$KIT/bin:$PATH"
EX="$PWD/scaffolding/examples/shader_fragment"
"$KIT/rebuild_shader" vertex
for tag in original edited unsigned; do
  cp "$PACKET/gpu/$tag.tower" "$KIT/color.tower" || exit 1
  "$KIT/rebuild_shader" fragment || exit 1
  spirv-val --target-env vulkan1.1 "$KIT/color.spv" || exit 1
  cmp "$KIT/color.spv" "$PACKET/gpu/$tag-modules/sh9" || exit 1
  "$KIT/open_fragment" --frames 360 || exit 1
done
```

Resize from 720×450 to 511×293 during each launch. The source README gives
the exact CPU oracle build and rejection-suite invocation. For an SDK without
the host's default native linker paths, pass `--sysroot /path/to/sdk` in the
CPU link step as in commands/prepare.sh. The packet also contains the normal
Linux development compiler and its matching share/tower directory. Set
TOWERC to "$PACKET/driver/towerc" to use it with the kit.

commands/ contains the executed shell orchestration for the assigned worker.
Paths correspond to the slot's isolated checkout, SDK, window tooling and
display. To reproduce the SDK at those paths, run commands/sdk-restore.sh
from a copy of this directory at /tmp/fragment-aba66f89/e. The script checks
the 169 Debian archives before extraction. The build uses PRoot, a fresh
cache per configuration, and one outer job. commands/prepare.sh uses the
same exact source file for SPIR-V and the linked native CPU executable.
commands/window.sh captures both surfaces and asserts the complete trace.
commands/verify.sh repeats all RGB, artifact and boundary checks offline.
The program examples and the functional CLI suite are Tower.

The small and larger timings use commands/perf.sh before and normal, followed
by commands/perf-diagonal.sh. commands/instrument.sh and
commands/inspect-instrumentation.sh accept address or thread. Each selected
stock target exercises the ordinary CLI at jobs 1 and 4 and records process
startup separately. Clean source and build validation, semantic diagnostics,
tool errors and the bounded output hashes are in checks/.

The supplied driver/guest-host-library.o is the normal build's runtime
object for the CPU oracle link. The SPIR-V target uses no guest object.
