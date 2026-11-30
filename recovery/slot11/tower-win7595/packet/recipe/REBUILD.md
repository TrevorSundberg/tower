# Rebuild the ordinary Tower compiler

On a Linux x86-64 build host with the prerequisites for playground/scripts/build-native.sh,
start a private checkout at public Tower commit a580e70af42e67d5309c4121737fa9e21652a9dd.
Set RECIPE to the absolute path of this directory. Run from that checkout.

    set -eu
    test "$(git rev-parse HEAD)" = a580e70af42e67d5309c4121737fa9e21652a9dd
    for b in inputs/rc/rc-source.bundle inputs/xy/source.bundle inputs/conditional/source.bundle source.bundle; do
        git bundle verify "$RECIPE/$b"
        git pull --ff-only "$RECIPE/$b" main
    done
    test "$(git rev-parse HEAD)" = fe36feb7f0eb0f36a1d597779a3add3a68449322
    unset TOWER_BOOTSTRAP_COMPILER
    export TOWER_NATIVE_BUILD="$(mktemp -d)" TOWER_BUILD_JOBS=1
    bash playground/scripts/build-native.sh

The distributed driver and adjacent share directory come from the matched Linux
rebuild in assignment 146ab8dc. The ordinary Linux ELF SHA-256 is
76263eb6c4cfbfec293a653eb1703c5f2fa9518d8bc1600da06fff55c23e7be7.
The Linux packet records the host SDK and the original path-matched rebuild.
Use the package's linux/bin SPIR-V tools on PATH and linux/lib on LD_LIBRARY_PATH
when invoking a fresh driver directly. Compare emitted modules to the package
at jobs 1 and 4. See README.txt for the packaged compiler commands.
