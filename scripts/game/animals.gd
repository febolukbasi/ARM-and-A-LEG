class_name Animals
extends Node3D
## A dog, a cat and some pigeons. Ordinary ones. They have simply got used to things.

const DIR := "res://assets/animals/%s.glb"
const CAT_SPOTS: Array = [[Vector3(-2.4, 1.05, 2.45), 0.4, "hats"], [Vector3(-11.6, 1.20, 13.55), 2.8, ""], [Vector3(17.2, 0.85, 11.6), 0.9, ""]]
const FLOCKS: Array = [[Vector3(80, 0.02, -19.5), 9, 2.6], [Vector3(-20, 0.16, 4.4), 5, 0.8], [Vector3(97, 0.02, -28), 6, 1.6]]

var town: Node3D
var walker: Walker
var _dog := Node3D.new()
var _legs: Array[Node3D] = []
var _head: Node3D
var _tail: Node3D
var _carry := Node3D.new()
var _cat := Node3D.new()
var _cat_head: Node3D
var _birds: Array[Dictionary] = []
var _time := 0.0
var _day := -1
var _happy := 0.0


static func piece(into: Node3D, name_: String, at := Vector3.ZERO) -> Node3D:
	var m := (load(DIR % name_) as PackedScene).instantiate() as Node3D
	for mesh: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i) as BaseMaterial3D
			if mat != null:
				mat.vertex_color_use_as_albedo = true
	into.add_child(m)
	m.position = at
	return m


func _ready() -> void:
	add_child(_dog)
	piece(_dog, "dog_body")
	_head = piece(_dog, "dog_head", Vector3(0, 0.72, 0.38))
	_tail = piece(_dog, "dog_tail", Vector3(0, 0.56, -0.34))
	for p: Array in [["dog_leg_front", Vector3(0.075, 0.46, 0.20)], ["dog_leg_front", Vector3(-0.075, 0.46, 0.20)], ["dog_leg_back", Vector3(0.072, 0.46, -0.24)], ["dog_leg_back", Vector3(-0.072, 0.46, -0.24)]]:
		_legs.append(piece(_dog, p[0], p[1]))
	_head.add_child(_carry)
	_carry.position = Vector3(0, -0.03, 0.17)
	TownBuilder._model(_carry, "hand", Vector3.ZERO, 0.20).rotation = Vector3(0, 0, PI / 2)
	Usable.make(_dog, Vector3(0, 0.45, 0.1), Vector3(0.6, 0.9, 1.0), "Pet the dog", func() -> void:
		_happy = 4.0
		Link.to_host("power", {"do": "pet"})
		Sounds.play("squelch_1", 1.7, -16)
		town.call("subtitle", ["The dog drops a hand at your feet. The hand pats the dog. You're not needed here.", "The dog looks at your leg with professional interest.", "Good dog. He leans on you. He's heavier than his circumstances."].pick_random()))
	add_child(_cat)
	piece(_cat, "cat_body")
	_cat_head = piece(_cat, "cat_head", Vector3(0, 0.215, 0.155))
	piece(_cat, "cat_tail", Vector3(0.05, 0.03, -0.20))
	Usable.make(_cat, Vector3(0, 0.15, 0), Vector3(0.5, 0.45, 0.6), "Stroke the cat", func() -> void:
		Link.to_host("power", {"do": "stroke"})
		town.call("subtitle", ["The cat permits it. Three strokes. You did four. It has written this down.", "The cat purrs at a frequency that settles your blood, and somebody's in the next room.", "The cat looks at your spare fingers, then at you, then at your spare fingers."].pick_random()))
	for f in FLOCKS.size():
		var flock: Array = FLOCKS[f]
		for i in int(flock[1]):
			var b := Node3D.new()
			add_child(b)
			piece(b, "pigeon_body")
			var l := piece(b, "pigeon_wing", Vector3(0.035, 0.118, 0))
			var r := piece(b, "pigeon_wing", Vector3(-0.035, 0.118, 0))
			r.scale.x = -1.0
			var a := i * 2.4
			var home := (flock[0] as Vector3) + Vector3(cos(a), 0, sin(a)) * (0.4 + sqrt(i) * 0.5) * Vector3(1, 0, clampf(flock[2], 0.4, 1.0))
			b.position = home
			b.rotation.y = i * 1.9
			_birds.append({"n": b, "l": l, "r": r, "home": home, "air": 0.0, "away": 0.0, "seed": i * 1.37 + f, "turn": i * 1.9})


## Along the front pavement and back, stopping to think at both ends and in front of the diner.
static func dog_at(clock: float) -> Vector3:
	var t := fposmod(clock, 96.0)
	var x := 0.0
	if t < 8.0: x = -26.0
	elif t < 30.0: x = lerpf(-26.0, -8.2, (t - 8.0) / 22.0)
	elif t < 42.0: x = -8.2
	elif t < 72.0: x = lerpf(-8.2, 20.5, (t - 42.0) / 30.0)
	elif t < 78.0: x = 20.5
	else: x = lerpf(20.5, -26.0, (t - 78.0) / 18.0)
	return Vector3(x, 0.15, 5.15)


