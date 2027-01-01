extends SceneTree
## Every setting does something, and is still there next time. godot --headless --path . -s tests/test_options.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := root.get_node("Options")
	var bad := 0
	for k: String in o.CHOICES:
		for i in (o.CHOICES[k][1] as Array).size():
			o.put(k, i)
			var c := ConfigFile.new()
			c.load(o.FILE)
			if int(c.get_value("options", k, -1)) != i:
				print("FAIL ", k, " is not kept"); bad += 1
	o.put("blood", 1)
	bad += int((load("res://scripts/game/back_room.gd").blood() as StandardMaterial3D).albedo_color.g < 0.5)
	o.put("volume", 0)
	bad += int(AudioServer.get_bus_volume_db(0) > -60.0)
	root.get_node("Link").solo()
	root.get_node("World").reset()
	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate()
	root.add_child(town)
	await create_timer(0.3).timeout
	for g: int in [0, 2]:
		o.put("graphics", g)
		bad += int(town._fever.environment.ssr_enabled != (g == 2))
	o.put("fov", 2)
	bad += int(town.walker.camera.fov != 88.0)
	for k: String in o.CHOICES:
		o.put(k, o.CHOICES[k][2])
	var page := VBoxContainer.new()
	root.add_child(page)
	o.page(page)
	(page.get_child(0) as Button).pressed.emit()
	bad += int(o.get_value("graphics") != 0)
	o.put("graphics", 2)
	print("settings checks, %d failed" % bad)
	quit(1 if bad else 0)
