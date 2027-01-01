class_name Interiors
extends RefCounted
## What is inside the buildings. TownBuilder makes the walls; this makes them somebody's.
## Every room is one node named "room_<name>", so the town can switch it off when nobody can see it.

const DOWN := Vector3(0, -1, 0)


static func _open(into: Node3D, name_: String) -> Node3D:
	var n := Node3D.new()
	n.name = "room_" + name_
	into.add_child(n)
	return n


static func casino(town: Node3D, at: Vector3) -> void:
	var into := _open(town, "casino")
	var size := Vector3(11.6, 3.5, 10.8)
	Dressing.trim(into, at, size, 0.0, 1.9)
	Dressing.beams(into, at, size, 4)
	for s: float in [-1.0, 1.0]:                                             # ribs along the walls: the House is alive, and does not hide it
		for i in 5:
			var z: float = [-4.5, -2.85, 1.05, 2.55, 4.3][i] if s < 0.0 else [-4.5, -0.95, 0.78, 2.45, 4.3][i]
			BackRoom.tube(into, 0.05, 0.085, 3.2, at + Vector3(s * 5.70, 1.6, z), Dressing.mat("bone"), 10)
			var arc := BackRoom.tube(into, 0.04, 0.05, 0.9, at + Vector3(s * 5.38, 3.30, z), Dressing.mat("bone"), 10)
			arc.rotation.z = s * 1.05
	for i in 4:
		if i != 1 and i != 2:
			Dressing.sconce(into, at + Vector3(-5.74, 1.75, [-4.1, 0.0, 0.0, 2.95][i]), PI / 2, Color(1.0, 0.45, 0.30), true)
		if i > 0:
			Dressing.sconce(into, at + Vector3(5.74, 1.75, [0.0, -1.35, 0.35, 2.05][i]), -PI / 2, Color(1.0, 0.45, 0.30), i % 2 == 1)
	# back bar: three shelves, a neon and a tap for something red
	for k in 3:
		var y := 1.25 + k * 0.45
		BackRoom.box(into, Vector3(0.24, 0.035, 3.6), at + Vector3(-5.60, y, -0.9), Dressing.mat("wood"))
		Dressing.bottles(into, at + Vector3(-5.60, y + 0.02, -0.9), 3.4, PI / 2, 40 + k, 0.36)
	BackRoom.box(into, Vector3(0.05, 1.5, 3.8), at + Vector3(-5.74, 1.9, -0.9), Dressing.mat("black"))
	for s: float in [-1.0, 1.0]:
		BackRoom.box(into, Vector3(0.30, 1.75, 0.09), at + Vector3(-5.60, 1.95, -0.9 + s * 1.86), Dressing.mat("gold"))
	Signs.put(into, "neon_bar", at + Vector3(-5.62, 2.66, -0.9), 0.95, PI / 2)
	BackRoom.bulb(into, at + Vector3(-5.0, 2.45, -0.9), Color(1.0, 0.62, 0.22), 1.6, 3.6)
	for i in 4:
		Dressing.stool(into, at + Vector3(-3.85, 0, -2.4 + i * 1.05))
	for i in 3:
		BackRoom.tube(into, 0.018, 0.018, 0.30, at + Vector3(-4.72, 1.22, 0.65 + i * 0.12), Dressing.mat("gold"), 8)
		BackRoom.box(into, Vector3(0.05, 0.13, 0.04), at + Vector3(-4.72, 1.42, 0.65 + i * 0.12), Dressing.mat(["red", "black", "bone"][i]))
	# the cashier's cage, and the shelf behind it
	var cage := at + Vector3(2.65, 0, 4.45)
	TownBuilder.solid(into, Vector3(2.7, 1.05, 0.30), cage + Vector3(0, 0.52, 0), Dressing.mat("dark"))
	BackRoom.box(into, Vector3(2.8, 0.05, 0.48), cage + Vector3(0, 1.07, 0), Dressing.mat("gold"))
	for i in 15:
		if i not in [6, 7, 8]:
			BackRoom.tube(into, 0.012, 0.012, 1.45, cage + Vector3(-1.33 + i * 0.19, 1.82, 0), Dressing.mat("gold"), 6)
	for y: float in [1.5, 2.55]:
		BackRoom.box(into, Vector3(2.75, 0.04, 0.04), cage + Vector3(0, y, 0), Dressing.mat("gold"))
	for s: float in [-1.0, 1.0]:
		TownBuilder.solid(into, Vector3(0.10, 2.6, 0.95), cage + Vector3(s * 1.36, 1.3, 0.45), Dressing.mat("dark"))
	for k in 2:
		BackRoom.box(into, Vector3(2.6, 0.04, 0.26), cage + Vector3(0, 1.38 + k * 0.55, 0.78), Dressing.mat("wood"))
	var stock: Array = ["kidney", "eye_blue", "ear", "", "brain_grey", "nose_hook", "liver", "tongue_long"]
	for i in 8:
		if stock[i] != "":
			Dressing.jar(into, stock[i], cage + Vector3(-1.05 + (i % 4) * 0.68, 1.40 + (i / 4) * 0.55, 0.78))
	var spot := cage + Vector3(-1.05 + 3 * 0.68, 1.40, 0.78)                    # your own heart, one empty hand's width from the others
	var heart := Dressing.jar(into, "heart", spot, 0.13, 0.32, Color(1.0, 0.45, 0.45, 0.22))
	heart.add_to_group("your_heart")
	BackRoom.bulb(into, spot + Vector3(-0.05, 0.25, -0.30), Color(1.0, 0.25, 0.20), 1.5, 1.7)
	Signs.put(into, "label_tag", spot + Vector3(0.0, -0.09, -0.15), 0.22, PI, 0.06, 0.004)
	_upstairs(town)
	# stage: footlights, music stands with nobody's music, two small tables
	var lights := PackedVector3Array()
	for i in 9:
		lights.append(at + Vector3(2.75, 0.34, -4.2 + i * 0.25))
	Signs.bulbs(into, lights, Color(1.0, 0.70, 0.35), 0.035)
	Signs.put(into, "neon_lungciano", at + Vector3(5.60, 2.78, -3.2), 2.1, -PI / 2)
	for i in 2:
		var p := at + Vector3(4.6 + i * 0.3, 0.3, -4.25 + i * 2.1)
		BackRoom.tube(into, 0.012, 0.012, 1.0, p + Vector3(0, 0.5, 0), Dressing.mat("iron"), 6)
		BackRoom.box(into, Vector3(0.40, 0.28, 0.02), p + Vector3(0, 1.05, 0), Dressing.mat("iron")).rotation = Vector3(-0.4, 0.6, 0)
		BackRoom.box(into, Vector3(0.30, 0.22, 0.02), p + Vector3(-0.01, 1.07, 0.02), Dressing.mat("paper")).rotation = Vector3(-0.4, 0.6, 0.05)
	for p: Vector3 in [Vector3(1.7, 0, -3.9), Vector3(-1.9, 0, -4.3)]:
		TownBuilder._table(into, at + p, 0.34)
		Dressing.chair(into, at + p + Vector3(-0.62, 0, 0.1), PI / 2 + 0.2, "red")
		BackRoom.tube(into, 0.035, 0.03, 0.10, at + p + Vector3(0.1, 0.81, -0.08), Dressing.glass(Color(0.7, 0.35, 0.1, 0.6)), 12)
		BackRoom.tube(into, 0.05, 0.03, 0.07, at + p + Vector3(-0.08, 0.80, 0.10), Dressing.glow(Color(1.0, 0.35, 0.12), 1.4), 12)
	Signs.put(into, "founders", at + Vector3(1.75, 1.75, -5.24), 0.62)
	Signs.framed(into, "p_lungciano", at + Vector3(-1.75, 1.85, -5.24), 0.62, 0.0, 0.03)
	Signs.put(into, "neon_exit", at + Vector3(0, 2.78, -5.20), 0.52)
	for i in 3:                                                             # a hand in the wall. It waves if you look away.
		var hand := TownBuilder._model(into, ["hand_old", "hand_dark", "hand_big"][i], at + Vector3(2.6 + i * 0.75, 1.55 + 0.2 * sin(i * 2.0), -5.17), 0.20)
		hand.rotation = Vector3(PI / 2, 0, sin(i * 3.0) * 0.4)
	Dressing.litter(into, at + Vector3(0, 0, -0.5), Vector2(10, 9), 34, 5)
	Dressing.gather(into)


