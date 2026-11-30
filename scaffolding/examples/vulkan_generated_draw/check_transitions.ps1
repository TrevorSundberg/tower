#requires -Version 7.4
[CmdletBinding()]
param([string]$Report = 'windows-transitions')

$ErrorActionPreference = 'Stop'
$dir = (New-Item -ItemType Directory -Path $Report).FullName
$package = Join-Path $dir package

function Invoke-WindowProbe([string]$Argument, [string]$Name, [int]$Seconds) {
    $probe = Start-Process $observer -ArgumentList $Argument -WorkingDirectory $dir -NoNewWindow -PassThru -RedirectStandardOutput "$dir/$Name.stdout" -RedirectStandardError "$dir/$Name.stderr"
    try {
        if (!$probe.WaitForExit(1000 * $Seconds)) { throw "$Name exceeded $Seconds seconds" }
        $probe.WaitForExit()
        "$($Name)_exit=$($probe.ExitCode)" | Add-Content "$dir/status.txt"
        if ($probe.ExitCode -ne 0) { throw "$Name exited $($probe.ExitCode). See $Name.stdout" }
    } finally {
        if (!$probe.HasExited) {
            $probe.Kill($true)
            if (!$probe.WaitForExit(5000)) { throw "Unable to reap $Name after termination" }
            $probe.WaitForExit()
        }
        $probe.Dispose()
    }
}

try {
    if (!$IsWindows -or [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture -ne 'X64' -or
        [Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') { throw 'Requires native x64 Windows with a visible input desktop' }
    $evidence = "$PSScriptRoot/../../../docs/evidence"
    $archive = "$evidence/generated-draw-win64.zip"
    $observer = "$evidence/win64_window_probe.exe"
    $archiveHash = (Get-FileHash $archive).Hash
    $probeHash = (Get-FileHash $observer).Hash
    @(
        "checkout=$env:GITHUB_SHA image=$env:ImageOS $env:ImageVersion"
        "os=$([Environment]::OSVersion.Version) session=$((Get-Process -Id $PID).SessionId) session_name=$env:SESSIONNAME"
        "logical_processors=$([Environment]::ProcessorCount) compiler=sealed app renderer=SwiftShader"
        "tower_vulkan_window.exe --adapter 0 --frames 12000"
        "$archiveHash  generated-draw-win64.zip"
        "$probeHash  win64_window_probe.exe"
        Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,CurrentHorizontalResolution,CurrentVerticalResolution | Out-String
    ) | Set-Content "$dir/host.txt"
    if ($archiveHash -ne '1066318e84bd22f7ed93372cd7e6b132bfee524fddb8555088fa92e8b2a87734' -or
        $probeHash -ne '37b638bc5fca24e1193304344358230128bfd6fe601182982f454a37c3e769e5') { throw 'Unexpected game archive or window probe digest' }
    Expand-Archive -LiteralPath $archive -DestinationPath $package
    $hashes = & "$PSScriptRoot/stage_swiftshader.ps1" -Package $package -Report $dir
    $hashes['SDL3.dll'] = '66844f10251cc1c10619ed5d8e4e3224f564900ee6d69ba87d63de782addae40'
    $environment = @{
        VK_DRIVER_FILES = Join-Path $package vk_swiftshader_icd.json
        SDL_VULKAN_LIBRARY = Join-Path $package vulkan-1.dll
        VK_LOADER_DEBUG = 'error,warn,info,driver'
        VK_ICD_FILENAMES = $null
        VK_ADD_DRIVER_FILES = $null
        VK_LOADER_DRIVERS_SELECT = $null
        VK_LOADER_DRIVERS_DISABLE = $null
    }
    $environment | Out-File "$dir/swiftshader.txt" -Append -Width 512
    $app = Start-Process "$package/tower_vulkan_window.exe" -ArgumentList '--adapter 0 --frames 12000' -NoNewWindow -PassThru -WorkingDirectory $package -Environment $environment -RedirectStandardOutput "$dir/app.stdout" -RedirectStandardError "$dir/app.stderr"
    try {
        $deadline = [Diagnostics.Stopwatch]::StartNew()
        $names = 'SDL3.dll','vulkan-1.dll','vk_swiftshader.dll'
        do {
            if ($app.HasExited) { throw "Game exited during startup ($($app.ExitCode))" }
            $app.Refresh()
            try {
                $loaded = @($app.Modules | Where-Object ModuleName -in $names)
            } catch {
                $_.Exception.Message | Set-Content "$dir/module-probe.txt"
                $loaded = @()
            }
            if ($loaded.Count -eq $names.Count) { break }
            Start-Sleep -Milliseconds 50
        } while ($deadline.Elapsed.TotalSeconds -lt 20)
        $loaded | Select-Object ModuleName,FileName,@{n='SHA256';e={(Get-FileHash -LiteralPath $_.FileName).Hash}} | Export-Csv "$dir/runtime.csv" -NoTypeInformation
        $runtime = Import-Csv "$dir/runtime.csv"
        foreach ($name in $names) {
            $module = @($runtime | Where-Object ModuleName -eq $name)
            if ($module.Count -ne 1 -or $module[0].FileName -ne (Join-Path $package $name) -or
                $module[0].SHA256 -ne $hashes[$name]) { throw "Missing or wrong mapped $name" }
        }

        Invoke-WindowProbe ([string]$app.Id) probe 80
        if (!$app.WaitForExit(8000)) { throw 'WM_CLOSE did not retire the game in 8 seconds' }
    } finally {
        if (!$app.HasExited) {
            "failure_cleanup close_requested=$($app.CloseMainWindow())" | Add-Content "$dir/status.txt"
            if (!$app.WaitForExit(3000)) {
                'failure_cleanup killed_game' | Add-Content "$dir/status.txt"
                $app.Kill($true)
                if (!$app.WaitForExit(5000)) { throw 'Unable to reap game after termination' }
            }
        }
        $app.WaitForExit()
        $gameExit = $app.ExitCode
        "app_exit=$gameExit" | Add-Content "$dir/status.txt"
        $app.Dispose()
    }
    if ($gameExit -ne 0) { throw "Game exit $gameExit" }
    Invoke-WindowProbe '--check-report' drawables 5
    'Native Win32 SwiftShader window transitions passed' | Tee-Object "$dir/status.txt" -Append
} catch {
    $_ | Out-File "$dir/failure.txt"
    throw
}
