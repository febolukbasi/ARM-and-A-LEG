class_name Shops
extends RefCounted
## Four more rooms you can walk into (hats, the Gutter Spa, the butcher, the Lost Limb Office) and Vein Alley, which
## cuts through the middle of the block. Built once by the town; what the things in them do is in shops_host.gd.

const FLOOR := 0.15
const HAT_ROOM := Vector3(76.25, FLOOR, 10.3)
const SPA := Vector3(84.75, FLOOR, 10.3)
const BUTCHER := Vector3(93.5, FLOOR, 10.3)
const ALLEY := Rect2(23.0, -47.6, 2.6, 41.8)
## A vent at ankle height in Vein Alley. Only a hand fits. Behind it, inside the solid wall, is a room you'll never see yourself.
const VENT := Vector3(25.6, FLOOR, -20.6)
const VENT_INSIDE := AABB(Vector3(25.46, 0.0, -22.4), Vector3(4.6, 2.2, 3.6))
const VENT_LAYER := 8
## Things in the shops across the street that are worth a look: where, how big, what it says, sound, what you find.
const LOOKS: Array = [
	[Vector3(-27.6, 1.3, -9.2), Vector3(0.7, 1.0, 0.7), "Pull the lamp's wisdom tooth", "card", ["It goes out. It comes back on, offended.", "Brighter. It was a dimmer.", "\"Ow,\" says the lamp."]],
	[Vector3(-16.1, 0.9, -12.9), Vector3(4.0, 1.4, 0.8), "Look in the machine", "squelch_2", ["A face goes round. It mouths something. It goes round again. \"Towels.\"", "Somebody's back, on a gentle spin. It looks relaxed.", "One sock. It's the only thing in here that used to be a sock."]],
	[Vector3(-7.4, 1.1, -8.2), Vector3(1.1, 0.8, 1.1), "Lift the silver lid", "door", ["An elbow, in butter. It points at the wine list.", "A very small portion of the chef. There's a flag in it.", "Empty. A card says: BACK ON THURSDAY, ONCE IT HEALS."]],
	[Vector3(3.6, 1.2, -9.4), Vector3(0.9, 1.2, 1.4), "Rattle the glass cabinet", "thud", ["Nine hands wave. One of them is waving goodbye.", "A jaw in there says, \"Three months' rent, he lent me. On ME.\"", "Everything in the cabinet pretends to be worth less."]],
	[Vector3(20.6, 1.0, -9.4), Vector3(1.0, 1.0, 2.0), "Lie down on the table", "thud", ["It's still warm. It says THIS WAY UP on the ceiling.", "You lie down. The hands come over at once. You get up.", "Comfortable. There's a dent shaped like somebody you know."]],
	[Vector3(30.8, 1.1, -12.9), Vector3(5.0, 1.4, 0.8), "Tap on the tank", "squelch_1", ["An eel taps back. It's better at it.", "One of them is an intestine. They know. They've been very kind about it.", "They all turn to look at your fingers. They all turn to look at each other."]]]
const HATS: Array[String] = ["", "bowler", "cone", "lampshade", "sailor"]
const HAT_WORDS: Array[String] = ["", "bowler hat", "traffic cone", "lampshade", "sailor's cap"]


static func _m(a: Vector3, b: Vector3) -> Vector3:
	return a + b


static func _slope(into: Node3D, foot: Vector3, top: Vector3, width: float) -> void:
	var d := top - foot
	var s := TownBuilder.solid(into, Vector3(width, 0.1, d.length()), (foot + top) * 0.5, Dressing.mat("stone"))
	s.look_at_from_position(s.position, s.position + d)
	s.position -= s.basis.y * 0.05


## Walls, the storeys above, the shop window and a ramp. at is the middle of the floor; the door is on the -z side.
static func _shell(into: Node3D, at: Vector3, w: float, high: float, door_x: float, sign_: String, glow: Color, brick: Material, paper: Material, floor_: Material, n: int) -> void:
	var size := Vector3(w, 3.2, 8.4)
	var side := -1.0 if door_x > 0 else 1.0
	TownBuilder.room(into, at, size, door_x, 1.1, paper, floor_, brick, Vector2(side * w * 0.20, w * 0.42))
	var up := high - 3.55
	TownBuilder.solid(into, Vector3(w + 0.56, up, 8.9), at + Vector3(0, 3.4 + up * 0.5, 0.15), brick)
	for s: float in [-1.0, 1.0]:
		TownBuilder.solid(into, Vector3(0.10, 3.5, 8.5), at + Vector3(s * (w * 0.5 + 0.24), 1.75, 0), brick)
	TownBuilder.crown(into, at + Vector3(0, high * 0.5 - FLOOR, 0.15), Vector3(w + 0.5, high, 9.0), n)
	TownBuilder._open_front(into, sign_, at + Vector3(0, 3.0, -4.42), at + Vector3(side * w * 0.20, 1.45, -4.33), w * 0.42, glow)
	_slope(into, at + Vector3(door_x, -0.17, -5.4), at + Vector3(door_x, 0.0, -4.2), 1.5)


static func _open(into: Node3D, name_: String) -> Node3D:
	var n := Node3D.new()
	n.name = "room_" + name_
	into.add_child(n)
	return n


static func build(town: Node3D, district: Node3D) -> void:
	_hats(district)
	_spa(district)
	_butcher(district)
	_office(town)
	_teeth_lamps(town)
	_laundry(town)
	_moi(town)
	_pawl(town)
	_oops(town)
	_eels(town)
	_alley(town)


# ---------------------------------------------------------------- HATS: bring your own head

## A hat, sitting on the origin. Roughly head-sized.
static func hat(kind: String) -> Node3D:
	var h := Node3D.new()
	match kind:
		"bowler":
			var felt := Dressing.mat("black")
			BackRoom.tube(h, 0.150, 0.158, 0.012, Vector3(0, 0.0, 0), felt, 32)
			BackRoom.tube(h, 0.106, 0.112, 0.07, Vector3(0, 0.038, 0), felt, 32)
			var dome := MeshInstance3D.new()
			var ball := SphereMesh.new()
			ball.radius = 0.106
			ball.height = 0.10
			ball.is_hemisphere = true
			ball.material = felt
			dome.mesh = ball
			dome.position.y = 0.072
			dome.scale = Vector3(1, 0.75, 1)
			h.add_child(dome)
			BackRoom.tube(h, 0.1145, 0.1145, 0.022, Vector3(0, 0.018, 0), Dressing.mat("velvet"), 32)
		"cone":
			var orange := BackRoom.mat(Color(0.85, 0.26, 0.04), 0.5, 0.35, 3.0)
			BackRoom.box(h, Vector3(0.30, 0.018, 0.30), Vector3(0, 0, 0), orange)
			BackRoom.tube(h, 0.022, 0.115, 0.36, Vector3(0, 0.18, 0), orange, 28)
			BackRoom.tube(h, 0.062, 0.083, 0.075, Vector3(0, 0.185, 0), Dressing.mat("enamel"), 28)
		"lampshade":
			BackRoom.tube(h, 0.095, 0.185, 0.20, Vector3(0, 0.02, 0), Dressing.glow(Color(0.95, 0.62, 0.32), 0.5), 28)
			for i in 14:
				var a := TAU * i / 14.0
				BackRoom.box(h, Vector3(0.006, 0.035, 0.006), Vector3(cos(a) * 0.185, -0.095, sin(a) * 0.185), Dressing.mat("gold"))
			BackRoom.tube(h, 0.098, 0.098, 0.012, Vector3(0, 0.12, 0), Dressing.mat("gold"), 28)
		"sailor":
			BackRoom.tube(h, 0.108, 0.108, 0.045, Vector3(0, 0.015, 0), Dressing.mat("blue"), 32)
			BackRoom.tube(h, 0.150, 0.118, 0.040, Vector3(0, 0.055, 0), Dressing.mat("enamel"), 32)
			BackRoom.tube(h, 0.135, 0.150, 0.014, Vector3(0, 0.081, 0), Dressing.mat("enamel"), 32)
			BackRoom.tube(h, 0.018, 0.018, 0.02, Vector3(0, 0.095, 0), Dressing.mat("red"), 14)
			BackRoom.box(h, Vector3(0.012, 0.12, 0.004), Vector3(0.03, -0.055, -0.108), Dressing.mat("black"))
	return h


