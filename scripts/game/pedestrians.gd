class_name Pedestrians
extends Node3D
## Passers-by. Where they are depends only on the shared clock, so everybody online sees the same people in the same places.

## Every passer-by: head, outfit, name.
const CAST: Array[Array] = [["granny", "sunny", "A grandmother"], ["boss", "widow", "A woman in charge"], ["scarface", "biker", "A man with a scar"], ["bruiser", "gym", "A large man"], ["punk", "biker", "A punk"], ["gary", "lenny", "Gary"],
	["clerk", "salesman", "A man with a briefcase face"], ["heiress", "glamour", "A lady of means"], ["hippie", "knit", "A man at peace"], ["dreamer", "sunny", "A daydreamer"], ["sailor", "sailor", "A sailor"], ["driver", "holiday", "A driver"], ["oops", "doctor", "A junior doctor"]]
const SQUARE: Array[Array] = [["elder", "ferris", "A pilgrim"], ["ruth", "widow", "A shopper"], ["pirate", "sailor", "A docker"], ["magician", "whole", "A gentleman"], ["clive", "tony", "An off-duty waiter"], ["teen", "biker", "Somebody's nephew"], ["scarface", "collector", "A quiet man in a suit"], ["baker", "workman", "A porter"], ["denise", "rosa", "A woman with eels"], ["singer", "glamour", "A woman humming"]]
## The Leaning Family: everyone is missing the same leg, so they walk as one.
const FAMILY: Array[Array] = [["henderson", "rosa", "Mother Leaning"], ["phil", "ferris", "Father Leaning"], ["linda", "knit", "Cousin Leaning"]]
const VOICES: Dictionary = {"street_old": ["granny", "ruth", "henderson"], "street_lady": ["heiress", "singer", "boss"], "street_lass": ["punk", "denise", "linda", "driver"]}
const DYES: Array[Color] = [Color(0.75, 0.85, 1.0), Color(0.60, 0.75, 0.55), Color(0.95, 0.75, 0.55), Color(0.55, 0.55, 0.62), Color(0.80, 0.55, 0.62), Color(0.92, 0.88, 0.70)]
const LENGTH := 64.0

signal spoke(who: String, line: String)

var talk: Dictionary = {}
var _all: Array[Dictionary] = []


