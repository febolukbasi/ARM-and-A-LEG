class_name District
extends Node3D
## Marrow Square, east of the block: the Wet Market, the chapel, the harbour.
## You see the Kneecap from Kneecap Street, through the arch. That is on purpose: walk towards it.

const X0 := 55.6
const QUAY := 104.0
const NORTH := -58.0
const SOUTH := 6.0
const MIDDLE := Vector3(80, 0, -27)
const FLOOR := 0.15
const CHAPEL := Vector3(66, 0.15, 13.0)

var _beam := Node3D.new()
var _boats: Array[Node3D] = []
var _throat: Array[Node3D] = []


func _ready() -> void:
	name = "district"
	var cobbles := TownBuilder.ground(Color(0.125, 0.115, 0.105), true)
	TownBuilder.solid(self, Vector3(QUAY - 51.0, 0.2, SOUTH - NORTH + 8.0), Vector3((QUAY + 51.0) * 0.5, -0.1, (SOUTH + NORTH) * 0.5), cobbles)
	_edges()
	_monument()
	_market()
	_chapel()
	_harbour()
	_scatter()


## A gentle stone slope instead of a step, so wheels, crutches and heads can all get up it.
func _slope(foot: Vector3, top: Vector3, width: float) -> void:
	var d := top - foot
	var s := TownBuilder.solid(self, Vector3(width, 0.1, d.length()), (foot + top) * 0.5, Dressing.mat("stone"))
	s.look_at_from_position(s.position, s.position + d)
	s.position -= s.basis.y * 0.05


func _edges() -> void:
	for b: Array in [[Vector3(6.0, 11, 9), Vector3(101, 5.5, SOUTH + 4.5)], [Vector3(4.6, 13, 9), Vector3(57.6, 6.5, SOUTH + 4.5)], [Vector3(16, 9, 8), Vector3(77.6, 4.5, -66)], [Vector3(18, 13.5, 8), Vector3(94.8, 6.7, -66)]]:
		TownBuilder.solid(self, b[0], b[1], TownBuilder.facade([Color(0.22, 0.18, 0.15), Color(0.27, 0.15, 0.12), Color(0.17, 0.18, 0.20)][int(b[1].x) % 3], (b[1] as Vector3).x, 0.35))
		TownBuilder.crown(self, b[1], b[0], int(b[1].x))
	_police()
	Signs.put(self, "st_marrow", Vector3(X0 + 0.12, 3.3, -19.5), 1.4, PI / 2)
	Signs.put(self, "st_dock", Vector3(98.0, 3.3, SOUTH - 0.12), 1.3, PI)
	for i in 6:
		Signs.put(self, ["p_vote", "p_lost", "p_survey", "p_eel", "p_wanted", "p_tuesday"][i], Vector3(X0 + 0.10, 1.6 + 0.05 * sin(i * 3.0), -16.5 + i * 0.72 + (3.0 if i > 2 else 0.0)), 0.6, PI / 2, sin(i * 4.0) * 0.05, 0.0)


