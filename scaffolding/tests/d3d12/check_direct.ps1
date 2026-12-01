# The indirect check has already built the CSOs from the checked Tower stages.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/link_samples.ps1"
$names = 'direct_saved','direct_generated'
Link-Samples $names 'direct_provider.obj' 'd3d12_runtime.obj' 'link.exe'
$env:TOWER_D3D12_ADAPTER = 'warp'
foreach ($name in $names) {
    $case = "captures/$name"
    New-Item -Force -ItemType Directory $case | Out-Null
    Copy-Item count.cso,flat_vertex.cso,flat_fragment.cso,"$name.exe" $case
    Copy-Item oracles/three_four.bin "$case/expected.bin"
    Copy-Item oracles/direct.rgba "$case/expected.rgba"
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
