extends SceneTree
## Photographs every part for the bag and the shops. Run with a display:
## godot --path . --rendering-method gl_compatibility -s tools/parts/bake_icons.gd

func _initialize() -> void: _run.call_deferred()

func _run() -> void:
	var world: Node = root.get_node("World")
	DirAccess.make_dir_recursive_absolute("res://assets/ui/parts")
	var v := SubViewport.new()
	v.size = Vector2i(320, 320)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.45, 0.5)
	env.environment.ambient_light_energy = 0.7
	v.add_child(env)
	for l: Array in [[Vector3(-40, -35, 0), Color(1.0, 0.92, 0.8), 1.3], [Vector3(-10, 150, 0), Color(1.0, 0.4, 0.55), 1.1]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = l[1]
		sun.light_energy = l[2]
		v.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position.z = 4
	v.add_child(cam)
	for kind: String in JSON.parse_string(FileAccess.get_file_as_string("res://data/parts.json")):
		var id: int = world.ledger.create(kind, "p1", "bag:p1")
		var model: Node3D = load("res://scripts/game/part_model.gd").loose(id, 1.0)
		var turn := Node3D.new()
		turn.add_child(model)
		v.add_child(turn)
		turn.rotation = Vector3(0.25, -0.45, 0)
		var box: AABB = turn.transform * (load("res://scripts/game/part_model.gd").bounds(model) as AABB)
		cam.size = maxf(box.size.x, box.size.y) * 1.08
		cam.position = Vector3(box.get_center().x, box.get_center().y, 4)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		var shot := v.get_texture().get_image()
		var used := shot.get_used_rect()
		var side := maxi(used.size.x, used.size.y) + 6
		var square := Image.create_empty(side, side, false, shot.get_format())
		square.blit_rect(shot, used, (Vector2i(side, side) - used.size) / 2)
		square.resize(224, 224, Image.INTERPOLATE_LANCZOS)
		square.save_png("res://assets/ui/parts/%s.png" % kind)
		turn.free()
	quit()
