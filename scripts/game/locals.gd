class_name Locals
extends Node3D
## People who are always in the same spot. Their places are in data/people.json ("place": x, y, z, turn).

signal talk_to(who: String)

var rigs: Dictionary = {}
var _worn: Dictionary = {}


func _ready() -> void:
	for who: String in World.people:
		var p: Dictionary = World.people[who]
		if not p.has("place"):
			continue
		var rig := CharacterRig.create(p)
		add_child(rig)
		var at: Array = p["place"]
		rig.position = Vector3(at[0], at[1], at[2])
		rig.rotation.y = at[3]
		if p.has("sit"):
			rig.sitting = true
			rig.seat = p["sit"]
		rigs[who] = rig
		_worn[who] = {}
		Usable.make(rig, Vector3(0, 1.0 if not p.has("sit") else 0.6, 0), Vector3(0.7, 1.9 if not p.has("sit") else 1.3, 0.7), "Talk to " + str(p["name"]), func() -> void: talk_to.emit(who))
	World.changed.connect(dress)
	dress()


func dress() -> void:
	for who: String in rigs:
		if not World.ledger.parts_at("body:%s/" % who).is_empty():
			PartModel.dress(rigs[who], World.body(who), _worn[who])


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for who: String in rigs:
		var rig: CharacterRig = rigs[who]
		rig.visible = cam == null or cam.global_position.distance_to(rig.global_position) < 45.0
		if who == "tibia":
			var away := StoryHost.tibia_looks_away(World.clock)
			rig.rotation.y = lerp_angle(rig.rotation.y, -2.0 if away else 0.35, 1.0 - exp(-6.0 * delta))
