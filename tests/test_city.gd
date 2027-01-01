extends SceneTree
## The new shops, Vein Alley, the Meat Train, the weather and the animals; on foot, with real collisions.
## godot --headless --fixed-fps 60 --path . -s tests/test_city.gd [-- feet|use|train|car]

var _checks := 0
var _failures := 0
var town: Node
var link: Node
var world: Node
var w: CharacterBody3D
var ways: GDScript


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _wait(seconds: float) -> void:
	for i in int(seconds * 60):
		await physics_frame


## Holds W and looks where it's going. Nothing else. No step may be longer than a step.
func _walk(what: String, to: Vector3) -> void:
	var last := w.global_position
	var leap := 0.0
	for i in 60 * 70:
		var d := to - w.global_position
		if Vector2(d.x, d.z).length() < 0.8:
			break
		if i % 6 == 0:
			var step: Vector3 = ways.next(w.global_position, to)
			w.face_towards(Vector3(step.x, w.global_position.y + 1.4, step.z))
		Input.action_press("forward")
		await physics_frame
		leap = maxf(leap, last.distance_to(w.global_position))
		last = w.global_position
	Input.action_release("forward")
	var off := to - w.global_position
	var there := Vector2(off.x, off.z).length() < 0.9
	check(there and w.global_position.y > -0.5, "walk to %s, stopped at %s" % [what, w.global_position])
	check(leap < 0.5, "no teleporting on the way to %s (%.2f m in one frame)" % [what, leap])
	if not there:
		_go(to + Vector3(0, 0.1, 0))


func _go(at: Vector3) -> void:
	w.global_position = at
	w.velocity = Vector3.ZERO
	town.host.where["p1"] = at


func _ask(d: Dictionary) -> void:
	town.host.where["p1"] = w.global_position
	link.to_host("power", d)


func _run() -> void:
	link = root.get_node("Link")
	world = root.get_node("World")
	link.solo()
	world.reset()
	world.hands_played = 1
	ways = load("res://scripts/core/ways.gd")
	town = (load("res://scenes/town.tscn") as PackedScene).instantiate()
	root.add_child(town)
	await _wait(0.5)
	w = town.walker
	var args := OS.get_cmdline_user_args()
	for part: String in ["feet", "use", "train", "car"]:
		if args.is_empty() or part in args:
			await call("_" + part)
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures else 0)