## Anyone can walk in. Walking out takes longer.
func _police() -> void:
	var at := Node3D.new()
	add_child(at)
	at.position = Vector3(63.0, FLOOR, -66.0)
	at.rotation.y = PI
	var brick := TownBuilder.facade(Color(0.16, 0.19, 0.25), 63.0, 0.35)
	var size := Vector3(12.4, 3.4, 7.6)
	TownBuilder.room(at, Vector3.ZERO, size, 0.0, 1.5, TownBuilder.inside(3, Color(0.30, 0.35, 0.36), Color.BLACK, 0.8), TownBuilder.inside(2, Color(0.25, 0.27, 0.27), Color(0.13, 0.14, 0.16), 0.8), brick, Vector2(-3.6, 3.4))
	TownBuilder.solid(at, Vector3(13.6, 8.4, 7.9), Vector3(0, 7.6, 0), brick)
	for s: float in [-1.0, 1.0]:
		TownBuilder.solid(at, Vector3(0.5, 3.5, 7.8), Vector3(s * 6.55, 1.75, 0), brick)
		BackRoom.bulb(at, Vector3(s * 1.3, 2.7, -4.2), Color(0.35, 0.55, 1.0), 2.0, 6.0)
		BackRoom.tube(at, 0.14, 0.14, 0.3, Vector3(s * 1.3, 2.7, -4.05), Dressing.glow(Color(0.3, 0.5, 1.0), 2.5), 16)
	TownBuilder.crown(self, at.position + Vector3(0, 6, 0), Vector3(13.6, 12, 8), 62)
	TownBuilder._open_front(at, "police", Vector3(0, 3.25, -3.95), Vector3(-3.6, 1.45, -3.83), 3.4, Color(0.5, 0.7, 1.0))
	_slope(Vector3(63.0, -0.02, -61.0), Vector3(63.0, FLOOR, -62.3), 2.0)
	var n := Shops._open(at, "police")
	Dressing.trim(n, Vector3.ZERO, size, 0.0, 1.5, "blue")
	for x: float in [-3.5, 0.5, 4.2]:
		BackRoom.box(n, Vector3(1.6, 0.05, 0.16), Vector3(x, 3.32, 0), Dressing.mat("tin"))
		BackRoom.box(n, Vector3(1.5, 0.03, 0.06), Vector3(x, 3.28, 0), Dressing.glow(Color(0.85, 0.95, 1.0), 2.2))
		BackRoom.bulb(n, Vector3(x, 2.9, 0), Color(0.85, 0.94, 1.0), 2.2, 6.0)
	Shops._counter(n, Vector3(0.9, 0, 0.3), 3.4, "wood", "dark")
	for i in 11:                                                            # the cell: nobody's locked in, they like the quiet
		BackRoom.tube(n, 0.02, 0.02, 3.3, Vector3(2.9 + 0.0, 1.65, 3.6 - i * 0.2 - 0.9), Dressing.mat("iron"), 8)
	TownBuilder.solid(n, Vector3(0.1, 3.3, 2.1), Vector3(2.9, 1.65, 1.7), Dressing.mat("iron")).get_child(0).visible = false
	TownBuilder.solid(n, Vector3(1.9, 0.45, 0.6), Vector3(4.9, 0.22, 3.4), Dressing.mat("pine"))
	TownBuilder._model(n, "leg_full", Vector3(4.6, 0.75, 3.35), 0.9).rotation.z = PI / 2
	TownBuilder._model(n, "arm_pale", Vector3(5.3, 0.62, 3.2), 0.6).rotation.z = PI / 2
	var kept: Array[String] = ["hand", "ear", "foot", "teeth", "kidney", "nose", "arm_dark", "eye", "tongue", "hand_old", "liver", "big_toe"]
	for row in 3:                                                            # evidence, in rows
		BackRoom.box(n, Vector3(3.2, 0.04, 0.5), Vector3(-4.3, 0.7 + row * 0.75, 3.5), Dressing.mat("tin"))
		for i in 4:
			var p := Vector3(-5.5 + i * 0.8, 0.92 + row * 0.75, 3.45)
			TownBuilder._model(n, kept[row * 4 + i], p, 0.34).rotation.y = i * 1.3 + row
			BackRoom.box(n, Vector3(0.12, 0.08, 0.004), p + Vector3(0.18, -0.15, -0.22), Dressing.mat("paper"))
	for i in 7:                                                              # wanted, all by the same artist
		Signs.put(n, ["p_wanted", "p_lost", "p_wanted", "p_survey", "p_wanted", "p_eel", "p_wanted"][i], Vector3(6.06, 1.3 + (i % 2) * 0.75, -3.0 + i * 0.55), 0.5, -PI / 2, sin(i * 4.0) * 0.06, 0.0)
	TownBuilder.solid(n, Vector3(1.5, 0.75, 0.7), Vector3(3.9, 0.375, 0.6), Dressing.mat("wood"))       # the Inspector's desk: one pencil
	BackRoom.box(n, Vector3(0.18, 0.015, 0.015), Vector3(3.9, 0.76, 0.6), Dressing.mat("gold"))
	for i in 4:
		Dressing.chair(n, Vector3(-5.6, 0, -2.6 + i * 0.7), PI / 2, "blue")