static func _hats(d: Node3D) -> void:
	var at := HAT_ROOM
	var brick := TownBuilder.facade(Color(0.20, 0.17, 0.22), 130.0, 0.4)
	_shell(d, at, 7.9, 10.5, 1.9, "hats", Color(0.75, 0.6, 1.0), brick, TownBuilder.inside(0, Color(0.30, 0.20, 0.38), Color(0.18, 0.10, 0.24), 0.7), TownBuilder.inside(1, Color(0.24, 0.15, 0.09), Color(0.14, 0.08, 0.05), 0.6), 0)
	var n := _open(d, "hats")
	Dressing.trim(n, at, Vector3(7.9, 3.2, 8.4), 1.9, 1.1, "dark")
	BackRoom.bulb(n, at + Vector3(-1.4, 2.5, -1.0), Color(1.0, 0.78, 0.55), 3.0, 6.5)
	BackRoom.bulb(n, at + Vector3(1.6, 2.4, 2.0), Color(0.85, 0.65, 1.0), 2.2, 5.5)
	TownBuilder.solid(n, Vector3(3.4, 1.0, 0.6), at + Vector3(-1.2, 0.5, 2.5), Dressing.mat("dark"))
	BackRoom.box(n, Vector3(3.5, 0.05, 0.72), at + Vector3(-1.2, 1.02, 2.5), Dressing.mat("wood"))
	BackRoom.box(n, Vector3(0.42, 0.24, 0.36), at + Vector3(-2.5, 1.16, 2.55), Dressing.mat("gold"))
	# hats on heads. The heads are for display, and mind being touched.
	var skulls: Array[String] = ["skull", "skull_old", "skull_clean", "skull"]
	for i in 4:
		var p := at + Vector3(-3.2 + i * 1.25, 0, -0.5 - (i % 2) * 0.7)
		BackRoom.tube(n, 0.20, 0.24, 0.04, p + Vector3(0, 0.02, 0), Dressing.mat("dark"), 20)
		TownBuilder.solid(n, Vector3(0.16, 1.15, 0.16), p + Vector3(0, 0.58, 0), Dressing.mat("wood")).get_child(0).visible = false
		BackRoom.tube(n, 0.03, 0.045, 1.15, p + Vector3(0, 0.60, 0), Dressing.mat("wood"), 14)
		TownBuilder._model(n, skulls[i], p + Vector3(0, 1.31, 0), 0.27).rotation.y = PI
		var h := hat(HATS[i + 1])
		n.add_child(h)
		h.position = p + Vector3(0, 1.425, 0)
		h.rotation = Vector3(-0.06, 0.4 * i, 0.05)
	for row in 3:                                                            # shelves of boxes, and hats nobody will buy
		var y := 0.75 + row * 0.72
		BackRoom.box(n, Vector3(7.0, 0.04, 0.42), at + Vector3(0, y, 3.95), Dressing.mat("wood"))
		for i in 8:
			var p := at + Vector3(-3.1 + i * 0.88, y + 0.02, 3.95)
			if (i + row) % 3 == 0:
				var h := hat(HATS[1 + (i + row * 2) % 4])
				n.add_child(h)
				h.position = p + Vector3(0, 0.12, 0)
				h.rotation.y = i * 1.3
			else:
				BackRoom.tube(n, 0.17, 0.17, 0.24, p + Vector3(0, 0.12, 0), Dressing.mat(["velvet", "green", "cloth", "blue"][(i + row) % 4]), 24)
				BackRoom.tube(n, 0.18, 0.18, 0.05, p + Vector3(0, 0.26, 0), Dressing.mat("cloth"), 24)
	BackRoom.box(n, Vector3(0.05, 1.7, 0.9), at + Vector3(-3.92, 1.35, -2.2), Dressing.mat("gold"))
	BackRoom.box(n, Vector3(0.02, 1.55, 0.76), at + Vector3(-3.885, 1.35, -2.2), Dressing.mat("tin"))
	Dressing.sofa(n, at + Vector3(3.2, 0, 1.2), -PI / 2, 1.6, "velvet")
	Dressing.sconce(n, at + Vector3(3.9, 1.9, 2.6), -PI / 2, Color(1.0, 0.7, 0.5), false)
	Signs.framed(n, "p_vote", at + Vector3(3.92, 1.9, -1.2), 0.6, -PI / 2, 0.03)
	Dressing.litter(n, at, Vector2(6, 6), 14, 301)
	Dressing.gather(n)


# ---------------------------------------------------------------- the Gutter Spa

