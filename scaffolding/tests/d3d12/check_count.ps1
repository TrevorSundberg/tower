# Run in the dxil build directory after check_indirect.ps1 has produced ../count.cso.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/link_samples.ps1"
Link-Samples @('count_dispatch') 'count_sample.obj' '../d3d12_runtime.obj' 'link.exe'
$exe = (Resolve-Path count_dispatch.exe).Path
$package = Join-Path $PSScriptRoot 'count_package'
$spirv = (Resolve-Path "$PSScriptRoot/../../examples/shader_indirect/shaders/count.spv").Path
$sm5 = (Resolve-Path ../count.cso).Path
$env:TOWER_D3D12_ADAPTER = 'warp'

$oracle = @{
    'packet.bin' = 'd99b9d2a6431c3be24511fbe688254311130b372a19c71ec70f7597bf78efb72'
    'pixels.bin' = '19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374'
}
foreach ($case in 'stock','wrong_api','wrong_profile','missing_manifest','missing_shader','damaged_shader','damaged_manifest','restored') {
    $directory = New-Item -ItemType Directory -Path "captures/$case" -Force
    Push-Location $directory.FullName
    try {
        Copy-Item "$package/count.dxil*" . -Force
        foreach ($file in 'packet.bin','pixels.bin') {
            if (Test-Path $file) { Remove-Item $file }
        }
        $expected = 'Rejected Windows D3D12 count package'
        switch ($case) {
            'wrong_api'     { Copy-Item $spirv count.dxil -Force }
            'wrong_profile' { Copy-Item $sm5 count.dxil -Force }
            'missing_manifest' { Remove-Item count.dxil.manifest; $expected = 'Cannot read count.dxil.manifest' }
            'missing_shader'   { Remove-Item count.dxil; $expected = 'Cannot read count.dxil' }
            'damaged_shader' {
                $path = (Resolve-Path count.dxil).Path
                $bytes = [IO.File]::ReadAllBytes($path)
                $bytes[-1] = $bytes[-1] -bxor 1
                [IO.File]::WriteAllBytes($path, $bytes)
            }
            'damaged_manifest' {
                $path = (Resolve-Path count.dxil.manifest).Path
                $content = [IO.File]::ReadAllText($path).Replace('profile=cs_6_0','profile=cs_6_1')
                [IO.File]::WriteAllText($path, $content)
            }
        }
        & $exe > run.log
        $status = $LASTEXITCODE
        $lines = Get-Content run.log
        $lines | Out-Host
        if ($case -in 'stock','restored') {
            if ($status -ne 0 -or $lines -notcontains 'Admitted Windows D3D12 count cs_6_0' -or
                $lines -notcontains 'Fence 1 complete. Captured guarded DXIL packet') { throw "DXIL $case failed ($status)" }
            foreach ($file in $oracle.Keys) {
                $hash = (Get-FileHash $file).Hash
                if ($hash -ne $oracle[$file]) { throw "$file differs from the CPU oracle ($hash)" }
                Write-Output "$case $file $hash"
            }
        } elseif ($status -ne 1 -or $lines -notcontains $expected -or
            $lines -contains 'Admitted Windows D3D12 count cs_6_0' -or
            (Test-Path packet.bin) -or (Test-Path pixels.bin)) { throw "Unexpected $case result ($status)" }
    } finally { Pop-Location }
}
Check-SampleLinkInputs 'count_dispatch' 'count_sample.obj' '../d3d12_runtime.obj'
