class_name TownBuilder
extends RefCounted
## Builds the first street of Marrow. Everything is in one place: you walk through real doors, nothing loads.
## x runs along the street, the casino and the flats are on the +z side. Pavement height is 0.15.

const FLOOR := 0.15


static func solid(into: Node3D, size: Vector3, at: Vector3, m: Material) -> StaticBody3D:
	var b := StaticBody3D.new()
	into.add_child(b)
	b.position = at
	BackRoom.box(b, size, Vector3.ZERO, m)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	return b


static func facade(colour: Color, number: float, lit := 0.35, shop := 3.7) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/facade.gdshader")
	m.set_shader_parameter("brick", colour)
	m.set_shader_parameter("seed", number)
	m.set_shader_parameter("lit", lit)
	m.set_shader_parameter("shop_height", shop)
	return m


static func inside(kind: int, a: Color, b: Color, stains := 0.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/interior.gdshader")
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("a", a)
	m.set_shader_parameter("b", b)
	m.set_shader_parameter("stains", stains)
	return m


static func ground(colour: Color, slabs: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/street.gdshader")
	m.set_shader_parameter("base", colour)
	m.set_shader_parameter("slabs", 1.0 if slabs else 0.0)
	return m


static func sign_(into: Node3D, text: String, at: Vector3, colour: Color, size := 110, turn := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = colour * 1.5
	l.outline_size = 14
	l.outline_modulate = Color(colour.r * 0.25, colour.g * 0.25, colour.b * 0.25)
	l.position = at
	l.rotation.y = turn
	into.add_child(l)
	return l


static func environment(into: Node3D) -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.040, 0.045, 0.062)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.36, 0.40, 0.55)
	e.ambient_light_energy = 0.95
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.15
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.06
	e.fog_enabled = true
	e.fog_light_color = Color(0.16, 0.14, 0.15)
	e.fog_density = 0.022
	e.ssao_enabled = true
	e.ssr_enabled = true
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.022
	e.volumetric_fog_albedo = Color(0.75, 0.72, 0.70)
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 0.92
	var we := WorldEnvironment.new()
	we.environment = e
	into.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.45, 0.55, 0.85)
	moon.light_energy = 0.16
	moon.rotation = Vector3(-1.0, 0.6, 0)
	into.add_child(moon)


## A loop of road round one block. The numbers match core/ways.gd.
static func street(into: Node3D) -> void:
	var road := ground(Color(0.075, 0.075, 0.085), false)
	var paving := ground(Color(0.15, 0.145, 0.135), true)
	solid(into, Vector3(100, 0.2, 78), Vector3(1, -0.1, -26.5), road)
	for r: Rect2 in [Rect2(-36.4, -49.5, 74.8, 46.0), Rect2(-46, 3.5, 95, 2.4), Rect2(-46, -58.9, 95, 2.4), Rect2(-45.8, -56.5, 2.4, 60), Rect2(45.4, -56.5, 2.4, 60)]:
		_pavement(into, r, paving)
	var line := BackRoom.mat(Color(0.42, 0.38, 0.26), 0.6, 0.6, 2.0)
	for i in 13:
		BackRoom.box(into, Vector3(1.6, 0.006, 0.11), Vector3(-30 + i * 5, 0.003, 0.05 * sin(i * 2.0)), line)
	# far side: buildings you cannot enter yet, with honest signs
	var x := -34.0
	var shops: Array = [["TEETH & LAMPS", 9.0, 11.5, Color(0.29, 0.16, 0.12), Color(1.0, 0.75, 0.3)], ["SKIN LAUNDRY", 10.5, 9.0, Color(0.20, 0.22, 0.21), Color(0.45, 0.9, 1.0)],
		["RESTAURANT MOI", 9.5, 13.0, Color(0.33, 0.13, 0.10), Color(1.0, 0.35, 0.35)], ["PAWS, CLAWS & PAWN", 11.0, 10.0, Color(0.25, 0.20, 0.15), Color(0.6, 1.0, 0.5)],
		["LOST LIMB OFFICE", 9.0, 12.0, Color(0.24, 0.24, 0.28), Color(1.0, 0.95, 0.7)], ["DR. OOPS", 8.0, 8.5, Color(0.30, 0.19, 0.17), Color(0.4, 1.0, 0.75)], ["EELS", 13.0, 10.5, Color(0.19, 0.14, 0.12), Color(1.0, 0.55, 0.85)]]
	for i in shops.size():
		var s: Array = shops[i]
		var w: float = s[1]
		var b := solid(into, Vector3(w - 0.05, s[2], 8.0), Vector3(x + w * 0.5, (s[2] as float) * 0.5, -9.95), facade(s[3], i + 1.0, 0.36))
		b.rotation.z = sin(i * 2.3) * 0.012
		_shopfront(into, Vector3(x + w * 0.5, FLOOR, -5.9), w * 0.72, s[0], s[4], 1.0, i)
		x += w
	# our side, around the two open buildings
	for plot: Array in [[-34.0, -17.0, 11.0, Color(0.23, 0.17, 0.14)], [6.0, 11.0, 12.5, Color(0.21, 0.19, 0.17)]]:
		var w: float = plot[1] - plot[0]
		solid(into, Vector3(w - 0.04, plot[2], 9.0), Vector3((plot[0] + plot[1]) * 0.5, (plot[2] as float) * 0.5, 10.4), facade(plot[3], w + 20.0, 0.30))
	_diner(into)
	_court(into)
	# the ends of the street
	for end: float in [-1.0, 1.0]:
		var shut := 47.6 if end > 0 else -45.6
		solid(into, Vector3(8, 14, 76), Vector3(shut + end * 4.2, 7, -26.5), facade(Color(0.17, 0.13, 0.12), 60.0 + end, 0.25, 2.0))
	solid(into, Vector3(12, 11, 9), Vector3(-40.0, 5.5, 10.4), facade(Color(0.26, 0.20, 0.16), 71.0, 0.3))
	solid(into, Vector3(12, 12.5, 9), Vector3(42.0, 6.2, 10.4), facade(Color(0.19, 0.17, 0.19), 72.0, 0.3))
	# the inside of the block, and its other three faces
	solid(into, Vector3(69.8, 7.5, 25.2), Vector3(1.0, 3.75, -26.5), facade(Color(0.20, 0.16, 0.14), 81.0, 0.25))
	for i in 6:
		solid(into, Vector3(11.6, 9.0 + sin(i * 2.7) * 2.0, 8.0), Vector3(-28.0 + i * 11.7, 4.5 + sin(i * 2.7), -43.1), facade([Color(0.28, 0.17, 0.12), Color(0.18, 0.18, 0.19), Color(0.31, 0.20, 0.15)][i % 3], 90.0 + i, 0.4))
	# back street
	for i in 7:
		var high := 9.5 + sin(i * 1.9) * 2.5
		solid(into, Vector3(13.3, high, 8.0), Vector3(-39.0 + i * 13.4, high * 0.5, -62.95), facade([Color(0.17, 0.15, 0.15), Color(0.27, 0.15, 0.11), Color(0.21, 0.20, 0.17)][i % 3], 100.0 + i, 0.3))
	_shopfront(into, Vector3(10.0, FLOOR, -58.9), 10.0, "RETURNS & COMPLAINTS", Color(0.95, 0.88, 0.70), 1.0, 4)
	_shopfront(into, Vector3(-16.0, FLOOR, -58.9), 9.0, "THE EEL WAREHOUSE", Color(1.0, 0.55, 0.85), 1.0, 6)
	_shopfront(into, Vector3(30.0, FLOOR, -58.9), 9.0, "SECOND OPINIONS", Color(0.5, 0.95, 0.85), 1.0, 5)
	_shopfront(into, Vector3(-4.0, FLOOR, -47.15), 9.0, "NOSES (USED)", Color(1.0, 0.7, 0.4), -1.0, 2)
	_shopfront(into, Vector3(22.0, FLOOR, -47.15), 9.0, "WE BUY ANY LEG", Color(0.6, 1.0, 0.5), -1.0, 9)
	var crate := BackRoom.mat(Color(0.26, 0.18, 0.10), 0.8, 0.5, 3.0)
	solid(into, Vector3(1.1, 0.75, 0.8), Vector3(12.6, FLOOR + 0.375, -58.1), crate)
	sign_(into, "RETURNS", Vector3(12.6, FLOOR + 0.45, -57.68), Color(0.9, 0.8, 0.6), 34)
	for i in 5:
		_lamp_post(into, Vector3(-30.0 + i * 15.0, FLOOR, -49.75 if i % 2 == 0 else -56.25), -1.0 if i % 2 == 1 else 1.0, i * 2 + 1)
	for i in 3:
		_lamp_post(into, Vector3(-43.6, FLOOR, -10.0 - i * 16.0), 1.0, i * 2 + 1, PI / 2)
		_lamp_post(into, Vector3(45.6, FLOOR, -10.0 - i * 16.0), -1.0, i * 2 + 1, PI / 2)
	# somebody else's cars, none of which will ever move again
	for p: Array in [[Vector3(-26, 0, 2.4), PI / 2, Color(1.7, 0.55, 0.45)], [Vector3(-3, 0, -50.4), -PI / 2, Color(1.6, 1.4, 1.1)], [Vector3(44.2, 0, -36), 0.0, Color(0.6, 0.7, 1.3)]]:
		_parked(into, p[0], p[1], p[2])
	_wardrobe(into, Vector3(5.2, FLOOR, 14.6))
	for i in 6:
		_lamp_post(into, Vector3(-27.0 + i * 10.8, FLOOR, 3.75 if i % 2 == 0 else -3.75), 1.0 if i % 2 == 0 else -1.0, i)
	_clutter(into)