static func _spa(d: Node3D) -> void:
	var at := SPA
	var brick := TownBuilder.facade(Color(0.16, 0.22, 0.20), 131.0, 0.4)
	_shell(d, at, 7.9, 12.5, 1.9, "spa", Color(0.45, 1.0, 0.75), brick, TownBuilder.inside(3, Color(0.24, 0.36, 0.33), Color.BLACK, 0.9), TownBuilder.inside(2, Color(0.30, 0.38, 0.35), Color(0.10, 0.16, 0.15), 0.8), 1)
	var n := _open(d, "spa")
	Dressing.trim(n, at, Vector3(7.9, 3.2, 8.4), 1.9, 1.1, "green")
	var grid := PackedVector3Array()                                          # tiles
	var sizes := PackedVector3Array()
	for i in 21:
		grid.append(at + Vector3(-3.9 + i * 0.39, 0.95, 4.17))
		sizes.append(Vector3(0.012, 1.9, 0.01))
	for i in 5:
		grid.append(at + Vector3(0, 0.38 * (i + 1), 4.17))
		sizes.append(Vector3(7.9, 0.012, 0.01))
	var line := BoxMesh.new()
	line.material = Dressing.mat("iron")
	Dressing.many(n, line, grid, sizes)
	# the bath: sunk in a tiled step, round, and warmer than it should be
	var bath := at + Vector3(-1.4, 0, 1.6)
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var b := TownBuilder.solid(n, Vector3(0.90, 0.62, 0.24), bath + Vector3(cos(a) * 1.72, 0.31, sin(a) * 1.72), Dressing.mat("enamel"))
		b.rotation.y = -a + PI / 2
	BackRoom.tube(n, 1.86, 1.86, 0.05, bath + Vector3(0, 0.02, 0), Dressing.mat("copper"), 40)
	var soup := StandardMaterial3D.new()
	soup.albedo_color = Color(0.16, 0.30, 0.13, 0.94)
	soup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soup.roughness = 0.05
	soup.emission_enabled = true
	soup.emission = Color(0.20, 0.55, 0.22)
	soup.emission_energy_multiplier = 0.35
	BackRoom.tube(n, 1.62, 1.62, 0.02, bath + Vector3(0, 0.50, 0), soup, 40)
	for i in 5:                                                              # other bathers, or parts of them
		var a := i * 1.31 + 0.4
		TownBuilder._model(n, ["knee_old", "foot_dark", "hand_old", "big_toe", "nose_hook"][i] if ResourceLoader.exists(PartModel.LIGHT % ["knee_old", "foot_dark", "hand_old", "big_toe", "nose_hook"][i]) else "foot", bath + Vector3(cos(a) * 1.0, 0.52, sin(a) * 1.0), [0.16, 0.26, 0.20, 0.10, 0.10][i]).rotation = Vector3(-0.7, a, 0.2)
	for i in 26:
		var a := i * 2.4
		BackRoom.tube(n, 0.012 + 0.012 * (i % 3), 0.012 + 0.012 * (i % 3), 0.012, bath + Vector3(cos(a) * sqrt(i / 26.0) * 1.5, 0.515, sin(a) * sqrt(i / 26.0) * 1.5), Dressing.glass(Color(0.7, 1.0, 0.75, 0.4)), 10)
	var steam := CPUParticles3D.new()
	var puff := QuadMesh.new()
	puff.size = Vector2(1.1, 1.1)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(0.75, 1.0, 0.82, 0.05)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	sm.albedo_texture = soft
	puff.material = sm
	steam.mesh = puff
	steam.amount = 26
	steam.lifetime = 4.0
	steam.preprocess = 4.0
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = Vector3(1.2, 0.05, 1.2)
	steam.gravity = Vector3(0, 0.12, 0)
	steam.initial_velocity_min = 0.1
	steam.initial_velocity_max = 0.3
	steam.direction = Vector3.UP
	steam.add_to_group("moves")
	n.add_child(steam)
	steam.position = bath + Vector3(0, 0.6, 0)
	for i in 4:
		Dressing.pipe(n, [at + Vector3(-3.8 + i * 0.16, 3.1, 4.05), at + Vector3(-3.8 + i * 0.16, 1.0 + i * 0.1, 4.05), bath + Vector3(-0.6 + i * 0.3, 1.0 + i * 0.1, 1.85), bath + Vector3(-0.6 + i * 0.3, 0.68, 1.6)], 0.03)
	BackRoom.bulb(n, bath + Vector3(0, 0.9, 0), Color(0.45, 1.0, 0.55), 1.8, 4.0)
	BackRoom.bulb(n, at + Vector3(1.8, 2.5, -1.6), Color(1.0, 0.82, 0.60), 2.6, 6.0)
	TownBuilder.solid(n, Vector3(0.6, 1.0, 1.8), at + Vector3(3.0, 0.5, 1.4), Dressing.mat("green"))
	BackRoom.box(n, Vector3(0.72, 0.05, 1.95), at + Vector3(3.0, 1.02, 1.4), Dressing.mat("copper"))
	for i in 5:                                                              # folded towels, and one folded man
		BackRoom.box(n, Vector3(0.40, 0.07, 0.30), at + Vector3(3.0, 1.09 + i * 0.075, 2.0), Dressing.mat(["enamel", "cloth", "enamel", "green", "enamel"][i]))
	for i in 5:
		BackRoom.box(n, Vector3(0.03, 0.08, 0.03), at + Vector3(-3.75, 1.75, -3.2 + i * 0.5), Dressing.mat("copper"))
		BackRoom.box(n, Vector3(0.06, 1.05, 0.34), at + Vector3(-3.80, 1.20, -3.2 + i * 0.5), Dressing.mat("enamel" if i != 3 else "cloth"))
	Signs.put(n, "spa_rules", at + Vector3(3.92, 1.8, -1.4), 0.95, -PI / 2, 0.02)
	Signs.put(n, "wash_hands", at + Vector3(1.6, 2.2, 4.15), 0.7, PI)
	Dressing.gather(n)


# ---------------------------------------------------------------- Hogg & Daughter & Hogg

static func _butcher(d: Node3D) -> void:
	var at := BUTCHER
	var brick := TownBuilder.facade(Color(0.30, 0.11, 0.09), 132.0, 0.4)
	_shell(d, at, 8.4, 9.5, 2.1, "butcher", Color(1.0, 0.4, 0.35), brick, TownBuilder.inside(3, Color(0.42, 0.40, 0.36), Color.BLACK, 0.95), TownBuilder.inside(2, Color(0.42, 0.40, 0.36), Color(0.26, 0.06, 0.06), 0.8), 2)
	var n := _open(d, "butcher")
	Dressing.trim(n, at, Vector3(8.4, 3.2, 8.4), 2.1, 1.1, "wood")
	BackRoom.bulb(n, at + Vector3(-1.5, 2.6, 0.2), Color(0.95, 0.97, 1.0), 3.4, 6.5)
	BackRoom.bulb(n, at + Vector3(2.0, 2.5, -1.8), Color(1.0, 0.72, 0.52), 2.4, 5.5)
	# counter with a cold window
	TownBuilder.solid(n, Vector3(5.2, 0.95, 0.9), at + Vector3(-1.3, 0.48, 1.7), Dressing.mat("enamel"))
	BackRoom.box(n, Vector3(5.3, 0.05, 1.0), at + Vector3(-1.3, 0.97, 1.7), Dressing.mat("tin"))
	BackRoom.box(n, Vector3(5.2, 0.42, 0.02), at + Vector3(-1.3, 1.20, 1.28), Dressing.glass(Color(0.7, 0.85, 0.9, 0.16)))
	var goods: Array[String] = ["liver", "kidney", "foot", "tongue_long", "heart", "stomach", "hand_big", "kidney_stone", "ear_long", "liver"]
	for i in goods.size():
		var m := TownBuilder._model(n, goods[i], at + Vector3(-3.6 + (i % 5) * 0.72, 1.07, 1.52 + (i / 5) * 0.32), 0.24)
		m.rotation = Vector3(-PI / 2 + 0.25, i * 0.9, 0)
		BackRoom.box(n, Vector3(0.11, 0.07, 0.004), at + Vector3(-3.6 + (i % 5) * 0.72, 1.05, 1.31), Dressing.mat("paper"))
	# the scales
	var sc := at + Vector3(0.75, 0.99, 1.7)
	BackRoom.box(n, Vector3(0.42, 0.10, 0.34), sc + Vector3(0, 0.05, 0), Dressing.mat("red"))
	BackRoom.tube(n, 0.22, 0.15, 0.05, sc + Vector3(0, 0.14, 0), Dressing.mat("tin"), 24)
	BackRoom.tube(n, 0.17, 0.17, 0.06, sc + Vector3(0, 0.42, 0.14), Dressing.mat("enamel"), 24).rotation.x = PI / 2
	BackRoom.box(n, Vector3(0.012, 0.14, 0.01), sc + Vector3(0.02, 0.46, 0.105), Dressing.mat("red")).rotation.z = -0.7
	# hooks, on a rail that goes nowhere hygienic
	for z: float in [3.2, 3.8]:
		BackRoom.box(n, Vector3(7.6, 0.05, 0.05), at + Vector3(0, 2.75, z), Dressing.mat("iron"))
	var meat: Array[String] = ["leg_full", "ribcage", "arm", "leg_long_clean", "torso", "arm_brown", "ribcage", "leg_taped_dark"]
	for i in meat.size():
		var p := at + Vector3(-3.5 + i * 0.98, 0, 3.2 + 0.6 * (i % 2))
		BackRoom.tube(n, 0.008, 0.008, 0.4, p + Vector3(0, 2.55, 0), Dressing.mat("tin"), 6)
		TownBuilder._model(n, meat[i], p + Vector3(0, 1.86, 0), 1.05).rotation.y = i * 1.1
	# block, cleaver, sausages of great length
	TownBuilder.solid(n, Vector3(0.9, 0.85, 0.7), at + Vector3(3.2, 0.42, 1.9), Dressing.mat("pine"))
	BackRoom.box(n, Vector3(0.95, 0.10, 0.75), at + Vector3(3.2, 0.88, 1.9), Dressing.mat("wood"))
	var cleaver := BackRoom.box(n, Vector3(0.24, 0.14, 0.008), at + Vector3(3.15, 1.00, 1.9), Dressing.mat("tin"))
	cleaver.rotation = Vector3(0, 0.5, -0.25)
	BackRoom.box(n, Vector3(0.16, 0.035, 0.028), at + Vector3(3.34, 1.05, 1.80), Dressing.mat("dark")).rotation = Vector3(0, 0.5, -0.25)
	for i in 22:
		var u := i / 21.0
		var p := at + Vector3(-4.0 + u * 5.0, 2.55 - absf(sin(u * PI * 3.0)) * 0.42, -3.9)
		var link := BackRoom.tube(n, 0.034, 0.034, 0.17, p, Dressing.mat("red"), 10)
		link.rotation.z = PI / 2 + cos(u * PI * 3.0) * 0.9 * signf(sin(u * PI * 3.0))
	Signs.put(n, "weigh", at + Vector3(0.3, 2.25, 4.15), 1.3, PI)
	Signs.framed(n, "p_lost", at + Vector3(-4.12, 1.9, -1.0), 0.6, PI / 2, -0.04)
	Dressing.litter(n, at + Vector3(0, 0, -1), Vector2(7, 5), 18, 303)
	Dressing.gather(n)


