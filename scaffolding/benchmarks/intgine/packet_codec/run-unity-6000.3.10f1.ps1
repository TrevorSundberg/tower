param(
    [Parameter(Mandatory = $true)][string]$Editor,
    [Parameter(Mandatory = $true)][string]$OutputDirectory
)
$ErrorActionPreference = 'Stop'
$receipt = [IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Force -Path $receipt | Out-Null
$project = Join-Path ([IO.Path]::GetTempPath()) ('pk' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path "$project/Assets/Editor", "$project/Packages", "$project/ProjectSettings" | Out-Null
Copy-Item "$PSScriptRoot/PacketCodecCheck.cs" "$project/Assets/Editor/"
Copy-Item "$PSScriptRoot/unity-6000.3.10f1/*.json" "$project/Packages/"
'm_EditorVersion: 6000.3.10f1' | Set-Content -Encoding ascii "$project/ProjectSettings/ProjectVersion.txt"
$output = "$receipt/unity.txt"
$log = "$receipt/editor.log"
if ((Test-Path -LiteralPath $output) -or (Test-Path -LiteralPath $log)) {
    throw 'Use a fresh receipt directory.'
}
$packageHashes = (Get-FileHash "$project/Packages/*.json").Hash -join ','
$previousOutput = $env:INTGINE_CODEC_OUTPUT
try {
    $env:INTGINE_CODEC_OUTPUT = $output
    $arguments = '-batchmode -nographics -quit -projectPath "{0}" -executeMethod PacketCodecCheck.Run -logFile "{1}"' -f $project, $log
    $process = Start-Process -FilePath $Editor -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
} finally {
    $env:INTGINE_CODEC_OUTPUT = $previousOutput
}
if ($process.ExitCode -ne 0) { throw "Unity exited with code $($process.ExitCode). See $log." }
if (-not (Select-String -LiteralPath $log -SimpleMatch "Version is '6000.3.10f1 (e35f0c77bd8e)")) {
    throw "Unexpected Unity Editor revision. See $log."
}
if (((Get-FileHash "$project/Packages/*.json").Hash -join ',') -cne $packageHashes) {
    throw "Unity changed the pinned package metadata in $project."
}
$expected = (Get-Content "$PSScriptRoot/expected.txt") -join "`n"
$actual = (Get-Content -LiteralPath $output) -join "`n"
if ($actual -cne $expected) { throw "Unity checksum mismatch. See $output." }
Write-Output $actual