static func _pavement(into: Node3D, r: Rect2, m: Material) -> void:
	var c := r.get_center()
	solid(into, Vector3(r.size.x, 0.25, r.size.y), Vector3(c.x, 0.025, c.y), m)
	# low ramps, so wheels, crawlers and heads can get up the kerb
	for s: float in [-1.0, 1.0]:
		var a := solid(into, Vector3(r.size.x, 0.05, 0.5), Vector3(c.x, 0.045, c.y + s * (r.size.y * 0.5 + 0.18)), m)
		a.rotation.x = s * 0.36
		var b := solid(into, Vector3(0.5, 0.05, r.size.y), Vector3(c.x + s * (r.size.x * 0.5 + 0.18), 0.045, c.y), m)
		b.rotation.z = s * -0.36
		a.get_child(0).visible = false
		b.get_child(0).visible = false


static func _parked(into: Node3D, at: Vector3, turn: float, dye: Color) -> void:
	var b := StaticBody3D.new()
	into.add_child(b)
	b.position = at
	b.rotation.y = turn
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(1.7, 1.45, 4.2)
	c.shape = s
	c.position.y = 0.8
	b.add_child(c)
	var car := (load("res://assets/vehicles/car.glb") as PackedScene).instantiate() as Node3D
	b.add_child(car)
	car.rotation.z = 0.03
	for m: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = 60.0
		if m.name.to_lower().contains("body"):
			var paint := (m.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
			paint.albedo_color = dye
			m.material_override = paint
	for x: float in [0.74, -0.74]:
		for z: float in [1.32, -1.32]:
			if x > 0 and z < 0:                                             # somebody needed one
				continue
			var w := (load("res://assets/vehicles/car_wheel.glb") as PackedScene).instantiate() as Node3D
			b.add_child(w)
			w.position = Vector3(x, 0.335, z)
			w.rotation.y = 0.0 if x > 0 else PI


static func _wardrobe(into: Node3D, at: Vector3) -> void:
	var wood := BackRoom.mat(Color(0.17, 0.09, 0.05), 0.5, 0.5, 2.0)
	solid(into, Vector3(0.8, 2.1, 1.5), at + Vector3(0, 1.05, 0), wood)
	for s: float in [-1.0, 1.0]:
		BackRoom.box(into, Vector3(0.04, 1.8, 0.66), at + Vector3(-0.42, 1.08, s * 0.36), BackRoom.mat(Color(0.23, 0.12, 0.07), 0.45, 0.5, 2.0))
		BackRoom.tube(into, 0.022, 0.022, 0.05, at + Vector3(-0.46, 1.05, s * 0.06), BackRoom.mat(Color(0.7, 0.5, 0.2), 0.3), 10).rotation.z = PI / 2


static func _shopfront(into: Node3D, at: Vector3, w: float, text: String, colour: Color, out: float, n: int) -> void:
	var wood := BackRoom.mat(Color(0.13, 0.085, 0.065).lerp(colour * 0.22, 0.45), 0.55, 0.5, 1.0)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.03, 0.03, 0.035)
	glass.roughness = 0.06
	glass.emission_enabled = true
	glass.emission = colour.lerp(Color(1.0, 0.65, 0.35), 0.6)
	glass.emission_energy_multiplier = 0.55 + 0.25 * (n % 3)
	var glow := GradientTexture2D.new()                                      # one weak lamp somewhere behind the glass
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.3 + 0.2 * (n % 3), 0.05)
	glow.fill_to = Vector2(0.5, 1.05)
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color(0.85, 0.85, 0.85))
	glow.gradient.set_color(1, Color(0.015, 0.015, 0.015))
	glow.gradient.add_point(0.35, Color(0.16, 0.16, 0.16))
	glass.emission_texture = glow
	glass.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	BackRoom.box(into, Vector3(w, 3.1, 0.10), at + Vector3(0, 1.55, 0), wood)
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(w * 0.52, 1.75)
	quad.material = glass
	pane.mesh = quad
	into.add_child(pane)
	pane.position = at + Vector3(-w * 0.17, 1.55, out * 0.075)
	pane.rotation.y = 0.0 if out > 0 else PI
	for k in 4:                                                              # window bars
		BackRoom.box(into, Vector3(0.05, 1.85, 0.07), at + Vector3(-w * 0.43 + k * w * 0.52 / 3.0, 1.55, out * 0.08), wood)
	for y: float in [0.66, 2.44]:
		BackRoom.box(into, Vector3(w * 0.53, 0.07, 0.16), at + Vector3(-w * 0.17, y, out * 0.10), wood)
	BackRoom.box(into, Vector3(0.95, 2.15, 0.08), at + Vector3(w * 0.30, 1.08, out * 0.05), BackRoom.mat(colour * 0.25, 0.4, 0.4, 1.5))
	BackRoom.box(into, Vector3(w * 1.02, 0.60, 0.22), at + Vector3(0, 3.02, out * 0.08), wood).rotation.z = sin(n * 3.1) * 0.012
	sign_(into, text, at + Vector3(0, 3.02, out * 0.21), colour, int(clampf(w * 1050.0 / text.length() / 6.0, 50, 105)), 0.0 if out > 0 else PI)
	BackRoom.bulb(into, at + Vector3(0, 2.6, out * 1.3), colour, 0.9, 5.0)
	for i in 3:                                                         # something in the window
		var parts := ["skull_clean", "hand_painted", "foot_three", "teeth_gold", "ear_long", "brain_grey", "arm_dark", "kidney_stone", "nose_hook", "femur"]
		var m := (load(PartModel.LIGHT % parts[(n * 3 + i) % parts.size()]) as PackedScene).instantiate() as Node3D
		into.add_child(m)
		var b := PartModel.bounds(m)
		var k := minf(0.5 / maxf(b.size.x, maxf(b.size.y, b.size.z)), 3.0)
		m.scale *= k
		m.position = at + Vector3(-w * 0.17 + (i - 1) * w * 0.15, 0.78 + b.size.y * k * 0.5, out * 0.17) - b.get_center() * k
		if out < 0:
			m.rotation.y = PI
			m.position = at + Vector3(-w * 0.17 + (i - 1) * w * 0.15, 0.78 + b.size.y * k * 0.5, out * 0.17) + Vector3(b.get_center().x, -b.get_center().y, b.get_center().z) * k


