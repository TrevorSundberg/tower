param(
    [Parameter(Mandatory)][string]$Artifacts,
    [string]$TowerArtifacts
)
$ErrorActionPreference = 'Stop'
function Require([bool]$Condition, [string]$Message) {
    if (!$Condition) { throw $Message }
}

function Confirm-BurstCell($Raw, $Opt, $Asm, $Passes, $Triple, $Body, $Isa) {
    $tripleLine = '(?m)^target triple = "' + [regex]::Escape($Triple) + '"\r?$'
    foreach ($ir in $Raw, $Opt) {
        Require ($ir -cmatch $tripleLine -and $ir -cmatch '(?m)^define .+\{' -and
            $ir -cmatch $Body) "Invalid kernel or IR target $Triple."
    }
    Require ($Raw -cne $Opt -and ([regex]::Matches($Raw, ' = alloca ').Count -gt
        [regex]::Matches($Opt, ' = alloca ').Count)) "Invalid IR stage order for $Triple."
    Require ($Asm -cmatch $Isa -and $Asm -cmatch '(?m)^[^\s;].+:\r?$' -and
        $Asm -cnotmatch 'target triple =|(?i:failed to compile|unable to compile|error BC\d+)') "Invalid assembly for $Triple."
    Require ($Passes -cmatch '(?m)^Remark Type: ' -and
        $Passes -cmatch '(?m)^Message: .*vectoriz') "Missing pass diagnostics for $Triple."
}

