param(
    [string] $Scratch = (Join-Path ([IO.Path]::GetTempPath()) ("Tower rx " + [guid]::NewGuid().ToString("N").Substring(0, 8)))
)

$ErrorActionPreference = 'Stop'
$repo = (git rev-parse --show-toplevel).Trim()
$ref = '4770b4feae13b0b09ca43ef337aea82cb79685fa'
$source = '7b384742078cbfb047dde9858ddbae0a21b94a9b'
$archive = 'distributions/tower-vulkan-compute-7b384742-win64.zip'
$flags = '--target','vulkan1.1','--shader-stage','compute','--workgroup-size','1x1x1','--indexed-storage','0:1','--jobs','1'
$cases = @(
    @{ Name = 'allocate'; Entry = 'allocate_effect_slot'; Old = '* 30.0'; New = '* 29.0'; Stock = '1b6ead2de003c3d511fc41dd9808a2cafd8e534062dcfacb1d2476427d5bed33'; Edited = '9e8e7fd141a90e6acda03dcb84076ffaa2b571a4d52a65fa054ab28864f0d5f3' }
    @{ Name = 'record'; Entry = 'finalize_particle_commands'; Old = '.x = 1024;'; New = '.x = 1025;'; Stock = '17660dec5a802bd9790c9dd4696383a5fa5659a35cda099a2be1d343c109e6bd'; Edited = 'edcdceda0f3a78105a3897c36c1dc69c2b8f24d6d2d2fe16399f759f90fe957a' }
)