static func _lamp_post(into: Node3D, at: Vector3, side: float, n: int, turn := 0.0) -> void:
	var iron := BackRoom.mat(Color(0.07, 0.08, 0.08), 0.5, 0.3, 2.0)
	var post := Node3D.new()
	into.add_child(post)
	post.position = at
	post.rotation = Vector3(0, turn, sin(n * 1.7) * 0.035)
	BackRoom.tube(post, 0.045, 0.075, 5.0, Vector3(0, 2.5, 0), iron, 12)
	BackRoom.box(post, Vector3(0.07, 0.07, 1.3), Vector3(0, 4.95, -side * 0.6), iron)
	var bulb := StandardMaterial3D.new()
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.58, 0.20)
	bulb.emission_energy_multiplier = 5.0
	BackRoom.box(post, Vector3(0.20, 0.08, 0.42), Vector3(0, 4.90, -side * 1.2), bulb)
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.60, 0.25)
	l.light_energy = 11.0
	l.spot_range = 11.0
	l.spot_angle = 62
	l.spot_attenuation = 0.8
	l.shadow_enabled = n % 2 == 0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 34.0
	l.position = Vector3(0, 4.82, -side * 1.2)
	l.rotation.x = -PI / 2
	post.add_child(l)
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.09
	s.height = 3.0
	c.shape = s
	var b := StaticBody3D.new()
	b.position.y = 1.5
	b.add_child(c)
	post.add_child(b)


static func _clutter(into: Node3D) -> void:
	var tin := BackRoom.mat(Color(0.30, 0.31, 0.32), 0.4, 0.5, 3.0)
	var crate := BackRoom.mat(Color(0.30, 0.20, 0.11), 0.8, 0.5, 3.0)
	for p: Vector3 in [Vector3(-7.2, FLOOR, 5.4), Vector3(-20.4, FLOOR, -5.4), Vector3(10.2, FLOOR, 5.4), Vector3(17.5, FLOOR, -5.4), Vector3(-7.9, FLOOR, 5.45)]:
		var b := solid(into, Vector3(0.46, 0.8, 0.46), p + Vector3(0, 0.4, 0), tin)
		b.get_child(0).visible = false
		BackRoom.tube(b, 0.27, 0.22, 0.75, Vector3.ZERO, tin, 20)
		BackRoom.tube(b, 0.10, 0.29, 0.07, Vector3(0.03, 0.41, 0), tin, 20).rotation.z = 0.12
	for p: Vector3 in [Vector3(-14.8, FLOOR, 5.35), Vector3(-14.1, FLOOR, 5.4), Vector3(8.0, FLOOR, -5.35), Vector3(21.8, FLOOR, 5.3)]:
		solid(into, Vector3(0.6, 0.5, 0.5), p + Vector3(0, 0.25, 0), crate).rotation.y = p.x
	solid(into, Vector3(0.6, 0.45, 0.5), Vector3(-14.45, FLOOR + 0.72, 5.38), crate).rotation.y = 0.5
	for p: Vector3 in [Vector3(-10, 0.02, -1.4), Vector3(16, 0.02, 1.2)]:
		BackRoom.tube(into, 0.36, 0.36, 0.02, p, tin, 24)
		var s := CPUParticles3D.new()
		var puff := QuadMesh.new()
		puff.size = Vector2(1.1, 1.1)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		g.gradient = Gradient.new()
		g.gradient.set_color(0, Color(0.75, 0.68, 0.62, 0.16))
		g.gradient.set_color(1, Color(0.7, 0.65, 0.6, 0.0))
		m.albedo_texture = g
		puff.material = m
		s.mesh = puff
		s.amount = 22
		s.lifetime = 4.0
		s.preprocess = 4.0
		s.direction = Vector3.UP
		s.spread = 14
		s.gravity = Vector3(0.15, 0.1, 0)
		s.initial_velocity_min = 0.5
		s.initial_velocity_max = 0.9
		s.scale_amount_min = 0.6
		s.scale_amount_max = 2.0
		s.position = p
		into.add_child(s)
	# washing line of skins across the road, and the crank that holds it
	BackRoom.box(into, Vector3(0.12, 0.5, 0.10), Vector3(-19, 1.25, -5.75), tin)
	var wheel := BackRoom.tube(into, 0.17, 0.17, 0.03, Vector3(-19, 1.3, -5.66), tin, 20)
	wheel.rotation.x = PI / 2
	BackRoom.tube(into, 0.018, 0.018, 0.12, Vector3(-18.89, 1.38, -5.60), tin, 8).rotation.x = PI / 2
	var rope := BackRoom.mat(Color(0.3, 0.28, 0.25))
	BackRoom.tube(into, 0.012, 0.012, 11.6, Vector3(-19, 6.6, 0), rope, 6).rotation.x = PI / 2
	for i in 4:
		var skin := (load(PartModel.LIGHT % ["skin", "skin_dark", "skin_sunburn", "skin_brown"][i]) as PackedScene).instantiate() as Node3D
		into.add_child(skin)
		skin.add_to_group("washing")
		var b := PartModel.bounds(skin)
		skin.position = Vector3(-19, 6.6 - b.end.y, -3.3 + i * 2.1)
		skin.rotation.y = PI / 2 + sin(i * 2.0) * 0.2


