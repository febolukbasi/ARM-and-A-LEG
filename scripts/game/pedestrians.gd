class_name Pedestrians
extends Node3D
## Passers-by. Where they are depends only on the shared clock, so everybody online sees the same people in the same places.

const HEADS: Array[String] = ["granny", "boss", "scarface", "nervous", "giggler", "driver", "bruiser", "gary", "punk", "elder", "pirate", "dreamer"]
const NAMES: Array[String] = ["A grandmother", "A woman in charge", "A man with a scar", "A nervous man", "A laughing man", "A driver", "A large man", "Gary", "A punk", "An old man", "A sailor", "A daydreamer"]
const DYES: Array[Color] = [Color(0.75, 0.85, 1.0), Color(0.60, 0.75, 0.55), Color(0.95, 0.75, 0.55), Color(0.55, 0.55, 0.62), Color(0.80, 0.55, 0.62), Color(0.92, 0.88, 0.70)]
const LENGTH := 52.0

signal spoke(who: String, line: String)

var talk: Dictionary = {}
var _all: Array[Dictionary] = []


func _ready() -> void:
	talk = JSON.parse_string(FileAccess.get_file_as_string("res://data/street_talk.json"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in HEADS.size():
		var gary := HEADS[i] == "gary"
		var look := {"outfit": "lenny" if gary or rng.randf() < 0.55 else "tony", "head": HEADS[i], "tint": DYES[i % DYES.size()], "nerves": 0.1,
			"gait": {"sway": rng.randf_range(0.0, 0.10), "bounce": rng.randf_range(0.5, 1.6), "stoop": rng.randf_range(-0.05, 0.22), "swing": rng.randf_range(0.5, 1.2), "pace": rng.randf_range(0.9, 1.1)}}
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
			"lane": (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(4.2, 5.2), "name": NAMES[i], "hold": 0.0}
		_all.append(person)
		Usable.make(rig, Vector3(0, 1.1, 0), Vector3(0.6, 1.9, 0.6), "Talk to " + NAMES[i].to_lower().replace("gary", "Gary"), func() -> void: chat(id))


func _process(delta: float) -> void:
	for p in _all:
		var rig: CharacterRig = p["rig"]
		p["hold"] = maxf(0.0, (p["hold"] as float) - delta)
		if p["hold"] > 0.0:
			p["offset"] = fposmod((p["offset"] as float) - delta * (p["speed"] as float), LENGTH * 2.0)   # they stopped, so they fall behind
			rig.speed = 0.0
			continue
		var along := fposmod(World.clock * (p["speed"] as float) + (p["offset"] as float), LENGTH * 2.0)
		var there := along < LENGTH
		rig.position = Vector3((along if there else LENGTH * 2.0 - along) - LENGTH * 0.5, 0.15, p["lane"] + (0.35 if there else -0.35))
		rig.rotation.y = lerp_angle(rig.rotation.y, PI / 2 if there else -PI / 2, 1.0 - exp(-5.0 * delta))
		rig.speed = p["speed"]


func chat(i: int) -> void:
	var p := _all[i]
	var rig: CharacterRig = p["rig"]
	p["hold"] = 4.5
	rig.look_at_node(get_viewport().get_camera_3d())
	var line := line_for(World.body(Link.me), p["name"])
	rig.say(line)
	spoke.emit(p["name"], line)


## What people say depends on the state of you.
func line_for(body: Body, who: String) -> String:
	if who == "Gary":
		return ["Evening.", "I'm fine, thanks. Just off home.", "Bit of rain. Never mind."].pick_random()
	var pool: Array = []
	if body.part_in(&"nose") == 0: pool.append_array(talk["no_nose"])
	if body.part_in(&"eye_l") == 0 or body.part_in(&"eye_r") == 0: pool.append_array(talk["no_eye"])
	if body.part_in(&"arm_l") == 0 or body.part_in(&"arm_r") == 0: pool.append_array(talk["no_arm"])
	if body.movement() != "walk": pool.append_array(talk["no_leg"])
	if body.part_in(&"skin") == 0: pool.append_array(talk["no_skin"])
	if body.original_share() < 0.85 and body.missing().size() < 3: pool.append_array(talk["not_you"])
	if body.original_share() > 0.95: pool.append_array(talk["whole"])
	return (pool if not pool.is_empty() and randf() < 0.6 else talk["any"] as Array).pick_random()
