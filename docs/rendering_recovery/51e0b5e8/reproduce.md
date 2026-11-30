# Reproduction

Use the assigned source checkout, a separate writable scratch directory and the public GitHub repository TrevorSundberg/tower. The source checkout is not a verifier output directory.

1. Export the exact playground from main and unpack the public GitHub codeload tarball for the Pages commit into its expected dist location. On this worker the existing Playwright installation and Chrome libraries were reused.

```sh
git archive aba5973a74dfde35285f7e7d0b51a9379f8732d1 playground | tar -x -C "$scratch"
mkdir "$scratch/playground/dist"
curl -qfsSL https://codeload.github.com/TrevorSundberg/tower/tar.gz/1e30beadcaddd42e3249b217f81cfe4dcb7fe8bf -o "$scratch/pages.tar.gz"
tar -xzf "$scratch/pages.tar.gz" --strip-components=1 -C "$scratch/playground/dist"
ln -s /tmp/tower-ff511d/runner/node_modules "$scratch/playground/node_modules"
cd "$scratch/playground"
export LD_LIBRARY_PATH=/tmp/tower-ff511d/libs/usr/lib/x86_64-linux-gnu
node scripts/verify-deployment.mjs https://tower-lang.org/
```

2. Independently fetch both published refs, compare each extracted file's git hash-object --no-filters output with the GitHub recursive tree, and check every SHA-256 from the qualified manifest using sha256sum --check. The Codeload transport archive is a GitHub export. The pre-receipt archive digest in this packet comes from the committed receipt and prior receiver validation.
3. Use probe.sh OUT NAME=URL ... for the ordinary public GETs and CI API endpoints. Each .log records the UTC start, final URL, status, redirects, byte count, elapsed time, curl exit and SHA-256. The corresponding .headers contains the whole redirect chain and server dates. The initial HTTP, www and former Pages URLs respectively were http://tower-lang.org/, https://www.tower-lang.org/ and https://trevorsundberg.github.io/tower/. Use asset-get.sh OUT NAME with the union of public and expected manifest paths to repeat the content checks. compared.json contains the actual, published Git and older live manifest digests. project-delta.json compares editable project rows by path. The monitor records ordinary receipt and manifest GETs about once per minute.
4. Read the exact-SHA Actions, check runs, statuses, deployments and Pages jobs/artifacts JSON in the initial and ci directories and the later snapshots. Endpoint URLs are in the adjacent logs. Project checks are read-only and use public REST GETs. No new test or publication run is part of the procedure.