## Four walls, floor and ceiling with one door gap in the street wall. at is the middle of the floor.
static func room(into: Node3D, at: Vector3, size: Vector3, door_x: float, door_w: float, paper: Material, floor_: Material, front: Material) -> void:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	solid(into, Vector3(size.x, 0.2, size.z), at + Vector3(0, -0.1, 0), floor_)
	solid(into, Vector3(size.x, 0.2, size.z), at + Vector3(0, size.y + 0.1, 0), inside(3, Color(0.42, 0.39, 0.33), Color.BLACK, 0.9))
	solid(into, Vector3(size.x, size.y, 0.2), at + Vector3(0, size.y * 0.5, hz + 0.1), paper)
	for s: float in [-1.0, 1.0]:
		solid(into, Vector3(0.2, size.y, size.z), at + Vector3(s * (hx + 0.1), size.y * 0.5, 0), paper)
	var left := door_x - door_w * 0.5 + hx
	var right := hx - door_x - door_w * 0.5
	for skin: Array in [[paper, 0.05], [front, -0.10]]:                      # wallpaper inside, brick outside
		var z: float = -hz + float(skin[1])
		solid(into, Vector3(left, size.y, 0.14), at + Vector3(-hx + left * 0.5, size.y * 0.5, z), skin[0])
		solid(into, Vector3(right, size.y, 0.14), at + Vector3(hx - right * 0.5, size.y * 0.5, z), skin[0])
		solid(into, Vector3(door_w, size.y - 2.3, 0.14), at + Vector3(door_x, 2.3 + (size.y - 2.3) * 0.5, z), skin[0])


static func casino(into: Node3D) -> Node3D:
	var at := Vector3(0, FLOOR, 11.4)
	var brick := facade(Color(0.27, 0.075, 0.085), 77.0, 0.6, 5.75)
	var paper := inside(0, Color(0.42, 0.10, 0.12), Color(0.26, 0.05, 0.08), 0.5)
	room(into, at, Vector3(11.6, 3.5, 10.8), 0.0, 1.9, paper, inside(2, Color(0.24, 0.035, 0.055), Color(0.10, 0.02, 0.05), 0.4), brick)
	solid(into, Vector3(11.96, 10, 10.9), Vector3(0, 8.9, 11.4), brick)
	var gold := BackRoom.mat(Color(0.75, 0.52, 0.20), 0.3, 0.3, 2.0)
	gold.metallic = 0.7
	for s: float in [-1.0, 1.0]:                                                 # the House has a face, if you look
		BackRoom.tube(into, 0.16, 0.20, 3.2, Vector3(s * 1.35, FLOOR + 1.6, 5.55), gold, 20)
		var eye := (load(PartModel.LIGHT % "eye_amber") as PackedScene).instantiate() as Node3D
		into.add_child(eye)
		eye.scale *= 38.0
		eye.rotation.y = PI
		eye.position = Vector3(s * 4.2, 4.75, 5.5)
	for i in 9:
		var a := PI * (i + 0.5) / 9.0
		var tooth := (load(PartModel.LIGHT % "tooth_gold") as PackedScene).instantiate() as Node3D
		into.add_child(tooth)
		tooth.scale *= 9.0
		tooth.position = Vector3(cos(a) * 1.55, FLOOR + 2.75 + sin(a) * 0.55, 5.4)
	sign_(into, "THE HOUSE", Vector3(0, 4.75, 5.35), Color(1.0, 0.42, 0.45), 210, PI)
	sign_(into, "we always have room for more of you", Vector3(0, 4.1, 5.35), Color(1.0, 0.8, 0.5), 52, PI)
	BackRoom.bulb(into, Vector3(0, 3.4, 4.4), Color(1.0, 0.35, 0.35), 3.0, 8.0)
	# inside
	BackRoom.bulb(into, Vector3(-3.6, 2.7, 9.0), Color(1.0, 0.68, 0.42), 3.6, 7.5)
	BackRoom.bulb(into, Vector3(3.8, 2.7, 9.0), Color(1.0, 0.45, 0.40), 3.6, 7.5)
	BackRoom.bulb(into, Vector3(0, 2.8, 15.2), Color(0.95, 0.50, 0.45), 2.4, 6.5)
	var wood := BackRoom.mat(Color(0.17, 0.08, 0.05), 0.35, 0.5, 1.0)
	for s: float in [-1.0, 1.0]:
		BackRoom.box(into, Vector3(0.05, 1.0, 10.8), at + Vector3(s * 5.77, 0.5, 0), wood)
	BackRoom.box(into, Vector3(11.6, 1.0, 0.05), at + Vector3(0, 0.5, 5.37), wood)
	# the bar slopes; nobody has ever finished a drink at the high end
	var bar := solid(into, Vector3(0.7, 1.08, 4.6), at + Vector3(-4.6, 0.54, -0.8), wood)
	bar.rotation.x = 0.045
	for i in 6:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.5, 0.25 + 0.1 * (i % 3), 0.1, 0.75)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.05
		BackRoom.tube(bar, 0.045, 0.05, 0.22 if i % 2 else 0.12, Vector3(0.05 * sin(i), 0.65, 1.9 - i * 0.22), glass, 14)
	# stage
	solid(into, Vector3(3.0, 0.3, 2.4), at + Vector3(4.2, 0.15, -3.2), wood)
	var curtain := BackRoom.mat(Color(0.30, 0.03, 0.06), 0.8, 0.5, 3.0)
	for i in 9:
		BackRoom.tube(into, 0.17, 0.19, 3.1, at + Vector3(5.62, 1.6, -4.3 + i * 0.29), curtain, 12)
	var singer := Node3D.new()
	into.add_child(singer)
	singer.position = at + Vector3(4.4, 1.35, -3.1)
	singer.rotation.y = -PI / 2
	var lungs := (load(PartModel.LIGHT % "lungs") as PackedScene).instantiate() as Node3D
	lungs.scale *= 2.0
	singer.add_child(lungs)
	lungs.position = -PartModel.bounds(lungs).get_center()
	BackRoom.tube(into, 0.17, 0.17, 0.05, at + Vector3(4.4, 1.0, -3.1), wood, 20)
	BackRoom.tube(into, 0.03, 0.03, 0.75, at + Vector3(4.4, 0.65, -3.1), wood, 10)
	BackRoom.tube(into, 0.012, 0.012, 1.25, at + Vector3(3.75, 0.92, -3.1), gold, 8)
	BackRoom.tube(into, 0.045, 0.03, 0.10, at + Vector3(3.80, 1.58, -3.1), gold, 14).rotation.z = 0.9
	sign_(into, "TONIGHT: LUNGCIANO\nand most of a band", at + Vector3(5.60, 2.95, -3.2), Color(1.0, 0.75, 0.45), 46, -PI / 2)
	# one-armed bandits. The arm is the part that used to be somebody's.
	for i in 4:
		var cab := solid(into, Vector3(0.62, 1.5, 0.55), at + Vector3(-1.9 - i * 0.85, 0.75, 5.0), BackRoom.mat([Color(0.45, 0.08, 0.10), Color(0.12, 0.28, 0.30), Color(0.45, 0.30, 0.08), Color(0.25, 0.10, 0.30)][i], 0.3, 0.3, 2.0))
		BackRoom.tube(cab, 0.31, 0.31, 0.55, Vector3(0, 0.75, 0), gold, 32).rotation.x = PI / 2
		var face := StandardMaterial3D.new()
		face.albedo_color = Color(0.9, 0.85, 0.7)
		face.emission_enabled = true
		face.emission = Color(1.0, 0.8, 0.5)
		face.emission_energy_multiplier = 0.35
		BackRoom.box(cab, Vector3(0.48, 0.24, 0.03), Vector3(0, 0.30, -0.27), face)
		for k in 3:
			var icon := _model(cab, ["kidney", "tooth_clean", "eye_blue", "ear", "nose", "finger", "heart_small", "tooth_gold", "eye_green"][(i * 2 + k * 5) % 9], Vector3((k - 1) * 0.15, 0.30, -0.31), 0.13)
			icon.rotation.y = PI
		var lever := _model(cab, ["arm", "arm_dark", "arm_sunburn", "arm_pale"][i], Vector3(-0.42, 0.32, -0.05), 0.72)
		lever.rotation = Vector3(0, PI, PI + 0.12)
		BackRoom.tube(cab, 0.22, 0.22, 0.05, Vector3(0, -0.72, -0.62), BackRoom.mat(Color(0.3, 0.05, 0.06), 0.4), 20)
	# chandelier: twelve femurs and some confidence
	for spot: Vector3 in [Vector3(-3.0, 2.95, -2.3), Vector3(2.4, 2.95, -2.6)]:
		var hang := Node3D.new()
		into.add_child(hang)
		hang.position = at + spot
		BackRoom.tube(hang, 0.012, 0.012, 0.6, Vector3(0, 0.3, 0), gold, 6)
		var bulb := StandardMaterial3D.new()
		bulb.emission_enabled = true
		bulb.emission = Color(1.0, 0.74, 0.42)
		bulb.emission_energy_multiplier = 3.0
		for i in 9:
			var arm := Node3D.new()
			hang.add_child(arm)
			arm.rotation.y = TAU * i / 9.0
			var bone := _model(arm, "femur_clean", Vector3(0.30, 0.0, 0), 0.5)
			bone.rotation.z = PI / 2 - 0.25
			BackRoom.tube(arm, 0.02, 0.035, 0.08, Vector3(0.55, 0.13, 0), bulb, 10)
	# past winners along the walls
	for i in 5:
		var part: String = ["hand_six", "skull_old", "foot_huge", "heart", "teeth_gold"][i]
		_portrait(into, at + Vector3(-5.72, 2.05 + 0.12 * sin(i * 2.0), -3.6 + i * 1.75), PI / 2, part, sin(i * 3.7) * 0.08)
		if i > 1:
			_portrait(into, at + Vector3(5.72, 2.05 + 0.1 * cos(i * 2.0), -3.6 + i * 1.75), -PI / 2, ["", "", "buttocks_dots", "ear_boxer", "lungs_smoker"][i], sin(i * 2.1) * 0.08)
	return singer


