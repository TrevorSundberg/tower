param(
    [string]$Artifacts = (Join-Path $env:TEMP ("tower-entity-" + [guid]::NewGuid().ToString("N"))),
    [switch]$BuildOnly,
    [string]$Unity = 'C:/Program Files/Unity/Hub/Editor/6000.6.8f1-x86_64/Editor/Unity.exe',
    [string]$Llvm = 'C:/Program Files/LLVM/bin',
    [string]$Sdk = 'C:/Program Files (x86)/Windows Kits/10/Lib/10.0.26100.0'
)

$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Artifacts) { throw "Use a new artifact directory: $Artifacts" }
$run = (New-Item -ItemType Directory -Path $Artifacts).FullName
if ($run -match '\s') { throw 'Use an artifact path without whitespace for the Unity CLI.' }
$project = Join-Path $run 'project'
Copy-Item (Join-Path $PSScriptRoot 'unity') $project -Recurse
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../../..')).Path
$source = 'scaffolding/benchmarks/intgine/entity_iteration/entity_iteration.tower'
$target = 'x86_64-pc-windows-msvc'

function Invoke-Checked([string]$Program, [string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program exited $LASTEXITCODE" }
}

Push-Location $root
try {
    $out = (Invoke-Checked wsl.exe @('--exec', 'wslpath', '-a', $run.Replace('\', '/'))).Trim()
    $kit = (Invoke-Checked wsl.exe @('--exec', 'wslpath', '-a', $Sdk.Replace('\', '/'))).Trim()
    $common = @('--exec', 'bootstrap/linux-x64/towerc', $source, '--jobs', '4', '--target', $target,
        '--cc', 'clang-19', '--bedrock', 'scaffolding/bedrock.tower', '--foundation', 'scaffolding/foundation.tower')
    Invoke-Checked wsl.exe ($common + @('--emit', 'exe', '--raw-ir', "$out/tower.raw.ll",
        '--optimized-ir', "$out/tower.opt.ll", '-o', "$out/tower.exe",
        '--link', "$kit/um/x64/kernel32.Lib", '--link', "$kit/ucrt/x64/ucrt.lib",
        '--link', "$kit/um/x64/synchronization.lib"))
    Invoke-Checked wsl.exe ($common + @('--emit', 'object', '-o', "$out/tower.obj"))
    Invoke-Checked "$Llvm/llvm-objdump.exe" @('-d', "$run/tower.obj") | Set-Content "$run/tower.x64.asm"
    Invoke-Checked wsl.exe @('--exec', 'git', 'rev-parse', 'HEAD') | Set-Content "$run/revision.txt"
    Invoke-Checked wsl.exe @('--exec', 'bootstrap/linux-x64/towerc', '--version') | Set-Content "$run/tower-version.txt"
    Invoke-Checked wsl.exe @('--exec', 'clang-19', '--version') | Set-Content "$run/clang-version.txt"
} finally {
    Pop-Location
}

if ($BuildOnly) { return }

Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors |
    ConvertTo-Json | Set-Content "$run/cpu.json"
Get-Counter '\Processor(_Total)\% Processor Time' -SampleInterval 1 -MaxSamples 3 |
    ForEach-Object { $_.CounterSamples.CookedValue } | Set-Content "$run/idle-before-tower.txt"
Invoke-Checked "$run/tower.exe" @() | Set-Content "$run/tower.log"
Get-Counter '\Processor(_Total)\% Processor Time' -SampleInterval 1 -MaxSamples 3 |
    ForEach-Object { $_.CounterSamples.CookedValue } | Set-Content "$run/idle-before-unity.txt"

$editorProcess = Start-Process $Unity -WindowStyle Hidden -Wait -PassThru -ArgumentList @(
    '-batchmode', '-nographics', '-projectPath', $project,
    '-executeMethod', 'EntityIteration.Run', '-job-worker-count', '4', '-logFile', "$run/unity.log")
if ($editorProcess.ExitCode -ne 0) { throw "Unity exited $($editorProcess.ExitCode). See $run/unity.log" }
if ((Get-FileHash "$project/Packages/packages-lock.json").Hash -ne
    (Get-FileHash (Join-Path $PSScriptRoot 'unity/Packages/packages-lock.json')).Hash) {
    throw 'Unity changed the package lock.'
}

$sizes = @(0, 1, 17, 1025, 65537)
$checksums = @(0, -193, 21790, 9167285, 34423429379)
$values = @(Get-Content "$run/tower.log")
$unityLog = @(Get-Content "$run/unity.log")
$rows = @($unityLog | Where-Object { $_ -match '^ECS_SAMPLE ' })
if ($values.Count -ne (2 + 5 * (9 * 7 + 2)) -or $values[-1] -ne '0' -or
    $rows.Count -ne 90 -or $unityLog -cnotcontains 'ECS_UNITY_PASS' -or
    -not ($unityLog -match '^ECS_CONFIG unity=6000\.6\.8f1 workers=4 timer_hz=\d+ safety=forced$')) {
    throw 'Invalid or incomplete benchmark output.'
}
for ($case = 0; $case -lt $sizes.Count; $case++) {
    for ($sample = 0; $sample -lt 9; $sample++) {
        $index = 1 + $case * 65 + $sample * 7
        $size = $sizes[$case]
        $checksum = $checksums[$case]
        if ($values[$index] -ne "$size" -or $values[$index + 1] -ne "$sample" -or
            $values[$index + 2] -ne "$checksum") {
            throw "Tower result mismatch for $size, sample $sample"
        }
        foreach ($mode in 'False', 'True') {
            $prefix = "ECS_SAMPLE count=$size parallel=$mode sample=$sample checksum=$checksum "
            if (@($rows | Where-Object { $_.StartsWith($prefix) }).Count -ne 1) {
                throw "Unity result mismatch for $size, sample $sample, parallel=$mode"
            }
        }
    }
    "$($sizes[$case]) $($checksums[$case])"
}
Get-FileHash "$run/tower.exe", "$run/tower.obj", "$run/tower.raw.ll",
    "$root/bootstrap/linux-x64/share/tower/runtime-windows-x64.ll", "$Sdk/um/x64/kernel32.Lib",
    "$Sdk/ucrt/x64/ucrt.lib", "$Sdk/um/x64/synchronization.lib",
    "$run/tower.opt.ll", "$run/tower.x64.asm", "$project/Packages/packages-lock.json" |
    Select-Object Hash, Path | ConvertTo-Json | Set-Content "$run/hashes.json"
"Paired ECS acceptance passed. Artifacts: $run"