func _process(delta: float) -> void:
	_time += delta
	_happy = maxf(0.0, _happy - delta)
	var here := walker.global_position
	_dog.visible = here.distance_to(_dog.position) < 50.0
	if _dog.visible:
		var at := dog_at(World.clock)
		var next := dog_at(World.clock + 0.2)
		var pace := at.distance_to(next) / 0.2
		var stay := here.distance_to(_dog.position) < 1.7 or _happy > 0.0
		if not stay:
			_dog.position = _dog.position.lerp(at, 1.0 - exp(-1.6 * delta)) if _dog.position.distance_to(at) < 12.0 else at
			if pace > 0.05:
				_dog.rotation.y = lerp_angle(_dog.rotation.y, PI / 2 if next.x > at.x else -PI / 2, 1.0 - exp(-5.0 * delta))
		else:
			pace = 0.0
		var swing := clampf(pace, 0.0, 1.6) * 0.34
		var beat := _time * (5.0 + pace * 2.4)
		for i in 4:
			_legs[i].rotation.x = sin(beat + (0.0 if i in [0, 3] else PI)) * swing
		var wag := 0.35 + (0.5 if stay else 0.0)
		_tail.rotation = Vector3(0, sin(_time * (16.0 if stay else 6.0)) * wag, 0)
		var look := 0.0
		if stay:
			var d := _dog.to_local(here)
			look = clampf(atan2(d.x, d.z), -1.1, 1.1)
		_head.rotation = Vector3(-0.25 if stay else 0.08 + 0.04 * sin(beat), lerp_angle(_head.rotation.y, look, 1.0 - exp(-6.0 * delta)), 0)
		_carry.visible = _happy <= 0.0
	if World.day != _day:                                                    # a different warm place every day
		_day = World.day
		var s: Array = CAT_SPOTS[_day % CAT_SPOTS.size()]
		_cat.position = (s[0] as Vector3) + (Shops.HAT_ROOM if s[2] == "hats" else Vector3.ZERO)
		_cat.rotation.y = s[1]
	_cat.visible = here.distance_to(_cat.position) < 14.0
	_cat.scale = Vector3(1, 1.0 + 0.012 * sin(_time * 1.7), 1)
	_cat_head.rotation = Vector3(0.05 * sin(_time * 0.5), 0.35 * sin(_time * 0.23), 0)
	var car: Vector3 = (town.get("car") as Node3D).global_position
	for b in _birds:
		var n: Node3D = b["n"]
		var home: Vector3 = b["home"]
		n.visible = here.distance_to(home) < 42.0
		if not n.visible:
			continue
		if b["away"] <= 0.0 and (here.distance_to(n.position) < 2.4 or car.distance_to(n.position) < 4.5 or Weather.TEETH == World.flag("weather")):
			b["away"] = 6.0 + fposmod(b["seed"] as float, 3.0)
			if here.distance_to(n.position) < 2.6 and randf() < 0.35:
				Sounds.play("card", randf_range(0.6, 0.8), -10)
		b["away"] = (b["away"] as float) - delta
		if b["away"] > 0.0 and here.distance_to(home) < 3.4:
			b["away"] = maxf(b["away"], 1.5)
		b["air"] = lerpf(b["air"], 1.0 if b["away"] > 0.8 else 0.0, 1.0 - exp(-2.0 * delta))
		var air: float = b["air"]
		var s: float = b["seed"]
		if air > 0.02:
			var a := _time * 1.3 + s
			var goal := home + Vector3(cos(a) * 5.0, 5.5 + sin(s * 3.0) * 1.2, sin(a) * 4.0) * air
			var d := goal - n.position
			n.position = goal
			if Vector2(d.x, d.z).length() > 0.001:
				n.rotation = Vector3(-0.2 * air, atan2(d.x, d.z), 0)
			var flap := sin(_time * 24.0 + s) * 0.9 * air
			(b["l"] as Node3D).rotation = Vector3(0, 0, flap)
			(b["r"] as Node3D).rotation = Vector3(0, 0, -flap)
		else:                                                                  # walk, stop, peck, regret
			var step := floorf(_time * 0.6 + s * 5.0)
			n.position = n.position.lerp(home + Vector3(sin(step * 12.9 + s) * 0.35, 0, cos(step * 7.7 + s) * 0.35), 1.0 - exp(-2.0 * delta))
			var peck := maxf(0.0, sin(_time * 5.0 + s * 9.0)) if fposmod(step + s, 3.0) < 1.2 else 0.0
			n.rotation = Vector3(peck * 0.75, lerp_angle(n.rotation.y, sin(step * 3.3 + s) * 3.0, 1.0 - exp(-3.0 * delta)), 0)
			(b["l"] as Node3D).rotation = Vector3(0.45, 1.35, -1.25)            # folded
			(b["r"] as Node3D).rotation = Vector3(0.45, -1.35, 1.25)
