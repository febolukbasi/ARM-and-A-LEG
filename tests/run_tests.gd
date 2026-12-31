extends SceneTree
## Runs every check without a screen. Prints failures only, then a summary.
## godot --headless --path . -s tests/run_tests.gd

const PEOPLE := 12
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
	_test_light_parts()
	await _test_heads()
	await _test_viewer()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".glb"):
			out.append(dir + f)
	return out


func triangles(root: Node) -> int:
	var n := 0
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			n += (m.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n


func _test_light_parts() -> void:
	var all := files("res://assets/parts_light/")
	check(all.size() > 130, "expected over 130 light parts, found %d" % all.size())
	for f in all:
		var scene := load(f) as PackedScene
		check(scene != null, "loads: " + f)
		if scene == null:
			continue
		var node := scene.instantiate()
		var n := triangles(node)
		check(n > 200 and n <= 2600, "%s has %d triangles" % [f, n])
		var mesh := node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var mat := mesh.mesh.surface_get_material(0) as BaseMaterial3D
		check(mat != null and mat.albedo_texture != null and mat.normal_texture != null, "textures: " + f)
		node.free()


func _test_heads() -> void:
	var all := files("res://assets/heads/")
	check(all.size() == PEOPLE, "expected %d heads, found %d" % [PEOPLE, all.size()])
	for f in all:
		var rig := FaceRig.new()
		rig.add_child((load(f) as PackedScene).instantiate())
		root.add_child(rig)
		check(rig.head != null, "head mesh: " + f)
		check(rig.eyes.size() == (1 if f.contains("pirate") else 2), "eyes: " + f)
		var n := triangles(rig)
		check(n < 24000, "%s has %d triangles" % [f, n])
		for shape in FaceRig.SHAPES:
			check(rig.head.find_blend_shape_by_name(shape) >= 0, "%s in %s" % [shape, f])
			var no_eye := shape == &"blink_l" and rig.eyes.size() == 1  # eyepatch
			check(_moves(rig.head, shape) != no_eye, "%s moves the right things in %s" % [shape, f])
		await _test_behaviour(rig, f)
		rig.free()


## The largest movement of a face shape should be visible but not absurd (1 mm to 6 cm).
func _moves(head: MeshInstance3D, shape: StringName) -> bool:
	var i := head.find_blend_shape_by_name(shape)
	var base := head.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var moved := (head.mesh as ArrayMesh).surface_get_blend_shape_arrays(0)[i][Mesh.ARRAY_VERTEX] as PackedVector3Array
	var relative := (head.mesh as ArrayMesh).blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	var far := 0.0
	for v in range(base.size()):
		far = maxf(far, (moved[v] if relative else moved[v] - base[v]).length())
	return far > 0.001 and far < 0.06


func _test_behaviour(rig: FaceRig, f: String) -> void:
	await process_frame
	rig.set_process(false)
	var blinked := false
	var reopened := false
	for i in 1200:
		rig._process(1.0 / 60.0)
		blinked = blinked or rig.get_shape(&"blink_l") > 0.8
		reopened = reopened or (blinked and rig.get_shape(&"blink_l") < 0.01)
	check(blinked and reopened, "blinks and opens again: " + f)
	check(rig.get_shape(&"jaw_open") < 0.01, "mouth stays shut when silent: " + f)
	var done := [false]
	rig.finished_talking.connect(func() -> void: done[0] = true)
	rig.say("Mama, a hot potato?")
	var opened := 0.0
	var rounded := 0.0
	for i in 200:
		rig._process(1.0 / 60.0)
		opened = maxf(opened, rig.get_shape(&"jaw_open"))
		rounded = maxf(rounded, rig.get_shape(&"mouth_round"))
	check(opened > 0.4 and rounded > 0.3, "mouth moves while talking: " + f)
	check(done[0] and not rig.is_talking() and rig.get_shape(&"jaw_open") < 0.01, "stops talking: " + f)
	for eye in rig.eyes:
		check(eye.rotation.length() < 0.6, "eyes stay in their sockets: " + f)


func _test_viewer() -> void:
	var viewer := (load("res://scenes/face_viewer.tscn") as PackedScene).instantiate()
	root.add_child(viewer)
	for i in 5:
		await process_frame
	check(viewer.rigs.size() == PEOPLE, "viewer shows everyone")
	for i in PEOPLE:
		viewer.speak(i)
		check(viewer.rigs[i].is_talking(), "viewer: %d talks" % i)
	viewer.free()