## The First Kneecap, on a column, on an island everyone drives round the wrong way.
func _monument() -> void:
	var n := Node3D.new()
	add_child(n)
	var m := MIDDLE
	for s: Array in [[4.6, 0.16, 0.08], [2.4, 0.35, 0.30], [1.9, 0.35, 0.62], [1.4, 0.35, 0.95]]:
		BackRoom.tube(n, s[0], (s[0] as float) + 0.08, s[1], m + Vector3(0, s[2], 0), Dressing.mat("stone"), 40)
	BackRoom.tube(n, 0.72, 0.95, 6.6, m + Vector3(0, 4.4, 0), Dressing.mat("stone"), 24)
	for i in 12:
		var a := TAU * i / 12.0
		BackRoom.tube(n, 0.07, 0.10, 6.3, m + Vector3(cos(a) * 0.83, 4.35, sin(a) * 0.83), Dressing.mat("stone"), 8)
	BackRoom.tube(n, 1.35, 0.8, 0.5, m + Vector3(0, 7.9, 0), Dressing.mat("stone"), 24)
	TownBuilder._model(self, "kneecap", m + Vector3(0, 9.9, 0), 3.6)
	for i in 4:                                                              # floodlights, and pilgrims' hands
		var a := TAU * (i + 0.5) / 4.0
		var p := m + Vector3(cos(a) * 3.4, 0.3, sin(a) * 3.4)
		BackRoom.tube(n, 0.10, 0.14, 0.22, p, Dressing.mat("iron"), 12)
		TownBuilder._model(self, ["hand_old", "hand_dark", "hand_four", "hand_painted"][i], m + Vector3(cos(a + 0.8) * 1.65, 1.0, sin(a + 0.8) * 1.65), 0.32)
	var up := SpotLight3D.new()
	up.light_color = Color(1.0, 0.72, 0.42)
	up.light_energy = 16.0
	up.spot_range = 14.0
	up.spot_angle = 38.0
	up.position = m + Vector3(-3.6, 0.5, 2.0)
	add_child(up)
	up.look_at_from_position(up.position, m + Vector3(0, 9.0, 0))
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 2.5
	s.height = 3.0
	c.shape = s
	b.add_child(c)
	b.position = m + Vector3(0, 1.5, 0)
	add_child(b)
	Dressing.gather(n)


## Iron and glass hall, open at the sides. Everything is sold by weight.
func _market() -> void:
	var n := Node3D.new()
	add_child(n)
	var a := Vector3(62, 0, -57)
	var size := Vector3(34, 5.0, 15)
	TownBuilder.solid(self, Vector3(size.x, 0.12, size.z), a + Vector3(size.x * 0.5, 0.05, size.z * 0.5), TownBuilder.inside(2, Color(0.30, 0.32, 0.30), Color(0.11, 0.14, 0.14), 0.9))
	_slope(a + Vector3(size.x * 0.5, -0.02, size.z + 1.0), a + Vector3(size.x * 0.5, 0.11, size.z - 0.05), size.x)
	for i in 6:
		for k in 3:
			var p := a + Vector3(i * size.x / 5.0, 0, k * size.z * 0.5)
			var post := TownBuilder.solid(n, Vector3(0.22, 5.0, 0.22), p + Vector3(0, 2.5, 0), Dressing.mat("green"))
			post.get_child(0).visible = false
			BackRoom.tube(n, 0.09, 0.11, 4.9, p + Vector3(0, 2.45, 0), Dressing.mat("green"), 12)
			BackRoom.tube(n, 0.20, 0.10, 0.25, p + Vector3(0, 4.85, 0), Dressing.mat("green"), 12)
			BackRoom.tube(n, 0.16, 0.20, 0.35, p + Vector3(0, 0.2, 0), Dressing.mat("green"), 12)
			for s: float in [-1.0, 1.0]:                                   # curved iron brackets
				BackRoom.box(n, Vector3(0.05, 0.05, 1.3), p + Vector3(0, 4.45, s * 0.48), Dressing.mat("green")).rotation.x = s * 0.78
	for k in 3:
		BackRoom.box(n, Vector3(size.x + 1.0, 0.22, 0.16), a + Vector3(size.x * 0.5, 5.02, k * size.z * 0.5), Dressing.mat("green"))
	for i in 12:
		for s: float in [-1.0, 1.0]:
			BackRoom.box(n, Vector3(0.08, 0.12, size.z * 0.56), a + Vector3(i * size.x / 11.0, 6.1, size.z * (0.5 + s * 0.26)), Dressing.mat("green")).rotation.x = s * 0.30
	var pane := Dressing.glass(Color(0.32, 0.42, 0.40, 0.30))
	for s: float in [-1.0, 1.0]:
		BackRoom.box(self, Vector3(size.x + 1.4, 0.03, size.z * 0.57), a + Vector3(size.x * 0.5, 6.18, size.z * (0.5 + s * 0.26)), pane).rotation.x = s * 0.30
	Signs.put(self, "market_gate", a + Vector3(size.x * 0.5, 4.55, size.z + 0.18), 8.4, 0.0, 0.0, 0.12)
	var row := PackedVector3Array()
	for i in 44:
		row.append(a + Vector3(size.x * 0.5 - 4.3 + i * 0.2, 5.38 + 0.0 * i, size.z + 0.25))
	Signs.bulbs(self, row, Color(1.0, 0.74, 0.40), 0.05)
	var goods: Array = [["kidney", "kidney_stone", "kidney"], ["intestine", "intestine", "stomach"], ["ear", "ear_boxer", "ear_long"], ["foot", "foot_brown", "foot_three"], ["nose", "nose_hook", "nose"], ["liver", "heart", "lungs"], ["tongue", "tongue_long", "teeth"], ["hand", "hand_big", "finger"]]
	var stripes: Array[String] = ["red", "green", "blue", "cloth", "velvet", "green", "red", "blue"]
	for i in 8:
		var at := a + Vector3(5.0 + (i % 4) * 8.0, 0.1, 3.6 if i < 4 else 11.4)
		_stall(n, at, 0.0 if i < 4 else PI, goods[i], stripes[i], i)
	for i in 5:
		for k in 2:
			var p := a + Vector3(1.0 + i * 8.0, 5.0, 3.8 + k * 7.6)
			BackRoom.tube(n, 0.006, 0.006, 1.3, p - Vector3(0, 0.65, 0), Dressing.mat("black"), 5)
			BackRoom.tube(n, 0.05, 0.26, 0.17, p - Vector3(0, 1.35, 0), Dressing.mat("tin"), 20)
			BackRoom.tube(n, 0.06, 0.06, 0.05, p - Vector3(0, 1.43, 0), Dressing.glow(Color(1.0, 0.74, 0.42), 3.0), 10)
			if (i + k) % 2 == 0 or i == 2:
				var l := BackRoom.bulb(self, p - Vector3(0, 1.6, 0), Color(1.0, 0.74, 0.46), 6.0, 11.0)
				l.distance_fade_enabled = true
				l.distance_fade_begin = 45.0
	Signs.put(self, "neon_eels", a + Vector3(13.0, 3.1, 4.72), 2.0)
	Signs.put(self, "wash_hands", a + Vector3(17.0, 2.2, 7.62), 0.8)
	Dressing.litter(n, a + Vector3(size.x * 0.5, 0.11, size.z * 0.5), Vector2(32, 13), 70, 77)
	Dressing.gather(n)


