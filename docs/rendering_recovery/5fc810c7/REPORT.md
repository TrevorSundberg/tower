# Host 4 hardware Wayland capability check

Assignment 5fc810c7-392c-4b96-8c49-0ae5a7f97abd. At 18:21 UTC on November 30, 2026, the required existing Wayland compositor was unavailable. Acceptance requires one relocated ./open --three-quarter native Wayland client on the RTX 3060 Laptop, successful queue presentation, observed whole-output and client pixels before and after C and resize, and a clean close restoring the prelaunch output.

## Observed on this worker

nvidia-smi identified the same GPU UUID and driver 615.71.09 as the earlier qualification. PCI address 0000:01:00.0, display_active Disabled. UID 1001 opened card2 and renderD129 O_RDWR. The NVIDIA ICD manifest, GLX driver library and NVIDIA EGL GBM library were present. The Wayland session variables were unset, /run/user was empty, and process and Unix socket checks found no compositor or Wayland display. The previous run's private Sway binary and runtime directory were absent. Sway and Weston were absent from PATH. capability.log records commands, probe statuses and output.

The earlier c05b6977 run used Sway 1.10.1 GLES2, NVIDIA GBM on renderD129 and an NVIDIA Vulkan client with graphics/present family 0 on a virtual 640x400 output. Its Sway process exited 0 and drained. That package used different shaders. The missing compositor prevents opening the current package on the requested surface. The current run stopped at the capability check. Current Vulkan device selection, renderer/allocator in use, queue presentation, live stage identity, client identity, all five captures, reference comparisons for this device and clean exit remain unverified. No software client was launched.

## Package and retained controls

Reviewed clean worktree at c79d00c96d55c7c80b8328c464ce927307883404. The file playground/examples/downloads/tower-vertex-color-b4f16158-linux-x64.tar.gz matched the git show blob, 1,300,623 bytes, SHA-256 a4224b17192a11e506b2e4c0f48c7162b0006dcde655414e017857937a8384ec. All 21 SHA256SUMS entries passed. package.log records on-disk stage hashes; the current client did not load them.

Both staged input member maps were empty. Matched both archive byte counts and SHA-256 receipts and verified their extracted SHA256SUMS (76 and 82 entries). Replayed the retained Tower perspective checker on the d0076a9d software Wayland crops and its RTX 3090 X11 crops using its compare.sh. The comparison log matched the producer's log byte-for-byte. Both sets passed across 2,048 original, 2,048 edited and 18,432 resized pixels. Only 4, 4 and 57 red values differed respectively, each by one accepted code. The retained before.png and closed.png matched. This replay used archived crops and did not render.

## Verification commands

- Inspect inputs with jq '.inputs[] | {producer,members,receipt}' on input-manifest.json. For each listed file run stat -c %s and sha256sum, extract using tar -xzf into a separate temporary directory, then run sha256sum -c SHA256SUMS there.
- From the assigned checkout run git show c79d00c96d55c7c80b8328c464ce927307883404:playground/examples/downloads/tower-vertex-color-b4f16158-linux-x64.tar.gz and compare its stdout using cmp to the local archive. Hash it and run sha256sum -c SHA256SUMS inside the extracted tower-vertex-color directory.
- In the d0076a9d extraction run bash compare.sh > replay-current.log, cmp comparison.log replay-current.log and cmp before.png closed.png.
- See capability.log for the exact live host probes. Earlier hardware observations are retained separately under c05b6977.

This review used the assigned revision without changing the checkout, provisioning a compositor or publishing. The missing prerequisite is an accessible existing GPU-backed Wayland compositor on host 4.
