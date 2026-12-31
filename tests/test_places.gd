extends SceneTree
## Is anybody standing inside a wall, a table or somebody else? Suggests a free spot when so.
## godot --headless --path . -s tests/test_places.gd

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	root.get_node("Link").solo()
	var w := root.get_node("World")
	w.reset()
	w.hands_played = 1
	var town: Node3D = (load("res://scenes/town.tscn") as PackedScene).instantiate()
	root.add_child(town)
	for i in 6:
		await physics_frame
	var space := town.get_world_3d().direct_space_state
	var pill := CapsuleShape3D.new()
	pill.radius = 0.24
	pill.height = 1.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = pill
	q.collision_mask = 1
	q.exclude = [town.get("walker").get_rid()]
	var spots := {}
	var bad := 0
	for who: String in w.people:
		var p: Dictionary = w.people[who]
		if p.get("voice", false) or p.has("sit"):
			continue
		for at: Array in (p["places"] if p.has("places") else ([p["place"]] if p.has("place") else [])):
			spots["%s %d" % [who, spots.size()]] = Vector3(at[0], at[1], at[2])
	var free := func(v: Vector3) -> bool:
		q.transform.origin = v + Vector3(0, 0.95, 0)
		return space.intersect_shape(q, 1).is_empty()
	for who: String in spots:
		var here: Vector3 = spots[who]
		var why := "" if free.call(here) else "inside something"
		for other: String in spots:
			if other < who and here.distance_to(spots[other]) < 0.75:
				why = "on top of " + other
		var ray := PhysicsRayQueryParameters3D.create(here + Vector3(0, 0.6, 0), here - Vector3(0, 0.8, 0), 1)
		var floor_ := space.intersect_ray(ray)
		if floor_.is_empty():
			why = "no floor"
		elif absf((floor_["position"] as Vector3).y - here.y) > 0.06:
			why += " floor at %.2f" % (floor_["position"] as Vector3).y
		if why != "":
			bad += 1
			var best := Vector3.INF
			for x in range(-8, 9):
				for z in range(-8, 9):
					var v := here + Vector3(x, 0, z) * 0.25
					if v.distance_to(here) < best.distance_to(here) and free.call(v) and spots.values().all(func(o: Vector3) -> bool: return o == here or o.distance_to(v) > 0.9):
						best = v
			print("FAIL %s at %s: %s. Free: %s" % [who, here, why, best])
	print("%d checks, %d failed" % [spots.size(), bad])
	quit(1 if bad else 0)
