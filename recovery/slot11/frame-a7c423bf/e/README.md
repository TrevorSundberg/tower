# Host 11 Win64 Tower frame operations

Assignment `a7c423bf-a745-48b0-86ee-734279f112b0`. Review tip
`c40dae39ead5aa316d917010ce2ab2220999a39d` on the counted-C publication
`7f7bf7df70652ed32f4f0b416cddeef14964267f`. The bundle contains the
frozen OSD history through `42aaa217`. Its prerequisite list includes
`ea062c4b`, the parent of the published base. The branch's journal section
“Win64 frame operations in the counted graphics DLL” records the results,
measurements and remaining platform coverage. This is a local handoff.

## Replay from the extracted directory

On Linux x86-64 with the same NVIDIA ICD, Bash, git, curl, dpkg-deb,
coreutils, ripgrep, xauth, mcookie and system libraries, run the following.
The Tower reader needs the counted-C base plus the registered `960c855a`
and `ea6ce027` fixture inputs. Use a fresh unused absolute directory for D.

```sh
sha256sum --quiet -c SHA256SUMS
EVIDENCE="$PWD" READER=/path/to/tower D=/tmp/fresh-frame-replay bash replay.sh
```

The script downloads the public packages listed by digest in packages.txt,
creates a private X display and Wine prefix, and builds shaders, runtime
objects, import libraries, DLLs and both PE callers. PREPARED_SDK can name an
already extracted copy of those packages. It compares whole release binaries,
runs the CPU recording matrices, checks GPU content against independent oracles,
and checks the Wine call sequence. The checked-in release command is
`scaffolding/library/graphics/vulkan/build_graphics_dll.sh "$PWD/out" --with-consumer`
with the SDK variables in graphics_dll_windows.md. bin contains the actual
release and tests; bin/sim contains the isolated recording Vulkan DLL.
Use the normal Vulkan loader for GPU execution.

## Results and files

- release.pe, old.pe, provider-symbols.txt, caller.pe, direct.pe, linked.pe,
  bin/*.map and runtime-ids.txt identify the actual target, loader, runtime,
  device and symbols. The standalone C event sample imports four operations.
  The larger application uses an ordinary C main and C calls to all five
  exports with Tower-owned offscreen fixture setup. The direct control uses
  a separate C link directly to Vulkan with the same fixture object.
- raw.raw and external.raw contain the three guarded readbacks in logical
  count order. staging-{direct,linked,oracle}.raw contain the 240 GPU staging
  bytes in physical order. expected.sh and physical.sh construct the two
  independent expected byte streams. Each trace records a single fresh begin
  and two later resets on the same primary. Inspect trace-{linked,direct}.calls,
  trace-gate.err and the gated logs. raw-gate/linked-gate use the real loader.
- begin.log and frame.log show signed result and order controls with poisoned
  outputs, host pointer identity and guards. Their stderr identifies both DLLs.
  osd.log matches the registered 38-case matrix. cpu.log contains the original
  short pitch, span, source and guarded row-copy controls. Commands are in
  controls.sh and cpu.sh. compatibility.sh checks the previous C executable.
- profile.sh, process-*, qpc-* and compile-*.time contain host measurements
  with byte checks for each GPU sample. Timing files list wall, user, system
  seconds and maximum RSS in KiB. QPC runs used a separate caller build.
- extra-pe.sh and san-native.sh cover trapping PE C UBSan and the Linux
  instrumented Tower/C pthread control. PE ASan/TSan were unavailable.
  parallel-tsan.err and retry-tsan.sh retain startup failures; the same
  instrumented binary completed on retry 5. All .exit files record actual
  process status. These CPU checks exercise independent caller storage.
- clean-replay-final.log and clean/ are the clean replay at the bundle tip.
  All application and GPU tests ran under Wine. Native Windows, full Draw and
  displayed WSI remain open. No package, branch or PR was published by host 11.
