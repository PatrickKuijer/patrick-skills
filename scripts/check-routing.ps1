<#
.SYNOPSIS
  Routing check for skill descriptions. Shows a model only the names and
  descriptions of this repo's model-invocable skills, asks which one each
  prompt in tests/triggers.txt should load, and compares with the expected
  skill. Exit 1 on any miss.
.EXAMPLE
  pwsh scripts/check-routing.ps1                 # uses `claude -p`, model haiku
  pwsh scripts/check-routing.ps1 -Model sonnet
  pwsh scripts/check-routing.ps1 -PromptOnly     # print the prompt, run nothing
#>
param([string]$Model = 'haiku', [switch]$PromptOnly)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

$skills = foreach ($dir in Get-ChildItem (Join-Path $repo 'skills') -Directory) {
    $text = Get-Content -Raw -LiteralPath (Join-Path $dir.FullName 'SKILL.md')
    if ($text -match 'disable-model-invocation:\s*true') { continue }
    if ($text -match '(?m)^description:\s*"?(.*?)"?\s*$') { "- $($dir.Name): $($Matches[1])" }
}
$cases = Get-Content (Join-Path $repo 'tests/triggers.txt') | Where-Object { $_ -and -not $_.StartsWith('#') } |
    ForEach-Object { $p, $e, $n = $_ -split '\|'; [pscustomobject]@{ Prompt = $p; Expect = $e; Near = $n } }

$numbered = for ($i = 0; $i -lt $cases.Count; $i++) { "$($i + 1). $($cases[$i].Prompt)" }
$prompt = @"
You route user messages to skills. You see only these skills, by name and description:

$($skills -join "`n")

For each numbered message below, answer with the one skill that should load, or none.
Reply with exactly one line per message, in the form <number>|<skill or none>, and nothing else.

$($numbered -join "`n")
"@
if ($PromptOnly) { $prompt; exit 0 }

$answer = $prompt | claude -p --model $Model
$picked = @{}
foreach ($line in $answer -split "`n") { if ($line -match '^\s*(\d+)\s*\|\s*([a-z0-9-]+)') { $picked[[int]$Matches[1]] = $Matches[2] } }

$miss = 0
for ($i = 0; $i -lt $cases.Count; $i++) {
    $c = $cases[$i]; $got = $picked[$i + 1]
    if ($got -ne $c.Expect) {
        $miss++
        $why = if ($c.Near -and $got -eq $c.Near) { ' (the near-miss)' } else { '' }
        Write-Host "MISS $($i + 1): '$($c.Prompt)' -> $got$why, expected $($c.Expect)"
    }
}
Write-Host "$($cases.Count - $miss) of $($cases.Count) routed as expected ($Model)"
if ($miss) { exit 1 }
