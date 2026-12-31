extends Node3D
## The first three characters. 1 idle, 2 walk, 3 talk, 4 injured walk, 5 remove a part, 6 put everything back.
## Left and right arrows turn the camera.

enum Mode { IDLE, WALK, TALK, INJURED }

var people: Dictionary = {}
var rigs: Array[CharacterRig] = []
var mode := Mode.IDLE
var _names: Array[String] = ["lenny", "tony", "barry"]
var _turn := 0.35
var _talker := 0
@onready var _pivot := $Pivot as Node3D
@onready var _hint := $Hud/Hint as Label
@onready var _subtitle := $Hud/Subtitle as Label


func _ready() -> void:
	people = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))
	for i in _names.size():
		var rig := CharacterRig.create(people[_names[i]])
		add_child(rig)
		rig.position.x = (i - 1) * 1.05
		rig.look_at_node($Pivot/Camera)
		rigs.append(rig)
	var first := OS.get_environment("VIEW_MODE")
	set_mode(int(first) if first != "" else Mode.IDLE)


func set_mode(m: int) -> void:
	mode = m as Mode
	for i in rigs.size():
		var rig := rigs[i]
		for socket in CharacterRig.SOCKETS:
			if not rig.has_part(socket):
				rig.attach(socket, _names[i])
		rig.hurt_l = 0.0
		rig.gait["noodle"] = 0.0
		rig.speed = 1.3 if mode == Mode.WALK else 0.0
	if mode == Mode.INJURED:
		# one injured walk each: a limp, one leg, no legs
		rigs[0].hurt_l = 1.0
		rigs[0].speed = 0.8
		rigs[1].detach(&"leg_r")
		rigs[1].speed = 1.0
		rigs[2].detach(&"leg_l")
		rigs[2].detach(&"leg_r")
		rigs[2].speed = 0.7
	_hint.text = "%s     1 idle   2 walk   3 talk   4 injured walk   5 lose a part   6 repair   arrows turn" % (Mode.keys()[mode] as String).to_lower()


func _process(delta: float) -> void:
	_turn += Input.get_axis("ui_left", "ui_right") * delta * 1.8
	_pivot.rotation.y = _turn
	if mode == Mode.TALK and not rigs[_talker].face.is_talking():
		_talker = (_talker + 1) % rigs.size()
		var person: Dictionary = people[_names[_talker]]
		var line: String = (person["lines"] as Array).pick_random()
		rigs[_talker].say(line)
		_subtitle.text = "%s: %s" % [person["name"], line]
	elif mode != Mode.TALK:
		_subtitle.text = ""


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			set_mode(key.keycode - KEY_1)
		KEY_5:
			lose_something()
		KEY_6:
			set_mode(Mode.IDLE)


func lose_something() -> void:
	var rig: CharacterRig = rigs.pick_random()
	var left: Array[StringName] = []
	for s in CharacterRig.SOCKETS:
		if rig.has_part(s) and s != &"head":
			left.append(s)
	if not left.is_empty():
		rig.detach(left.pick_random(), self, Vector3(randf_range(-1.5, 1.5), 2.5, 1.5))
