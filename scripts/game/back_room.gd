class_name BackRoom
extends RefCounted
## The small casino back room: stained wallpaper, a felt table, one bad lamp.

static var _blood: StandardMaterial3D


static func blood() -> StandardMaterial3D:
	if _blood == null:
		_blood = StandardMaterial3D.new()
		_blood.albedo_color = Color(0.33, 0.012, 0.016)
		_blood.roughness = 0.12
		_blood.metallic_specular = 0.7
	return _blood


static var _grimes: Dictionary = {}


## Dirt, made once per strength and shared: making it is slow.
static func _grime(amount: float) -> NoiseTexture2D:
	var key := snappedf(amount, 0.2)
	if not _grimes.has(key):
		var n := FastNoiseLite.new()
		n.frequency = 0.03
		n.fractal_octaves = 5
		var ramp := Gradient.new()
		ramp.set_color(0, Color.WHITE.darkened(key))
		ramp.set_color(1, Color.WHITE)
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.noise = n
		t.seamless = true
		t.color_ramp = ramp
		_grimes[key] = t
	return _grimes[key]


static func mat(color: Color, rough := 0.8, noise := 0.0, scale := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if noise > 0.0:
		m.albedo_texture = _grime(noise)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * scale
	return m


static func box(into: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = m
	i.mesh = b
	i.position = at
	into.add_child(i)
	return i


static func tube(into: Node3D, top: float, bottom: float, height: float, at: Vector3, m: Material, sides := 48) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	c.material = m
	i.mesh = c
	i.position = at
	into.add_child(i)
	return i


static func chair(rig: Node3D) -> void:
	if rig.has_node("Chair"):
		return
	var c := Node3D.new()
	c.name = "Chair"
	rig.add_child(c)
	var leather := mat(Color(0.26, 0.06, 0.06), 0.45, 0.4, 3.0)
	var wood := mat(Color(0.16, 0.09, 0.05), 0.6)
	box(c, Vector3(0.46, 0.07, 0.44), Vector3(0, 0.455, 0.0), leather)
	box(c, Vector3(0.44, 0.52, 0.05), Vector3(0, 0.80, -0.25), leather).rotation.x = -0.10
	for x: float in [-0.19, 0.19]:
		for z: float in [-0.18, 0.18]:
			tube(c, 0.02, 0.014, 0.42, Vector3(x, 0.21, z), wood, 10)


static func build(into: Node3D) -> void:
	walls(into)
	furniture(into)


static func walls(into: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.012)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.42, 0.52)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.ssao_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.035
	env.volumetric_fog_albedo = Color(0.8, 0.75, 0.68)
	var we := WorldEnvironment.new()
	we.environment = env
	into.add_child(we)
	var paper := mat(Color(0.34, 0.37, 0.25), 0.9, 0.55, 0.45)
	var panel := mat(Color(0.17, 0.09, 0.055), 0.55, 0.5, 1.2)
	box(into, Vector3(7, 0.1, 7), Vector3(0, -0.05, 0), mat(Color(0.23, 0.13, 0.08), 0.5, 0.5, 1.0))
	box(into, Vector3(7, 0.1, 7), Vector3(0, 2.95, 0), mat(Color(0.30, 0.28, 0.25), 0.95, 0.5, 0.5))
	for i in 4:
		var a := i * PI / 2
		var out := Vector3(sin(a), 0, cos(a)) * 3.1
		var w := box(into, Vector3(6.4, 3, 0.1), out + Vector3(0, 1.45, 0), paper)
		w.rotation.y = a + (0.03 if i == 2 else 0.0)                         # nothing in Marrow is quite square
		box(into, Vector3(6.4, 0.95, 0.06), out * 0.975 + Vector3(0, 0.47, 0), panel).rotation.y = a
		box(into, Vector3(6.4, 0.06, 0.10), out * 0.965 + Vector3(0, 0.96, 0), panel).rotation.y = a
		for k in 15:                                                         # wallpaper stripes
			var side := Vector3(cos(a), 0, -sin(a)) * (k - 7) * 0.42
			box(into, Vector3(0.10, 1.95, 0.01), out * 0.982 + side + Vector3(0, 1.97, 0), mat(Color(0.40, 0.33, 0.20), 0.9)).rotation.y = a
	# crooked pictures of previous winners, mostly parts
	for picture: Array in [["heart", -1.9, 1.75, 0.06], ["skull_old", -0.75, 1.95, -0.05], ["hand_six", 0.55, 1.72, 0.03], ["lungs_smoker", 1.8, 1.9, -0.08]]:
		var f := Node3D.new()
		into.add_child(f)
		f.position = Vector3(picture[1], picture[2], -2.98)
		f.rotation.z = picture[3]
		box(f, Vector3(0.52, 0.62, 0.04), Vector3.ZERO, mat(Color(0.42, 0.29, 0.10), 0.35))
		box(f, Vector3(0.43, 0.53, 0.05), Vector3.ZERO, mat(Color(0.10, 0.09, 0.09), 0.9))
		var model := (load(PartModel.LIGHT % picture[0]) as PackedScene).instantiate() as Node3D
		f.add_child(model)
		var b := PartModel.bounds(model)
		var k := 0.34 / maxf(b.size.x, maxf(b.size.y, b.size.z))
		model.scale *= k
		model.position = -b.get_center() * k + Vector3(0, 0, 0.09)
	for l: Array in [[Vector3(0, 1.75, 1.5), Color(1.0, 0.72, 0.5), 0.55, 4.0], [Vector3(-2.4, 2.1, -1.6), Color(1.0, 0.25, 0.4), 1.3, 4.5], [Vector3(2.5, 2.0, -1.2), Color(0.35, 0.55, 1.0), 0.9, 4.5]]:
		bulb(into, l[0], l[1], l[2], l[3])


static func bulb(into: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = color
	o.light_energy = energy
	o.omni_range = reach
	into.add_child(o)
	return o


static func furniture(into: Node3D) -> void:
	var felt := mat(Color(0.07, 0.24, 0.15), 0.95, 0.35, 2.0)
	var rim := mat(Color(0.24, 0.11, 0.05), 0.35, 0.4, 2.0)
	tube(into, 0.70, 0.70, 0.03, Vector3(0, 0.745, 0), felt, 72)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.67
	torus.outer_radius = 0.77
	torus.rings = 72
	torus.material = rim
	ring.mesh = torus
	ring.position.y = 0.735
	into.add_child(ring)
	tube(into, 0.10, 0.16, 0.68, Vector3(0, 0.36, 0), rim, 24)
	tube(into, 0.42, 0.46, 0.06, Vector3(0, 0.03, 0), rim, 36)
	# lamp
	var lamp := SpotLight3D.new()
	lamp.name = "Lamp"
	lamp.light_color = Color(1.0, 0.80, 0.52)
	lamp.light_energy = 5.0
	lamp.spot_range = 5.0
	lamp.spot_angle = 58
	lamp.shadow_enabled = true
	lamp.position = Vector3(0, 2.28, 0)
	lamp.rotation.x = -PI / 2
	into.add_child(lamp)
	var shade := tube(into, 0.07, 0.30, 0.20, Vector3(0, 2.36, 0), mat(Color(0.08, 0.22, 0.14), 0.3), 40)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tube(into, 0.006, 0.006, 0.6, Vector3(0, 2.72, 0), mat(Color(0.05, 0.05, 0.05)), 8)
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Color(1, 0.8, 0.5)
	glow.emission_energy_multiplier = 4.0
	tube(into, 0.05, 0.05, 0.02, Vector3(0, 2.27, 0), glow, 20)
