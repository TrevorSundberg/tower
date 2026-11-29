#requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateRange(0, 2147483647)][int]$Adapter = 0,
    [ValidatePattern('^(?:[0-9a-fA-F]{32})?$')][string]$DeviceUuid = '',
    [string]$Archive = "$PSScriptRoot/../../../docs/evidence/generated-draw-win64.zip",
    [string]$Report = 'windows-report'
)

$ErrorActionPreference = 'Stop'
$reportDir = (New-Item -ItemType Directory -Path $Report).FullName
trap {
    if ($reportDir) { $_ | Out-File "$reportDir/failure.txt" }
    break
}
if (!$IsWindows -or [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture -ne 'X64' -or
    [Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') {
    throw 'Run in native x64 PowerShell 7 on Windows.'
}

# Keep stdout, stderr and the actual OS exit separately, including after a timeout.
function Invoke-Bounded([string]$Name, [string]$Exe, [string[]]$Arguments, [int]$Seconds) {
    $start = @{
        FilePath = $Exe
        WorkingDirectory = $package
        PassThru = $true
        RedirectStandardOutput = "$reportDir/$Name.stdout"
        RedirectStandardError = "$reportDir/$Name.stderr"
    }
    if ($Arguments) { $start.ArgumentList = $Arguments }
    try { $child = Start-Process @start }
    catch {
        $_.Exception.ToString() | Set-Content "$reportDir/$Name.start-error"
        return 1
    }
    try {
        $clock = [Diagnostics.Stopwatch]::StartNew()
        if ($Name -eq 'app') {
            # Sample its loaded images directly. A PE import or a DLL on PATH only
            # identifies a candidate. Preserve the app's own status on early exits.
            while (!$child.HasExited -and $clock.ElapsedMilliseconds -lt 2000) {
                try {
                    $child.Refresh()
                    $modules = @($child.Modules | Where-Object ModuleName -in 'SDL3.dll','vulkan-1.dll')
                    if ($modules.Count -eq 2) {
                        $modules | Select-Object ModuleName, FileName,
                            @{n='Version';e={$_.FileVersionInfo.FileVersion}},
                            @{n='SHA256';e={(Get-FileHash -LiteralPath $_.FileName).Hash}} |
                            Export-Csv "$reportDir/runtime.csv" -NoTypeInformation
                        break
                    }
                } catch { $_.Exception.Message | Set-Content "$reportDir/module-probe.txt" }
                Start-Sleep -Milliseconds 20
            }
        }
        $expired = !$child.WaitForExit([int][Math]::Max(0, $Seconds * 1000 - $clock.ElapsedMilliseconds))
        if ($expired) {
            "Deadline ${Seconds}s" | Set-Content "$reportDir/$Name.timeout"
            if (!$child.HasExited) { $child.Kill($true) }
            if (!$child.WaitForExit(5000)) { throw "$Name failed to exit after termination" }
        }
        $child.WaitForExit()
        $child.ExitCode | Set-Content "$reportDir/$Name.exit"
        if ($expired) { return 124 }
        return $child.ExitCode
    } finally { $child.Dispose() }
}

$hash = (Get-FileHash -LiteralPath $Archive).Hash
$hash | Set-Content "$reportDir/archive.sha256"
if ($hash -ne '1066318e84bd22f7ed93372cd7e6b132bfee524fddb8555088fa92e8b2a87734') {
    throw "Unexpected Win64 fixture SHA-256 $hash"
}
$package = Join-Path $reportDir package
Expand-Archive -LiteralPath $Archive -DestinationPath $package
Get-ChildItem $package -File | Get-FileHash | ForEach-Object {
    "$($_.Hash)  $(Split-Path $_.Path -Leaf)"
} | Set-Content "$reportDir/package.sha256"

$system = [Environment]::SystemDirectory
@(
    [Runtime.InteropServices.RuntimeInformation]::OSDescription
    "OS build $([Environment]::OSVersion.Version), architecture $([Runtime.InteropServices.RuntimeInformation]::OSArchitecture)"
    "PowerShell $($PSVersionTable.PSVersion), session $((Get-Process -Id $PID).SessionId)"
    "Runner image $env:ImageOS $env:ImageVersion, checkout $env:GITHUB_SHA"
    "tower_vulkan_window.exe --generated-draw --adapter $Adapter"
    "Expected UUID $DeviceUuid"
    Get-ChildItem Env:VK_* | Where-Object Name -in VK_ICD_FILENAMES,VK_DRIVER_FILES,VK_ADD_DRIVER_FILES,VK_LOADER_DRIVERS_SELECT,VK_LOADER_DRIVERS_DISABLE
    $loader = Get-Item "$system/vulkan-1.dll" -ErrorAction SilentlyContinue
    if ($loader) { "System loader $($loader.FullName) $($loader.VersionInfo.FileVersion) $((Get-FileHash $loader).Hash)" }
    else { "System loader absent from $system" }
) | Out-File "$reportDir/host.txt" -Width 512

# dxdiag identifies the Windows display driver model even on guests with no usable ICD.
# Keep only display fields in the report. The raw XML also contains machine identifiers.
$xml = Join-Path $package display.xml
$dx = Invoke-Bounded dxdiag "$system/dxdiag.exe" @('/whql:off', '/x', ('"{0}"' -f $xml)) 45
$displays = @()
if ($dx -eq 0 -and (Test-Path $xml)) {
    try {
        $displays = @(([xml](Get-Content -Raw $xml)).DxDiag.DisplayDevices.DisplayDevice |
            Select-Object CardName, VendorID, DeviceID, DriverName, DriverVersion, DriverModel, CurrentMode)
    } catch { $_.Exception.Message | Set-Content "$reportDir/display-error.txt" }
}
$displays | Format-List | Out-File "$reportDir/display.txt" -Width 512

$env:VK_LOADER_DEBUG = 'error,warn,driver'
$app = Invoke-Bounded app "$package/tower_vulkan_window.exe" @('--generated-draw', '--adapter', "$Adapter") 120
# Run the ordinary checker once, including against a missing or partial capture.
$checker = Invoke-Bounded checker "$package/check_frames.exe" @() 60
$capture = Join-Path $package frames.bin
if (Test-Path $capture) {
    Move-Item $capture $reportDir
    Get-FileHash "$reportDir/frames.bin" | ForEach-Object Hash | Set-Content "$reportDir/capture.sha256"
}
# The original archive remains available by hash. Upload only this launch's evidence.
Remove-Item -Recurse $package
"window=$app checker=$checker dxdiag=$dx" | Tee-Object "$reportDir/status.txt"
if ($app -ne 0) { exit $app }
if ($checker -ne 0) { exit $checker }

$runtime = Import-Csv "$reportDir/runtime.csv"
if (!($runtime | Where-Object {
    $_.ModuleName -eq 'SDL3.dll' -and $_.FileName -eq (Join-Path $package 'SDL3.dll') -and
        $_.SHA256 -eq '66844f10251cc1c10619ed5d8e4e3224f564900ee6d69ba87d63de782addae40'
})) { throw 'Bundled SDL3 runtime identity missing' }
if (!($runtime | Where-Object { $_.ModuleName -eq 'vulkan-1.dll' -and $_.SHA256 -match '^[a-f0-9]{64}$' })) {
    throw 'Loaded Vulkan runtime identity missing'
}
$lines = Get-Content "$reportDir/app.stdout"
function Require-Line([string]$Pattern) {
    if (!($lines -cmatch $Pattern)) { throw "Missing application receipt matching $Pattern" }
}
Require-Line '^windows$'
Require-Line '^VK_KHR_win32_surface$'
Require-Line "^physical_device_index=$Adapter$"
Require-Line '^device_uuid=[0-9a-f]{32}$'
if ($DeviceUuid) { Require-Line "^device_uuid=$($DeviceUuid.ToLowerInvariant())$" }
$expected = (0..11) -join ','
foreach ($receipt in @(@('app','fenced_presented_frame'), @('checker','checked_frame'))) {
    $field = $receipt[1] + '='
    $outputLines = Get-Content "$reportDir/$($receipt[0]).stdout"
    $values = ($outputLines -cmatch "^$field") -replace "^$field"
    if (($values -join ',') -ne $expected) { throw "Incomplete or unordered $field receipt" }
}

# The Tower checker has now checked the 12 headers/extents, guards, pixels and EOF.
# Software, virtual and translation drivers may produce a correct image.
if (!($lines -cmatch '^(integrated|discrete) GPU \(hardware\)$')) {
    throw 'Pixel check passed. The selected Vulkan device did not report an integrated or discrete hardware GPU.'
}
function Device-Number([string]$Key) {
    $value = @($lines -cmatch "^$Key=[0-9]+$")
    if ($value.Count -ne 1) { throw "Missing or ambiguous $Key in application output" }
    return [uint32]($value[0].Split('=')[1])
}
$vendor = Device-Number vendor_id
$device = Device-Number device_id
$driver = Device-Number driver_id
# VkDriverId values for the AMD, NVIDIA and Intel proprietary Windows drivers.
$vendorDrivers = @{ 0x1002 = 1; 0x10de = 4; 0x8086 = 5 }
if ($vendorDrivers[[int]$vendor] -ne $driver) { throw "Unqualified vendor/driver pair $vendor/$driver" }
if (!($displays | Where-Object {
    $_.DriverModel -like 'WDDM*' -and $_.VendorID -eq ('0x{0:X4}' -f $vendor) -and $_.DeviceID -eq ('0x{0:X4}' -f $device)
})) { throw "No dxdiag WDDM display matching selected Vulkan PCI IDs $vendor/$device" }
"Vendor ICD and WDDM display IDs matched. Physical host identity requires the runner inventory."
exit 0
