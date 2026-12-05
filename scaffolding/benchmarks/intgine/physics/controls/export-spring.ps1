param(
    [Parameter(Mandatory)][string]$Checkout,
    [Parameter(Mandatory)][string]$Kit,
    [Parameter(Mandatory)][string]$Output,
    [Parameter(Mandatory)][string]$Editor
)
$ErrorActionPreference = 'Stop'
$base='74f4ad57b6a61a3f90db5d6cdce71d7d7bf5b215'
if ((git -C $Checkout rev-parse HEAD) -ne $base) { throw "Expected detached Tower $base" }
function CheckFile($path,$expected) {
    if ((Get-FileHash -LiteralPath $path).Hash -ne $expected) { throw "Unexpected source $path" }
}
CheckFile "$Kit/PhysicsCheck.cs" 'bdb215cc751ed348ec504198058165f27db7cfc2f8031adb01812dac5db04d1c'
$run=(New-Item -ItemType Directory $Output).FullName
$p=Join-Path $run 'fixture'
New-Item -ItemType Directory "$p/Assets/Editor","$p/Packages","$p/ProjectSettings","$run/export" | Out-Null
$packages="$Checkout/scaffolding/benchmarks/intgine/packet_codec/unity-6000.3.10f1"
Copy-Item "$packages/*.json" "$p/Packages"
function CheckPackages {
    CheckFile "$p/Packages/manifest.json" '5501a23612e0361cb8327efafca15d3a54b2b6f2498e181bad95ca37cf4579bd'
    CheckFile "$p/Packages/packages-lock.json" '12bc5b00b28a9b87191938e4d742167bd07fff2745eb3642562190db73d31750'
}
CheckPackages
@('m_EditorVersion: 6000.3.10f1','m_EditorVersionWithRevision: 6000.3.10f1 (e35f0c77bd8e)') | Set-Content -Encoding ascii "$p/ProjectSettings/ProjectVersion.txt"
'-unsafe' | Set-Content -Encoding ascii "$p/Assets/csc.rsp"
Copy-Item "$Kit/PhysicsCheck.cs" "$p/Assets/Editor"
$code = [IO.File]::ReadAllText("$Checkout/scaffolding/benchmarks/intgine/code_export/BurstCodeExport.cs")
$anchor='"codec" => ("PacketCodecCheck+CheckBatch", "6000.3.10f1", "1.8.25"),'
if ($code.Split([string[]]@($anchor),[StringSplitOptions]::None).Length -ne 2) { throw 'Unexpected Inspector selector' }
$code=$code.Replace($anchor,$anchor + [Environment]::NewLine + '            "spring-range" => ("PhysicsCheck+Springs", "6000.3.10f1", "1.8.25"),')
[IO.File]::WriteAllText("$p/Assets/Editor/BurstCodeExport.cs",$code)
$oldFixture,$oldExport=$env:TOWER_BURST_FIXTURE,$env:TOWER_BURST_EXPORT
try {
    $env:TOWER_BURST_FIXTURE='spring-range'
    $env:TOWER_BURST_EXPORT="$run/export"
    $arguments='-batchmode -nographics -quit -projectPath "{0}" -executeMethod BurstCodeExport.Run -logFile "{1}"' -f $p,"$run/export.log"
    $process=Start-Process -FilePath $Editor -ArgumentList $arguments -Wait -PassThru
    if ($process.ExitCode -ne 0 -or !(Select-String -LiteralPath "$run/export.log" -SimpleMatch '6000.3.10f1 (e35f0c77bd8e)')) { throw 'Burst Inspector launch failed' }
} finally {
    $env:TOWER_BURST_FIXTURE=$oldFixture
    $env:TOWER_BURST_EXPORT=$oldExport
}
CheckPackages