static func _model(into: Node3D, part: String, at: Vector3, size: float) -> Node3D:
	var holder := Node3D.new()
	into.add_child(holder)
	holder.position = at
	var m := (load(PartModel.LIGHT % part) as PackedScene).instantiate() as Node3D
	holder.add_child(m)
	var b := PartModel.bounds(m)
	var k := size / maxf(b.size.x, maxf(b.size.y, b.size.z))
	m.scale *= k
	m.position = -b.get_center() * k
	return holder


static func _portrait(into: Node3D, at: Vector3, turn: float, part: String, tilt: float) -> void:
	var f := Node3D.new()
	into.add_child(f)
	f.position = at
	f.rotation = Vector3(0, turn, tilt)
	BackRoom.box(f, Vector3(0.62, 0.76, 0.05), Vector3.ZERO, BackRoom.mat(Color(0.55, 0.38, 0.13), 0.3, 0.4, 5.0))
	BackRoom.box(f, Vector3(0.50, 0.64, 0.06), Vector3.ZERO, BackRoom.mat(Color(0.12, 0.10, 0.09), 0.9))
	_model(f, part, Vector3(0, 0, 0.10), 0.42)


static func flat(into: Node3D) -> void:
	var at := Vector3(15.5, FLOOR, 10.0)
	var brick := facade(Color(0.22, 0.20, 0.15), 31.0, 0.4)
	var paper := inside(0, Color(0.50, 0.46, 0.28), Color(0.37, 0.38, 0.22), 0.9)
	room(into, at, Vector3(8.6, 2.9, 8.0), -2.4, 1.1, paper, inside(1, Color(0.34, 0.20, 0.11), Color(0.20, 0.11, 0.06), 0.7), brick)
	solid(into, Vector3(8.96, 9, 8.3), Vector3(15.5, 7.75, 10.0), brick)
	var probe := ReflectionProbe.new()                                        # so the mirror has something to show
	probe.size = Vector3(8.6, 2.9, 8.0)
	probe.position = at + Vector3(0, 1.45, 0)
	probe.interior = true
	probe.box_projection = true
	into.add_child(probe)
	sign_(into, "FLATS   (toes accepted)", Vector3(13.1, 2.85, 5.62), Color(0.95, 0.9, 0.6), 56, PI)
	BackRoom.bulb(into, at + Vector3(0.3, 2.3, 0.2), Color(1.0, 0.76, 0.48), 4.2, 8.5)
	BackRoom.bulb(into, Vector3(13.1, 2.7, 5.0), Color(1.0, 0.85, 0.5), 0.8, 3.5)
	var wood := BackRoom.mat(Color(0.22, 0.13, 0.08), 0.6, 0.5, 1.5)
	var sheet := BackRoom.mat(Color(0.55, 0.52, 0.44), 0.95, 0.5, 1.0)
	# bed
	solid(into, Vector3(1.15, 0.36, 2.1), at + Vector3(3.55, 0.18, 2.75), wood)
	BackRoom.box(into, Vector3(1.10, 0.18, 2.0), at + Vector3(3.55, 0.45, 2.72), sheet).rotation.z = 0.02
	BackRoom.box(into, Vector3(0.75, 0.13, 0.42), at + Vector3(3.5, 0.60, 3.42), BackRoom.mat(Color(0.72, 0.68, 0.60), 0.9, 0.3, 2.0)).rotation.y = 0.15
	BackRoom.box(into, Vector3(1.16, 0.08, 1.25), at + Vector3(3.55, 0.56, 2.3), BackRoom.mat(Color(0.32, 0.16, 0.20), 0.95, 0.5, 2.5)).rotation.y = 0.05
	# kitchen corner
	solid(into, Vector3(1.9, 0.9, 0.6), at + Vector3(-0.6, 0.45, 3.65), wood)
	var enamel := BackRoom.mat(Color(0.62, 0.64, 0.58), 0.3, 0.35, 1.0)
	solid(into, Vector3(0.75, 1.75, 0.7), at + Vector3(-2.2, 0.875, 3.6), enamel).rotation.y = 0.04
	BackRoom.box(into, Vector3(0.04, 0.4, 0.05), at + Vector3(-1.92, 1.15, 3.22), wood)
	BackRoom.tube(into, 0.07, 0.12, 0.17, at + Vector3(-0.9, 0.99, 3.6), BackRoom.mat(Color(0.35, 0.42, 0.40), 0.25, 0.3, 4.0), 24)
	BackRoom.tube(into, 0.045, 0.035, 0.09, at + Vector3(-0.45, 0.95, 3.5), enamel, 18)
	# shelf of jars, some occupied
	BackRoom.box(into, Vector3(2.3, 0.05, 0.28), at + Vector3(-0.4, 1.72, 3.84), wood).rotation.z = 0.03
	var jar := StandardMaterial3D.new()
	jar.albedo_color = Color(0.60, 0.80, 0.55, 0.28)
	jar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jar.roughness = 0.04
	for i in 5:
		var p := at + Vector3(-1.35 + i * 0.47, 1.90 + (i - 2) * 0.014, 3.82)
		BackRoom.tube(into, 0.10, 0.10, 0.26, p, jar, 24)
		BackRoom.tube(into, 0.102, 0.102, 0.03, p + Vector3(0, 0.14, 0), BackRoom.mat(Color(0.4, 0.32, 0.15), 0.4), 24)
		if i != 3:
			var m := (load(PartModel.LIGHT % ["ear_boxer", "finger_painted", "tongue_long", "", "big_toe"][i]) as PackedScene).instantiate() as Node3D
			into.add_child(m)
			var b := PartModel.bounds(m)
			var k := minf(0.15 / maxf(b.size.x, maxf(b.size.y, b.size.z)), 2.0)
			m.scale *= k
			m.position = p - b.get_center() * k
	# mirror and a chair with one short leg
	var silver := StandardMaterial3D.new()
	silver.metallic = 1.0
	silver.roughness = 0.08
	silver.albedo_color = Color(0.72, 0.74, 0.74)
	BackRoom.box(into, Vector3(0.05, 1.5, 0.8), at + Vector3(-4.25, 1.35, 1.0), wood)
	BackRoom.box(into, Vector3(0.06, 1.38, 0.68), at + Vector3(-4.24, 1.35, 1.0), silver)
	solid(into, Vector3(0.42, 0.05, 0.42), at + Vector3(1.6, 0.46, 0.6), wood).rotation.z = 0.07
	for i in 4:
		BackRoom.tube(into, 0.02, 0.02, 0.45, at + Vector3(1.6 + (0.17 if i % 2 else -0.17), 0.22, 0.6 + (0.17 if i > 1 else -0.17)), wood, 8)
	# wardrobe, standing lamp, a window onto the rain, and evidence of living
	solid(into, Vector3(1.2, 2.1, 0.6), at + Vector3(-3.4, 1.05, 3.6), wood).rotation.y = -0.03
	var lamp_at := at + Vector3(2.45, 0, 3.55)
	BackRoom.tube(into, 0.015, 0.015, 1.45, lamp_at + Vector3(0, 0.72, 0), wood, 8).rotation.z = 0.05
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(0.85, 0.55, 0.38)
	shade.emission_enabled = true
	shade.emission = Color(1.0, 0.55, 0.28)
	shade.emission_energy_multiplier = 0.9
	BackRoom.tube(into, 0.13, 0.22, 0.27, lamp_at + Vector3(-0.04, 1.5, 0), shade, 24)
	BackRoom.bulb(into, lamp_at + Vector3(-0.3, 1.45, -0.3), Color(1.0, 0.6, 0.32), 2.0, 4.0)
	var night := StandardMaterial3D.new()
	night.albedo_color = Color(0.03, 0.04, 0.06)
	night.roughness = 0.05
	night.emission_enabled = true
	night.emission = Color(1.0, 0.55, 0.22)
	night.emission_energy_multiplier = 0.10
	BackRoom.box(into, Vector3(0.04, 1.2, 1.5), at + Vector3(4.27, 1.6, -0.8), night)
	for w: Array in [[Vector3(0.07, 1.3, 0.06), 0.0, -0.8], [Vector3(0.07, 0.06, 1.6), 0.0, -0.8], [Vector3(0.07, 0.08, 1.7), 0.62, -0.8], [Vector3(0.12, 0.08, 1.8), -0.62, -0.8], [Vector3(0.07, 1.3, 0.08), 0.0, -1.58], [Vector3(0.07, 1.3, 0.08), 0.0, -0.02]]:
		BackRoom.box(into, w[0], at + Vector3(4.25, 1.6 + float(w[1]), w[2]), wood)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			BackRoom.tube(into, 0.05, 0.06, 1.7, at + Vector3(4.17, 1.55, -0.8 + s * (0.72 + i * 0.085)), BackRoom.mat(Color(0.42, 0.22, 0.18), 0.95, 0.4, 4.0), 10)
	_portrait(into, at + Vector3(0.2, 1.7, -3.80), 0.0, "foot_painted", 0.09)
	solid(into, Vector3(0.9, 0.05, 0.6), at + Vector3(0.5, 0.52, 0.5), wood).rotation = Vector3(0.0, 0.15, -0.03)
	for i in 4:
		BackRoom.tube(into, 0.022, 0.022, 0.5, at + Vector3(0.5 + (0.38 if i % 2 else -0.38), 0.25, 0.5 + (0.22 if i > 1 else -0.22)), wood, 8)
	BackRoom.box(into, Vector3(0.30, 0.03, 0.21), at + Vector3(0.35, 0.56, 0.5), BackRoom.mat(Color(0.75, 0.70, 0.58), 0.9, 0.4, 3.0)).rotation.y = 0.5
	_model(into, "teeth_gappy", at + Vector3(0.72, 0.60, 0.55), 0.09)
	# the bathroom, rented separately
	solid(into, Vector3(1.2, 2.3, 0.1), at + Vector3(2.0, 1.15, -3.72), BackRoom.mat(Color(0.30, 0.34, 0.28), 0.6, 0.4, 1.0))
	sign_(into, "BATHROOM\n(rented separately)", at + Vector3(2.0, 1.65, -3.62), Color(0.9, 0.9, 0.8), 34)
	BackRoom.box(into, Vector3(2.6, 0.015, 1.7), at + Vector3(0.6, 0.01, 0.4), BackRoom.mat(Color(0.33, 0.14, 0.12), 1.0, 0.5, 2.0)).rotation.y = 0.12


