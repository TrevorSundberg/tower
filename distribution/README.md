# Publishing Tower

See [Installing Tower](../docs/install.md) for the user commands. Each
successful main build of the Jenkins Tower job gets a GitHub release.
Both the portable release and the native development compiler use `tower`.
For packaging, use the native compiler by its full path. The portable
launcher on PATH cannot build or link the publisher.

## Choose the release line

[VERSION](VERSION) contains one line, `vMAJOR.MINOR.0`. Leave it alone for
an ordinary patch. For a minor or major change, edit it **in the commit
that introduces the change**. Describe any migration in the same commit.
Reserve v1 for the owner's explicit stability decision.

| Last published | VERSION in the successful revision | Next release |
| --- | --- | --- |
| v0.2.9 | v0.2.0 | v0.2.10 |
| v0.2.9 | v0.3.0 | v0.3.0 |
| v0.3.0 | v0.3.0 | v0.3.1 |
| v0.3.7 | v1.0.0, future example only | v1.0.0 |

The full local hook checks the line against the fetched main parent before
compiling the release driver. A depth-one Jenkins checkout can lack that
parent. It checks the format without fetching history. Wait for one line
change to publish before requesting another.

The publisher reads the line from the exact Jenkins revision. It accepts
only the current line, the next minor, or the next major with minor zero.
It rejects malformed, skipped and older lines on new revisions. Failed
and aborted builds use no version. Rebuilding a previously released
commit under a new Jenkins number advances the current patch. Retrying
publication for the same build verifies its existing tag. Publication
never writes a commit to main.

The latest release's `releases.txt` lists releases oldest first. Each
new build adds a `#jenkins NUMBER TAG COMMIT` record. The first release
of a commit also adds a two-column `TAG COMMIT` line, the same format
used by earlier releases. Both installers use that line for a stable
commit pin. To select a later rebuild, specify its tag. Both installers
verify the selected release's `release.txt` and archive checksum and
check the embedded compiler version.

## Standalone browser output

The installable command and the development compiler use the same
[writer and options](../docs/browser-programs.md). The full site build
compiles `browser.tower` with the SDK bridge and await support embedded.
The verified `targets/browser.wasm` is included in every package. It
wraps the Wasm image made by the installed compiler without downloading
tools or running user JavaScript during compilation. The packaging test
executes a generated module and checks that a failed compile preserves it.

## Portable build inputs

The offline driver passes a checked list of options to the cross compiler.
It creates a fresh module environment and LLVM state for each unit. Native
and portable builds share the option parser, code generation settings,
shader writer and text embedding rules. The default editor never needs
the command-line parser or the system C library linker.

