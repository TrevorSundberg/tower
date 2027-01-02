# Native scalar recording fixture

The [project entry](project.tower) builds and runs the ordinary and tracked
callers with a shared recorder. Start at the repository root with a rebuilt
Linux x64 compiler. Use a dedicated working directory for the products.

```sh
root=$PWD
mkdir -p build/temporal-scalar
build/native/tower scaffolding/tests/temporal_scalar/project.tower -o build/temporal-scalar/scalar-project
(
  cd build/temporal-scalar
  TOWERC="$root/build/native/tower" TOWER_SCALAR_SOURCE="$root/scaffolding/tests/temporal_scalar" CC=clang ./scalar-project
)
```

Each caller prints `42` after checking the event sequence, scalar bits, return
value and surrounding storage for disjoint, overlapping and identical buffers.
It also checks a dynamically indexed stack array, an unused guest load and two
equal-value stores. The project unsets `TOWER_EXPECT_TEMPORAL_TRACE` for the
ordinary caller and sets it for the tracked caller. The ordinary bulk copy
must compile. The tracked copy must fail with the scalar profile diagnostic
for an unsupported `llvm.memmove` call.

For separate cases in a native GNU/Linux x64 build with `TOWER_DRIVER_TESTS=ON`,
run `ctest -R '^tower-temporal-scalar-' --output-on-failure` from the build
directory. CTest builds the entry once, selects each `TOWER_SCALAR_STEP` and
arranges its prerequisites. Leave that variable unset for the full project.
The compiler defaults to `tower` on PATH, the source directory to the
working directory and the C compiler to `clang`.

The [guest builder](../../tools/guest_object_linux.tower) passes the tracked
profile `tower.temporal.scalar.v1` and its final LF through an inherited
anonymous file. Each tracked object carries the name in `.tower.execution`, on
Windows and macOS among its other constants, as `__tower_temporal_scalar_v1`.
The LLVM module carries an error-on-conflict profile flag and a module-local
`!tower.temporal.site` identity on each generated recording call.

Each supported scalar access to caller-owned storage calls the archived `builtin_temporal_load(ptr, size_t)` or
`builtin_temporal_store(ptr, uint64_t, size_t)`. The runtime performs the access.
The recording fixture uses byte copies at the caller's actual addresses and logs
each address, width, value and direction. It supports one synchronous caller.
The caller provides `temporal_test_trace()` to supply log storage.

Guest calls may target private functions defined in the same module. The driver
rejects additional compilation units, external and indirect calls, module
storage requiring registration, escaping stack addresses and unsupported
memory effects. Direct private stack accesses retain ordinary LLVM semantics.
LLVM promotes eligible slots before inserting callbacks, including when general
optimization is disabled. The profile covers scalar memory recording. Historical
repair, allocation lifetimes and dynamic control dependencies require additional
runtime and compiler support.
