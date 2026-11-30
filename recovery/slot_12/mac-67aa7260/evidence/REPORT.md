# Native macOS generated draw, assignment 67aa7260

**Ready for manager integration and dispatch.** No Apple host was available
to this read-only Linux worker. Native signatures, loaded images, ICD,
adapter, swapchain, queue and frame comparisons on both Macs are pending.
No CI dispatch, repository settings change or publication was performed.

| Item | Result |
| --- | --- |
| App source | dcd640ac37b163d1839406129ef1766ec4d32d09 |
| Review commit | c9d8a92673c776549f252d214af86bc33a5664b5 |
| Bundle prerequisite | 2203871a2198ef8bba852f4bf56b66ed05385152 |
| Universal app tar | 6,359,007 bytes, SHA-256 74ed2206547d1036cf99e232babcf1e81feccca6bd5e97723d7012987f80db77 |
| Linux inventory | 133 files, four symlinks, executable mode 0755, x86_64 and arm64 in the window, SDL, loader and ICD |
| Native observed results | Zero launches, frames or hardware timings |
| Controls | actionlint 1.7.9, ShellCheck 0.11.0 and Bash syntax passed. Checksum damage, malformed adapter, in-bundle working directory, non-Darwin, missing frame, external ICD image, signature refusal, launch refusal and timeout returned nonzero. The simulated complete receipt passed. |

From the extracted evidence directory, verify all files. From a clone with
the public prerequisite, review the bounded bundle.

```sh
sha256sum -c SHA256SUMS
packet=$PWD
cd /path/to/tower
git bundle verify "$packet/source.bundle"
git fetch "$packet/source.bundle" refs/heads/main
git diff FETCH_HEAD^ FETCH_HEAD --stat
git show --oneline --no-patch FETCH_HEAD
```

After manager integration into main, dispatch only the new manual workflow.
The indices are per host. Both jobs receive the same intact tar. Download
the reports for a failed run too.

```sh
gh workflow run macos_window.yml --repo TrevorSundberg/tower --ref main -f intel_adapter=0 -f arm_adapter=0
gh run list --repo TrevorSundberg/tower --workflow macos_window.yml --event workflow_dispatch --limit 5
# Set RUN_ID to the ID of the dispatch above.
gh run watch "$RUN_ID" --repo TrevorSundberg/tower --exit-status
gh run download "$RUN_ID" --repo TrevorSundberg/tower --dir macos-reports
```

An authorized local Mac can use the enclosed archive instead. Run from
the extracted evidence directory, with REPO pointing to the integrated
checkout. GNU coreutils supplies gtimeout.

```sh
shasum -a 256 -c archive.sha256
tar -xzf Tower-Shader-Window-macOS-universal.tar.gz
PATH="$(brew --prefix coreutils)/bin:$PATH" \
  "$REPO/scaffolding/examples/macos_window/check_native.sh" \
  "$PWD/Tower Vulkan Window.app" "$(uname -m)" 0 "$PWD/report"
```

Check apple-tools.log for both signature passes and slices, app.exit,
app.stdout, app.stderr, capture.bytes, capture.sha256 and frames.bin.
Expect twelve fenced and twelve checked frame indices, six per extent,
and 2,842,338 compared pixels. The app verifies complete packets, guards,
pixel channels and stream end against its bundled Tower fixtures. The
runtime report must identify the GUI surface, selected device and driver,
queues and swapchains. Interpret hosted virtual device identity as recorded.
No hardware latency or physical scanout measurement was requested.

## Linux reproduction

From the pinned app source on a supported x86_64 Linux toolchain, run the
four cross-build commands in scaffolding/examples/macos_window/README.md.
The manual workflow also contains the exact Debian security pool extractor
URL and digest. Native compiler build and package were run on Debian 12 with
LLVM/LLD 19.1.7 and the public bootstrap. No bootstrap override. On host 12
only, the unprivileged toolchain setup was as follows, from the pinned
checkout at /tmp/mac-67aa7260/src.

```sh
source ../evidence/linux-env.sh
proot -b "$sdk_root/usr/lib/x86_64-linux-gnu/Scrt1.o:/usr/lib/x86_64-linux-gnu/Scrt1.o" \
      -b "$sdk_root/usr/lib/x86_64-linux-gnu/crti.o:/usr/lib/x86_64-linux-gnu/crti.o" \
      -b "$sdk_root/usr/lib/x86_64-linux-gnu/crtn.o:/usr/lib/x86_64-linux-gnu/crtn.o" \
      bash playground/scripts/build-native.sh -DCMAKE_EXE_LINKER_FLAGS=
PATH="$w/extract/usr/bin:$PATH" scaffolding/examples/macos_window/fetch_inputs.sh "$w/inputs"
umask 022
PATH="$w/inputs/bin:$PATH" scaffolding/examples/macos_window/package.sh "$w/out" \
  "$w/inputs/SDL3.framework" "$w/inputs/macOS" "$w/inputs/libSystem.tbd" "$w/inputs/notices"
sha256sum "$w/out/Tower-Shader-Window-macOS-universal.tar.gz"
```

The host cc wrapper invokes clang with the sysroot in CFLAGS and LDFLAGS.
The first build leaked a Clang linker option into Tower's linker. The
corrected configuration completed at the same frozen revision. The initial
pull in the shared checkout refused the existing edit and seven unpublished
commits. All task commits were made on main in an isolated clone, rebased
onto public main, then linted and tested again. A first local receiver
borrowed an incomplete blob cache and failed during checkout. A clean
public shallow clone verified the bundle and fast-forwarded exactly one
commit. See public-receive.log. Additional original diagnostics are in
pilot-diagnostics.txt. The synthetic transport control uses existing Linux
capture and log files with explicit test-only Apple tool responses. It
does not launch the Mac executable. The app tar SHA-256 matches the
original byte for byte. No runtime source, linker dependency, deployment
binary or gameplay behavior changed.
