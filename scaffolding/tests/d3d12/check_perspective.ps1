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

function Check-LinkInputs([string]$Name, [string[]]$Provider, [string[]]$ExtraLibraries) {
    if (!$CheckLinkInputs) { return }
    function LinkInputs {
        $query = & ninja -f samples.ninja -t query "$Name.exe"
        if ($LASTEXITCODE) { throw 'Unable to read the perspective link inputs' }
        foreach ($line in $query) {
            if ($line -match '^    (?:\| )?(.+)$') { Get-Item -LiteralPath $Matches[1] }
        }
    }
    function BuildPerspective {
        & ninja -f samples.ninja "$Name.exe" | Out-Host
        if ($LASTEXITCODE) { throw 'Perspective relink failed' }
        (Get-Item "$Name.exe").LastWriteTimeUtc
    }
    $sdk = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))
    $oldLib = $env:LIB
    try {
        $libs = @(LinkInputs | Where-Object Extension -eq '.lib')
        foreach ($lib in $libs) { Copy-Item -LiteralPath $lib.FullName -Destination $sdk.FullName }
        $env:LIB = "$($sdk.FullName);$oldLib"
        Link-Samples @($Name) $Provider '../d3d12_runtime.obj' 'link.exe' $ExtraLibraries
        $inputs = @(LinkInputs)
        $expected = @("$Name.obj",'d3d12_runtime.obj','runtime-windows-x64.ll',
                    'd3d12.lib','dxgi.lib','version.lib','kernel32.lib','ucrt.lib','libvcruntime.lib','libcmt.lib') + $Provider + $ExtraLibraries
        if (Compare-Object $expected $inputs.Name) { throw 'Unexpected perspective link inputs' }
        foreach ($file in $inputs) {
            if ($file.Extension -eq '.lib' -and $file.Directory.FullName -ne $sdk.FullName) { throw "Unisolated SDK input: $file" }
            $saved = $file.LastWriteTimeUtc
            $before = (Get-Item "$Name.exe").LastWriteTimeUtc
            try {
                Start-Sleep -Milliseconds 40
                $file.LastWriteTimeUtc = [DateTime]::UtcNow
                $built = BuildPerspective
                if ($built -le $before -or (BuildPerspective) -ne $built) { throw "Expected one relink for $file" }
                Write-Output "One relink followed by a clean build for $($file.Name)"
            } finally { $file.LastWriteTimeUtc = $saved }
        }
    } finally {
        $env:LIB = $oldLib
        Link-Samples @($Name) $Provider '../d3d12_runtime.obj' 'link.exe' $ExtraLibraries
        Remove-Item -LiteralPath $sdk.FullName -Recurse -Force
    }
}

Check-LinkInputs 'perspective' @('perspective_provider.obj') @()
$windowProvider = @('window_provider.obj','perspective_desktop.obj')
$windowLibraries = @('user32.lib','gdi32.lib')
Link-Samples @('perspective_window') $windowProvider '../d3d12_runtime.obj' 'link.exe' $windowLibraries
Check-LinkInputs 'perspective_window' $windowProvider $windowLibraries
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
