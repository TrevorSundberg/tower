# Apple silicon minimize and restore candidate

Assignment b70529cf-b8ac-4838-b8f4-0bb87b7faa2e, host 11. Native
qualification awaits a reviewed main push. The local evidence covers a
cross-link and simulated observations on Linux.

| Input | Identity |
|---|---|
| Worker commit | f3917ab3fe8756b8062bc05a1f5da3cfefc2dd86 |
| Public parent | 503028a16f24ef6bbb3489111c6c45ec9343debc |
| Sealed app / compiler | 0690ca24c49cde7b5c4d7337914a1a231cd2ba9f / dcd640ac37b163d1839406129ef1766ec4d32d09 |
| App workflow / artifact | 46290105970 / 15321333264, universal-macos-window |
| App artifact ZIP | 878faf455f150ddfa951ada03925b992274820a2c86e05525e24651203308caa |
| Sealed app tar | f32d9067c7a933774af57c9c144527280e04ecc82e0889aa8bf21f8f472d3b33 |
| arm64 observer object | e1653909072aea73029d6a9aff99120e8fd865e1a6c5d2b56f9c065546e46f93 |
| Prior VSync source / run / job | 5f77504081a50697b886a621dc61372a88cf4d35 / 46307578393 / 141486349087 |
| Prior VSync artifact | 15328786322, 266e89881e832f055a49d5fbc1d1d91e89b2de5b0ae480e75399dbe9dda17a9d |

## Review and reproduce

The shared main checkout had 19 local commits. Its opening rebase conflicted
on unrelated shader sources and was aborted. All those commits remain in
place. The worker committed this candidate in a separate main checkout
with a read-only remote.

In the unpacked packet, verify SHA256SUMS with sha256sum -c SHA256SUMS.
In a clone containing the listed parent, run the following with packet
set to the absolute path to this directory.

```sh
git bundle verify "$packet/minimize.bundle"
git fetch "$packet/minimize.bundle" refs/heads/main
git diff FETCH_HEAD^ FETCH_HEAD
```

At the candidate revision, validate.sh accepts an existing output directory.
It uses the checked-in Linux bootstrap and libLLVM 19. Set MAC_SDK to
MacOSX11.3.sdk, MAC_LD to ld64.lld-19, and put clang-19, llvm-objdump-19
and actionlint on PATH. GNUMETRICS defaults to /usr/bin/time. sdk.sha256
identifies the 11.3 SDK archive from phracker/MacOSX-SDKs. rehearse.sh
creates a fresh directory. INSTRUMENT is Tower's instrument_llvm.tower driver
for LLVM 19, identified in host.log. Set CC to a Linux Clang 19 driver.

```sh
mkdir /tmp/minimize-link-result
bash "$packet/validate.sh" /tmp/minimize-link-result
CC=clang-19 INSTRUMENT=/path/to/instrument bash "$packet/rehearse.sh" "$PWD" /tmp/minimize-controls-result
```

Actionlint and Bash syntax passed. Clang compiled the bridge with -Wall
-Werror and ld64.lld produced an arm64 Mach-O executable. Both compiler
invocations reproduced the distributed object. The Linux rehearsal ran two
valid and nineteen negative cases through the live Tower entry and drained
parser. All 42 expected exits matched, including ASan/LSan. Each case
directory holds simulated streams. The initial double-instrumented build
failed; its log is included. Native AppKit instrumentation and source-level
undefined-behavior instrumentation remain open. The observer is serial.

## Native run and inspection

The manager's reviewed main push triggers macos_minimize.yml on one macos-15
arm64 guest. Manual repeat on the accepted main revision uses
gh workflow run macos_minimize.yml --repo TrevorSundberg/tower --ref main.
The workflow checks the original archive, seal, slices and shader identities,
then runs the ordinary decorated game on adapter 0 with the original colors.
MVK_CONFIG_TRACE_VULKAN_CALLS=1 enables driver entry logging.

Download arm64-sealed-minimize for the exact observer revision and check
SHA256SUMS. Inspect guest.txt, decorated/app.stderr and app.stdout,
observer.log, drained.log, both process exits, all four initial/restored
PNGs and the positive and negative capture replays. The focused SDL window
must log MINIMIZED then RESTORED. The selected WindowServer ID must leave
the on-screen list, remain off-screen in the two-second sampled interval
and reappear on the original display with the original size. Restore must
produce fresh trace entries and both phase-matched compositor colors. The
report records binary and driver hashes, device UUID, driver, scene digests,
drawable size, effective mode and SDL QUIT. The Vulkan trace counts acquire,
submit and present entry attempts. Metal command buffers, kernel GPU work,
CPU use while hidden and physical scanout are outside the measurement.

The previous native run observed a 720×450 drawable on macOS 15.8.2
VirtualMac2,1 with Apple Paravirtual device UUID
0000106b0f0802050000000000000000 and MoltenVK 1.4.2. It selected
FIFO/IMMEDIATE/FIFO. The minimize run must supply its own target identities
and receipts.
