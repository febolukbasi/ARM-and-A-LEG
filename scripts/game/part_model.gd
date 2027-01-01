class_name PartModel
extends RefCounted
## Finds the right model for a part: what it looks like on a body and what it looks like on a table.

const LIGHT := "res://assets/parts_light/%s.glb"
const PLAIN: Dictionary = {"head": "skull", "arm": "arm", "hand": "hand", "leg": "leg_long_clean", "foot": "foot", "eye": "eye", "ear": "ear", "nose": "nose",
	"tongue": "tongue", "teeth": "teeth", "skin": "skin", "stomach": "stomach", "kidney": "kidney", "liver": "liver", "lungs": "lungs", "heart": "heart",
	"spine": "spine", "kneecaps": "kneecap", "brain": "brain", "buttocks": "buttocks"}


## Loose model centred on its own middle, scaled so it is easy to see.
static func loose(id: int, biggest := 0.0) -> Node3D:
	var part: Dictionary = World.ledger.part(id)
	var kind := PartCatalog.get_kind(part.get("kind", "plain_foot"))
	var holder := Node3D.new()
	var model := (load(LIGHT % kind.get("visual", PLAIN[kind["slot"]])) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	var box := bounds(model)
	var size := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var k := 1.0 if biggest <= 0.0 or size <= biggest else biggest / size
	model.scale *= k
	model.position = -box.get_center() * k
	return holder


static func bounds(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = m
		while n != node and n is Node3D:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		var box := t * m.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


## Makes the rig match what the ledger says this body has.
static func dress(rig: CharacterRig, body: Body, worn: Dictionary) -> void:
	for socket in CharacterRig.SOCKETS:
		var id := body.part_in(socket)
		if worn.get(socket, 0) == id and worn.has(socket):
			continue
		worn[socket] = id
		if id == 0:
			rig.detach(socket)
			continue
		var part: Dictionary = World.ledger.part(id)
		var kind := PartCatalog.get_kind(part["kind"])
		var slot: String = kind["slot"]
		var wants: String = Body.SOCKETS[socket]
		var look := World.look(part["owner"] if part["owner"] != "house" else "tony")
		var outfit: String = kind.get("outfit", (look.get("wear", {}) as Dictionary).get(String(socket), look["outfit"]))
		if slot == wants and not (kind.has("visual") and slot in ["hand", "foot"]):
			rig.attach(socket, look["head"] if slot == "head" else outfit)
		elif wants in ["hand", "foot"] and slot in ["hand", "foot"] and not kind.has("visual"):
			rig.attach(socket, outfit, slot)
		else:
			rig.attach_prop(socket, loose(id, 0.5 if wants in ["arm", "leg"] else 0.24))
	var borrowed := World.flag("face_" + body.person) if body.has_kind("understudy_face") else 0
	if int(worn.get("mask", 0)) != borrowed and body.part_in(&"head") != 0:      # the understudy is on tonight
		worn["mask"] = borrowed
		rig.attach(&"head", World.people.values()[borrowed - 1]["head"] if borrowed > 0 else World.look(body.person)["head"])
	_face(rig, body)
	var hat := World.flag("hat_" + body.person)
	if rig.face != null and (int(worn.get("hat", 0)) != hat or (hat > 0 and not is_instance_valid(worn.get("hat_node")))):
		worn["hat"] = hat
		if is_instance_valid(worn.get("hat_node")):
			(worn["hat_node"] as Node).queue_free()
		worn.erase("hat_node")
		if hat > 0:
			var on := Shops.hat(Shops.HATS[hat])
			var top := bounds(rig.face)
			rig.face.add_child(on)
			on.position = Vector3(top.get_center().x, top.end.y - 0.055, top.get_center().z * 0.5 + 0.005)
			on.rotation = Vector3(-0.08, 0.0, 0.07)
			worn["hat_node"] = on


## Eyes, nose and ears: gone means a hollow or a plaster.
static func _face(rig: CharacterRig, body: Body) -> void:
	if rig.face == null or rig.face.head == null:
		return
	var face := rig.face
	for old in face.get_children():
		if old.is_in_group("patch"):
			face.remove_child(old)
			old.queue_free()
	for eye in face.eyes:
		var socket := StringName(eye.name)
		var id := body.part_in(socket)
		eye.visible = id != 0
		var at := face.to_local(eye.global_position)
		if id == 0:
			_blob(face, at - Vector3(0, 0, 0.004), Vector3(0.026, 0.024, 0.016), Color(0.16, 0.01, 0.015), 0.15)
	var middle := Vector3.ZERO
	for eye in face.eyes:
		middle += face.to_local(eye.global_position) / face.eyes.size()
	var box := bounds(face.head)
	if body.part_in(&"nose") == 0:
		_blob(face, Vector3(middle.x, middle.y - 0.030, middle.z + 0.030), Vector3(0.058, 0.066, 0.060), Color(0.82, 0.78, 0.70), 0.9)
		_blob(face, Vector3(middle.x, middle.y - 0.036, middle.z + 0.050), Vector3(0.030, 0.022, 0.022), Color(0.30, 0.03, 0.03), 0.9)
	for i in 2:
		if body.part_in(&"ear_l" if i == 0 else &"ear_r") == 0:
			var x := (box.end.x if i == 0 else box.position.x) * 0.86
			_blob(face, Vector3(x, middle.y - 0.018, middle.z - 0.085), Vector3(0.036, 0.082, 0.062), Color(0.82, 0.78, 0.70), 0.9)


static func _blob(face: Node3D, at: Vector3, size: Vector3, color: Color, rough: float) -> void:
	var m := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 20
	ball.rings = 10
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	ball.material = mat
	m.mesh = ball
	m.scale = size
	m.position = at
	m.add_to_group("patch")
	face.add_child(m)
