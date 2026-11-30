#requires -Version 7.4
[CmdletBinding()]
param([string]$Report = 'windows-transitions', [switch]$VSyncOnly, [switch]$MinimizeOnly, [switch]$BoundVertexOnly, [switch]$PerspectiveOnly, [switch]$ThreeQuarterOnly)

$ErrorActionPreference = 'Stop'
$dir = (New-Item -ItemType Directory -Path $Report).FullName
$package = Join-Path $dir package
$perspectiveCase = $PerspectiveOnly -or $ThreeQuarterOnly
$vertexCase = $BoundVertexOnly -or $perspectiveCase
$perspectiveOption = if ($ThreeQuarterOnly) { '--three-quarter' } else { '--perspective' }
$fragmentModule = if ($ThreeQuarterOnly) { 'three_quarter_fragment' } else { 'smooth_fragment' }

function Start-WindowProbe([string]$Argument, [string]$Name, [string]$Directory) {
    Start-Process $observer -ArgumentList $Argument -Environment $environment -WorkingDirectory $Directory -NoNewWindow -PassThru -RedirectStandardOutput "$Directory/$Name.stdout" -RedirectStandardError "$Directory/$Name.stderr"
}

function Wait-WindowProbe($probe, [string]$Name, [int]$Seconds, [string]$Directory, [int]$ExpectedExit = 0) {
    if (!$probe.WaitForExit(1000 * $Seconds)) { throw "$Name exceeded $Seconds seconds" }
    $probe.WaitForExit()
    "$($Name)_exit=$($probe.ExitCode)" | Add-Content "$Directory/status.txt"
    if ($probe.ExitCode -ne $ExpectedExit) { throw "$Name exited $($probe.ExitCode), expected $ExpectedExit. See $Name.stdout" }
}

function Stop-WindowProbe($probe) {
    if (!$probe.HasExited) {
        $probe.Kill($true)
        if (!$probe.WaitForExit(5000)) { throw 'Unable to reap observer after termination' }
    }
    $probe.WaitForExit()
}

function Invoke-WindowProbe([string]$Argument, [string]$Name, [int]$Seconds, [string]$Directory = $dir, [int]$ExpectedExit = 0) {
    $probe = Start-WindowProbe $Argument $Name $Directory
    try { Wait-WindowProbe $probe $Name $Seconds $Directory $ExpectedExit }
    finally { Stop-WindowProbe $probe; $probe.Dispose() }
}

function Confirm-Runtime($app) {
    $deadline = [Diagnostics.Stopwatch]::StartNew()
    $names = 'SDL3.dll','vulkan-1.dll','vk_swiftshader.dll'
    if ($Minimize -or $vertexCase) { $names += 'VkLayer_api_dump.dll' }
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
        $base = if ($name -eq 'VkLayer_api_dump.dll') { $environment.VK_LAYER_PATH } else { $package }
        if ($module.Count -ne 1 -or $module[0].FileName -ne (Join-Path $base $name) -or
            $module[0].SHA256 -ne $hashes[$name]) { throw "Missing or wrong mapped $name" }
    }
}

