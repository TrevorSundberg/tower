# Oracles of the SIMD library tests

`scaffolding/library/simd128_test.tower` and `sse2_test.tower` compare each operation's digest with
tables printed by these C programs. They apply the same operations, in the same order, to the same
23 edge-case vectors and print one FNV-1a digest per operation (`name digest`), then the digest of
all of them.

- `simd128_oracle.c` uses clang's `wasm_simd128.h` and runs as WebAssembly:
  `clang --target=wasm32-wasip1 -msimd128 -O1 simd128_oracle.c -o oracle.wasm`, then
  `wasmtime oracle.wasm` (Node's WASI gives the same digests).
- `sse2_oracle.c` calls the real SSE2 intrinsics of `<emmintrin.h>`:
  `clang -O1 -msse4.1 sse2_oracle.c -o sse2_oracle && ./sse2_oracle` on x86-64 (`mm_insert_epi32` is SSE4.1).

To change an operation or an input, change the C program and the Tower test together and paste the
new digests (the second column) into the test's table.
