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
