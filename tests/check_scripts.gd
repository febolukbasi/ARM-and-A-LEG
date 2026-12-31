extends SceneTree
## Loads every script and scene, so a typing mistake shows up in seconds. godot --headless --path . -s tests/check_scripts.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bad := 0
	var count := 0
	for folder: String in ["res://scripts", "res://scripts/core", "res://scripts/game", "res://scripts/net", "res://scenes"]:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() in ["gd", "tscn"]:
				count += 1
				var res := load(folder + "/" + file)
				if res == null or (res is GDScript and not (res as GDScript).can_instantiate()):
					bad += 1
					print("FAIL ", folder, "/", file)
	print("%d files, %d broken" % [count, bad])
	quit(bad)
