class_name PartCatalog
extends RefCounted
## Every kind of part in the game, read once from data/parts.json.

const PATH := "res://data/parts.json"
static var _kinds: Dictionary = {}


static func kinds() -> Dictionary:
	if _kinds.is_empty():
		_kinds = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _kinds


static func get_kind(id: String) -> Dictionary:
	return kinds().get(id, {})


static func part_name(id: String) -> String:
	return get_kind(id).get("name", id)


static func value(id: String) -> int:
	return int(get_kind(id).get("value", 0))