func _stall(n: Node3D, at: Vector3, turn: float, goods: Array, dye: String, i: int) -> void:
	var s := Node3D.new()
	n.add_child(s)
	s.position = at
	s.rotation.y = turn
	TownBuilder.solid(s, Vector3(3.6, 0.80, 1.0), Vector3(0, 0.40, 0), Dressing.mat("pine"))
	BackRoom.box(s, Vector3(3.7, 0.08, 1.15), Vector3(0, 0.86, 0.05), Dressing.mat("tin")).rotation.x = 0.10
	for k in 9:                                                              # striped awning
		BackRoom.box(s, Vector3(0.42, 0.03, 1.7), Vector3(-1.68 + k * 0.42, 2.55, 0.25), Dressing.mat(dye if k % 2 == 0 else "cloth")).rotation.x = 0.22
		BackRoom.box(s, Vector3(0.42, 0.18, 0.02), Vector3(-1.68 + k * 0.42, 2.27, 1.08), Dressing.mat(dye if k % 2 == 0 else "cloth"))
	for x: float in [-1.75, 1.75]:
		BackRoom.tube(s, 0.03, 0.03, 2.6, Vector3(x, 1.3, 0.85), Dressing.mat("wood"), 8)
		BackRoom.tube(s, 0.03, 0.03, 2.8, Vector3(x, 1.4, -0.5), Dressing.mat("wood"), 8)
	var ice := BoxMesh.new()
	ice.material = Dressing.glass(Color(0.75, 0.88, 0.92, 0.55))
	var rng := RandomNumberGenerator.new()
	rng.seed = i + 3
	var spots := PackedVector3Array()
	var sizes := PackedVector3Array()
	var turns := PackedFloat32Array()
	for k in 90:
		spots.append(Vector3(rng.randf_range(-1.7, 1.7), 0.93 + rng.randf() * 0.03, rng.randf_range(-0.42, 0.52)))
		sizes.append(Vector3.ONE * rng.randf_range(0.04, 0.09))
		turns.append(rng.randf() * 3.0)
	Dressing.many(s, ice, spots, sizes, [], turns)
	for k in 9:
		var m := TownBuilder._model(s, goods[k % 3], Vector3(-1.35 + (k % 5) * 0.68, 1.03, -0.18 + (k / 5) * 0.42), rng.randf_range(0.22, 0.32))
		m.rotation = Vector3(-PI / 2 + 0.3, rng.randf() * TAU, 0)
	for k in 3:
		TownBuilder._model(s, goods[(k + 1) % 3], Vector3(-1.1 + k * 1.1, 1.95, 0.55), 0.42).rotation.y = k * 1.4
		BackRoom.tube(s, 0.006, 0.006, 0.35, Vector3(-1.1 + k * 1.1, 2.3, 0.55), Dressing.mat("tin"), 5)
	BackRoom.tube(s, 0.17, 0.12, 0.05, Vector3(1.45, 1.20, 0.05), Dressing.mat("gold"), 18)                 # scales
	BackRoom.tube(s, 0.012, 0.012, 0.42, Vector3(1.45, 1.42, 0.05), Dressing.mat("gold"), 6)
	Dressing.boxes(s, Vector3(-2.35, 0, 0.2), 0.2, [Vector3(0.6, 0.4, 0.5), Vector3(0.5, 0.35, 0.42)])


