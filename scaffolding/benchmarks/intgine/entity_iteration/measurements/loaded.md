# Loads through nullable pointers

A pointer can be selected between null and an address, then used more than
once. If a plain integer load from that exact pointer must happen before
any side exit, the null arm has no defined execution in native LLVM's
default address space. Tower now folds this form in a short straight-line
sequence. The proof stops at a branch, call, store or any instruction it
cannot classify. It does not use an offset load to infer that a nullable
base is valid. It leaves other address spaces, functions allowing address
zero, linear memory, volatile accesses and atomic accesses alone.

The compiler checks cover both choices of null arm, intervening instructions,
and nine cases where the choice must remain. The rule examines LLVM
instructions. It has no dependency on the row count, component types or
kernel name.

## Reproduce the comparison

Follow [batch creation](batch.md) with identical data, masks, workers,
warmup, checks, launch order and pinned software. Keep layout B and direct
addressing for **both** executables. For this experiment omit the later
`schedule_indirect_reads` call from both compilers. For ND use the same sources with the
`fold_loaded_choices` call replaced by `false` in the backend pipeline,
or the batch-only build recorded in batch.md. For XD keep the pointer fold.
Rebuild the ordinary release compiler before invoking the benchmark launcher.
Use ND wherever the earlier order calls for C and XD wherever it calls for B.

| Cycle | Mask | ND | XD |
| --- | --- | --- | --- |
| 1 | F | [old](loaded/one/F-ND.csv) | [new](loaded/one/F-XD.csv) |
| 1 | 3C | [old](loaded/one/3C-ND.csv) | [new](loaded/one/3C-XD.csv) |
| 2 | 3C | [old](loaded/two/3C-ND.csv) | [new](loaded/two/3C-XD.csv) |
| 2 | F | [old](loaded/two/F-ND.csv) | [new](loaded/two/F-XD.csv) |

The 16 Windows Editors agreed on all 7,744 timed checksum pairs. Both
compilers won 352 of 352 median paired ratios against Burst. XD won 3,861
of 3,872 individual update pairs, and ND won 3,860. Across the 352 matched
Tower comparisons XD improved in 180, tied in 18 and regressed in 154.
The sum of update medians fell 1.77% overall. The first cycle improved
3.62% and the second regressed 0.09%. The combined setup, query and
median update estimate increased 0.39%. The variation makes the overall
speed change uncertain.

| Rows | Change in summed update medians |
| --- | ---: |
| 0 to 2,049 | +2.28% |
| 4,095 to 4,097 | +1.11% |
| 16,383 to 16,385 | -4.65% |
| 65,535 to 65,537 | -2.10% |

On 3C, the change slowed all four 65,535-row observations and improved
all four at 65,537. For the latter, the median across four Editor medians
was 1.46950 ms for ND and 1.34675 ms for XD. The Burst median paired with
XD was 2.00130 ms. At that size F gave 1.00670 ms, 0.95335 ms and
1.66800 ms respectively. The checksum was `34423429379` throughout.

The raw IR for each target matched before and after. Inspect
`tower.fn.advance_range` in the object with `llvm-objdump-19 -dr`.
Between the direct row loop header and its backward branch inclusive,
the x64 code shrank from 77 bytes to 56. Two tests and their conditional
moves disappeared. Across the whole function the conditional moves went
from 12 to 8 on x64 and the conditional selects from 10 to 6 on ARM64.
ARM64 was cross-compiled only. The release executable SHA-256 was
`23a3d802c2463e4369d3bd2246f3febd7fdde2568f06fe20265753e94cba0272`.
The x64 object had SHA-256
`3326b62a04ab2888befeb4693999d1ef4de8dfcb26728b3ea76a369000bf627e`
and the ARM64 object had SHA-256
`5bc1e6ceb4a67b5d212e30fd093ddc121ea3e6a76549f77cb85b1872872b2edd`.

See the [one-worker and reversed four-worker comparisons](loaded-workers.md)
for the follow-up on the two recurring regressions at 4,096 and 65,535 rows.
