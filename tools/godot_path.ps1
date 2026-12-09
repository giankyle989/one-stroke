function Get-GodotExe {
	$default = Join-Path $HOME "tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe"
	if ($env:GODOT) { $exe = $env:GODOT } else { $exe = $default }
	if (-not (Test-Path -LiteralPath $exe)) {
		throw "Godot not found at $exe. Set `$env:GODOT."
	}
	return [string](Resolve-Path -LiteralPath $exe).Path
}
