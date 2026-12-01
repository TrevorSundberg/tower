# Run in the prepared words directory in the x64 developer shell.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/link_samples.ps1"
foreach ($variant in 'stock','edited','restored') {
    Push-Location $variant
    try {
        Link-Samples @('words') 'word_sample.obj' '../../d3d12_runtime.obj' 'link.exe'
    } finally { Pop-Location }
}
$env:TOWER_D3D12_ADAPTER = 'warp'
$build = $PWD.Path
$stockHash = 'd8c1664cce6b95e98a467528ee35cd26581f3a7272985190d45204df8869215b'
$editedHash = '000ce322b2ba7f428bf261af3fa0bbedd84c5b636d70e579912f2dc9f69099de'
$admitted = 'Admitted webgpu/mix_word from transforms.mix_word, device entry main'
$trace = @($admitted,'Raw UAV first element, element count',64,9,'Dispatch x, y, z',9,1,1,
    'Copy buffer source offset, destination offset, bytes',0,0,304,'Completed fence',1,'Compared and captured bytes',304) -join "`n"

foreach ($case in 'stock','edited','damaged','wrong_package','restored') {
    $valid = $case -in 'stock','edited','restored'
    $variant = if ($valid) { $case } else { 'stock' }
    $directory = New-Item -ItemType Directory -Path "captures/$case" -Force
    Push-Location $directory.FullName
    try {
        if (Test-Path readback.bin) { Remove-Item readback.bin }
        $package = if ($case -eq 'wrong_package') { 'edited' } else { $variant }
        Copy-Item "$build/$package/mix_word.dxil*" . -Exclude '*.d' -Force
        if ($case -eq 'damaged') {
            $path = (Resolve-Path mix_word.dxil).Path
            $bytes = [IO.File]::ReadAllBytes($path)
            $bytes[-1] = $bytes[-1] -bxor 1
            [IO.File]::WriteAllBytes($path, $bytes)
        }
        & "$build/$variant/words.exe" > run.log
        $status = $LASTEXITCODE
        $lines = Get-Content run.log
        $lines | Out-Host
        if ($valid) {
            $start = [Array]::IndexOf($lines, $admitted)
            $recording = if ($start -ge 0) { $lines[$start..($lines.Length - 1)] }
            if ($status -ne 0 -or ($recording -join "`n") -cne $trace) { throw "Incomplete $case trace ($status)" }
            $hash = (Get-FileHash readback.bin).Hash
            $expected = if ($case -eq 'edited') { $editedHash } else { $stockHash }
            if ($hash -ne $expected) { throw "$case CPU fixture differs ($hash)" }
            Write-Output "$case readback SHA-256 $hash"
        } elseif ($status -ne 1 -or $lines -notcontains 'Rejected word DXIL package' -or
            $lines -contains $admitted -or $lines -contains 'Dispatch x, y, z' -or (Test-Path readback.bin)) { throw "Unexpected $case result ($status)" }
    } finally { Pop-Location }
}
Push-Location stock
try {
    Check-SampleLinkInputs 'words' 'word_sample.obj' '../../d3d12_runtime.obj'
} finally { Pop-Location }

$admitted = 'Admitted words.scatter_words, device entry main'
$packetHash = @{
    a = '42109dece82f475fa1dd6d34fc120b201409f4be7a2c9f9ca36d0954814906d9'
    b = '888bcc640485c6b0f5f18f88b0c6decec2ad4a1b4403534da9c291a04a2a4b6e'
}
foreach ($coord in '3_23','1_7') {
    $group,$binding = $coord.Split('_')
    $guests = @('a','b')
    if ($coord -eq '3_23') { $guests += @('wrong_group','wrong_register') }
    Push-Location $coord
    try {
        Link-Samples $guests 'word_sample.obj' '../../d3d12_runtime.obj' 'link.exe'
    } finally { Pop-Location }
    $cases = $guests + 'wrong_package'
    foreach ($case in $cases) {
        $directory = New-Item -ItemType Directory -Path "captures/${coord}_$case" -Force
        Push-Location $directory.FullName
        try {
            if (Test-Path readback.bin) { Remove-Item readback.bin }
            $guest = $case
            $package = $coord
            if ($case -eq 'wrong_package') {
                $guest = 'a'
                $package = if ($coord -eq '3_23') { '1_7' } else { '3_23' }
            }
            Copy-Item "$build/$package/words.dxil","$build/$package/words.dxil.manifest" . -Force
            & "$build/$coord/$guest.exe" > run.log
            $status = $LASTEXITCODE
            $lines = Get-Content run.log
            $lines | Out-Host
            $start = [Array]::IndexOf($lines, 'Serialized raw UAV space, register')
            $expected = @('Serialized raw UAV space, register',$group,$binding)
            if ($case -eq 'wrong_package') {
                $expected += 'Rejected word DXIL package'
            } elseif ($case -in 'wrong_group','wrong_register') {
                $expected += @($admitted,'D3D12 raw UAV binding or range')
            } else {
                $expected += @($admitted,'Raw UAV first element, element count',0,4,'Dispatch x, y, z',1,1,1,
                    'Copy buffer source offset, destination offset, bytes',0,0,28,'Completed fence',1,'Compared and captured bytes',28)
            }
            $recording = if ($start -ge 0) { $lines[$start..($lines.Length - 1)] }
            if (($recording -join "`n") -cne ($expected -join "`n")) { throw "Incomplete $coord $case trace ($status)" }
            if ($packetHash.ContainsKey($case)) {
                if ($status -ne 0 -or (Get-FileHash readback.bin).Hash -ne $packetHash[$case]) { throw "Wrong $coord $case result ($status)" }
            } elseif ($status -ne 1 -or (Test-Path readback.bin)) { throw "Unexpected $coord $case acceptance ($status)" }
        } finally { Pop-Location }
    }
}
Push-Location '3_23'
try {
    Check-SampleLinkInputs 'a' 'word_sample.obj' '../../d3d12_runtime.obj'
} finally { Pop-Location }
