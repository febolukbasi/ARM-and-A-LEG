class_name CharacterRig
extends Node3D
## A whole person built from separate jointed pieces. Any piece can be removed, swapped or put in the wrong place.
## The walk is worked out from what is left: feet find the ground, a missing leg means hopping, no legs means crawling.
## Front is +Z. The origin is on the floor.

signal part_dropped(socket: StringName, body: RigidBody3D)

const PIECES := "res://assets/bodies/%s_%s.glb"
const HEADS := "res://assets/heads/head_%s.glb"
const SOCKETS: Array[StringName] = [&"head", &"arm_l", &"arm_r", &"hand_l", &"hand_r", &"leg_l", &"leg_r", &"foot_l", &"foot_r"]
const HAND_AT := 0.250
const THIGH := 0.420
const SHIN := 0.400
const SOLE := 0.085
const HEAD_SCALE := 1.12
const GAIT: Dictionary = {"sway": 0.04, "bounce": 1.0, "swing": 1.0, "stoop": 0.0, "pace": 1.0, "shiver": 0.0, "noodle": 0.0}

## Metres per second. The animation follows this; the owner moves the node.
var speed := 0.0
## 0 is fine, 1 is a bad limp on that side.
var hurt_l := 0.0
var hurt_r := 0.0
var sitting := false
## Hip height while sitting.
var seat := 0.62
## Holding cards up in front, one hand at a time.
var hold_l := false
var hold_r := false
var _tell := 0.0
var gait: Dictionary = GAIT.duplicate()
var face: FaceRig
var hips: Node3D
var torso: Node3D
var neck: Node3D
var _joints: Dictionary = {}
var _filled: Dictionary = {}
var _phase := 0.0
var _time := 0.0
var _lean := 0.0
var _drop := 0.0
var _gesture := 0.0
var _look: Node3D
var _tint := Color.WHITE
static var _tinted: Dictionary = {}


static func create(person: Dictionary) -> CharacterRig:
	var rig := CharacterRig.new()
	rig.dress(person)
	return rig


func dress(person: Dictionary) -> void:
	gait.merge(person.get("gait", {}) as Dictionary, true)
	var outfit: String = person["outfit"]
	var dye: Variant = person.get("tint", Color.WHITE)
	_tint = dye if dye is Color else Color(dye[0], dye[1], dye[2])                # data files have no colours, only numbers
	hips = _joint(self, "hips", Vector3(0, 1.0, 0))
	_joints[&"hips"] = hips
	hips.add_child(_piece(outfit, "pelvis"))
	torso = _joint(hips, "torso", Vector3.ZERO)
	torso.add_child(_piece(outfit, "torso"))
	neck = _joint(torso, "neck", Vector3(0, 0.45, -0.018))
	for side: String in ["l", "r"]:
		var up_half := _joint(torso, "upper_" + side, Vector3.ZERO)
		var low_half := _joint(hips, "lower_" + side, Vector3.ZERO)
		if side == "r":
			up_half.scale.x = -1.0
			low_half.scale.x = -1.0
		var shoulder := _joint(up_half, "shoulder_" + side, Vector3(0.198, 0.395, -0.004))
		var elbow := _joint(shoulder, "elbow_" + side, Vector3(0, -0.285, -0.003))
		_joint(elbow, "wrist_" + side, Vector3(0, -HAND_AT, 0.002))
		var hip := _joint(low_half, "hip_" + side, Vector3(0.098, -0.095, -0.004))
		var knee := _joint(hip, "knee_" + side, Vector3(0, -THIGH, 0))
		_joint(knee, "ankle_" + side, Vector3(0, -SHIN, -0.006))
	for socket in SOCKETS:
		attach(socket, person["head"] if socket == &"head" else outfit)
	face.nerves = person.get("nerves", 0.15)


func joint(joint_name: StringName) -> Node3D:
	return _joints[joint_name]


func has_part(socket: StringName) -> bool:
	if not _filled.has(socket):
		return false
	match socket:
		&"hand_l": return _filled.has(&"arm_l")
		&"hand_r": return _filled.has(&"arm_r")
		&"foot_l": return _filled.has(&"leg_l")
		&"foot_r": return _filled.has(&"leg_r")
	return true