## Front of a building you can walk into: a sign, a window and a lamp, leaving the door free.
static func _open_front(into: Node3D, text: String, sign_at: Vector3, window_at: Vector3, w: float, colour: Color) -> void:
	var wood := BackRoom.mat(Color(0.13, 0.085, 0.065).lerp(colour * 0.22, 0.45), 0.55, 0.5, 1.0)
	BackRoom.box(into, Vector3(text.length() * 0.42 + 1.0, 0.62, 0.2), sign_at, wood)
	sign_(into, text, sign_at + Vector3(0, 0, -0.13), colour, 90, PI)
	BackRoom.bulb(into, sign_at + Vector3(0, -0.3, -1.2), colour, 1.4, 6.0)
	if w > 0.0:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.05, 0.04, 0.03)
		glass.roughness = 0.1
		glass.emission_enabled = true
		glass.emission = Color(1.0, 0.68, 0.36)
		glass.emission_energy_multiplier = 0.55
		BackRoom.box(into, Vector3(w, 1.5, 0.05), window_at, glass)
		for k in 5:
			BackRoom.box(into, Vector3(0.06, 1.6, 0.08), window_at + Vector3(-w * 0.5 + k * w * 0.25, 0, -0.02), wood)
		for s: float in [-1.0, 1.0]:
			BackRoom.box(into, Vector3(w + 0.1, 0.07, 0.12), window_at + Vector3(0, s * 0.78, -0.03), wood)


