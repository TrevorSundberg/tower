#requires -Version 7.4
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Package, [Parameter(Mandatory)][string]$Report)

$ErrorActionPreference = 'Stop'
$uri = 'https://sdk.lunarg.com/sdk/download/1.4.363.1/windows/vulkansdk-windows-X64-1.4.363.1.exe'
# The installer contains a standalone x64 Bin.7z. This range was compared
# to the full SDK with SHA-256 c02932bd9a968b22d404536108adaacac908c081cd6b0113f5bfefc523dd0a6a.
$range = '34765651-204402530'
$archive = Join-Path $Package api_dump.7z
$layer = (New-Item -ItemType Directory -Path "$Package/api_dump").FullName
"$uri bytes=$range" | Set-Content "$Report/api_dump.txt"
try {
    & curl.exe --fail --silent --show-error --location --max-time 120 --range $range --output $archive $uri
    if ($LASTEXITCODE -ne 0) { throw "SDK range download failed, curl exit $LASTEXITCODE" }
    $hash = (Get-FileHash -LiteralPath $archive).Hash
    "$hash  api_dump.7z" | Add-Content "$Report/api_dump.txt"
    if ($hash -ne 'be84bcae0417f0379a80d356c50e6154822754084ce9b03e49d4aa8f4e4c3226') { throw 'Unexpected LunarG SDK archive range' }
    & 7z.exe e -y "-o$layer" $archive 'Bin/VkLayer_api_dump.dll' 'Bin/VkLayer_api_dump.json' >> "$Report/api_dump.txt"
    if ($LASTEXITCODE -ne 0) { throw "SDK layer extraction failed, 7z exit $LASTEXITCODE" }
    $expected = @{
        'VkLayer_api_dump.dll' = '4f0431432e2491353dedfb6d652182b4bb199111abc6c23ca632337cd54c1a3b'
        'VkLayer_api_dump.json' = '41a595a5a31e12c9fd7d943e6368e8fbc82b5d3d07f271f6774df4a98245355f'
    }
    foreach ($member in $expected.Keys) {
        $hash = (Get-FileHash -LiteralPath "$layer/$member").Hash
        "$hash  $member" | Add-Content "$Report/api_dump.txt"
        if ($hash -ne $expected[$member]) { throw "Wrong SDK layer member $member" }
    }
} finally {
    if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive }
}
return $layer
