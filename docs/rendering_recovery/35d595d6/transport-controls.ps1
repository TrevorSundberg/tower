# Linux PowerShell only. Replay the retained capture. Emulate Win32 process
# discovery, display and application output. Run the real Tower CPU comparison.
param([string]$Case)
$ErrorActionPreference = 'Stop'
if ($IsWindows) { throw 'Linux control only' }
$root = (Get-Location).Path
$work = "$root/build/win-software"
$route = "$root/scaffolding/examples/vulkan_generated_draw/check_native.ps1"
$dst = "$work/final-report $Case"
$archive = "$root/docs/evidence/generated-draw-win64.zip"
Set-Variable IsWindows -Value $true -Force

function Invoke-WebRequest($Uri,$OutFile,$TimeoutSec) {
    if ($Uri -ne 'https://storage.googleapis.com/chrome-for-testing-public/158.0.8127.88/win64/chrome-headless-shell-win64.zip') { throw 'Unexpected download' }
    if ($Case -eq 'bad-distribution') { Set-Content -LiteralPath $OutFile bad }
    else { New-Item -ItemType HardLink -Path $OutFile -Target "$work/cft.zip" | Out-Null }
}
function Start-Process($FilePath,$WorkingDirectory,$PassThru,$RedirectStandardOutput,$RedirectStandardError,$ArgumentList,$Environment) {
    $rc = 0
    $modules = @()
    Set-Content $RedirectStandardError 'SIMULATED Win32 host'
    switch (Split-Path $FilePath -Leaf) {
        'dxdiag.exe' {
            '<DxDiag><DisplayDevices><DisplayDevice><DriverModel>WDDM 1.3</DriverModel><VendorID>0x1414</VendorID><DeviceID>0x008C</DeviceID></DisplayDevice></DisplayDevices></DxDiag>' | Set-Content ($ArgumentList[-1].Trim('"'))
        }
        'tower_vulkan_window.exe' {
            if ($Environment.VK_DRIVER_FILES -ne (Join-Path $WorkingDirectory 'vk_swiftshader_icd.json') -or
                $Environment.SDL_VULKAN_LIBRARY -ne (Join-Path $WorkingDirectory 'vulkan-1.dll')) { throw 'Incorrect child environment' }
            $log = (Get-Content "$work/previous/wine/final-explicit.log" -Raw).Split('checked_frame=0')[0]
            $log = $log.Replace('NVIDIA GeForce RTX 3090','SwiftShader Device (Subzero)').Replace('discrete GPU (hardware)','CPU (software)').Replace('vendor_id=4318','vendor_id=6880').Replace('device_id=8708','device_id=49374').Replace('driver_id=4','driver_id=10').Replace('NVIDIA','SwiftShader driver')
            if ($Case -eq 'wrong-driver') { $log = $log.Replace('driver_id=10','driver_id=4') }
            if ($Case -eq 'wrong-resize') { $log = $log.Replace('swapchain_width=511','swapchain_width=512') }
            if ($Case -eq 'missing-present') { $log = $log.Replace('fenced_presented_frame=5','fenced_presented_frame=4') }
            $log | Set-Content $RedirectStandardOutput
            if ($Case -eq 'app-failure') { $rc = 7 }
            else { Copy-Item "$work/previous/wine/frames.bin" $WorkingDirectory }
            if ($Case -eq 'wrong-hash') { Add-Content (Join-Path $WorkingDirectory 'vk_swiftshader.dll') 'tamper' }
            $modules = foreach ($name in 'SDL3.dll','vk_swiftshader.dll','vulkan-1.dll') {
                $path = Join-Path $WorkingDirectory $name
                if ($Case -eq 'wrong-module' -and $name -eq 'vk_swiftshader.dll') { $path = "$work/chrome-headless-shell-win64/$name" }
                [pscustomobject]@{ModuleName=$name; FileName=$path; FileVersionInfo=@{FileVersion='synthetic'}}
            }
        }
        'check_frames.exe' {
            if ($Environment) { throw 'Child selection leaked to CPU checker' }
            Push-Location $WorkingDirectory
            try {
                & "$work/checker-source/check_frames" frames.bin > $RedirectStandardOutput
                $rc = $LASTEXITCODE
            } finally { Pop-Location }
            if ($Case -eq 'false-negative' -and $RedirectStandardOutput -like '*/negative.stdout') { $rc = 0 }
        }
        default { throw "Unexpected launch $FilePath" }
    }
    $child = [pscustomobject]@{ HasExited=$false; ExitCode=$rc; Modules=$modules }
    foreach ($method in 'Refresh','Dispose') { $child | Add-Member ScriptMethod $method {} }
    $child | Add-Member ScriptMethod WaitForExit { if ($args.Count -gt 0) { $true } }
    $child
}

$message = $null
try {
    & $route -Report $dst -Renderer swiftshader
    $result = $LASTEXITCODE
} catch { $message = $_.Exception.Message }
$expected = @{
    'positive' = ''; 'app-failure' = ''; 'bad-distribution' = 'Unexpected Chrome'; 'wrong-module' = 'Loaded vk_swiftshader.dll'; 'wrong-hash' = 'Loaded vk_swiftshader.dll'; 'wrong-driver' = 'driver_id=10'; 'wrong-resize' = 'swapchain_width=511'; 'missing-present' = 'Incomplete or unordered'; 'false-negative' = 'Negative checker exit 0'
}[$Case]
if ($expected) {
    if (!$message -or !$message.Contains($expected)) { throw "Wrong failure for ${Case}: $message / $result" }
} elseif ($message -or $result -ne $(if ($Case -eq 'app-failure') {7} else {0})) { throw "Unexpected result for ${Case}: $message / $result" }
if ($Case -eq 'positive') {
    if ((Get-FileHash "$dst/frames.bin").Hash -ne (Get-FileHash "$work/previous/wine/frames.bin").Hash) { throw 'Original capture mutated' }
    if (!(Select-String -Quiet '^Offset 11372951,' "$dst/negative.txt")) { throw 'Wrong mutation offset' }
}
"SIMULATED Win32 $Case | exit $result | $message"
