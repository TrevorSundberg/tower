#requires -Version 7.4
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Report,
    [ValidateSet('swiftshader','installed')][string]$Renderer = 'swiftshader'
)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'An interactive Windows console is required' }
$dir = (New-Item -ItemType Directory $Report).FullName
$pkg = (New-Item -ItemType Directory "$dir/package").FullName
$evidence = "$PSScriptRoot/../../../docs/evidence"
function Expand-Pinned($Name, $Digest, $Destination) {
    $file = "$evidence/$Name.zip"
    $actual = (Get-FileHash -LiteralPath $file).Hash
    "$actual  $Name.zip" | Add-Content "$dir/inputs.txt"
    if ($actual -ne $Digest) { throw "Wrong package $file" }
    Expand-Archive $file -DestinationPath $Destination
}
Expand-Pinned 'windows-display-modes' 'ee2066dc0abd062f47437a30b85e54f767d0f5bc88b048c30f6ed430077b4c91' "$pkg/base"
Expand-Pinned 'windows-display-placement' 'bba967df2435a0894e7c717a793b12017582f912569f86c7d3521dad66f01356' "$pkg/player"
$player = "$pkg/player/tower_vulkan_window.exe"
$probe = "$pkg/player/window_probe.exe"
$oracle = "$pkg/player/mode_oracle.exe"
Copy-Item "$pkg/base/windows/SDL3.dll","$pkg/base/windows/mode_oracle.exe" "$pkg/player"
$opts = @{ SDL_VIDEO_DRIVER='windows'; VK_LOADER_DEBUG='driver' }
if ($Renderer -eq 'swiftshader') {
    $driverDir = Join-Path $pkg 'player'
    $swift = & "$pkg/base/recipe/stage_swiftshader.ps1" -Package $driverDir -Report $dir
    $opts.VK_DRIVER_FILES = Join-Path $driverDir 'vk_swiftshader_icd.json'
    $opts.SDL_VULKAN_LIBRARY = Join-Path $driverDir 'vulkan-1.dll'
    $opts.VK_ICD_FILENAMES = $null
}
Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber | Export-Csv "$dir/os.csv"
Get-CimInstance Win32_VideoController | Select-Object Name,PNPDeviceID,DriverVersion | Export-Csv "$dir/controllers.csv"
function Start-Case($Tag, $Path, [string[]]$Argv) {
    "$Tag $Path $($Argv -join ' ')" | Add-Content "$dir/commands.txt"
    $params = @{FilePath=$Path; WorkingDirectory=$dir; Environment=$opts; NoNewWindow=$true; PassThru=$true
        RedirectStandardOutput="$dir/$Tag.stdout"; RedirectStandardError="$dir/$Tag.stderr"}
    if ($Argv.Count) { $params.ArgumentList = $Argv }
    Start-Process @params
}
function Finish-Case($Tag, $Process, $Expected) {
    if (!$Process.WaitForExit(90000)) { throw "$Tag timed out" }
    $Process.WaitForExit()
    "$Tag exit=$($Process.ExitCode) expected=$Expected" | Add-Content "$dir/status.txt"
    if ($Process.ExitCode -ne $Expected) { throw "$Tag exited $($Process.ExitCode), expected $Expected" }
}
function Close-Case($Process) {
    try {
        if (!$Process.HasExited) { $Process.Kill($true) }
        if (!$Process.WaitForExit(8000)) { throw 'Failed to reap supervised process' }
    } finally { $Process.Dispose() }
}
function Run-Case($Tag, $Path, [string[]]$Argv, $Expected = 0) {
    $p = Start-Case $Tag $Path $Argv
    try { Finish-Case $Tag $p $Expected } finally { Close-Case $p }
}
function Match-Line($Tag, $Pattern) {
    $rows = @(Select-String -CaseSensitive -Path "$dir/$Tag.stdout" -Pattern $Pattern)
    if ($rows.Count -eq 0) { throw "$Tag missing $Pattern" }
    $rows[-1].Matches[0]
}
function Assert-Same($A, $B) {
    if (![Linq.Enumerable]::SequenceEqual([string[]]$A,[string[]]$B)) { throw 'Output snapshots differ' }
}
function Snapshot($Tag) {
    Run-Case $Tag $probe @('--outputs')
    # HMONITOR values can be reissued. Compare the device, ID and named native settings.
    Get-Content "$dir/$Tag.stdout" | Where-Object { !$_.StartsWith('sdl_hmonitor=') }
}
function Read-OutputMap($Lines) {
    $map = [ordered]@{}
    foreach ($line in $Lines) {
        if ($line -cmatch '^output_id=(\d+) primary=([01]) device=(\S+)$') {
            $id = $Matches[1]
            $map.Add($id, @{Primary=($Matches[2] -eq '1'); Device=$Matches[3]})
        }
    }
    if (@($map.Values | Where-Object Primary).Count -ne 1) { throw 'Expected one primary Windows display' }
    return $map
}
function Read-Listing($Lines) {
    $map = @{}
    foreach ($line in $Lines) {
        if ($line -cmatch '^display_id=(\d+)$') {
            $id = $Matches[1]
            $map.Add($id, @{Offers=[Collections.Generic.List[string]]::new()})
        } elseif ($line -cmatch '^desktop (\d+ \d+ \d+ \d+)$') {
            $map[$id].Desktop = $Matches[1]
        } elseif ($line -cmatch '^--exclusive (\d+ \d+ \d+ \d+)$') {
            $map[$id].Offers.Add($Matches[1])
        }
    }
    return $map
}

