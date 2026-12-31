class_name Ways
extends RefCounted
## Where one can walk or drive in this part of town: a loop of road round one block, and two rooms with a door each.

const WEST := -39.9
const EAST := 41.9
const FRONT := 0.0
const BACK := -53.0
const CORNERS: Array[Vector2] = [Vector2(WEST, FRONT), Vector2(EAST, FRONT), Vector2(EAST, BACK), Vector2(WEST, BACK)]
## The solid middle of the block, a little larger than the buildings.
const BLOCK := Rect2(-34.6, -47.7, 71.2, 42.3)
const DOORS: Dictionary = {"casino": Vector3(0, 0.15, 6.0), "flat": Vector3(13.1, 0.15, 6.0), "diner": Vector3(-9.4, 0.15, 6.0), "court": Vector3(28.0, 0.15, 6.0), "chapel": Vector3(66.0, 0.15, 6.2)}
## Gullet Way, the arch between the block and Marrow Square: its two mouths.
const GATE_WEST := Vector3(44.5, 0, -27.0)
const GATE_EAST := Vector3(58.5, 0, -27.0)
const MONUMENT := Vector3(80, 0, -27)


static func length() -> float:
	return 2.0 * ((EAST - WEST) + (FRONT - BACK))


static func room(p: Vector3) -> String:
	if p.z > 6.0 and absf(p.x) < 5.9:
		return "casino"
	if p.z > 6.0 and absf(p.x - 15.5) < 4.5:
		return "flat"
	if p.z > 6.0 and absf(p.x + 11.5) < 5.3:
		return "diner"
	if p.z > 6.0 and absf(p.x - 28.0) < 7.1:
		return "court"
	if p.z > 6.2 and absf(p.x - 66.0) < 5.9:
		return "chapel"
	return ""


static func in_square(p: Vector3) -> bool:
	return p.x > 47.6


## Distance along the loop to a point on it, starting at the west end of the front street.
static func at(s: float) -> Vector3:
	s = fposmod(s, length())
	for i in 4:
		var a := CORNERS[i]
		var b := CORNERS[(i + 1) % 4]
		var side := a.distance_to(b)
		if s <= side:
			var p := a.lerp(b, s / side)
			return Vector3(p.x, 0, p.y)
		s -= side
	return Vector3(WEST, 0, FRONT)


static func along(p: Vector3) -> float:
	var best := INF
	var out := 0.0
	var before := 0.0
	var q := Vector2(p.x, p.z)
	for i in 4:
		var a := CORNERS[i]
		var b := CORNERS[(i + 1) % 4]
		var near := Geometry2D.get_closest_point_to_segment(q, a, b)
		if near.distance_to(q) < best:
			best = near.distance_to(q)
			out = before + a.distance_to(near)
		before += a.distance_to(b)
	return out


static func _blocked(a: Vector3, b: Vector3) -> bool:
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	if BLOCK.has_point(p) or BLOCK.has_point(q):
		return false
	var c: Array[Vector2] = [BLOCK.position, BLOCK.position + Vector2(BLOCK.size.x, 0), BLOCK.end, BLOCK.position + Vector2(0, BLOCK.size.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(p, q, c[i], c[(i + 1) % 4]) != null:
			return true
	return false


## Where to head next to get from one place to another without walking through a wall.
static func next(from: Vector3, to: Vector3) -> Vector3:
	var here := room(from)
	var there := room(to)
	if here != there:
		if here != "":
			var door: Vector3 = DOORS[here]
			return door + Vector3(0, 0, -1.2) if absf(from.x - door.x) < 0.45 else door + Vector3(0, 0, 1.2)
		var door: Vector3 = DOORS[there]
		if Vector2(from.x - door.x, from.z - door.z).length() < 2.2 and absf(from.x - door.x) < 0.45:
			return door + Vector3(0, 0, 1.4)
		return next(from, door + Vector3(0, 0, -1.3))
	if in_square(from) != in_square(to):
		var near := GATE_EAST if in_square(from) else GATE_WEST
		var far := GATE_WEST if in_square(from) else GATE_EAST
		if absf(from.z - near.z) < 2.5 and absf(from.x - near.x) < 14.5:
			return far
		return next(from, near)
	if here == "" and in_square(from):                                       # round the monument, not through it
		var a := Vector2(from.x, from.z)
		var m := Vector2(MONUMENT.x, MONUMENT.z)
		var hit := Geometry2D.get_closest_point_to_segment(m, a, Vector2(to.x, to.z))
		if hit.distance_to(m) < 4.2 and a.distance_to(m) > 0.1:
			var side := (hit - m).normalized() if hit.distance_to(m) > 0.05 else (a - m).orthogonal().normalized()
			var p := m + side * 6.0
			if p.distance_to(a) > 1.0:
				return Vector3(p.x, 0, p.y)
		return to
	if here == "" and _blocked(from, to):
		var a := along(from)
		var way := fposmod(along(to) - a, length())
		return at(a + (6.0 if way < length() * 0.5 else -6.0))
	return to
