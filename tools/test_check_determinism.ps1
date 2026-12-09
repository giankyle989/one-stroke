# Self-test for check_determinism.ps1. Prints PASS/FAIL, exits 0/1.
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = Split-Path -Parent $here
Set-Location $repo
$scanner = Join-Path $here 'check_determinism.ps1'
$failures = @()
$expectedFail = 14

function Invoke-Scanner([string]$root) {
    $out = & powershell -NoProfile -File $scanner -Root $root -Include '*.gd.txt' 2>&1
    $code = $LASTEXITCODE
    $lines = @($out | ForEach-Object { "$_" } | Where-Object { $_.Trim() -ne '' })
    return @{ Code = $code; Lines = $lines }
}

$p = Invoke-Scanner 'tools/fixtures/determinism/pass'
if ($p.Code -ne 0 -or $p.Lines.Count -ne 0) {
    $failures += "pass fixture: expected exit 0 and 0 lines, got exit $($p.Code) and $($p.Lines.Count) lines"
    $p.Lines | ForEach-Object { $failures += "  $_" }
}

$f = Invoke-Scanner 'tools/fixtures/determinism/fail'
if ($f.Code -ne 1 -or $f.Lines.Count -ne $expectedFail) {
    $failures += "fail fixture: expected exit 1 and $expectedFail lines, got exit $($f.Code) and $($f.Lines.Count) lines"
    $f.Lines | ForEach-Object { $failures += "  $_" }
}

if ($failures.Count -gt 0) {
    $failures | ForEach-Object { Write-Host $_ }
    Write-Host 'FAIL'
    exit 1
}
Write-Host 'PASS'
exit 0