func _feet() -> void:
	_go(Vector3(0, 0.2, 3.0))
	for s: Array in [["teeth and lamps", Vector3(-31, 0.2, -8.6)], ["the laundry", Vector3(-21.4, 0.2, -8.2)], ["Moi", Vector3(-11.6, 0.2, -8.2)], ["the pawnshop", Vector3(-1.2, 0.2, -8.4)], ["Doctor Oops", Vector3(17.2, 0.2, -8.2)], ["the eels", Vector3(28.9, 0.2, -8.4)], ["the lost limb office", Vector3(8.6, 0.2, -8.6)], ["out again", Vector3(4, 0.2, -4.0)], ["into the alley", Vector3(24.3, 0.2, -20)], ["the back street", Vector3(18, 0.2, -52)],
		["the front street through the alley", Vector3(28, 0.2, 3.5)], ["the square", Vector3(79, 0.2, -8)], ["the hat shop", Vector3(76, 0.2, 7.9)], ["the spa", Vector3(86, 0.2, 9.0)], ["the butcher", Vector3(93, 0.2, 9.4)], ["the casino", Vector3(0, 0.2, 9.0)]]:
		await _walk(s[0], s[1])
	for shop: String in ways.ACROSS:
		var mid: float = ways.ACROSS[shop][0] + ways.ACROSS[shop][1] * 0.5
		check(ways.room(Vector3(mid, 0.2, -9)) == shop, shop + " is its own room")
	# a pane you can see through, but not walk through
	for eye: Array in [["hats", Vector3(74.67, 1.6, 5.0), Vector3(74.67, 1.6, 8.0)], ["lost", Vector3(12.1, 1.6, -5.0), Vector3(12.1, 1.6, -8.0)], ["diner", Vector3(-13.1, 1.6, 5.0), Vector3(-13.1, 1.6, 7.0)]]:
		var hit: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye[1], eye[2]))
		check(not hit.is_empty(), eye[0] + " has glass in the window")
		if not hit.is_empty():
			var m := ((hit["collider"] as Node).find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
			check(m != null and m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, eye[0] + " window is see-through")


func _use() -> void:
	var shops: GDScript = load("res://scripts/game/shops.gd")
	var catalog: GDScript = load("res://scripts/core/part_catalog.gd")
	var sky: GDScript = load("res://scripts/game/weather.gd")
	_go(shops.HAT_ROOM + Vector3(-2, 0.05, -1.8))
	await _wait(0.2)
	_ask({"do": "hat", "n": 1})
	check(world.flag("hat_p1") == 1, "a bowler can be worn")
	_ask({"do": "hat", "n": 1})
	check(world.flag("hat_p1") == 0, "and put back")
	_ask({"do": "hat", "n": 2})
	await _wait(0.4)
	_go(Vector3(0, 0.2, 3))
	_ask({"do": "hat", "n": 3})
	check(world.flag("hat_p1") == 2, "no hats by post")
	_go(shops.SPA + Vector3(-1.4, 0.05, -1.0))
	town.night.fever["p1"] = 60.0
	var id: int = world.body("p1").part_in(&"hand_l")
	world.ledger.part(id)["hold"] = 0.5
	_ask({"do": "soak"})
	check(town.night.fever["p1"] == 0.0 and absf(world.ledger.part(id)["hold"] - 0.65) < 0.001, "the bath cools and tightens")
	town.night.fever["p1"] = 60.0
	_ask({"do": "soak"})
	check(town.night.fever["p1"] == 60.0, "once a day")
	town.night.fever["p1"] = 0.0
	_go(shops.BUTCHER + Vector3(0.7, 0.05, 0.6))
	for old: int in world.bag("p1"):
		world.ledger.move(old, "city")
	_ask({"do": "weigh"})
	check(world.bag("p1").is_empty(), "nothing for nothing")
	for i in 3:
		world.ledger.create("plain_ear", "roland", "bag:p1")
	_ask({"do": "weigh"})
	var bag: Array = world.bag("p1")
	check(bag.size() == 1 and catalog.value(world.ledger.kind_of(bag[0])) > catalog.value("plain_ear"), "three small make one large")
	for roll: Array in [[0.1, 0], [0.5, 1], [0.7, 2], [0.95, 3]]:
		town.weather.pick(roll[0])
		check(world.flag("weather") == roll[1], "weather %d" % roll[1])
		await _wait(0.5)
	_go(town.weather.HAIL_SPOTS[1])
	var before: int = world.bag("p1").size()
	_ask({"do": "scoop", "i": 1})
	_ask({"do": "scoop", "i": 1})
	check(world.bag("p1").size() == before + 1, "one handful of teeth per heap")
	town.weather.pick(0.1)
	_ask({"do": "scoop", "i": 1})
	check(world.bag("p1").size() == before + 1, "no teeth in ordinary rain")
	check(sky.daylight(450.0) > 0.95 and sky.daylight(10.0) < 0.05, "there is a day and a night")
	_ask({"do": "pet"})
	check(world.flag("dog_p1") == world.day, "the dog remembers")
	world.body("p1").lose(&"ear_l", "ground:%.2f,%.2f,%.2f" % [w.global_position.x, w.global_position.y, w.global_position.z])
	town.story.powers._fetch("p1")
	check(world.bag("p1").any(func(i: int) -> bool: return world.ledger.part(i)["owner"] == "p1"), "the dog brings an ear back")


func _train() -> void:
	var r: Node = town.railway
	for c in 80:
		var t: Vector2 = r.timetable(float(c))
		check(t.x >= 0.0 and t.x <= 1.0, "timetable")
	_go(Vector3(r.CENTRAL, 0.1, -57.0))
	await _wait(0.3)
	await _walk("the lift", Vector3(r.CENTRAL, 0.1, -60.4))
	r._go(0)
	await _wait(7.2)
	check(absf(w.global_position.y - r.DECK) < 0.4 and not w.frozen, "the lift goes up: y %.2f" % w.global_position.y)
	await _walk("the platform edge", Vector3(r.CENTRAL, 14, -69.9))
	check(w.global_position.y > 13.0, "the platform holds: y %.2f" % w.global_position.y)
	world.clock = 2.0
	await _wait(0.1)
	r._board()
	check(r.riding, "you can board")
	for i in 60 * 45:
		if not r.riding:
			break
		await physics_frame
	check(not r.riding and absf(w.global_position.x - r.HALT) < 2.0 and w.global_position.y > 13.0, "you get off at Elbow Lane: %s" % w.global_position)
	r._call_to(1, 1.0)
	await _wait(7.0)
	await _walk("the lift down", Vector3(r.HALT, 14, -57.4))
	r._go(1)
	await _wait(7.5)
	check(w.global_position.y < 0.8, "and down: y %.2f" % w.global_position.y)
	await _walk("the back street", Vector3(r.HALT, 0.2, -52.0))


func _car() -> void:
	var car: Node = town.car
	_go(car.global_position + Vector3(0, 0.1, 2))
	link.to_host("car", {"do": "in"})
	await _wait(0.3)
	check(car.mine, "in the car")
	print("car starts at ", car.global_position)
	var route: Array[Vector3] = [Vector3(38, 0, 0), Vector3(41.5, 0, -20), Vector3(47, 0, -27), Vector3(62, 0, -27), Vector3(68, 0, -18)]
	var at := 0
	var still := 0.0
	var back := 0.0
	var was: Vector3 = car.global_position
	for i in 60 * 80:
		if at >= route.size():
			break
		var to: Vector3 = route[at] - car.global_position
		to.y = 0
		if to.length() < 3.5:
			at += 1
			continue
		var f: Vector3 = car.global_basis.z
		var a := wrapf(atan2(f.x, f.z) - atan2(to.x, to.z), -PI, PI)
		for k: String in ["left", "right", "forward", "back"]:
			Input.action_release(k)
		if back > 0.0:
			back -= 1.0 / 60.0
			Input.action_press("back")
			Input.action_press("left" if a > 0.0 else "right")
		else:
			if absf(a) > 0.08:
				Input.action_press("right" if a > 0.0 else "left")
			if car.speed < 5.0:
				Input.action_press("forward")
			still += 1.0 / 60.0
			if was.distance_to(car.global_position) > 0.5:               # by distance: bouncing off a lamp post isn't driving
				was = car.global_position
				still = 0.0
			if still > 1.0:
				still = 0.0
				back = 1.2
		await physics_frame
	for k: String in ["left", "right", "forward", "back"]:
		Input.action_release(k)
	check(at >= route.size(), "the car reaches the square: waypoint %d, now %s" % [at, car.global_position])
	link.to_host("car", {"do": "out"})