## Behind the rope: a tongue of carpet up to the top floor. "shut" is what goes away when the rope comes down.
static func _upstairs(town: Node3D) -> void:
	var shut := Node3D.new()
	shut.name = "stairs_shut"
	town.add_child(shut)
	for i in 13:                                                              # a curtain, not quite closed
		if i != 6:
			BackRoom.tube(shut, 0.055, 0.065, 3.3, Vector3(-0.78 + i * 0.105, 1.8, 16.72 + 0.03 * sin(i * 2.4)), Dressing.mat("velvet"), 10)
	BackRoom.box(shut, Vector3(0.09, 3.0, 0.02), Vector3(-0.15, 1.7, 16.8), Dressing.glow(Color(1.0, 0.55, 0.25), 1.2))
	TownBuilder.solid(shut, Vector3(1.3, 3.0, 0.1), Vector3(-0.15, 1.65, 16.85), Dressing.mat("dark")).get_child(0).visible = false
	for s: float in [-0.62, 0.62]:
		BackRoom.tube(shut, 0.022, 0.022, 0.95, Vector3(-0.15 + s, 0.63, 15.7), Dressing.mat("gold"), 10)
		BackRoom.tube(shut, 0.05, 0.05, 0.05, Vector3(-0.15 + s, 1.12, 15.7), Dressing.mat("gold"), 12)
		BackRoom.tube(shut, 0.12, 0.14, 0.03, Vector3(-0.15 + s, 0.17, 15.7), Dressing.mat("gold"), 16)
	for i in 8:
		var u := (i + 0.5) / 8.0 * 2.0 - 1.0
		BackRoom.tube(shut, 0.024, 0.024, 0.18, Vector3(-0.15 + u * 0.60, 0.81 + u * u * 0.22, 15.7), Dressing.mat("velvet"), 8).rotation.z = -PI / 2 + u * 0.62
	var n := Node3D.new()
	n.name = "top_floor"
	town.add_child(n)
	# the tongue
	var foot := Vector3(-0.15, 0.13, 16.3)
	var top := Vector3(-0.15, 4.4, 26.0)
	var ramp := TownBuilder.solid(n, Vector3(1.3, 0.2, foot.distance_to(top)), Vector3.ZERO, Dressing.mat("velvet"))
	ramp.look_at_from_position((foot + top) * 0.5, top)
	ramp.position -= ramp.basis.y * 0.1
	for i in 26:                                                              # ridges, so it can taste who's coming
		var p := foot.lerp(top, (i + 0.5) / 26.0)
		BackRoom.tube(n, 0.02, 0.02, 1.2, p, Dressing.mat("red"), 8).rotation.z = PI / 2
	var gum := TownBuilder.inside(0, Color(0.38, 0.07, 0.10), Color(0.20, 0.03, 0.06), 0.6)
	for s: float in [-1.0, 1.0]:
		TownBuilder.solid(n, Vector3(0.2, 9.0, 9.3), Vector3(-0.15 + s * 0.75, 3.9, 21.35), gum)
	TownBuilder.solid(n, Vector3(1.7, 0.2, 10.8), Vector3(-0.15, 5.9, 21.0), gum).rotation.x = -0.41
	for i in 5:
		BackRoom.bulb(n, foot.lerp(top, (i + 0.5) / 5.0) + Vector3(0, 1.9, 0), Color(1.0, 0.45, 0.28), 1.3, 4.5)
	for s: float in [-1.0, 1.0]:                                              # lips, and what goes behind them
		for i in 4:
			TownBuilder._model(n, "tooth_gold" if i == 1 else "tooth", Vector3(-0.15 + s * (0.18 + i * 0.13), 7.15 - i * 0.06, 26.05), 0.42).rotation.z = PI
	# the top floor
	var at := Vector3(0, 4.4, 32.0)
	var size := Vector3(11.0, 4.2, 12.0)
	TownBuilder.room(n, at, size, -0.15, 1.4, gum, TownBuilder.inside(2, Color(0.16, 0.03, 0.05), Color(0.30, 0.20, 0.08), 0.4), gum)
	Dressing.trim(n, at, size, -0.15, 1.4)
	Dressing.beams(n, at, size, 5)
	for s: float in [-1.0, 1.0]:
		for i in 6:
			BackRoom.tube(n, 0.06, 0.11, 4.0, at + Vector3(s * 5.4, 2.0, -5.2 + i * 2.05), Dressing.mat("bone"), 12)
			BackRoom.tube(n, 0.05, 0.06, 1.5, at + Vector3(s * 4.85, 3.9, -5.2 + i * 2.05), Dressing.mat("bone"), 10).rotation.z = s * 1.1
	var front := MultiMesh.new()                                              # eleven thousand drawers, the ones you can see
	front.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.17, 0.26)
	box.material = Dressing.mat("wood")
	front.mesh = box
	front.instance_count = 36 * 20 * 2
	var knobs := MultiMesh.new()
	knobs.transform_format = MultiMesh.TRANSFORM_3D
	var knob := SphereMesh.new()
	knob.radius = 0.016
	knob.height = 0.032
	knob.radial_segments = 8
	knob.rings = 4
	knob.material = Dressing.mat("gold")
	knobs.mesh = knob
	knobs.instance_count = front.instance_count
	for i in front.instance_count:
		var s := 1.0 if i % 2 else -1.0
		var k := i / 2
		var p := at + Vector3(s * (5.46 - 0.05 * float(k % 11 == 0) - 0.14 * float(k % 97 == 5)), 0.28 + (k / 36) * 0.19, -5.1 + (k % 36) * 0.29)
		front.set_instance_transform(i, Transform3D(Basis(), p))
		knobs.set_instance_transform(i, Transform3D(Basis(), p - Vector3(s * 0.035, 0, 0)))
	for m: MultiMesh in [front, knobs]:
		var show := MultiMeshInstance3D.new()
		show.multimesh = m
		n.add_child(show)
	# the chair, and the face it belongs to
	var throne := at + Vector3(0, 0, 4.9)
	TownBuilder.solid(n, Vector3(1.0, 0.5, 0.9), throne + Vector3(0, 0.25, 0), Dressing.mat("velvet"))
	TownBuilder.solid(n, Vector3(1.1, 1.9, 0.25), throne + Vector3(0, 0.95, 0.5), Dressing.mat("velvet"))
	TownBuilder._model(n, "ribcage", throne + Vector3(0, 1.35, 0.42), 1.0).rotation.y = PI
	for s: float in [-1.0, 1.0]:
		TownBuilder._model(n, "arm" if s > 0 else "arm_dark", throne + Vector3(s * 0.62, 0.62, -0.05), 0.85).rotation = Vector3(PI / 2, 0, 0)
		TownBuilder._model(n, "leg_full", throne + Vector3(s * 0.45, 0.22, -0.35), 0.5)
		TownBuilder._model(n, "hand_big" if s > 0 else "hand_old", throne + Vector3(s * 0.5, 2.1, 0.5), 0.4)
		var eye := TownBuilder._model(n, "eye_amber", at + Vector3(s * 1.5, 3.0, 5.75), 0.95)
		eye.rotation.y = PI
		eye.add_to_group("house_eye")
		BackRoom.bulb(n, at + Vector3(s * 1.5, 3.0, 4.7), Color(1.0, 0.62, 0.25), 1.6, 4.0)
	for i in 13:
		var u := i / 6.0 - 1.0
		TownBuilder._model(n, "tooth" if i % 4 else "tooth_gold", at + Vector3(u * 1.7, 2.55 - 0.45 * (1.0 - u * u), 5.8), 0.30)
	TownBuilder._model(n, "skull", throne + Vector3(0, 2.15, 0.5), 0.34).rotation.y = PI
	var heart := Dressing.jar(n, "heart", at + Vector3(2.4, 0.95, 3.6), 0.16, 0.38, Color(1.0, 0.45, 0.45, 0.22))
	heart.add_to_group("your_heart")
	TownBuilder._table(n, at + Vector3(2.4, 0, 3.6), 0.34)
	Dressing.chair(n, Vector3(1.5, 4.4, 34.8), 3.4, "red")
	BackRoom.bulb(n, at + Vector3(2.4, 1.3, 3.3), Color(1.0, 0.25, 0.20), 2.0, 3.0)
	BackRoom.bulb(n, at + Vector3(0, 3.4, -2.5), Color(1.0, 0.55, 0.32), 3.0, 8.0)
	BackRoom.bulb(n, at + Vector3(0, 3.4, 2.5), Color(1.0, 0.45, 0.30), 2.6, 7.0)


