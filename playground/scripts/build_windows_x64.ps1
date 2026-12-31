# Build and publish one fresh Windows x64 compiler package natively, with the
# Windows predecessor: no Docker, WSL, CMake or Ninja. The recipe itself is the
# Tower program scaffolding/tools/build_windows_x64.tower; this script only
# checks inputs, stages a directory and starts it, like build_linux_x64.sh.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File playground\scripts\build_windows_x64.ps1 NEW_OUTPUT_DIRECTORY
#
# TOWER_LLVM_ROOT: an LLVM 19 tree with bin\clang.exe, bin\lld-link.exe,
#   bin\LLVM-C.dll (+ its DLLs), lib\LLVM-C.lib and include\llvm\Config (see
#   bootstrap\README.md (Windows x64)). TOWER_BOOTSTRAP_COMPILER overrides the
#   checked-in predecessor. TOWER_BUILD_JOBS sets the parallel unit compiles.
# Use Visual Studio Build Tools and the Windows SDK by default. An LLVM
# installed with -UcrtArchive includes its own startup and import libraries.
param([Parameter(Position = 0)][string]$Output)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 3

function Fail([string]$Message) { [Console]::Error.WriteLine($Message); exit 2 }

$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
if (-not $Output) { $Output = Join-Path $root 'build\windows_x64' }
$Output = [IO.Path]::GetFullPath($Output)
if (Test-Path -LiteralPath $Output) { Fail "Output already exists: $Output" }

$pin = Join-Path $root 'bootstrap\windows-x64'
if ($env:TOWER_BOOTSTRAP_COMPILER) {
    $tc = [IO.Path]::GetFullPath($env:TOWER_BOOTSTRAP_COMPILER)
} else {
    # Every pinned member must match before the predecessor runs.
    foreach ($line in Get-Content -LiteralPath (Join-Path $pin 'SHA256SUMS')) {
        if ($line -notmatch '^([0-9a-f]{64})  (.+)$') { Fail "Malformed checksum line: $line" }
        $member = Join-Path $pin $Matches[2]
        if (-not (Test-Path -LiteralPath $member -PathType Leaf)) { Fail "Missing pinned member: $member" }
        $actual = (Get-FileHash -Algorithm SHA256 -LiteralPath $member).Hash.ToLowerInvariant()
        if ($actual -ne $Matches[1]) { Fail "Checksum mismatch: $member" }
    }
    $tc = Join-Path $pin 'tower.exe'
}
if (-not (Test-Path -LiteralPath $tc -PathType Leaf)) { Fail "Missing predecessor compiler: $tc" }

$llvm = $env:TOWER_LLVM_ROOT
if (-not $llvm) { Fail 'Set TOWER_LLVM_ROOT to the LLVM 19 tree (see bootstrap\README.md (Windows x64))' }
$llvm = [IO.Path]::GetFullPath($llvm)
$clang = Join-Path $llvm 'bin\clang.exe'
$linker = Join-Path $llvm 'bin\lld-link.exe'
$library = Join-Path $llvm 'lib\LLVM-C.lib'
$config = Join-Path $llvm 'include\llvm\Config'
foreach ($path in @($clang, $linker, $library, (Join-Path $config 'Targets.def'))) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Fail "Missing LLVM input: $path" }
}
$lanes = if ($env:TOWER_BUILD_JOBS) { $env:TOWER_BUILD_JOBS } else { '4' }
if ($lanes -notmatch '^[1-9][0-9]?$' -or [int]$lanes -gt 64) { Fail 'Expected TOWER_BUILD_JOBS in 1..64' }

# The builder needs UCRT imports in addition to the predecessor's kernel32.
$portable = Join-Path $llvm 'lib\llvm-mingw'
$env:TOWER_WINDOWS_UCRT_PATH = $null
if (Test-Path -LiteralPath $portable -PathType Container) {
    Write-Host "Using LLVM-MinGW startup and UCRT libraries from $portable"
    $kernel32 = Join-Path $pin 'lib\kernel32.lib'
    $ucrt = Join-Path $portable 'libucrt.a'
    $env:TOWER_WINDOWS_UCRT_PATH = '/libpath:' + $portable.Replace('\', '/')
} else {
    $kits = (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots' -Name KitsRoot10).KitsRoot10
    $sdk = Get-ChildItem -LiteralPath (Join-Path $kits 'Lib') -Directory |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'um\x64\kernel32.lib') } |
        Sort-Object { [version]$_.Name } | Select-Object -Last 1
    if (-not $sdk) { Fail "No Windows SDK with x64 import libraries under $kits" }
    $kernel32 = Join-Path $sdk.FullName 'um\x64\kernel32.lib'
    $ucrt = Join-Path $sdk.FullName 'ucrt\x64\ucrt.lib'
}

$src = Join-Path $root 'scaffolding'
$parent = Split-Path -Parent $Output
New-Item -ItemType Directory -Force -Path $parent | Out-Null
$stage = Join-Path $parent ('.tower-build.' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $stage | Out-Null
$saved = Get-Location
# LLVM-C.dll, which the compilers load, and the DLLs of clang and lld-link live in bin.
$env:PATH = (Join-Path $llvm 'bin') + ';' + $env:PATH
try {
    Set-Location -LiteralPath $stage
    $slash = { param($p) $p.Replace('\', '/') }
    & $tc (& $slash (Join-Path $src 'tools\build_windows_x64.tower')) --target x86_64-pc-windows-msvc --cc (& $slash $clang) `
        --bedrock (& $slash (Join-Path $src 'bedrock.tower')) --foundation (& $slash (Join-Path $src 'foundation.tower')) `
        --jobs 1 --link (& $slash $kernel32) --link (& $slash $ucrt) -o builder.exe
    if ($LASTEXITCODE -ne 0) { Fail 'Compiling the Windows builder failed' }
    $env:TC = & $slash $tc
    $env:SRC = & $slash $src
    $env:CLANG = & $slash $clang
    $env:LINKER = & $slash $linker
    $env:LLVM_LIBRARY = & $slash $library
    $env:LLVM_CONFIG_DIR = & $slash $config
    $env:LANES = $lanes
    $env:OUTPUT = & $slash $Output
    & .\builder.exe
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
    Set-Location -LiteralPath $saved
    Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
}