# ---------------------------------------------------------------- the Lost Limb Office

## One shop on the far side of the street. Everything in it is placed as if the street were at -z, like our own side; the
## holder is turned round. Returns the node for what's inside.
static func _across(town: Node3D, name_: String, sign_: String, emblem: String, high: float, colour: Color, glow: Color, paper: Material, floor_: Material, kind: String) -> Node3D:
	var plot: Array = Ways.ACROSS[name_]
	var w: float = plot[1]
	var turned := Node3D.new()
	town.add_child(turned)
	turned.position = Vector3(plot[0] + w * 0.5, FLOOR, -9.9)
	turned.rotation.y = PI
	var brick := TownBuilder.facade(colour, w + high, 0.36)
	var size := Vector3(w - 0.6, 3.2, 7.8)
	TownBuilder.room(turned, Vector3.ZERO, size, 2.0, 1.1, paper, floor_, brick, Vector2(-1.6, 3.4))
	TownBuilder.solid(turned, Vector3(w - 0.05, high - 3.55, 8.0), Vector3(0, 3.4 + (high - 3.55) * 0.5, 0), brick)
	for s: float in [-1.0, 1.0]:
		TownBuilder.solid(turned, Vector3(0.10, 3.5, 7.9), Vector3(s * (w * 0.5 - 0.08), 1.75, 0), brick)
	TownBuilder._open_front(turned, sign_, Vector3(0, 3.0, -4.05), Vector3(-1.6, 1.45, -3.98), 3.4, glow)
	TownBuilder.crown(town, turned.position + Vector3(0, high * 0.5 - FLOOR, 0), Vector3(w, high, 8.0), int(w))
	Signs.emblem(town, emblem, turned.position + Vector3(w * 0.42, 3.75, 4.0), 0.75, 0.0)
	var n := _open(turned, name_)
	Dressing.trim(n, Vector3.ZERO, size, 2.0, 1.1, kind)
	return n


static func _counter(n: Node3D, at: Vector3, w: float, body: String, top: String) -> void:
	TownBuilder.solid(n, Vector3(w, 1.0, 0.6), at + Vector3(0, 0.5, 0), Dressing.mat(body))
	BackRoom.box(n, Vector3(w + 0.1, 0.05, 0.72), at + Vector3(0, 1.02, 0), Dressing.mat(top))


static func _office(town: Node3D) -> void:
	var n := _across(town, "lost", "lost_limb", "arm_pale", 12.0, Color(0.24, 0.24, 0.28), Color(1.0, 0.95, 0.7), TownBuilder.inside(3, Color(0.36, 0.36, 0.28), Color.BLACK, 0.8), TownBuilder.inside(2, Color(0.30, 0.31, 0.29), Color(0.16, 0.17, 0.16), 0.8), "green")
	for x: float in [-2.4, 1.4]:                                              # strip lights that have seen things
		BackRoom.box(n, Vector3(1.5, 0.05, 0.18), Vector3(x, 3.12, -0.3), Dressing.mat("tin"))
		BackRoom.box(n, Vector3(1.4, 0.03, 0.05), Vector3(x, 3.08, -0.3), Dressing.glow(Color(0.85, 1.0, 0.86), 2.2))
		BackRoom.bulb(n, Vector3(x, 2.8, -0.3), Color(0.85, 1.0, 0.86), 2.3, 6.0)
	TownBuilder.solid(n, Vector3(8.3, 1.05, 0.5), Vector3(0, 0.52, 1.1), Dressing.mat("green"))
	BackRoom.box(n, Vector3(8.35, 0.05, 0.66), Vector3(0, 1.07, 1.08), Dressing.mat("wood"))
	for i in 15:                                                             # bars, to protect the public from the forms
		if absi(i - 7) > 1:
			BackRoom.tube(n, 0.012, 0.012, 1.1, Vector3(-3.95 + i * 0.565, 1.65, 1.1), Dressing.mat("gold"), 6)
	BackRoom.box(n, Vector3(8.3, 0.06, 0.06), Vector3(0, 2.2, 1.1), Dressing.mat("gold"))
	var shelf: Array[String] = ["foot", "hand", "arm", "ear", "leg_short_clean", "nose", "teeth", "foot_dark", "hand_old", "ear_long", "arm_dark", "femur_clean", "hand_big", "foot_three", "skull_old", "kidney"]
	for row in 4:                                                            # pigeonholes, one with a pigeon-toed foot
		BackRoom.box(n, Vector3(8.2, 0.035, 0.55), Vector3(0, 0.35 + row * 0.66, 3.55), Dressing.mat("wood"))
		for i in 10:
			if row == 0:
				BackRoom.box(n, Vector3(0.03, 2.7, 0.55), Vector3(-4.1 + i * 0.91, 1.35, 3.55), Dressing.mat("wood"))
			if (i * 7 + row * 3) % 5 != 0:
				var part := shelf[(i + row * 5) % shelf.size()]
				var p := Vector3(-3.64 + i * 0.90, 0.60 + row * 0.66, 3.48)
				TownBuilder._model(n, part if ResourceLoader.exists(PartModel.LIGHT % part) else "foot", p, 0.42).rotation.y = i * 1.7
				BackRoom.box(n, Vector3(0.10, 0.07, 0.003), p + Vector3(0.22, -0.17, -0.25), Dressing.mat("paper")).rotation.z = 0.2
	for i in 5:                                                              # waiting. One chair is taken by a pair of legs.
		Dressing.chair(n, Vector3(-3.75, 0, -3.0 + i * 0.62), PI / 2, "green")
	TownBuilder._model(n, "leg_long_clean", Vector3(-3.55, 0.62, -1.76), 0.95).rotation = Vector3(0, PI / 2, 0.15)
	TownBuilder.solid(n, Vector3(0.24, 1.1, 0.24), Vector3(3.4, 0.55, -1.9), Dressing.mat("red"))
	BackRoom.tube(n, 0.17, 0.17, 0.16, Vector3(3.4, 1.18, -1.9), Dressing.mat("red"), 20)
	TownBuilder._model(n, "tongue_long", Vector3(3.27, 1.12, -1.9), 0.20).rotation = Vector3(0, -PI / 2, 0)      # the ticket comes out here
	Signs.put(n, "now_serving", Vector3(-0.2, 2.72, 1.02), 1.2, PI)
	Signs.framed(n, "p_lost", Vector3(-4.12, 1.95, -0.2), 0.62, PI / 2, 0.02)
	Signs.framed(n, "p_survey", Vector3(4.12, 1.9, -0.6), 0.55, -PI / 2, -0.03)
	Dressing.boxes(n, Vector3(3.3, 0, 2.6), 0.2, [Vector3(0.8, 0.6, 0.6), Vector3(0.6, 0.4, 0.5)])
	Dressing.litter(n, Vector3(0, 0, -1.4), Vector2(7, 4), 34, 305)
	Dressing.gather(n)


