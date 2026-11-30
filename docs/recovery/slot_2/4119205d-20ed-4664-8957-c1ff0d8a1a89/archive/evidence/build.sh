set -euxo pipefail
q=$PWD
cd source
test ! -e "$q/build"
test ! -e build/native
df -h .
uname -a
lscpu
nproc
llvm-config-19 --version
(cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS && sha256sum towerc)
env -u TOWER_BOOTSTRAP_COMPILER TOWER_BUILD_JOBS=4 TOWER_NATIVE_BUILD="$q/build" /usr/bin/time -v bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1 -DTOWER_DRIVER_TESTS=ON -DTOWER_EXECUTION_TESTS=ON
