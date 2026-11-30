
#### Startup display selection from the relocated Linux download

Host 12, assignment `58df794a-ee0d-5b6c-bdbc-b1776039cae8`, packaged the
ordinary x86-64 castle qualified at public `b63a32f8`. The input manifest
listed two receipts with no per-member requirements. The sealed archives for
`5cf8148a` and `80252667` matched the receipt sizes and SHA-256s, and all
294 and 96 indexed files respectively passed. The former supplied its final
rebased `bin/game` (ELF SHA-256
`2c52011b3b58b6be344b7d706440dfb3a4eb7119ca48da462971ee046bfd99fe`).
The latter supplied the prior listing-only archive, identical to its published
Git blob. Its SDL 3.2.24 SHA-256 is
`a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf`.

The retained recipe installed the producer ELF, updated the enclosed usage
instructions and regenerated SHA256SUMS. The launcher, dependency notes, SDL
and notices matched the earlier archive. The 1,297,271-byte download has SHA-256
`354c643e1d54e42ab975ca7714516b5ae345701dff1c3ab9bd70a8326769d174`.
Four serial assemblies matched, including one under umask 077. On the same
Debian 12 EPYC 7282 host (32 visible CPUs, 15.36 CPU quota), one warm-up
followed by three runs of each recipe took 0.35–0.36 s wall / 0.37 s CPU /
up to 3,100 KiB peak RSS for the prior release and 0.36 s / 0.37–0.38 s /
up to 3,128 KiB for this release. Each recipe consumed its pinned release
inputs. These measurements cover archive assembly. [Packaging commands and file hashes](../scaffolding/examples/linux_window/README.md#reproduce-the-linux-game-archive)

After extraction and a directory move outside the checkout, all 16 hashes
passed. `cmp`, `ldd`, live executable hashes and process mappings identified
the producer ELF and relocated SDL. The test supplied the documented system
libraries from the host's extracted Debian packages. From working directory
`/`, the private 1280×800 TigerVNC/Openbox session exercised the packaged
`open` with the following arguments.

| Packaged arguments | Observed result |
| --- | --- |
| `--list-display-modes` | Exit 0. The complete listing matched the source qualification's X11 list, with display 1 and 13 offers. |
| `--display 1 --desktop --frames 120` | Exit 0, grant 1, mode 2, 1280×800 drawable. |
| `--display 1 --exclusive 1280 800 61440000 1024000 --frames 120` | Exit 0, grant 1, mode 3, exact listed timing. |
| `--display 4294967295 --desktop --frames 1` | Exit 1 with `requested display ID unavailable` before Vulkan or a counted frame. |
| `--frames 120` | Exit 0, windowed mode 0, 720×450. |

Each positive launch selected NVIDIA GeForce RTX 3090, driver 565.57.01,
through Xlib, and completed 120 FIFO frames. In each X server root capture
the game center was RGB (255,255,255) and the background (32,159,191).
XRandR returned the same output state after each exit. An initial DirectColor
client-window capture decoded a different background. Capturing the root and
cropping to the observed client geometry matched the producer's samples.
The two-output Sway compositor, restoration and instrumented ASan/LSan and
TSan runs above apply to the same retained producer build. Physical scanout
was outside both virtual desktop checks.

The Playground packaging fixture passed, comparing the distributed download
bytes and recomputing its asset hashes in both capability configurations.
A first packager-tool link missed `tower_reallocate` when pruning runtime IR.
Retaining the allocator entry completed the check. Main/Pages publication,
the hosted archive digest and the Jenkins revision await manager integration.