## Puts a piece in a socket. kind is the outfit or person it came from.
## as_piece lets you put the wrong thing there, such as "foot" on a wrist.
func attach(socket: StringName, kind: String, as_piece := "") -> void:
	_clear(socket)
	var side := String(socket).right(1)
	var nodes: Array[Node3D] = []
	if socket == &"head":
		face = FaceRig.new()
		face.add_child((load(HEADS % kind) as PackedScene).instantiate())
		face.scale = Vector3.ONE * HEAD_SCALE
		face.position = Vector3(0, 0.142, 0.026)
		face.look_target = _look
		neck.add_child(face)
		nodes.append(face)
	elif String(socket).begins_with("arm"):
		nodes.append(_put(kind, "arm_upper", _joints[StringName("shoulder_" + side)]))
		nodes.append(_put(kind, "arm_lower", _joints[StringName("elbow_" + side)]))
	elif String(socket).begins_with("leg"):
		nodes.append(_put(kind, "leg_upper", _joints[StringName("hip_" + side)]))
		nodes.append(_put(kind, "leg_lower", _joints[StringName("knee_" + side)]))
	else:
		var hand := String(socket).begins_with("hand")
		var place: Node3D = _joints[StringName(("wrist_" if hand else "ankle_") + side)]
		nodes.append(_put(kind, as_piece if as_piece != "" else ("hand" if hand else "foot"), place))
	_filled[socket] = nodes


## Removes a part. With into set, it falls off as a loose physical object with some speed.
func detach(socket: StringName, into: Node = null, push := Vector3.ZERO) -> RigidBody3D:
	if not _filled.has(socket):
		return null
	var group: Array[StringName] = [socket]
	var end := StringName(String(socket).replace("arm", "hand").replace("leg", "foot"))
	if end != socket and _filled.has(end):
		group.append(end)
	var loose: RigidBody3D = _make_loose(group, into, push) if into != null else null
	for s in group:
		_clear(s)
	if loose != null:
		part_dropped.emit(socket, loose)
	return loose


func look_at_node(target: Node3D) -> void:
	_look = target
	if face != null:
		face.look_target = target


## A nervous habit that shows for a moment.
func tell() -> void:
	_tell = 1.3
	if face != null:
		face._blink = 0.0


func say(line: String) -> void:
	if face != null:
		face.say(line)


func _process(delta: float) -> void:
	animate(delta)


func animate(delta: float) -> void:
	_time += delta
	_tell = maxf(0.0, _tell - delta)
	var legs := int(has_part(&"leg_l")) + int(has_part(&"leg_r"))
	var moving := clampf(speed / 1.3, 0.0, 1.6)
	var pace: float = gait["pace"]
	_phase = fmod(_phase + delta * TAU * (0.95 if legs == 2 else 1.35) * pace * sqrt(moving), TAU)
	var talking := face != null and face.is_talking()
	_gesture = lerpf(_gesture, 1.0 if talking else 0.0, 1.0 - exp(-5.0 * delta))
	var ease_in := 1.0 - exp(-10.0 * delta)
	_pose_spine(moving, legs)
	_pose_arms(moving, legs, ease_in)
	_pose_leg("l", _phase, moving, legs, hurt_l, ease_in)
	_pose_leg("r", _phase + PI, moving, legs, hurt_r, ease_in)
	_find_ground(ease_in, legs, moving)


func _pose_spine(moving: float, legs: int) -> void:
	var breath := sin(_time * 1.7) * 0.012
	var shiver: float = gait["shiver"] * sin(_time * 47.0) * 0.010 * (0.55 + 0.45 * sin(_time * 1.3))
	var sway: float = gait["sway"]
	var side := sin(_phase) * sway * moving
	# lean away from the bad leg while standing on it
	side += (hurt_l * maxf(0.0, sin(_phase + PI)) - hurt_r * maxf(0.0, sin(_phase))) * 0.20 * moving
	var stoop: float = gait["stoop"]
	var forward := stoop + 0.05 * moving + breath
	if legs == 0 and not sitting:
		forward = 1.05 + 0.10 * sin(_phase) * moving
	torso.rotation = Vector3(forward, sin(_phase) * -0.10 * moving + shiver, side + shiver)
	hips.rotation = Vector3(0.0, sin(_phase) * 0.09 * moving, -side * 0.5)
	var nod := _gesture * (sin(_time * 5.1) * 0.05 + sin(_time * 2.3) * 0.05)
	neck.rotation = Vector3(-forward * 0.85 + nod + shiver, -torso.rotation.y * 0.8 + _gesture * sin(_time * 1.9) * 0.08 + sin(_time * 0.43) * 0.05 * (1.0 - moving * 0.5), -side * 0.7 + sin(_time * 0.31) * 0.03)


