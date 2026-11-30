# Build and run

With this packet extracted, verify SHA256SUMS. The source bundle is bounded
to d941d739ff8ad0daf3be24c8b591f80f9fdaf0b3. Use a clean isolated Linux x64
checkout on main at that revision. The manager retains its bounded correction
on 5a4a9eb2. The assigned driver bundle on a580e70a supplies that prerequisite.
No rendering commits are needed to build the compiler.

```sh
packet=$PWD
sha256sum -c --quiet SHA256SUMS
cd "$CHECKOUT"
git bundle verify "$packet/source.bundle"
git pull --ff-only "$packet/source.bundle" main
(cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS)
TOWER_BUILD_JOBS=1 bash playground/scripts/build-native.sh
```

Use the documented LLVM 19 development environment. The ordinary build
selected the compiler in bootstrap/linux-x64 with no private override.
On slot 12 it ran in an unprivileged Debian 12 PRoot userspace with the
169 package hashes in build-sdk.sha256. sdk-run, get-sdk.sh and packages.urls
record its construction and invocation. Put the two manifest files under
driver/e for get-sdk.sh. After unpacking Debian packages, provide /bin/sh
as a symlink to bash in that private root. CMake needs /bin/sh for Ninja.
Use one outer build job. The two-job PRoot attempt crashed in Clang register
allocation and the clean one-job build completed all 51 actions. The first
opening pull in the shared workspace refused an unrelated unstaged edit.
The isolated checkouts used read-only object alternates to access pinned
objects after an initial fetch encountered an unavailable historical blob.

```sh
cd "$packet"
tar xzf tower-window-linux-x64.tar.gz
cd "Tower shaders"
sha256sum -c --quiet SHA256SUMS
./rebuild_shader vertex
./rebuild_shader fragment
spirv-val --target-env vulkan1.1 triangle.spv
spirv-val --target-env vulkan1.1 color.spv
./open_fragment --frames 120
```

RUN.md gives editable examples. The package installs the exact unstripped
driver and development resource tree. To run using a local build, set TOWERC
to its absolute towerc path before calling rebuild_shader. To rebuild the
window, put LLVM 19 opt and llc and x86_64-linux-gnu-ld on PATH and run
`./rebuild_window`. SYSROOT defaults to the Linux host root. The check here
used /tmp/tower12/sysroot for the Debian x86-64 CRT, libc, Vulkan and atomic
libraries. The package includes SDL and the source files recorded in the
reviewed window depfile.

A second clean build in a different directory reproduced the stripped driver
exactly. The unstripped symbol names include source paths. Only the leading
LLVM ModuleID comment changes across the nine generated runtime resources.
e/reproduction-checks.log verifies the remaining bytes. e/repro-compare.log
records both identities. e/fixed-build.log records the clean replay with the
original logical paths (/tmp/stages5117/src and /tmp/stages5117/native), using
the independent source checkout and fresh build directory via sdk-fixed.

For the original host-specific regression commands consult e/stages.sh,
e/compute.sh, e/run-window.sh, e/controls.sh, e/profile.sh and their logs.
The scripts use the path layout in env and display-env. The assigned
graphics and driver producer archives are extracted under graphics and
driver. The verified graphics archive supplies the original stage binaries,
RGB buffers and GFXReconstruct checks. The existing retained fragment and
compute references are under /tmp/vertex-a3b620d3/baseline and pilot. Archive
receipts are in input-manifest.json. The two *.map.gz files and the helper-only
diagnostic replay are separate from the normal production build.

That fixed-path build initially used a shorter explanatory comment. A
one-byte object difference disappeared after restoring the original source
extent with the corrected comment. The final replay rebuilt tower-driver.o,
relinked, and matched the full unstripped driver and all 59 resource files.
e/fixed-final.log and e/fixed-final.sha256 record this comparison. The
shipped compiler SHA-256 is
49e1ecfd4457e7bd794486ed08f1801a130e10aaf6448fdcbe97fc4052259421.