function Confirm-Placement($tag) {
    $actual = (Match-Line $tag '^swapchain_display=(\d+)$').Groups[1].Value
    if (!$outputs.Contains($actual)) { throw "$tag unknown swapchain display $actual" }
    if ($tag -ne 'default') {
        if ($actual -ne $selected) { throw "$tag swapchain on $actual, requested $selected" }
        $null = Match-Line $tag "^requested_display_id=$selected$"
        $null = Match-Line $tag "^display_id=$selected$"
    }
    $mode = @{desktop=2;exclusive=3;default=0}[$tag]
    $timing = if ($tag -eq 'exclusive') { $exclusive } else { $listing[$actual].Desktop }
    $w,$h,$n,$d = $timing -split ' '
    if (!$d -or [uint64]$d -eq 0) { throw "$tag missing exact refresh on $actual" }
    $hz = [math]::Floor([double]$n / [double]$d)
    $device = [regex]::Escape($outputs[$actual].Device)
    $native = "^active_device=$device width=$w height=$h native_hz=$hz$"
    $window = (Match-Line "$tag-hwnd" '^phase=\d+ hwnd=(\S+) style=0x[0-9a-fA-F]+ monitor=(\S+)$').Groups
    $owner = (Match-Line "$tag-hwnd" '^game_pid=(\d+)$').Groups[1].Value
    $null = Match-Line "$tag-during" "^game_hwnd=$($window[1].Value) pid=$owner monitor=$($window[2].Value)$"
    $null = Match-Line "$tag-hwnd" $native
    $null = Match-Line "$tag-during" "^output_id=$actual primary=[01] device=$device$"
    $null = Match-Line "$tag-during" $native
    $null = Match-Line "$tag-hwnd" '^fresh_desktop_colors='
    if ($tag -ne 'default') {
        $null = Match-Line "$tag-hwnd" "^client_pixels=${w}x$h "
        $null = Match-Line $tag "^swapchain_width=$w$"
        $null = Match-Line $tag "^swapchain_height=$h$"
    }
    foreach ($field in "effective_window_mode=$mode","display_width=$w","display_height=$h","refresh_numerator=$n","refresh_denominator=$d",'presented_frames=480','VK_KHR_win32_surface','physical_device_index=0','driver_id=\d+','device_uuid=[a-f0-9]{32}') {
        $null = Match-Line $tag "^$field$"
    }
    if ($Renderer -eq 'swiftshader') {
        $null = Match-Line $tag '^CPU \(software\)$'
        $null = Match-Line $tag '^SwiftShader driver$'
    }
    $null = Match-Line $tag '^(CPU \(software\)|discrete GPU \(hardware\)|integrated GPU \(hardware\)|virtual GPU|other.*)$'
}

# Keep the raw dxdiag XML (which includes host identifiers) outside the report artifact.
$xml = "$pkg/display.xml"
Run-Case dxdiag "$env:SystemRoot/System32/dxdiag.exe" @('/whql:off','/x',('"{0}"' -f $xml))
$displays = @(([xml](Get-Content -Raw $xml)).DxDiag.DisplayDevices.DisplayDevice |
    Select-Object DeviceName,CardName,VendorID,DeviceID,DriverName,DriverVersion,DriverModel,CurrentMode)
