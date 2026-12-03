# Prefab hierarchy correctness fixture

The Tower fixture builds four-node groups in an ordinary entity store. Clones
remap internal peer and parent references and preserve one external peer. Each
clone crosses an archetype transition and switches which child is active.
Release of the source precedes the query over clone world positions. The
expected sum for *n* groups is `24n + 3n(n-1)/2`. The tested counts are 0,
1, 17 and 1025. Compile `check.tower` with the release CLI and compare stdout
with [expected.txt](expected.txt). Optimized and unoptimized Linux x64 runs
passed. A control retaining source peer identities failed at the first clone.

Tower applies an explicit active payload predicate in this fixture. The C#
reference uses Unity's enableable component query, LinkedEntityGroup and
Instantiate. Its prepared Editor entry is `IntgineComparison.PrefabCheck.Run`,
with a fresh output path in `INTGINE_PREFAB_OUTPUT`. Editor validation remains
open. This reference is isolated from the standalone .NET project.
