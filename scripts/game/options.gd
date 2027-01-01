extends Node
## Everybody's own settings (autoload "Options"), kept in user://settings.cfg. Only "rivals" matters to other people:
## the host's choice counts.

signal changed

const FILE := "user://settings.cfg"
const CHOICES: Dictionary = {                                         # name: [title, the choices, the usual one, hint]
	"graphics": ["Picture", ["Plain", "Nice", "Lavish"], 2, "Plain switches off reflections, fog and soft shadows."],
	"volume": ["Sound", ["Off", "Quiet", "Usual", "Loud"], 2, ""],
	"voices": ["Voices", ["Off", "Quiet", "Usual", "Loud"], 2, "The words stay on the screen either way."],
	"mouse": ["Looking about", ["Slow", "Usual", "Quick"], 1, ""],
	"fov": ["Width of view", ["Narrow", "Usual", "Wide"], 1, ""],
	"text": ["Words", ["Usual", "Large", "Enormous"], 0, "Subtitles and notes."],
	"blood": ["Blood", ["Red", "Custard"], 0, "Custard is yellow, and there's less of it."],
	"calm": ["Wobble", ["Yes", "No"], 0, "Fever bending the picture, and your head bobbing as you walk."],
	"flash": ["Flashing lights", ["Yes", "No"], 0, ""],
	"friends": ["Friends taking parts", ["Not allowed", "Ask first", "Chaos"], 1, "Only from your bag, never off your body. The host's choice counts."],
	"deals_off": ["Friends informing to the police", ["Allowed", "Not allowed"], 0, "Somebody may secretly take the Inspector's deal. The host's choice counts."],
	"rivals": ["Opponents", ["Kind", "Usual", "Cruel"], 1, "How well they hide their faces, and how often they cheat. The host's choice counts."]}

var values: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.add_bus()
	AudioServer.set_bus_name(1, "Voices")
	var c := ConfigFile.new()
	c.load(FILE)
	for k: String in CHOICES:
		values[k] = clampi(int(c.get_value("options", k, CHOICES[k][2])), 0, (CHOICES[k][1] as Array).size() - 1)
	_apply()


func get_value(k: String) -> int:
	return values[k]


func put(k: String, to: int) -> void:
	values[k] = to
	var c := ConfigFile.new()
	c.load(FILE)
	c.set_value("options", k, to)
	c.save(FILE)
	_apply()
	changed.emit()


func _apply() -> void:
	AudioServer.set_bus_volume_db(0, [-80.0, -14.0, 0.0, 6.0][values["volume"]])
	AudioServer.set_bus_volume_db(1, [-80.0, -12.0, 0.0, 6.0][values["voices"]])
	BackRoom.blood().albedo_color = Color(0.33, 0.012, 0.016) if values["blood"] == 0 else Color(0.93, 0.74, 0.25)
	var v := get_viewport()
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][values["graphics"]]
	v.scaling_3d_scale = [0.75, 1.0, 1.0][values["graphics"]]


func picture(e: Environment) -> void:
	e.ssr_enabled = values["graphics"] == 2
	e.ssao_enabled = values["graphics"] >= 1
	e.volumetric_fog_enabled = values["graphics"] >= 1


func mouse() -> float:
	return [0.55, 1.0, 1.7][values["mouse"]]


func fov() -> float:
	return [62.0, 72.0, 88.0][values["fov"]]


func words() -> float:
	return [1.0, 1.35, 1.75][values["text"]]


## One row per setting. Click to go round the choices.
func page(into: Node) -> void:
	for k: String in CHOICES:
		var b := Button.new()
		b.tooltip_text = CHOICES[k][3]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var show := func() -> void: b.text = "%s:  %s" % [CHOICES[k][0], CHOICES[k][1][values[k]]]
		show.call()
		b.pressed.connect(func() -> void:
			put(k, (get_value(k) + 1) % (CHOICES[k][1] as Array).size())
			show.call())
		into.add_child(b)


## With a controller, something on the screen must be picked before anything can be pressed.
func _input(event: InputEvent) -> void:
	if (event is InputEventJoypadButton and event.is_pressed() and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]) and get_viewport().gui_get_focus_owner() == null:
		for b: Button in get_tree().root.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.disabled:
				b.grab_focus()
				return
