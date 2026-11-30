# Slot 11 counted Vulkan handoff

Code commit dd2bebe013ebf1b6c6f8ec99c395da15fd0264bc
starts at 4bd679415e655a263062e6da5db33a310b80cf37.
changes.bundle advertises the documentation tip as HEAD. See bundle-head.txt,
bundle-verify.log and bundle-recover.log for its parent requirement and local
fetch verification. RUN-NOTE.md records the tested contract and exact test
commands. The original worker fb49e797 is the immediate parent of 4bd67941.

From this directory, verify every member with `sha256sum -c SHA256SUMS`.
On the native amd64 NVIDIA host, `bash replay-packet.sh` extracts only private
runtime packages, selects the NVIDIA ICD and runs the packaged executable
and three original SPIR-V controls. Set NVIDIA_ICD to a local NVIDIA manifest
if its path differs. The replay compares all 112 bytes with expected.raw.
The archive includes no NVIDIA driver. The device must already be accessible.

For a complete rebuild use the checkout at the advertised HEAD. The scripts
use Bash. The worker used /tmp/gate-4cb0a9d6/{src,evidence,build,sdk,debs}
and the prior /tmp/webgpu-a2de15ed/egl extraction for libEGL. get-packages.sh
and get-vk14.sh fetch specific checksummed packages. setup-link.sh sets the
glibc links in the private sysroot. build.sh final 1 builds shaders, verifies
SPIR-V, compiles Tower and links the fixture. test.sh 1 and test.sh 4 exercise
the 15 predicate tests and four existing indirect buffer tests. Set VULKAN14=1
for run.sh final draw14. get-mesa.sh supplies the isolated CPU refusal driver
for verify-runs.sh. make-oracle.sh supplies the literal raw reference.

strict.log and strict-replay.log are byte-identical. strict.raw comprises
header0 (24 bytes), guarded0 (32), header1 (24), guarded1 (32). test logs,
per-process exit codes, argv captures, independent-info.log, shader and
ELF hashes, and frozen.log identify the inputs. core13.log, loader-refusal.log
and device-refusal.log distinguish a real lower-profile success from the
two strict refusals. layout.sh and layout.gdb record the in-process copy
arguments on the ordinary unoptimized entry point. layout.raw matches
strict.raw. get-gdb.sh restores the debugger for this check.

address-final.log ran the strict hardware capture with detect_leaks=1,
successfully. thread-first-link.log records a missing unwind dependency;
thread.log records the corrected binary's startup failure and thread.exit
is 139. Maps and disassemblies identify the instrumented program and runtime.
measure.log records three interleaved fresh-process core13 samples per
runner. These include device, validation and driver startup. No GPU timing
or speedup is claimed. Historical build failures and the older Debian
vulkaninfo output are retained. independent-info.log and vulkaninfo-loader.log
identify the separate 1.4.313 utility/loader used for corroboration.
