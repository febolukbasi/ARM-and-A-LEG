extends Node
## Plays short sounds (autoload "Sounds").

const PATH := "res://assets/audio/%s.wav"
var _room: AudioStreamPlayer
var _heart: AudioStreamPlayer


func play(sound: String, pitch := 1.0, volume := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(PATH % sound)
	p.pitch_scale = pitch
	p.volume_db = volume
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func squelch() -> void:
	play("squelch_%d" % randi_range(1, 3), randf_range(0.85, 1.2))


## Room tone and the borrowed heart, which beats faster when things get tense.
func atmosphere(on: bool) -> void:
	if _room == null:
		_room = _loop("room", -10.0)
		_heart = _loop("loaner_heart", -14.0)
	_room.playing = on
	_heart.playing = on


func tension(amount: float) -> void:
	if _heart != null:
		_heart.pitch_scale = lerpf(1.0, 1.7, clampf(amount, 0, 1))
		_heart.volume_db = lerpf(-16.0, -5.0, clampf(amount, 0, 1))


func _loop(sound: String, volume: float) -> AudioStreamPlayer:
	var stream := (load(PATH % sound) as AudioStreamWAV).duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume
	add_child(p)
	return p