static func _table(into: Node3D, at: Vector3, r: float) -> void:
	var wood := BackRoom.mat(Color(0.30, 0.17, 0.09), 0.4, 0.5, 2.0)
	BackRoom.tube(into, r, r, 0.045, at + Vector3(0, 0.74, 0), wood, 32)
	BackRoom.tube(into, 0.05, 0.05, 0.72, at + Vector3(0, 0.36, 0), wood, 12)
	BackRoom.tube(into, r * 0.4, r * 0.55, 0.05, at + Vector3(0, 0.025, 0), wood, 20)
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = 0.8
	c.shape = s
	b.add_child(c)
	into.add_child(b)
	b.position = at + Vector3(0, 0.4, 0)
	var plate := BackRoom.mat(Color(0.82, 0.78, 0.70), 0.2, 0.1, 6.0)
	BackRoom.tube(into, 0.13, 0.08, 0.02, at + Vector3(0.0, 0.775, 0.12), plate, 24)


## SOUP OF THE DAY. Everyone here is a cannibal, and nobody has ever sent anything back.
static func _diner(into: Node3D) -> void:
	var at := Vector3(-11.5, FLOOR, 11.4)
	var brick := facade(Color(0.31, 0.17, 0.12), 31.0, 0.35)
	room(into, at, Vector3(10.4, 3.2, 10.8), 2.1, 1.1, inside(0, Color(0.52, 0.42, 0.24), Color(0.36, 0.20, 0.12), 0.8), inside(2, Color(0.40, 0.36, 0.28), Color(0.16, 0.10, 0.08), 0.7), brick)
	solid(into, Vector3(10.96, 6.6, 9.4), at + Vector3(0, 6.75, -0.2), brick)
	for s: float in [-1.0, 1.0]:                                             # brick between the room and the neighbours
		solid(into, Vector3(0.28, 3.5, 10.9), at + Vector3(s * 5.36, 1.75, 0), brick)
	_open_front(into, "SOUP OF THE DAY", Vector3(-11.5, FLOOR + 3.0, 5.80), Vector3(-13.1, FLOOR + 1.45, 5.86), 4.4, Color(1.0, 0.7, 0.35))
	BackRoom.bulb(into, at + Vector3(-2.2, 2.6, -1.5), Color(1.0, 0.74, 0.42), 3.4, 7.0)
	BackRoom.bulb(into, at + Vector3(2.4, 2.6, -0.5), Color(1.0, 0.74, 0.42), 3.0, 7.0)
	BackRoom.bulb(into, at + Vector3(-0.8, 2.4, 3.8), Color(1.0, 0.55, 0.32), 3.2, 6.0)
	var tin := BackRoom.mat(Color(0.42, 0.43, 0.43), 0.35, 0.4, 3.0)
	var red := BackRoom.mat(Color(0.42, 0.06, 0.05), 0.35, 0.4, 2.0)
	solid(into, Vector3(6.4, 1.0, 0.7), at + Vector3(-1.4, 0.5, 2.2), red)
	BackRoom.box(into, Vector3(6.6, 0.05, 0.85), at + Vector3(-1.4, 1.02, 2.2), tin)
	solid(into, Vector3(6.4, 0.9, 0.7), at + Vector3(-1.4, 0.45, 4.95), tin)
	var hot := StandardMaterial3D.new()
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.22, 0.05)
	hot.emission_energy_multiplier = 1.6
	for i in 3:
		BackRoom.tube(into, 0.14, 0.14, 0.015, at + Vector3(-3.0 + i * 0.9, 0.91, 4.9), hot, 24)
	BackRoom.tube(into, 0.22, 0.17, 0.05, at + Vector3(-3.0, 0.95, 4.9), BackRoom.mat(Color(0.04, 0.04, 0.04), 0.4), 28)
	BackRoom.box(into, Vector3(0.03, 0.02, 0.34), at + Vector3(-3.0, 0.97, 4.55), tin)
	_model(into, "hand", at + Vector3(-3.0, 1.0, 4.9), 0.22).rotation.x = -PI / 2
	BackRoom.tube(into, 0.21, 0.20, 0.32, at + Vector3(-2.1, 1.08, 4.9), tin, 28)
	_model(into, "foot", at + Vector3(-2.1, 1.28, 4.9), 0.24).rotation.x = 2.6
	var hooks: Array = ["arm", "leg_long_clean", "ribcage", "arm_dark", "spine", "lungs"]
	for i in hooks.size():                                                   # today's
		BackRoom.tube(into, 0.008, 0.008, 0.35, at + Vector3(-4.2 + i * 1.05, 2.95, 5.05), tin, 6)
		_model(into, hooks[i], at + Vector3(-4.2 + i * 1.05, 2.32, 5.05), 0.85)
	for p: Vector3 in [Vector3(-2.6, 0, -0.1), Vector3(2.6, 0, -0.6), Vector3(-3.2, 0, -3.0), Vector3(3.6, 0, 3.4)]:
		_table(into, at + p, 0.48)
	_model(into, "ear", at + Vector3(2.6, 0.80, -0.48), 0.09).rotation.x = -PI / 2
	_model(into, "tongue", at + Vector3(-2.6, 0.80, 0.02), 0.11).rotation.x = -PI / 2
	sign_(into, "TODAY: Terry\nTOMORROW: soup", at + Vector3(3.5, 2.1, 5.36), Color(0.95, 0.9, 0.75), 44, PI)
	sign_(into, "please do not name\nyour food", at + Vector3(-5.1, 2.2, -2.0), Color(0.95, 0.85, 0.6), 40, PI / 2)