## Church of the First Kneecap. The pews are too low on purpose: you arrive kneeling.
func _chapel() -> void:
	var at := CHAPEL
	var size := Vector3(11.6, 6.4, 13.6)
	var stone := TownBuilder.facade(Color(0.25, 0.245, 0.23), 201.0, 0.0, 9.0)
	TownBuilder.room(self, at, size, 0.0, 1.9, TownBuilder.inside(3, Color(0.30, 0.29, 0.26), Color.BLACK, 0.9), TownBuilder.inside(2, Color(0.24, 0.22, 0.20), Color(0.10, 0.09, 0.09), 0.8), stone)
	for s: float in [-1.0, 1.0]:                                              # gable and spire
		TownBuilder.solid(self, Vector3(7.4, 0.35, 13.9), at + Vector3(s * 2.9, 8.35, 0), stone).rotation.z = -s * 0.62
	BackRoom.box(self, Vector3(3.0, 9.0, 3.0), at + Vector3(0, 10.0, -5.2), stone)
	BackRoom.tube(self, 0.02, 2.0, 5.5, at + Vector3(0, 17.2, -5.2), Dressing.mat("iron"), 4).rotation.y = PI / 4
	TownBuilder._model(self, "kneecap", at + Vector3(0, 20.4, -5.2), 1.0)
	Signs.put(self, "chapel", at + Vector3(0, 3.25, -7.02), 4.4, PI)
	BackRoom.bulb(self, at + Vector3(0, 2.7, -8.2), Color(1.0, 0.72, 0.40), 1.6, 6.0)
	BackRoom.tube(self, 1.15, 1.15, 0.12, at + Vector3(0, 5.2, -7.0), Dressing.mat("iron"), 32).rotation.x = PI / 2
	BackRoom.tube(self, 1.05, 1.05, 0.14, at + Vector3(0, 5.2, -7.0), Dressing.glow(Color(0.85, 0.42, 0.16), 0.5), 32).rotation.x = PI / 2
	for i in 8:                                                              # leading, so it reads as a window and not a biscuit
		var spoke := BackRoom.box(self, Vector3(2.1, 0.07, 0.06), at + Vector3(0, 5.2, -7.09), Dressing.mat("iron"))
		spoke.rotation.z = PI * i / 8.0
	BackRoom.tube(self, 0.34, 0.34, 0.08, at + Vector3(0, 5.2, -7.09), Dressing.glow(Color(0.85, 0.12, 0.10), 0.9), 20).rotation.x = PI / 2
	_slope(at + Vector3(0, -0.17, -8.3), at + Vector3(0, 0.0, -6.75), 2.6)
	var n := Node3D.new()
	n.name = "room_chapel"
	add_child(n)
	Dressing.trim(n, at, Vector3(size.x, 3.2, size.z), 0.0, 1.9)
	for i in 5:                                                              # ribs hold the roof up. Real ones, donated.
		var z := -5.4 + i * 2.7
		for s: float in [-1.0, 1.0]:
			BackRoom.tube(n, 0.13, 0.19, 4.2, at + Vector3(s * 5.45, 2.1, z), Dressing.mat("bone"), 14)
			for k in 4:
				var a0 := k * 0.36
				BackRoom.tube(n, 0.10, 0.12, 1.75, at + Vector3(s * (5.25 - k * 1.42), 4.75 + sin(a0 + 0.35) * 1.25, z), Dressing.mat("bone"), 12).rotation.z = s * (0.42 + k * 0.33)
	for i in 5:
		for s: float in [-1.0, 1.0]:
			var p := at + Vector3(s * 2.75, 0, -3.9 + i * 1.45)
			TownBuilder.solid(n, Vector3(3.4, 0.24, 0.36), p + Vector3(0, 0.12, 0), Dressing.mat("dark"))
			BackRoom.box(n, Vector3(3.4, 0.55, 0.06), p + Vector3(0, 0.45, -0.20), Dressing.mat("dark"))
			BackRoom.box(n, Vector3(0.10, 0.80, 0.42), p + Vector3(-s * 1.72, 0.40, -0.02), Dressing.mat("wood"))
	BackRoom.box(n, Vector3(1.5, 0.02, 11.0), at + Vector3(0, 0.012, 0), Dressing.mat("velvet"))
	TownBuilder.solid(n, Vector3(6.5, 0.22, 2.6), at + Vector3(0, 0.11, 5.4), Dressing.mat("stone"))
	TownBuilder.solid(n, Vector3(1.9, 0.95, 0.8), at + Vector3(0, 0.70, 5.0), Dressing.mat("stone"))
	BackRoom.box(n, Vector3(2.0, 0.03, 0.9), at + Vector3(0, 1.19, 5.0), Dressing.mat("velvet"))
	TownBuilder._model(n, "kneecap", at + Vector3(0, 1.48, 5.0), 0.52)
	BackRoom.tube(n, 0.32, 0.36, 0.05, at + Vector3(0, 1.23, 5.0), Dressing.mat("gold"), 24)
	var colours: Array[Color] = [Color(0.85, 0.12, 0.10), Color(0.95, 0.60, 0.12), Color(0.15, 0.45, 0.65), Color(0.25, 0.60, 0.25), Color(0.75, 0.70, 0.55)]
	for r in 4:                                                              # rose window: a knee, if you kneel
		var count := 1 if r == 0 else 6 * r
		for i in count:
			var a := TAU * i / count + r * 0.2
			var g := BackRoom.tube(n, 0.20, 0.20, 0.04, at + Vector3(cos(a) * r * 0.46, 4.1 + sin(a) * r * 0.46, 6.72), Dressing.glow(colours[(i + r * 2) % 5], 0.9), 7)
			g.rotation.x = PI / 2
	BackRoom.tube(n, 1.72, 1.72, 0.03, at + Vector3(0, 4.1, 6.76), Dressing.mat("black"), 40).rotation.x = PI / 2
	BackRoom.bulb(n, at + Vector3(0, 3.8, 5.6), Color(1.0, 0.45, 0.25), 2.6, 7.0)
	for s: float in [-1.0, 1.0]:
		BackRoom.bulb(n, at + Vector3(s * 3.8, 1.7, 5.0), Color(1.0, 0.68, 0.34), 2.0, 5.0)
		BackRoom.bulb(n, at + Vector3(s * 4.2, 2.4, -2.5), Color(1.0, 0.66, 0.38), 1.4, 5.0)
		var flames := PackedVector3Array()
		for i in 14:
			var p := at + Vector3(s * (3.3 + (i % 5) * 0.24), 0.22 + (i / 5) * 0.16, 5.5 + (i / 5) * 0.22)
			var high := 0.20 + 0.12 * absf(sin(i * 3.3))
			BackRoom.tube(n, 0.028, 0.032, high, p + Vector3(0, high * 0.5, 0), Dressing.mat("bone"), 8)
			flames.append(p + Vector3(0, high + 0.035, 0))
		Signs.bulbs(n, flames, Color(1.0, 0.62, 0.22), 0.022)
		for i in 7:                                                          # the choir is one enormous throat; these are its pipes
			var high := 1.6 + i * 0.22
			var pipe := BackRoom.tube(n, 0.09, 0.11, high, at + Vector3(s * (2.35 + i * 0.27), 1.4 + high * 0.5, 6.45), Dressing.mat("copper"), 12)
			pipe.add_to_group("moves")
			_throat.append(pipe)
	for i in 6:                                                              # thank-you gifts from healed pilgrims
		TownBuilder._model(n, ["leg_taped_dark", "foot_painted", "leg_barefoot", "femur_clean", "leg_short_clean", "leg_taped_pale"][i], at + Vector3(-5.55 if i < 3 else 5.55, 2.2, -4.0 + (i % 3) * 2.7), 0.85)
	Dressing.gather(n)