func _pose_arms(moving: float, legs: int, ease_in: float) -> void:
	var swing: float = 0.55 * (gait["swing"] as float) * moving
	for i in 2:
		var side := "l" if i == 0 else "r"
		var ph := _phase + (PI if i == 0 else 0.0)
		var shoulder: Node3D = _joints[StringName("shoulder_" + side)]
		var elbow: Node3D = _joints[StringName("elbow_" + side)]
		var wrist: Node3D = _joints[StringName("wrist_" + side)]
		var goal_s := Vector3(-0.07 - sin(ph) * swing, 0.0, 0.13 + 0.015 * sin(_time * 1.7 + i))
		var goal_e := Vector3(-0.24 - maxf(0.0, sin(ph)) * swing * 0.8, 0.0, 0.0)
		if gait["shiver"] > 0.0 and _gesture < 0.5 and legs > 0:          # hugging himself against the cold
			goal_s = Vector3(-0.50 + 0.04 * sin(ph) * moving, 0.0, -0.02)
			goal_e = Vector3(-1.75 + 0.05 * sin(_time * 40.0 + i), -0.75, 0.0)
		if legs == 0 and not sitting:                                        # pulling along the floor
			goal_s = Vector3(-1.9 - 0.45 * sin(ph) * minf(moving, 1.0), 0.0, 0.30)
			goal_e = Vector3(-0.7 + 0.4 * sin(ph) * minf(moving, 1.0), 0.0, 0.0)
		elif legs == 1 and moving > 0.05:                                    # arms out for balance
			goal_s = Vector3(-0.15, 0.0, 0.85 + 0.25 * sin(_phase))
			goal_e = Vector3(-0.45, 0.0, 0.0)
		elif _gesture > 0.05:
			var g := _gesture * (0.75 if i == 1 else 0.45)
			goal_s = goal_s.lerp(Vector3(-0.55 + 0.16 * sin(_time * 3.3 + i * 2.0), 0.25, 0.22 + 0.10 * sin(_time * 2.1 + i)), g)
			goal_e = goal_e.lerp(Vector3(-1.35 + 0.35 * sin(_time * 4.2 + i * 1.4), 0.0, 0.0), g)
		if sitting and _gesture < 0.3:
			goal_s = Vector3(-0.75, 0.0, 0.10)
			goal_e = Vector3(-0.95, -0.25, 0.0)
		if (hold_l if i == 0 else hold_r):
			goal_s = Vector3(-0.62 + 0.02 * sin(_time * 1.1), -0.10, 0.06)
			goal_e = Vector3(-1.42, -0.62, 0.0)
		if _tell > 0.0 and i == 1:                                          # a quick nervous tap
			goal_e.x -= 0.16 * maxf(0.0, sin(_tell * 26.0))
		shoulder.rotation = shoulder.rotation.lerp(goal_s, ease_in)
		elbow.rotation = elbow.rotation.lerp(goal_e, ease_in)
		wrist.rotation = wrist.rotation.lerp(Vector3(-0.05 + _gesture * 0.25 * sin(_time * 5.0 + i), 0.0, _gesture * 0.2 * sin(_time * 3.7 + i)), ease_in)


func _pose_leg(side: String, ph: float, moving: float, legs: int, hurt: float, ease_in: float) -> void:
	var hip: Node3D = _joints[StringName("hip_" + side)]
	var knee: Node3D = _joints[StringName("knee_" + side)]
	var ankle: Node3D = _joints[StringName("ankle_" + side)]
	var stride := 0.46 * minf(moving, 1.4) * (1.0 - 0.55 * hurt)
	var h := -sin(ph) * stride
	var lift := maxf(0.0, cos(ph)) * minf(moving, 1.2)
	var k := 0.05 + lift * 0.95 * (1.0 - 0.85 * hurt)
	var spread := 0.02 + 0.16 * hurt * lift                                  # a stiff leg swings out to the side
	if legs == 1:                                                             # hopping
		var hop := maxf(0.0, sin(_phase))
		h = -0.25 * cos(_phase) * minf(moving, 1.0)
		k = 0.15 + 0.55 * (1.0 - hop) * minf(moving, 1.0)
		h -= k * 0.45
		lift = 0.0
	var noodle: float = gait["noodle"]
	if noodle > 0.0:
		k = lerpf(k, sin(ph * 1.0 + 0.6) * 0.9 * minf(moving, 1.0) + 0.25 * sin(_time * 1.9), noodle)
	if sitting:
		h = -1.50
		k = 1.45
	hip.rotation = hip.rotation.lerp(Vector3(h, 0.0, spread), ease_in)
	knee.rotation = knee.rotation.lerp(Vector3(k, 0.0, 0.0), ease_in)
	var flat := -(hip.rotation.x + knee.rotation.x) * (1.0 - 0.55 * lift) + 0.18 * lift
	ankle.rotation = Vector3(flat, 0.20, -hip.rotation.z)


