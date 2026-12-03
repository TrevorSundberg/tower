param(
    [string] $Scratch = (Join-Path ([IO.Path]::GetTempPath()) ("Tower native receiver " + [guid]::NewGuid().ToString("N").Substring(0, 8)))
)

$ErrorActionPreference = 'Stop'
$repo = (git rev-parse --show-toplevel).Trim()
$fixtureRef = '2ced3c61d02d58293a91c7d899fcd09ddee1b7ea'
$fixtures = @(
    @{ Folder = 'allocation'; Name = 'allocate.tower'; Entry = 'allocate_effect_slot'; Hash = '0bcbe5bb7395a6e8fea2ca05b382e4ddc67d829eadbf943fb8353c73ed3e52a9' }
    @{ Folder = 'storage_pair'; Name = 'record.tower'; Entry = 'finalize_particle_commands'; Hash = '22875006fed221ef5bb16f35a7e3768a0b4103c87e4d029c87ccb76fd1797d04' }
)
$archives = @('tower-vulkan-fire-eb7ef074-win64', 'tower-vulkan-fire-win64', 'tower-vulkan-compiler-win64')

function Get-Digest($Path) {
    (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash.ToLowerInvariant()
}

function Invoke-Probe($Program, $Arguments) {
    $argLine = ($Arguments | ForEach-Object { '"' + $_ + '"' }) -join ' '
    Write-Output ('"' + $Program + '" ' + $argLine)
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo.FileName = [IO.Path]::GetFullPath((Join-Path $Scratch $Program))
    $process.StartInfo.Arguments = $argLine
    $process.StartInfo.WorkingDirectory = $Scratch
    $process.StartInfo.UseShellExecute = $false
    $process.StartInfo.RedirectStandardOutput = $true
    $process.StartInfo.RedirectStandardError = $true
    try {
        [void] $process.Start()
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        $process.WaitForExit()
        Write-Output "exit=$($process.ExitCode)"
        if ($stderr.Result.Trim()) { Write-Output $stderr.Result.Trim().Replace($Scratch.Replace('\', '/'), '<scratch>') }
        if ($stdout.Result.Trim()) { Write-Output $stdout.Result.Trim() }
        $script:probeExit = $process.ExitCode
    } finally {
        $process.Dispose()
    }
}

$Scratch = [IO.Path]::GetFullPath($Scratch)
New-Item -ItemType Directory $Scratch | Out-Null
Push-Location $Scratch
try {
    Write-Output "Tower HEAD: $(git -C $repo rev-parse HEAD)"
    Write-Output "Host: $([Environment]::OSVersion.VersionString), $env:PROCESSOR_ARCHITECTURE; PowerShell $($PSVersionTable.PSVersion)"
    Write-Output 'Working directory is a fresh path with spaces. Commands below are relative to it.'
    $fixturePaths = $fixtures | ForEach-Object { "scaffolding/examples/shader_compute/$($_.Folder)/$($_.Name)" }
    git -C $repo archive --format=tar --output="$Scratch/fixtures.tar" $fixtureRef -- $fixturePaths
    if ($LASTEXITCODE) { throw 'Could not export the pinned fixtures' }
    tar -xf fixtures.tar
    if ($LASTEXITCODE) { throw 'Could not extract the pinned fixtures' }
    foreach ($fixturePath in $fixturePaths) {
        $fixture = $fixtures | Where-Object Name -eq (Split-Path -Leaf $fixturePath)
        $digest = Get-Digest $fixturePath
        if ($digest -ne $fixture.Hash) { throw "Fixture checksum mismatch: $fixturePath" }
        Write-Output "$fixtureRef $digest $fixturePath"
    }

    foreach ($archive in $archives) {
        $tracked = "distributions/$archive.zip"
        git -C $repo archive --format=tar --output="$Scratch/archive.tar" $fixtureRef -- $tracked
        if ($LASTEXITCODE) { throw "Could not export $tracked" }
        tar -xf archive.tar
        if ($LASTEXITCODE) { throw "Could not extract $tracked" }
        $digest = Get-Digest $tracked
        if ($archive -eq $archives[0] -and $digest -ne '49e21f3fca9136ee9d82cadf9e7cf95cc20c13ba82d1e7bdf970a4ce18ccf34d') {
            throw 'Raster-qualified ZIP checksum mismatch'
        }
        Write-Output ""
        Write-Output "$digest $tracked"
        Expand-Archive -LiteralPath $tracked -DestinationPath $archive
        $manifest = Get-Content "$archive/SHA256SUMS"
        foreach ($line in $manifest) {
            if ($line -notmatch '^([0-9a-f]{64}) [ *](.+)$') { throw "Invalid member manifest line: $line" }
            if ((Get-Digest "$archive/$($Matches[2])") -ne $Matches[1]) { throw "Member checksum mismatch: $line" }
        }
        Write-Output "SOURCE: $(Get-Content "$archive/SOURCE")"
        Write-Output "Verified members: $($manifest.Count); manifest SHA256: $(Get-Digest "$archive/SHA256SUMS")"
        $manifest | Where-Object { $_ -match 'towerc[.]exe|spirv-(as|val)[.]exe|share/tower/(tower|bedrock|foundation)[.]tower' } | Write-Output

        foreach ($fixture in $fixtures) {
            $inputFile = "scaffolding/examples/shader_compute/$($fixture.Folder)/$($fixture.Name)"
            foreach ($mode in @('plain', 'indexed', 'emit-indexed')) {
                $outputFile = "$archive-$($fixture.Folder)-$mode.spv"
                $compilerArgs = @($inputFile, '--target', 'vulkan1.1', '--shader-stage', 'compute', '--entry', $fixture.Entry)
                if ($mode -ne 'plain') { $compilerArgs += @('--indexed-storage', '0:1') }
                if ($mode -eq 'emit-indexed') { $compilerArgs += @('--emit', 'shader') }
                Invoke-Probe "$archive/towerc.exe" ($compilerArgs + @('-o', $outputFile))
                $compilerExit = $probeExit
                if (Test-Path -LiteralPath $outputFile) {
                    Write-Output "output SHA256: $(Get-Digest $outputFile)"
                    Invoke-Probe "$archive/spirv-val.exe" @('--target-env', 'vulkan1.1', $outputFile)
                    throw "Unexpected output from the rejection control: $outputFile"
                } else {
                    Write-Output 'output absent'
                    if ($compilerExit -ne 1) { throw "Unexpected compute exit: $compilerExit" }
                }
            }
        }
    }

    $archive = $archives[0]
    Write-Output ''
    Write-Output 'Raster startup control'
    Invoke-Probe "$archive/towerc.exe" @("$archive/fixtures/fire_vertex.tower", '--target', 'vulkan1.1', '--shader-stage', 'vertex', '--entry', 'fire_vertex', '-o', 'raster.spv')
    if ($probeExit -ne 0) { throw 'Raster control failed to compile' }
    $digest = Get-Digest 'raster.spv'
    Write-Output "output SHA256: $digest"
    if ($digest -ne '3b2226646a29a0ca74a598d969d305fa676844d036ca675a34f06470399492cc') { throw 'Raster checksum mismatch' }
    Invoke-Probe "$archive/spirv-val.exe" @('--target-env', 'vulkan1.1', 'raster.spv')
    if ($probeExit -ne 0) { throw 'Raster validation failed' }
} finally {
    Pop-Location
}
