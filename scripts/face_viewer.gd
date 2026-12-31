extends Node3D
## Shows every animated head side by side. They blink, look at the mouse and talk to each other.
## Click a head to make it talk. Left and right arrows turn the heads.

const HEADS := "res://assets/heads/"
const COLUMNS := 6
const LINES: Dictionary = {
	"granny": "Eleven elbows, dear. No, you may not have a hug.",
	"boss": "You will find we leave a receipt. And a short survey.",
	"scarface": "I only blink with the one. Saves time.",
	"nervous": "I hate this. I hate this. I have already done it.",
	"giggler": "It says Tuesday on the label. It is not Tuesday!",
	"driver": "Mind the door. I have lost three fingers to that door.",
	"bruiser": "Lovely weather. Whose arm is that?",
	"gary": "Hi, I am Gary.",
	"punk": "Two faces, one rent. Work it out.",
	"elder": "I had a good knee once. Sold it for soup.",
	"pirate": "It is under there. Probably. Would you like to check?",
	"dreamer": "Do you ever wonder who your feet were?",
}
const NERVES: Dictionary = {"nervous": 0.95, "giggler": 0.4, "gary": 0.0, "boss": 0.0}

var rigs: Array[FaceRig] = []
var _next_line_in := 1.0
var _turn := 0.0
var _speaker := -1
@onready var _camera := $Camera as Camera3D
@onready var _target := $Target as Node3D
@onready var _subtitle := $Hud/Subtitle as Label


func _ready() -> void:
	var names: Array = LINES.keys()
	for i in names.size():
		var scene := load(HEADS + "head_%s.glb" % names[i]) as PackedScene
		var rig := FaceRig.new()
		rig.name = names[i]
		rig.nerves = NERVES.get(names[i], 0.15)
		rig.look_target = _target
		rig.add_child(scene.instantiate())
		add_child(rig)
		rig.position = Vector3((i % COLUMNS - (COLUMNS - 1) * 0.5) * 0.32, (0.5 - i / COLUMNS) * 0.40, 0.0)
		rig.finished_talking.connect(_on_finished.bind(rig))
		rigs.append(rig)


func speak(i: int) -> void:
	if _speaker >= 0:
		rigs[_speaker].shut_up()
	_speaker = i
	var line: String = LINES[String(rigs[i].name)]
	rigs[i].say(line)
	_subtitle.text = "%s: %s" % [String(rigs[i].name).capitalize(), line]


func _process(delta: float) -> void:
	_next_line_in -= delta
	if _speaker < 0 and _next_line_in <= 0.0:
		speak(randi() % rigs.size())
	var mouse := get_viewport().get_mouse_position()
	_target.position = _camera.project_position(mouse, 0.9)
	_turn = clampf(_turn + Input.get_axis("ui_left", "ui_right") * delta * 2.0, -PI, PI)
	for rig in rigs:
		rig.rotation.y = _turn


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var best := 0
	for i in rigs.size():
		if _camera.unproject_position(rigs[i].global_position).distance_to(click.position) < _camera.unproject_position(rigs[best].global_position).distance_to(click.position):
			best = i
	speak(best)


func _on_finished(rig: FaceRig) -> void:
	if _speaker >= 0 and rigs[_speaker] == rig:
		_speaker = -1
		_next_line_in = 1.2
		_subtitle.text = ""