## The courthouse. The scales over the bench weigh things that people have actually lost.
static func _court(into: Node3D) -> void:
	var at := Vector3(28.0, FLOOR, 11.4)
	var stone := facade(Color(0.34, 0.33, 0.30), 55.0, 0.25, 4.7)
	var panel := BackRoom.mat(Color(0.20, 0.11, 0.06), 0.4, 0.5, 1.2)
	room(into, at, Vector3(14.0, 4.4, 10.8), 0.0, 1.9, inside(0, Color(0.30, 0.34, 0.27), Color(0.20, 0.24, 0.19), 0.6), inside(1, Color(0.30, 0.17, 0.09), Color(0.12, 0.06, 0.03), 0.4), stone)
	solid(into, Vector3(16.0, 6.4, 9.6), at + Vector3(0, 7.8, -0.2), stone)
	for s: float in [-1.0, 1.0]:
		solid(into, Vector3(0.8, 4.7, 10.9), at + Vector3(s * 7.6, 2.35, 0), stone)
	var pale := BackRoom.mat(Color(0.62, 0.60, 0.54), 0.6, 0.5, 1.0)
	for x: float in [-3.4, -1.75, 1.75, 3.4]:                                # columns, with knees
		BackRoom.tube(into, 0.24, 0.28, 3.9, Vector3(28.0 + x, FLOOR + 1.95, 5.35), pale, 20)
		BackRoom.box(into, Vector3(0.66, 0.16, 0.6), Vector3(28.0 + x, FLOOR + 3.95, 5.35), pale)
		_model(into, "kneecap", Vector3(28.0 + x, FLOOR + 2.0, 5.06), 0.34).rotation.y = PI
	BackRoom.box(into, Vector3(8.2, 0.7, 0.8), Vector3(28.0, FLOOR + 4.38, 5.4), pale)
	sign_(into, "COURT OF MARROW", Vector3(28.0, FLOOR + 4.42, 4.96), Color(0.98, 0.90, 0.62), 92, PI)
	BackRoom.bulb(into, Vector3(28.0, 3.4, 4.2), Color(1.0, 0.86, 0.60), 1.8, 7.0)
	for x: float in [-4.0, 0.0, 4.0]:
		BackRoom.bulb(into, at + Vector3(x, 3.5, 0.6), Color(1.0, 0.82, 0.55), 3.4, 8.0)
	for s: float in [-1.0, 1.0]:
		BackRoom.box(into, Vector3(0.06, 1.5, 10.8), at + Vector3(s * 6.96, 0.75, 0), panel)
	BackRoom.box(into, Vector3(14.0, 1.9, 0.06), at + Vector3(0, 0.95, 5.36), panel)
	# the bench
	solid(into, Vector3(4.6, 0.9, 2.0), at + Vector3(0, 0.45, 4.2), panel)
	solid(into, Vector3(4.6, 1.95, 0.3), at + Vector3(0, 0.98, 3.1), panel)
	BackRoom.box(into, Vector3(4.9, 0.07, 0.6), at + Vector3(0, 1.97, 3.1), BackRoom.mat(Color(0.30, 0.17, 0.09), 0.3, 0.4, 1.0))
	_model(into, "femur_clean", at + Vector3(0.9, 2.05, 3.05), 0.34).rotation.z = PI / 2     # the gavel
	# witness stand, dock, jury box, clerk
	solid(into, Vector3(1.5, 0.3, 1.5), at + Vector3(-2.4, 0.15, 2.0), panel)
	solid(into, Vector3(1.5, 0.85, 0.1), at + Vector3(-2.4, 0.72, 1.2), panel)
	for s: float in [-0.75, 0.75]:
		BackRoom.box(into, Vector3(1.6, 0.06, 0.06), at + Vector3(s * 0.0, 0.98, -1.4), panel)
		BackRoom.box(into, Vector3(0.07, 1.0, 0.07), at + Vector3(s, 0.5, -1.4), panel)
	solid(into, Vector3(1.4, 0.25, 4.8), at + Vector3(-5.5, 0.12, -0.1), panel)
	solid(into, Vector3(0.12, 0.8, 4.8), at + Vector3(-4.55, 0.55, -0.1), panel)
	solid(into, Vector3(1.7, 0.8, 0.8), at + Vector3(3.4, 0.4, 0.4), panel)
	_model(into, "hand", at + Vector3(3.2, 0.92, 0.4), 0.2)
	for z: float in [-4.4, -3.3]:                                            # public benches
		for x: float in [-3.2, 3.2]:
			solid(into, Vector3(3.4, 0.45, 0.45), at + Vector3(x, 0.22, z), panel)
	# scales
	var gold := BackRoom.mat(Color(0.72, 0.52, 0.22), 0.3, 0.3, 2.0)
	gold.metallic = 0.7
	BackRoom.tube(into, 0.03, 0.03, 1.0, at + Vector3(0, 3.65, 5.1), gold, 10)
	BackRoom.box(into, Vector3(2.4, 0.06, 0.06), at + Vector3(0, 3.6, 5.05), gold).rotation.z = 0.12
	for s: float in [-1.0, 1.0]:
		var pan := at + Vector3(s * 1.15, 3.05 + s * 0.14, 5.0)
		BackRoom.tube(into, 0.36, 0.22, 0.09, pan, gold, 28)
		for k in 3:
			var a := TAU * k / 3.0
			BackRoom.tube(into, 0.006, 0.006, 0.5, pan + Vector3(cos(a) * 0.17, 0.27, sin(a) * 0.1), gold, 5).rotation.z = cos(a) * 0.6
		_model(into, "heart" if s < 0 else "brain", pan + Vector3(0, 0.17, -0.02), 0.34)
	sign_(into, "NOBODY IS ABOVE THE LAW\nexcept the judge, he has a step", at + Vector3(5.0, 3.2, 5.3), Color(0.95, 0.85, 0.6), 34, PI)


## Nigel's stall and the toes that lead to it. Rebuilt every night.
static func market(into: Node3D, at: Vector3, turn: float) -> void:
	var out := Basis(Vector3.UP, turn)
	var stall := Node3D.new()
	into.add_child(stall)
	stall.position = at
	stall.rotation.y = turn
	var wood := BackRoom.mat(Color(0.24, 0.15, 0.09), 0.7, 0.6, 2.0)
	var cloth := BackRoom.mat(Color(0.30, 0.07, 0.16), 0.9, 0.5, 2.0)
	solid(stall, Vector3(2.3, 0.85, 0.6), Vector3(0, 0.42, 0.75), wood)
	for s: float in [-1.0, 1.0]:
		BackRoom.tube(stall, 0.03, 0.03, 2.3, Vector3(s * 1.15, 1.15, 1.0), wood, 8)
	BackRoom.box(stall, Vector3(2.6, 0.04, 1.5), Vector3(0, 2.3, 0.6), cloth).rotation.x = 0.16
	BackRoom.bulb(stall, Vector3(0.3, 1.95, 0.9), Color(1.0, 0.5, 0.75), 1.6, 5.0)
	for i in 6:
		_model(stall, ["ear", "nose_hook", "kidney", "tongue", "finger", "teeth_gold"][i], Vector3(-0.9 + i * 0.36, 0.96, 0.75 + 0.08 * sin(i * 2.0)), 0.17)
	sign_(stall, "NOTHING FOR SALE\n(please)", Vector3(0, 0.45, 1.07), Color(1.0, 0.75, 0.85), 34)
	for i in 14:                                                             # follow the toes
		var spot := at + out * Vector3(0.4 * sin(i * 1.3), 0, 1.9) + Vector3((i + 1) * (1.6 if at.x < 0 else -1.6), 0.03, 0.25 * sin(i * 2.1))
		var toe := _model(into, "big_toe", spot, 0.09)
		toe.rotation = Vector3(-PI / 2, i * 1.9, 0)
