# Native scalar recording fixture

Run from this directory with the rebuilt x86-64 GNU/Linux driver.

```sh
towerc guest.tower --library --execution-profile execution.profile \
  --raw-ir guest.ll --optimized-ir guest.opt.ll --depfile guest.d -o guest.o
towerc recorder.tower --library -o recorder.o
towerc caller.tower --link guest.o --link recorder.o -o caller
TOWER_EXPECT_TEMPORAL_TRACE=1 ./caller
```

The caller prints 42 after checking the exact event sequence, scalar bits, return
value and surrounding storage for disjoint, overlapping and identical buffers.
It also checks a dynamically indexed stack array, an unused guest load and two
equal-value stores. For the ordinary control, omit `--execution-profile`, use a
separate object path and run the same caller with `TOWER_EXPECT_TEMPORAL_TRACE`
unset. Compiling `bulk.tower` with the recording profile must diagnose the
unsupported memory move.

In a native x86-64 GNU/Linux build with `TOWER_DRIVER_TESTS=ON`, run
`ctest -R '^tower-temporal-scalar-' --output-on-failure` from the build
directory. The ordinary and tracked callers each link their own guest object
against the same recorder.

The profile file contains `tower.temporal.scalar.v1` followed by LF. Use the
guest depfile and include the compiler, invocation and all dependency contents
in build cache keys. Each tracked object carries the name in `.tower.execution`.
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
