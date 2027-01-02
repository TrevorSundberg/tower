# Foreign source tool failure checks

The foreign build tool now uses the shared checked byte-buffer and file helpers.
Previously, a failed output allocation could silently omit source bytes or wrap
flags and still return success. The scanner restores its temporary quoted-name
terminator on failure; both output paths are allocated before either file opens.
Write/close errors still return nonzero and may leave partial output files.

The native build uses target-registry mode. Browser LLVM builds also scan
`backend/wasi_support.tower` for wrap flags, then replace the expanded source with
the import recipe. Removing that redundant expansion is separate build-boundary
work; the documented expansion CLI remains supported.

The regression uses actual tool code with the existing single-owner allocator.
It checks failed appends for plain text, strings, comments, ordinary quoted names,
expanded foreign names and wrap flags, restores input bytes, and verifies no
retained allocations. The normal wrap case checks exact source and response bytes.
The mangler also retains its first failure independently of diagnostic allocation,
checks ownership insertion and text construction, and suppresses partial symbols.
Twelve exact ABI inputs currently exercise 515 allocation-denial positions derived
from their successful calls. Two malformed inputs exercise 18 more positions,
including recovery after a failed diagnostic-prefix allocation. Every failed call
must preserve a useful error, publish no symbol and release its owned buffers.
These cases do not establish all-input fault tolerance or threaded sanitizer
coverage.

Run them on any computer with

```sh
sh .githooks/check "core/foreign names without memory"
```

The existing Tower runtime binder only selects the test entry instead of the
imported tool's `main`, and the program gets the allocator that counts.

On KinmenB, the failing plain-text probe returned 1 before the correction; all
regression cases now pass. The public pin compiled the changed tool and test.
Normal outputs for `host/memory_libc.tower` and `backend/wasi_support.tower`,
including wrap responses, matched the frozen predecessor byte for byte. Native
target-registry output also matched. Missing input and `/dev/full` output return
1 with diagnostics. The journal records raw logs, process timings and limits.
