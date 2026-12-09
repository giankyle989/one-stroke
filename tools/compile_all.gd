extends SceneTree
## Loads every script under res://scripts and res://tests, every scene under res://scenes and
## every resource under res://data; exits 1 if any fail to compile or load. Scenes and data are
## loaded at runtime by the scene flow, so a broken reference must fail here, not in play.

const SCRIPT_ROOTS: Array[String] = ["res://scripts", "res://tests"]
const RESOURCE_ROOTS: Dictionary = {"res://scenes": "tscn", "res://data": "tres"}


## Runs in _initialize, not _init: autoloads (RunState, Meta) exist only after start-up, and in
## _init a script that reads an autoload variable or method fails with "Identifier not found".
func _initialize() -> void:
	var scripts: Array[String] = []
	for root: String in SCRIPT_ROOTS:
		_collect(root, "gd", scripts)
	var resources: Array[String] = []
	for root: String in RESOURCE_ROOTS:
		_collect(root, RESOURCE_ROOTS[root], resources)
	var failed: int = 0
	for path: String in scripts:
		var script: GDScript = load(path) as GDScript
		if script == null or not script.can_instantiate():
			printerr("compile_all: FAILED %s" % path)
			failed += 1
	for path: String in resources:
		if load(path) == null:
			printerr("compile_all: FAILED %s" % path)
			failed += 1
	var total: int = scripts.size() + resources.size()
	if failed > 0:
		print("compile_all: %d of %d files FAILED" % [failed, total])
		quit(1)
		return
	print("compile_all: %d scripts, %d scenes and resources OK" % [scripts.size(), resources.size()])
	quit(0)


func _collect(dir_path: String, extension: String, out: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		_collect(dir_path.path_join(sub), extension, out)
	for file: String in dir.get_files():
		if file.get_extension() == extension:
			out.append(dir_path.path_join(file))
