extends Control
## The start screen: logo on the right, choices on the left.

var _name: LineEdit
var _address: LineEdit
var _info: Label
var _buttons: Array[Button] = []


func _ready() -> void:
	theme = GameHud.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.20, 0.08, 0.12))
	g.gradient.set_color(1, Color(0.03, 0.025, 0.035))
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.68, 0.45)
	g.fill_to = Vector2(1.25, 1.1)
	back.texture = g
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/title_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	logo.anchor_left = 0.34
	logo.offset_top = 40
	logo.offset_bottom = -40
	logo.offset_right = -40
	add_child(logo)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	box.offset_left = 90
	box.offset_right = 520
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(box)
	_name = _field(box, "Your name", Link.my_name)
	if FileAccess.file_exists(World.SAVE):
		_big(box, "Carry on", func() -> void: _solo(true))
	_big(box, "New game", func() -> void: _solo(false))
	_big(box, "Host for friends", _host)
	_address = _field(box, "Friend's address", "127.0.0.1")
	_big(box, "Join a friend", _join)
	var page := PanelContainer.new()
	var rows := VBoxContainer.new()
	page.add_child(rows)
	add_child(page)
	Options.page(rows)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	page.hide()
	_big(box, "Settings", func() -> void: page.visible = not page.visible)
	_big(box, "Look at the characters", func() -> void: get_tree().change_scene_to_file("res://scenes/character_viewer.tscn"))
	_big(box, "Quit", func() -> void: get_tree().quit())
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(430, 60)
	box.add_child(_info)
	Link.ended.connect(_failed)
	Link.joined.connect(_go)


func _field(box: Node, hint: String, text: String) -> LineEdit:
	var l := LineEdit.new()
	l.placeholder_text = hint
	l.text = text
	l.tooltip_text = hint
	l.max_length = 60
	box.add_child(l)
	return l


func _big(box: Node, text: String, what: Callable) -> void:
	var b := GameHud.button(box, text, what)
	b.add_theme_font_size_override("font_size", 27)
	_buttons.append(b)


func _solo(carry_on: bool) -> void:
	Link.my_name = _name.text
	Link.solo()
	if not carry_on or not World.load_game():
		World.reset()
	_go()


func _host() -> void:
	Link.my_name = _name.text
	var problem := Link.host()
	if problem != "":
		_failed(problem)
		return
	World.reset()
	_go()


func _join() -> void:
	Link.my_name = _name.text
	World.reset()
	var problem := Link.join(_address.text)
	_info.text = problem if problem != "" else "Knocking..."
	for b in _buttons:
		b.disabled = problem == ""


func _go() -> void:
	get_tree().change_scene_to_file("res://scenes/town.tscn")


func _failed(why: String) -> void:
	_info.text = why
	for b in _buttons:
		b.disabled = false
