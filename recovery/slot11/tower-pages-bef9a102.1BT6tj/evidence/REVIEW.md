# Pages selection for run 46243055851

The historical decision is bounded to three exits. The workflow does not record which one it took. The ordinary selector first obtained HTTP 200 and a well-formed candidate SHA. It then exited successfully at the candidate-to-main guard, at equality with the current public receipt, or at the public-to-candidate guard. In the compare API, base...head must return ahead or identical for candidate...main and must return ahead for previous...candidate. Empty or unexpected comparison output also misses the guard. A behind candidate on the same main history is eligible at the first guard because main is ahead of it. The comparison direction matters here.

The prepare log prints neither pending message, nor the checksum line emitted on the archive path. The script has zero output lines between the end of the runner's command banner and evaluation of job outputs. Its two HTTP 202 branches therefore do not fit this run. All three remaining exits precede the revision receipt and archive requests. There was no artifact upload and the publish job never ran. The candidate SHA, sampled head, previous receipt and Git comparison results at selection time are unavailable.

GitHub Actions run **134**, ID 46243055851, attempt 1, was a successful push run for aba5973a74dfde35285f7e7d0b51a9379f8732d1. Prepare job 141283967576 succeeded, publish job 141284001260 was skipped, and artifact count was 0. The GitHub job-log connector could read the log despite the earlier public HTTP 403. The packet retains a fingerprint and the two adjacent runner timestamps, excluding the log's environment display. The retained delivery-variable lookup returned HTTP 401. The connected commit-status interface returned no entries for the integration or the qualified source. All recorded check runs were from GitHub Actions. The worker has no separate role-authorized Jenkins run receipt for this delivery. A Jenkins number, source checkout and outcome remain unknown.

The qualified Git distribution was 1e30beadcaddd42e3249b217f81cfe4dcb7fe8bf at source f94cae7bf935cde3be6bd117bc6bb81277f68224. Host 4 observed a580e70af42e67d5309c4121737fa9e21652a9dd after selection. Its two verifier runs each exited 1 on the manifest digest before either viewport. Git ancestry alone cannot identify what Jenkins offered to the workflow. The historical source of the selection and hosted acceptance remain open. The next scheduled selection can provide evidence for its own decision.

## Review commit

5f248074705efa4ac506760e39b847c3091366c3 has one parent, the assigned integration aba5973a74dfde35285f7e7d0b51a9379f8732d1. Its two changed paths are .github/workflows/pages.yml and docs/temporal-opcode-research-journal.md. The bundle contains just this local commit relative to its parent. The patch labels prepare and publish decisions with their public revisions, comparison outcomes or HTTP status. It preserves the previously successful skip for an unavailable prepare comparison and the nonzero exit for a failed publish lookup. Client error output is bounded to a fixed operation label and exit code. Logs from the synthetic after cases appear in decisions.log.

## Evidence and replay

input-receipts.json contains the verified prior input hashes, job statuses and receipt identities. prepare-log-observation.json records the direct read of the historical job. The connector calls were github.fetch_workflow_job_logs(TrevorSundberg/tower, 141283967576) and github.get_commit_combined_status on aba5973a and f94cae7b. The latter returned two empty lists. Prior GitHub, verifier and hosted evidence is in assignment 51e0b5e8-7128-4ec3-a559-e17c17fdd76c, identified by its SHA-256 in input-receipts.json.

Run these commands in a Tower checkout containing the parent. Set packet to the extracted evidence directory. The bundle fetch is local and writes FETCH_HEAD. The two workflow bodies are parsed from YAML and run through Bash using synthetic GitHub CLI and HTTP functions. The replay checks request arguments, request order, exits, GITHUB_OUTPUT bytes, extracted content, JSON receipts and absence of synthetic secrets, private URLs, headers and raw body canaries in the new diagnostics. No Actions, Jenkins, GPU, browser or publication job is invoked by the replay.

```bash
set -euo pipefail
base=aba5973a74dfde35285f7e7d0b51a9379f8732d1
tip=5f248074705efa4ac506760e39b847c3091366c3
(cd "$packet" && sha256sum -c SHA256SUMS)
git bundle verify "$packet/diagnostic.bundle"
git fetch "$packet/diagnostic.bundle" main
test "$(git rev-parse FETCH_HEAD)" = "$tip"
git diff --check "$base" "$tip"
git diff "$base" "$tip" -- .github/workflows/pages.yml
tmp=$(mktemp -d)
git show "$base":.github/workflows/pages.yml > "$tmp/before.yml"
git show "$tip":.github/workflows/pages.yml > "$tmp/after.yml"
bash "$packet/replay.sh" "$tmp/before.yml" before "$tmp/old" > "$tmp/old.tsv"
bash "$packet/replay.sh" "$tmp/after.yml" after "$tmp/new" > "$tmp/new.tsv"
cmp "$tmp/old.tsv" "$tmp/new.tsv"
cmp "$packet/cases.tsv" "$tmp/new.tsv"
cmp "$packet/decisions.log" "$tmp/new/decisions.log"
```

Host 11 used Bash 5.2.15, jq 1.6, GNU tar/sha256sum, Python 3.13.18 for the workflow's data-filter archive extraction and system Python 3.11.2 with PyYAML 6.0 for parsing. Set YAML_PYTHON to a Python with PyYAML if separate. Python 3.11.2 on this host lacks tarfile's filter parameter. jq was available in the existing local SDK, with its matching libjq and libonig. GNU_TIME optionally names a GNU time executable. The measurement made three pairs in before/after, after/before, before/after order, using one case at a time. time.tsv records per-step wall, user and system seconds and peak RSS in KiB. Timing precision is 0.01 s. Short paths can round to zero. Hardware was Intel Xeon E5-2699 v4, CPUs 0–87, CPU quota 1056000/100000. The measurement covers serial Bash and fixture processes only. All 30 outcomes repeated. YAML comparison with both step run strings removed found all other fields equal.

The initial shared-checkout pull fetched the distribution ref. It began rebasing 19 unpublished commits onto a main 568 commits ahead of their base. The worker stopped and aborted its rebase, verified the original clean checkout at a26bba276e1fec13339ffa22aa2edd9e000a95c6 and made the review commit on a separate local main at the assigned public base. The sparse review clone initially lacked a promised blob. Setting its ordinary origin as the partial-clone promisor, restoring the exact parent index tree and reapplying the sparse checkout resolved it. The first commit invocation lacked a Git author in the clone. The successful invocation reused the source checkout's local author identity. The post-commit git pull --rebase reported up to date. A separate receiver verified and fetched the bundle against its parent, compared the workflow bytes and reran all 30 cases successfully. Worker publication and external deployment were outside this assignment. Manager review and observation of the next normal workflow remain pending.
