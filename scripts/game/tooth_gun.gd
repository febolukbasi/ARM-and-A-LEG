class_name ToothGun
extends Node3D
## Grandfather's shotgun, in your hand. It only works out what you hit; the host decides what comes of it.

var town: Node3D
var shells := 0
var _kick := 0.0
var _flash := OmniLight3D.new()
var _teeth: Array[Node3D] = []


static func model(into: Node3D) -> void:
	for x: float in [-0.017, 0.017]:
		BackRoom.tube(into, 0.016, 0.017, 0.62, Vector3(x, 0.0, -0.40), Dressing.mat("iron"), 16).rotation.x = PI / 2
		BackRoom.tube(into, 0.012, 0.012, 0.004, Vector3(x, 0.0, -0.711), Dressing.mat("black"), 16).rotation.x = PI / 2
	BackRoom.box(into, Vector3(0.050, 0.030, 0.26), Vector3(0, -0.026, -0.27), Dressing.mat("wood"))
	BackRoom.box(into, Vector3(0.056, 0.060, 0.16), Vector3(0, -0.010, -0.02), Dressing.mat("gold"))
	BackRoom.box(into, Vector3(0.044, 0.070, 0.30), Vector3(0, -0.055, 0.19), Dressing.mat("wood")).rotation.x = 0.26
	BackRoom.box(into, Vector3(0.046, 0.110, 0.03), Vector3(0, -0.095, 0.34), Dressing.mat("bone")).rotation.x = 0.26
	for i in 5:
		BackRoom.box(into, Vector3(0.012, 0.016, 0.010), Vector3(-0.024 + i * 0.012, 0.024, -0.03), Dressing.mat("bone"))


func _ready() -> void:
	model(self)
	_flash.light_color = Color(1.0, 0.75, 0.4)
	_flash.light_energy = 0.0
	_flash.omni_range = 9.0
	_flash.position = Vector3(0, 0, -0.85)
	add_child(_flash)
	for i in 9:
		var t := BackRoom.box(self, Vector3(0.014, 0.020, 0.012), Vector3.ZERO, Dressing.mat("bone"))
		t.top_level = true
		t.visible = false
		_teeth.append(t)


func _process(delta: float) -> void:
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-7.0 * delta))
	_flash.light_energy = lerpf(_flash.light_energy, 0.0, 1.0 - exp(-18.0 * delta))
	position = Vector3(0.20, -0.19, -0.22 + _kick * 0.16)
	rotation = Vector3(_kick * 0.55, 0.05, 0.0)


func fire() -> void:
	_kick = 1.0
	_flash.light_energy = 5.0
	for t in _teeth:
		t.visible = true
		t.global_position = to_global(Vector3(0, 0, -0.75))
		var way := -global_basis.z + Vector3(randf_range(-0.09, 0.09), randf_range(-0.07, 0.07), randf_range(-0.09, 0.09))
		t.rotation = Vector3(randf(), randf(), randf()) * TAU
		var tw := create_tween()
		tw.tween_property(t, "global_position", t.global_position + way * 14.0, 0.45)
		tw.tween_callback(t.hide)


## The first person in a narrow cone in front of you, with nothing solid in between. "" if you shot the weather.
func target() -> String:
	var cam := get_viewport().get_camera_3d()
	var from := cam.global_position
	var ahead := -cam.global_basis.z
	var best := ""
	var near := 24.0
	for who: String in town.call("everybody"):
		var at: Vector3 = town.call("place_of", who) + Vector3(0, 0.35 if who in ["@tomas", "@seat"] else 1.1, 0)
		var d := at - from
		var far := d.length()
		if far > near or far < 0.2 or ahead.dot(d / far) < cos(atan(0.55 / far) + 0.04):
			continue
		var ray := PhysicsRayQueryParameters3D.create(from, at, 1, [(town.get("walker") as CollisionObject3D).get_rid()])
		var hit := cam.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or (hit["position"] as Vector3).distance_to(at) < 0.8:
			best = who
			near = far
	return best
