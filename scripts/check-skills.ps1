<#
.SYNOPSIS
  Lint the skills and agents in this repo. Exit 1 on any failure.
  - every skills/<name>/SKILL.md has frontmatter with name == folder and a description (<= 1024 chars)
  - every agents/<name>.md has frontmatter with name == file name and a description
  - SKILL.md stays under 250 lines and 12 KB (detail belongs in references/)
  - every phrase in tests/contracts.txt is still present in its file
  - every skill or agent a file names resolves to skills/, agents/ or skills/EXTERNAL.txt.
    Write a reference so this check can see it: the `x` skill, `x` skill, `/x`,
    run/dispatch/via/apply `x`, the Skill tool with "x", or ~/.claude/skills/x
  - every relative markdown link in skills/ and agents/ points at a file that exists
  Code fences are skipped for both reference checks: their content is example text.
#>
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$fail = [System.Collections.Generic.List[string]]::new()

function Get-Frontmatter($path) {
    $lines = Get-Content -LiteralPath $path
    if ($lines.Count -lt 3 -or $lines[0] -ne '---') { return $null }
    $end = [Array]::IndexOf($lines, '---', 1)
    if ($end -lt 0) { return $null }
    $fm = @{}
    foreach ($l in $lines[1..($end - 1)]) {
        if ($l -match '^([A-Za-z-]+):\s*(.*)$') { $fm[$Matches[1]] = $Matches[2].Trim('"') }
    }
    $fm['__lines'] = $lines.Count
    return $fm
}

Get-ChildItem (Join-Path $repo 'skills') -Directory | ForEach-Object {
    $file = Join-Path $_.FullName 'SKILL.md'
    if (-not (Test-Path $file)) { $fail.Add("$($_.Name): SKILL.md missing"); return }
    $fm = Get-Frontmatter $file
    if (-not $fm) { $fail.Add("$($_.Name): no frontmatter"); return }
    if ($fm.name -ne $_.Name) { $fail.Add("$($_.Name): name '$($fm.name)' != folder") }
    if (-not $fm.description) { $fail.Add("$($_.Name): description missing") }
    elseif ($fm.description.Length -gt 1024) { $fail.Add("$($_.Name): description > 1024 chars") }
    if ($fm.__lines -ge 250) { $fail.Add("$($_.Name): SKILL.md has $($fm.__lines) lines (limit 250)") }
    $bytes = (Get-Item -LiteralPath $file).Length
    if ($bytes -gt 12288) { $fail.Add("$($_.Name): SKILL.md is $bytes bytes (limit 12288)") }
}

Get-ChildItem (Join-Path $repo 'agents') -Filter *.md | ForEach-Object {
    $fm = Get-Frontmatter $_.FullName
    if (-not $fm) { $fail.Add("agent $($_.Name): no frontmatter"); return }
    if ($fm.name -ne $_.BaseName) { $fail.Add("agent $($_.Name): name '$($fm.name)' != file") }
    if (-not $fm.description) { $fail.Add("agent $($_.Name): description missing") }
}

Get-Content (Join-Path $repo 'tests\contracts.txt') | Where-Object { $_ -and -not $_.StartsWith('#') } | ForEach-Object {
    $file, $phrase = $_ -split '\|', 2
    $path = Join-Path $repo $file
    if (-not (Test-Path $path)) { $fail.Add("contract: $file missing"); return }
    if (-not (Select-String -LiteralPath $path -SimpleMatch -Quiet -Pattern $phrase)) {
        $fail.Add("contract: '$phrase' gone from $file")
    }
}

# Named skills and agents must resolve; relative links must exist.
$known = [System.Collections.Generic.HashSet[string]]::new()
Get-ChildItem (Join-Path $repo 'skills') -Directory | ForEach-Object { [void]$known.Add($_.Name) }
Get-ChildItem (Join-Path $repo 'agents') -Filter *.md | ForEach-Object { [void]$known.Add($_.BaseName) }
Get-Content (Join-Path $repo 'skills/EXTERNAL.txt') | Where-Object { $_ -match '^[a-z]' } |
    ForEach-Object { [void]$known.Add(($_ -split '\s+')[0]) }

$refPatterns = @(
    '`/?([a-z][a-z0-9-]+)`(?:''s)? (?:skill|agent)',
    '`/([a-z][a-z0-9-]+)[` ]',
    '(?i:\b(?:run|dispatch|via|apply)) (?:one |the |a )?`([a-z][a-z0-9-]+)`',
    '~/\.claude/(?:skills|agents)/([a-z][a-z0-9-]+)'
)
$mdFiles = @(Get-ChildItem (Join-Path $repo 'skills') -Recurse -Filter *.md) + @(Get-ChildItem (Join-Path $repo 'agents') -Filter *.md)
foreach ($md in $mdFiles) {
    $rel = [IO.Path]::GetRelativePath($repo, $md.FullName)
    $inFence = $false; $n = 0
    foreach ($line in Get-Content -LiteralPath $md.FullName) {
        $n++
        if ($line -match '^\s*(```|~~~)') { $inFence = -not $inFence; continue }
        if ($inFence) { continue }
        $names = [System.Collections.Generic.List[string]]::new()
        foreach ($p in $refPatterns) { foreach ($m in [regex]::Matches($line, $p)) { $names.Add($m.Groups[1].Value) } }
        if ($line -match 'Skill tool(.*)$') { foreach ($m in [regex]::Matches($Matches[1], '"([a-z][a-z0-9-]+)"')) { $names.Add($m.Groups[1].Value) } }
        foreach ($name in ($names | Sort-Object -Unique)) {
            if (-not $known.Contains($name)) { $fail.Add("${rel}:${n}: names '$name', which is not in skills/, agents/ or skills/EXTERNAL.txt") }
        }
        foreach ($m in [regex]::Matches($line, '\]\(([^)#:\s]+)(?:#[^)]*)?\)')) {
            $target = Join-Path $md.DirectoryName $m.Groups[1].Value
            if (-not (Test-Path -LiteralPath $target)) { $fail.Add("${rel}:${n}: link to missing file $($m.Groups[1].Value)") }
        }
    }
}

if ($fail.Count) { $fail | ForEach-Object { Write-Host "FAIL $_" }; exit 1 }
Write-Host "ok: all skills, agents and contracts pass"
