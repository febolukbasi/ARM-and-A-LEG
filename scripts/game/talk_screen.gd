class_name TalkScreen
extends PanelContainer
## What somebody says and what you can say back. Number keys work too.

signal picked(i: int)
signal mashed(won: bool)

var _name := Label.new()
var _text := Label.new()
var _list := VBoxContainer.new()
var _options: Array = []
var _bar := ProgressBar.new()
var _left := 0.0
var _presses := 0
var _need := 0


func _ready() -> void:
	custom_minimum_size = Vector2(980, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	_name.add_theme_font_size_override("font_size", 24)
	_name.add_theme_color_override("font_color", GameHud.PINK)
	box.add_child(_name)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 27)
	_text.custom_minimum_size.x = 930
	box.add_child(_text)
	_bar.custom_minimum_size.y = 14
	_bar.show_percentage = false
	_bar.visible = false
	box.add_child(_bar)
	_list.add_theme_constant_override("separation", 6)
	box.add_child(_list)


func show_line(who: String, text: String, options: Array, time := 0.0, mash: Array = []) -> void:
	_name.text = who
	_need = 0 if mash.is_empty() else int(mash[0])
	_left = time if mash.is_empty() else float(mash[1])
	_presses = 0
	_bar.visible = _left > 0.0
	_bar.max_value = _left if _need == 0 else float(_need)
	_text.text = text
	_options = options
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for k in options.size():
		var i: int = options[k][0]
		var b := GameHud.button(_list, "%d.  %s" % [k + 1, options[k][1]], func() -> void: picked.emit(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 930
		if k == 0:
			b.grab_focus.call_deferred()
	if _need > 0:
		GameHud.button(_list, "HAMMER THE SPACE BAR (or click here, a lot)", _press).focus_mode = Control.FOCUS_NONE
	reset_size()


func _press() -> void:
	if _need == 0:
		return
	_presses += 1
	Sounds.play("thud", 1.0 + 0.5 * _presses / _need, -14)
	if _presses >= _need:
		_need = 0
		_left = 0.0
		mashed.emit(true)


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_bar.value = _left if _need == 0 else float(_presses)
	if _left <= 0.0 and _need > 0:
		_need = 0
		mashed.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if _need > 0 and event.is_action_pressed("ui_accept") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_press()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if visible and key != null and key.pressed and not key.echo:
		var k := key.keycode - KEY_1
		if k >= 0 and k < _options.size():
			get_viewport().set_input_as_handled()
			picked.emit(_options[k][0])
