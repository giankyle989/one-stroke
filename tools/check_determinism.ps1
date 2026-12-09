# Flags code in the simulation layer that can break determinism across machines or rollback:
# floats and float math, wall-clock time, engine singletons, input, nodes, engine physics and
# unseeded randomness (ADR 0002). Opt out per line with:  # det-ok: <reason>
# Usage: powershell -NoProfile -File tools/check_determinism.ps1 [-Root <dir>] [-Include <glob>]
# Prints one line per offending source line. Exit 1 if any, else 0 (also 0 if the root is absent).
param(
    [string]$Root = 'scripts/sim',
    [string]$Include = '*.gd'
)
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not [System.IO.Path]::IsPathRooted($Root)) { $Root = Join-Path $repo $Root }
if (-not (Test-Path -LiteralPath $Root -PathType Container)) { exit 0 }

$optOut = '#\s*det-ok:\s*\S'
$strings = '"(?:[^"\\]|\\.)*"|''(?:[^''\\]|\\.)*'''

# Ordered: the first rule that matches names the line.
$rules = @(
    @{ Name = 'float type'; Re = '\bfloat\b' },
    @{ Name = 'decimal literal'; Re = '(?<![\w.])(\d[\d_]*\.\d*|\.\d+|\d[\d_]*[eE][+-]?\d+)(?![\w])' },
    @{ Name = 'float vector/geometry type'; Re = '\b(Vector[234]|Rect2|Transform2D|Transform3D|Basis|Quaternion|Color)\b' },
    @{ Name = 'float constant'; Re = '\b(PI|TAU|INF|NAN)\b' },
    @{ Name = 'float math'; Re = '(?<![\w.])(sin|cos|tan|asin|acos|atan|atan2|sqrt|pow|exp|log|lerp|lerpf|inverse_lerp|move_toward|deg_to_rad|rad_to_deg|fmod|fposmod|floorf|ceilf|roundf|snappedf|smoothstep|remap|float)\s*\(' },
    @{ Name = 'float vector method'; Re = '\.(angle|angle_to|angle_to_point|length|normalized|distance_to|rotated|lerp|slerp|limit_length|direction_to)\s*\(' },
    @{ Name = 'unseeded or float randomness'; Re = '(?<![\w.])(randf|randi|randf_range|randi_range|randfn|randomize|rand_from_seed|seed)\s*\(|\.(randf|randfn|randf_range|randomize)\s*\(' },
    @{ Name = 'engine singleton'; Re = '\b(Time|OS|Engine|Input|Performance|DisplayServer|ProjectSettings)\s*\.' },
    @{ Name = 'node or scene tree'; Re = '\bNode(2D|3D)?\b|\bget_tree\s*\(|\bget_node\s*\(|\$[A-Za-z%]' },
    @{ Name = 'engine physics'; Re = '\b(CharacterBody2D|RigidBody2D|StaticBody2D|Area2D|RayCast2D|ShapeCast2D|PhysicsServer2D|PhysicsDirectSpaceState2D|move_and_slide|move_and_collide)\b' }
)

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
        foreach ($rule in $rules) {
            $m = [regex]::Match($code, $rule.Re)
            if ($m.Success) {
                Write-Output ("{0}:{1}: {2}: {3}" -f $rel, $lineNo, $rule.Name, $m.Value.Trim())
                $violations++
                break
            }
        }
    }
}
if ($violations -gt 0) { exit 1 }
exit 0
