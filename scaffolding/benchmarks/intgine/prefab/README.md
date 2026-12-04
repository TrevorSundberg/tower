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
Instantiate. Run the Editor entry `IntgineComparison.PrefabCheck.Run` with a
fresh output path in `INTGINE_PREFAB_OUTPUT`. On Windows, Unity 6000.6.8f1
and optimized native Tower produced 0, 24, 816 and 1,599,000. Disabling the
cloned left child before checking its inherited state failed the expected
enable-bit check. The standalone .NET project runs independently of this
reference. [Pinned inputs, commands and output hashes](evidence/b3e8e35e-windows/README.md)
