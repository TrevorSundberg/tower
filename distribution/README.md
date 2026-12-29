# Publishing Tower

See [Installing Tower](../docs/install.md) for the user commands. The public
`tower` launcher runs a Tower command-line driver with a private copy of Node.
The WebAssembly compiler, target files and built-in modules come from the
same verified site as the playground. The development compiler remains
`towerc`. No part of the installed CLI fetches code at compile time.

## Choose a version

Use `v0.MINOR.PATCH` in [VERSION](VERSION). Start with `v0.1.0`. Increment
PATCH for compatible fixes. Increment MINOR and reset PATCH to zero for new
features or breaking changes. Document breaking changes and migrations in the
release notes. Reserve v1 for the owner's explicit stability decision.

Choose a fresh version before qualifying the release commit on main.
One version identifies one published commit. Never move a tag or replace
a published archive. Both installers resolve a commit via its VERSION file
and check that the release records exactly that commit in `release.txt`.
Other main commits may have the same VERSION file and have no release.

## Verify the compiler

Use the [complete Tower gates](../AGENTS.md#tower-jenkins-recipe). After
site packaging, `internal.sh` builds [package.tower](package.tower), builds
[driver.tower](driver.tower) as Wasm and runs it on the [example](example).
The [diagnostic check](checks) compiles an invalid import to the same output
path and requires exit code 1 and the source position of `missing`. The
original Linux executable must still print `42`. The Node bindings supply
the command line, local files and subprocesses. The driver selects the
target, validates options and names the output.

Wait for Jenkins to pass on the exact pushed commit. Check its archived
`site.tar.gz` against the Jenkins checksum, then verify the extracted
deployment manifest and compare the files to the qualified local package.
Use the extracted directory as `SITE` below.

## Build the downloads

From that checkout on Linux x64, set `NATIVE` to the native build directory,
`WASI_SDK_PATH` to the SDK from the recipe, `NODE_ARCHIVES` to a directory
with the five archives in [node.sha256](node.sha256) from the
[Node distribution](https://nodejs.org/dist/v22.23.5/), and `OUT` to a new
directory. Use absolute paths. Install tar, xz, gzip, zip and unzip. The
packager verifies the runtime archives before extraction, includes the
Node license and compiler notices, and creates the checksums.

```sh
work=$(mktemp -d)
"$NATIVE/towerc" distribution/package.tower --library --emit object -o "$work/package.o"
"$NATIVE/towerc" --link-executable "$work/package.o" "$NATIVE/guest-host-library.o" -o "$work/package"
"$work/package" "$NATIVE/towerc" "$WASI_SDK_PATH/bin/wasm-ld" "$SITE" "$OUT" "$(git rev-parse HEAD)" "$NODE_ARCHIVES"
(cd "$OUT" && sha256sum --check --strict SHA256SUMS)
```

Test the extracted packages and installers in disposable profiles. Check
latest, tag and commit selection, invalid pins, checksum failure, paths with
spaces, diagnostics, `tower hello.tower` and `tower --run hello.tower`.
Record the host used for each check, including emulation.

## Publish

Push an annotated tag for the verified commit with the repository hooks
enabled. Create a GitHub draft release for that existing tag. Upload just
`SHA256SUMS` and the eight files it lists (five archives, both installers and
`release.txt`). Check every remote asset digest and the tag target before
publishing the draft as latest. Confirm the public installer URLs and test
an install from the public release in an empty profile.

The site package also carries `install.sh` and `install.ps1` at its root.
Check both against the release digests at `https://tower-lang.org/` after
deployment before advertising the shorter URLs. The GitHub download links
work independently of site deployment.
