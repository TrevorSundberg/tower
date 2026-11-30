# Win64 release recorder, host 11

Assignment 32c83ebe-d343-465c-883f-0fb1bdff8157. Review commit
a2b0899aeb01dcbeddfed6c89445e2f83ffa09d7 adds explicit release input
to the shared Win64 recording command. The merge parent 9e0182c2
retains the release and allocation controls, including the concurrent
Draw cross-link receipt e1351881. No remote publication. The initial host
checkout on main at 62323bbe was preserved.

## Reproduce

The checkout command in the osd_checks README builds the recording PE
and release entirely from repository sources. It needs the pinned
bootstrap, LLVM 19, MinGW-w64, Vulkan SDK headers and Wine x64. To repeat
this packet's additional comparisons and hardware execution, extract it
and run the following with a clean checkout of the revision in `revision`.

```sh
sha256sum --check --quiet SHA256SUMS
git -C /path/to/tower bundle verify "$PWD/source.bundle"
TOWER_CHECKOUT=/path/to/tower PREPARED_SDK=/path/to/prepared-sdk \
  D="$(mktemp -d)/qualification" bash replay.sh
```

The hardware phases use the prepared Linux NVIDIA environment, Wine 8,
Xvfb and the Khronos validation layer. Package identities are in
`sdk-packages.txt`. The bundle advertises its review commit as main
and requires the two published parents in `bundle.verify`. To inspect it
without moving a local branch, use `git fetch /path/to/source.bundle main`
and `git show FETCH_HEAD` in a Tower repository containing both parents.

## Evidence index

| Files | Observation |
| --- | --- |
| `commits.txt`, `bundle.verify`, `pull.log`, `revision`, `source.bundle` | Review history and included concurrent receipt. |
| `control/MANIFEST`, `prior-checks.txt`, `control/` | Sealed subset of packet 5994bd8f. Its full archive and manifest were checked before selecting the inputs. |
| `commands/`, `results/{baseline,qualify,frozen,reconciled}.log` | Environment, compiler and linker flags, exact calls and comparisons. Baseline ran the pre-change private arm. Frozen and reconciled runs compared PEs and row streams. |
| `results/release-build/`, `results/twelve.exports` | Clean DLL build, COFF, link map, exports 1–12. DLL and import library are byte-identical to release 752a872f. |
| `results/release/` | SDK and release-linked PEs, C relocation, PE tables, local Wine paths, exit codes and identical 28-row CRLF streams. |
| `results/prior.{rows,wine.log}` | Original sealed recording PE ran against the checkout-built release and recorder, with identical rows. |
| `results/eleven{/,.*}`, `results/mismatched{/,.*}`, `results/runtime-eleven/` | Eleven-entry pair failed the external link. Twelve-entry library plus eleven-entry DLL failed the export assertion. Running the good PE with the old DLL failed before its first row. Exit 1 in each case. |
| `results/{sdk-only,private,frozen-c,allocation-private,reconciled-allocation}/` | Original SDK, private object and C-source modes. Ten allocation rows checked against the existing SDK control. |
| `results/device/` | Wine and Vulkan output, five preflights, image lifetime/ten completed submits, capture oracle, SHA-256 and losslessly compressed raw capture. Frozen ordinal-12 device consumer and rebuilt DLL. |
| `host.txt`, `results/*.time`, `results/*-?.rows` | CPU/GPU, driver, Wine, wall/user/system time, peak RSS, exit codes and checked alternating samples. |
| `results/ubsan/`, `results/device.log` | Win64 trapping UBSan for the external C recording client, observer driver and record checks. Same 28 rows. ASan target runtime absent, TSan target rejected. |
| `provider-refs.txt`, `contract-files.txt` | Available rendering allocation refs and contents of contract 9840659b. |

## Production allocation dependency

The next input is the reviewed portable Tower unit and matching C header
from slot 12 assignment a66f0252 on an authorized Tower ref. No such
source is present in the allocation contract or SDK control refs checked
at handoff. No ordinal-13 DLL was built. Its ten-case recording, actual
five-image Quadro run and caller fault/accounting verification remain open.
The measured five-image result in this packet exercises ordinal 12.
