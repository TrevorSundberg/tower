# Which part of an importer setting reaches each compiler product?

The Linux native retained-unit client came from CMake target tower-retained-units built on the detached candidate eb75097592f0e9aebdea3b34808aeae8bfa3c09e. Its SHA-256 is recorded in client.sha256. Each session used one worker pinned to CPU 6, with no other build or browser running. The source files, native tool build log, stdout, object and Foundation digests, per-unit timings and full command replies are preserved here.

The two importer records have fields value and unused. The dependency passes the typed value to selected(), which reads value at compile time. The first trial with a field selected directly on the generic call and the older saved client reported an unknown local during staging. initial-projection.trace records the diagnostic. The measured fixture uses the named selector and the rebuilt client.

| Left edit | Left stdout | Left entry object | Left Foundation | Retained left | Fresh left | Retained right | Fresh right |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: |
| Only unused, 4 to 9 | 3 | Same | Changed | 615.9 ms | 1017.0 ms | 1.3 ms | 1008.3 ms |
| Then value, 3 to 5 | 5 | Changed | Changed | 594.4 ms | 1050.2 ms | 1.2 ms | 1008.7 ms |
| Restore both original values | 3 | Restored | Restored | 635.6 ms | 1035.9 ms | 1.1 ms | 1009.7 ms |

The per-request clocks include the adjacent library unit. Its per-unit phase counts are available in the full traces. All sixteen retained cases matched a separately run direct compile across entry.o, entry.foundation, neighbor.o and neighbor.foundation. The two import orders gave identical entry object bytes and stdout at each save. The formatter preserved the change in declaration order. The right-only importer printed 7 throughout and performed zero checks, body checks, lowers and emissions on each edit and restore.

The left-only importer checked seven bodies, lowered nine jobs and emitted the object on each save. Its unused-field edit changed the Foundation product, so skipping the entire build would publish a stale file. Future precision needs separate consumer dependencies for formatted source and generated code. Existing Temporal history must decide what can be reused.

Repeating the direct field projection with the rebuilt client succeeded. The entry and neighbor object bytes matched the named-selector build, and the linked program printed 3. The direct-projection source, traces, SHA-256 and output are retained alongside the older diagnostic.
