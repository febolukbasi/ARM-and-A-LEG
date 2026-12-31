class_name Dressing
extends RefCounted
## The things that make a room look lived in: trim, pipes, lamps, bottles, books, paper, and the mess people leave.
## Materials are shared, and gather() melts a finished room into a handful of meshes so that detail stays cheap.

static var _mats: Dictionary = {}
const KINDS: Dictionary = {                                                 # colour, roughness, grime, scale, metallic
	"iron": [Color(0.07, 0.075, 0.08), 0.5, 0.4, 2.0, 0.5], "gold": [Color(0.70, 0.50, 0.20), 0.3, 0.35, 2.0, 0.75],
	"dark": [Color(0.15, 0.075, 0.045), 0.38, 0.5, 1.2, 0.0], "wood": [Color(0.30, 0.17, 0.09), 0.5, 0.5, 1.6, 0.0], "pine": [Color(0.44, 0.31, 0.18), 0.75, 0.5, 2.0, 0.0],
	"tin": [Color(0.42, 0.43, 0.43), 0.35, 0.45, 3.0, 0.5], "copper": [Color(0.52, 0.25, 0.13), 0.35, 0.6, 2.5, 0.7], "enamel": [Color(0.66, 0.67, 0.60), 0.25, 0.35, 1.0, 0.0],
	"red": [Color(0.42, 0.05, 0.06), 0.45, 0.4, 2.0, 0.0], "velvet": [Color(0.30, 0.03, 0.06), 0.95, 0.4, 3.0, 0.0], "green": [Color(0.09, 0.20, 0.14), 0.6, 0.4, 2.0, 0.0],
	"cloth": [Color(0.42, 0.38, 0.30), 0.95, 0.5, 3.0, 0.0], "blue": [Color(0.14, 0.20, 0.30), 0.9, 0.5, 3.0, 0.0], "paper": [Color(0.74, 0.69, 0.56), 0.95, 0.35, 4.0, 0.0],
	"china": [Color(0.82, 0.78, 0.70), 0.18, 0.15, 6.0, 0.0], "stone": [Color(0.50, 0.48, 0.43), 0.75, 0.5, 1.2, 0.0], "black": [Color(0.03, 0.03, 0.035), 0.3, 0.2, 2.0, 0.0], "bone": [Color(0.78, 0.72, 0.58), 0.5, 0.35, 5.0, 0.0]}


static func mat(kind: String) -> StandardMaterial3D:
	if not _mats.has(kind):
		var k: Array = KINDS[kind]
		var m := BackRoom.mat(k[0], k[1], k[2], k[3])
		m.metallic = k[4]
		_mats[kind] = m
	return _mats[kind]


static func glass(colour: Color) -> StandardMaterial3D:
	var key := "glass" + colour.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = colour
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		_mats[key] = m
	return _mats[key]


static func glow(colour: Color, power := 1.5) -> StandardMaterial3D:
	var key := "glow%s%.1f" % [colour.to_html(), power]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = colour
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = power
		_mats[key] = m
	return _mats[key]