# ---------------------------------------------------------------- teeth and lamps

static func _teeth_lamps(town: Node3D) -> void:
	var n := _across(town, "teeth_lamps", "teeth_lamps", "tooth_gold", 11.5, Color(0.29, 0.16, 0.12), Color(1.0, 0.75, 0.3), TownBuilder.inside(0, Color(0.40, 0.26, 0.10), Color(0.26, 0.14, 0.06), 0.7), TownBuilder.inside(1, Color(0.24, 0.15, 0.09), Color(0.14, 0.08, 0.05), 0.6), "gold")
	_counter(n, Vector3(-1.0, 0, 1.3), 5.0, "dark", "wood")
	BackRoom.bulb(n, Vector3(-1.8, 2.4, -0.6), Color(1.0, 0.70, 0.36), 2.8, 6.0)
	BackRoom.bulb(n, Vector3(2.2, 2.4, 0.8), Color(1.0, 0.80, 0.50), 2.2, 5.5)
	for i in 11:                                                             # a ceiling full of smiles, each with a bulb in it
		var p := Vector3(-3.6 + (i % 4) * 2.3 + (i / 4) * 0.5, 2.55 - 0.25 * (i % 3), -2.9 + (i / 4) * 1.9)
		BackRoom.tube(n, 0.006, 0.006, 3.15 - p.y, Vector3(p.x, (3.15 + p.y) * 0.5, p.z), Dressing.mat("black"), 5)
		BackRoom.tube(n, 0.05, 0.05, 0.09, p - Vector3(0, 0.02, 0), Dressing.glow(Color(1.0, 0.72, 0.38), 3.0), 10)
		TownBuilder._model(n, ["teeth", "teeth_gold", "teeth_perfect", "teeth_gappy", "teeth_rotten"][i % 5], p - Vector3(0, 0.08, 0), 0.30).rotation.y = i * 1.3
	for i in 3:                                                              # standard lamps: a femur, a molar, a shade
		var p := Vector3([-3.4, 2.1, 3.5][i], 0, [-0.8, -0.7, -2.4][i])
		BackRoom.tube(n, 0.19, 0.22, 0.04, p + Vector3(0, 0.02, 0), Dressing.mat("gold"), 20)
		TownBuilder._model(n, "femur_clean", p + Vector3(0, 0.66, 0), 1.25)
		TownBuilder._model(n, "tooth_gold", p + Vector3(0, 1.38, 0), 0.24)
		BackRoom.tube(n, 0.13, 0.26, 0.26, p + Vector3(0, 1.62, 0), Dressing.glow(Color(0.95, 0.62, 0.32), 0.8), 24)
	for row in 3:
		BackRoom.box(n, Vector3(7.8, 0.04, 0.40), Vector3(0, 0.8 + row * 0.7, 3.65), Dressing.mat("wood"))
		for i in 9:
			TownBuilder._model(n, ["tooth", "teeth_gold", "tooth_gold", "teeth", "tooth_rotten", "teeth_perfect"][(i + row) % 6], Vector3(-3.6 + i * 0.9, 0.96 + row * 0.7, 3.62), 0.24).rotation.y = PI + sin(i * 2.0 + row) * 0.4
	Dressing.gather(n)


# ---------------------------------------------------------------- Skin Laundry

static func _laundry(town: Node3D) -> void:
	var n := _across(town, "laundry", "laundry", "skin", 9.0, Color(0.20, 0.22, 0.21), Color(0.45, 0.9, 1.0), TownBuilder.inside(3, Color(0.34, 0.42, 0.44), Color.BLACK, 0.9), TownBuilder.inside(2, Color(0.40, 0.44, 0.44), Color(0.14, 0.24, 0.28), 0.7), "enamel")
	_counter(n, Vector3(0.9, 0, 1.3), 3.2, "blue", "enamel")
	BackRoom.bulb(n, Vector3(-2.4, 2.6, 0.2), Color(0.75, 0.95, 1.0), 3.0, 6.5)
	BackRoom.bulb(n, Vector3(2.6, 2.5, -1.2), Color(1.0, 0.85, 0.66), 2.2, 5.5)
	for i in 5:                                                              # five machines, each with somebody in it
		var p := Vector3(-4.4 + i * 1.02, 0, 3.35)
		TownBuilder.solid(n, Vector3(0.96, 1.15, 0.9), p + Vector3(0, 0.58, 0), Dressing.mat("enamel"))
		BackRoom.tube(n, 0.34, 0.34, 0.05, p + Vector3(0, 0.56, -0.46), Dressing.mat("tin"), 28).rotation.x = PI / 2
		BackRoom.tube(n, 0.28, 0.28, 0.06, p + Vector3(0, 0.56, -0.465), Dressing.mat("black"), 28).rotation.x = PI / 2
		TownBuilder._model(n, ["face", "skin", "face_dark", "skin_sunburn", "face_brown"][i], p + Vector3(0, 0.56, -0.52), 0.42).rotation = Vector3(0, PI, 0.6 * i)
		BackRoom.box(n, Vector3(0.7, 0.10, 0.02), p + Vector3(0, 1.05, -0.46), Dressing.mat("dark"))
	for i in 7:                                                              # the rail. Ready by five.
		var x := -4.2 + i * 0.75
		TownBuilder._model(n, ["skin", "skin_dark", "skin_brown", "skin_sunburn"][i % 4], Vector3(x, 1.75, -0.9 + 0.1 * (i % 2)), 1.45).rotation.y = PI / 2 + 0.2 * sin(i * 2.0)
	BackRoom.tube(n, 0.02, 0.02, 5.4, Vector3(-1.9, 2.55, -0.85), Dressing.mat("tin"), 8).rotation.z = PI / 2
	TownBuilder.solid(n, Vector3(1.5, 0.08, 0.42), Vector3(3.7, 0.92, -0.9), Dressing.mat("cloth"))
	for s: float in [-0.5, 0.5]:
		BackRoom.box(n, Vector3(0.04, 0.95, 0.04), Vector3(3.7 + s, 0.45, -0.9), Dressing.mat("tin")).rotation.z = s * 0.7
	TownBuilder._model(n, "face_brown", Vector3(3.5, 1.0, -0.9), 0.34).rotation.x = -PI / 2                # being ironed
	BackRoom.box(n, Vector3(0.26, 0.10, 0.14), Vector3(3.95, 1.01, -0.9), Dressing.mat("iron"))
	Signs.put(n, "stitch", Vector3(2.8, 2.1, 3.84), 0.9, PI)
	Dressing.litter(n, Vector3.ZERO, Vector2(8, 5), 14, 311)
	Dressing.gather(n)


# ---------------------------------------------------------------- Restaurant Moi: one chef, one ingredient

