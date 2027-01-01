# Install in the current user's profile. The default selects the latest release.
& {
    param([string]$Version = 'latest')
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    if (-not [Environment]::Is64BitOperatingSystem -or $env:OS -ne 'Windows_NT') {
        throw 'Tower needs Windows x64. Other platforms can use https://tower-lang.org/playground/'
    }
    $repo = 'TrevorSundberg/tower'
    $releases = "https://github.com/$repo/releases"
    $root = Join-Path $env:LOCALAPPDATA 'Tower'
    # A short name, because Expand-Archive can't write paths of more than 259 characters.
    $tmp = Join-Path $root ('.install-' + [IO.Path]::GetRandomFileName())
    $null = New-Item -ItemType Directory -Path $tmp -Force
    try {
        $commit = ''
        $tagPattern = 'v(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)'
        if ($Version -cmatch '^[0-9a-f]{40}\z') {
            $commit = $Version
            $index = Invoke-RestMethod "$releases/latest/download/releases.txt"
            $rows = @($index -split '\r?\n' | Where-Object { $_ -cmatch "^$tagPattern $commit\z" })
            if ($rows.Count -ne 1) { throw "No unique release for commit $commit" }
            $Version = $rows[0].Split(' ')[0]
        }
        if ($Version -ceq 'latest') {
            $url = "$releases/latest/download"
        } elseif ($Version -cmatch "^$tagPattern\z") {
            $url = "$releases/download/$Version"
        } else { throw 'Expected latest, vX.Y.Z or a full released commit' }
        $info = (Invoke-RestMethod "$url/release.txt").Trim()
        if ($info -cnotmatch "^($tagPattern) ([0-9a-f]{40})\z") { throw 'Invalid release metadata' }
        $tag, $revision = $Matches[1], $Matches[2]
        if ($Version -cne 'latest' -and $Version -cne $tag) { throw 'Release tag mismatch' }
        if ($commit -and $commit -cne $revision) { throw "Commit $commit has no published release" }
        $url = "$releases/download/$tag"
        $name = 'tower-windows-x64.zip'
        $zip = Join-Path $tmp $name
        Invoke-WebRequest -UseBasicParsing "$url/SHA256SUMS" -OutFile (Join-Path $tmp 'sums')
        $hash = Select-String -LiteralPath (Join-Path $tmp 'sums') -Pattern '^([a-f0-9]{64})  tower-windows-x64\.zip$'
        if (@($hash).Count -ne 1) { throw "Missing checksum for $name" }
        Invoke-WebRequest -UseBasicParsing "$url/$name" -OutFile $zip
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash -ne $hash.Matches[0].Groups[1].Value) {
            throw "Checksum mismatch for $name"
        }
        Expand-Archive -LiteralPath $zip -DestinationPath $tmp
        $app = Join-Path $tmp 'tower'
        $expected = "Tower $tag ($revision)"
        if ((Get-Content -Raw -LiteralPath (Join-Path $app 'lib/version.txt')).Trim() -cne $expected) {
            throw 'Compiler revision mismatch'
        }
        $destination = Join-Path $root $tag
        if (Test-Path -LiteralPath $destination) {
            foreach ($file in Get-ChildItem -LiteralPath $app -File -Recurse) {
                $existing = Join-Path $destination $file.FullName.Substring($app.Length + 1)
                if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $existing).Hash) {
                    throw "Existing installation differs at $existing"
                }
            }
        } else { Move-Item -LiteralPath $app -Destination $destination }
        # Windows loads its settings for a game with the name TOWER.EXE at every start of tower.exe.
        # The same file starts twice as fast as tower.com, and terminals look for this name first.
        $program, $quick = (Join-Path $destination 'tower.exe'), (Join-Path $destination 'tower.com')
        if ((Test-Path -LiteralPath $program) -and -not (Test-Path -LiteralPath $quick)) {
            $null = New-Item -ItemType HardLink -Path $quick -Target $program
        }
        $launcher = Join-Path $destination 'tower.cmd'
        & $launcher --version
        if ($LASTEXITCODE -ne 0) { throw 'Tower failed to start' }
        $pattern = '^' + [regex]::Escape($root) + '\\' + $tagPattern + '\z'
        # GetEnvironmentVariable would replace each %NAME% in the user's PATH by its value of today.
        $settings = 'HKCU:\Environment'
        $userPath = (Get-Item -LiteralPath $settings).GetValue('Path', '', 'DoNotExpandEnvironmentNames')
        $keep = @($userPath -split ';' | Where-Object { $_ -and $_ -notmatch $pattern })
        $path = @($destination) + $keep -join ';'
        if ($path -cne $userPath) {
            Set-ItemProperty -LiteralPath $settings -Name Path -Value $path -Type ExpandString
            # Removing a variable that nobody has tells open programs to read the settings again.
            [Environment]::SetEnvironmentVariable('TOWER_NOTHING', [NullString]::Value, 'User')
        }
        $env:Path = (@($destination) + @($env:Path -split ';' | Where-Object { $_ -notmatch $pattern }) -join ';')
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force
    }
} @args