## Many copies of one mesh in one draw. size and turn are optional, one per spot.
static func many(into: Node3D, mesh: Mesh, spots: PackedVector3Array, sizes: PackedVector3Array = [], colours: PackedColorArray = [], turns: PackedFloat32Array = []) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		var b := Basis(Vector3.UP, turns[i] if not turns.is_empty() else 0.0)
		if not sizes.is_empty():
			b = b.scaled_local(sizes[i])
		mm.set_instance_transform(i, Transform3D(b, spots[i]))
		if not colours.is_empty():
			mm.set_instance_color(i, colours[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	into.add_child(n)


static func _tinted(rough: float) -> StandardMaterial3D:
	var key := "tinted%.2f" % rough
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = rough
		_mats[key] = m
	return _mats[key]


static func _along(turn: float) -> Vector3:
	return Vector3(cos(turn), 0, -sin(turn))


## A shelf's worth of bottles standing along a line.
static func bottles(into: Node3D, at: Vector3, length: float, turn: float, seed_: int, tall := 0.30) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var body := CylinderMesh.new()
	body.top_radius = 0.036
	body.bottom_radius = 0.040
	body.height = 1.0
	body.radial_segments = 10
	body.rings = 1
	body.material = _tinted(0.08)
	var neck := body.duplicate() as CylinderMesh
	neck.top_radius = 0.012
	neck.bottom_radius = 0.018
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var sa := PackedVector3Array()
	var sb := PackedVector3Array()
	var dyes := PackedColorArray()
	var x := -length * 0.5
	while x < length * 0.5:
		var h := tall * rng.randf_range(0.45, 0.72)
		var p := at + _along(turn) * x
		a.append(p + Vector3(0, h * 0.5, 0))
		sa.append(Vector3(rng.randf_range(0.8, 1.25), h, rng.randf_range(0.8, 1.2)))
		b.append(p + Vector3(0, h + tall * 0.13, 0))
		sb.append(Vector3(1, tall * 0.27, 1))
		dyes.append([Color(0.20, 0.09, 0.02), Color(0.04, 0.15, 0.07), Color(0.32, 0.17, 0.04), Color(0.30, 0.03, 0.04), Color(0.10, 0.14, 0.22), Color(0.38, 0.34, 0.24)][rng.randi() % 6])
		x += rng.randf_range(0.085, 0.16)
	many(into, body, a, sa, dyes)
	many(into, neck, b, sb, dyes)


static func books(into: Node3D, at: Vector3, length: float, turn: float, seed_: int, high := 0.26) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var one := BoxMesh.new()
	one.material = _tinted(0.8)
	var a := PackedVector3Array()
	var s := PackedVector3Array()
	var c := PackedColorArray()
	var r := PackedFloat32Array()
	var x := -length * 0.5
	while x < length * 0.5:
		var w := rng.randf_range(0.022, 0.055)
		var h := high * rng.randf_range(0.7, 1.0)
		a.append(at + _along(turn) * (x + w * 0.5) + Vector3(0, h * 0.5, 0))
		s.append(Vector3(w, h, rng.randf_range(0.14, 0.19)))
		c.append([Color(0.22, 0.06, 0.05), Color(0.08, 0.13, 0.10), Color(0.24, 0.16, 0.07), Color(0.07, 0.09, 0.16), Color(0.30, 0.25, 0.16)][rng.randi() % 5])
		r.append(turn)
		x += w + (rng.randf_range(0.05, 0.16) if rng.randf() < 0.07 else 0.003)
	many(into, one, a, s, c, r)


## Skirting, picture rail and cornice round a room, with a gap for the door. at is the middle of the floor.
static func trim(into: Node3D, at: Vector3, size: Vector3, door_x: float, door_w: float, kind := "dark") -> void:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var m := mat(kind)
	for row: Array in [[0.09, 0.18, 0.045], [size.y - 0.62, 0.05, 0.05], [size.y - 0.05, 0.10, 0.16], [size.y - 0.15, 0.06, 0.09]]:
		var y: float = row[0]
		var h: float = row[1]
		var d: float = row[2]
		for s: float in [-1.0, 1.0]:
			BackRoom.box(into, Vector3(d, h, size.z), at + Vector3(s * (hx - d * 0.5), y, 0), m)
		BackRoom.box(into, Vector3(size.x, h, d), at + Vector3(0, y, hz - d * 0.5), m)
		if y > 2.4:
			BackRoom.box(into, Vector3(size.x, h, d), at + Vector3(0, y, -hz + 0.12 + d * 0.5), m)
		else:
			var l := door_x - door_w * 0.5 + hx
			var r := hx - door_x - door_w * 0.5
			BackRoom.box(into, Vector3(l, h, d), at + Vector3(-hx + l * 0.5, y, -hz + 0.12 + d * 0.5), m)
			BackRoom.box(into, Vector3(r, h, d), at + Vector3(hx - r * 0.5, y, -hz + 0.12 + d * 0.5), m)
	for s: float in [-1.0, 1.0]:                                              # door frame
		BackRoom.box(into, Vector3(0.12, 2.34, 0.22), at + Vector3(door_x + s * (door_w * 0.5 + 0.06), 1.17, -hz + 0.08), m)
	BackRoom.box(into, Vector3(door_w + 0.36, 0.16, 0.26), at + Vector3(door_x, 2.40, -hz + 0.08), m)


static func beams(into: Node3D, at: Vector3, size: Vector3, n: int, kind := "dark") -> void:
	for i in n:
		BackRoom.box(into, Vector3(size.x, 0.20, 0.16), at + Vector3(0, size.y - 0.10, size.z * ((i + 0.5) / n - 0.5)), mat(kind))


## A pipe through a list of corners, with joints that have all been repaired once.
static func pipe(into: Node3D, points: Array, r := 0.035, kind := "copper") -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var t := BackRoom.tube(into, r, r, a.distance_to(b), (a + b) * 0.5, mat(kind), 10)
		var d := (b - a).normalized()
		if absf(d.y) < 0.99:
			t.quaternion = Quaternion(Vector3.UP, d)
		BackRoom.tube(into, r * 1.5, r * 1.5, r * 2.6, b, mat("iron"), 10).quaternion = t.quaternion


static func radiator(into: Node3D, at: Vector3, turn: float, n := 8) -> void:
	for i in n:
		BackRoom.tube(into, 0.036, 0.036, 0.56, at + _along(turn) * ((i - n * 0.5) * 0.085) + Vector3(0, 0.38, 0), mat("enamel"), 8)
	for y: float in [0.14, 0.62]:
		var bar := BackRoom.box(into, Vector3(n * 0.085, 0.05, 0.05), at + Vector3(0, y, 0) - _along(turn) * 0.04, mat("enamel"))
		bar.rotation.y = turn


static func sconce(into: Node3D, at: Vector3, turn: float, colour := Color(1.0, 0.66, 0.36), light := true) -> void:
	var out := Vector3(sin(turn), 0, cos(turn))
	BackRoom.box(into, Vector3(0.10, 0.20, 0.03), at + out * 0.015, mat("gold")).rotation.y = turn
	BackRoom.tube(into, 0.012, 0.012, 0.14, at + out * 0.10 + Vector3(0, 0.02, 0), mat("gold"), 6)
	BackRoom.tube(into, 0.105, 0.06, 0.15, at + out * 0.11 + Vector3(0, 0.13, 0), glow(colour.lerp(Color(0.8, 0.6, 0.4), 0.3), 1.1), 16)
	if light:
		BackRoom.bulb(into, at + out * 0.30 + Vector3(0, 0.18, 0), colour, 1.1, 3.2)


static func pendant(into: Node3D, at: Vector3, drop: float, kind := "green", colour := Color(1.0, 0.72, 0.42), power := 2.2) -> void:
	BackRoom.tube(into, 0.006, 0.006, drop, at - Vector3(0, drop * 0.5, 0), mat("black"), 5)
	BackRoom.tube(into, 0.05, 0.24, 0.16, at - Vector3(0, drop, 0), mat(kind), 24)
	BackRoom.tube(into, 0.05, 0.05, 0.05, at - Vector3(0, drop + 0.07, 0), glow(colour, 3.0), 10)
	BackRoom.bulb(into, at - Vector3(0, drop + 0.25, 0), colour, power, 5.0)


static func stool(into: Node3D, at: Vector3, kind := "red") -> void:
	BackRoom.tube(into, 0.18, 0.17, 0.09, at + Vector3(0, 0.74, 0), mat(kind), 20)
	BackRoom.tube(into, 0.03, 0.03, 0.70, at + Vector3(0, 0.36, 0), mat("tin"), 10)
	BackRoom.tube(into, 0.14, 0.18, 0.04, at + Vector3(0, 0.02, 0), mat("tin"), 20)
	var ring := BackRoom.tube(into, 0.13, 0.13, 0.02, at + Vector3(0, 0.25, 0), mat("tin"), 16)
	ring.name = "ring"


static func sofa(into: Node3D, at: Vector3, turn: float, w := 1.7, kind := "green") -> void:
	var n := Node3D.new()
	into.add_child(n)
	n.position = at
	n.rotation.y = turn
	TownBuilder.solid(n, Vector3(w, 0.34, 0.75), Vector3(0, 0.24, 0), mat(kind))
	TownBuilder.solid(n, Vector3(w, 0.62, 0.20), Vector3(0, 0.62, -0.34), mat(kind)).rotation.x = -0.12
	for s: float in [-1.0, 1.0]:
		TownBuilder.solid(n, Vector3(0.18, 0.52, 0.80), Vector3(s * (w * 0.5), 0.33, 0), mat(kind))
		BackRoom.tube(n, 0.10, 0.10, 0.80, Vector3(s * (w * 0.5), 0.60, 0), mat(kind), 14).rotation.x = PI / 2
		var c := BackRoom.box(n, Vector3(w * 0.46, 0.13, 0.62), Vector3(s * w * 0.235, 0.45, 0.04), mat(kind))
		c.rotation = Vector3(0.03 * s, 0.02, 0.03 * s)
	BackRoom.box(n, Vector3(0.38, 0.34, 0.12), Vector3(-w * 0.28, 0.66, -0.12), mat("cloth")).rotation = Vector3(-0.4, 0.2, 0.25)


## Loose paper, cigarette ends and things nobody has claimed.
static func litter(into: Node3D, at: Vector3, area: Vector2, n: int, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var sheet := BoxMesh.new()
	sheet.material = _tinted(0.95)
	var a := PackedVector3Array()
	var s := PackedVector3Array()
	var c := PackedColorArray()
	var r := PackedFloat32Array()
	for i in n:
		a.append(at + Vector3(rng.randf_range(-0.5, 0.5) * area.x, 0.006 + i * 0.0003, rng.randf_range(-0.5, 0.5) * area.y))
		var end := rng.randf() < 0.45
		s.append(Vector3(0.05, 0.010, 0.010) if end else Vector3(rng.randf_range(0.10, 0.22), 0.003, rng.randf_range(0.14, 0.28)))
		c.append(Color(0.70, 0.52, 0.30) if end else Color(0.52, 0.48, 0.38) * rng.randf_range(0.5, 1.0))
		r.append(rng.randf() * TAU)
	many(into, sheet, a, s, c, r)


static func jar(into: Node3D, part: String, at: Vector3, r := 0.10, h := 0.26, tint := Color(0.60, 0.80, 0.55, 0.28)) -> Node3D:
	BackRoom.tube(into, r, r, h, at + Vector3(0, h * 0.5, 0), glass(tint), 20)
	BackRoom.tube(into, r * 1.03, r * 1.03, 0.03, at + Vector3(0, h + 0.01, 0), mat("gold"), 20)
	return TownBuilder._model(into, part, at + Vector3(0, h * 0.47, 0), minf(h * 0.72, r * 1.6)) if part != "" else null


static func boxes(into: Node3D, at: Vector3, turn: float, sizes: Array) -> void:
	var y := 0.0
	for i in sizes.size():
		var s: Vector3 = sizes[i]
		TownBuilder.solid(into, s, at + Vector3(sin(i * 2.3) * 0.04, y + s.y * 0.5, cos(i * 1.7) * 0.03), mat("pine")).rotation.y = turn + sin(i * 5.1) * 0.16
		BackRoom.box(into, Vector3(s.x * 0.16, 0.004, s.z * 1.002), at + Vector3(sin(i * 2.3) * 0.04, y + s.y, cos(i * 1.7) * 0.03), mat("paper")).rotation.y = turn + sin(i * 5.1) * 0.16
		y += s.y


static func chair(into: Node3D, at: Vector3, turn: float, kind := "dark") -> void:
	var n := Node3D.new()
	into.add_child(n)
	n.position = at
	n.rotation.y = turn
	BackRoom.box(n, Vector3(0.42, 0.05, 0.42), Vector3(0, 0.46, 0), mat(kind))
	for x: float in [-0.18, 0.18]:
		for z: float in [-0.18, 0.18]:
			BackRoom.tube(n, 0.018, 0.022, 0.46, Vector3(x, 0.23, z), mat(kind), 8)
		BackRoom.tube(n, 0.018, 0.018, 0.50, Vector3(x, 0.72, -0.19), mat(kind), 8).rotation.x = -0.10
	for y: float in [0.66, 0.80, 0.93]:
		BackRoom.box(n, Vector3(0.38, 0.055, 0.02), Vector3(0, y, -0.195 - (y - 0.5) * 0.09), mat(kind))


## Melts every plain mesh below a node into one mesh per material. Lights, models, text and moving things stay as they are.
static func gather(root: Node3D) -> void:
	var tools: Dictionary = {}
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not (m.mesh is BoxMesh or m.mesh is CylinderMesh) or not m.visible or m.get_child_count() > 0 or m.is_in_group("moves"):
			continue
		var skin: Material = m.material_override if m.material_override != null else (m.mesh as PrimitiveMesh).material
		if skin == null or skin is ShaderMaterial:
			continue
		if not tools.has(skin):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[skin] = st
		var at := Transform3D.IDENTITY
		var n: Node = m
		while n != root:
			at = (n as Node3D).transform * at
			n = n.get_parent()
		(tools[skin] as SurfaceTool).append_from(m.mesh, 0, at)
		m.free()
	for skin: Material in tools:
		var out := MeshInstance3D.new()
		out.mesh = (tools[skin] as SurfaceTool).commit()
		out.material_override = skin
		root.add_child(out)
