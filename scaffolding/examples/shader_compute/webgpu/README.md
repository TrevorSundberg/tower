# Run Tower's checked word transform on WebGPU

Serve this directory from loopback on a machine with a WebGPU browser.

```sh
sha256sum --strict -c SHA256SUMS
python3 -m http.server 8080 --bind 127.0.0.1
```

Open http://127.0.0.1:8080/. The page reports the adapter, dispatched workgroups,
queue completion, mapped words, guard comparison and resource release. For the
nine fixture words the expected hexadecimal results are
`00000011 00000000 000000aa 000002df 00001111 80000022 80000011 00000033 00000022`.

## Storage and completion contract

Both binary fixtures are 304 bytes. The 256 leading bytes contain 0xa5 and
the 12 trailing bytes contain 0x5a. The nine little-endian u32 words between
them occupy bytes 256 through 291. The host borrows exactly those 36 bytes
through group 0 binding 0 as read/write storage. The shader indexes its
four-byte-stride array by global invocation x. With local size (1,1,1),
dispatch (9,1,1) reaches precisely the nine bound words. The module has no
shader-level bounds check. Changing the dispatch requires checking the
binding extent and device limits again.

The queue writes the entire fixture to STORAGE | COPY_SRC | COPY_DST.
One encoder dispatches the compute pass and copies the whole allocation
to a separate MAP_READ | COPY_DST buffer. After submission and queue
completion the page maps that buffer, copies the result into browser-owned
memory and compares every byte against the native Tower result. It unmaps
and destroys both buffers and destroys the device. Validation or byte
mismatches surface in the trace.

## Regenerate from the checked Tower source

Use the ordinary Linux x64 development compiler built by
`bash playground/scripts/build-native.sh` from the review bundle. Put
SPIRV-Tools on PATH. Set TC to that build's absolute towerc path,
NAGA_TGZ to the supplied naga-wasi-cli 0.1.0 archive, and NATIVE to the
native build directory containing guest-host-library.o. From this directory
run in Bash with Node 20+ and the LLVM 19 toolchain available.

```sh
set -eu
site=$PWD
work=$(mktemp -d)
cd "$work"
echo "ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c  $NAGA_TGZ" | sha256sum --strict -c -
tar xzf "$NAGA_TGZ"
"$TC" "$site/../transforms.tower" --target webgpu-spirv --shader-stage compute --entry mix_word -o mix_word.spv
spirv-val --target-env vulkan1.1 mix_word.spv
node package/bin/naga.mjs mix_word.spv mix_word.wgsl
cmp mix_word.spv "$site/mix_word.spv"
cmp mix_word.wgsl "$site/mix_word.wgsl"
"$TC" "$site/../transforms.tower" --library -o transforms.o
"$TC" "$site/../guarded_words.tower" --library -o guarded.o
"$TC" --link-executable guarded.o transforms.o "$NATIVE/guest-host-library.o" -o cpu
./cpu input >input.bin
./cpu expected >expected.bin
cmp input.bin "$site/input.bin"
cmp expected.bin "$site/expected.bin"
```

The CPU program links the same exported Tower function through the native
backend. On an extracted Linux SDK pass its root with `--sysroot` when linking.
The converter reads and writes files in its current directory.