static func diner(town: Node3D, at: Vector3) -> void:
	var into := _open(town, "diner")
	var size := Vector3(10.4, 3.2, 10.8)
	Dressing.trim(into, at, size, 2.1, 1.1, "wood")
	for s: float in [-1.0, 1.0]:                                              # half-tiled walls, easy to hose down
		BackRoom.box(into, Vector3(0.03, 1.15, 10.7), at + Vector3(s * 5.17, 0.72, 0), Dressing.mat("enamel"))
		BackRoom.box(into, Vector3(0.05, 0.06, 10.7), at + Vector3(s * 5.16, 1.32, 0), Dressing.mat("red"))
	BackRoom.box(into, Vector3(10.4, 2.2, 0.03), at + Vector3(0, 1.1, 5.37), Dressing.mat("enamel"))
	var grid := PackedVector3Array()
	var sizes := PackedVector3Array()
	for i in 26:
		grid.append(at + Vector3(-5.1 + i * 0.4, 1.1, 5.352))
		sizes.append(Vector3(0.012, 2.2, 0.01))
	for i in 7:
		grid.append(at + Vector3(0, 0.2 + i * 0.3, 5.352))
		sizes.append(Vector3(10.4, 0.012, 0.01))
	var line := BoxMesh.new()
	line.material = Dressing.mat("iron")
	Dressing.many(into, line, grid, sizes)
	# kitchen: extractor, pass shelf, pots, knives, a drain with opinions
	BackRoom.box(into, Vector3(3.2, 0.35, 0.8), at + Vector3(-2.2, 2.30, 4.85), Dressing.mat("tin"))
	BackRoom.box(into, Vector3(0.6, 0.8, 0.5), at + Vector3(-2.2, 2.85, 4.95), Dressing.mat("tin"))
	BackRoom.box(into, Vector3(2.2, 0.04, 0.35), at + Vector3(1.2, 1.55, 5.15), Dressing.mat("tin"))
	Dressing.bottles(into, at + Vector3(1.2, 1.57, 5.15), 2.0, 0.0, 61, 0.30)
	for i in 5:
		BackRoom.tube(into, 0.10 - i * 0.008, 0.10 - i * 0.008, 0.02, at + Vector3(0.7, 0.92 + i * 0.022, 4.95), Dressing.mat("china"), 20)
		BackRoom.box(into, Vector3(0.035, 0.24 - i * 0.02, 0.004), at + Vector3(-0.2 + i * 0.09, 1.62, 5.33), Dressing.mat("tin"))
		BackRoom.box(into, Vector3(0.03, 0.11, 0.02), at + Vector3(-0.2 + i * 0.09, 1.80, 5.33), Dressing.mat("dark"))
	BackRoom.box(into, Vector3(0.62, 0.05, 0.42), at + Vector3(0.0, 0.93, 4.9), Dressing.mat("pine"))
	TownBuilder._model(into, "foot_three", at + Vector3(0.0, 1.03, 4.9), 0.26)
	BackRoom.box(into, Vector3(0.18, 0.11, 0.006), at + Vector3(0.26, 1.03, 4.8), Dressing.mat("tin")).rotation.z = 0.3
	Dressing.pipe(into, [at + Vector3(-4.9, 0.2, 5.25), at + Vector3(-4.9, 2.75, 5.25), at + Vector3(4.9, 2.75, 5.25), at + Vector3(4.9, 2.75, -4.9)], 0.04)
	# counter: stools, sauce, bell, the till (an open mouth)
	for i in 5:
		Dressing.stool(into, at + Vector3(-4.1 + i * 1.15, 0, 1.45))
	for i in 3:
		var p := at + Vector3(-3.6 + i * 1.7, 1.05, 2.05)
		BackRoom.tube(into, 0.028, 0.034, 0.16, p + Vector3(0, 0.08, 0), Dressing.mat("red"), 12)
		BackRoom.tube(into, 0.005, 0.018, 0.05, p + Vector3(0, 0.185, 0), Dressing.mat("red"), 8)
		BackRoom.tube(into, 0.028, 0.034, 0.14, p + Vector3(0.09, 0.07, 0), Dressing.mat("gold"), 12)
		BackRoom.box(into, Vector3(0.10, 0.13, 0.09), p + Vector3(-0.12, 0.065, 0), Dressing.mat("tin"))
	BackRoom.box(into, Vector3(0.46, 0.22, 0.40), at + Vector3(1.4, 1.16, 2.25), Dressing.mat("gold"))
	BackRoom.box(into, Vector3(0.40, 0.24, 0.10), at + Vector3(1.4, 1.36, 2.35), Dressing.mat("gold")).rotation.x = 0.3
	TownBuilder._model(into, "teeth_gold", at + Vector3(1.4, 1.17, 2.04), 0.24).rotation.y = PI
	# lights on long cords, booths, jukebox with an ear trumpet
	for i in 4:
		Dressing.pendant(into, at + Vector3(-4.0 + i * 1.7, 3.2, 1.9), 1.05, "red", Color(1.0, 0.66, 0.34), 1.3 if i % 2 == 0 else 0.0)
	for b: Array in [[Vector3(-2.6, 0, -0.1), 0], [Vector3(-3.2, 0, -3.0), 1], [Vector3(2.6, 0, -0.6), 2]]:
		var p: Vector3 = at + b[0]
		Dressing.pendant(into, p + Vector3(0, 3.2, 0), 1.45, "green", Color(1.0, 0.72, 0.40), 1.0)
		BackRoom.tube(into, 0.03, 0.034, 0.12, p + Vector3(0.18, 0.82, -0.16), Dressing.mat("red"), 10)
		BackRoom.box(into, Vector3(0.16, 0.22, 0.01), p + Vector3(-0.16, 0.87, -0.14), Dressing.mat("paper")).rotation = Vector3(-0.25, 0.5, 0)
		for k in 2:
			BackRoom.box(into, Vector3(0.012, 0.004, 0.17), p + Vector3(0.17 if k else -0.17, 0.77, 0.12), Dressing.mat("tin"))
	for z: float in [-4.1, -1.9]:
		TownBuilder.solid(into, Vector3(1.5, 0.46, 0.5), at + Vector3(-4.35, 0.23, z), Dressing.mat("red"))
		TownBuilder.solid(into, Vector3(1.5, 1.15, 0.12), at + Vector3(-4.35, 0.58, z + (-0.28 if z < -3 else 0.28)), Dressing.mat("red"))
		BackRoom.box(into, Vector3(1.54, 0.05, 0.16), at + Vector3(-4.35, 1.17, z + (-0.28 if z < -3 else 0.28)), Dressing.mat("tin"))
	var juke := at + Vector3(4.65, 0, -2.2)
	TownBuilder.solid(into, Vector3(0.6, 1.1, 0.95), juke + Vector3(0, 0.55, 0), Dressing.mat("dark"))
	BackRoom.tube(into, 0.475, 0.475, 0.6, juke + Vector3(0, 1.1, 0), Dressing.mat("dark"), 28).rotation.z = PI / 2
	BackRoom.tube(into, 0.40, 0.40, 0.62, juke + Vector3(0, 1.1, 0), Dressing.glow(Color(1.0, 0.45, 0.18), 0.9), 28).rotation.z = PI / 2
	for k: float in [-0.36, 0.36]:
		BackRoom.tube(into, 0.045, 0.045, 1.0, juke + Vector3(-0.30, 0.58, k), Dressing.glow(Color(0.25, 0.9, 0.8), 1.2), 10)
	TownBuilder._model(into, "ear_long", juke + Vector3(-0.33, 0.62, 0), 0.42).rotation.y = -PI / 2
	BackRoom.bulb(into, juke + Vector3(-0.7, 1.1, 0), Color(1.0, 0.45, 0.30), 1.2, 2.8)
	# coats with the arms still in them
	BackRoom.box(into, Vector3(0.05, 0.10, 1.5), at + Vector3(5.14, 1.85, 0.8), Dressing.mat("dark"))
	for i in 4:
		var c := at + Vector3(5.03, 1.32, 0.25 + i * 0.36)
		BackRoom.box(into, Vector3(0.13, 0.95, 0.27), c, Dressing.mat(["blue", "dark", "green", "cloth"][i])).rotation.x = 0.03 * sin(i * 2.0)
		if i % 2 == 0:
			TownBuilder._model(into, ["arm_pale", "", "arm_brown"][i], c + Vector3(-0.09, -0.12, 0.10), 0.62)
	Signs.put(into, "menu", at + Vector3(3.35, 1.85, 5.32), 1.15, PI, -0.015)
	Signs.framed(into, "stitch", at + Vector3(-5.13, 2.05, -3.0), 0.72, PI / 2, 0.03)
	Signs.put(into, "score", at + Vector3(-4.35, 1.75, 5.32), 0.55, PI, 0.03)
	Signs.put(into, "wash_hands", at + Vector3(0.05, 2.25, 5.32), 0.55, PI)
	Signs.framed(into, "p_eel", at + Vector3(5.12, 2.0, -4.0), 0.55, -PI / 2, -0.03)
	Signs.put(into, "paper_news", at + Vector3(2.35, 0.80, -0.75), 0.42, 0.4, 0.0, 0.0).rotation.x = -PI / 2
	Dressing.litter(into, at + Vector3(0, 0, -2.0), Vector2(9.4, 6), 26, 9)
	Dressing.gather(into)