$cpus = 'X86_SSE2', 'X64_SSE2', 'ARMV7A_NEON32', 'ARMV8A_AARCH64'
$burstTriples = 'i386-pc-windows-msvc-coff', 'x86_64-pc-windows-msvc-coff', 'armv7-pc-linux-elf', 'aarch64-pc-windows-msvc-coff'
$towerTriples = 'i686-pc-windows-msvc', 'x86_64-pc-windows-msvc', 'armv7-unknown-linux-gnueabihf', 'aarch64-pc-windows-msvc'
$isa = '(?m)^\s+(?:mov|add)\s+e[a-z]{2}\b', '(?m)^\s+(?:mov|add)\s+r(?:[abcd]x|[0-9]+)\b', '(?m)^\s+\.syntax\s+unified', '(?m)^\s+(?:ldr|str|add)\s+[xw][0-9]+\b'
$body = @{
    ecs = '(?m)^define .*@"Advance, .*\.Execute\('
    codec = '(?m)\bcall\b[^\n]*CheckBatch[^\n]*\.RunBatch\([\s\S]*mul i32 [^\n]*, 16777619'
    spring = '(?m)\bshl\b[^\n]*i64 [^\n]*, 26[\s\S]*\b(?:sdiv|ashr|lshr)\b[^\n]*i64'
}
foreach ($fixture in 'ecs', 'codec', 'spring') {
    $burst = "$Artifacts/burst-$fixture"
    $control = [IO.File]::ReadAllText((Join-Path $burst 'control.txt'))
    Require ([string]::IsNullOrWhiteSpace($control) -or $control -match 'Unable to compile|Failed to compile') 'Unexpected compiler response to the invalid target.'
    for ($i = 0; $i -lt $cpus.Count; $i++) {
        $cpu = $cpus[$i]
        $raw, $opt, $asm, $passes = foreach ($mode in 'raw', 'opt', 'asm', 'passes') {
            $options = Get-Content "$burst/$cpu.$mode.options" -Raw
            Require ($options -match "--target=$cpu\b" -and $options -match '--global-safety-checks-setting=ForceOn' -and
                $options -notmatch '--disable-opt\b|--disable-safety-checks\b') "Invalid flags for $fixture $cpu $mode."
            [IO.File]::ReadAllText((Join-Path $burst "$cpu.$mode.txt"))
        }
        Confirm-BurstCell $raw $opt $asm $passes $burstTriples[$i] $body[$fixture] $isa[$i]
        if ($i -eq 0) {
            foreach ($probe in $control, "target triple = `"$($burstTriples[$i])`"`ndefine void @stub() { ret void }",
                $raw.Replace($burstTriples[$i], $burstTriples[1])) {
                $rejected = $false
                try {
                    Confirm-BurstCell $probe $opt $asm $passes $burstTriples[$i] $body[$fixture] $isa[$i]
                } catch { $rejected = $true }
                Require $rejected 'Validator accepted invalid compiler or stub output.'
            }
            $rejected = $false
            try {
                Confirm-BurstCell $opt $raw $asm $passes $burstTriples[$i] $body[$fixture] $isa[$i]
            } catch { $rejected = $true }
            Require $rejected 'Validator accepted reversed IR stages.'
        }
        "$fixture Burst $cpu $($burstTriples[$i]) verified"
        if (!$TowerArtifacts) { continue }
        $triple = $towerTriples[$i]
        $tower = "$TowerArtifacts/$fixture-$triple"
        if ($fixture -eq 'ecs' -and $i -eq 2) {
            $failure = Get-Content "$tower/compiler.stderr" -Raw
            Require (!(Test-Path "$tower/kernel.o") -and $failure -match 'memory_libc\.tower:6:1: Unknown foreign ABI profile') 'Expected exact ECS ARMv7 rejection.'
            "$fixture Tower $triple unavailable: Unknown foreign ABI profile"
            continue
        }
        $entry = @{ ecs = 'tower\.fn\.advance'; codec = 'tower\.fn\.check_batch'; spring = 'intgine_fixture_v1_tick' }[$fixture]
        $rawTower = Get-Content "$tower/raw.ll" -Raw
        $optTower = Get-Content "$tower/opt.ll" -Raw
        Require ($rawTower -match "(?m)^define .*@$entry\(" -and $rawTower -cne $optTower) "Missing Tower entry or optimized stage for $fixture $triple."
        $optimizedBody = @{ ecs = '%tower\.fn\.advance\.exit'; codec = 'mul i32 [^\r\n]*, 16777619'; spring = '4294967296' }[$fixture]
        Require ($optTower -cmatch $optimizedBody) "Missing optimized Tower body for $fixture $triple."
        foreach ($ir in $rawTower, $optTower) {
            Require ($ir -match ('(?m)^target triple = "' + [regex]::Escape($triple) + '"\r?$')) "Wrong Tower IR target $triple."
        }
        $machine = 'IMAGE_FILE_MACHINE_I386', 'IMAGE_FILE_MACHINE_AMD64', 'EM_ARM', 'IMAGE_FILE_MACHINE_ARM64'
        Require ((Get-Content "$tower/header.txt" -Raw) -match "\b$($machine[$i])\b") "Wrong Tower object architecture $triple."
        Require ((Get-Content "$tower/asm.txt" -Raw) -match '(?m)^\s*[0-9a-f]+:\s+[0-9a-f]') "Missing Tower assembly for $triple."
        Require (Test-Path "$tower/passes.txt" -PathType Leaf) "Missing Tower diagnostic capture for $triple."
        "$fixture Tower $triple verified"
    }
}

if ($TowerArtifacts) {
    $native = "$TowerArtifacts/codec-x86_64-pc-linux-gnu"
    foreach ($stage in 'raw', 'opt') {
        Require ((Get-Content "$native/$stage.ll" -Raw) -match '(?m)^target triple = "x86_64-pc-linux-gnu"\r?$') 'Wrong Linux codec IR target.'
    }
    Require ((Get-Content "$native/header.txt" -Raw) -match '\bEM_X86_64\b') 'Wrong Linux codec object architecture.'
    Require ((Get-Content "$native/opt.ll" -Raw) -cmatch 'mul i32 [^\r\n]*, 16777619') 'Missing Linux codec recurrence.'
    Require ((Get-Content "$native/asm.txt" -Raw) -match 'imul.*0x1000193') 'Missing Linux codec machine lowering.'
    Require (Test-Path "$native/passes.txt" -PathType Leaf) 'Missing Linux codec diagnostic capture.'
    'codec Tower x86_64-pc-linux-gnu verified'
}