function Invoke-Game([string]$dir, [string]$Arguments, [switch]$Exclusive, [Diagnostics.Process]$FocusProbe, [switch]$Negative, [switch]$VSync, [switch]$Minimize) {
    "tower_vulkan_window.exe $Arguments" | Set-Content "$dir/command.txt"
    $app = Start-Process "$package/tower_vulkan_window.exe" -ArgumentList $Arguments -NoNewWindow -PassThru -WorkingDirectory $package -Environment $environment -RedirectStandardOutput "$dir/app.stdout" -RedirectStandardError "$dir/app.stderr"
    try {
        if ($Negative) {
            if (!$app.WaitForExit(15000)) { throw 'Unsupported timing request exceeded 15 seconds' }
        } else {
            if ($FocusProbe) {
                [IO.File]::WriteAllText("$dir/game.pid.tmp", [string]$app.Id)
                [IO.File]::Move("$dir/game.pid.tmp", "$dir/game.pid")
            }
            Confirm-Runtime $app
            $arg = [string]$app.Id
            if ($Exclusive) { $arg = "--exclusive $arg" }
            if ($BoundVertexOnly) { $arg = "--bound-vertex $arg" }
            if ($perspectiveCase) { $arg = "$perspectiveOption $arg" }
            if ($Minimize) { $arg = "--minimize $arg" }
            if ($VSync) { $arg = "--vsync $arg" }
            if ($FocusProbe) { Wait-WindowProbe $FocusProbe probe 80 $dir }
            else { Invoke-WindowProbe $arg probe 80 -Directory $dir }
            if (!$app.WaitForExit(8000)) { throw 'WM_CLOSE did not retire the game in 8 seconds' }
        }
    } finally {
        if ($FocusProbe) { Stop-WindowProbe $FocusProbe }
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
    if ($Negative) {
        $output = Get-Content "$dir/app.stdout"
        if ($gameExit -ne 1 -or $output -notcontains 'requested exclusive resolution and refresh unavailable' -or $output -contains 'first frame presented') {
            throw "Unexpected result for unoffered timing, exit $gameExit. See $dir/app.stdout and app.stderr"
        }
    } elseif ($gameExit -ne 0) { throw "Game exit $gameExit" }
}

function Enable-ApiDump([string]$case, [bool]$Detailed) {
    $environment.VK_LAYER_PATH = & "$PSScriptRoot/stage_api_dump.ps1" -Package $package -Report $case
    $hashes['VkLayer_api_dump.dll'] = '4f0431432e2491353dedfb6d652182b4bb199111abc6c23ca632337cd54c1a3b'
    $environment.VK_INSTANCE_LAYERS = 'VK_LAYER_LUNARG_api_dump'
    $environment.VK_APIDUMP_LOG_FILENAME = Join-Path $case vulkan.txt
    $environment.VK_APIDUMP_FLUSH = 'true'
    $environment.VK_APIDUMP_DETAILED = $Detailed.ToString().ToLowerInvariant()
    if (!$Detailed) { $environment.VK_APIDUMP_OUTPUT_RANGE = '0-0' }
    $environment.VK_APIDUMP_OUTPUT_FORMAT = 'text'
    $environment | Out-File "$case/api_dump.txt" -Append -Width 512
}

# Compare the Windows layer's complete shader-word dumps and follow its returned handles.
function Confirm-PerspectivePipeline([string]$Directory, [string]$PackagePath) {
    $calls = (Get-Content -Raw -LiteralPath "$Directory/vulkan.txt") -split '\r?\n\r?\n'
    $modules = @($calls -cmatch '(?m)^vkCreateShaderModule\(.*VK_SUCCESS')
    $pipelines = @($calls -cmatch '(?m)^vkCreateGraphicsPipelines\(.*VK_SUCCESS')
    if ($modules.Count -ne 2 -or $pipelines.Count -ne 1) { throw 'Expected two shader modules and one graphics pipeline' }
    $stages = foreach ($name in 'perspective_vertex',$fragmentModule) {
        $bytes = [IO.File]::ReadAllBytes("$PackagePath/$name.spv")
        $words = for ($i = 0; $i -lt $bytes.Length; $i += 4) { '0x{0:x8}' -f [BitConverter]::ToUInt32($bytes,$i) }
        $code = '[ ' + ($words -join ', ') + ' ]'
        $created = @($modules | Where-Object { $_.Contains($code) })
        if ($created.Count -ne 1 -or $created[0] -notmatch 'pShaderModule:\s+VkShaderModule\* = ([0-9A-Fa-f]+)') {
            throw "Missing exact $name bytes or module handle in vkCreateShaderModule"
        }
        $handle = $Matches[1]
        $stage = if ($name -eq 'perspective_vertex') { 'VERTEX' } else { 'FRAGMENT' }
        if ($pipelines[0] -notmatch "VK_SHADER_STAGE_${stage}_BIT\)\s+module:\s+VkShaderModule = $handle\b") { throw "Missing $name pipeline stage" }
        [pscustomobject]@{ Stage=$stage; Module=$handle; Resource="$name.spv"; Bytes=$bytes.Length
            SHA256=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)) }
    }
    if ($pipelines[0] -notmatch 'pPipelines\[0\]:\s+VkPipeline = ([0-9A-Fa-f]+)') { throw 'Missing graphics pipeline handle' }
    $pipeline = $Matches[1]
    $binds = @($calls -cmatch '(?m)^vkCmdBindPipeline\(')
    if (!$binds.Count -or @($binds -notmatch "pipeline:\s+VkPipeline = $pipeline\b").Count) { throw 'Unexpected bound pipeline' }
    $stages | Select-Object *,@{n='BoundPipeline';e={$pipeline}} | Export-Csv "$Directory/pipeline.csv" -NoTypeInformation
}

