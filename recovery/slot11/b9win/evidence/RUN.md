# Replay and integrate

The Win64 demo ZIP and its Windows commands are in REPORT.md. The package
manifest is build/shipped.sha256. For complete offline verification, run
`bash check-packet.sh` from a writable unpacking of this evidence with the
Linux tools listed in REPORT.md. The check opens a new extraction directory.

The manager can inspect sources/integration.patch relative to the retained
10a640a4794f4fb193695f97dd0def9f8bb56f0d PE packaging tip. For a rendering
tree that already has the shared window, pipeline and push shader, inspect
sources/package-only.patch. Compare the actual shared files in sources/examples
with the integration tree before adopting. The bound module and launcher
come from the ZIP whose SHA-256 is recorded in REPORT.md.

To inspect the exact source history in a separate local checkout containing
the retained fullscreen prerequisite, set bundle to the absolute path of
sources/worker.bundle and run

    git bundle verify "$bundle"
    git fetch "$bundle" main
    git log --oneline 2f47f9a767523484da2c522c0cd055f208c518a9..FETCH_HEAD
    git show FETCH_HEAD:scaffolding/examples/shader_win64/README.txt

The five source bundles for the offline compiler are separately inside
the ZIP. Read its recipe/REBUILD.md. Its recipe/WINDOW.md contains the
source and cross-link commands that reproduced the captured PE.

The exact host run used the paths in commands/env. Copy it as
/tmp/b9win/env for that layout. Extract the Linux and prior Windows
evidence archives into tmp/linuxref and tmp/winref under /tmp/b9win,
and the original Windows ZIP into tmp/old. Extract the declared
pe-build-files.tar.gz into tmp/closure and clone the bb3ab970 source
at 10a640a4 into /tmp/b9win/src before applying integration.patch.
commands/pe.sh checks the stock closure and rebuilds the stock and patched
executables. commands/package.sh starts with an absent stage and fresh
extraction directory. Both expect empty output directories for the new PE
builds. The host had the Debian LLVM/Wine64 SDK and the retained Debian
capture packages from the 146ab8dc input used by 7595ed75. Extract those
packages into tmp/tools with dpkg-deb -x. Use a private Wine prefix with
the SDK zlib1.dll in drive_c/windows/system32 before the first Wine process.
commands/observe.sh push and commands/observe.sh default exercise the
fresh extraction. commands/controls.sh checks CLI rejection. The CPU
and command decoding checks are in commands/verify-{pixels,traces}.sh.
