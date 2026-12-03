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

This kit compiles edited Tower files in an ordinary Windows checkout using the
adjacent grammar, compute parameter module, assembler and validator. Authoring
runs locally on the CPU. From a writable project directory in PowerShell,
copy the two public examples and build them with the same flags you would
use for your own source. Set `$kit` to an absolute extraction path.

```powershell
$kit = 'C:\Tools\Tower shader compiler'
$flags = '--target','vulkan1.1','--shader-stage','compute','--workgroup-size','1x1x1','--indexed-storage','0:1','--jobs','1'
function Build-Compute($name, $entry) {
    & "$kit\towerc.exe" "$name.tower" @flags --entry $entry --depfile "$name.d" -o "$name.spv"
    if ($LASTEXITCODE -ne 0) { throw "towerc failed for $name" }
    & "$kit\spirv-val.exe" --target-env vulkan1.1 "$name.spv"
    if ($LASTEXITCODE -ne 0) { throw "Validation failed for $name" }
    (Get-FileHash "$name.spv" -Algorithm SHA256).Hash
}
Copy-Item "$kit\fixtures\allocate.tower","$kit\fixtures\record.tower" .
Build-Compute allocate allocate_effect_slot
Build-Compute record finalize_particle_commands
```

Both Vulkan entry points are `main`, with local size 1×1×1. Allocation reads
a 128-byte push constant block and accesses storage at set 0 binding 1.
Particle final binds control at set 0 binding 1 and commands at set 1 binding 2.
The first storage coordinate must agree with the source declaration. Each
successful depfile lists the imported Tower files and the two installed tools.
A rejected source or validator failure leaves the prior module and depfile intact.

Edit the copies, rebuild at the same paths, then restore the distributed sources.

```powershell
$ascii = [Text.Encoding]::ASCII
$p = (Resolve-Path allocate.tower).Path
[IO.File]::WriteAllText($p, [IO.File]::ReadAllText($p).Replace('* 30.0','* 29.0'), $ascii)
$p = (Resolve-Path record.tower).Path
[IO.File]::WriteAllText($p, [IO.File]::ReadAllText($p).Replace('.x = 1024;','.x = 1025;'), $ascii)
Build-Compute allocate allocate_effect_slot
Build-Compute record finalize_particle_commands
Copy-Item "$kit\fixtures\allocate.tower","$kit\fixtures\record.tower" . -Force
Build-Compute allocate allocate_effect_slot
Build-Compute record finalize_particle_commands
```

| Module | Original and restored SHA-256 | Edited SHA-256 |
| --- | --- | --- |
| allocate.spv | `1b6ead2de003c3d511fc41dd9808a2cafd8e534062dcfacb1d2476427d5bed33` | `9e8e7fd141a90e6acda03dcb84076ffaa2b571a4d52a65fa054ab28864f0d5f3` |
| record.spv | `17660dec5a802bd9790c9dd4696383a5fa5659a35cda099a2be1d343c109e6bd` | `edcdceda0f3a78105a3897c36c1dc69c2b8f24d6d2d2fe16399f759f90fe957a` |



## Rebuild from the source revision

On Debian 12 x64, use the checked-in Linux bootstrap, LLVM/Clang/LLD 19.1.7,
Debian MinGW-w64 10.0.0-3, the x64 POSIX GCC 12 MinGW toolchain, Make, zip
and unzip. The recipe lowers the Windows-target Tower units to optimized
LLVM IR, binds the compiler runtime using Tower's runtime_bind tool and
links COFF with the MinGW x64 CRT. Only the worker callback needs a PE export.

```sh
curl -fL https://storage.googleapis.com/spirv-tools/artifacts/prod/graphics_shader_compiler/spirv_tools/windows-vs2022-amd64-release/continuous/310/20261130-114933/install.zip -o spirv-install.zip
bash scaffolding/examples/shader_compiler_windows/package.sh spirv-install.zip tower-vulkan-compute-win64.zip
```

The packager checks the upstream ZIP, SHA-256
`9aed9d70fbfbf72283f3075a58c7cc9880b7ed38267e24afaca1b3413223b2b3`,
and the published Linux fixture distribution before assembly. The upstream
Windows executables identify SPIRV-Tools commit `ce1291d6`.
