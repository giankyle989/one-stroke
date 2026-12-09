# Project gate: godot, compile, lint, magic-numbers, determinism, tests, boot.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1 [-Fast]
# Exit 0 if every stage passes, else 1. -Fast skips the boot stage.
param([switch]$Fast)

# Not 'Stop': native stderr must not turn into terminating errors on PS 5.1.
$ErrorActionPreference = 'Continue'

$repo = Split-Path -Parent $PSScriptRoot
$startLocation = (Get-Location).Path
$script:godot = $null
$script:failed = $false
$total = [System.Diagnostics.Stopwatch]::StartNew()

# Runs a native exe, capturing stdout+stderr without ErrorRecord side effects.
function Invoke-Native {
    param([string]$Exe, [string[]]$Arguments)
    $out = [System.IO.Path]::GetTempFileName()
    $err = [System.IO.Path]::GetTempFileName()
    try {
        $quoted = ($Arguments | ForEach-Object { '"' + $_ + '"' }) -join ' '
        $p = Start-Process -FilePath $Exe -ArgumentList $quoted -NoNewWindow -PassThru `
            -RedirectStandardOutput $out -RedirectStandardError $err
        $null = $p.Handle  # keep the handle so ExitCode is readable on PS 5.1
        if (-not $p.WaitForExit(120000)) {
            try { $p.Kill() } catch { }
            throw "$Exe timed out after 120 s"
        }
        $text = (Get-Content -LiteralPath $out -Raw) + (Get-Content -LiteralPath $err -Raw)
        return [pscustomobject]@{ Code = $p.ExitCode; Text = [string]$text }
    } finally {
        Remove-Item -LiteralPath $out, $err -ErrorAction SilentlyContinue
    }
}

function Find-GdTool {
    param([string]$Name)
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    $fallback = Join-Path $env:APPDATA "Python\Python313\Scripts\$Name.exe"
    if (Test-Path -LiteralPath $fallback) { return $fallback }
    return $null
}

# Each stage body returns $null on success or a failure-detail string.
function Invoke-Stage {
    param([string]$Name, [scriptblock]$Body)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $detail = $null
    try {
        $detail = & $Body
    } catch {
        $detail = $_.Exception.Message
    }
    $secs = [math]::Round($sw.Elapsed.TotalSeconds, 1)
    if ($null -eq $detail) {
        Write-Host ("[PASS] {0} ({1}s)" -f $Name, $secs)
        return $true
    }
    Write-Host ("[FAIL] {0}" -f $Name)
    Write-Host $detail
    $script:failed = $true
    return $false
}

function Test-GodotOutput {
    param($Result, [string[]]$Patterns)
    if ($Result.Code -ne 0) { return "exit code $($Result.Code)`n$($Result.Text)" }
    foreach ($p in $Patterns) {
        if ($Result.Text -cmatch $p) { return "output contains '$p'`n$($Result.Text)" }
    }
    return $null
}

try {
    Set-Location -LiteralPath $repo

    # 1. godot
    $ok = Invoke-Stage 'godot' {
        . (Join-Path $repo 'tools\godot_path.ps1')
        $script:godot = Get-GodotExe
        $r = Invoke-Native $script:godot @('--version')
        $ver = $r.Text.Trim()
        if ($ver -notmatch '^4\.7\.') {
            $script:godot = $null
            return "Godot at $(Get-GodotExe) must be 4.7.x, found: $ver"
        }
        return $null
    }

    if ($ok) {
        # 2. compile
        [void](Invoke-Stage 'compile' {
            $r = Invoke-Native $script:godot @('--headless', '--import', '--path', '.')
            $bad = Test-GodotOutput $r @('SCRIPT ERROR', 'Parse Error')
            if ($bad) { return "import: $bad" }
            $r = Invoke-Native $script:godot @('--headless', '--path', '.', '--script', 'res://tools/compile_all.gd')
            return (Test-GodotOutput $r @('SCRIPT ERROR', 'Parse Error'))
        })
    } else {
        Write-Host '[SKIP] compile, tests, boot (godot unavailable)'
    }

    # 3. lint
    [void](Invoke-Stage 'lint' {
        $fmt = Find-GdTool 'gdformat'
        $lint = Find-GdTool 'gdlint'
        if (-not $fmt -or -not $lint) {
            return 'gdformat/gdlint not found. Install: py -3.13 -m pip install --user gdtoolkit==4.5.0'
        }
        $excl = @()
        $exFile = Join-Path $repo 'tools\gdtoolkit_exclude.txt'
        if (Test-Path -LiteralPath $exFile) {
            foreach ($line in Get-Content -LiteralPath $exFile) {
                $t = ($line -replace '#.*$', '').Trim()
                if ($t) { $excl += $t.Replace('\', '/').ToLowerInvariant() }
            }
        }
        $files = @()
        foreach ($d in @('scripts', 'tests')) {
            $dir = Join-Path $repo $d
            if (-not (Test-Path -LiteralPath $dir)) { continue }
            foreach ($f in Get-ChildItem -LiteralPath $dir -Recurse -Filter '*.gd' -File) {
                $rel = $f.FullName.Substring($repo.Length).TrimStart('\', '/').Replace('\', '/')
                if ($excl -notcontains $rel.ToLowerInvariant()) { $files += $rel }
            }
        }
        if ($files.Count -eq 0) { return $null }
        $msgs = @()
        $r = Invoke-Native $fmt (@('--check') + $files)
        if ($r.Code -ne 0) { $msgs += "gdformat --check (exit $($r.Code))`n$($r.Text)" }
        $r = Invoke-Native $lint $files
        if ($r.Code -ne 0) { $msgs += "gdlint (exit $($r.Code))`n$($r.Text)" }
        if ($msgs.Count -gt 0) { return ($msgs -join "`n") }
        return $null
    })

    # 4. magic-numbers
    [void](Invoke-Stage 'magic-numbers' {
        $ps = 'powershell'
        $base = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File')
        $r = Invoke-Native $ps ($base + (Join-Path $repo 'tools\check_magic_numbers.ps1'))
        if ($r.Code -ne 0) { return "check_magic_numbers (exit $($r.Code))`n$($r.Text)" }
        $r = Invoke-Native $ps ($base + (Join-Path $repo 'tools\test_check_magic_numbers.ps1'))
        if ($r.Code -ne 0) { return "self-test (exit $($r.Code))`n$($r.Text)" }
        return $null
    })

    # 5. determinism (ADR 0002)
    [void](Invoke-Stage 'determinism' {
        $ps = 'powershell'
        $base = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File')
        $r = Invoke-Native $ps ($base + (Join-Path $repo 'tools\check_determinism.ps1'))
        if ($r.Code -ne 0) { return "check_determinism (exit $($r.Code))`n$($r.Text)" }
        $r = Invoke-Native $ps ($base + (Join-Path $repo 'tools\test_check_determinism.ps1'))
        if ($r.Code -ne 0) { return "self-test (exit $($r.Code))`n$($r.Text)" }
        return $null
    })

    if ($script:godot) {
        # 6. tests
        [void](Invoke-Stage 'tests' {
            $r = Invoke-Native $script:godot @('--headless', '--path', '.', '-s', 'addons/gut/gut_cmdln.gd',
                '-gconfig', '.gutconfig.json', '-gexit')
            if ($r.Code -ne 0) { return "exit code $($r.Code)`n$($r.Text)" }
            $plain = $r.Text -replace '\x1b\[[0-9;]*m', ''
            $m = [regex]::Match($plain, '(?m)^Tests\s+(\d+)')
            if (-not $m.Success -or [int]$m.Groups[1].Value -eq 0) {
                return "GUT ran 0 tests - check .gutconfig.json dirs and test_ prefix`n$($r.Text)"
            }
            return $null
        })

        # 7. boot
        if (-not $Fast) {
            [void](Invoke-Stage 'boot' {
                $r = Invoke-Native $script:godot @('--headless', '--path', '.', '--quit-after', '60')
                return (Test-GodotOutput $r @('SCRIPT ERROR', '(?m)^ERROR:'))
            })
        }
    }
} finally {
    Set-Location -LiteralPath $startLocation
}

$secs = [math]::Round($total.Elapsed.TotalSeconds, 1)
if ($script:failed) {
    Write-Host 'check: FAIL'
    exit 1
}
Write-Host "check: PASS in ${secs}s"
exit 0