The site ships one cross image. The release link adds the command-line
entry to the same compiler sources and LLVM libraries as the browser
link. The editable project still rebuilds the browser link. Its first-edit
object set excludes the offline command and its hosted ELF support.
The verified target directory also carries the native process providers,
JavaScript runtime modules and LLVM runtime inputs. See the
[command examples](../docs/install.md#libraries-shaders-and-build-tools).

## What the complete check does

The steps `download/` of the [complete check](../docs/ci/check.md) put the download
for the computer that they run on together. [download_checks.tower](download_checks.tower)
then uses it like somebody who has just unpacked it. It calls the launcher from
other folders, compiles programs, pages, libraries and shaders, looks at the errors
for wrong input, and makes sure that no source file or part of the compiler gets
overwritten. It runs the programs that this computer can run and links the same ones
for the other systems. [release_archive_test.tower](release_archive_test.tower) checks
which files anybody may run or read after unpacking an archive for Linux or macOS.

[installer_checks.tower](installer_checks.tower) makes a few releases itself, some with Node
and some with the native compiler, and installs them in an empty home folder. It asks for the
latest one, for a version and for a commit, installs the same one again, and goes on to newer
and older ones. It also breaks a release in every place that an installer looks at and takes
the network away. Then the version from before must still be there and selected.
A few lines in front of the installer take the place of the network and, on Windows, of the
PATH in the settings, so nothing of the computer changes.

## What Jenkins checks

Run the complete [Tower recipe](../AGENTS.md). Its CLI stage builds
[package.tower](package.tower) and runs the [version tests](version.tower).
It compiles [driver.tower](driver.tower) as Wasm and runs the [example](example).
An [invalid import](checks) must fail at the expected location. A
[dynamic import](example/dynamic.tower) must point users to the Playground
or the native development compiler. Both failures must leave the original
executable able to print `42`. During qualification the same CLI runs
[scalar rounding](checks/rounding.tower) on Linux x64 and links it for
Windows x64 using the checkout's math sources. It also links a [Windows event](checks/windows.tower)
that creates, signals, waits on and closes a handle. The local smoke test uses the line label.
Only published archives carry the allocated patch number.

The CLI check also extracts a small archive written with the release packager
and checks the entry modes. Linux and macOS tarballs allow a different user
to run the compiler from a read-only installation. The publisher keeps its
private umask. The SDK check verifies that the three runtime IR modules keep
Tower's module name across build directories.

## Run the post-build publisher

[The native download](../docs/native-download.md) describes what comes after this one, and the program for it.

Jenkins archives `site.tar.gz` and `site.sha256`. A single trusted Linux x64
publisher polls that job once a minute outside the build executors. The
publisher needs read access to the Tower job and Git repository, and
GitHub release access. Keep that access on the publishing host.

Use a private persistent directory `STATE` with a `bin` and a `node`
subdirectory. Run the following from a qualified checkout using the
release build's `NATIVE` directory. Prepare the Node 22.23.5 archives listed
in [node.sha256](node.sha256) from [Node](https://nodejs.org/dist/v22.23.5/).
Keep that cache available between polls.

```sh
mkdir -p "$STATE/bin" "$STATE/node"
(cd "$STATE/node" && sha256sum --check --strict "$OLDPWD/distribution/node.sha256")
cp -RL "$NATIVE/tower" "$NATIVE/share" "$STATE/bin/"
cp distribution/install.sh distribution/install.ps1 "$STATE/bin/"
"$NATIVE/tower" distribution/package.tower --library --emit object -o "$STATE/bin/package.o"
"$NATIVE/tower" --link-executable "$STATE/bin/package.o" "$NATIVE/guest-host-library.o" -o "$STATE/bin/package"
"$STATE/bin/package" --test
```

Provide Git, gh, jq, kinmen-team, Node 22.23.5, tar, gzip, xz, zip, unzip
and GNU file utilities. The compiler, SDK and runtime inputs must match
the qualified release toolchain. Rebuild the trusted binary after changes
to the publisher. Keep only one active publisher per repository.

For an upgrade, let the active poll finish and pause scheduling. Prepare a
fresh `bin` directory with the matching native compiler, resources, installers
and rebuilt `package`. Run `./package --test` there before replacing `STATE/bin`
and resuming polls. Preserve `node`, `cursor`, `working` and all build receipts.

Initialize `STATE/cursor` once to the **last consumed** Jenkins build number
followed by a newline. Preserve it on upgrades. Set `REPO` and `WASI_SDK_PATH`
to absolute paths. Schedule this command under the signed-in release user.

```sh
cd "$STATE" && bin/package --poll "$REPO" "$WASI_SDK_PATH/bin/wasm-ld"
```

Each poll locks the directory, checks the next job in order and waits for
a terminal result. Success requires a single revision on main, both
artifacts, a matching archive digest, the deployment manifest and the
matching installer sources. The compiler Wasm, built-ins, targets and
notices come from the verified site. The driver and bindings come from
the matching Git tree. For jobs already in flight at migration, the
publisher supplies the index-aware installers from its qualified copy.

For a user crontab, define the three absolute paths above and set
`PATH` to include the tools. The outer lock lets a minute pass quietly
while a longer upload is still running.

```cron
* * * * * cd "$STATE" && flock -n -E 0 schedule.lock timeout 15m bin/package --poll "$REPO" "$WASI_SDK_PATH/bin/wasm-ld" >>publisher.log 2>&1
```

The publisher tests the CLI, verifies the pinned runtimes, builds five
archives and verifies `SHA256SUMS`. It creates a draft targeting the
verified commit, uploads missing files and compares all ten GitHub
asset digests with local checksums. It checks the draft and the previous
latest release again before publication. The tag target, latest version
and assets are verified after publication. A per-build receipt stays in
`STATE/NUMBER`.

## Diagnose and recover

After creating a draft, the publisher can see an empty result while
GitHub updates its list. It retries that read after delays of 2, 4, 8
and 16 seconds. A conflicting draft or failed request stops the poll.

A failed poll leaves the cursor in place. Inspect the log and
`STATE/working` before the next attempt. Keep its `prepared` marker and
downloads together so retries can verify and resume the exact upload.
Never move a tag or replace public assets. A conflicting draft, mismatched
asset, missing job or expired archive requires investigation. The next
attempt can finish a matching draft or verify an already published commit.

Use a separate scratch directory with the same `bin` and `node` inputs for
a read-only rehearsal. Replace `NUMBER` with a retained build number.

```sh
bin/package --prepare "$REPO" "$WASI_SDK_PATH/bin/wasm-ld" NUMBER
```

For a new revision the rehearsed downloads are in `working/out`. Test
both `tower hello.tower` and `tower --run hello.tower` with them. To verify an existing release, run
`"$STATE/bin/package" --verify COMMIT` from an empty directory, using the
full lowercase commit ID. Neither command publishes a release.
