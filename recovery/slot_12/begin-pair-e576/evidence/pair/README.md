# Frozen three-frame hardware pair

Both callers were built at Tower `06d47a5d287d4f44e71b5b61a15841f18938b113`.
Draw confirmed the contract at `30b66f597b33c6f88964779f0ab1b87e847dc839`,
`draw.c:1841`. These are Tower host 12 offscreen measurements. Draw's linked
slot 10 Vulkan run is pending.

| Role | Executable in the extracted packet | Actual begin implementation | SHA-256 of executable |
| --- | --- | --- | --- |
| Baseline | `pair/bin/raw` | `begin_raw` in the Vulkan-header C control | `49907ed0c5aa9104a5df278ddeec2057267d46199d521d0d1dafe48b61318efa` |
| Candidate | `pair/bin/shared` | `begin_from_c` calls `tower_vk_command_begin_v1` from the adjacent DSO | `331001c9b96cb3aecd7e5eeda804fcbe48a43989f593b4646fd2dfb8d3092e0a` |

The same counted caller was compiled once. Its local Tower begin definition
was removed before linking either executable. See `pair/build/raw.map`,
`pair/build/shared.map`, their dynamic sections and the symbol listings.
The standalone Tower object is `bin/command_begin.o`. The candidate loads
`pair/bin/libtower_frame_submit.so` via its executable-relative RUNPATH.
The packet includes the exact ELF objects, DSO and shader inputs.

From the receipt root, run the packaged pair with the provisioned SDK:

```sh
PAIR_RESULTS=$(mktemp -d) bash pair/repeat.sh
```

The raw run's process status, stdout, normalized trace and frame bytes
were hashed before launching the linked candidate. See
`pair/run/frozen-raw.sha256`. Within a process the audit checks consistent
pool, primary and fence addresses. Across processes it compares the
complete stdout after substituting only those addresses. The signed
fault controls have their own process and recording loader.

| Evidence relative to receipt root | Observation |
| --- | --- |
| `pair/run/raw.log`, `pair/run/shared.log` | Selected RTX 3090, UUID cd3d9791fe794e0b3ec29fc16b74d31c, API 1.3.289, NVIDIA 565.57.01, queue 0, family 0. Each log contains all three guarded frame captures and lifecycle calls through fence retirement. |
| `pair/run/raw.bytes`, `pair/run/shared.bytes` | Four records per zero-indexed frame in the order count-zero prefix, guarded count-zero pixels, count-one prefix, guarded count-one pixels. All 12 match byte for byte. The middle frame reverses staging positions. |
| `pair/run/signed.log` | For raw and linked calls, actual signed returns and trace shapes were 0/RB, −1/R, −1/RB, −4/R, −4/RB. The recording loader checked the same handle, reset flags zero and the native begin-info fields. |
| `pair/run/raw.exit`, `pair/run/shared.exit`, `pair/run/signed.exit` | All exited 0. Both hardware runs reported zero validation warnings/errors. |
| `fatal-raw-{reset,begin}.log`, `fatal-shared-{reset,begin}.log` | Earlier Draw-style fatal recording controls. Raw C named the failing Vulkan call. The linked caller named its helper in both cases. Each exited 1. |

To build from source, use `replay.sh` in the receipt root. Its integrated
output contains raw, shared, probe.so and libtower_frame_submit.so.
`pair/build-signed.sh` links the additional signed-result observer using
that output. The top-level report retains the earlier leak, TSan-startup
and intermittent immediate-exit findings.

The original unstripped binaries are preserved and hashed. A different
clean checkout path changes four disambiguated local symbol names in each
three-frame executable. The clean repeat compares the symbol lists after
normalizing the checkout prefix and separately compares the stripped ELF
images byte for byte. The original executable digests still guard the
packaged pair before and after each repeat.
