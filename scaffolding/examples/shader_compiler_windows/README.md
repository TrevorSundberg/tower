# Tower Vulkan shader compiler for Windows x64

Extract the entire ZIP. Set `KIT` to its directory. From a writable project
directory, run these commands in cmd.exe. Replace the fixture paths with
your edited Tower sources to build your project.

```bat
set "KIT=C:\Tools\Tower shader compiler"
"%KIT%\towerc.exe" "%KIT%\fixtures\location_vertex.tower" --target vulkan1.1 --shader-stage vertex --entry vertex -o "vertex.spv"
"%KIT%\towerc.exe" "%KIT%\fixtures\location_fragment.tower" --target vulkan1.1 --shader-stage fragment --entry pixel -o "fragment.spv"
"%KIT%\spirv-val.exe" --target-env vulkan1.1 vertex.spv
"%KIT%\spirv-val.exe" --target-env vulkan1.1 fragment.spv
```

Both device entry points are `main`. The vertex reads VertexIndex and
InstanceIndex, uses zero descriptors and writes a flat unsigned 32-bit
value at location 15. The fragment reads that location. The expected
vertex SHA-256 is `d16fd4ee99021bf9a7736a23d292b445835dbed685179200bd17c50c884c8426`.
The fragment SHA-256 is `26516043f953825a25143686d504dd24e1a84e846143c1bec7efa9c9f67310e0`.

The executable reads the grammar, types and flat-location library from
`share\tower` beside itself and invokes the adjacent `spirv-as.exe` and
`spirv-val.exe`. PE imports for the compiler are KERNEL32 and MSVCRT.
The two SPIRV-Tools executables require the x64 Microsoft Visual C++ v14
redistributable (MSVCP140, VCRUNTIME140, VCRUNTIME140_1) and Universal CRT.
LLVM is required only on the Linux build host. The CLI uses the existing
Windows ANSI file APIs. Use paths representable in the active Windows code
page and within GetTempFileNameA's directory-length limit. Existing-file
identity checks require filesystem support for FileIdInfo. Keep source and
output names stable during a compile. The validator must succeed before the
driver replaces an output. Check each process exit code in a batch build.

`SOURCE` identifies the Tower source commit. `SHA256SUMS` covers the
executables, fixture sources, licenses and installed resources. To exercise
the edit, replacement, path and failure cases, supply a new scratch directory
on the same hard-link-capable volume as the kit.

```bat
call "%KIT%\fixtures\check.cmd" "%KIT%" "shader check results"
```

In the fractional kit, compile the stock fire-atlas vertex directly with

```bat
"%KIT%\towerc.exe" "%KIT%\fixtures\fire_vertex.tower" --target vulkan1.1 --shader-stage vertex --entry fire_vertex -o "fire.spv"
```

The batch check also validates this module and replaces it at the same path
after changing `instance % 4` to `instance % 2`. It checks both SHA-256
values against the Linux qualification, then submits `instance % 0` and
requires exit 1, the divisor diagnostic and the preceding edited bytes.
The stock and edited hashes are respectively
`3b2226646a29a0ca74a598d969d305fa676844d036ca675a34f06470399492cc` and
`77473a228a327e976c9da7dd18b884ddfb0134637d7d47a87f0c1c61f58b7ba1`.

## Vulkan compute authoring on Windows

The published Win64 shader kits cover the raster examples above. As of Tower
`2ced3c61`, source edits using `ComputeParameters` or `WordStoragePair` have
a qualified Vulkan compiler on Linux x64. Follow the [allocation build](../shader_compute/allocation/README.md#emit-with-the-pinned-compiler)
or the [two-buffer build](../shader_compute/storage_pair/README.md#build-and-inspect).
For unchanged PARTICLE_FINAL sources, the latter also documents a checksummed
shader ZIP that a Windows build can consume offline.

The Windows producer and native edit/restore qualification are tracked in
the [rendering journal](../../../docs/temporal-opcode-research-journal.md#windows-host-vulkan-compilation-of-edited-compute-sources).

## Rebuild from the source revision

On Debian 12 x64, use the checked-in Linux bootstrap, LLVM/Clang/LLD 19.1.7,
Debian MinGW-w64 10.0.0-3, the x64 POSIX GCC 12 MinGW toolchain, Make, zip
and unzip. The recipe lowers the Windows-target Tower units to optimized
LLVM IR, binds the compiler runtime using Tower's runtime_bind tool and
links COFF with the MinGW x64 CRT. Only the worker callback needs a PE export.

```sh
curl -fL https://storage.googleapis.com/spirv-tools/artifacts/prod/graphics_shader_compiler/spirv_tools/windows-vs2022-amd64-release/continuous/310/20261130-114933/install.zip -o spirv-install.zip
bash scaffolding/examples/shader_compiler_windows/package.sh spirv-install.zip tower-vulkan-fire-win64.zip
```

The packager checks the upstream ZIP, SHA-256
`9aed9d70fbfbf72283f3075a58c7cc9880b7ed38267e24afaca1b3413223b2b3`,
and the published Linux fixture distribution before assembly. The upstream
Windows executables identify SPIRV-Tools commit `ce1291d6`.