function Get-Digest($Path) {
    (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash.ToLowerInvariant()
}

function Invoke-Probe($Program, $Arguments) {
    $argLine = ($Arguments | ForEach-Object { '"' + $_ + '"' }) -join ' '
    Write-Output ('"' + $Program + '" ' + $argLine)
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo.FileName = [IO.Path]::GetFullPath((Join-Path $Scratch $Program))
    $process.StartInfo.Arguments = $argLine
    $process.StartInfo.WorkingDirectory = (Get-Location).Path
    $process.StartInfo.UseShellExecute = $false
    $process.StartInfo.RedirectStandardOutput = $true
    $process.StartInfo.RedirectStandardError = $true
    try {
        [void] $process.Start()
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        $process.WaitForExit()
        $script:probeExit = $process.ExitCode
        $script:diagnostic = $stderr.Result + $stdout.Result
        Write-Output "exit=$probeExit"
        if ($stderr.Result.Trim()) { Write-Output ([regex]::Replace($stderr.Result.Trim(), '[\x00-\x08\x0B\x0C\x0E-\x1F]', { param($m) '\x{0:X2}' -f [int][char]$m.Value })) }
        if ($stdout.Result.Trim()) { Write-Output $stdout.Result.Trim() }
    } finally {
        $process.Dispose()
    }
}

function Compile($Kit, $Case) {
    $name = $Case.Name
    Invoke-Probe "$Kit/towerc.exe" (@("$name.tower") + $flags + @('--entry', $Case.Entry, '--depfile', "$name.d", '-o', "$name.spv"))
}

function Build-Compute($Kit, $Case, $Expected) {
    $name = $Case.Name
    Compile $Kit $Case
    if ($probeExit -ne 0) { throw "towerc failed for $name" }
    Invoke-Probe "$Kit/spirv-val.exe" @('--target-env', 'vulkan1.1', "$name.spv")
    if ($probeExit -ne 0) { throw "Validation failed for $name" }
    $actual = Get-Digest "$name.spv"
    Write-Output "$name.spv SHA256 $actual"
    if ($actual -ne $Expected) { throw "Module digest mismatch for $name; expected $Expected" }
    $deps = Get-Content -Raw "$name.d"
    Write-Output "$name.d SHA256 $(Get-Digest "$name.d")"
    Write-Output $deps.TrimEnd()
    foreach ($dependency in @("$name.tower", 'compute_parameters.tower', 'spirv-as.exe', 'spirv-val.exe')) {
        if (!$deps.Contains($dependency)) { throw "Missing dependency $dependency for $name" }
    }
}

$Scratch = [IO.Path]::GetFullPath($Scratch)
New-Item -ItemType Directory $Scratch | Out-Null
$os = Get-CimInstance Win32_OperatingSystem
$system = Get-CimInstance Win32_ComputerSystem
$cpu = Get-CimInstance Win32_Processor
Write-Output "Tower HEAD $(git rev-parse HEAD)"
Write-Output "Host $($os.Caption) $($os.Version) $($os.OSArchitecture), $($system.Manufacturer) $($system.Model), $($cpu.Name), process $env:PROCESSOR_ARCHITECTURE, PowerShell $($PSVersionTable.PSVersion)"
Write-Output "Scratch $Scratch"
Push-Location $Scratch
try {
    Write-Output ('git archive --format=tar --output=kit.tar ' + $ref + ' -- ' + $archive)
    git -C $repo archive --format=tar --output="$Scratch/kit.tar" $ref -- $archive
    if ($LASTEXITCODE) { throw "git archive failed: $LASTEXITCODE" }
    Write-Output 'tar -xf kit.tar'
    tar -xf kit.tar
    if ($LASTEXITCODE) { throw "tar failed: $LASTEXITCODE" }
    $digest = Get-Digest $archive
    Write-Output "$digest $archive"
    if ($digest -ne '013656956d5b67cb6df1db6cdaa8d358513334728bad993a10ff2741ae228a31') { throw 'Archive checksum mismatch' }
    Expand-Archive -LiteralPath $archive -DestinationPath 'Installed Kit'
    $manifest = Get-Content 'Installed Kit/SHA256SUMS'
    $members = foreach ($line in $manifest) {
        if ($line -notmatch '^([0-9a-f]{64}) [ *](.+)$') { throw "Invalid manifest line: $line" }
        if ((Get-Digest "Installed Kit/$($Matches[2])") -ne $Matches[1]) { throw "Member checksum mismatch: $line" }
        ($Matches[2] -replace '^\./', '')
        Write-Information $line -InformationAction Continue
    }
    $files = Get-ChildItem -LiteralPath 'Installed Kit' -Recurse -File | ForEach-Object { $_.FullName.Substring((Join-Path $Scratch 'Installed Kit').Length + 1).Replace('\', '/') }
    if (Compare-Object ($members + 'SHA256SUMS' | Sort-Object) ($files | Sort-Object)) { throw 'Archive member set differs from manifest' }
    Write-Output "Verified $($members.Count) members; manifest SHA256 $(Get-Digest 'Installed Kit/SHA256SUMS')"
    $actualSource = (Get-Content -Raw 'Installed Kit/SOURCE').Trim()
    Write-Output "SOURCE $actualSource"
    if ($actualSource -ne $source) { throw 'Producer source mismatch' }

    Invoke-Probe 'Installed Kit/towerc.exe' @('--version')
    foreach ($tool in 'spirv-as.exe', 'spirv-val.exe') {
        Invoke-Probe "Installed Kit/$tool" @('--version')
        if ($probeExit -ne 0) { throw "Version query failed for $tool" }
    }
    New-Item -ItemType Directory 'External Project', 'Failure Project' | Out-Null
    Copy-Item -LiteralPath 'Installed Kit' -Destination 'Failure Kit' -Recurse
    Push-Location 'External Project'
    try {
        foreach ($phase in 'Stock', 'Edited', 'Restored') {
            Write-Output "External Project: $phase"
            foreach ($case in $cases) {
                $file = "$($case.Name).tower"
                if ($phase -eq 'Edited') {
                    $path = (Resolve-Path $file).Path
                    $before = [IO.File]::ReadAllText($path)
                    if (!$before.Contains($case.Old)) { throw "Missing edit marker in $file" }
                    Write-Output "Replace '$($case.Old)' with '$($case.New)' in $file"
                    [IO.File]::WriteAllText($path, $before.Replace($case.Old, $case.New), [Text.Encoding]::ASCII)
                } else {
                    Copy-Item -LiteralPath "../Installed Kit/fixtures/$file" -Destination $file -Force
                }
                Write-Output "$file SHA256 $(Get-Digest $file)"
                $expected = $case.Stock
                if ($phase -eq 'Edited') { $expected = $case.Edited }
                Build-Compute 'Installed Kit' $case $expected
            }
        }
    } finally {
        Pop-Location
    }

    Push-Location 'Failure Project'
    try {
        foreach ($case in $cases) {
            Copy-Item -LiteralPath "../Failure Kit/fixtures/$($case.Name).tower" -Destination .
            Build-Compute 'Failure Kit' $case $case.Stock
        }
        foreach ($failure in 'Invalid source', 'Failing validator') {
            Write-Output "Failure Project: $failure"
            if ($failure -eq 'Failing validator') {
                Copy-Item -LiteralPath '../Failure Kit/spirv-as.exe' -Destination '../Failure Kit/spirv-val.exe' -Force
                Write-Output "Replacement spirv-val.exe SHA256 $(Get-Digest '../Failure Kit/spirv-val.exe')"
            }
            foreach ($case in $cases) {
                $name = $case.Name
                $module = Get-Digest "$name.spv"
                $depfile = Get-Digest "$name.d"
                $path = (Resolve-Path "$name.tower").Path
                if ($failure -eq 'Invalid source') {
                    [IO.File]::AppendAllText($path, "`nvar native_receiver_invalid = native_receiver_undefined;`n", [Text.Encoding]::ASCII)
                    Write-Output 'Append var native_receiver_invalid = native_receiver_undefined;'
                } else {
                    $before = [IO.File]::ReadAllText($path)
                    [IO.File]::WriteAllText($path, $before.Replace($case.Old, $case.New), [Text.Encoding]::ASCII)
                    Write-Output "Replace '$($case.Old)' with '$($case.New)' in $name.tower"
                }
                Write-Output "$name.tower SHA256 $(Get-Digest "$name.tower")"
                Compile 'Failure Kit' $case
                if ($probeExit -eq 0 -or ($failure -eq 'Invalid source' -and $probeExit -ne 1)) { throw "Unexpected exit $probeExit from $failure for $name" }
                if ($failure -eq 'Invalid source' -and $diagnostic -notmatch 'native_receiver_undefined') { throw 'Expected invalid source diagnostic' }
                if ($failure -eq 'Failing validator' -and $diagnostic -notmatch 'spirv-val') { throw 'Expected validator diagnostic' }
                if ((Get-Digest "$name.spv") -ne $module -or (Get-Digest "$name.d") -ne $depfile) {
                    throw "Previous module or depfile changed for $name"
                }
                Write-Output "Preserved $name.spv $module and $name.d $depfile"
                Copy-Item -LiteralPath "../Failure Kit/fixtures/$name.tower" -Destination "$name.tower" -Force
            }
        }
    } finally {
        Pop-Location
    }
    Write-Output 'PASS native Windows receiver'
} finally {
    Pop-Location
}
