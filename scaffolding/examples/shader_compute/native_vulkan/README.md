# A source-declared Vulkan compute artifact

The [selector](select.tower) binds the CPU function and the linked accessor
using ordinary Tower imports, functions and a nominal declaration attribute.

```tower
import tower;
import library.target_artifact;
import .transforms as kernels;

extern fn linked_mix_bytes(size: usize*): u8*;

[target_artifact(TargetArtifactKind.WordComputeShader, linked_mix_bytes)]
export fn selected_mix(): function(u32, u32) { return kernels.mix_word; }
```

The [application](main.tower) calls `selected_mix()(word)` in its CPU
reference loop. At build time the compiler evaluates the same selector
under strict staging. The selected Vulkan provider consumes the bound
export and the compiler defines the accessor from the validated SPIR-V.
The accessor writes the byte count and returns a process-lifetime borrow
of the aligned ELF data. The [memory consumer](linked.tower) supplies
that range to the frame. The module and pipeline live through the fence.

On Linux x86-64 install LLVM/Clang 19.1, the native GNU SDK, binutils,
SPIRV-Tools, the Vulkan loader and Khronos validation layer. From the
repository root, build the compiler once, then the app.

```sh
./playground/scripts/build_linux_x64.sh
rules=$PWD/scaffolding/examples/shader_compute/native_vulkan/Makefile
out=$PWD/build/guarded_words
mkdir -p "$out"
make -C "$out" -f "$rules" check
```

The application command run by Make is equivalent to the following, from
the output directory after building the recording host object. Here
`src` is the absolute scaffolding directory and `tc` is the built `tower`.

```sh
"$tc" "$src/examples/shader_compute/native_vulkan/main.tower" --jobs 1 \
  --target x86_64-pc-linux-gnu --foundation "$src/foundation.tower" \
  --providers "$src/library/graphics/providers/catalog.tower" --api vulkan \
  --shader-tools /usr --cc clang --sysroot / --link host.o \
  --link /usr/lib/x86_64-linux-gnu/libvulkan.so.1 \
  --link /usr/lib/x86_64-linux-gnu/libatomic.so.1 --depfile linked.d -o linked
./linked
```

Make accepts `TOWERC`, `SDK`, `HOST_SYSROOT`, `CC`, `VULKAN_LOADER` and
`ATOMIC_LIBRARY` for installations at other paths. The executable runs with
its system libraries, driver and validation layer in an empty app directory.
It compares the whole packet on completion, writes `readback.bin` (304
bytes) and reports the adapter, driver, queue, fence and validation count.
The check target independently compares the packet with `EXPECTED` and
validates the extracted ELF section. A second app shortens the linked span
by one byte and must fail before submission.

The implemented kind requires a defined exported scalar `fn(u32): u32`
within the word emitter's supported operations. Its compute entry is
`main`, workgroup (1,1,1), and its storage binding is group 0, binding 0,
stride 4. Explicit target or stage requests remain available through
`--emit shader`. This application path supports Linux GNU x86-64 and Vulkan.
A different provider or an unsupported entry gives a build diagnostic at
the selector. The kind field leaves other producers room to define their
own entry and output contracts.

For an edit check use a disposable checkout. Change the multiplier from
17 to 19 in `../transforms.tower`, run the same make and launch commands,
then restore 17. The source depfile rebuilds the executable on each edit
and the host object stays clean. After each build
`make -C "$out" -f "$rules" -q linked` exits zero. The stock and edited
packets hash to `d8c1664cce6b95e98a467528ee35cd26581f3a7272985190d45204df8869215b`
and `000ce322b2ba7f428bf261af3fa0bbedd84c5b636d70e579912f2dc9f69099de`.
Rename the module alias in the selector to preserve both results. Selecting
a different compatible export through the alias changes both calls.

The check also formats a [two-request program](request_check.tower) to
canonical Foundation and builds and executes that file. Its two accessors
must return different nonempty modules, one selected through an alias.
A third annotation of the same shape has an unrelated nominal type.