## How far the lowest point of one leg is below the hips.
func _reach(side: String) -> float:
	if not _filled.has(StringName("leg_" + side)):
		return 0.17
	var hip: Node3D = _joints[StringName("hip_" + side)]
	var knee: Node3D = _joints[StringName("knee_" + side)]
	var a := hip.rotation.x
	var b := a + knee.rotation.x
	return 0.095 + (cos(a) * THIGH + cos(b) * SHIN) * cos(hip.rotation.z) + (SOLE if _filled.has(StringName("foot_" + side)) else 0.02)


func _find_ground(ease_in: float, legs: int, moving: float) -> void:
	if sitting:
		hips.position.y = seat
		_drop = seat
		return
	var l := _reach("l")
	var r := _reach("r")
	var height := maxf(l, r)
	if legs == 0:
		height = 0.15
	elif legs == 1:
		height += maxf(0.0, sin(_phase)) * 0.13 * minf(moving, 1.0)
	else:
		# different leg lengths tip the whole body
		_lean = lerpf(_lean, clampf((l - r) * 0.8, -0.12, 0.12) if absf(l - r) > 0.03 and moving < 0.05 else 0.0, ease_in)
		height += 0.012 * (gait["bounce"] as float) * absf(sin(_phase)) * moving
	_drop = lerpf(_drop if _drop > 0.0 else height, height, minf(1.0, ease_in * 3.0))
	hips.position.y = _drop
	hips.rotation.z += _lean


func _joint(parent: Node3D, joint_name: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = joint_name
	n.position = at
	parent.add_child(n)
	_joints[StringName(joint_name)] = n
	return n


func _piece(kind: String, piece: String) -> Node3D:
	var node := (load(PIECES % [kind, piece]) as PackedScene).instantiate() as Node3D
	if _tint != Color.WHITE and piece != "hand" and piece != "foot":        # dyed clothes, one material per colour
		for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			var key := "%s_%s_%s" % [kind, piece, _tint.to_html()]
			if not _tinted.has(key):
				var dyed := m.mesh.surface_get_material(0).duplicate() as BaseMaterial3D
				dyed.albedo_color = _tint
				_tinted[key] = dyed
			m.material_override = _tinted[key]
	return node


func _put(kind: String, piece: String, at: Node3D) -> Node3D:
	var n := _piece(kind, piece)
	at.add_child(n)
	return n


## Puts any model at all where a part should be. It looks as wrong as it is.
func attach_prop(socket: StringName, prop: Node3D) -> void:
	_clear(socket)
	var side := String(socket).right(1)
	var where := {"arm": "shoulder_", "leg": "hip_", "han": "wrist_", "foo": "ankle_"}
	var at: Node3D = neck if socket == &"head" else _joints[StringName(where[String(socket).left(3)] + side)]
	at.add_child(prop)
	_filled[socket] = [prop] as Array[Node3D]


func _clear(socket: StringName) -> void:
	for n: Node3D in _filled.get(socket, [] as Array[Node3D]):
		n.get_parent().remove_child(n)
		n.queue_free()
	_filled.erase(socket)
	if socket == &"head":
		face = null


func _make_loose(sockets: Array[StringName], into: Node, push: Vector3) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = "Loose_" + String(sockets[0])
	body.mass = 3.0
	into.add_child(body)
	body.global_position = (_filled[sockets[0]][0] as Node3D).global_position
	for s in sockets:
		for n: Node3D in _filled[s]:
			var copy := n.duplicate() as Node3D
			body.add_child(copy)
			copy.global_transform = n.global_transform
			for m: MeshInstance3D in copy.find_children("*", "MeshInstance3D", true, false):
				if m.name.begins_with("eye"):
					continue
				var box := m.get_aabb()
				var shape := CollisionShape3D.new()
				var form := BoxShape3D.new()
				form.size = (box.size * 0.8 * m.global_basis.get_scale().abs()).max(Vector3.ONE * 0.02)
				shape.shape = form
				body.add_child(shape)
				shape.global_transform = Transform3D(m.global_basis.orthonormalized(), m.global_transform * box.get_center())
	body.linear_velocity = push
	body.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	return body
