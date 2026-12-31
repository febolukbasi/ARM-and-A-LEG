extends SceneTree
## Walks through the town for real (through the doors, with collisions) and saves pictures.
## xvfb-run godot --path . --fixed-fps 60 -s tests/town_shots.gd -- OUT_PREFIX street|casino|flat

var town: Node
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false                       # faster without a GPU; needs --fixed-fps 60
	for i in int(seconds * 60):
		await process_frame
	RenderingServer.render_loop_enabled = true


func _shot(name_: String) -> void:
	for f in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s_%s.png" % [out, name_])


## Holds the forward key until close to the point. Prints where it got stuck.
func _walk(to: Vector3) -> void:
	var w: CharacterBody3D = town.walker
	for i in 200:
		var d := to - w.global_position
		if Vector2(d.x, d.z).length() < 0.45:
			Input.action_release("forward")
			return
		w.face_towards(to + Vector3(0, 1.3, 0))
		Input.action_press("forward")
		await _wait(0.1)
	Input.action_release("forward")
	print("STUCK at ", w.global_position, " going to ", to)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	root.get_node("Link").solo()
	var world := root.get_node("World")
	world.reset()
	world.hands_played = 1
	world.clock = 30.0
	town = (load("res://scenes/town.tscn") as PackedScene).instantiate()
	root.add_child(town)
	var w: CharacterBody3D = town.walker
	await _wait(0.4)
	match args[1]:
		"street":
			await _walk(Vector3(13.1, 0.2, 7.5))
			await _walk(Vector3(13.1, 0.2, 4.6))
			w.face_towards(Vector3(-10, 2.4, 0))
			await _wait(0.5)
			await _shot("1")
			await _walk(Vector3(6.0, 0.0, -1.0))
			w.face_towards(Vector3(0, 3.2, 6))
			await _wait(0.4)
			await _shot("2")
		"casino":
			w.global_position = Vector3(0, 0.2, 4.0)
			await _walk(Vector3(0, 0.2, 7.4))
			w.face_towards(Vector3(1.0, 1.3, 13))
			await _wait(0.4)
			await _shot("1")
			w.global_position = Vector3(1.6, 0.2, 12.0)
			w.face_towards(Vector3(4.4, 1.5, 8.2))
			await _wait(0.4)
			await _shot("2")
			w.global_position = Vector3(1.8, 0.2, 9.5)
			w.face_towards(Vector3(-3.4, 1.2, 16.0))
			await _wait(0.4)
			await _shot("3")
		"flat":
			w.global_position = Vector3(18.2, 0.2, 7.2)
			w.face_towards(Vector3(14.2, 1.0, 13.6))
			await _wait(0.4)
			await _shot("1")
			for socket: StringName in [&"arm_r", &"nose"]:
				world.body("p1").lose(socket, "ground:0.5,0.15,4.4")
			w.global_position = Vector3(2.6, 0.2, 3.8)
			w.face_towards(Vector3(-1.5, 0.6, 5.0))
			town.people.chat(3)
			await _wait(0.6)
			await _shot("2")
	quit()
