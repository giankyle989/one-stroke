# Claude Code PostToolUse hook: format + lint an edited .gd file under scripts/ or tests/.
# Reads hook JSON on stdin. Exit 0 = ok/skipped, exit 2 = lint failure (stderr shown to Claude).
$ErrorActionPreference = 'Continue'

$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

$raw = [Console]::In.ReadToEnd()
$path = $null
try {
    $path = ($raw | ConvertFrom-Json).tool_input.file_path
} catch {
    exit 0
}
if (-not $path) { exit 0 }

function ConvertTo-RelPath {
    param([string]$Full, [string]$Root)
    $f = $Full.Replace('\', '/')
    $r = $Root.Replace('\', '/').TrimEnd('/')
    if ($f.StartsWith($r + '/', [System.StringComparison]::OrdinalIgnoreCase)) {
        return $f.Substring($r.Length + 1)
    }
    return $null
}

$rel = ConvertTo-RelPath $path $repo
if (-not $rel -and $env:CLAUDE_PROJECT_DIR) { $rel = ConvertTo-RelPath $path $env:CLAUDE_PROJECT_DIR }
if (-not $rel) { exit 0 }

$low = $rel.ToLowerInvariant()
if (-not $low.EndsWith('.gd')) { exit 0 }
if (-not ($low.StartsWith('scripts/') -or $low.StartsWith('tests/'))) { exit 0 }

$exFile = Join-Path $repo 'tools\gdtoolkit_exclude.txt'
if (Test-Path -LiteralPath $exFile) {
    foreach ($line in Get-Content -LiteralPath $exFile) {
        $t = ($line -replace '#.*$', '').Trim()
        if ($t -and $t.Replace('\', '/').ToLowerInvariant() -eq $low) { exit 0 }
    }
}

$file = Join-Path $repo $rel
if (-not (Test-Path -LiteralPath $file)) { exit 0 }

function Find-GdTool {
    param([string]$Name)
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    $fallback = Join-Path $env:APPDATA "Python\Python313\Scripts\$Name.exe"
    if (Test-Path -LiteralPath $fallback) { return $fallback }
    return $null
}

function Invoke-Native {
    param([string]$Exe, [string[]]$Arguments)
    $out = [System.IO.Path]::GetTempFileName()
    $err = [System.IO.Path]::GetTempFileName()
    try {
        $quoted = ($Arguments | ForEach-Object { '"' + $_ + '"' }) -join ' '
        $p = Start-Process -FilePath $Exe -ArgumentList $quoted -NoNewWindow -PassThru `
            -RedirectStandardOutput $out -RedirectStandardError $err
        $null = $p.Handle  # keep the handle so ExitCode is readable on PS 5.1
        if (-not $p.WaitForExit(30000)) {
            try { $p.Kill() } catch { }
            return [pscustomobject]@{ Code = 1; Text = "$Exe timed out after 30 s" }
        }
        $text = (Get-Content -LiteralPath $out -Raw) + (Get-Content -LiteralPath $err -Raw)
        return [pscustomobject]@{ Code = $p.ExitCode; Text = [string]$text }
    } finally {
        Remove-Item -LiteralPath $out, $err -ErrorAction SilentlyContinue
    }
}

$fmt = Find-GdTool 'gdformat'
$lint = Find-GdTool 'gdlint'
if (-not $fmt -or -not $lint) {
    [Console]::Error.WriteLine('gdformat/gdlint not found. Install: py -3.13 -m pip install --user gdtoolkit==4.5.0')
    exit 2
}

Set-Location -LiteralPath $repo
[void](Invoke-Native $fmt @($rel))
$r = Invoke-Native $lint @($rel)
if ($r.Code -ne 0) {
    [Console]::Error.WriteLine("gdlint failed for ${rel}:`n$($r.Text)")
    exit 2
}
exit 0
