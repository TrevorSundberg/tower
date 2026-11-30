# Owner migration pause — 2026-11-30

Host 10 (container f1de3afbed12), Tower rendering assignment 45ea5de6-c2f6-42b6-a1d2-ac5617485f0b.
Checkout: /home/agent/.openhands/worktrees/45ea5de6-c2f6-42b6-a1d2-ac5617485f0b/2eb15084-1c7a-4d8e-ac8c-3b9653b274e8
Branch: rendering/linux-castle-wayland-startup. Local HEAD: 3ecda3486d3b51ec0725dd05710262aa677ba902, on published c79d00c96d55c7c80b8328c464ce927307883404. Source commit and package are in source.bundle (incremental on c79d00c9). All tracked edits are committed. Untracked entries are .work/, playground/dist and playground/node_modules. The latter two point into the assignment test setup. .work/bulk uses /dev/shm/tower-castle-45ea.hdRTkF and is volatile across a host restart. No worker push or pending worker process.

The package in the commit is playground/examples/downloads/tower-vulkan-window-f1b0892a-linux-x64.tar.gz (1,297,978 bytes, SHA-256 e4e4a86d2802a367eb1537ec57c003a2f54d01f2bff499cb38abfe0e182ca3a4). The producer packet 747b14c9 and its 984 indexed files verified. Both the integrated source rebuild and extracted game matched 9f3e1f2b5034ad8539f98a23d593b2bae79b3e0f13db30e0b917c93ddad1816c. All 16 member checks and repeated archive comparisons passed.

From an unrelated directory the actual relocated launcher completed 36 frames on Mesa 22.3.6 llvmpipe with the reviewed two-output Sway observer. Three of three primary captures kept the original desktop. Of 39 secondary captures, sequences 2 and 3 showed the original desktop. Starting at sequence 4 all 37 castle frames matched the producer's settled image byte for byte. Game and Sway exited 0. Raw distinct buffers are in raw/ and their per-presentation index, process identity and logs in packaged/. No hardware scanout claim.

The Tower packaging fixture passed 164 full and 152 reduced asset hashes. The last staged checks verified 205 asset digests, preserved the parent runtime and publication receipts, and verified staged-pages.bundle. It contains refs/heads/review-castle at 3f6bbcd22c0c4c091b9c9259dc0f0b98dc7a20b9, incremental on published Pages 9fe8dffc413c0042807c78f13bc4cb0b5485b552. Manifest SHA-256 1276e64e6ff06736f3adb2da6e041684c443990b27f561ebeada781e2bab1e5e. The two incremental bundles preserve both candidate commits on disk independently of the RAM-backed staging directory. The assignment evidence archive is /home/agent/.local/share/kinmen/evidence/2eb15084-1c7a-4d8e-ac8c-3b9653b274e8/45ea5de6-c2f6-42b6-a1d2-ac5617485f0b.tar.gz.

Pending acceptance check: desktop and emulated Pixel 7 Chromium download saves against the local staged site. Host Chromium 159.0.8154.6 and its private libraries are prepared; only its version was exercised. Owner pause is the current blocker. On resumption, from this checkout use a free local port:

```sh
d="$PWD/.work"
export PLAYWRIGHT_BROWSERS_PATH="$d/browsers"
export LD_LIBRARY_PATH="$d/browser-libs/usr/lib/x86_64-linux-gnu:$d/root/usr/lib/x86_64-linux-gnu"
export PORT=45103 TOWER_TEST_URL=http://127.0.0.1:45103
(cd playground && node node_modules/playwright/cli.js test tests/browser/desktop-games.spec.mjs --workers=1 --retries=0)
```

Compare the two saved Linux archives under build/playground-browser-tests to the committed file, preserve the receipts and record the results for the rendering manager. On a different host restore the stage using the Pages parent and staged-pages.bundle, install the lockfile dependencies and pinned Chromium, and point the test at the restored stage. Remote integration, hosted verification and Jenkins remain with the manager following owner resumption.
