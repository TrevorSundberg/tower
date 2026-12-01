# Run in the prepare job's output directory in an x64 MSVC developer shell.
$ErrorActionPreference = 'Stop'
$fxc = Join-Path $env:WindowsSdkVerBinPath 'x64/fxc.exe'
foreach ($s in 'count','flat_vertex','flat_fragment','triangle','draw_color') {
    $profile = if ($s -eq 'count') { 'cs_5_0' } elseif ($s -in 'flat_vertex','triangle') { 'vs_5_0' } else { 'ps_5_0' }
    # The optimized DXBC miscolors the x < y region on the qualified Wine driver.
    $options = @()
    if ($s -eq 'draw_color') { $options += '/Od' }
    & $fxc /nologo @options /T $profile /E main /Fo "$s.cso" "$s.hlsl"
    if ($LASTEXITCODE) { throw "FXC failed for $s" }
    & $fxc /nologo /dumpbin /Fc "$s.asm" "$s.cso"
    if ($LASTEXITCODE) { throw "FXC disassembly failed for $s" }
    if (!(Select-String -Quiet -Path "$s.asm" -Pattern "^$profile$")) { throw "Unexpected stage in $s.cso" }
    $decl = @(Get-Content "$s.asm" | Where-Object { $_ -match '^\s*dcl_(uav|constantbuffer|resource|sampler)' })
    $pattern = switch ($s) {
        'count' { '^\s*dcl_uav_raw\s+u0\s*$' }
        { $_ -in 'flat_vertex','triangle' } { '^\s*dcl_constantbuffer\s+CB1\[1\],' }
        'draw_color' { '^\s*dcl_constantbuffer\s+CB0\[1\],' }
    }
    if ($pattern) {
        if ($decl.Count -ne 1 -or $decl[0] -notmatch $pattern) { throw "Unexpected $s resource declarations: $decl" }
    } elseif ($decl.Count) { throw "Unexpected resources in ${s}: $decl" }
}

$env:TOWER_D3D12_ADAPTER = 'warp'
New-Item -ItemType Directory -Force captures | Out-Null
foreach ($case in Import-Csv cases.csv) {
    $name = $case.name
    $exe = if ($name -eq 'saved_flat_base') { 'd3d12_sample.exe' } else { "$name.exe" }
    & link.exe /nologo /machine:x64 /nodefaultlib /subsystem:console /entry:mainCRTStartup "/out:$exe" "$name.obj" provider.obj d3d12_runtime.obj d3d12.lib dxgi.lib version.lib kernel32.lib ucrt.lib libvcruntime.lib libcmt.lib
    if ($LASTEXITCODE) { throw "Link failed for $name" }
    Copy-Item "oracles/$($case.packet).bin" expected.bin -Force
    Copy-Item "oracles/$($case.image).rgba" expected.rgba -Force
    foreach ($old in 'd3d12_packet.bin','d3d12_sample.rgba') {
        if (Test-Path $old) { Remove-Item $old }
    }
    & ".\$exe" > "captures/$name.log"
    $status = $LASTEXITCODE
    Get-Content "captures/$name.log"
    foreach ($file in 'd3d12_sample.rgba','d3d12_packet.bin') {
        if (Test-Path $file) { Copy-Item $file ("captures/$name" + [IO.Path]::GetExtension($file)) }
    }
    if ($case.wrong_binding -eq '1') {
        if ($status -ne 1 -or !(Select-String -Quiet -Path "captures/$name.log" -Pattern '^D3D12 scalar color uniform binding$')) {
            throw "Expected binding rejection for $name (status $status)"
        }
        if ((Test-Path d3d12_packet.bin) -or (Test-Path d3d12_sample.rgba)) { throw "Unexpected readback for $name" }
        continue
    }
    if ($status) { throw "WARP failed for $name (status $status)" }
    foreach ($pair in @(@('d3d12_sample.rgba','expected.rgba'), @('d3d12_packet.bin','expected.bin'))) {
        $hash = (Get-FileHash $pair[0]).Hash
        Write-Output "$name $($pair[0]) $hash"
        if ($hash -ne (Get-FileHash $pair[1]).Hash) { throw "Readback differs for $name" }
    }
}
# Preserve the stock sample and its inputs together in the Windows artifact.
Copy-Item captures/saved_flat_base.rgba d3d12_sample.rgba -Force
Copy-Item oracles/flat-zero.rgba expected.rgba -Force
Copy-Item oracles/three.bin expected.bin -Force
if ((Get-FileHash d3d12_sample.rgba).Hash -ne 'e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d') {
    throw 'Stock Windows image differs from the published reference'
}