func _harbour() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(150, 220)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/harbour.gdshader")
	plane.material = m
	water.mesh = plane
	water.position = Vector3(QUAY + 75.0, -1.6, -26)
	add_child(water)
	var n := Node3D.new()
	add_child(n)
	TownBuilder.solid(n, Vector3(0.9, 2.4, 78), Vector3(QUAY + 0.2, -1.02, -26), Dressing.mat("stone"))
	var rail := StaticBody3D.new()                                            # nobody falls in. The water has standards.
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(0.4, 4, 80)
	c.shape = s
	rail.add_child(c)
	rail.position = Vector3(QUAY + 0.3, 2, -26)
	add_child(rail)
	for i in 14:
		var z := 3.0 - i * 4.4
		BackRoom.tube(n, 0.16, 0.20, 0.55, Vector3(QUAY - 0.1, 0.38, z), Dressing.mat("iron"), 14)
		BackRoom.tube(n, 0.22, 0.22, 0.08, Vector3(QUAY - 0.1, 0.68, z), Dressing.mat("iron"), 14)
		for k in 6:                                                          # sagging chain
			var u := (k + 0.5) / 6.0
			BackRoom.box(n, Vector3(0.035, 0.035, 0.76), Vector3(QUAY - 0.1, 0.56 - sin(u * PI) * 0.20, z - u * 4.4), Dressing.mat("iron")).rotation.x = cos(u * PI) * 0.15
	# crane, holding a leg nobody has signed for
	var base := Vector3(99.5, 0, -8.0)
	TownBuilder.solid(n, Vector3(2.2, 1.0, 2.2), base + Vector3(0, 0.5, 0), Dressing.mat("iron"))
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.6, 0.6]:
			BackRoom.box(n, Vector3(0.12, 9.0, 0.12), base + Vector3(x, 5.4, z), Dressing.mat("red"))
	for i in 8:
		for z: float in [-0.6, 0.6]:
			BackRoom.box(n, Vector3(1.6, 0.06, 0.06), base + Vector3(0, 1.6 + i * 1.05, z), Dressing.mat("red")).rotation.z = 0.7 if i % 2 else -0.7
	BackRoom.box(n, Vector3(11.0, 0.35, 0.5), base + Vector3(3.6, 10.0, 0), Dressing.mat("red"))
	TownBuilder.solid(n, Vector3(1.6, 1.6, 1.5), base + Vector3(-0.9, 9.4, 0), Dressing.mat("green"))
	BackRoom.tube(n, 0.02, 0.02, 5.2, base + Vector3(8.4, 7.3, 0), Dressing.mat("iron"), 6)
	TownBuilder._model(self, "leg_full", base + Vector3(8.4, 3.2, 0), 3.4)
	for b: Array in [[Vector3(101.5, 0, -14), 0.2], [Vector3(100.6, 0, -16.2), 0.8], [Vector3(102.0, 0, -34), -0.2], [Vector3(101.0, 0, -36.4), 0.5], [Vector3(101.8, 0, 1.5), 0.1]]:
		Dressing.boxes(n, b[0], b[1], [Vector3(1.3, 0.9, 1.1), Vector3(1.1, 0.75, 0.9), Vector3(0.7, 0.5, 0.6)])
	Signs.put(self, "crate_returns", Vector3(100.80, 0.48, -14.05), 0.9, -PI / 2 + 0.2, 0.0, 0.0)
	for z: float in [-2.0, -20.0, -40.0]:
		TownBuilder._lamp_post(self, Vector3(QUAY - 2.0, 0, z), 1.0, 1, PI / 2)
	for z: float in [-10.0, -30.0]:                                          # work lights, for the night shift
		var flood := SpotLight3D.new()
		flood.light_color = Color(1.0, 0.86, 0.64)
		flood.light_energy = 9.0
		flood.spot_range = 24.0
		flood.spot_angle = 52.0
		flood.distance_fade_enabled = true
		flood.distance_fade_begin = 50.0
		add_child(flood)
		flood.look_at_from_position(Vector3(94.5, 7.5, z), Vector3(QUAY + 3.0, 0, z - 3.0))
		BackRoom.tube(n, 0.06, 0.09, 7.4, Vector3(94.5, 3.7, z), Dressing.mat("iron"), 10)
		BackRoom.box(n, Vector3(0.35, 0.28, 0.5), Vector3(94.5, 7.45, z), Dressing.mat("iron"))
		BackRoom.box(n, Vector3(0.03, 0.22, 0.42), Vector3(94.69, 7.42, z), Dressing.glow(Color(1.0, 0.86, 0.64), 4.0))
	for i in 3:
		var boat := Node3D.new()
		add_child(boat)
		boat.position = Vector3(QUAY + 5.0 + i * 3.0, -1.2, -4.0 - i * 19.0)
		boat.rotation.y = 0.2 - i * 0.3
		var hull := Node3D.new()
		boat.add_child(hull)
		BackRoom.box(hull, Vector3(2.6, 1.3, 7.4), Vector3(0, 0.35, 0), Dressing.mat(["blue", "red", "green"][i]))
		for s2: float in [-1.0, 1.0]:
			BackRoom.box(hull, Vector3(1.85, 1.3, 1.85), Vector3(0, 0.35, s2 * 3.7), Dressing.mat(["blue", "red", "green"][i])).rotation.y = PI / 4
			BackRoom.box(hull, Vector3(0.10, 0.22, 8.4), Vector3(s2 * 1.28, 1.08, 0), Dressing.mat("cloth"))
		BackRoom.box(hull, Vector3(1.8, 1.7, 2.2), Vector3(0, 1.8, 1.6), Dressing.mat("enamel"))
		BackRoom.box(hull, Vector3(1.84, 0.55, 1.5), Vector3(0, 2.05, 1.6), Dressing.glow(Color(1.0, 0.66, 0.32), 0.9))
		BackRoom.tube(hull, 0.05, 0.07, 5.0, Vector3(0, 3.3, -0.8), Dressing.mat("wood"), 8)
		Dressing.gather(hull)
		_boats.append(boat)
	# lighthouse. The keeper lent it his eye.
	var light := Vector3(158, -1.6, -52)
	BackRoom.tube(self, 2.2, 3.6, 22, light + Vector3(0, 11, 0), Dressing.mat("enamel"), 24)
	for i in 3:
		BackRoom.tube(self, 2.42 + (2 - i) * 0.38, 2.70 + (2 - i) * 0.38, 3.4, light + Vector3(0, 4.5 + i * 6.6, 0), Dressing.mat("red"), 24)
	BackRoom.tube(self, 0.4, 2.8, 2.2, light + Vector3(0, 27.4, 0), Dressing.mat("red"), 24)
	add_child(_beam)
	_beam.position = light + Vector3(0, 24.2, 0)
	TownBuilder._model(_beam, "eye_blue", Vector3.ZERO, 3.6).rotation.y = 0.0
	var ray := StandardMaterial3D.new()
	ray.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ray.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ray.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ray.albedo_color = Color(1.0, 0.86, 0.60, 0.045)
	ray.cull_mode = BaseMaterial3D.CULL_DISABLED
	ray.disable_fog = true
	BackRoom.tube(_beam, 7.5, 0.8, 90, Vector3(0, 0, 46), ray, 20).rotation.x = PI / 2
	Dressing.gather(n)


