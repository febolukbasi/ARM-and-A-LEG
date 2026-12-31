class_name FeverView
extends Control
## What Fever does to your own eyes, and only yours. Friends at another temperature see another city.

const LINES: Array = [
	["Portrait: \"He's holding it wrong. Look at him. That's not how you hold a hand.\"", "A drain clears its throat.", "The lamp post leans in: \"Go on.\"", "Somewhere, a door says your name and then says sorry."],
	["Two portraits are arguing about who was painted first.", "The traffic light is sweating. \"Long day,\" it says.", "The windows have started to follow you. One of them blinks last.", "A crowd two streets away hits a perfect chord, and carries on shopping."],
	["The street hums the song about the sailor.", "Every window in Marrow looks at you, politely.", "The moon blinks. Everyone agrees not to discuss it.", "The pavement asks if you'd mind walking a bit softer."]]
const SETTINGS := "user://settings.cfg"

var value := 0.0
var night := 0.0
var environment: Environment
var speak: Callable
var calm := false                                                    # the setting for people who dislike wobble
var _shown := 0.0
var _next := 25.0
var _time := 0.0
var _friends := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		calm = c.get_value("picture", "calm", false)


func set_calm(on: bool) -> void:
	calm = on
	var c := ConfigFile.new()
	c.load(SETTINGS)
	c.set_value("picture", "calm", on)
	c.save(SETTINGS)


func hear(data: Dictionary) -> void:
	value = float((data["all"] as Dictionary).get(Link.me, 0.0))
	night = data["night"]
	_friends = ""
	for p: String in data["all"]:
		if p != Link.me and Link.here(p):
			_friends += "%s %d°   " % [World.person_name(p), 37 + int(float(data["all"][p]) * 0.05)]


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("fever", 0.0)


func _process(delta: float) -> void:
	_time += delta
	_shown = lerpf(_shown, value / 100.0, 1.0 - exp(-1.2 * delta))
	RenderingServer.global_shader_parameter_set("fever", _shown)
	if environment != null:
		environment.adjustment_saturation = 0.92 + 0.28 * _shown
		environment.fog_light_color = Color(0.16, 0.14, 0.15).lerp(Color(0.27, 0.08, 0.14), _shown * _shown)
		environment.ambient_light_color = Color(0.36, 0.40, 0.55).lerp(Color(0.62, 0.34, 0.48), _shown * _shown)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		cam.h_offset = 0.0 if calm else sin(_time * 0.9) * 0.035 * _shown * _shown
		cam.v_offset = 0.0 if calm else sin(_time * 1.3) * 0.025 * _shown * _shown
	_next -= delta * (0.4 + 2.0 * _shown)
	if _next <= 0.0:
		_next = randf_range(35.0, 60.0)
		if value >= 25.0 and speak.is_valid():
			speak.call((LINES[0 if value < 50.0 else (1 if value < 80.0 else 2)] as Array).pick_random())
	queue_redraw()


## A clinical thermometer, tied under the luggage label.
func _draw() -> void:
	if value < 0.5 and night <= 0.0:
		return
	var glass := Color(0.86, 0.90, 0.90, 0.30)
	draw_circle(Vector2(12, 12), 11, glass)
	draw_rect(Rect2(12, 6, 226, 12), glass)
	draw_circle(Vector2(238, 12), 6, glass)
	var red := Color(0.88, 0.10, 0.20)
	draw_circle(Vector2(12, 12), 8 + sin(_time * 4.4) * _shown, red)
	draw_rect(Rect2(14, 9, 222.0 * _shown, 6), red)
	for i in 11:
		draw_line(Vector2(16 + i * 22, 18), Vector2(16 + i * 22, 25 if i % 5 == 0 else 22), Color(1, 1, 1, 0.55), 1.0)
	var words := "FEVER NIGHT  %d:%02d" % [int(night) / 60, int(night) % 60] if night > 0.0 else "%.1f°" % (37.0 + value * 0.05)
	draw_string(GameHud.font("oswald"), Vector2(2, 46), words + ("     " + _friends if _friends != "" else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.90, 0.82))