func _ready() -> void:
	talk = JSON.parse_string(FileAccess.get_file_as_string("res://data/street_talk.json"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in CAST.size():
		var gary: bool = CAST[i][0] == "gary"
		var look := {"outfit": CAST[i][1], "head": CAST[i][0], "tint": DYES[i % DYES.size()] if i % 3 == 0 else Color.WHITE, "nerves": 0.1,
			"gait": {"sway": rng.randf_range(0.0, 0.10), "bounce": rng.randf_range(0.5, 1.6), "stoop": rng.randf_range(-0.05, 0.22), "swing": rng.randf_range(0.5, 1.2), "pace": rng.randf_range(0.9, 1.1)},
			"size": rng.randf_range(0.90, 1.10), "build": {"width": rng.randf_range(0.86, 1.18), "depth": rng.randf_range(0.84, 1.45), "limbs": rng.randf_range(0.84, 1.18)},
			"pose": ["", "", "crossed", "hips", "one_hip", "behind", "clasped"].pick_random(), "ease": ["", "l", "r"].pick_random()}
		if i > 0:                                                            # one a frame, so nobody's screen freezes
			await get_tree().process_frame
			if not is_inside_tree():
				return
		var rig := CharacterRig.create(look)
		add_child(rig)
		if not gary:                                                       # nearly everyone has sold something
			if rng.randf() < 0.45:
				rig.detach([&"hand_l", &"hand_r", &"arm_l", &"arm_r"][rng.randi() % 4])
			if rng.randf() < 0.22:
				rig.detach(&"leg_l" if rng.randf() < 0.5 else &"leg_r")
			elif rng.randf() < 0.35:
				rig.hurt_l = rng.randf_range(0.4, 1.0)
		var hop := not rig.has_part(&"leg_l") or not rig.has_part(&"leg_r")
		var id := i
		var person := {"rig": rig, "speed": rng.randf_range(0.55, 0.8) if hop else rng.randf_range(0.8, 1.35), "offset": rng.randf() * LENGTH * 2.0,
			"lane": (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(3.9, 4.35), "name": CAST[i][2], "head": CAST[i][0], "hold": 0.0, "outfit": look["outfit"]}
		_all.append(person)
		Usable.make(rig, Vector3(0, 1.1, 0), Vector3(0.6, 1.9, 0.6), "Talk to " + _called(CAST[i][2]), func() -> void: chat(id))

	for i in FAMILY.size():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var rig := CharacterRig.create({"outfit": FAMILY[i][1], "head": FAMILY[i][0], "without": ["leg_l"], "size": [1.0, 1.05, 0.95][i], "tint": Color(0.8, 0.95, 0.8)})
		add_child(rig)
		var id := _all.size()
		_all.append({"rig": rig, "speed": 0.62, "offset": 40.0 + i * 0.72, "lane": 4.1, "name": FAMILY[i][2], "head": FAMILY[i][0], "hold": 0.0, "outfit": FAMILY[i][1], "family": true})
		Usable.make(rig, Vector3(0, 1.1, 0), Vector3(0.6, 1.9, 0.6), "Talk to " + FAMILY[i][2], func() -> void: chat(id))
	for i in SQUARE.size():                                                 # the square has its own regulars, walking round the Kneecap
		var look := {"outfit": SQUARE[i][1], "head": SQUARE[i][0], "tint": DYES[(i + 3) % DYES.size()] if i % 3 == 0 else Color.WHITE, "nerves": 0.1,
			"gait": {"sway": rng.randf_range(0.0, 0.12), "bounce": rng.randf_range(0.5, 1.6), "stoop": rng.randf_range(-0.05, 0.25), "swing": rng.randf_range(0.5, 1.2), "pace": rng.randf_range(0.9, 1.1)},
			"size": rng.randf_range(0.90, 1.10), "build": {"width": rng.randf_range(0.86, 1.18), "depth": rng.randf_range(0.84, 1.45), "limbs": rng.randf_range(0.84, 1.18)},
			"pose": ["", "", "crossed", "hips", "one_hip", "behind", "clasped"].pick_random(), "ease": ["", "l", "r"].pick_random()}
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var rig := CharacterRig.create(look)
		add_child(rig)
		if i % 3 == 0:
			rig.detach([&"arm_l", &"hand_r", &"arm_r", &"hand_l"][i / 3])
		var id := _all.size()
		_all.append({"rig": rig, "speed": rng.randf_range(0.8, 1.3), "offset": rng.randf() * 100.0, "ring": rng.randf_range(10.5, 17.0) * (1.0 if i % 2 else -1.0), "name": SQUARE[i][2], "head": SQUARE[i][0], "hold": 0.0, "outfit": look["outfit"]})
		Usable.make(rig, Vector3(0, 1.1, 0), Vector3(0.6, 1.9, 0.6), "Talk to " + _called(SQUARE[i][2]), func() -> void: chat(id))


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for p in _all:
		if cam != null:                                                      # nobody walks where nobody looks
			var far: bool = (p["rig"] as Node3D).global_position.distance_to(cam.global_position) > 60.0
			(p["rig"] as Node3D).visible = not far
			(p["rig"] as Node).process_mode = Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT
		var rig: CharacterRig = p["rig"]
		p["hold"] = maxf(0.0, (p["hold"] as float) - delta)
		if p["hold"] > 0.0:
			p["offset"] = fposmod((p["offset"] as float) - delta * (p["speed"] as float), LENGTH * 2.0)   # they stopped, so they fall behind
			rig.speed = 0.0
			continue
		if p.has("ring"):
			var r: float = p["ring"]
			var a := (World.clock * (p["speed"] as float) + (p["offset"] as float)) / r
			rig.position = District.MIDDLE + Vector3(cos(a) * absf(r) * 1.25, 0.02, sin(a) * absf(r) * 0.78)
			rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-sin(a) * signf(r) * 1.25, cos(a) * signf(r) * 0.78), 1.0 - exp(-5.0 * delta))
			rig.speed = p["speed"]
			continue
		var along := fposmod(World.clock * (p["speed"] as float) + (p["offset"] as float), LENGTH * 2.0)
		var there := along < LENGTH
		rig.position = Vector3((along if there else LENGTH * 2.0 - along) - LENGTH * 0.5, 0.15, p["lane"] + (0.35 if there else -0.35))
		rig.rotation.y = lerp_angle(rig.rotation.y, PI / 2 if there else -PI / 2, 1.0 - exp(-5.0 * delta))
		rig.speed = p["speed"]


## Passers-by share five voices, by face. Gary has his own.
static func voice_of(p: Dictionary) -> String:
	if p["name"] == "Gary":
		return "gary"
	var head: String = p["head"]
	for v: String in VOICES:
		if (VOICES[v] as Array).has(head):
			return v
	return "street_deep" if head.length() % 2 == 0 else "street_light"


static func _called(who: String) -> String:
	return who if who == "Gary" else who.left(1).to_lower() + who.substr(1)


func chat(i: int) -> void:
	var p := _all[i]
	if p.has("family"):                                                    # when one stops, they all stop
		for other in _all:
			if other.has("family"):
				other["hold"] = 4.5
	var rig: CharacterRig = p["rig"]
	p["hold"] = 4.5
	rig.look_at_node(get_viewport().get_camera_3d())
	var line := line_for(World.body(Link.me), p["name"])
	rig.say(line, Sounds.voice(voice_of(p), line, rig))
	spoke.emit(p["name"], line)


## What people say depends on the state of you.
func line_for(body: Body, who: String) -> String:
	if who == "Gary":
		return (talk["gary"] as Array).pick_random()
	if who.ends_with("Leaning"):
		return (talk["leaning"] as Array).pick_random()
	var pool: Array = []
	if body.part_in(&"nose") == 0: pool.append_array(talk["no_nose"])
	if body.part_in(&"eye_l") == 0 or body.part_in(&"eye_r") == 0: pool.append_array(talk["no_eye"])
	if body.part_in(&"arm_l") == 0 or body.part_in(&"arm_r") == 0: pool.append_array(talk["no_arm"])
	if body.movement() != "walk": pool.append_array(talk["no_leg"])
	if body.part_in(&"skin") == 0: pool.append_array(talk["no_skin"])
	if body.original_share() < 0.85 and body.missing().size() < 3: pool.append_array(talk["not_you"])
	if body.original_share() > 0.95: pool.append_array(talk["whole"])
	return (pool if not pool.is_empty() and randf() < 0.6 else talk["any"] as Array).pick_random()


## Somebody drove into them. Something comes off; it is back on by the time you look again.
func bump(i: int, shot := false) -> void:
	if i < 0 or i >= _all.size() or _all[i]["hold"] > 0.0:
		return
	var p := _all[i]
	var rig: CharacterRig = p["rig"]
	p["hold"] = 5.0
	var has := [&"arm_l", &"arm_r", &"leg_l", &"hand_r", &"foot_l"].filter(func(s: StringName) -> bool: return rig.has_part(s))
	var line: String = (talk["shot" if shot else "bumped"] as Array).pick_random()
	if p["name"] == "Gary":
		line = talk["gary_bumped"][0]
	elif not has.is_empty():
		var socket: StringName = has.pick_random()
		var off := rig.detach(socket, get_parent(), Vector3(randf_range(-2, 2), 3.5, randf_range(-2, 2)))
		get_tree().create_timer(22.0).timeout.connect(func() -> void:
			if is_instance_valid(off):
				off.queue_free()
			if is_instance_valid(rig):
				rig.attach(socket, p["outfit"]))
	rig.say(line, Sounds.voice(voice_of(p), line, rig))
	spoke.emit(p["name"], line)


func called(i: int) -> String:
	return _all[i]["name"]


func stare(i: int, at: Node3D) -> void:
	(_all[i]["rig"] as CharacterRig).look_at_node(at)


## A very low note.
func stop_all(at: Vector3, within: float, seconds: float) -> void:
	for p in _all:
		if (p["rig"] as Node3D).global_position.distance_to(at) < within:
			p["hold"] = maxf(p["hold"], seconds)


func place(i: int) -> Vector3:
	return (_all[i]["rig"] as Node3D).position


func count() -> int:
	return _all.size()