function Invoke-ShaderCase([string]$reportRoot, [switch]$Minimize) {
    $name = if ($Minimize) { 'minimize' } else { 'vsync' }
    $case = (New-Item -ItemType Directory -Path "$reportRoot/$name").FullName
    $sources = @("$PSScriptRoot/window_probe.tower", "$PSScriptRoot/vsync_report.tower",
        "$PSScriptRoot/transition_report.tower", "$PSScriptRoot/exclusive_display.tower",
        "$PSScriptRoot/check_transitions.ps1", "$PSScriptRoot/stage_swiftshader.ps1",
        "$PSScriptRoot/../../../.github/workflows/windows_transitions.yml")
    if ($Minimize) {
        $sources += "$PSScriptRoot/minimize_report.tower", "$PSScriptRoot/stage_api_dump.ps1"
        $environment = $environment.Clone()
        $hashes = $hashes.Clone()
        Enable-ApiDump $case $false
    }
    Get-FileHash -LiteralPath ($sources + @($archive, $observer, "$package/tower_vulkan_window.exe",
        "$package/triangle.spv", "$package/draw_color.spv")) | Export-Csv "$case/inputs.csv" -NoTypeInformation
    $gameHash = (Get-FileHash -LiteralPath "$package/tower_vulkan_window.exe").Hash
    if ($gameHash -ne '994c599dccf1fa3910b2f70a6c78a024574adc9eb4fb705d0cc45e34eddd813c') { throw 'Unexpected game PE' }
    $environment['SDL_EVENT_LOGGING'] = '1'
    $shaders = '--shaders triangle.spv 820 5a694b3ee348be8f3a2957845acf0976c7564601f500e7c934a2fb9766f030d1 draw_color.spv 876 419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70'
    $arguments = "--adapter 0 --frames 12000 $shaders --push-colors 2643169 5941784"
    if ($Minimize) {
        Invoke-WindowProbe '--save-desktop' desktop-before 10 -Directory $case
        try { Invoke-Game $case $arguments -Minimize }
        finally { Invoke-WindowProbe '--after' after-close 10 -Directory $case }
        Invoke-WindowProbe '--check-minimize' decisions 10 -Directory $case
        $refusal = (New-Item -ItemType Directory -Path "$case/missing-trace").FullName
        foreach ($file in 'app.stdout','app.stderr','probe.stdout') {
            Copy-Item -LiteralPath "$case/$file" -Destination $refusal
        }
        Invoke-WindowProbe '--check-minimize' refusal 5 -Directory $refusal -ExpectedExit 1
        if (!(Select-String -LiteralPath "$refusal/refusal.stdout" -SimpleMatch 'missing flushed API dump vulkan.txt' -Quiet)) {
            throw 'Missing-trace control exited without the required diagnosis'
        }
        'Decorated minimize, Vulkan call counts, restored shader pixels and close passed' | Tee-Object "$case/status.txt" -Append
        return
    }
    Invoke-Game $case $arguments -VSync
    Invoke-WindowProbe '--check-vsync' decisions 5 -Directory $case
    'Native Win32 SwiftShader V decisions and close passed' | Tee-Object "$case/status.txt" -Append
}

