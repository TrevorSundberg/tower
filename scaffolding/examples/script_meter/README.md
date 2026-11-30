# Build an application with an editable script

Build the Linux x64 development compiler from the checkout. Use an existing,
application-owned output directory. The ordinary driver accepts spaces in
source and output paths.

```sh
bash playground/scripts/build_linux_x64.sh build/script-sdk
mkdir -p "build/Fare meter" build/static-meter
build/script-sdk/towerc scaffolding/examples/script_meter/main.tower \
  --jobs 1 -o "build/Fare meter/meter" --depfile build/meter.d
build/script-sdk/towerc scaffolding/examples/script_meter/static_control.tower \
  --jobs 1 -o build/static-meter/meter
meter="$PWD/build/Fare meter/meter"
(cd / && "$meter")
build/static-meter/meter
```

Both programs print 22. The native host opens the descriptor declared in
`entries.tower`. Its script loads `left/scale.tower` and `right/scale.tower` as
distinct ordinary imports. Editing an installed scale changes the next
launch. Adding an import to a source scale and rebuilding installs the newly
resolved file. The static control calls the same entry directly and ships as
one executable. [Host](main.tower) · [Descriptor](entries.tower) · [Static control](static_control.tower)

Script paths start at the directory of the application entry and retain that
relative spelling under the installed executable. Use relative project paths
with named components. The driver validates each script with the same
declaration and byte-region entry contract used by the runtime resolver.
It ships the observed project files and the used language/library sources
under `share/tower`. The executable depfile includes the sources, explicit
link inputs, selected runtime and script archive. The build host needs the
Linux x64 GNU development SDK and Clang. The distributed executable on that
target uses the ordinary Linux thread transport.

Build separate applications in separate directories and freeze inputs during
a build. Rebuilding installs the current source versions over editable copies.
If a leftover installed file would shadow an absent resolver input, the build
reports the conflicting path. A fresh output directory also avoids carrying
unused files from older releases. The Linux driver holds an exclusive advisory lock on the install directory
through staging, linking and publication. A competing package build reports
the busy directory. Keep other writers out of the directory during a build.

Publication installs the executable last. Each replacement exchanges its
staged file with the old name using `renameat2`. The old inode stays at the
staged name until the final rename succeeds. On a rename failure the driver
restores earlier replacements in reverse order, removes new files and removes
the directories it created. A failed restoration reports the destination
and the path holding the previous file. Readers that need a single revision
should open the application after the build exits. Process termination or
power loss during publication can require manual recovery.

The supported package entry is ordinary Tower source with a single compilation
root. Additional `--unit` inputs using the script library receive a diagnostic.
Object emission keeps the existing object and depfile contract. Native links
from previously emitted objects or flattened Foundation lack the source
expansion metadata used by this packager. The browser worker can identify
the same declaration from its checked document and expansion metadata.

## Try the Linux x86-64 build

Download the [runnable applications](https://raw.githubusercontent.com/TrevorSundberg/tower/6846ed520d1aa00831b05b5148591392d7c58c14/downloads/3eb2381f-script-apps-linux-x64.tar.gz)
and extract them in an empty directory. Run `sha256sum -c SHA256SUMS` there.
Run `./apps/meter/app` to see 22, or `./apps/meter-edited/meter` to see 30.
Both can run from any working directory.

For a live input edit, keep `./apps/session/host` open. In another terminal,
write the two bytes `P0` to `apps/session/scripts/score.tower.input` using
`printf P0 > apps/session/scripts/score.tower.input`. Enter `b` in the host.
Write `P1` to the file and enter `f`, then write `Q1` and enter `f` again.

| Input | Score | Compilations | Guest reruns |
| --- | ---: | ---: | ---: |
| P0 | 42 | 1 | 0 |
| P1 | 42 | 1 | 0 |
| Q1 | 44 | 1 | 1 |

The script reads the first byte. Replacing the second byte leaves that read
unchanged. Replacing the first byte reruns its consumer. The host prints
once per request, including when the guest work is reused. Use `b` after
editing the script source to ask the same session to load the edit. For
automatic file notifications and native guest code, use the
[watched script host](../script_import/README.md).

To build the meter yourself, extract the [matching development SDK](https://raw.githubusercontent.com/TrevorSundberg/tower/6846ed520d1aa00831b05b5148591392d7c58c14/downloads/722cb137-script-sdk-linux-x64.tar.gz)
and use `frozen-sdk/towerc` in the commands above. The SDK uses the system
LLVM 19.1 development toolchain. The runnable applications need glibc.
