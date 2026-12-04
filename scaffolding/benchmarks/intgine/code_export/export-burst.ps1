param(
    [Parameter(Mandatory)][string]$Output,
    [string]$Editor2 = 'C:/Program Files/Unity/Hub/Editor/6000.6.8f1-x86_64/Editor/Unity.exe',
    [string]$Editor1 = 'C:/Program Files/Unity/Hub/Editor/6000.3.10f1/Editor/Unity.exe'
)
$ErrorActionPreference = 'Stop'
$run = (New-Item -ItemType Directory $Output).FullName
$base = Split-Path $PSScriptRoot
foreach ($fixture in 'ecs', 'codec', 'spring') {
    $project = Join-Path $run $fixture
    $editor = $Editor2
    $revision = '6000.6.8f1 (237b6593792b)'
    if ($fixture -eq 'codec') {
        $editor = $Editor1
        $revision = '6000.3.10f1 (e35f0c77bd8e)'
        $warm = New-Item -ItemType Directory "$run/warm"
        python "$base/packet_codec/make-timing.py" "$base/packet_codec" $warm.FullName
        if ($LASTEXITCODE -ne 0) { throw 'Timed codec generator failed.' }
        New-Item -ItemType Directory "$project/Packages", "$project/ProjectSettings", "$project/Assets/Editor" | Out-Null
        Copy-Item "$base/packet_codec/unity-6000.3.10f1/*.json" "$project/Packages"
        Copy-Item "$run/warm/PacketCodecCheck.cs" "$project/Assets/Editor"
        'm_EditorVersion: 6000.3.10f1' | Set-Content -Encoding ascii "$project/ProjectSettings/ProjectVersion.txt"
    } else {
        Copy-Item "$base/entity_iteration/unity" $project -Recurse
        New-Item -ItemType Directory "$project/Assets/Editor" | Out-Null
        if ($fixture -eq 'spring') {
            Copy-Item "$base/spring_burst_windows/SpringPair.cs" "$project/Assets"
            '-unsafe' | Set-Content -Encoding ascii "$project/Assets/csc.rsp"
        }
    }
    Copy-Item "$PSScriptRoot/BurstCodeExport.cs" "$project/Assets/Editor"
    $packages = (Get-FileHash "$project/Packages/*.json").Hash -join ','
    $log = "$run/editor-$fixture.log"
    $export = (New-Item -ItemType Directory "$run/burst-$fixture").FullName
    $oldFixture, $oldExport = $env:TOWER_BURST_FIXTURE, $env:TOWER_BURST_EXPORT
    try {
        $env:TOWER_BURST_FIXTURE = $fixture
        $env:TOWER_BURST_EXPORT = $export
        $workerCount = if ($fixture -eq 'ecs') { 4 } else { 1 }
        $arguments = '-batchmode -nographics -quit -projectPath "{0}" -job-worker-count {1} -executeMethod BurstCodeExport.Run -logFile "{2}"' -f $project, $workerCount, $log
        $process = Start-Process $editor -WindowStyle Hidden -Wait -PassThru -ArgumentList $arguments
    } finally {
        $env:TOWER_BURST_FIXTURE, $env:TOWER_BURST_EXPORT = $oldFixture, $oldExport
    }
    if ($process.ExitCode -ne 0 -or !(Select-String -LiteralPath $log -SimpleMatch $revision)) {
        throw "Editor failed or revision did not match. See $log."
    }
    if ($packages -cne ((Get-FileHash "$project/Packages/*.json").Hash -join ',')) {
        throw "Unity changed package metadata in $project."
    }
    $inputs = @(Get-ChildItem "$project/Packages/*.json", "$project/Assets/Editor/*.cs", "$project/Assets/*.cs" -File)
    Get-FileHash -LiteralPath (@($inputs.FullName) + @($editor)) |
        Select-Object Hash, Path | Export-Csv -NoTypeInformation "$run/inputs-$fixture.csv"
}
& "$PSScriptRoot/check.ps1" $run
