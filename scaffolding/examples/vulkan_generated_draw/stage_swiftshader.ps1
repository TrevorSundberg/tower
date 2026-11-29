#requires -Version 7.4
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Package,
    [Parameter(Mandatory)][string]$Report
)

$ErrorActionPreference = 'Stop'
$version = '158.0.8127.88'
$folder = 'chrome-headless-shell-win64'
$url = "https://storage.googleapis.com/chrome-for-testing-public/$version/win64/$folder.zip"
$download = Join-Path $Package "$folder.zip"
$receipt = Join-Path $Report 'swiftshader.txt'
$url | Set-Content $receipt
try {
    Invoke-WebRequest -Uri $url -OutFile $download -TimeoutSec 120
    $hash = (Get-FileHash -LiteralPath $download).Hash
    "$hash  $folder.zip" | Add-Content $receipt
    if ($hash -ne 'e935ea2d4633495b5e9ab7bc66bcd982806329c0ee9ecbafc1ac9596a3b34cdb') {
        throw "Unexpected Chrome for Testing $version distribution SHA-256 $hash"
    }
    $zip = [IO.Compression.ZipFile]::OpenRead($download)
    try {
        $members = @{}
        foreach ($name in 'vulkan-1.dll','vk_swiftshader.dll','vk_swiftshader_icd.json','LICENSE.headless_shell') {
            $path = Join-Path $Package $name
            [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry("$folder/$name"), $path)
            $members[$name] = (Get-FileHash -LiteralPath $path).Hash
            "$($members[$name])  $name" | Add-Content $receipt
        }
    } finally { $zip.Dispose() }
} finally {
    if (Test-Path -LiteralPath $download) { Remove-Item -LiteralPath $download }
}
return $members
