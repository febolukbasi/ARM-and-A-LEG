extends Control
## The start screen: the logo and a few words on the left, and a game already going on without you on the right.

const FORGET := "You already have a life in Marrow. Starting again throws it away. Click again if you mean it."
const CAST: Array = [["tony", 0.62], ["barry", 0.0], ["lenny", -0.66]]

var _name: LineEdit
var _address: LineEdit
var _info: Label
var _list := VBoxContainer.new()
var _page: PanelContainer
var _camera: Camera3D
var _heart: Node3D
var _time := 0.0


func _ready() -> void:
	theme = GameHud.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene()
	GameHud.shade(self, SIDE_LEFT, 0.72, 0.97)
	GameHud.shade(self, SIDE_BOTTOM, 0.3, 0.7)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/title_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.position = Vector2(84, 48)
	logo.size = Vector2(880, 560)
	add_child(logo)
	_list.position = Vector2(84, 650)
	_list.custom_minimum_size.x = 560
	_list.add_theme_constant_override("separation", 2)
	add_child(_list)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.position = Vector2(560, 860)
	_info.size = Vector2(460, 160)
	add_child(_info)
	Link.ended.connect(_failed)
	Link.joined.connect(_go)
	_front()


func _scene() -> void:
	var n := Node3D.new()
	add_child(n)
	BackRoom.build(n)
	for c: Array in CAST:
		var look := World.look(c[0])
		var rig := CharacterRig.create(look)
		rig.sitting = true
		rig.seat = 0.60
		n.add_child(rig)
		var a: float = PI + float(c[1])
		rig.position = Vector3(sin(a), 0, cos(a)) * 1.10
		rig.rotation.y = a + PI
		BackRoom.chair(rig)
	_heart = Dressing.jar(n, "heart", Vector3(-0.20, 0.76, 0.22), 0.10, 0.24, Color(1.0, 0.45, 0.45, 0.22))
	BackRoom.bulb(n, Vector3(-0.20, 1.05, 0.46), Color(1.0, 0.25, 0.25), 0.9, 1.3)
	_camera = Camera3D.new()
	_camera.fov = 46
	_camera.near = 0.03
	_camera.h_offset = -0.80
	n.add_child(_camera)
	_camera.position = Vector3(0.1, 1.30, 1.75)
	_camera.rotation.x = -0.10
	_camera.current = true


func _process(delta: float) -> void:
	_time += delta
	_camera.position.x = 0.1 + sin(_time * 0.17) * 0.05
	var beat := pow(maxf(0.0, sin(_time * 4.4)), 6.0) + 0.6 * pow(maxf(0.0, sin(_time * 4.4 - 0.9)), 6.0)
	_heart.scale = Vector3.ONE * (1.0 + 0.09 * beat)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_front()


func _clear() -> void:
	_info.text = ""
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if _page != null:
		_page.queue_free()
		_page = null


func _front() -> void:
	_clear()
	var first: Button
	if FileAccess.file_exists(World.SAVE):
		first = _big("Carry on", func() -> void: _solo(true))
	var fresh := _big("New game", func() -> void: _sure(_solo.bind(false)))
	_big("Play with friends", _friends)
	_big("Settings", _settings)
	_big("Meet the locals", func() -> void: get_tree().change_scene_to_file("res://scenes/character_viewer.tscn"))
	_big("Quit", func() -> void: get_tree().quit())
	(first if first != null else fresh).grab_focus.call_deferred()


func _friends() -> void:
	_clear()
	_name = _field("Your name", Link.my_name if Link.my_name != "Stranger" else "")
	if FileAccess.file_exists(World.SAVE):
		_big("Host, and carry on", func() -> void: _host(true))
	_big("Host a new game", func() -> void: _sure(_host.bind(false)))
	_address = _field("Friend's address", "")
	_address.text_submitted.connect(func(_t: String) -> void: _join())
	_big("Join them", _join)
	_big("Back", _front)
	_info.text = "Two to six people. Whoever hosts gives the others their address."


func _settings() -> void:
	if _page != null:
		_page.queue_free()
		_page = null
		return
	_page = PanelContainer.new()
	add_child(_page)
	var rows := VBoxContainer.new()
	_page.add_child(rows)
	Options.page(rows)
	_page.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_page.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_page.grow_vertical = Control.GROW_DIRECTION_BOTH
	_page.offset_right = -70


func _field(hint: String, text: String) -> LineEdit:
	var l := LineEdit.new()
	l.placeholder_text = hint
	l.accessibility_name = hint
	l.text = text
	l.max_length = 60
	l.custom_minimum_size.x = 440
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_list.add_child(l)
	return l


func _big(text: String, what: Callable) -> Button:
	return GameHud.bare(GameHud.button(_list, text, what), 34)


## There's only one save.
func _sure(what: Callable) -> void:
	if FileAccess.file_exists(World.SAVE) and _info.text != FORGET:
		_info.text = FORGET
	else:
		what.call()


func _known_as() -> void:
	if _name != null and is_instance_valid(_name) and _name.text.strip_edges() != "":
		Link.my_name = _name.text


func _solo(carry_on: bool) -> void:
	Link.solo()
	if not carry_on or not World.load_game():
		World.reset()
	_go()


func _host(carry_on: bool) -> void:
	_known_as()
	var problem := Link.host()
	if problem != "":
		_failed(problem)
		return
	if not carry_on or not World.load_game():
		World.reset()
	_go()


func _join() -> void:
	_known_as()
	World.reset()
	var problem := Link.join(_address.text)
	_info.text = problem if problem != "" else "Knocking..."
	_lock(problem == "")


func _go() -> void:
	get_tree().change_scene_to_file("res://scenes/town.tscn")


func _failed(why: String) -> void:
	_info.text = why
	_lock(false)


func _lock(yes: bool) -> void:
	for b in _list.get_children():
		if b is Button:
			(b as Button).disabled = yes
