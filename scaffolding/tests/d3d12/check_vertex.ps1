# Run from the vertex preparation directory beside ../provider.obj and ../d3d12_runtime.obj.
param(
    [ValidateSet('warp','hardware')] [string]$Adapter = 'warp',
    [string]$Fxc = "$env:WindowsSdkVerBinPath/x64/fxc.exe",
    [string]$Linker = 'link.exe',
    [string]$Wine
)
$ErrorActionPreference = 'Stop'
$env:TOWER_D3D12_ADAPTER = $Adapter
foreach ($stage in 'bound_vertex','flat_fragment') {
    $profile = if ($stage -eq 'bound_vertex') { 'vs_5_0' } else { 'ps_5_0' }
    $fxargs = @('/nologo','/T',$profile,'/E','main','/Fo',"$stage.cso",'/Fc',"$stage.asm","$stage.hlsl")
    if ($Wine) { & $Wine $Fxc @fxargs } else { & $Fxc @fxargs }
    if ($LASTEXITCODE) { throw "FXC failed for $stage" }
}

foreach ($inputRow in '0\s+xy\s+0\s+NONE\s+int\s+xy', '1\s+x\s+1\s+NONE\s+uint\s+x') {
    if (!(Select-String -Quiet -Path bound_vertex.asm -Pattern "^// TEXCOORD\s+$inputRow\s*$")) {
        throw "Unexpected DXBC vertex input signature ($inputRow)"
    }
}
if (!(Select-String -Quiet -Path flat_fragment.asm -Pattern '^dcl_input_ps constant v0\.x$')) {
    throw 'Expected flat unsigned fragment input'
}

# Ninja reuses the PE only while all three objects, the selected target runtime
# and the actual SDK/CRT libraries are current. Keep each link's input record.
function NinjaPath([string]$path) {
    $path.Replace('$','$$').Replace(':','$:').Replace(' ','$ ')
}
$libs = foreach ($lib in 'd3d12.lib','dxgi.lib','version.lib','kernel32.lib','ucrt.lib','libvcruntime.lib','libcmt.lib') {
    $path = $env:LIB.Split(';') | Where-Object { $_ } | ForEach-Object { Join-Path $_ $lib } |
        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (!$path) { throw "Missing $lib in LIB" }
    NinjaPath $path
}
$runtime = NinjaPath (Resolve-Path "$PSScriptRoot/../../../bootstrap/linux-x64/share/tower/runtime-windows-x64.ll").Path
$names = 'original','swapped','restored'
$manifest = @('rule link', ('  command = "' + $Linker + '" /nologo /machine:x64 /nodefaultlib /subsystem:console /entry:mainCRTStartup /out:$out /map:$out.map $in'))
foreach ($name in $names) {
    $deps = "build $name.exe: link $name.obj ../provider.obj ../d3d12_runtime.obj $libs | $runtime"
    [IO.File]::WriteAllText("$PWD/$name.exe.d", $deps + [Environment]::NewLine)
    $manifest += "include $name.exe.d"
}
[IO.File]::WriteAllLines("$PWD/vertex.ninja", [string[]]$manifest)
& ninja -f vertex.ninja
if ($LASTEXITCODE) { throw 'Vertex executable link failed' }

New-Item -ItemType Directory -Force captures | Out-Null
foreach ($name in $names) {
    $oracle = if ($name -eq 'swapped') { 'swapped' } else { 'original' }
    Copy-Item "oracles/$oracle.rgba" expected.rgba -Force
    if (Test-Path d3d12_sample.rgba) { Remove-Item d3d12_sample.rgba }
    if ($Wine) { & $Wine "$name.exe" > "captures/$name.log" }
    else { & ".\$name.exe" > "captures/$name.log" }
    $status = $LASTEXITCODE
    Get-Content "captures/$name.log"
    $captured = Test-Path d3d12_sample.rgba -PathType Leaf
    if ($captured) { Move-Item d3d12_sample.rgba "captures/$name.rgba" -Force }
    if ($status) { throw "$name failed on $Adapter (exit $status)" }
    if (!$captured) { throw "$name completed without a fresh readback" }
    $hash = (Get-FileHash "captures/$name.rgba").Hash
    if ($hash -ne (Get-FileHash expected.rgba).Hash) { throw "$name full RGBA comparison failed" }
    Write-Output "$name $hash"
}