static func flat(town: Node3D, at: Vector3) -> void:
	var into := _open(town, "flat")
	Dressing.trim(into, at, Vector3(8.6, 2.9, 8.0), -2.4, 1.1, "wood")
	# kitchen: cupboards, sink, a stove, and every mug you own
	for i in 3:
		BackRoom.box(into, Vector3(0.58, 0.70, 0.03), at + Vector3(-1.2 + i * 0.62, 0.47, 3.34), Dressing.mat("green")).rotation.y = 0.05 if i == 1 else 0.0
		BackRoom.tube(into, 0.015, 0.015, 0.03, at + Vector3(-0.98 + i * 0.62, 0.62, 3.31), Dressing.mat("gold"), 8).rotation.x = PI / 2
	BackRoom.box(into, Vector3(2.0, 0.05, 0.66), at + Vector3(-0.6, 0.925, 3.64), Dressing.mat("tin"))
	BackRoom.box(into, Vector3(0.55, 0.02, 0.40), at + Vector3(-0.05, 0.955, 3.62), Dressing.mat("black"))
	Dressing.pipe(into, [at + Vector3(-0.05, 0.95, 3.90), at + Vector3(-0.05, 1.28, 3.90), at + Vector3(-0.05, 1.28, 3.68), at + Vector3(-0.05, 1.18, 3.68)], 0.014, "tin")
	BackRoom.tube(into, 0.12, 0.12, 0.02, at + Vector3(-1.45, 0.955, 3.62), Dressing.glow(Color(1.0, 0.25, 0.06), 0.8), 24)
	BackRoom.tube(into, 0.14, 0.11, 0.05, at + Vector3(-1.45, 0.985, 3.62), Dressing.mat("black"), 24)
	for i in 6:
		BackRoom.tube(into, 0.037, 0.032, 0.085, at + Vector3(0.22 + (i % 3) * 0.10, 0.995 + (0.086 if i > 3 else 0.0), 3.50 + (i / 3) * 0.12), Dressing.mat(["china", "red", "blue", "china", "green", "china"][i]), 14)
	Dressing.pipe(into, [at + Vector3(4.15, 0.1, 3.88), at + Vector3(4.15, 2.62, 3.88), at + Vector3(-4.1, 2.62, 3.88), at + Vector3(-4.1, 0.1, 3.88)], 0.03)
	Dressing.pipe(into, [at + Vector3(1.2, 0.1, 3.90), at + Vector3(1.2, 2.62, 3.90)], 0.022)
	# the wall where you try to remember last night
	var wall := at + Vector3(4.24, 1.55, 0.95)
	BackRoom.box(into, Vector3(0.03, 0.95, 1.30), wall, Dressing.mat("pine"))
	Signs.put(into, "p_wanted", wall + Vector3(-0.025, 0.12, -0.42), 0.24, -PI / 2, 0.05, 0.0)
	Signs.put(into, "paper_news", wall + Vector3(-0.025, 0.24, 0.05), 0.34, -PI / 2, -0.04, 0.0)
	Signs.put(into, "p_survey", wall + Vector3(-0.025, -0.18, 0.36), 0.22, -PI / 2, 0.09, 0.0)
	Signs.put(into, "p_lungciano", wall + Vector3(-0.025, -0.22, -0.18), 0.20, -PI / 2, -0.07, 0.0)
	var pins: Array = [Vector3(0, 0.27, -0.42), Vector3(0, 0.33, 0.05), Vector3(0, -0.04, 0.36), Vector3(0, -0.09, -0.18), Vector3(0, 0.27, -0.42), Vector3(0, -0.04, 0.36)]
	for i in pins.size():
		BackRoom.box(into, Vector3(0.02, 0.022, 0.022), wall + pins[i] + Vector3(-0.035, 0, 0), Dressing.mat("red"))
		if i > 0:
			var a: Vector3 = pins[i - 1]
			var b: Vector3 = pins[i]
			BackRoom.box(into, Vector3(0.004, 0.004, a.distance_to(b)), wall + (a + b) * 0.5 + Vector3(-0.045, 0, 0), Dressing.mat("red")).rotation.x = -atan2(b.y - a.y, b.z - a.z)
	# living, such as it is
	Dressing.sofa(into, at + Vector3(0.7, 0, -1.05), 0.12, 1.65)
	var set_ := at + Vector3(-3.72, 0, -1.6)
	Dressing.boxes(into, set_, PI / 2, [Vector3(0.7, 0.45, 0.55)])
	BackRoom.box(into, Vector3(0.44, 0.42, 0.56), set_ + Vector3(0, 0.67, 0), Dressing.mat("dark")).rotation.y = -0.25
	BackRoom.box(into, Vector3(0.02, 0.30, 0.36), set_ + Vector3(0.215, 0.68, 0.08), Dressing.glow(Color(0.35, 0.50, 0.62), 0.7)).rotation.y = -0.25
	for s: float in [-1.0, 1.0]:
		BackRoom.tube(into, 0.004, 0.004, 0.5, set_ + Vector3(0, 1.08, s * 0.10), Dressing.mat("tin"), 5).rotation.x = s * 0.5
	BackRoom.bulb(into, set_ + Vector3(0.6, 0.75, 0.1), Color(0.45, 0.62, 0.85), 0.8, 2.6)
	Dressing.radiator(into, at + Vector3(4.12, 0, -0.8), PI / 2, 9)
	for i in 3:                                                             # socks on the radiator: a pair, and one more
		BackRoom.box(into, Vector3(0.05, 0.24, 0.09), at + Vector3(4.05, 0.56, -1.05 + i * 0.2), Dressing.mat(["red", "red", "blue"][i])).rotation.x = 0.1 * i
	Dressing.boxes(into, at + Vector3(3.75, 0, -3.35), 0.2, [Vector3(0.62, 0.42, 0.5), Vector3(0.5, 0.36, 0.42), Vector3(0.36, 0.22, 0.3)])
	Dressing.boxes(into, at + Vector3(2.98, 0, -3.5), -0.3, [Vector3(0.5, 0.34, 0.42)])
	TownBuilder._model(into, "arm_sunburn", at + Vector3(2.98, 0.55, -3.45), 0.55).rotation.z = 0.5
	Signs.framed(into, "p_room", at + Vector3(-1.0, 1.75, -3.82), 0.46, 0.0, -0.06)
	Signs.put(into, "p_tuesday", at + Vector3(-4.22, 1.8, -0.6), 0.44, PI / 2, 0.05, 0.0)
	Signs.put(into, "bathroom", at + Vector3(2.0, 1.62, -3.655), 0.42)
	BackRoom.tube(into, 0.035, 0.035, 0.05, at + Vector3(2.45, 1.05, -3.64), Dressing.mat("gold"), 14).rotation.x = PI / 2
	BackRoom.box(into, Vector3(0.16, 0.26, 0.05), at + Vector3(2.78, 1.25, -3.80), Dressing.mat("iron"))      # coin slot. He charges.
	BackRoom.box(into, Vector3(0.012, 0.05, 0.06), at + Vector3(2.78, 1.29, -3.785), Dressing.mat("black"))
	BackRoom.box(into, Vector3(1.1, 0.012, 0.09), at + Vector3(2.0, 0.02, -3.655), Dressing.glow(Color(1.0, 0.75, 0.4), 0.9))   # somebody is in
	# bedside: a clock, a glass with teeth in, books under the short leg
	TownBuilder.solid(into, Vector3(0.42, 0.45, 0.38), at + Vector3(2.65, 0.22, 3.3), Dressing.mat("wood"))
	Dressing.books(into, at + Vector3(2.60, 0.45, 3.36), 0.26, 0.0, 7, 0.20)
	BackRoom.tube(into, 0.035, 0.03, 0.10, at + Vector3(2.79, 0.50, 3.22), Dressing.glass(Color(0.7, 0.85, 0.85, 0.3)), 14)
	TownBuilder._model(into, "teeth_gappy", at + Vector3(2.79, 0.49, 3.22), 0.055)
	BackRoom.box(into, Vector3(0.9, 0.03, 0.22), at + Vector3(-3.55, 2.02, 0.3).lerp(at + Vector3(-4.14, 1.95, 2.35), 1.0), Dressing.mat("wood")).rotation.y = PI / 2
	Dressing.books(into, at + Vector3(-4.14, 1.97, 2.35), 0.84, PI / 2, 23)
	# a line of washing, all of it yours, none of it a set
	BackRoom.tube(into, 0.004, 0.004, 3.0, at + Vector3(-2.7, 2.35, 0.1), Dressing.mat("cloth"), 5).rotation.x = PI / 2
	for i in 5:
		BackRoom.box(into, Vector3(0.02, 0.36 + 0.12 * sin(i * 2.2), 0.26), at + Vector3(-2.7, 2.15 - 0.06 * sin(i * 2.2), -1.0 + i * 0.52), Dressing.mat(["cloth", "blue", "red", "cloth", "green"][i])).rotation.x = 0.04 * sin(i * 3.0)
	Dressing.litter(into, at + Vector3(0, 0, 0), Vector2(7.6, 7), 30, 21)
	Dressing.gather(into)


