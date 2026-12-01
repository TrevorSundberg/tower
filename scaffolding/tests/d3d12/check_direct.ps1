# The indirect check has already built the CSOs from the checked Tower stages.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/link_samples.ps1"
$names = 'direct_saved','direct_generated','three_saved','three_generated'
Link-Samples $names 'direct_provider.obj' 'd3d12_runtime.obj' 'link.exe'
$env:TOWER_D3D12_ADAPTER = 'warp'
function Check-DirectCapture($name, $directory, $vertex, $image, $packet) {
    $case = "captures/$directory"
    New-Item -Force -ItemType Directory $case | Out-Null
    Copy-Item count.cso,flat_fragment.cso,"$name.exe" $case
    Copy-Item "$vertex.cso" "$case/flat_vertex.cso"
    Copy-Item "oracles/$packet.bin" "$case/expected.bin"
    Copy-Item "oracles/$image.rgba" "$case/expected.rgba"
    Push-Location $case
    try {
        foreach ($output in 'd3d12_sample.rgba','d3d12_packet.bin') {
            if (Test-Path $output) { Remove-Item $output }
        }
        & ".\$name.exe" > recording.log
        $status = $LASTEXITCODE
        Get-Content recording.log
        if ($status) { throw "$name failed on WARP (exit $status)" }
        foreach ($pair in @(@('expected.bin','d3d12_packet.bin'), @('expected.rgba','d3d12_sample.rgba'))) {
            $hash = (Get-FileHash $pair[1]).Hash
            if ($hash -ne (Get-FileHash $pair[0]).Hash) { throw "$name $($pair[1]) mismatch" }
            Write-Output "$name $($pair[1]) $hash"
        }
    } finally { Pop-Location }
}
$fxc = Join-Path $env:WindowsSdkVerBinPath 'x64/fxc.exe'
& $fxc /nologo /T vs_5_0 /E main /Fo instance_vertex.cso /Fc instance_vertex.asm instance_vertex.hlsl
if ($LASTEXITCODE) { throw 'FXC failed for the checked instance vertex' }
foreach ($layout in 'saved','generated') {
    Check-DirectCapture "direct_$layout" "direct_$layout" flat_vertex direct three_four
    Check-DirectCapture "direct_$layout" "instance_$layout" instance_vertex instance three_four
    Check-DirectCapture "three_$layout" "three_$layout" instance_vertex three-instances three_instances
}
