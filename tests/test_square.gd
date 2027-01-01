extends SceneTree
## Walks from the block to every place in Marrow Square and back, with real collisions, following Ways.next().
## godot --headless --fixed-fps 60 --path . -s tests/test_square.gd

var _checks := 0
var _failures := 0


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("Link").solo()
	var world := root.get_node("World")
	world.reset()
	world.hands_played = 1
	var town: Node = (load("res://scenes/town.tscn") as PackedScene).instantiate()
	root.add_child(town)
	for i in 30:
		await process_frame
	var ways: GDScript = load("res://scripts/core/ways.gd")
	var w: CharacterBody3D = town.walker
	var start := Vector3(0, 0.2, 3.5)
	for stop: Array in [["the market gate", Vector3(79, 0.2, -38)], ["the market", Vector3(79, 0.2, -50)], ["the market gate again", Vector3(79, 0.2, -38)], ["the harbour", Vector3(101, 0.2, -18)], ["the chapel altar", Vector3(66, 0.2, 14.5)], ["the butcher", Vector3(93, 0.2, 3.5)], ["the block again", start]]:
		var to: Vector3 = stop[1]
		var arrived := false
		for i in 60 * 80:
			var d := to - w.global_position
			if Vector2(d.x, d.z).length() < 0.8:
				arrived = true
				break
			if i % 6 == 0:
				var step: Vector3 = ways.next(w.global_position, to)
				w.face_towards(Vector3(step.x, w.global_position.y + 1.4, step.z))
			Input.action_press("forward")
			await process_frame
		Input.action_release("forward")
		check(arrived, "walk to %s, stopped at %s" % [stop[0], w.global_position])
		check(w.global_position.y > -0.5, "still above ground at " + str(stop[0]))
		if not arrived:
			w.global_position = to
	var talk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/talk.json"))
	for id: String in ["moira", "patella", "hogg", "docker"]:
		check(talk.has(id), id + " has something to say")
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures else 0)