$displays | Export-Csv "$dir/dxdiag-display.csv"
if (!($displays | Where-Object DriverModel)) { throw 'dxdiag returned no display driver model' }
Run-Case listing $player @('--list-display-modes')
Run-Case oracle $oracle @()
$rows = @(Get-Content "$dir/listing.stdout" | Select-Object -Skip 2)
Assert-Same $rows @(Get-Content "$dir/oracle.stdout" | Where-Object { !$_.StartsWith('win32_device=') })
$listing = Read-Listing $rows
$baseline = @(Snapshot baseline)
$null = Match-Line baseline '^game_hwnd=none$'
$outputs = Read-OutputMap $baseline
Assert-Same @($outputs.Keys | Sort-Object) @($listing.Keys | Sort-Object)
$id = @($outputs.Keys | Where-Object { !$outputs[$_].Primary } | Select-Object -First 1)
$selected = if ($id.Count) { $id[0] } else { @($outputs.Keys)[0] }
Run-Case plan $probe @('--plan-display',$selected)
$exclusive = (Match-Line plan '^request=(\d+ \d+ \d+ \d+)$').Groups[1].Value
if (!$listing[$selected].Offers.Contains($exclusive)) { throw "No selected-output offer $exclusive on $selected" }
$missing = [uint32]::MaxValue
while ($listing.ContainsKey([string]$missing)) { $missing-- }

foreach ($tag in 'desktop','exclusive','missing','default') {
    Assert-Same $baseline @(Snapshot "$tag-before")
    try {
        if ($tag -eq 'missing') {
            Run-Case missing $player @('--desktop','--display',[string]$missing,'--frames','3') 1
            $null = Match-Line missing '^requested display ID unavailable$'
            if (Select-String -Path "$dir/missing.stdout" -Pattern 'first frame presented|presented_frames=|swapchain_display=') { throw 'Missing ID reached presentation' }
            continue
        }
        $launch = switch ($tag) {
            desktop { '--desktop','--display',$selected }
            exclusive { @('--exclusive') + ($exclusive -split ' ') + @('--display',$selected) }
        }
        $argv = @('--frames','480') + @($launch | Where-Object { $_ })
        $proc = Start-Case $tag $player $argv
        try {
            $timer = [Diagnostics.Stopwatch]::StartNew()
            while (!(Select-String -Path "$dir/$tag.stdout" -Pattern '^first frame presented$' -Quiet)) {
                if ($proc.HasExited -or $timer.Elapsed.TotalSeconds -gt 30) { throw "$tag missed first frame" }
                Start-Sleep -Milliseconds 40
            }
            $proc.Refresh()
            $modules = @($proc.Modules | Select-Object ModuleName,FileName)
            $modules | Export-Csv "$dir/$tag-modules.csv"
            $null = Snapshot "$tag-during"
            $command = if ($tag -eq 'default') { '--placement-window' } else { '--placement-fullscreen' }
            Run-Case "$tag-hwnd" $probe @($command,[string]$proc.Id)
            Finish-Case $tag $proc 0
            $modules = @($modules | Select-Object ModuleName,FileName,@{n='SHA256';e={(Get-FileHash -LiteralPath $_.FileName).Hash}})
            $modules | Export-Csv "$dir/$tag-modules.csv"
            foreach ($name in 'SDL3.dll','vulkan-1.dll') {
                if (@($modules | Where-Object ModuleName -eq $name).Count -ne 1) { throw "$tag missing $name" }
            }
            if (($modules | Where-Object ModuleName -eq 'SDL3.dll').SHA256 -ne (Get-FileHash "$pkg/player/SDL3.dll").Hash) { throw 'Unexpected mapped SDL' }
            if ($Renderer -eq 'swiftshader') {
                foreach ($name in 'vulkan-1.dll','vk_swiftshader.dll') {
                    if (($modules | Where-Object ModuleName -eq $name).SHA256 -ne $swift[$name]) { throw "$tag wrong mapped $name" }
                }
            }
        } finally { Close-Case $proc }
        Confirm-Placement $tag
    } catch {
        $_ | Out-File "$dir/$tag-error.txt"
        throw
    } finally {
        Assert-Same $baseline @(Snapshot "$tag-after")
        Run-Case "$tag-final-list" $player @('--list-display-modes')
        Assert-Same $rows @(Get-Content "$dir/$tag-final-list.stdout" | Select-Object -Skip 2)
    }
}
'Placement checks passed' | Tee-Object -Append "$dir/status.txt"
