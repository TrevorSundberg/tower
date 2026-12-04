# Standalone Q32.32 spring on the pinned Fast runner

Assignment `a27f5d98-b4e9-4a74-95ab-29c0b7752f3f`. Tested
`8105a5164fc8030dd326a24043f70dc114577dbb` with the original general
multiply Tower and C# sources, byte-identical to the baseline source files
in the [prior spring receipt](../c9dc9a70_wsl_spring/README.md). The fresh
managed and native Tower executables matched the frozen oracle bytes on all
six inputs. The retained tests use the same built runner and acceptance
protocol as the [prediction qualification](../../../prediction/evidence/a27f5d98-fast-wsl/README.md).

| Case | Accepted candidates | Fast result |
| --- | ---: | --- |
| One body, two and three ticks, cold | 1 each | Exact output |
| One body, add the third tick at EOF | 1 | Revision 1 rejected, global offset 26807 |
| One body, remove the third tick at EOF | 1 | Revision 1 rejected, global offset 26807 |
| One body, sign change on tick three | 1 | Revision 1 rejected, global offset 25161 |
| One body, stable Y edit, identical and undo | 4 | Exact output, 4,281 guest dispatches and 239,460 reuses per repair, three changed writes |
| One body, smaller edit, identical and undo | 4 | Exact output, 1,192 guest dispatches and 242,549 reuses per repair, zero changed writes |
| 17 bodies, one cold tick | 0 | Initial recording refused at global offset 22676 |

The EOF and sign cases exited 1 with `Temporal repair requires a new control
path`. The 17-body recording exited 1 with `Cannot retain Fast instruction
output`. The entry base in each failure receipt is 26442. The two identical
stable revisions dispatched zero guest and recorder opcodes and changed no
writes. Each run used the ordinary Fast runner with a 90-second guard.
[Exit status](status.csv) · [Stable trace](spring-stable.trace.gz) ·
[Smaller edit trace](spring-small.trace.gz) · [Cold failure trace](spring-17.trace.gz)
