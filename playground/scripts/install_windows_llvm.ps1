# Install the LLVM 19 tree that the Windows x64 compiler pin uses, from the
# hash-pinned packages in bootstrap\windows-x64\llvm.json: no installer, no
# administrator rights. Every archive and every extracted file is checked.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File playground\scripts\install_windows_llvm.ps1 NEW_DIRECTORY [-Cache DIRECTORY] [-UcrtArchive ZIP]
#
# The result has bin\ (LLVM-C.dll for tower.exe, clang.exe for native Windows
# programs, lld-link.exe and wasm-ld.exe, and their DLLs), lib\LLVM-C.lib and
# include\llvm\Config. Put bin on PATH or beside tower.exe; pass the directory
# as TOWER_LLVM_ROOT to build_windows_x64.ps1. -Cache keeps verified archives.
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$Destination,
    [string]$Cache,
    [string]$UcrtArchive
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Set-StrictMode -Version 3

function Fail([string]$Message) { [Console]::Error.WriteLine($Message); exit 2 }
function Hash([string]$Path) { (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash.ToLowerInvariant() }

$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$manifest = Get-Content -Raw -LiteralPath (Join-Path $root 'bootstrap\windows-x64\llvm.json') | ConvertFrom-Json
$Destination = [IO.Path]::GetFullPath($Destination)
if (Test-Path -LiteralPath $Destination) { Fail "Destination already exists: $Destination" }
# Windows' own bsdtar reads both the zip container and the zstd payload.
$tar = Join-Path $env:SystemRoot 'System32\tar.exe'
if (-not (Test-Path -LiteralPath $tar)) { Fail "Missing $tar (Windows 10 1803 or later)" }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$parent = Split-Path -Parent $Destination
New-Item -ItemType Directory -Force -Path $parent | Out-Null
$stage = Join-Path $parent ('.llvm-install.' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$tree = Join-Path $stage 'tree'
New-Item -ItemType Directory -Path $tree | Out-Null
try {
    if ($UcrtArchive) {
        # The optional LLVM-MinGW UCRT archive supplies only x64 link inputs.
        # Keep the pinned LLVM 19 tools and their DLLs for both builds.
        if ((Hash $UcrtArchive) -ne '3a8a99a53ba23f48e8f9c41214e3170a97aeb1b0b7d9dd2eb4e2c514669a2797') {
            Fail 'Expected llvm-mingw-20261215-ucrt-x86_64.zip. See docs/ci/platform-checks.md.'
        }
        $prefix = 'llvm-mingw-20261215-ucrt-x86_64'
        $libs = Join-Path $tree 'lib\llvm-mingw'
        New-Item -ItemType Directory -Path $libs -Force | Out-Null
        $members = 'crt2.o','libmingw32.a','libmingwex.a','libucrt.a','libntdllcrt.a',
            'libuser32.a','libgdi32.a','libole32.a','libshell32.a','libdwmapi.a' |
            ForEach-Object { "$prefix/x86_64-w64-mingw32/lib/$_" }
        & $tar -xf $UcrtArchive -C $libs --strip-components 3 @members
        if ($LASTEXITCODE) { Fail 'Cannot extract the x64 UCRT inputs' }
        & $tar -xf $UcrtArchive -C $libs --strip-components 6 "$prefix/lib/clang/23/lib/windows/libclang_rt.builtins-x86_64.a"
        if ($LASTEXITCODE) { Fail 'Cannot extract the x64 compiler builtins' }
    }
    foreach ($package in $manifest.packages) {
        $name = Split-Path -Leaf ([Uri]$package.url).AbsolutePath
        $archive = Join-Path $stage $name
        $cached = if ($Cache) { Join-Path $Cache $name } else { $null }
        if ($cached -and (Test-Path -LiteralPath $cached) -and (Hash $cached) -eq $package.sha256) {
            Copy-Item -LiteralPath $cached -Destination $archive
        } else {
            Write-Host "Downloading $($package.url)"
            Invoke-WebRequest -UseBasicParsing -Uri $package.url -OutFile $archive
        }
        $actual = Hash $archive
        if ($actual -ne $package.sha256) { Fail "Checksum mismatch for $($package.url): $actual" }
        if ($Cache -and -not ($cached -and (Test-Path -LiteralPath $cached))) {
            New-Item -ItemType Directory -Force -Path $Cache | Out-Null
            Copy-Item -LiteralPath $archive -Destination $cached
        }
        $stem = [IO.Path]::GetFileNameWithoutExtension($name)
        $unpack = Join-Path $stage $stem
        New-Item -ItemType Directory -Path $unpack | Out-Null
        & $tar -xf $archive -C $unpack "pkg-$stem.tar.zst"
        if ($LASTEXITCODE -ne 0) { Fail "Cannot open $name" }
        $members = @($package.files.PSObject.Properties | ForEach-Object { $_.Name })
        & $tar -xf (Join-Path $unpack "pkg-$stem.tar.zst") -C $unpack @members
        if ($LASTEXITCODE -ne 0) { Fail "Cannot extract the pinned members of $name" }
        foreach ($member in $package.files.PSObject.Properties) {
            $target = Join-Path $tree $member.Value
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
            Move-Item -LiteralPath (Join-Path $unpack $member.Name) -Destination $target
        }
        Remove-Item -LiteralPath $archive, $unpack -Recurse -Force
    }
    foreach ($file in $manifest.files.PSObject.Properties) {
        $path = Join-Path $tree $file.Name
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Fail "Missing installed file: $($file.Name)" }
        if ((Hash $path) -ne $file.Value) { Fail "Checksum mismatch for installed file: $($file.Name)" }
    }
    Move-Item -LiteralPath $tree -Destination $Destination
    Write-Host "LLVM $($manifest.llvm) installed in $Destination"
} finally {
    Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
}