func _scatter() -> void:
	for p: Array in [[Vector3(68, 0, -20), 1.0, 0.0], [Vector3(92, 0, -20), 1.0, 0.0], [Vector3(68, 0, -36), -1.0, 0.0], [Vector3(92, 0, -36), -1.0, 0.0], [Vector3(60, 0, 2.5), 1.0, 0.0], [Vector3(76, 0, 2.5), 1.0, 0.0], [Vector3(93, 0, 2.5), 1.0, 0.0]]:
		TownBuilder._lamp_post(self, p[0], p[1], int((p[0] as Vector3).x) | 1, p[2])
	var n := Node3D.new()
	add_child(n)
	for i in 5:                                                              # benches, facing whatever is worth facing
		var a := TAU * i / 5.0 + 0.4
		var b := Node3D.new()
		n.add_child(b)
		b.position = MIDDLE + Vector3(cos(a) * 8.5, 0, sin(a) * 8.5)
		b.rotation.y = -a - PI / 2
		TownBuilder.solid(b, Vector3(1.8, 0.08, 0.45), Vector3(0, 0.45, 0), Dressing.mat("wood"))
		BackRoom.box(b, Vector3(1.8, 0.34, 0.06), Vector3(0, 0.78, -0.24), Dressing.mat("wood")).rotation.x = -0.15
		for x: float in [-0.75, 0.75]:
			BackRoom.box(b, Vector3(0.07, 0.45, 0.45), Vector3(x, 0.22, 0), Dressing.mat("iron"))
	TownBuilder._parked(self, Vector3(60.5, 0, -10), 0.1, Color(1.5, 1.3, 0.7))
	TownBuilder._parked(self, Vector3(99, 0, -46), 0.5, Color(0.7, 1.1, 0.9))
	Dressing.litter(n, Vector3(80, 0.004, -20), Vector2(44, 40), 90, 91)
	Dressing.gather(n)


func _process(_delta: float) -> void:
	if not visible:
		return
	var t := World.clock
	_beam.rotation.y = t * 0.35
	for i in _boats.size():
		_boats[i].position.y = -1.2 + sin(t * 0.7 + i * 2.0) * 0.12
		_boats[i].rotation.z = sin(t * 0.55 + i) * 0.035
	for i in _throat.size():
		_throat[i].scale = Vector3.ONE * (1.0 + 0.05 * sin(t * 2.2 + i * 0.5))
