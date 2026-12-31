class_name PartLedger
extends RefCounted
## The host's record of every part in the world. A part is always in exactly one place, so nothing can be
## copied or lost. All changes go through move() or swap(), which either happen completely or not at all.
## Places are "body:<person>/<socket>", "bag:<person>", "table:<game>" or "city".

signal moved(part_id: int, from: String, to: String)

var _parts: Dictionary = {}
var _at: Dictionary = {}
var _next := 1


func create(kind: String, owner: String, place: String) -> int:
	assert(not PartCatalog.get_kind(kind).is_empty(), "unknown part: " + kind)
	if is_socket(place) and _at.has(place):
		return 0
	var id := _next
	_next += 1
	_parts[id] = {"kind": kind, "owner": owner, "place": place, "hold": 1.0, "fix": "born", "memories": []}
	if is_socket(place):
		_at[place] = id
	return id


static func is_socket(place: String) -> bool:
	return place.begins_with("body:")


func exists(id: int) -> bool:
	return _parts.has(id)


func part(id: int) -> Dictionary:
	return _parts.get(id, {})


func kind_of(id: int) -> String:
	return part(id).get("kind", "")


func place_of(id: int) -> String:
	return part(id).get("place", "")


func in_socket(place: String) -> int:
	return _at.get(place, 0)


func parts_at(prefix: String) -> Array[int]:
	var out: Array[int] = []
	for id: int in _parts:
		if (_parts[id]["place"] as String).begins_with(prefix):
			out.append(id)
	return out


## Moves a part. Fails without changing anything if the socket is taken or the part is not where expected.
func move(id: int, to: String, expected_from := "") -> bool:
	if not _parts.has(id):
		return false
	var from: String = _parts[id]["place"]
	if expected_from != "" and from != expected_from:
		return false
	if from == to:
		return true
	if is_socket(to) and _at.has(to):
		return false
	if is_socket(from):
		_at.erase(from)
	if is_socket(to):
		_at[to] = id
	_parts[id]["place"] = to
	moved.emit(id, from, to)
	return true


## Exchanges the places of two parts.
func swap(a: int, b: int) -> bool:
	if a == b or not _parts.has(a) or not _parts.has(b):
		return false
	var pa: String = _parts[a]["place"]
	var pb: String = _parts[b]["place"]
	for place in [pa, pb]:
		if is_socket(place):
			_at.erase(place)
	_parts[a]["place"] = pb
	_parts[b]["place"] = pa
	if is_socket(pb):
		_at[pb] = a
	if is_socket(pa):
		_at[pa] = b
	moved.emit(a, pa, pb)
	moved.emit(b, pb, pa)
	return true


func remember(id: int, what: String) -> void:
	if _parts.has(id):
		var list: Array = _parts[id]["memories"]
		list.append(what)
		if list.size() > 12:
			list.pop_front()


## Empty when everything adds up. Used by the tests and after every load.
func problems() -> Array[String]:
	var out: Array[String] = []
	var seen: Dictionary = {}
	for id: int in _parts:
		var place: String = _parts[id]["place"]
		if is_socket(place):
			if seen.has(place):
				out.append("two parts in " + place)
			seen[place] = id
			if _at.get(place, 0) != id:
				out.append("wrong index for " + place)
	if seen.size() != _at.size():
		out.append("index has %d sockets, parts say %d" % [_at.size(), seen.size()])
	return out


func to_data() -> Dictionary:
	var list: Dictionary = {}
	for id: int in _parts:
		list[str(id)] = (_parts[id] as Dictionary).duplicate(true)
	return {"next": _next, "parts": list}


## Applies the host's newer copy of some parts.
func merge(changed: Dictionary) -> void:
	for id: int in changed:
		if _parts.has(id) and is_socket(_parts[id]["place"]) and _at.get(_parts[id]["place"], 0) == id:
			_at.erase(_parts[id]["place"])
	for id: int in changed:
		_parts[id] = changed[id]
		if is_socket(changed[id]["place"]):
			_at[changed[id]["place"]] = id
		_next = maxi(_next, id + 1)


func from_data(data: Dictionary) -> void:
	_parts.clear()
	_at.clear()
	_next = int(data["next"])
	var list: Dictionary = data["parts"]
	for key: String in list:
		var id := int(key)
		_parts[id] = (list[key] as Dictionary).duplicate(true)
		var place: String = _parts[id]["place"]
		if is_socket(place):
			_at[place] = id
