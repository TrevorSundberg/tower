param($Path,$Directory,$Package)
$ErrorActionPreference='Stop'
$ast=[Management.Automation.Language.Parser]::ParseFile($Path,[ref]$null,[ref]($errors=$null))
if ($errors) { throw ($errors -join [Environment]::NewLine) }
$fn=$ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Confirm-PerspectivePipeline'},$true)
. ([ScriptBlock]::Create($fn.Extent.Text))
$fragmentModule='three_quarter_fragment'
Confirm-PerspectivePipeline $Directory $Package
Get-Content "$Directory/pipeline.csv"
