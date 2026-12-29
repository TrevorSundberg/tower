# Browser lexical lookup after checker-world disposal

The slot-11 logs contain 13 edits per final arm. On the shadow edit, the nearest
`node` was a block-local null pointer. The lookup arm and the cold compiler
both returned `[0,0]` for guest arguments 0 and 1. Removing the local restored
`[0,11]`. Forcing the outer binding returned `[0,11]` on the shadow edit and
changed all three product hashes. The runner recorded that mismatch and exited 1.

## Source and raw evidence

The trial checkout was
`/home/agent/.openhands/worktrees/f994fc9f-f5a6-4ba9-b781-8fb1c181e311/6ab52ee0-b34e-4b54-9eea-e6194498af00`
at `12f30dbe116ebac2e6402f39e159a60d7672a77f`. Its untracked experiment
consisted of `world.patch`, `lookup.patch`, `stale.patch`, `prepare.sh` and
`run.sh` in this directory. The two Tower inputs in `minimal/` came from
`build/scope/minimal/`. The edit sequence is in the `scope.mjs` hunk of
`lookup.patch`. The f994fc9f and efac4ed8 checkpoint commits contained only the
19-line journal delta. The working directory also held the build and run records.

The [pickup archive](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/docs/evidence/browser_scope_lookup_f994fc9f.tar.gz)
contains the original files at their trial-relative paths. Its SHA-256 is
`1c21a2cf272e6c50d4c5a7525a77df5c79410dbc6513521bb29f63f462662d0d`.
From the root of the checkout containing this receipt, inspect it without
starting a compiler or browser.

```bash
packet=$PWD/docs/evidence/browser_scope_lookup_f994fc9f.tar.gz
evidence=$(mktemp -d)
tar -xzf "$packet" -C "$evidence"
(cd "$evidence" && sha256sum -c SHA256SUMS)
records=$evidence/build/records
jq -c '[.step,.candidate,.cold]' "$records/lookup-a.jsonl"
cat "$records/stale.exit" "$records/stale.time"
```

`original-paths.txt` inventories 67 original files. `setup-journal.patch` is
the tracked setup delta. The complete `build/records/` includes input checks,
three failed development builds (import order, generic expansion limit, pointer
conversion), intermediate 12-request runs, final provider build logs and raw
JSONL/timing files. `retained.jsonl` is an input from producer ef0aef8e. Its
ten requests and nine successful sibling Body/Lower entries belong to the
[earlier comparison](../browser_comparison_trace/README.md).
`build/scope/local-products/` contains the 14 IR, object and linked Wasm files
whose names are their SHA-256 digests.

## Checks on recovered records

All 13 step names, caller and subject hashes, and candidate/cold product or
diagnostic records matched across stock, world-a, lookup-a, lookup-b, world-b
and bounds. Each candidate matched its cold result. The bad edit produced
`Unknown local 'nope'` in `ops.tower` at byte 341. The five instrumented
arms ended every request with `trial.world_disposed`, including the rejected
edit. Each recorded 13 sibling Body entries and 12 Lower entries. Projecting
the ten overlapping revisions reproduced the retained product records.

In each of lookup-a, lookup-b and bounds there were 6,406 instrumented
`lookup.*` memory reads. The last three fields record registered, available
and refused histories. They were `0 0 0` on 521 reads, `0 2 2` on 521 and
`0 3 3` on 5,364. For example, the comment edit's first `lookup.scope`
read four bytes at 8384732, obtained 14887240 and recorded `0 3 3`.
The same callback succeeded on the history's own storage 34 times per arm.
These records show why this attempt could not use a predecessor history for
the live lexical read. The stale arm independently tests the observable effect
of picking the wrong declaration.

The table uses the original Node process counters. Each row covers one
sequence including fresh oracles, compilation, linking, guest execution and
recording. Slot 11 used Linux x64 and Node 24.22.3. The pickup saw a Xeon
E5-2676 v3 at 2.40 GHz, 24 logical CPUs and an 11.52-CPU cgroup quota on
the same host. The scripts serialize arms under `/tmp/tower-host-timing.lock`,
pin to CPUs 0–3 and use a fresh Node process per arm. Provider builds logged
four workers. The disposal control creates a one-worker checker world.
The logs establish neither filesystem cache temperature nor allocator peaks.

| Sequence order | Wall seconds | User + system seconds | Peak RSS KiB |
| --- | ---: | ---: | ---: |
| stock | 10.430 | 16.016 | 335972 |
| world-a | 17.823 | 25.435 | 410312 |
| lookup-a | 17.848 | 25.896 | 389376 |
| lookup-b | 17.873 | 26.016 | 408880 |
| world-b | 17.272 | 24.719 | 389936 |
| bounds | 19.721 | 29.394 | 415348 |

The original `comparison.log` is empty. Only the stale arm has a saved exit
code. The pickup checked the JSONL projections, trace endings, stale assertion
and product bytes directly. Full editor behavior and timings remain open.

## Replay under a separate qualification assignment

Use a disposable checkout at the original revision. The recovered scripts
import the checkout's Playground host and compiler-build modules, which
changed between the trial and pickup. From the recovery checkout, with
`evidence` set by the extraction above, the historical recipe is:

```bash
scratch=$(mktemp -d)
git clone -q --no-checkout . "$scratch/repo"
git -C "$scratch/repo" checkout -q --detach 12f30dbe116ebac2e6402f39e159a60d7672a77f
cp -R docs/research/browser_scope_lookup "$scratch/repo/docs/research/"
manifest=$evidence/build/records/manifest.json
cd "$scratch/repo"
trial=$PWD/docs/research/browser_scope_lookup
mkdir -p build/scope
cd build/scope
bash "$trial/prepare.sh" "$manifest"
bash "$trial/run.sh" records
```

The manifest records absolute slot-11 paths under `.kinmen-inputs/f994fc9f-f5a6-4ba9-b781-8fb1c181e311/`.
On a different host, stage both producer archives and the three named members,
then update their file paths in a copy of the manifest. Keep the receipt and
member hashes. The two producers are `ef0aef8e-7bd5-47cd-bede-10e2699a069e`
and `7d1220f4-ef46-5523-b6e5-bdc1701bdbe2`. Preparation also fetches Pages
commit `7248db2deddd416c837bc88922ec5b1aafa8665a`. The recipe writes to
`build/scope/records/`. The recovered historical logs were in `build/records/`.
The pickup verified the two input archives and three members, applied all
three patches to copies of the historical inputs and compared each resulting
file to the original prepared source. A fresh build and run remain for qualification.