static func _moi(town: Node3D) -> void:
	var n := _across(town, "moi", "moi", "tongue_long", 13.0, Color(0.33, 0.13, 0.10), Color(1.0, 0.35, 0.35), TownBuilder.inside(0, Color(0.34, 0.07, 0.10), Color(0.20, 0.03, 0.06), 0.4), TownBuilder.inside(1, Color(0.16, 0.09, 0.06), Color(0.09, 0.05, 0.03), 0.3), "gold")
	BackRoom.bulb(n, Vector3(-1.2, 2.4, -1.2), Color(1.0, 0.60, 0.36), 2.6, 6.0)
	BackRoom.bulb(n, Vector3(0.5, 2.5, 2.4), Color(1.0, 0.85, 0.66), 2.6, 5.0)
	_counter(n, Vector3(-0.4, 0, 1.5), 5.6, "velvet", "stone")
	for i in 3:                                                              # three tables. Booked until the chef runs out.
		var p := Vector3([-3.3, -2.35, 3.4][i], 0, [-2.6, -0.5, -0.6][i])
		if i == 1:
			p = Vector3(-0.9, 0, -1.7)
		TownBuilder._table(n, p, 0.48)
		BackRoom.tube(n, 0.50, 0.56, 0.05, p + Vector3(0, 0.76, 0), Dressing.mat("enamel"), 28)
		BackRoom.tube(n, 0.19, 0.19, 0.015, p + Vector3(0, 0.79, 0), Dressing.mat("china"), 24)
		BackRoom.tube(n, 0.02, 0.03, 0.14, p + Vector3(0.28, 0.85, 0.1), Dressing.mat("gold"), 10)
		BackRoom.tube(n, 0.012, 0.012, 0.05, p + Vector3(0.28, 0.94, 0.1), Dressing.glow(Color(1.0, 0.7, 0.3), 4.0), 8)
		TownBuilder._model(n, ["ear", "finger_pale", "big_toe"][i], p + Vector3(0, 0.84, 0), 0.10)
		Dressing.chair(n, p + Vector3(0, 0, 0.78), PI, "velvet")
	var lid := MeshInstance3D.new()                                          # the silver lid, on the counter's end
	var dome := SphereMesh.new()
	dome.radius = 0.2
	dome.height = 0.2
	dome.is_hemisphere = true
	dome.material = Dressing.mat("tin")
	lid.mesh = dome
	n.add_child(lid)
	lid.position = Vector3(-2.35, 1.06, 1.45)
	for i in 6:                                                              # portraits of the menu
		TownBuilder._portrait(n, Vector3(-3.6 + i * 1.35, 2.15, 3.84), PI, ["ear", "foot", "kidney", "arm", "nose", "big_toe"][i], 0.0)
	Dressing.bottles(n, Vector3(0, 1.15, 3.6), 6.0, 0.0, 41)
	BackRoom.box(n, Vector3(6.4, 0.04, 0.36), Vector3(0, 1.13, 3.65), Dressing.mat("gold"))
	Dressing.gather(n)


# ---------------------------------------------------------------- Pawl's Paws, Claws and Pawn

static func _pawl(town: Node3D) -> void:
	var n := _across(town, "pawl", "pawl", "hand_big", 10.0, Color(0.25, 0.20, 0.15), Color(0.6, 1.0, 0.5), TownBuilder.inside(0, Color(0.18, 0.24, 0.15), Color(0.10, 0.14, 0.08), 0.9), TownBuilder.inside(1, Color(0.26, 0.17, 0.10), Color(0.14, 0.09, 0.05), 0.8), "wood")
	_counter(n, Vector3(-0.6, 0, 1.3), 6.4, "wood", "green")
	BackRoom.bulb(n, Vector3(-2.2, 2.4, -0.4), Color(0.85, 1.0, 0.65), 2.6, 6.0)
	BackRoom.bulb(n, Vector3(2.6, 2.4, 0.4), Color(1.0, 0.75, 0.45), 2.4, 6.0)
	var bits: Array[String] = ["hand", "foot_dark", "ear_long", "arm_brown", "nose_hook", "skull", "hand_old", "teeth_gold", "femur", "foot", "hand_painted", "kidney_stone", "brain_grey", "hand_big"]
	for row in 4:
		BackRoom.box(n, Vector3(9.6, 0.04, 0.42), Vector3(0, 0.5 + row * 0.68, 3.62), Dressing.mat("wood"))
		for i in 11:
			if (i * 5 + row) % 7 != 0:
				TownBuilder._model(n, bits[(i * 3 + row) % bits.size()], Vector3(-4.5 + i * 0.9, 0.74 + row * 0.68, 3.58), 0.40).rotation.y = i * 1.9
	TownBuilder.solid(n, Vector3(0.7, 1.9, 1.3), Vector3(-3.6, 0.95, -0.5), Dressing.glass(Color(0.6, 0.9, 0.8, 0.16)))      # the good stuff
	BackRoom.box(n, Vector3(0.76, 0.5, 1.36), Vector3(-3.6, 0.25, -0.5), Dressing.mat("wood"))
	for i in 6:
		TownBuilder._model(n, ["hand_tony", "hand_palm", "hand", "teeth_perfect", "hand_six", "eye_amber"][i], Vector3(-3.6, 0.70 + (i / 2) * 0.48, -0.8 + (i % 2) * 0.6), 0.28).rotation.y = -PI / 2
	BackRoom.tube(n, 0.55, 0.30, 2.6, Vector3(3.7, 1.5, -0.2), Dressing.mat("blue"), 14).rotation = Vector3(0.0, 0.0, 0.12)    # the boat he pawned to himself
	BackRoom.box(n, Vector3(0.10, 2.9, 0.10), Vector3(3.2, 1.45, -0.2), Dressing.mat("wood"))
	Dressing.boxes(n, Vector3(4.1, 0, 2.5), 0.3, [Vector3(0.9, 0.6, 0.7), Vector3(0.6, 0.5, 0.5)])
	Signs.framed(n, "p_wanted", Vector3(4.42, 1.9, 1.6), 0.6, -PI / 2, 0.03)
	Dressing.litter(n, Vector3.ZERO, Vector2(8, 5), 20, 313)
	Dressing.gather(n)


# ---------------------------------------------------------------- Doctor Oops

static func _oops(town: Node3D) -> void:
	var n := _across(town, "oops", "oops", "heart", 8.5, Color(0.30, 0.19, 0.17), Color(0.4, 1.0, 0.75), TownBuilder.inside(3, Color(0.40, 0.48, 0.42), Color.BLACK, 1.0), TownBuilder.inside(2, Color(0.42, 0.46, 0.42), Color(0.28, 0.07, 0.07), 0.9), "green")
	BackRoom.bulb(n, Vector3(-1.6, 2.3, -0.5), Color(0.92, 1.0, 0.95), 3.4, 5.5)
	BackRoom.bulb(n, Vector3(1.8, 2.5, 1.6), Color(0.80, 1.0, 0.88), 2.0, 5.0)
	BackRoom.tube(n, 0.42, 0.50, 0.12, Vector3(-1.6, 2.62, -0.5), Dressing.mat("tin"), 28)
	BackRoom.tube(n, 0.36, 0.36, 0.02, Vector3(-1.6, 2.55, -0.5), Dressing.glow(Color(0.95, 1.0, 0.95), 2.4), 28)
	TownBuilder.solid(n, Vector3(0.85, 0.85, 1.95), Vector3(-1.6, 0.42, -0.5), Dressing.mat("tin"))
	BackRoom.box(n, Vector3(0.80, 0.10, 1.90), Vector3(-1.6, 0.90, -0.5), Dressing.mat("green"))
	for z: float in [-1.0, 0.1]:
		BackRoom.box(n, Vector3(0.90, 0.02, 0.07), Vector3(-1.6, 0.96, z), Dressing.mat("dark"))
	TownBuilder.solid(n, Vector3(6.6, 0.95, 0.55), Vector3(0, 0.48, 3.5), Dressing.mat("enamel"))
	for i in 8:                                                              # jars of what was left over
		Dressing.jar(n, ["kidney", "ear", "heart_small", "stomach", "nose", "finger", "liver", "big_toe"][i], Vector3(-3.0 + i * 0.82, 1.08, 3.5), 0.12, 0.30)
	for i in 7:                                                              # tools, a fork among them
		BackRoom.box(n, Vector3(0.02, 0.24 + 0.05 * (i % 3), 0.02), Vector3(-3.0 + i * 0.16, 1.85, 3.84), Dressing.mat("tin")).rotation.z = 0.05 * sin(i * 3.0)
	TownBuilder._model(n, "ribcage_clean", Vector3(2.9, 1.25, 0.6), 0.6)
	TownBuilder._model(n, "skull_clean", Vector3(2.9, 1.72, 0.6), 0.27)
	TownBuilder._model(n, "spine_clean", Vector3(2.9, 0.85, 0.65), 0.7)
	BackRoom.tube(n, 0.02, 0.02, 1.6, Vector3(2.9, 0.8, 0.75), Dressing.mat("tin"), 8)
	TownBuilder.solid(n, Vector3(0.5, 0.7, 0.5), Vector3(0.4, 0.35, 2.3), Dressing.mat("tin")).get_child(0).visible = false
	BackRoom.tube(n, 0.27, 0.22, 0.68, Vector3(0.4, 0.34, 2.3), Dressing.mat("tin"), 20)
	TownBuilder._model(n, "foot_three", Vector3(0.4, 0.74, 2.3), 0.28).rotation.x = 0.9                     # the bin
	Signs.put(n, "wash_hands", Vector3(1.9, 2.1, 3.84), 0.7, PI)
	Dressing.chair(n, Vector3(3.1, 0, -1.6), -PI / 2, "green")
	Dressing.chair(n, Vector3(3.1, 0, -0.9), -PI / 2, "green")
	Dressing.gather(n)


