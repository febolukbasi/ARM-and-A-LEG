class_name Actors
extends Node3D
## Everybody the host moves about: police, collectors, a hand, a pair of buttocks. They arrive as streams named "@who#number".

signal use(who: String)

var _all: Dictionary = {}
var _time := 0.0


func _ready() -> void:
	Link.streamed.connect(_on_stream)


func has(who: String) -> bool:
	return _all.has(who)


func place(who: String) -> Vector3:
	return (_all[who]["node"] as Node3D).position if _all.has(who) else Vector3.INF


func names() -> Array:
	return _all.keys()


func gone(who: String) -> void:
	if _all.has(who):
		(_all[who]["node"] as Node).queue_free()
		_all.erase(who)


func rig(who: String) -> CharacterRig:
	for w: String in _all:
		if _all[w]["kind"] == who and _all[w]["node"] is CharacterRig:
			return _all[w]["node"]
	return null


func say(who: String, line: String) -> void:
	if _all.has(who) and _all[who]["node"] is CharacterRig:
		(_all[who]["node"] as CharacterRig).say(line, Sounds.voice(_all[who]["kind"], line, _all[who]["node"]))


func _on_stream(who: String, data: Array) -> void:
	if not who.begins_with("@") or data.size() < 4:
		return
	if not _all.has(who):
		_all[who] = _make(who)
		(_all[who]["node"] as Node3D).position = data[0]
	var a: Dictionary = _all[who]
	a["to"] = data[0]
	a["turn"] = data[1]
	a["speed"] = data[2]
	a["up"] = int(data[3]) == 1


func _make(who: String) -> Dictionary:
	var kind := who.trim_prefix("@").get_slice("#", 0)
	var node: Node3D
	var prompt := ""
	var size := Vector3(0.9, 0.9, 0.9)
	if kind in ["tomas", "seat"]:
		node = Node3D.new()
		var model := (load(PartModel.LIGHT % ("hand_dark" if kind == "tomas" and ResourceLoader.exists(PartModel.LIGHT % "hand_dark") else ("hand" if kind == "tomas" else "buttocks"))) as PackedScene).instantiate() as Node3D
		node.add_child(model)
		var box := PartModel.bounds(model)
		if kind == "tomas":                                              # palm down, walking on its fingers
			model.rotation = Vector3(PI / 2, 0, PI)
			model.scale *= 1.25
			model.position = Vector3(0, 0.10, 0)
		else:
			model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		prompt = "Catch the hand" if kind == "tomas" else "Catch your buttocks"
		size = Vector3(1.0, 0.8, 1.0) if kind == "tomas" else Vector3(1.5, 1.3, 1.5)
	else:
		node = CharacterRig.create(World.look(kind))
		if kind == "constable":                                           # a whistle and a hat make a policeman
			_helmet(node as CharacterRig)
	add_child(node)
	var u: Usable = null
	if prompt != "":
		u = Usable.make(node, Vector3(0, 0.35, 0), size, prompt, func() -> void: use.emit(who))
	return {"node": node, "kind": kind, "to": Vector3.ZERO, "turn": 0.0, "speed": 0.0, "up": true, "fall": 0.0, "usable": u}


func _helmet(rig: CharacterRig) -> void:
	var blue := BackRoom.mat(Color(0.035, 0.045, 0.10), 0.7, 0.4, 6.0)
	var hat := Node3D.new()
	rig.neck.add_child(hat)
	hat.position = Vector3(0, 0.235, 0.03)
	BackRoom.tube(hat, 0.055, 0.118, 0.15, Vector3(0, 0.055, 0), blue, 24)
	BackRoom.tube(hat, 0.118, 0.150, 0.022, Vector3(0, -0.028, 0), blue, 24)
	BackRoom.tube(hat, 0.0, 0.020, 0.035, Vector3(0, 0.145, 0), BackRoom.mat(Color(0.8, 0.75, 0.6), 0.3), 10)
	BackRoom.box(hat, Vector3(0.042, 0.050, 0.012), Vector3(0, 0.035, 0.105), BackRoom.mat(Color(0.8, 0.75, 0.6), 0.25))


func _process(delta: float) -> void:
	_time += delta
	for who: String in _all:
		var a: Dictionary = _all[who]
		var node: Node3D = a["node"]
		node.position = node.position.lerp(a["to"], 1.0 - exp(-10.0 * delta))
		node.rotation.y = lerp_angle(node.rotation.y, a["turn"], 1.0 - exp(-10.0 * delta))
		a["fall"] = lerpf(a["fall"], 0.0 if a["up"] else 1.0, 1.0 - exp(-7.0 * delta))
		node.rotation.x = -float(a["fall"]) * PI * 0.47
		if node is CharacterRig:
			(node as CharacterRig).speed = a["speed"]
		elif node.get_child_count() > 0:
			var m := node.get_child(0) as Node3D
			var busy := clampf(float(a["speed"]) / 3.0, 0.0, 1.0)
			if a["kind"] == "seat" and a["usable"] != null:
				(a["usable"] as Usable).prompt = "Catch your buttocks" if busy > 0.1 else "Talk to your buttocks"
			if a["kind"] == "seat":                                        # each side takes its turn
				m.rotation.z = sin(_time * 13.0) * 0.26 * busy
				node.position.y = float(a["to"].y) + absf(sin(_time * 13.0)) * 0.14 * busy + (0.34 if busy < 0.1 else 0.10)
			else:
				m.rotation.z = PI + sin(_time * 21.0) * 0.16 * busy
				m.position.y = 0.10 + absf(sin(_time * 21.0)) * 0.035 * busy
