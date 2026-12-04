# Sanitizer coverage of the .NET worker entry

The Intgine manager ran `workers-check 17` on Linux x86-64 using
`193a0623b57db078647266a48aecc7324aee3092`, .NET SDK 8.0.408,
CoreCLR 8.0.15, Debian LLVM 19.1.7, and an AMD EPYC 9684X guest with
`DOTNET_PROCESSOR_COUNT=2`. This was a functional check. The .NET thread
pool scheduled two disjoint ranges in the 17-body scene. CoreCLR owned
the managed state arrays and pinned them across each Tower call. The
shared object's link map contains the Tower object and its sanitizer
imports. The guest library has no allocator or thread-pool implementation.

| Check | Result |
| --- | --- |
| AddressSanitizer, native tick called by the managed host | Exited 0 with empty stderr. All 128 tick hashes matched the worker run, followed by the partition-boundary and tail checks. The tick contains 44 load and 4 store reporting sites in optimized LLVM. |
| ThreadSanitizer, same entry | Exited 66 before emitting a tick hash. Both reported access stacks end in `libcoreclr.so` (`+0x4a1308` and `+0x4a12ca`) beneath the free/malloc interceptors. |
| ThreadSanitizer, managed `math` command | Exited 66 with a memmove race in `libcoreclr.so+0x4ce66d`. This command uses only the managed arithmetic oracle. |

The address pass covers native instrumented accesses and the host checks the
caller-owned end guards. CoreCLR's managed object boundaries are outside
native ASan's allocator red zones. Leak detection was disabled. The thread
pass inserted 14 read and 10 write callbacks in the native tick. The mixed
managed/native execution has no passing race-sanitizer result. Both TSan
reports were preserved without a suppression.
[Worker diagnostic](tsan_workers.txt) · [Managed-only diagnostic](tsan_managed_math.txt)

## Reproduction

Use a separate copy of the standalone app for each sanitizer, with its normal
.NET assemblies and x64 native library. From the pinned checkout, set `tc`
to the public bootstrap, `app` to that copy, and `lib` to Clang 19's
`lib/linux` directory containing the shared sanitizer runtimes. Run in a
fresh output directory. Point `entry` to the absolute path of
`scaffolding/benchmarks/intgine/standalone/scene_abi.tower`.

```sh
"$tc" "$entry" --library --emit object --target x86_64-pc-linux-gnu \
    --cc clang-19 --optimized-ir scene.opt.ll -o scene.o

# Use mode=address or mode=thread in a separate output directory.
case "$mode" in
    address) passes=asan; runtime="$lib/libclang_rt.asan-x86_64.so" ;;
    thread) passes='tsan-module,function(tsan)'; runtime="$lib/libclang_rt.tsan-x86_64.so" ;;
esac
sed -E "s/^(define .* )#([0-9]+) \\{$/\\1sanitize_${mode} #\\2 {/" scene.opt.ll > request.ll
opt-19 -passes="$passes" -S request.ll -o instrumented.ll
llc-19 -filetype=obj -relocation-model=pic instrumented.ll -o instrumented.o
ld.lld-19 -shared -z defs -Map=link.map -soname libintgine_fixture.so \
    instrumented.o "$runtime" -o "$app/libintgine_fixture.so"
DOTNET_PROCESSOR_COUNT=2 ASAN_OPTIONS=halt_on_error=1:detect_leaks=0 \
    TSAN_OPTIONS=halt_on_error=1 LD_PRELOAD="$runtime" \
    dotnet "$app/Standalone.dll" workers-check 17 > workers.out 2> workers.stderr
```

The optimized input IR SHA-256 was
`ea99addb341d939bc9fbeb54f91f9fdd2176def4474455fc84ab95f9b9c467af`.
The ASan output was 1,024 bytes with SHA-256
`bf35eb6d9ebfa939a3032807553b5086f7fa3d24a90705710ff0cbc6643ce367`.
