param([Parameter(Mandatory)][string]$Recipe,[Parameter(Mandatory)][string]$WineReport,[ValidateSet('installed','swiftshader')][string]$ObservedRenderer='installed')
$ErrorActionPreference = 'Stop'
$dir = (Resolve-Path $WineReport).Path
$t=$null; $errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile((Resolve-Path $Recipe),[ref]$t,[ref]$errors)
if ($errors.Count) { throw ($errors -join [Environment]::NewLine) }
foreach ($name in 'Assert-Same','Match-Line','Read-OutputMap','Read-Listing','Confirm-Placement') {
    $node=$ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
    . ([scriptblock]::Create($node.Extent.Text))
}
$Renderer = $ObservedRenderer
$baseline = @(Get-Content "$dir/baseline.stdout")
$outputs = Read-OutputMap $baseline
$rows = @(Get-Content "$dir/listing.stdout" | Select-Object -Skip 2)
Assert-Same $rows @(Get-Content "$dir/oracle.stdout" | Where-Object { !$_.StartsWith('win32_device=') })
$listing = Read-Listing $rows
Assert-Same @($outputs.Keys | Sort-Object) @($listing.Keys | Sort-Object)
$id = @($outputs.Keys | Where-Object { !$outputs[$_].Primary } | Select-Object -First 1)
$selected = if ($id.Count) { $id[0] } else { @($outputs.Keys)[0] }
$exclusive = (Match-Line plan '^request=(\d+ \d+ \d+ \d+)$').Groups[1].Value
if (!$listing[$selected].Offers.Contains($exclusive)) { throw 'Selected listing mismatch' }
foreach ($tag in 'desktop','exclusive','missing','default') {
    if ($tag -eq 'missing') {
        $null = Match-Line missing '^requested display ID unavailable$'
        if (Select-String -Path "$dir/missing.stdout" -Pattern 'first frame presented|presented_frames=|swapchain_display=') { throw 'Missing ID reached presentation' }
    } else { Confirm-Placement $tag }
    Assert-Same $baseline @(Get-Content "$dir/$tag-before.stdout")
    Assert-Same $baseline @(Get-Content "$dir/$tag-after.stdout")
    Assert-Same $rows @(Get-Content "$dir/$tag-final-list.stdout" | Select-Object -Skip 2)
    "Accepted Wine receipt $tag"
}
# Counterfactual controls use the same verifier and leave the raw files intact.
$outputs[$selected].Device = '\\.\WRONG'
$rejected = $false
try { Confirm-Placement desktop } catch { $rejected = $_.Exception.Message -match 'desktop-hwnd missing'; $_.Exception.Message }
if (!$rejected) { throw 'Wrong HWND device escaped validation' }
$outputs = Read-OutputMap $baseline
$exclusive = $listing[$selected].Desktop
if ($exclusive -eq (Match-Line plan '^request=(.*)$').Groups[1].Value) { throw 'This control requires a different exclusive timing' }
$rejected = $false
try { Confirm-Placement exclusive } catch { $rejected = $_.Exception.Message -match 'exclusive-hwnd missing'; $_.Exception.Message }
if (!$rejected) { throw 'Wrong native timing escaped validation' }
if ($ObservedRenderer -eq 'installed') {
    $Renderer = 'swiftshader'
    $rejected = $false
    try { Confirm-Placement default } catch { $rejected = $_.Exception.Message -match 'default missing'; $_.Exception.Message }
    if (!$rejected) { throw 'Hardware report accepted as SwiftShader' }
}
# Exercise the recipe's actual preferred-output expression on a fixture with two outputs.
$outputs = Read-OutputMap @('output_id=4 primary=1 device=A','output_id=7 primary=0 device=B')
foreach ($var in 'id','selected') {
    $assignment = $ast.FindAll({param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -ceq ('$'+$var)},$true)[-1]
    . ([scriptblock]::Create($assignment.Extent.Text))
}
if ($selected -ne '7') { throw 'Secondary-output preference failed' }
"PowerShell $($PSVersionTable.PSVersion) verified $ObservedRenderer receipts and the synthetic two-output preference"
