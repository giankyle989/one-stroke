# Flags numeric literals outside the allow-list in the simulation layer (integers only).
# Tuning numbers belong in scripts/tuning.gd. Opt out per line with:  # not-tuning: <reason>
# Usage: powershell -NoProfile -File tools/check_magic_numbers.ps1 [-Root <dir>] [-Include <glob>]
# Exit 1 if any violation, else 0 (also 0 if the root does not exist yet).
param(
    [string]$Root = 'scripts/sim',
    [string]$Include = '*.gd'
)
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not [System.IO.Path]::IsPathRooted($Root)) { $Root = Join-Path $repo $Root }
if (-not (Test-Path -LiteralPath $Root -PathType Container)) { exit 0 }

$allowed = @('0', '1', '-1')
$optOut = '#\s*not-tuning:\s*\S'
$strings = '"(?:[^"\\]|\\.)*"|''(?:[^''\\]|\\.)*'''
# No identifier char, '.', ')' or ']' directly before the token, so `a - 1` and `a-1` read `1`.
$number = '(?<![\w.)\]])-?(0x[0-9a-fA-F_]+|0b[01_]+|\d[\d_]*(\.\d[\d_]*)?([eE][+-]?\d+)?|\.\d+)'

$repoFull = (Resolve-Path -LiteralPath $repo).Path.TrimEnd('\')
$violations = 0
$files = Get-ChildItem -LiteralPath $Root -Recurse -File -Filter $Include | Sort-Object FullName
foreach ($file in $files) {
    $rel = $file.FullName
    if ($rel.StartsWith($repoFull, [System.StringComparison]::OrdinalIgnoreCase)) {
        $rel = $rel.Substring($repoFull.Length)
    }
    $rel = $rel.TrimStart('\').Replace('\', '/')
    $lineNo = 0
    foreach ($line in (Get-Content -LiteralPath $file.FullName)) {
        $lineNo++
        if ($line -match $optOut) { continue }
        $code = [regex]::Replace($line, $strings, '""')
        $hash = $code.IndexOf('#')
        if ($hash -ge 0) { $code = $code.Substring(0, $hash) }
        foreach ($m in [regex]::Matches($code, $number)) {
            if ($allowed -contains $m.Value) { continue }
            Write-Output ("{0}:{1}: literal {2}" -f $rel, $lineNo, $m.Value)
            $violations++
        }
    }
}
if ($violations -gt 0) { exit 1 }
exit 0
