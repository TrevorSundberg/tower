param([Parameter(Mandatory)][string]$Editor,[Parameter(Mandatory)][string]$Output,[Parameter(Mandatory)][string]$Checkout)
$ErrorActionPreference = 'Stop'
$root=(Resolve-Path -LiteralPath $Checkout).Path
$out=(Resolve-Path -LiteralPath $Output).Path
$project=Join-Path $out 'unity-fixture'
if (Test-Path $project) { throw "Fixture already exists: $project" }
New-Item -ItemType Directory -Path "$project/Assets/Plugins/x86_64","$project/Assets/Editor","$project/Packages","$project/ProjectSettings" | Out-Null
Copy-Item "$PSScriptRoot/PhysicsCheck.cs","$PSScriptRoot/SpringPoolCheck.cs" "$project/Assets/Editor"
Copy-Item "$out/baseline/spring_pair.dll" "$project/Assets/Plugins/x86_64/spring_baseline.dll"
Copy-Item "$out/fixed/spring_pair.dll" "$project/Assets/Plugins/x86_64/spring_pair.dll"
Copy-Item "$out/static/spring_pair.dll" "$project/Assets/Plugins/x86_64/spring_static.dll"
Copy-Item "$root/scaffolding/benchmarks/intgine/packet_codec/unity-6000.3.10f1/*.json" "$project/Packages"
@('m_EditorVersion: 6000.3.10f1','m_EditorVersionWithRevision: 6000.3.10f1 (e35f0c77bd8e)') | Set-Content -Encoding ascii "$project/ProjectSettings/ProjectVersion.txt"
'-unsafe' | Set-Content -Encoding ascii "$project/Assets/csc.rsp"
function Verify($path,$want) { if((Get-FileHash -LiteralPath $path).Hash -ne $want) {throw "Unexpected hash at $path"} }
function VerifyPackages {
    Verify "$project/Packages/manifest.json" '5501a23612e0361cb8327efafca15d3a54b2b6f2498e181bad95ca37cf4579bd'
    Verify "$project/Packages/packages-lock.json" '12bc5b00b28a9b87191938e4d742167bd07fff2745eb3642562190db73d31750'
}
VerifyPackages
Verify "$out/oracle.bin" '68cabba7c323f878b483a4afb1a3674047dbf8582088acb96b5f2ab81605d023'
$previous=$env:INTGINE_SPRING_OUT
try {
    $env:INTGINE_SPRING_OUT=$out
    $log="$out/editor.log"
    $arguments='-batchmode -nographics -quit -job-worker-count 4 -projectPath "{0}" -executeMethod SpringPoolCheck.Run -logFile "{1}"' -f $project,$log
    $run=Start-Process -FilePath $Editor -ArgumentList $arguments -Wait -PassThru
    if ($run.ExitCode -ne 0) {throw "Editor exit $($run.ExitCode). See $log"}
    if (!(Select-String -LiteralPath $log -SimpleMatch "6000.3.10f1 (e35f0c77bd8e)")) {throw 'Wrong Editor revision'}
    VerifyPackages
    if (!(Test-Path "$out/samples.csv") -or !(Test-Path "$out/intervals.csv")) {throw 'Incomplete timing receipt'}
} finally { $env:INTGINE_SPRING_OUT=$previous }
