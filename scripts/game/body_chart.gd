class_name BodyChart
extends Control
## Your body, taken apart and laid out. Click a part to bet it, take it off or ask about it. What you've lost stays as a shadow.

signal picked(socket: StringName)

const AREA := Vector2(440, 880)
const AT: Dictionary = {
	&"brain": Rect2(170, 0, 100, 86), &"ear_l": Rect2(74, 74, 58, 76), &"ear_r": Rect2(308, 74, 58, 76), &"eye_l": Rect2(138, 84, 70, 62), &"eye_r": Rect2(232, 84, 70, 62),
	&"nose": Rect2(188, 126, 64, 62), &"teeth": Rect2(146, 188, 74, 60), &"tongue": Rect2(226, 186, 62, 64), &"arm_l": Rect2(24, 250, 96, 218), &"arm_r": Rect2(320, 250, 96, 218),
	&"hand_l": Rect2(14, 470, 104, 104), &"hand_r": Rect2(322, 470, 104, 104), &"lungs": Rect2(150, 254, 140, 122), &"liver": Rect2(124, 378, 96, 66), &"stomach": Rect2(222, 372, 92, 88),
	&"kidney_l": Rect2(128, 448, 58, 70), &"kidney_r": Rect2(256, 462, 58, 70), &"spine": Rect2(188, 446, 64, 104), &"buttocks": Rect2(158, 548, 124, 90), &"kneecaps": Rect2(186, 668, 68, 78),
	&"leg_l": Rect2(104, 634, 88, 172), &"leg_r": Rect2(248, 634, 88, 172), &"foot_l": Rect2(86, 800, 100, 76), &"foot_r": Rect2(254, 800, 100, 76), &"skin": Rect2(352, 622, 84, 124)}
## Arms and legs are photographed with the hand or foot still on; here those have their own place.
const CROP: Dictionary = {"arm": Rect2(56, 0, 112, 158), "leg": Rect2(56, 0, 112, 182)}

var body: Body
var chosen: Array[StringName] = []
var can_pick: Callable = func(_s: StringName) -> bool: return true
var caption: Callable = func(_s: StringName) -> String: return ""
var namer: Callable = GameHud.nice
var _spots: Dictionary = {}
var _lit: StringName = &""
var title := Label.new()
var about := Label.new()


func _init() -> void:
	custom_minimum_size = AREA
	size = AREA
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for socket: StringName in AT:
		var b := Button.new()
		b.position = (AT[socket] as Rect2).position
		b.size = (AT[socket] as Rect2).size
		for s: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.pressed.connect(func() -> void: picked.emit(socket))
		for on: Signal in [b.mouse_entered, b.focus_entered]:
			on.connect(_light.bind(socket))
		for off: Signal in [b.mouse_exited, b.focus_exited]:
			off.connect(_light.bind(&""))
		b.accessibility_name = GameHud.nice(socket)
		add_child(b)
		_spots[socket] = b
	title.add_theme_font_override("font", GameHud.font("limelight"))
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", GameHud.PINK)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.add_theme_font_size_override("font_size", 20)
	for l: Label in [title, about]:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", 10)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
	title.position = Vector2(458, 688)
	about.position = Vector2(458, 726)
	about.size = Vector2(232, 150)


func show_body(b: Body) -> void:
	body = b
	for socket: StringName in _spots:
		(_spots[socket] as Button).disabled = body.part_in(socket) == 0 or not can_pick.call(socket)
		(_spots[socket] as Button).focus_mode = Control.FOCUS_NONE if (_spots[socket] as Button).disabled else Control.FOCUS_ALL
	_light(_lit)


func _light(socket: StringName) -> void:
	_lit = socket
	var id := 0 if body == null or socket == &"" else body.part_in(socket)
	title.text = (namer.call(socket) as String).capitalize() if socket != &"" else ""
	about.text = ""
	if id != 0:
		var kind := PartCatalog.get_kind(World.ledger.kind_of(id))
		about.text = ("" if World.ledger.kind_of(id).begins_with("plain_") else kind["name"] + ". ") + "%s %s" % [kind["power"], kind["flaw"]]
	elif socket != &"":
		about.text = "Gone. You still reach for it sometimes."
	queue_redraw()


func _draw() -> void:
	if body == null:
		return
	for socket: StringName in AT:
		var id := body.part_in(socket)
		var box: Rect2 = AT[socket]
		var on := chosen.has(socket)
		var free := not (_spots[socket] as Button).disabled
		if on:
			draw_circle(box.get_center(), minf(maxf(box.size.x, box.size.y) * 0.56, 74), Color(GameHud.PINK, 0.34))
		if free and (_lit == socket or on):
			box = box.grow(7)
		var slot: String = Body.SOCKETS[socket]
		var kind := World.ledger.kind_of(id) if id != 0 else "plain_" + slot
		var whole := Rect2(0, 0, 224, 224)
		var from: Rect2 = CROP.get(slot, whole) if PartCatalog.get_kind(kind)["slot"] == slot else whole
		var k := minf(box.size.x / from.size.x, box.size.y / from.size.y)
		var to := Rect2(box.get_center() - from.size * k * 0.5, from.size * k)
		if String(socket).ends_with("_r"):                                        # a right hand is not a left hand
			to.size.x *= -1
		var tint := Color(0.30, 0.10, 0.15, 0.55) if id == 0 else (Color.WHITE if free else Color(0.62, 0.55, 0.58, 0.75))
		draw_texture_rect_region(GameHud.picture(kind), to, from, tint)
	for socket: StringName in AT:                                                 # over the pictures, never under one
		var words: String = caption.call(socket) if body.part_in(socket) != 0 else ""
		if words == "":
			continue
		var box: Rect2 = AT[socket]
		var f := GameHud.font("oswald")
		var at := Vector2(box.position.x, box.end.y - 4)
		draw_string_outline(f, at, words, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 19, 8, Color(0.04, 0.02, 0.03, 0.9))
		draw_string(f, at, words, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 19, GameHud.PINK if chosen.has(socket) or _lit == socket else GameHud.PAPER)
