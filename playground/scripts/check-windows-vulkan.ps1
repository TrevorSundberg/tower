# Run from build/check/programs, alongside the executables and shaders/.
# Chromium Headless Shell 1255 supplies the Windows loader and its SwiftShader
# driver. The loader in the executable directory works without a Vulkan SDK.
[CmdletBinding()]
param([Parameter(Mandatory, Position=0, ValueFromRemainingArguments)][string[]] $Programs)
$ErrorActionPreference = 'Stop'

$pass = @{
    gpu_device_conformance = 'PASS GPU device'
    gpu_screen_conformance = 'PASS GPU screen'
    gpu_draw_conformance = 'PASS GPU drawing'
    sprite_conformance = 'PASS sprites'
}
$software = $env:TOWER_VULKAN -eq 'software'
$requireGpu = $env:TOWER_REQUIRE_GPU -eq '1'
if ($env:TOWER_VULKAN -and $env:TOWER_VULKAN -notin 'auto', 'software') {
    throw 'Expected TOWER_VULKAN=auto or software'
}
if ($software -and $requireGpu) { throw 'TOWER_REQUIRE_GPU=1 conflicts with TOWER_VULKAN=software' }

$cache = $env:PLAYWRIGHT_BROWSERS_PATH
if (!$cache) { $cache = Join-Path $env:LOCALAPPDATA 'ms-playwright' }
if ($cache -eq '0') { $cache = Join-Path $PSScriptRoot '..\node_modules\playwright-core\.local-browsers' }
$kit = [IO.Path]::GetFullPath((Join-Path $cache 'chromium_headless_shell-1255\chrome-headless-shell-win64'))
$hashes = @{
    'vulkan-1.dll' = 'CB5DC4E7B40074194D414EFEAECDBB5C78906B8F1EAC6A66896436B5EE4A13BF'
    'vk_swiftshader.dll' = 'C65D9D900C0C4507ECDAE4CDFA2F3C52A8A7530B8EBB0A79F40925AC9F3AD3B2'
    'vk_swiftshader_icd.json' = '32D83FF113FEF532A9F97E0D2831F8656628AB1C99E9060F0332B1532839AFD9'
}
foreach ($file in $hashes.Keys) {
    $path = Join-Path $kit $file
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $hashes[$file]) {
        throw "Unexpected Playwright Vulkan file $path"
    }
}
if (!(Test-Path -LiteralPath .\vulkan-1.dll)) {
    Copy-Item -LiteralPath (Join-Path $kit 'vulkan-1.dll') -Destination .\vulkan-1.dll
}
if ((Get-FileHash -LiteralPath .\vulkan-1.dll -Algorithm SHA256).Hash -ne $hashes['vulkan-1.dll']) {
    throw 'Unexpected Vulkan loader in the test directory'
}

# Add a driver to the default search. Tower chooses the best compatible device.
# Never retry failed checks, or override an explicit driver list in auto mode.
$manifest = Join-Path $kit 'vk_swiftshader_icd.json'
if ($software) {
    $env:VK_ADD_DRIVER_FILES = $null
    $env:VK_DRIVER_FILES = $manifest
    $env:VK_ICD_FILENAMES = $manifest
} elseif (!$requireGpu -and !$env:VK_DRIVER_FILES -and !$env:VK_ICD_FILENAMES -and !$env:VK_ADD_DRIVER_FILES) {
    $env:VK_ADD_DRIVER_FILES = $manifest
}

foreach ($program in $Programs) {
    if (!$pass.ContainsKey($program)) { throw "Unknown Vulkan test $program" }
    $lines = @(& ".\$program.exe")
    $status = $LASTEXITCODE
    $lines | Write-Output
    if ($status -ne 0 -or $lines -match '^SKIPPED' -or $lines -cnotcontains $pass[$program]) {
        throw "$program did not pass (status $status)"
    }
    $kinds = @($lines -cmatch '^(integrated GPU|discrete GPU|virtual GPU|CPU \(software\)|other adapter)$')
    if ($kinds.Count -ne 1) { throw "$program did not report one Vulkan adapter kind" }
    if ($requireGpu -and $kinds[0] -notin 'integrated GPU', 'discrete GPU') {
        throw "$program requires a hardware GPU, got $($kinds[0])"
    }
    if ($software -and $kinds[0] -ne 'CPU (software)') {
        throw "$program requires SwiftShader, got $($kinds[0])"
    }
}
