param(
    [string]$Artifacts = (Join-Path $env:TEMP ("tower-ecs-workers-" + [guid]::NewGuid().ToString("N"))),
    [string]$Unity = 'C:/Program Files/Unity/Hub/Editor/6000.6.8f1-x86_64/Editor/Unity.exe',
    [ValidatePattern('^[0-9A-Fa-f]{1,8}$')][string]$CoreMask = 'F',
    [switch]$StandaloneOnly
)

$ErrorActionPreference = 'Stop'
& "$PSScriptRoot/run.ps1" -BuildOnly -Artifacts $Artifacts
$run = (Resolve-Path $Artifacts).Path
$sourceLock = Join-Path $PSScriptRoot 'unity/Packages/packages-lock.json'
$mask = [Convert]::ToInt64($CoreMask, 16)
if ([Convert]::ToString($mask, 2).Replace('0', '').Length -ne 4) {
    throw 'The affinity mask must select four logical processors.'
}

Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors |
    ConvertTo-Json | Set-Content "$run/cpu.json"
Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, BuildNumber |
    ConvertTo-Json | Set-Content "$run/os.json"
powercfg /getactivescheme | Set-Content "$run/power.txt"

$oldFixture, $oldExport = $env:TOWER_BURST_FIXTURE, $env:TOWER_BURST_EXPORT
$oldWorkers, $oldMask, $oldRepeat, $oldExe = $env:TOWER_ECS_WORKERS, $env:ECS_CORE_MASK,
    $env:ECS_REPEAT, $env:ECS_TOWER_EXE
try {
    foreach ($workers in 1, 2, 4) {
        $env:TOWER_ECS_WORKERS = "$workers"
        $records = @(('x' * 70) | & "$run/tower.exe")
        $records | Set-Content "$run/standalone-$workers.txt"
        if ($LASTEXITCODE -ne 0 -or $records.Count -lt 400 -or $records[-1] -ne '0') {
            throw "Standalone ECS failed with $workers workers."
        }
    }

    if (!$StandaloneOnly) {
        $env:ECS_CORE_MASK = $CoreMask
        $env:ECS_TOWER_EXE = "$run/tower.exe"
        $project = "$run/project"
        $editorDir = New-Item -ItemType Directory "$project/Assets/Editor"
        Copy-Item "$PSScriptRoot/../code_export/BurstCodeExport.cs" $editorDir.FullName
        foreach ($repeat in 0, 1) {
            $env:ECS_REPEAT = "$repeat"
            $order = if ($repeat -eq 0) { @(1, 2, 4) } else { @(4, 2, 1) }
            foreach ($workers in $order) {
                $env:TOWER_ECS_WORKERS = "$workers"
                $log = "$run/repeat-$repeat-workers-$workers.log"
                for ($attempt = 1; $attempt -le 3; $attempt++) {
                    try {
                        $idle = @(Get-Counter '\Processor(_Total)\% Processor Time' -SampleInterval 1 -MaxSamples 3)
                        $idle | ForEach-Object { $_.CounterSamples.CookedValue } | Set-Content "$log.idle"
                        break
                    } catch {
                        $_ | Out-String | Add-Content "$log.idle-errors"
                        if ($attempt -eq 3) { throw }
                    }
                }
                $editor = Start-Process $Unity -WindowStyle Hidden -PassThru -ArgumentList @(
                    '-batchmode', '-nographics', '-projectPath', $project, '-executeMethod',
                    'EntityIteration.RunPaired', '-job-worker-count', "$workers", '-logFile', $log)
                if (!$editor.WaitForExit(300000)) {
                    $editor.Kill()
                    $editor.WaitForExit()
                    throw "Editor timed out. See $log."
                }
                $lines = @(Get-Content $log)
                if ($editor.ExitCode -ne 0 -or $lines -cnotcontains 'ECS_PAIRED_PASS' -or
                    @($lines -match '^ECS_SAMPLE ').Count -ne 55 -or @($lines -match '^ECS_TOWER ').Count -ne 55 -or
                    @($lines -match '^ECS_TRACE_DONE ').Count -ne 10 -or
                    $lines -match '^Burst is disabled for') {
                    throw "Editor comparison failed. See $log."
                }
                if ((Get-FileHash "$project/Packages/packages-lock.json").Hash -ne (Get-FileHash $sourceLock).Hash) {
                    throw 'Unity changed the package lock.'
                }
                $lines -cmatch '^ECS_' | Set-Content "$run/repeat-$repeat-workers-$workers.txt"
            }
        }
        $env:TOWER_BURST_FIXTURE = 'ecs'
        $env:TOWER_BURST_EXPORT = (New-Item -ItemType Directory "$run/burst").FullName
        $editor = Start-Process $Unity -WindowStyle Hidden -Wait -PassThru -ArgumentList @(
            '-batchmode', '-nographics', '-quit', '-projectPath', $project, '-executeMethod',
            'BurstCodeExport.Run', '-logFile', "$run/burst.log")
        if ($editor.ExitCode -ne 0 -or !(Test-Path "$run/burst/X64_SSE2.asm.txt")) {
            throw "Burst Inspector export failed. See $run/burst.log."
        }
    }
} finally {
    $env:TOWER_BURST_FIXTURE, $env:TOWER_BURST_EXPORT = $oldFixture, $oldExport
    $env:TOWER_ECS_WORKERS, $env:ECS_CORE_MASK, $env:ECS_REPEAT, $env:ECS_TOWER_EXE =
        $oldWorkers, $oldMask, $oldRepeat, $oldExe
}

$files = @(Get-ChildItem "$run/*" -File | Where-Object Name -ne 'hashes.csv')
if (!$StandaloneOnly) { $files += @(Get-ChildItem "$run/burst" -File) }
Get-FileHash -LiteralPath (@($files.FullName) + @($sourceLock)) |
    Select-Object Hash, Path | Export-Csv -NoTypeInformation "$run/hashes.csv"
"Verified ECS artifacts: $run"
