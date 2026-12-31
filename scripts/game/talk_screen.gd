class_name TalkScreen
extends PanelContainer
## What somebody says and what you can say back. Number keys work too.

signal picked(i: int)

var _name := Label.new()
var _text := Label.new()
var _list := VBoxContainer.new()
var _options: Array = []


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
	_list.add_theme_constant_override("separation", 6)
	box.add_child(_list)


func show_line(who: String, text: String, options: Array) -> void:
	_name.text = who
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
	reset_size()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if visible and key != null and key.pressed and not key.echo:
		var k := key.keycode - KEY_1
		if k >= 0 and k < _options.size():
			get_viewport().set_input_as_handled()
			picked.emit(_options[k][0])
