# Slot 11 upload import qualification

Assignment 587de97d-b762-49fc-9969-16f40b8cb30a. Candidate
`2e32f1ee2495c0bbed8f6b44bb5b0cc1378e2396` has the sole parent
`663437f8594f321a60bd9816db5cfb008a88bfd8`. The job-ID Git bundle
advertises HEAD and `refs/tags/rendering-vulkan-upload-imports-587de97d`.
Manager review owns remote publication. The worker used a private local
checkout on main. The shared checkout retains its pre-existing local commit.

## Replay

On prepared host 11, extract the archive in a private directory and run
these commands there with the NVIDIA device available. The Linux x64 SDK,
Wine 8 and host Vulkan layers are already installed in the prior slot's
SDK directory. The pinned Tower compiler and resources come from Git.
Replay creates a local checkout from the existing Tower reader, verifies
the bundle, compiles the external callers and runs both device lanes plus
their controls. All jobs share the existing slot sequentially. Use a
fresh D. The X server and Wine server are private to the replay.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
D=/tmp/upload-imports-review-$RANDOM PREPARED_SDK=/tmp/finish-cce07bd9/sdk \
    TOWER_READER=/home/agent/projects/tower bash replay.sh
```

Each step writes its output and terminal status under D/results. Individual
device invocations also record stdout, stderr and GNU time. The uncompressed
captures are in D/build. The standalone public recipe is in the candidate's
`scaffolding/library/graphics/vulkan/osd_checks/tower_client/README.md`.
The journal entry “Typed Vulkan upload imports on host 11” contains
the original measurements, ABI contracts, observer results, fault controls
and outstanding device coverage.

## Evidence index

* `results/provenance.txt`, `queue-receipts`, `host.txt` and `bundle.verify`
  identify the sources, archives, host and commit. The three baseline ELF
  provider objects were compiled at 663437f8 before moving the types. The
  original Windows release objects, DLL, import libraries and map come
  directly from the b80c042b packet. The SDK and uploader inputs are sealed
  subsets of the 55b94649 and 6cd74574 packets. The original capture verifier
  is from 9821d998. The short-span negative and retired event order come from
  12a29d40. 6b525080 supplies the expected SDK field and recorder output.
* `results/*.d`, `*.sources`, `*.undef`, `*.asm`, `*.imports`, `*.map`
  and `*-bindings` identify dependencies, generated entry points and linked
  binaries. The primary external application imports only the three uploads
  and blocking finish. The padded owner adds the existing image creation
  and begin imports. SDK and C-through-DLL arms provide separate controls.
  Buffer uploads, image barriers, readbacks and retirement can be traced in
  `*-origin.err` using the load base and return PCs summarized in `*-calls`.
* `device.sha256` locks the external objects, device executables and outputs.
  `artifacts/` contains the actual Tower-arm captures (gzip), device and
  fault PEs, and compiled application objects. For the buffer, every one
  of 64 guarded 88-byte records matches the raw SDK baseline. The image
  capture contains 27,541,504 active transfer bytes, 1,024 sampled bytes
  and 240 guard bytes. The padded capture adds 110,776 untouched bytes.
  Each fixture generates its own texels or staging bytes. There are no
  shipping textures in the packet.
* `record.out`, `fields.out`, `maximal.out`, `sizes.out` and the corresponding
  exits check the original borrowed pointer, barriers, 56-byte region stride,
  64-bit lengths and offsets, and complete output preservation. The old SDK
  short-span failure, truncated barrier, short copy and corrupted padding
  have expected nonzero exits and diagnostics. llvm-nm and a wrong-handle
  compile exercise the public type boundary on both targets.
* `inputs/padded/gpu.tower` extends the frozen 82882580 renderer with
  non-tight readbacks and an opt-in corruption after retirement.
  `scripts/padded-build.sh` uses its original support snapshot and changes
  the two application callbacks for the combined command/image path. Logs
  under `results/padded-original/` are from the earlier upload-only padded
  experiment. The final run uses the integrated owner. Code normalization
  changes a private, path-qualified symbol name for reproducible COFF.
* `inputs/cpu`, `results/cpu.out` and `rgba.out` qualify the version-one
  2×2 row-copy oracle. The source at 3dd5f11f follows compiler base
  a580e70a. `results/win-*.log` and `*san-*.exit` distinguish unsupported
  Win64 instrumentation, native sanitizer startup failures and completed
  Linux ELF tests. Physical Windows, Draw's shipping process using the
  Tower application import, and device driver sanitizer coverage are open.
