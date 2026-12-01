# Ninja reuses the PE only while all three objects, the selected target runtime
# and the actual SDK/CRT libraries are current. Keep each link's input record.
function NinjaPath([string]$path) {
    $path.Replace('$','$$').Replace(':','$:').Replace(' ','$ ')
}
function Link-Samples([string[]]$Names, [string[]]$Provider, [string]$RuntimeObject, [string]$Linker, [string[]]$ExtraLibraries = @()) {
    $libraries = @('d3d12.lib','dxgi.lib','version.lib','kernel32.lib','ucrt.lib','libvcruntime.lib','libcmt.lib') + $ExtraLibraries
    $libs = foreach ($lib in $libraries) {
        $path = $env:LIB.Split(';') | Where-Object { $_ } | ForEach-Object { Join-Path $_ $lib } |
            Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
        if (!$path) { throw "Missing $lib in LIB" }
        NinjaPath $path
    }
    $runtime = NinjaPath (Resolve-Path "$PSScriptRoot/../../../bootstrap/linux-x64/share/tower/runtime-windows-x64.ll").Path
    $manifest = @('rule link', ('  command = "' + $Linker + '" /nologo /machine:x64 /nodefaultlib /subsystem:console /entry:mainCRTStartup /out:$out /map:$out.map $in'))
    foreach ($name in $names) {
        $deps = "build $name.exe: link $name.obj $Provider $RuntimeObject $libs | $runtime"
        [IO.File]::WriteAllText("$PWD/$name.exe.d", $deps + [Environment]::NewLine)
        $manifest += "include $name.exe.d"
    }
    [IO.File]::WriteAllLines("$PWD/samples.ninja", [string[]]$manifest)
    & ninja -f samples.ninja
    if ($LASTEXITCODE) { throw 'D3D12 sample link failed' }
}

function Check-SampleLinkInputs([string]$Name, [string[]]$Provider, [string]$RuntimeObject, [string[]]$ExtraLibraries = @()) {
    function LinkInputs {
        $query = & ninja -f samples.ninja -t query "$Name.exe"
        if ($LASTEXITCODE) { throw "Unable to read the link inputs for $Name" }
        foreach ($line in $query) {
            if ($line -match '^    (?:\| )?(.+)$') { Get-Item -LiteralPath $Matches[1] }
        }
    }
    function BuildSample {
        & ninja -f samples.ninja "$Name.exe" | Out-Host
        if ($LASTEXITCODE) { throw "Relink failed for $Name" }
        (Get-Item "$Name.exe").LastWriteTimeUtc
    }
    $sdk = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))
    $oldLib = $env:LIB
    try {
        $libs = @(LinkInputs | Where-Object Extension -eq '.lib')
        foreach ($lib in $libs) { Copy-Item -LiteralPath $lib.FullName -Destination $sdk.FullName }
        $env:LIB = "$($sdk.FullName);$oldLib"
        Link-Samples @($Name) $Provider $RuntimeObject 'link.exe' $ExtraLibraries
        $inputs = @(LinkInputs)
        $expected = @("$Name.obj",(Split-Path -Leaf $RuntimeObject),'runtime-windows-x64.ll',
                    'd3d12.lib','dxgi.lib','version.lib','kernel32.lib','ucrt.lib','libvcruntime.lib','libcmt.lib') +
                    @($Provider | ForEach-Object { Split-Path -Leaf $_ }) + $ExtraLibraries
        if (Compare-Object $expected $inputs.Name) { throw "Unexpected link inputs for $Name" }
        foreach ($file in $inputs) {
            if ($file.Extension -eq '.lib' -and $file.Directory.FullName -ne $sdk.FullName) { throw "Unisolated SDK input: $file" }
            $saved = $file.LastWriteTimeUtc
            $before = (Get-Item "$Name.exe").LastWriteTimeUtc
            try {
                Start-Sleep -Milliseconds 40
                $file.LastWriteTimeUtc = [DateTime]::UtcNow
                $built = BuildSample
                if ($built -le $before -or (BuildSample) -ne $built) { throw "Expected one relink for $file" }
                Write-Output "One relink followed by a clean build for $($file.Name)"
            } finally { $file.LastWriteTimeUtc = $saved }
        }
    } finally {
        $env:LIB = $oldLib
        Link-Samples @($Name) $Provider $RuntimeObject 'link.exe' $ExtraLibraries
        Remove-Item -LiteralPath $sdk.FullName -Recurse -Force
    }
}
