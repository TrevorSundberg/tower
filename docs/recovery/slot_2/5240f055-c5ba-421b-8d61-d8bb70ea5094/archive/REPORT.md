# Apple silicon perspective candidate

Local review tip 7f8d3bbb, build source 91274e56b89cd1ff5f6dadb1a09f69d437b4f0cf, canonical parent 3e17e1da3125d7cf43f60638d1e4dbacea37eab9. The bounded source bundle contains the implementation and journal. No worker publication or CI dispatch.

## Receive and run on a logged-in Apple silicon Mac

Verify the packet's SHA256SUMS from its root. Verify source.bundle in a clone containing the canonical parent. Import its refs/heads/rendering/macos-perspective-window ref for review. For the enclosed transport, run at the exact build source in transport/app-source.txt. The native script validates the transport and checks the checkout before it starts the app. Set PACKET to the absolute extracted packet path.

```bash
(cd "$PACKET" && shasum -a 256 -c SHA256SUMS)
git bundle verify "$PACKET/source.bundle"
git fetch "$PACKET/source.bundle" refs/heads/rendering/macos-perspective-window
git worktree add --detach "$PACKET/replay-source" "$(cat "$PACKET/transport/app-source.txt")"
cd "$PACKET/replay-source"
PATH="$(brew --prefix coreutils)/bin:$PATH" \
  scaffolding/examples/macos_window/check_bound_vertex.sh "$PACKET/transport" "$PACKET/native-report" --perspective
```

Prerequisites are Xcode command-line tools, GNU timeout, a foreground unobscured main display and permission to capture the screen and post events. The native report should contain original.png, edited.png, resized.png, their ICC profiles, a stable window/display ID, actual backing extents, adapter and driver, drained app/observer statuses and trace counts under perspective/. The mixed-scene refusal, generated control and flat-scene regression share the same signed app. A failed native check retains its partial report. The manager can also use the established macos_window.yml workflow with bound_vertex=true on integrated main.

## Evidence

The verified Linux RTX 5060 Ti receipt contributed the 64×32 original and C-edited crops and the 192×96 resized crop. Four observed red codes in each crop equaled rounded perspective and disagreed with affine. Every clear RGB and covered green/blue code matched. All interior reds were within one code. The same inputs passed the Linux-linked Mac observer using a Tower RGB row reader. Full affine replacements failed for each state. The retained older Mac candidate and its successful focused workflow use six flat vertices. Host 2 cannot observe a WindowServer. Actual Apple device, driver, window extents, ICC bytes, seal check and all three perspective PNG comparisons await the native run.

The frozen tar in transport is 6,380,080 bytes (SHA-256 ca34ffa681df933ad219ee0247eddfd22a15d8d70e54296d048b6e3c94bfadfc). cross-build.sh reproduces the package and observer using the published Tower compiler from bb8ff1d45efaa8ac37dc4dd78da8fc69dddaf80a, SHA-256 19878dc2e406d6f1e963df400f7163c77280d3a6acc421116c3667391f0f0dbb. In a clean source checkout extract the pinned archive playground/examples/downloads/bb8ff1d4-linux-x64.tar.gz into an empty directory. Verify its SHA256SUMS. Set TOWERC to its towerc, SDK to the macos_window/fetch_inputs.sh output, OUT to a new writable absolute directory, and PATH to include the pinned SDK tools, LLVM 19 and SPIRV-Tools. Run bash "$PACKET/cross-build.sh". The app SHA includes the packaged dylibs and fixtures. See packaged-check.log for the two module digests and macho-thin.log for each thinned executable.

The project journal entry at the review tip contains the evidence table and limitations. The commands directory contains the host's replay, measurement, sanitizer and link checks. Its env file refers to build/mac-perspective relative to the source tree. The raw Linux reference crops and renderer log are in retained/. The two original input archive identities are in input-archives.sha256. The compiler and Mac dependency verifications, cross-build logs, checksum comparisons, RGB replay output, negative controls and timing samples are included. Only transport/ contains the final native binaries.