static func court(town: Node3D, at: Vector3) -> void:
	var into := _open(town, "court")
	var size := Vector3(14.0, 4.4, 10.8)
	Dressing.trim(into, at, size, 0.0, 1.9)
	Dressing.beams(into, at, size, 5)
	for s: float in [-1.0, 1.0]:
		for i in 6:                                                          # panelling
			BackRoom.box(into, Vector3(0.05, 1.05, 1.35), at + Vector3(s * 6.92, 0.78, -4.4 + i * 1.76), Dressing.mat("wood"))
		for i in 3:                                                          # tall windows with a wet street behind them
			var w := at + Vector3(s * 6.95, 2.75, -3.3 + i * 3.0)
			BackRoom.box(into, Vector3(0.05, 1.75, 0.95), w, Dressing.glow(Color(0.16, 0.24, 0.36), 0.7))
			for k: float in [-0.5, 0.0, 0.5]:
				BackRoom.box(into, Vector3(0.09, 1.85, 0.05), w + Vector3(-s * 0.02, 0, k), Dressing.mat("dark"))
			for k: float in [-0.9, -0.25, 0.4, 0.9]:
				BackRoom.box(into, Vector3(0.09, 0.05, 1.1), w + Vector3(-s * 0.02, k, 0), Dressing.mat("dark"))
			for k: float in [-0.68, 0.68]:
				for j in 3:
					BackRoom.tube(into, 0.05, 0.065, 2.2, w + Vector3(-s * 0.09, -0.05, k + (j - 1) * 0.09), Dressing.mat("green"), 8)
	# law reports, by weight
	for s: float in [-1.0, 1.0]:
		var shelf := at + Vector3(s * 4.3, 0, 5.12)
		TownBuilder.solid(into, Vector3(2.9, 0.06, 0.36), shelf + Vector3(0, 0.03, 0), Dressing.mat("dark"))
		for k in 7:
			BackRoom.box(into, Vector3(2.9, 0.04, 0.34), shelf + Vector3(0, 0.30 + k * 0.42, 0), Dressing.mat("dark"))
			if k < 6:
				Dressing.books(into, shelf + Vector3(0, 0.32 + k * 0.42, -0.02), 2.7, 0.0, 100 + k + int(s) * 20, 0.34)
		for k: float in [-1.45, 1.45]:
			BackRoom.box(into, Vector3(0.07, 3.0, 0.38), shelf + Vector3(k, 1.5, 0), Dressing.mat("dark"))
	# the bench gets a canopy, a lamp, papers and one brass step
	BackRoom.box(into, Vector3(3.2, 0.14, 1.2), at + Vector3(0, 4.05, 4.75), Dressing.mat("dark"))
	for s: float in [-1.0, 1.0]:
		BackRoom.tube(into, 0.10, 0.12, 4.0, at + Vector3(s * 1.55, 2.0, 5.2), Dressing.mat("dark"), 16)
		for i in 4:
			BackRoom.box(into, Vector3(0.50, 1.35, 0.05), at + Vector3(s * (0.42 + (i % 2) * 0.95), 1.0, 2.93), Dressing.mat("wood"))
	BackRoom.box(into, Vector3(3.0, 1.9, 0.05), at + Vector3(0, 3.0, 5.33), Dressing.mat("velvet"))
	BackRoom.tube(into, 0.07, 0.13, 0.10, at + Vector3(-1.3, 2.32, 3.1), Dressing.mat("green"), 18)
	BackRoom.tube(into, 0.012, 0.012, 0.28, at + Vector3(-1.3, 2.15, 3.1), Dressing.mat("gold"), 8)
	BackRoom.bulb(into, at + Vector3(-1.2, 2.18, 3.0), Color(1.0, 0.75, 0.42), 1.0, 2.2)
	for i in 6:
		BackRoom.box(into, Vector3(0.24, 0.012, 0.32), at + Vector3(1.7 + 0.02 * sin(i * 2.0), 2.02 + i * 0.013, 3.12), Dressing.mat("paper")).rotation.y = sin(i * 4.0) * 0.25
	TownBuilder.solid(into, Vector3(0.9, 0.18, 0.35), at + Vector3(2.0, 0.09, 2.7), Dressing.mat("dark"))
	Signs.put(into, "judge", at + Vector3(2.0, 0.42, 2.93), 0.78, PI)
	# exhibits, all of them awake
	var t := at + Vector3(5.6, 0, 2.4)
	TownBuilder.solid(into, Vector3(1.0, 0.82, 1.9), t + Vector3(0, 0.41, 0), Dressing.mat("dark"))
	BackRoom.box(into, Vector3(1.06, 0.03, 1.96), t + Vector3(0, 0.835, 0), Dressing.mat("green"))
	for i in 4:
		Dressing.jar(into, ["hand_bruised", "ear_boxer", "eye_green", "big_toe"][i], t + Vector3(0.1 * sin(i * 2.0), 0.85, -0.68 + i * 0.44), 0.11, 0.27)
	Signs.put(into, "exhibit", t + Vector3(-0.515, 0.55, 0), 0.72, -PI / 2)
	# seats for the public, the jury's spittoon, chandeliers of ribs
	for z: float in [-4.4, -3.3]:
		for x: float in [-3.2, 3.2]:
			BackRoom.box(into, Vector3(3.4, 0.55, 0.06), at + Vector3(x, 0.70, z - 0.22), Dressing.mat("wood"))
			BackRoom.box(into, Vector3(3.5, 0.06, 0.10), at + Vector3(x, 0.99, z - 0.23), Dressing.mat("dark"))
	BackRoom.box(into, Vector3(4.6, 0.07, 0.07), at + Vector3(-3.4, 0.95, -2.35), Dressing.mat("dark"))
	BackRoom.box(into, Vector3(4.6, 0.07, 0.07), at + Vector3(3.4, 0.95, -2.35), Dressing.mat("dark"))
	for i in 16:
		var x := -5.6 + i * 0.3 if i < 8 else 1.2 + (i - 8) * 0.55
		BackRoom.tube(into, 0.025, 0.035, 0.92, at + Vector3(x if i >= 8 else -5.5 + i * 0.55, 0.46, -2.35), Dressing.mat("dark"), 8)
	BackRoom.tube(into, 0.16, 0.10, 0.20, at + Vector3(-4.1, 0.10, 2.5), Dressing.mat("gold"), 18)
	for x: float in [-3.4, 3.4]:
		var c := at + Vector3(x, 3.35, -0.6)
		BackRoom.tube(into, 0.012, 0.012, 1.0, c + Vector3(0, 0.55, 0), Dressing.mat("gold"), 6)
		TownBuilder._model(into, "ribcage_clean", c, 0.72)
		var spots := PackedVector3Array()
		for i in 8:
			spots.append(c + Vector3(cos(TAU * i / 8) * 0.42, -0.12, sin(TAU * i / 8) * 0.42))
		Signs.bulbs(into, spots, Color(1.0, 0.76, 0.45), 0.045)
	TownBuilder._portrait(into, at + Vector3(-1.75, 2.6, -5.24), 0.0, "ear_long", 0.03)
	TownBuilder._portrait(into, at + Vector3(1.75, 2.6, -5.24), 0.0, "hand_old", -0.04)
	Signs.framed(into, "p_vote", at + Vector3(3.0, 1.9, -5.24), 0.5, 0.0, 0.03)
	Dressing.radiator(into, at + Vector3(-5.6, 0, -5.12), 0.0, 10)
	Dressing.litter(into, at + Vector3(0, 0, -1.0), Vector2(11, 5), 18, 33)
	Dressing.gather(into)
