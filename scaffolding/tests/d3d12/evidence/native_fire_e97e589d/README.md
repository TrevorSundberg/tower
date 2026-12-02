# PR 54 fire on native Windows D3D12

Kinmen assignment e97e589d-6585-4a4a-8186-520535ee5e7e from rendering
manager 2eb15084-1c7a-4d8e-ac8c-3b9653b274e8. Checkout main was
c42c6cf4feef9d5e31d687b5c16eabfcdc84de90. The retained ZIP matches PR 54
commit 6697338e95bdd03fe6f2cdfc84e302b66a0c38c4, Git blob
b207afeadd51d194792fe87a902f5f0b1551eb17 and SHA-256
9faf72f2029cc60409610d07903c3056e814f23a09196e3fafcad5148f353556.
All eight files matched SHA256SUMS. The original worker fire.exe ran directly.

Windows 11 Home x64 build 26200 provided system D3D12. System32 d3d12.dll
and D3D12Core.dll reported version 10.0.26100.8972. The fresh working
directories supplied only the PE, shaders and oracle. DXGI selected
hardware index 0, Intel(R) Graphics, vendor 0x8086, device 0x7D67, flags 0,
LUID high 0 and low 56431. The signed Intel Corporation display driver
was 32.0.101.9175 (oem5.inf).

Run from this directory in PowerShell.

```powershell
$root = Join-Path $env:TEMP ('tower-fire-' + [guid]::NewGuid())
New-Item -ItemType Directory $root | Out-Null
$zip = Join-Path $PWD 'fire_stage_control.zip'
if ((Get-FileHash $zip).Hash -ne '9faf72f2029cc60409610d07903c3056e814f23a09196e3fafcad5148f353556') {
    throw 'ZIP checksum mismatch'
}
Expand-Archive $zip (Join-Path $root 'inputs')
$manifest = Get-ChildItem $root -Recurse -Filter SHA256SUMS
$inputs = $manifest.DirectoryName
foreach ($line in Get-Content $manifest.FullName) {
    $hash, $name = $line -split '\s+', 2
    if ((Get-FileHash (Join-Path $inputs $name)).Hash -ne $hash) {
        throw "Checksum mismatch for $name"
    }
}
$env:TOWER_D3D12_ADAPTER = 'hardware'
foreach ($case in 'stock-single','stock-split','edit-single','edit-split','stock-no-flip') {
    $dir = Join-Path $root $case
    New-Item -ItemType Directory $dir | Out-Null
    $variant = ($case -split '-')[0]
    $vertex = if ($case -eq 'stock-no-flip') { 'no-flip' } else { $variant }
    foreach ($file in 'fire.exe','location0.dxil') {
        Copy-Item (Join-Path $inputs $file) $dir
    }
    Copy-Item (Join-Path $inputs 'fragment.cso') (Join-Path $dir 'flat_fragment.cso')
    Copy-Item (Join-Path $inputs "$vertex.cso") (Join-Path $dir 'flat_vertex.cso')
    Copy-Item (Join-Path $inputs "$variant-oracle.rgba") (Join-Path $dir 'oracle.rgba')
    Remove-Item Env:FIRE_SPLIT_DRAW -ErrorAction SilentlyContinue
    if ($case.EndsWith('-split')) { $env:FIRE_SPLIT_DRAW = '1' }
    $run = Start-Process (Join-Path $dir 'fire.exe') -WorkingDirectory $dir -WindowStyle Hidden `
        -RedirectStandardOutput (Join-Path $dir 'stdout.txt') `
        -RedirectStandardError (Join-Path $dir 'stderr.txt') -Wait -PassThru
    Set-Content (Join-Path $dir 'exit.txt') $run.ExitCode
}
```

Every run rejected the TEXCOORD0 replacement for TEXCOORD15. The four
positive runs logged fence 1 complete. For the wrong-Y control, the pinned
frame code requires retired fence value 1 before mapping and invoking
the pixel callback. That callback wrote the capture and then rejected it.

| Cases | Expected and observed exit | Bytes different from matching oracle | Device RGBA SHA-256 |
| --- | --- | --- | --- |
| stock-single, stock-split | 0 | 0 | 510c05d0b270450cecf6d568e7e88bdd38569bb66c48554eb19084c67314ff1e |
| edit-single, edit-split | 0 | 0 | 3df753712ca825133ad68028c6d2c0c43a648b2bba27ff3d90313795f5564762 |
| stock-no-flip | 1 | 768 | 964eeb8ef7765079df3fc16e8cd23d0e24bf5bb402e5cc3868a7ff699ccb8df5 |

An independent byte comparison checked all five 1024-byte readbacks.
The single and split captures agreed within each variant. Stock and edit
differed in 758 bytes across all 256 pixels. Each case retains its exit
code, complete capture, stdout and stderr. The evidence covers offscreen
rendering on the selected Intel hardware. This evidence-only change has
no performance measurements.
