class_name FaceRig
extends Node3D
## Brings one of the animated heads to life: blinking, looking around and talking.
## Works on any head in assets/heads. Heads without an eye (eyepatch) are fine.

signal finished_talking

const SHAPES: Array[StringName] = [&"blink_l", &"blink_r", &"jaw_open", &"mouth_wide", &"mouth_round", &"brows_up"]
const BLINK_TIME := 0.17
const LETTERS_PER_SECOND := 15.0
const MAX_EYE_TURN := 0.42

## Mouth shapes per letter: jaw, wide, round.
const VOWELS: Dictionary = {
	"a": Vector3(0.75, 0.15, 0.0), "e": Vector3(0.38, 0.60, 0.0), "i": Vector3(0.25, 0.80, 0.0),
	"o": Vector3(0.50, 0.0, 0.75), "u": Vector3(0.25, 0.0, 1.0), "y": Vector3(0.22, 0.60, 0.0),
}
const CLOSED := "mbp"
const PAUSES := " ,.!?;:-\n"

@export_range(1.0, 12.0) var seconds_between_blinks := 3.6
## 0 is calm, 1 blinks constantly and cannot look anyone in the eye.
@export_range(0.0, 1.0) var nerves := 0.15

var head: MeshInstance3D
var eyes: Array[MeshInstance3D] = []
var look_target: Node3D
var _index: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _blink_in := 1.0
var _blink := -1.0
var _gaze := Vector2.ZERO
var _gaze_goal := Vector2.ZERO
var _gaze_in := 0.5
var _line := ""
var _said := 0.0
var _pace := LETTERS_PER_SECOND
var _mouth := Vector3.ZERO
var _brows := 0.0


func _ready() -> void:
	_rng.randomize()
	_blink_in = _rng.randf_range(0.3, seconds_between_blinks)
	head = find_child("head", true, false) as MeshInstance3D
	if head == null:
		push_error("FaceRig: no mesh called 'head' below %s" % name)
		set_process(false)
		return
	for shape in SHAPES:
		_index[shape] = head.find_blend_shape_by_name(shape)
	for eye_name: String in ["eye_l", "eye_r"]:
		var eye := find_child(eye_name, true, false) as MeshInstance3D
		if eye != null:
			eyes.append(eye)


## With a recorded voice, the mouth takes as long as the voice does.
func say(line: String, seconds := 0.0) -> void:
	_line = line.to_lower()
	_said = 0.0
	_pace = line.length() / seconds if seconds > 0.0 else LETTERS_PER_SECOND


func is_talking() -> bool:
	return not _line.is_empty()


func shut_up() -> void:
	_line = ""


func set_shape(shape: StringName, amount: float) -> void:
	var i: int = _index.get(shape, -1)
	if i >= 0:
		head.set_blend_shape_value(i, clampf(amount, 0.0, 1.0))


func get_shape(shape: StringName) -> float:
	var i: int = _index.get(shape, -1)
	return head.get_blend_shape_value(i) if i >= 0 else 0.0


func _process(delta: float) -> void:
	_update_blink(delta)
	_update_gaze(delta)
	_update_mouth(delta)


func _update_blink(delta: float) -> void:
	if _blink >= 0.0:
		_blink += delta / BLINK_TIME
		if _blink >= 1.0:
			_blink = -1.0
			_blink_in = _rng.randf_range(0.4, 1.6) * lerpf(seconds_between_blinks, 0.7, nerves)
	else:
		_blink_in -= delta
		if _blink_in <= 0.0:
			_blink = 0.0
	var shut := sin(clampf(_blink, 0.0, 1.0) * PI)
	set_shape(&"blink_l", shut)
	set_shape(&"blink_r", shut)


func _update_gaze(delta: float) -> void:
	_gaze_in -= delta
	if _gaze_in <= 0.0:
		_gaze_in = _rng.randf_range(0.5, 2.6) * lerpf(1.0, 0.35, nerves)
		var stray := lerpf(0.10, 0.40, nerves) if look_target != null else 0.30
		_gaze_goal = Vector2(_rng.randf_range(-stray, stray), _rng.randf_range(-stray, stray) * 0.5)
	_gaze = _gaze.lerp(_gaze_goal, 1.0 - exp(-26.0 * delta))
	for eye in eyes:
		var turn := _gaze
		if look_target != null:
			var to := head.to_local(look_target.global_position) - eye.position
			turn += Vector2(atan2(to.x, to.z), atan2(to.y, Vector2(to.x, to.z).length()))
		turn = turn.limit_length(MAX_EYE_TURN)
		eye.rotation = Vector3(-turn.y, turn.x, 0.0)


func _update_mouth(delta: float) -> void:
	var goal := Vector3.ZERO
	var brow_goal := 0.0
	if is_talking():
		_said += delta * _pace
		var i := int(_said)
		if i >= _line.length():
			shut_up()
			finished_talking.emit()
		else:
			goal = mouth_for(_line[i])
			brow_goal = 0.8 if _ends_as_question(i) else 0.12
	_mouth = _mouth.lerp(goal, 1.0 - exp(-24.0 * delta))
	_brows = lerpf(_brows, brow_goal, 1.0 - exp(-7.0 * delta))
	set_shape(&"jaw_open", _mouth.x)
	set_shape(&"mouth_wide", _mouth.y)
	set_shape(&"mouth_round", _mouth.z)
	set_shape(&"brows_up", _brows)


static func mouth_for(letter: String) -> Vector3:
	if VOWELS.has(letter):
		return VOWELS[letter]
	if CLOSED.contains(letter) or PAUSES.contains(letter):
		return Vector3.ZERO
	return Vector3(0.16, 0.2, 0.0)


func _ends_as_question(from: int) -> bool:
	for i in range(from, mini(from + 14, _line.length())):
		if _line[i] == "?":
			return true
		if _line[i] in ".!":
			return false
	return false
