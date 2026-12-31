class_name Signs
extends RefCounted
## Everything written in Marrow is written on something. Pictures come from tools/signs/make_signs.py.
## All signs face +z when turn is 0.

const PATH := "res://assets/signs/%s.jpg"
static var _mats: Dictionary = {}


static func material(name_: String) -> StandardMaterial3D:
	if not _mats.has(name_):
		var m := StandardMaterial3D.new()
		var t := load(PATH % name_) as Texture2D
		m.albedo_texture = t
		m.roughness = 0.38 if name_.begins_with("st_") or name_ in ["police", "station", "oops", "lost_limb"] else 0.72
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if name_.begins_with("neon_"):
			m.albedo_color = Color(0.35, 0.35, 0.35)
			m.emission_enabled = true
			m.emission_texture = t
			m.emission_energy_multiplier = 2.6
		_mats[name_] = m
	return _mats[name_]


static func size_of(name_: String, width: float) -> Vector2:
	var t := material(name_).albedo_texture
	return Vector2(width, width * t.get_height() / t.get_width())


## A flat sign on a wall. thick 0 is paper, anything else gets a body and edges.
static func put(into: Node3D, name_: String, at: Vector3, width: float, turn := 0.0, tilt := 0.0, thick := 0.035) -> Node3D:
	var n := Node3D.new()
	into.add_child(n)
	n.position = at
	n.rotation = Vector3(0, turn, tilt)
	var s := size_of(name_, width)
	_face(n, name_, s, thick * 0.5 + 0.004)
	if thick > 0.0:
		BackRoom.box(n, Vector3(s.x, s.y, thick), Vector3.ZERO, Dressing.mat("iron"))
	return n


static func _face(n: Node3D, name_: String, s: Vector2, z: float, back := false) -> void:
	var q := QuadMesh.new()
	q.size = s
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = material(name_)
	m.position.z = -z if back else z
	m.rotation.y = PI if back else 0.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)


## Framed under glass, for things somebody was proud of.
static func framed(into: Node3D, name_: String, at: Vector3, width: float, turn := 0.0, tilt := 0.0) -> Node3D:
	var n := put(into, name_, at, width, turn, tilt, 0.02)
	var s := size_of(name_, width)
	for k: float in [-1.0, 1.0]:
		BackRoom.box(n, Vector3(s.x + 0.10, 0.05, 0.05), Vector3(0, k * (s.y * 0.5 + 0.025), 0.01), Dressing.mat("gold"))
		BackRoom.box(n, Vector3(0.05, s.y, 0.05), Vector3(k * (s.x * 0.5 + 0.025), 0, 0.01), Dressing.mat("gold"))
	return n


## Sticks out over the pavement on an iron arm, readable from both ends of the street.
static func hang(into: Node3D, name_: String, at: Vector3, width: float, wall_turn: float, glow := Color.BLACK) -> Node3D:
	var n := Node3D.new()
	into.add_child(n)
	n.position = at
	n.rotation.y = wall_turn + PI / 2
	var s := size_of(name_, width)
	var iron := Dressing.mat("iron")
	var c := Node3D.new()                                                    # the wall is at -x*... the arm runs along local x
	n.add_child(c)
	c.position.x = -(width * 0.5 + 0.25)
	BackRoom.box(c, Vector3(s.x + 0.06, s.y + 0.06, 0.07), Vector3.ZERO, iron)
	_face(c, name_, s, 0.042)
	_face(c, name_, s, 0.042, true)
	BackRoom.box(n, Vector3(width + 0.3, 0.035, 0.035), Vector3(-(width + 0.3) * 0.5, s.y * 0.5 + 0.14, 0), iron)
	for k: float in [-0.35, 0.35]:
		BackRoom.box(c, Vector3(0.012, 0.12, 0.012), Vector3(k * width, s.y * 0.5 + 0.08, 0), iron)
	if glow != Color.BLACK:
		BackRoom.bulb(c, Vector3(0, -s.y * 0.5 - 0.25, 0), glow, 1.3, 4.5)
	return c


## A solid object on an iron arm: you know the shop before you can read.
static func emblem(into: Node3D, part: String, at: Vector3, size: float, wall_turn: float) -> void:
	var n := Node3D.new()
	into.add_child(n)
	n.position = at
	n.rotation.y = wall_turn
	var iron := Dressing.mat("iron")
	BackRoom.box(n, Vector3(0.05, 0.05, 1.1), Vector3(0, size * 0.5 + 0.12, 0.55), iron)
	BackRoom.box(n, Vector3(0.03, 0.03, 0.8), Vector3(0, size * 0.5 - 0.10, 0.36), iron).rotation.x = -0.65
	BackRoom.box(n, Vector3(0.015, 0.16, 0.015), Vector3(0, size * 0.5 + 0.03, 0.95), iron)
	TownBuilder._model(n, part, Vector3(0, 0, 0.95), size).rotation.y = PI / 2


## Solid letters with depth.
static func letters(into: Node3D, text: String, font: String, at: Vector3, height: float, depth: float, m: Material, turn := 0.0) -> MeshInstance3D:
	var t := TextMesh.new()
	t.text = text
	t.font = load("res://assets/fonts/%s.ttf" % font)
	t.font_size = 96
	t.pixel_size = height / 70.0
	t.depth = depth
	t.curve_step = 1.5
	t.material = m
	var n := MeshInstance3D.new()
	n.mesh = t
	into.add_child(n)
	n.position = at
	n.rotation.y = turn
	return n


## A row of round bulbs, drawn in one go.
static func bulbs(into: Node3D, spots: PackedVector3Array, colour: Color, r := 0.045) -> void:
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r * 2.0
	ball.radial_segments = 10
	ball.rings = 5
	var m := StandardMaterial3D.new()
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = 3.2
	ball.material = m
	Dressing.many(into, ball, spots)
