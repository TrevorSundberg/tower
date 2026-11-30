# Compile the window shaders with towerc

Build the development driver with the pinned bootstrap on Linux x64 using
`bash playground/scripts/build-native.sh`. Keep `towerc` beside its
`share/tower` resource tree. The host needs LLVM 19 and the SPIRV-Tools
executables `spirv-as` and `spirv-val` on PATH.

From this directory, run the ordinary driver on either editable source.

```sh
TC=../../../build/native/towerc
"$TC" triangle.tower --target vulkan1.1 --shader-stage vertex --entry vertex -o triangle.spv
"$TC" color.tower --target vulkan1.1 --shader-stage fragment --entry pixel -o color.spv
```

Select one exported function from the checked program, including imports.
Omitting the stage selects compute. All three stages emit a Vulkan 1.1
module with entry point `main`. The frontend, assembler, validation and
dependency tracking are shared. Use `--depfile FILE` for Ninja.

* Vertex takes an i16 index and a pointer to a record of four consecutive
  i16 fields named x, y, z and w. It returns void and must write each
  field. The wrapper reads VertexIndex, sign-extends each low 16-bit
  result, converts it to f32 and writes Position. The subset supports
  initialized scalar locals, reads, literals, add, subtract, multiply,
  AND and XOR. It rejects reads from the output and general pointer arithmetic.
* Fragment takes a u32 and returns a u32. Its argument is the integer
  part of FragCoord.x. The low three bytes of its result are R, G and B.
  Location 0 receives normalized RGB and opaque alpha. The subset supports
  initialized u32 locals, literals, reads, multiply, add, subtract, XOR
  and a single return.
* Compute takes a u32 and returns a u32. Each invocation transforms a word
  in the storage buffer at set 0 binding 0. See the compute example for
  its dispatch contract.

The Linux x64 window package includes this driver, the two sources and the
reviewed rendering window at cf554cf2. From the package run
`./rebuild_shader vertex`, `./rebuild_shader fragment` and
`./open_fragment --frames 120`. Use a Vulkan 1.3 desktop and a BGRA8 or
RGBA8 UNORM drawable. Change the x and y multipliers in triangle.tower
from 4 and 2 to 2 and 1 to cover the upper-left half. In color.tower
change `x * 65793` to `x * 197121` and `bands + 3351057` to
`bands - 6706500` to change the colors. Rebuild the edited stage and
reopen the window. A rejected body leaves the installed files in place.

The window source and its imports come from rendering revision
cf554cf2245b926e3a9e52c035b03276fd0ffad2. The window_source directory also
contains the pinned runtime IR used to link that window. To rebuild it with
the packaged driver, install LLVM 19 (opt and llc), GNU x86-64 binutils, the
Linux x64 C development files, Vulkan loader and libatomic. Run
`./rebuild_window`. Set SYSROOT to a Debian-style target root if needed.
`./open` runs the default castle and `./open_fragment` uses both shader files.
