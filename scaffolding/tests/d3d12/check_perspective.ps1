# Run in the Linux preparation directory under an x64 SDK developer shell.
param(
    [ValidateSet('warp','hardware')] [string]$Adapter = 'warp',
    [switch]$ShadersOnly,
    [switch]$CheckLinkInputs,
    [string]$Fxc = "$env:WindowsSdkVerBinPath/x64/fxc.exe"
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/link_samples.ps1"
$fxcPath = (Resolve-Path $Fxc).Path
$stages = 'vertex','fragment','three_quarter/fragment'
$manifest = @(
    ('fxc = ' + $fxcPath.Replace('$','$$')),
    'rule compile',
    '  command = "$fxc" /nologo /O3 /E main /T $profile /Fo $out $in',
    'rule inspect',
    '  command = "$fxc" /nologo /dumpbin /Fc $out $in',
    'rule copy',
    '  command = cmd /c copy /b /y "$in" "$out" >nul',
    'build three_quarter/vertex.cso: copy vertex.cso'
)
foreach ($stage in $stages) {
    $profile = if ($stage -eq 'vertex') { 'vs_5_0' } else { 'ps_5_0' }
    $manifest += "build ${stage}.cso: compile ${stage}.hlsl | $(NinjaPath $fxcPath)"
    $manifest += "  profile = $profile"
    $manifest += "build ${stage}.asm: inspect ${stage}.cso | $(NinjaPath $fxcPath)"
}
[IO.File]::WriteAllLines("$PWD/stages.ninja", [string[]]$manifest)
& ninja -f stages.ninja
if ($LASTEXITCODE) { throw 'Perspective FXC build failed' }

foreach ($stage in $stages) {
    $profile = if ($stage -eq 'vertex') { 'vs_5_0' } else { 'ps_5_0' }
    if (Select-String -Quiet -Path "$stage.asm" -Pattern '^\s*dcl_(constantbuffer|resource|sampler|uav)') {
        throw "Unexpected shader resource in $stage.cso"
    }
    $required = if ($stage -eq 'vertex') {
        '^// TEXCOORD\s+0\s+xy\s+\d+\s+NONE\s+int\s+xy\s*$'
        '^// TEXCOORD\s+1\s+x\s+\d+\s+NONE\s+float\s+x\s*$'
        '^// TEXCOORD\s+0\s+x\s+\d+\s+NONE\s+float\s+x\s*$'
        '^// SV_Position\s+0\s+xyzw\s+\d+\s+POS\s+float\s+xyzw\s*$'
    } else {
        '^// TEXCOORD\s+0\s+x\s+\d+\s+NONE\s+float\s+x\s*$'
        '^dcl_input_ps linear v\d+\.x\s*$'
        '^// SV_Target\s+0\s+xyzw\s+0\s+TARGET\s+float\s+xyzw\s*$'
    }
    foreach ($pattern in (@("^$profile$") + $required)) {
        if (!(Select-String -Quiet -Path "$stage.asm" -Pattern $pattern)) {
            throw "Missing DXBC declaration in $stage.cso ($pattern)"
        }
    }
}

Get-FileHash vertex.cso, fragment.cso, three_quarter/fragment.cso
if ($ShadersOnly) { return }
Link-Samples @('perspective') 'perspective_provider.obj' '../d3d12_runtime.obj' 'link.exe'
if ($CheckLinkInputs) {
    Check-SampleLinkInputs 'perspective' @('perspective_provider.obj') '../d3d12_runtime.obj'
}
$exe = (Resolve-Path perspective.exe).Path
$captures = (New-Item -ItemType Directory -Force captures).FullName
$env:TOWER_D3D12_ADAPTER = $Adapter
foreach ($name in 'original','three_quarters','wrong_reference','restored') {
    $edited = $name -in 'three_quarters','wrong_reference'
    $env:TOWER_D3D12_PERSPECTIVE = if ($name -eq 'three_quarters') { 'three_quarters' } else { 'original' }
    $directory = if ($edited) { 'three_quarter' } else { '.' }
    Push-Location $directory
    try {
        if (Test-Path d3d12_sample.rgba) { Remove-Item d3d12_sample.rgba }
        & $exe > "$captures/$name.log"
        $status = $LASTEXITCODE
        Get-Content "$captures/$name.log"
        if (!(Test-Path d3d12_sample.rgba -PathType Leaf)) { throw "Missing fresh $name capture" }
        Move-Item d3d12_sample.rgba "$captures/$name.rgba" -Force
        if ($name -eq 'wrong_reference') {
            if ($status -ne 1 -or !(Select-String -Quiet -Path "$captures/$name.log" -Pattern '^D3D12 perspective pixels differ$')) {
                throw "Expected a pixel rejection for $name (exit $status)"
            }
        } elseif ($status) { throw "$name failed on $Adapter (exit $status)" }
    } finally { Pop-Location }
}

foreach ($pair in @(@('restored','original'),@('wrong_reference','three_quarters'))) {
    if ((Get-FileHash "$captures/$($pair[0]).rgba").Hash -ne (Get-FileHash "$captures/$($pair[1]).rgba").Hash) {
        throw "Repeated $($pair[1]) draw differs"
    }
}

Link-Samples @('perspective_memory') 'memory_provider.obj' '../d3d12_runtime.obj' 'link.exe'
$memoryExe = (Resolve-Path perspective_memory.exe).Path
$inputs = Join-Path $PSScriptRoot 'perspective_dxil'
$dxil = (New-Item -ItemType Directory -Force dxil).FullName
foreach ($row in Get-Content "$inputs/SHA256SUMS") {
    $hash, $name = $row -split '\s+'
    $path = Join-Path $inputs $name
    if ((Get-FileHash $path).Hash -ne $hash) { throw "Perspective DXIL digest differs for $name" }
    Copy-Item $path (Join-Path $dxil ([IO.Path]::ChangeExtension($name, 'cso'))) -Force
}
$env:TOWER_D3D12_PERSPECTIVE = 'original'
Push-Location $dxil
try {
    foreach ($mode in 'file_first','memory_first','memory_second','file_second') {
        $env:TOWER_D3D12_INPUT = $mode
        if (Test-Path d3d12_sample.rgba) { Remove-Item d3d12_sample.rgba }
        & $memoryExe > "$captures/dxil_$mode.log"
        $status = $LASTEXITCODE
        Get-Content "$captures/dxil_$mode.log"
        if ($status) { throw "Perspective DXIL $mode failed on $Adapter (exit $status)" }
        if ((Get-Item d3d12_sample.rgba).Length -ne 64*32*4) { throw "Incomplete $mode capture" }
        Move-Item d3d12_sample.rgba "$captures/dxil_$mode.rgba" -Force
        if ((Get-FileHash "$captures/dxil_$mode.rgba").Hash -ne (Get-FileHash "$captures/dxil_file_first.rgba").Hash) {
            throw "Perspective DXIL pixels differ for $mode"
        }
    }
} finally {
    Remove-Item Env:TOWER_D3D12_INPUT -ErrorAction SilentlyContinue
    Pop-Location
}

if ($CheckLinkInputs) {
    Check-SampleLinkInputs 'perspective_memory' @('memory_provider.obj') '../d3d12_runtime.obj'
}
$windowProvider = @('window_provider.obj','perspective_desktop.obj')
$windowLibraries = @('user32.lib','gdi32.lib')
Link-Samples @('perspective_window') $windowProvider '../d3d12_runtime.obj' 'link.exe' $windowLibraries
if ($CheckLinkInputs) {
    Check-SampleLinkInputs 'perspective_window' $windowProvider '../d3d12_runtime.obj' $windowLibraries
}
$phases = 'original','scaled','large_original','large_scaled','restored'
foreach ($phase in $phases) {
    foreach ($extension in 'rgba','bgrx') {
        $path = "$captures/window_$phase.$extension"
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
    }
}
& ./perspective_window.exe > "$captures/window.log"
$status = $LASTEXITCODE
Get-Content "$captures/window.log"
if ($status) { throw "Window run failed on $Adapter (exit $status)" }
foreach ($phase in $phases) {
    $size = if ($phase -like 'large_*') { 96*48*4 } else { 64*32*4 }
    foreach ($extension in 'rgba','bgrx') {
        if ((Get-Item "$captures/window_$phase.$extension").Length -ne $size) { throw "Incorrect $phase $extension length" }
    }
}
foreach ($pair in @(@('window_original','original'),@('window_scaled','three_quarters'),@('window_restored','original'))) {
    if ((Get-FileHash "$captures/$($pair[0]).rgba").Hash -ne (Get-FileHash "$captures/$($pair[1]).rgba").Hash) {
        throw "$($pair[0]) backbuffer differs from its offscreen control"
    }
}
