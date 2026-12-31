class_name CardMesh
extends RefCounted
## Cards as objects in the world. Each face is painted once and reused.

static var _faces: Dictionary = {}


static func make(card: int, size := 1.0) -> Node3D:
	var holder := Node3D.new()
	for side in 2:
		var m := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.077, 0.11) * size
		m.mesh = quad
		m.rotation.y = PI * side
		m.position.z = 0.0006 * (1 - 2 * side)
		m.material_override = _material(card if side == 0 else -1)
		holder.add_child(m)
	return holder


static func _material(card: int) -> StandardMaterial3D:
	if _faces.has(card):
		return _faces[card]
	var port := SubViewport.new()
	port.size = Vector2i(280, 400)
	port.transparent_bg = true
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painted := CardView.new(card, 400)
	port.add_child(painted)
	World.add_child(port)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = port.get_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.roughness = 0.55
	_faces[card] = mat
	return mat
