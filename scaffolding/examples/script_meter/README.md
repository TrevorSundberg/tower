# Build an application with an editable module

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

Both programs print 22. The meter imports `meter.tower` with `import dynamic`;
the module loads `left/scale.tower` and `right/scale.tower` as distinct
ordinary imports. The build installs the three files beside the executable.
Edit an installed scale, for example make the left scale multiply by 4, and
the next launch prints 27: when an installed file differs from the build, the
program compiles it before its first call. A program that keeps running
reloads the edit at once, as [`dynamic_reload`](../dynamic_reload/README.md)
shows. The static control imports `meter` as an ordinary module and ships as
one executable. [Meter](main.tower) · [Static control](static_control.tower)

The installed files keep their paths relative to the directory of the
application entry; the language and library sources the module uses go under
`share/tower`. The executable depfile includes the sources, explicit link
inputs, the selected runtime and the dynamic import runtime. The build host
needs the Linux GNU development SDK and Clang. The installation also contains
the LLVM library the runtime compiles with.

Build separate applications in separate directories and freeze inputs during
a build. Rebuilding installs the current source versions over editable copies.
A fresh output directory also avoids carrying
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
root. Object emission keeps the existing object and depfile contract.
