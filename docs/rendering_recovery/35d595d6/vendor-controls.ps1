# Linux-only control for the Windows process and report boundary. No GPU is launched.
param([string]$Case)
$ErrorActionPreference = 'Stop'
if ($IsWindows) { throw 'Linux control only' }
$root = (Get-Location).Path
$route = "$root/scaffolding/examples/vulkan_generated_draw/check_native.ps1"
if ($env:CONTROL_ROUTE) { $route = $env:CONTROL_ROUTE }
$base = "$root/build/win-software"
$dst = "$base/vendor-$Case-$env:BENCH_RUN"
$wine = "$base/previous/wine"
$launches = [Collections.Generic.List[string]]::new()

if ($Case -eq 'timeout') {
    $tok = $null; $err = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile($route, [ref]$tok, [ref]$err)
    $bounded = $ast.Find({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Invoke-Bounded'}, $false)
    . ([scriptblock]::Create($bounded.Extent.Text))
    $reportDir = (New-Item -ItemType Directory $dst).FullName
    $package = $base
    $result = Invoke-Bounded sleeper /bin/sleep @('30') 1
    if ($result -ne 124 -or !(Test-Path "$dst/sleeper.timeout") -or [int](Get-Content "$dst/sleeper.exit") -eq 0) { throw 'timeout handling failed' }
    "Linux timeout result=$result child=$(Get-Content "$dst/sleeper.exit")"
    exit 0
}

# Only simulate the native OS and its process-start boundary in THIS pwsh process.
Set-Variable IsWindows -Value $true -Force
function Start-Process($FilePath,$WorkingDirectory,$PassThru,$RedirectStandardOutput,$RedirectStandardError,$ArgumentList) {
    $name = Split-Path $FilePath -Leaf
    $launches.Add($name)
    $dir = Split-Path $RedirectStandardOutput
    $rc = 0
    Set-Content $RedirectStandardError 'SIMULATED host boundary'
    switch ($name) {
        'dxdiag.exe' {
            $model = if ($Case -eq 'wrong-display') { 'XPDM' } else { 'WDDM 3' }
            Set-Content -LiteralPath ($ArgumentList[-1].Trim('"')) "<DxDiag><DisplayDevices><DisplayDevice><DriverModel>$model</DriverModel><VendorID>0x10DE</VendorID><DeviceID>0x2204</DeviceID></DisplayDevice></DisplayDevices></DxDiag>"
        }
        'tower_vulkan_window.exe' {
            if (($ArgumentList -join ' ') -ne '--generated-draw --adapter 0') { throw 'Unexpected arguments' }
            $log = (Get-Content "$wine/final-explicit.log" -Raw).Split('checked_frame=0')[0]
            if ($Case -eq 'software') { $log = $log.Replace('discrete GPU (hardware)','CPU (software)') }
            if ($Case -eq 'other-driver') { $log = $log.Replace('driver_id=4','driver_id=23') }
            if ($Case -eq 'missing-frame') { $log = $log.Replace('fenced_presented_frame=5','fenced_presented_frame=4') }
            $log | Set-Content $RedirectStandardOutput
            Copy-Item "$wine/frames.bin" $WorkingDirectory
            @(
                [pscustomobject]@{ModuleName='SDL3.dll'; FileName="$WorkingDirectory/SDL3.dll"; SHA256=(Get-FileHash "$WorkingDirectory/SDL3.dll").Hash }
                [pscustomobject]@{ModuleName='vulkan-1.dll'; FileName='simulated'; SHA256=('0' * 64) }
            ) | Export-Csv "$dir/runtime.csv" -NoTypeInformation
            if ($Case -eq 'both-failed') { $rc = 7 }
        }
        'check_frames.exe' {
            Copy-Item "$base/previous/linux-check.stdout" $RedirectStandardOutput
            if ($Case -in 'both-failed','checker-failed') { $rc = 9 }
        }
        default { throw "Unexpected process $name" }
    }
    Microsoft.PowerShell.Management\Start-Process -FilePath /bin/sh -ArgumentList @('-c', ('"exit {0}"' -f $rc)) -PassThru
}
$expected = switch ($Case) { both-failed { 7 }; checker-failed { 9 }; default { 0 } }
$reject = $Case -in 'wrong-uuid','wrong-display','other-driver','missing-frame','software','wrong-zip'
$archive = if ($Case -eq 'wrong-zip') { "$wine/frames.bin" } else { "$root/docs/evidence/generated-draw-win64.zip" }
$uuid = if ($Case -eq 'wrong-uuid') { '0' * 32 } else { 'cd3d9791fe794e0b3ec29fc16b74d31c' }
$message = $null
try {
    if ($Case -eq "positive") { & $route -Archive $archive -Report $dst -DeviceUuid $env:DEVICE_UUID }
    else { & $route -Archive $archive -Report $dst -DeviceUuid $uuid }
    $result = $LASTEXITCODE
} catch { $message = $_.Exception.Message }
if ($reject -ne [bool]$message -or (!$reject -and $result -ne $expected)) { throw "Unexpected result ($Case): $message / $result" }
if ($Case -eq 'wrong-zip') {
    if ($launches.Count -ne 0) { throw 'Unverified archive executed' }
} else {
    if (($launches -join ',') -ne 'dxdiag.exe,tower_vulkan_window.exe,check_frames.exe') { throw 'Unexpected launch sequence' }
    if ([int](Get-Content "$dst/app.exit") -ne $(if ($Case -eq 'both-failed') {7} else {0})) { throw 'Window exit lost' }
    if ([int](Get-Content "$dst/checker.exit") -ne $(if ($Case -in 'both-failed','checker-failed') {9} else {0})) { throw 'Checker exit lost' }
}
"SIMULATED $Case wrapper=$result message=$message"
