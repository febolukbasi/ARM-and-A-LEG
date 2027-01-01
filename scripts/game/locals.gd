class_name Locals
extends Node3D
## People who are always in the same spot. Their places are in data/people.json ("place": x, y, z, turn).

signal talk_to(who: String)

var rigs: Dictionary = {}
var _worn: Dictionary = {}
var _day := -1


func _ready() -> void:
	for who: String in World.people:
		var p: Dictionary = World.people[who]
		if World.place(who).is_empty() or p.get("voice", false):
			continue
		var rig := CharacterRig.create(World.look(who))
		add_child(rig)
		var at: Array = World.place(who)
		rig.position = Vector3(at[0], at[1], at[2])
		rig.rotation.y = at[3]
		if p.has("sit"):
			rig.sitting = true
			rig.seat = p["sit"]
		rigs[who] = rig
		_worn[who] = {}
		if p.get("mute", false):
			continue
		Usable.make(rig, Vector3(0, 1.0 if not p.has("sit") else 0.6, 0), Vector3(0.7, 1.9 if not p.has("sit") else 1.3, 0.7), "Talk to " + str(p["name"]), func() -> void: talk_to.emit(who))
	World.changed.connect(dress)
	dress()


func dress() -> void:
	for who: String in rigs:
		if not World.ledger.parts_at("body:%s/" % who).is_empty():
			PartModel.dress(rigs[who], World.body(who), _worn[who])


func _process(delta: float) -> void:
	if World.day != _day:
		_day = World.day
		for who: String in rigs:
			if World.people[who].has("places"):
				var at := World.place(who)
				(rigs[who] as Node3D).position = Vector3(at[0], at[1], at[2])
				(rigs[who] as Node3D).rotation.y = at[3]
	var cam := get_viewport().get_camera_3d()
	for who: String in rigs:
		var rig: CharacterRig = rigs[who]
		var far := cam.global_position.distance_to(rig.global_position) if cam != null else 0.0
		var inside := Ways.room(rig.global_position)                       # people indoors are only drawn when you can see in
		rig.visible = far < (45.0 if inside == "" else 14.0) and (inside == "" or far < 14.0)
		if (who == "whole" and World.flag("chase") == 1) or (who == "other" and (World.flag("final") == 1 or World.flag("up") == 0)):      # out, or sitting at the table
			rig.visible = false
		rig.process_mode = Node.PROCESS_MODE_INHERIT if rig.visible else Node.PROCESS_MODE_DISABLED
		if who == "tibia":
			var away := StoryHost.tibia_looks_away(World.clock)
			rig.rotation.y = lerp_angle(rig.rotation.y, -2.0 if away else 0.35, 1.0 - exp(-6.0 * delta))
