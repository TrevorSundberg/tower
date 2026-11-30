set -euxo pipefail
q=$PWD
cd source
env -u TOWER_BOOTSTRAP_COMPILER TOWER_BUILD_JOBS=4 TOWER_NATIVE_BUILD="$q/build" /usr/bin/time -v bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1 -DTOWER_DRIVER_TESTS=OFF -DTOWER_EXECUTION_TESTS=OFF
sha256sum build/native/towerc "$q/prior/evidence/compiler/towerc"
