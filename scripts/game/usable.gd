class_name Usable
extends Area3D
## Something you can look at and press E on.

signal used

var prompt := ""


static func make(into: Node3D, at: Vector3, size: Vector3, text: String, what: Callable) -> Usable:
	var u := Usable.new()
	u.prompt = text
	u.collision_layer = 2
	u.collision_mask = 0
	u.monitoring = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	u.add_child(shape)
	into.add_child(u)
	u.position = at
	u.used.connect(what)
	return u