# ---------------------------------------------------------------- eels

static func _eels(town: Node3D) -> void:
	var n := _across(town, "eels", "eels", "intestine", 10.5, Color(0.19, 0.14, 0.12), Color(1.0, 0.55, 0.85), TownBuilder.inside(3, Color(0.20, 0.30, 0.32), Color.BLACK, 1.0), TownBuilder.inside(2, Color(0.28, 0.32, 0.32), Color(0.08, 0.12, 0.13), 1.0), "blue")
	_counter(n, Vector3(1.0, 0, 1.2), 4.2, "blue", "tin")
	BackRoom.bulb(n, Vector3(-1.0, 1.7, 2.6), Color(0.35, 0.95, 0.80), 2.6, 6.0)
	BackRoom.bulb(n, Vector3(1.6, 2.5, -1.4), Color(1.0, 0.66, 0.80), 2.4, 6.0)
	TownBuilder.solid(n, Vector3(9.0, 0.7, 0.8), Vector3(0, 0.35, 3.4), Dressing.mat("stone"))
	TownBuilder.solid(n, Vector3(9.0, 1.2, 0.8), Vector3(0, 1.3, 3.4), Dressing.glass(Color(0.20, 0.75, 0.62, 0.34)))
	for i in 9:                                                              # eels; number four isn't
		var p := Vector3(-3.9 + i * 0.97, 1.05 + 0.5 * absf(sin(i * 1.9)), 3.35)
		if i == 4:
			TownBuilder._model(n, "intestine", p, 0.5)
			continue
		for k in 9:
			var u := k / 8.0
			BackRoom.tube(n, 0.045 * (1.0 - u * 0.6), 0.045 * (1.0 - u * 0.6), 0.13, p + Vector3(-0.42 + u * 0.84, 0.10 * sin(u * 7.0 + i), 0), Dressing.mat("black"), 8).rotation.z = PI / 2 + 0.7 * cos(u * 7.0 + i)
	for i in 3:                                                              # barrels of today's
		var p := Vector3(-3.9 + i * 0.85, 0, -0.2 - 0.5 * (i % 2))
		TownBuilder.solid(n, Vector3(0.6, 0.8, 0.6), p + Vector3(0, 0.4, 0), Dressing.mat("wood")).get_child(0).visible = false
		BackRoom.tube(n, 0.33, 0.30, 0.80, p + Vector3(0, 0.40, 0), Dressing.mat("wood"), 18)
		BackRoom.tube(n, 0.30, 0.30, 0.02, p + Vector3(0, 0.79, 0), Dressing.glass(Color(0.1, 0.3, 0.26, 0.9)), 18)
		for k in 4:
			BackRoom.tube(n, 0.03, 0.04, 0.20, p + Vector3(0.12 * cos(k * 1.7), 0.86, 0.12 * sin(k * 1.7)), Dressing.mat("black"), 8).rotation = Vector3(0.5 * sin(k), 0, 0.5 * cos(k))
	Signs.framed(n, "p_eel", Vector3(4.82, 1.9, -0.8), 0.7, -PI / 2, 0.02)
	Signs.put(n, "neon_eels", Vector3(1.6, 2.45, 3.84), 1.6, PI)
	Dressing.litter(n, Vector3.ZERO, Vector2(8, 5), 10, 315)
	Dressing.gather(n)


# ---------------------------------------------------------------- Vein Alley

static func _hand_club(n: Node3D) -> void:
	var at := VENT
	BackRoom.box(n, Vector3(0.012, 0.36, 0.40), at + Vector3(-0.008, 0.18, 0), Dressing.glow(Color(0.30, 0.13, 0.04), 0.8))      # light from somewhere further in
	for y: float in [0.0, 0.38]:
		BackRoom.box(n, Vector3(0.05, 0.035, 0.50), at + Vector3(-0.02, y, 0), Dressing.mat("tin"))
	for z: float in [-0.23, 0.23]:
		BackRoom.box(n, Vector3(0.05, 0.40, 0.035), at + Vector3(-0.02, 0.19, z), Dressing.mat("tin"))
	var grille := BackRoom.box(n, Vector3(0.02, 0.38, 0.42), at + Vector3(-0.05, 0.03, 0.47), Dressing.mat("iron"))               # taken off, leant beside it
	grille.rotation = Vector3(0.9, 0, 0.1)
	var inside: Array = [                                                    # a duct, then the room: size, middle
		[Vector3(1.3, 0.1, 0.5), Vector3(0.65, -0.05, 0)], [Vector3(1.3, 0.1, 0.5), Vector3(0.65, 0.43, 0)],
		[Vector3(1.3, 0.6, 0.1), Vector3(0.65, 0.2, -0.26)], [Vector3(1.3, 0.6, 0.1), Vector3(0.65, 0.2, 0.26)],
		[Vector3(2.8, 0.1, 3.2), Vector3(2.7, -0.05, 0)], [Vector3(2.8, 0.1, 3.2), Vector3(2.7, 1.65, 0)], [Vector3(0.1, 1.7, 3.2), Vector3(4.05, 0.8, 0)],
		[Vector3(2.8, 1.7, 0.1), Vector3(2.7, 0.8, -1.55)], [Vector3(2.8, 1.7, 0.1), Vector3(2.7, 0.8, 1.55)],
		[Vector3(0.1, 1.7, 1.3), Vector3(1.33, 0.8, -0.87)], [Vector3(0.1, 1.7, 1.3), Vector3(1.33, 0.8, 0.87)], [Vector3(0.1, 1.25, 0.5), Vector3(1.33, 1.03, 0)],
		[Vector3(0.9, 0.34, 0.9), Vector3(2.8, 0.17, 0)]]
	for i in inside.size():
		TownBuilder.solid(n, inside[i][0], at + inside[i][1], Dressing.mat("tin" if i < 4 else ("pine" if i in [4, 12] else "red"))).collision_layer = VENT_LAYER
	var hands: Array = ["hand_dark", "hand_old", "hand_painted", "hand_four", "hand"]
	for i in hands.size():                                                    # round the crate, on their wrists, holding cards
		var a := 0.6 + i * TAU / 5.6
		var p := at + Vector3(2.8 + cos(a) * 0.66, 0.0, sin(a) * 0.66)
		BackRoom.tube(n, 0.10, 0.12, 0.20, p + Vector3(0, 0.10, 0), Dressing.mat("wood"), 14)
		TownBuilder._model(n, hands[i], p + Vector3(0, 0.33, 0), 0.25).rotation.y = -a - PI / 2
		for k in 3:
			BackRoom.box(n, Vector3(0.05, 0.002, 0.07), at + Vector3(2.8 + cos(a + k * 0.16 - 0.16) * 0.34, 0.345, sin(a + k * 0.16 - 0.16) * 0.34), Dressing.mat("enamel")).rotation.y = -a + k * 0.3
	BackRoom.tube(n, 0.02, 0.02, 0.10, at + Vector3(2.8, 0.39, 0), Dressing.mat("enamel"), 10)
	BackRoom.tube(n, 0.002, 0.008, 0.03, at + Vector3(2.8, 0.455, 0), Dressing.glow(Color(1.0, 0.7, 0.3), 5.0), 8)
	var l := BackRoom.bulb(n, at + Vector3(2.8, 0.75, 0), Color(1.0, 0.66, 0.34), 1.3, 3.2)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 20.0
	Signs.put(n, "p_survey", at + Vector3(3.98, 0.95, 0), 0.45, -PI / 2)