try {
    if (!$IsWindows -or [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture -ne 'X64' -or
        [Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') { throw 'Requires native x64 Windows with a visible input desktop' }
    $evidence = "$PSScriptRoot/../../../docs/evidence"
    if ($vertexCase) {
        if ($VSyncOnly -or $MinimizeOnly -or ($BoundVertexOnly -and $perspectiveCase) -or ($PerspectiveOnly -and $ThreeQuarterOnly)) { throw 'Select a single focused case' }
        $archiveName = 'vertex-window-win64.zip'
        $expected = '6b5c32b05b4b53b9ccdbbecf3148911fe47851d14d43db46b6527fdfd9a3960e'
        $sources = 'game_source=f745e88359a37c1ff526e9cf85ca8fe4f01623c3 observer_source=3b62db74125ca1ba270f750dc53f6b2dd9469eec'
        if ($PerspectiveOnly) {
            $archiveName = 'perspective-window-win64.zip'
            $expected = 'f513f68831b5309311c49d8237684a6af568c8f64767ffe8692abf82673e6f4a'
            $sources = 'game_source=043f679295886f8fc350234eea422799186412b5 observer_source=b0235f876166235ad663948236266c0b8a698ced'
        }
        if ($ThreeQuarterOnly) {
            $archiveName = 'three-quarter-window-win64.zip'
            $expected = 'ce5507feeef775b864c7cac956c66a5146b962a481b94bf745697643e677cf2a'
            $sources = 'game_and_observer_source=f194aface5dbd2e7ea9f7e6a9a944df69d3085f5 shader_compiler=bb8ff1d45efaa8ac37dc4dd78da8fc69dddaf80a'
        }
        $archive = Join-Path $evidence $archiveName
        $archiveHash = (Get-FileHash $archive).Hash
        if ($archiveHash -ne $expected) { throw "Unexpected digest for $archiveName" }
        Expand-Archive -LiteralPath $archive -DestinationPath $package
        $observer = Join-Path $package vertex_window_probe.exe
        @(
            "checkout=$env:GITHUB_SHA image=$env:ImageOS $env:ImageVersion"
            "os=$([Environment]::OSVersion.Version) session=$((Get-Process -Id $PID).SessionId) session_name=$env:SESSIONNAME"
            $sources
            "$archiveHash  $archiveName"
            Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors | Out-String
            Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,CurrentHorizontalResolution,CurrentVerticalResolution | Out-String
        ) | Set-Content "$dir/host.txt"
        Get-ChildItem $package -File | Get-FileHash | Export-Csv "$dir/inputs.csv" -NoTypeInformation
    } else {
        $archive = "$evidence/generated-draw-win64.zip"
        $observer = "$evidence/win64_window_probe.exe"
        $archiveHash = (Get-FileHash $archive).Hash
        $probeHash = (Get-FileHash $observer).Hash
        @(
            "checkout=$env:GITHUB_SHA image=$env:ImageOS $env:ImageVersion"
            "os=$([Environment]::OSVersion.Version) session=$((Get-Process -Id $PID).SessionId) session_name=$env:SESSIONNAME"
            "game_source=9a370c5a546fd163319a29d7677a70f8e557eb00 baseline_run=46309030167"
            "shader_baseline_run=46313528582 artifact=15329949994"
            "logical_processors=$([Environment]::ProcessorCount) compiler=sealed app renderer=SwiftShader"
            "tower_vulkan_window.exe --adapter 0 --frames 12000"
            "$archiveHash  generated-draw-win64.zip"
            "$probeHash  win64_window_probe.exe"
            Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors | Out-String
            Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,CurrentHorizontalResolution,CurrentVerticalResolution | Out-String
        ) | Set-Content "$dir/host.txt"
        if ($archiveHash -ne '1066318e84bd22f7ed93372cd7e6b132bfee524fddb8555088fa92e8b2a87734' -or
            $probeHash -ne '4f012edfa0f3efd404ace6b7664aa9e58a01530986971406f8a483986c3fb509') { throw 'Unexpected game archive or window probe digest' }
        Expand-Archive -LiteralPath $archive -DestinationPath $package
        Copy-Item -LiteralPath $observer -Destination $package
        $observer = Join-Path $package win64_window_probe.exe
    }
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
    if ($vertexCase) {
        Enable-ApiDump $dir $true
        $environment['SDL_EVENT_LOGGING'] = '1'
        $scene = '--bound-vertex'
        $state = 'presented_swapped_colors'
        if ($perspectiveCase) {
            $environment.VK_APIDUMP_SHOW_SHADER = 'true'
            $scene += " $perspectiveOption"
            $state = 'presented_edited_value'
        }
        Invoke-Game $dir "$scene --undecorated --adapter 0 --frames 12000"
        $lines = Get-Content "$dir/app.stdout"
        foreach ($receipt in 'windows','VK_KHR_win32_surface','SwiftShader Device (Subzero)','CPU (software)','driver_id=10',
            'physical_device_index=0',
            "$state=0","$state=1") {
            if ($lines -cnotcontains $receipt) { throw "Missing game receipt $receipt" }
        }
        $observed = @(Select-String -LiteralPath "$dir/probe.stdout" -Pattern '^observed_drawable=(\d+x\d+)$' |
            ForEach-Object { $_.Matches[0].Groups[1].Value })
        $created = @([regex]::Matches(($lines -join "`n"), '(?m)^swapchain_width=(\d+)\nswapchain_height=(\d+)$') |
            ForEach-Object { "$($_.Groups[1].Value)x$($_.Groups[2].Value)" })
        if ($observed.Count -ne 3 -or $observed[0] -ne $observed[1] -or $observed[1] -eq $observed[2] -or
            $created -notcontains $observed[0] -or $created[-1] -ne $observed[2]) {
            throw "Desktop captures ($observed) did not match the created swapchains ($created)"
        }
        foreach ($call in 'vkCmdBindVertexBuffers','vkCmdDraw','vkAcquireNextImageKHR','vkQueueSubmit','vkQueuePresentKHR') {
            $pattern = if ($call.StartsWith('vkCmd')) { "^$call\(.* returns void:" } else { "^$call\(.* returns VkResult VK_SUCCESS" }
            if (!(Select-String -LiteralPath "$dir/vulkan.txt" -Pattern $pattern -Quiet)) { throw "Missing Vulkan trace receipt $call" }
        }
        Get-FileHash "$dir/*.bgrx" | Export-Csv "$dir/desktop.csv" -NoTypeInformation
        if ($perspectiveCase) { Confirm-PerspectivePipeline $dir $package }
        "$scene and resized Win32 desktop pixels passed on SwiftShader CPU" | Tee-Object "$dir/status.txt" -Append
        return
    }
    if ($VSyncOnly -and $MinimizeOnly) { throw 'Select a single focused case' }
    if ($MinimizeOnly) { Invoke-ShaderCase $dir -Minimize; return }
    if ($VSyncOnly) { Invoke-ShaderCase $dir; return }
    $reportRoot = $dir
    Invoke-Game $dir '--adapter 0 --frames 12000'
    Invoke-WindowProbe '--check-report' drawables 5
    'Native Win32 SwiftShader window transitions passed' | Tee-Object "$dir/status.txt" -Append

    $dir = (New-Item -ItemType Directory -Path "$dir/exclusive").FullName
    Invoke-WindowProbe '--plan' modes 15
    try {
        $line = @(Select-String -Path "$dir/modes.stdout" -Pattern '^request=(\d+ \d+ \d+ \d+)$')
        if ($line.Count -ne 1) { throw 'Expected one selected SDL timing' }
        $timing = $line[0].Matches[0].Groups[1].Value
        $negative = (New-Item -ItemType Directory -Path "$dir/unsupported").FullName
        Invoke-Game $negative '--adapter 0 --frames 3 --exclusive 1 1 60 1' -Negative
        Invoke-WindowProbe '--after' after-unsupported 5
        Invoke-Game $dir "--adapter 0 --frames 12000 --exclusive $timing" -Exclusive
        Invoke-WindowProbe '--after' after-close 5
        Invoke-WindowProbe '--check-exclusive' drawables 5

        $focus = (New-Item -ItemType Directory -Path "$dir/focus").FullName
        Copy-Item -LiteralPath "$dir/display-plan.bin" -Destination $focus
        $environment['SDL_EVENT_LOGGING'] = '1'
        $focusProbe = Start-WindowProbe '--focus' probe $focus
        try {
            $startup = [Diagnostics.Stopwatch]::StartNew()
            while (!(Test-Path -LiteralPath "$focus/focus.ready")) {
                if ($focusProbe.HasExited) { Wait-WindowProbe $focusProbe probe 0 $focus; throw 'Observer exited before helper was ready' }
                if ($startup.Elapsed.TotalSeconds -ge 15) { throw 'Timed out waiting for foreground helper before game launch' }
                Start-Sleep -Milliseconds 20
            }
            Invoke-Game $focus "--adapter 0 --frames 12000 --exclusive $timing" -FocusProbe $focusProbe
        } finally { Stop-WindowProbe $focusProbe; $focusProbe.Dispose() }
        # The authoritative snapshot and the fail-on-repair finalizer stay in $dir.
        Invoke-WindowProbe '--after' after-focus-close 5
        Invoke-WindowProbe '--check-focus' drawables 5 -Directory $focus
    } catch {
        $_ | Out-File "$dir/case-failure.txt"
        throw
    } finally {
        try { Invoke-WindowProbe '--cleanup' cleanup 8 }
        finally { Invoke-WindowProbe '--after' cleanup-verification 5 }
    }
    'Native Win32 SDL exclusive timing and restoration checks passed' | Tee-Object "$dir/status.txt" -Append
    $dir = $reportRoot
    Invoke-ShaderCase $dir
    Invoke-ShaderCase $dir -Minimize
} catch {
    $_ | Out-File "$dir/failure.txt"
    throw
}
