$ErrorActionPreference = 'Stop'
$path = Resolve-Path 'src/scaffolding/examples/vulkan_generated_draw/check_transitions.ps1'
$errors = $null
$ast = [Management.Automation.Language.Parser]::ParseFile($path,[ref]$null,[ref]$errors)
if ($errors.Count) { throw "$errors" }
$node = $ast.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Confirm-PerspectivePipeline' },$true)
. ([scriptblock]::Create($node.Extent.Text))
$dir = (Resolve-Path 'evidence/software-final').Path
$package = (Resolve-Path 'final').Path
$state = 'presented_edited_value'
$PerspectiveOnly = $true
$scene = '--bound-vertex --perspective'
$text = $ast.Extent.Text
$start = $text.IndexOf('        $lines = Get-Content "$dir/app.stdout"')
$end = $text.IndexOf('        "$scene and resized', $start)
. ([scriptblock]::Create($text.Substring($start,$end-$start)))
"PS $($PSVersionTable.PSVersion) complete post-exit pixel extent, adapter, calls, SPIR-V and pipeline receipts passed"
$bad = (New-Item -ItemType Directory -Force 'oracle/bad-trace').FullName
$trace = [IO.File]::ReadAllText("$dir/vulkan.txt")
$controls = @{
    'module bytes' = $trace.Replace('0x07230203','0x07230202')
    'pipeline binding' = ([regex]'(?m)(^vkCmdBindPipeline\([^\n]*\n(?:[^\n]*\n){2}\s* pipeline:\s+VkPipeline = )[0-9A-Fa-f]+').Replace($trace,'${1}DEAD',1)
}
foreach ($name in $controls.Keys) {
    if ($controls[$name] -ceq $trace) { throw "Trace control did not change $name" }
    [IO.File]::WriteAllText("$bad/vulkan.txt",$controls[$name])
    $failure = $null
    try { Confirm-PerspectivePipeline $bad $package } catch { $failure = $_.Exception.Message }
    if (!$failure) { throw "Accepted changed $name" }
    "Rejected changed $name. $failure"
}