static func _alley(town: Node3D) -> void:
	var n := Node3D.new()
	n.name = "alley"
	town.add_child(n)
	var x0 := ALLEY.position.x
	var x1 := ALLEY.end.x
	var mid := (x0 + x1) * 0.5
	Signs.put(n, "st_vein", Vector3(x1 + 0.9, 3.75, -5.72), 1.3)
	Signs.put(n, "st_vein", Vector3(x0 - 0.9, 3.75, -47.38), 1.3, PI)
	# washing: shirts, long johns and one tenant who fell asleep
	for i in 7:
		var z := -9.0 - i * 5.4
		var y := 4.4 + 0.7 * sin(i * 2.0)
		BackRoom.box(n, Vector3(x1 - x0, 0.012, 0.012), Vector3(mid, y, z), Dressing.mat("black"))
		for k in 3:
			var p := Vector3(x0 + 0.55 + k * 0.75, y - 0.36, z)
			if (i * 3 + k) % 5 == 2:
				TownBuilder._model(n, "skin", p + Vector3(0, -0.12, 0), 0.9).rotation.y = 0.15
			else:
				BackRoom.box(n, Vector3(0.46, 0.62 + 0.2 * (k % 2), 0.02), p, Dressing.mat(["cloth", "blue", "red", "enamel", "green"][(i + k) % 5])).rotation.z = 0.05 * sin(i + k * 2.0)
				if k % 2 == 0:
					for s: float in [-1.0, 1.0]:
						BackRoom.box(n, Vector3(0.15, 0.40, 0.02), p + Vector3(s * 0.29, 0.06, 0), Dressing.mat(["cloth", "blue", "red", "enamel", "green"][(i + k) % 5])).rotation.z = s * 0.35
	# bins, boxes, pipes; always at least a metre and a half to walk through
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in 8:
		var left := i % 2 == 0
		var p := Vector3(x0 + 0.42 if left else x1 - 0.42, FLOOR, -8.4 - i * 4.9)
		if i % 3 == 1:
			Dressing.boxes(n, p, rng.randf() * 0.3, [Vector3(0.6, 0.45, 0.55), Vector3(0.5, 0.35, 0.45)])
		else:
			var bin := TownBuilder.solid(n, Vector3(0.6, 0.85, 0.6), p + Vector3(0, 0.42, 0), Dressing.mat("tin"))
			bin.get_child(0).visible = false
			BackRoom.tube(n, 0.29, 0.25, 0.82, p + Vector3(0, 0.41, 0), Dressing.mat("tin"), 20)
			for r in 3:
				BackRoom.tube(n, 0.30, 0.30, 0.02, p + Vector3(0, 0.2 + r * 0.24, 0), Dressing.mat("iron"), 20)
			var lid := BackRoom.tube(n, 0.31, 0.32, 0.05, p + Vector3(0.05, 0.86, 0), Dressing.mat("tin"), 20)
			lid.rotation.z = 0.16
			if i % 4 == 0:
				TownBuilder._model(n, "hand_painted", p + Vector3(-0.1, 0.92, 0.1), 0.24)      # waving, or stuck
	for s: float in [x0 + 0.06, x1 - 0.06]:
		for i in 6:
			Dressing.pipe(n, [Vector3(s, FLOOR, -11.0 - i * 6.3), Vector3(s, 6.8, -11.0 - i * 6.3)], 0.05, "copper" if i % 2 else "iron")
	for i in 4:                                                              # lamps, each a different shade of tired
		var z := -10.5 - i * 10.4
		var c: Color = [Color(1.0, 0.62, 0.30), Color(0.45, 0.95, 0.80), Color(1.0, 0.38, 0.45), Color(1.0, 0.70, 0.36)][i]
		var x := x0 + 0.12 if i % 2 else x1 - 0.12
		BackRoom.box(n, Vector3(0.30, 0.03, 0.03), Vector3(x, 3.1, z), Dressing.mat("iron"))
		BackRoom.tube(n, 0.04, 0.13, 0.10, Vector3(x + (0.16 if i % 2 else -0.16), 3.05, z), Dressing.mat("tin"), 16)
		BackRoom.tube(n, 0.04, 0.04, 0.05, Vector3(x + (0.16 if i % 2 else -0.16), 2.99, z), Dressing.glow(c, 3.0), 10)
		var l := BackRoom.bulb(n, Vector3(x + (0.4 if i % 2 else -0.4), 2.7, z), c, 2.6, 7.5)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 28.0
	# a small door, at knee height, that answers when you knock
	var door := Vector3(x0 + 0.03, FLOOR, -27.5)
	BackRoom.box(n, Vector3(0.05, 1.15, 0.75), door + Vector3(0, 0.58, 0), Dressing.mat("red"))
	BackRoom.box(n, Vector3(0.08, 1.25, 0.06), door + Vector3(0, 0.62, -0.41), Dressing.mat("dark"))
	BackRoom.box(n, Vector3(0.08, 1.25, 0.06), door + Vector3(0, 0.62, 0.41), Dressing.mat("dark"))
	BackRoom.box(n, Vector3(0.03, 0.10, 0.26), door + Vector3(0.03, 0.88, 0), Dressing.mat("black"))
	BackRoom.tube(n, 0.02, 0.02, 0.05, door + Vector3(0.05, 0.5, 0.27), Dressing.mat("gold"), 10).rotation.z = PI / 2
	for i in 9:
		Signs.put(n, ["p_eel", "p_lost", "p_wanted", "p_room", "p_tuesday", "p_vote", "p_survey", "p_lungciano", "p_lost"][i], Vector3(x0 + 0.02 if i % 2 else x1 - 0.02, 1.65 + 0.08 * sin(i * 3.0), -13.0 - i * 3.7), 0.6, PI / 2 if i % 2 else -PI / 2, sin(i * 4.0) * 0.06, 0.0)
	for i in 5:                                                              # fire escapes, going up to nobody
		var y := 3.9 + (i % 2) * 3.0
		var z := -15.0 - i * 6.5
		BackRoom.box(n, Vector3(0.9, 0.05, 2.0), Vector3(x1 - 0.45, y, z), Dressing.mat("iron"))
		for k in 8:
			BackRoom.box(n, Vector3(0.025, 0.8, 0.025), Vector3(x1 - 0.88, y + 0.4, z - 0.95 + k * 0.27), Dressing.mat("iron"))
		BackRoom.box(n, Vector3(0.03, 0.03, 2.0), Vector3(x1 - 0.88, y + 0.8, z), Dressing.mat("iron"))
	_hand_club(n)
	Dressing.litter(n, Vector3(mid, FLOOR + 0.004, -26.5), Vector2(2.2, 38), 80, 307)
	Dressing.gather(n)
