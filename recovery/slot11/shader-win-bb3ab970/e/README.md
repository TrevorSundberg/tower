# Editable Windows x64 Tower shader demo

Extract **tower-shader-demo-win64.zip** and double-click **Open Shader.cmd**.
The zip contains the launcher, Win64 PE, SDL3.dll, shaders, Linux compiler
and notices. The short on-device command from Command Prompt in that folder is

    "Open Shader.cmd" --frames 120

Expect colored bands and exit 0 after 120 frames. The included README.txt
covers resizing, Alt+Enter, other display modes and rebuilding either Tower
stage on x86-64 Linux.

Acceptance passed on slot 11 under Wine 8. See JOURNAL.md for build provenance,
the prior controls, observations and manual Windows checks that remain open.

## Verify the packet

With Bash, sha256sum, ripgrep and GFXReconstruct 0.9.18, run
`bash check-evidence.sh` from the extracted evidence directory. Shader
code is extracted from each actual Vulkan trace. The .rgb files are packed
RGB in row-major order. The .png images are the actual client crops saved
during capture. To inspect driver calls, run

    gfxrecon-convert traces/primary.gfxr --output primary.jsonl
    gfxrecon-convert traces/edited.gfxr --output edited.jsonl

The exact invocations are in commands/ and their outputs are in logs/.
For a fresh slot replay, prepare the input paths in env.sh from the checked
manifest, build the PE, run package.sh, smoke.sh, observe.sh primary,
reject.sh, edit.sh and check-traces.sh. The harness uses a private Wine
prefix with zlib1.dll from the target SDK in drive_c/windows/system32. Its
trace layer and Netpbm binaries were extracted from the Debian packages
identified in inputs/. The stock PE build can also be replayed with
inputs/pe-build-files.tar.gz and the packaged SDL DLL/notice, using
commands/replay-pe.sh. Supply LLVM 19, including libLLVM.so.19.1,
llvm-dlltool and lld-link.

The source.bundle prerequisite is the registered e711e3be tip
2f47f9a767523484da2c522c0cd055f208c518a9. In a private checkout with that
prerequisite run `git bundle verify /path/to/source.bundle`. COMMITS lists the
reconstructed build tree, the packaging change, and the evidence journal.
package-only.patch applies the packaging change to the manager integration.
No remote publication was performed.
