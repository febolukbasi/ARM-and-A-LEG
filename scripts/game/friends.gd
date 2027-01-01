class_name Friends
extends Node
## Your side of playing together: talking, the little menu for a friend, and sitting on one.

const KEYS := "1 wave   2 point   3 rude   4 bow   5 clap   6 laugh      T: talk      G: let go, or throw"

var town: Node3D
var walker: Walker
var screen: Control
var _line := LineEdit.new()
var _log := Label.new()
var _asked := Label.new()
var _lines: Array[String] = []
var _log_left := 0.0
var _mine := ""                                                      # who is carrying you
var _load := ""                                                      # who you are carrying


func _ready() -> void:
	_line.placeholder_text = "Say something"
	_line.max_length = 140
	_line.hide()
	screen.add_child(_line)
	_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_line.offset_left = 24
	_line.offset_right = 520
	_line.offset_top = -70
	_line.offset_bottom = -24
	_line.text_submitted.connect(func(t: String) -> void:
		if t.strip_edges() != "":
			Link.to_host("say", {"text": t})
		_stop_typing())
	for l: Label in [_log, _asked]:
		l.add_theme_font_size_override("font_size", 20)
		l.add_theme_constant_override("outline_size", 7)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(l)
	_log.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_log.offset_left = 24
	_log.offset_bottom = -84
	_log.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_asked.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_asked.offset_right = -24
	_asked.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_asked.add_theme_color_override("font_color", GameHud.PINK)


func _busy() -> bool:
	return _line.visible or walker.frozen


func _unhandled_input(event: InputEvent) -> void:
	if _line.visible:
		if event.is_action_pressed("ui_cancel"):
			_stop_typing()
			get_viewport().set_input_as_handled()
		return
	if _busy():
		return
	if event.is_action_pressed("let_go"):
		if _mine != "":
			Link.to_host("ride", {})
		elif _load != "":
			Link.to_host("throw", {"turn": walker.rotation.y})
	elif event.is_action_pressed("chat"):
		_line.show()
		_line.grab_focus.call_deferred()
		walker.frozen = true
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k := (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_6:
			Link.to_host("emote", {"n": k - KEY_1})
		elif _asked.text != "" and k in [KEY_Y, KEY_N]:
			Link.to_host("answer", {"yes": k == KEY_Y})
			_asked.text = ""


func _stop_typing() -> void:
	_line.clear()
	_line.release_focus()
	_line.hide()
	walker.frozen = false


func event(e: Dictionary, others: Dictionary) -> void:
	match e["type"]:
		"say":
			_lines.append("%s: %s" % [World.person_name(e["who"]), e["text"]])
			_lines = _lines.slice(-6)
			_log.text = "\n".join(_lines)
			_log_left = 9.0
			if others.has(e["who"]):
				(others[e["who"]]["rig"] as CharacterRig).say(e["text"])
				if int(e.get("act", -1)) == 3:                                     # a bow
					var r: Node3D = others[e["who"]]["rig"]
					var tw := create_tween()
					tw.tween_property(r, "rotation:x", 0.5, 0.35)
					tw.tween_property(r, "rotation:x", 0.0, 0.45)
			else:
				Sounds.play("card", 0.7, -14)
		"asked":
			_asked.text = "%s\nY: go on, then    N: no" % e["text"]
			get_tree().create_timer(15.0).timeout.connect(func() -> void: _asked.text = "")
		"ride":
			if e["who"] == Link.me:
				_mine = e["on"]
				walker.carried_by = others[_mine]["rig"] if others.has(_mine) else null
				if _mine == "":
					walker.fly(float(e.get("turn", 0.0)), bool(e.get("thrown", false)))
				town.call("subtitle", "%s has you. G to get down. You can see over hats from here." % World.person_name(_mine) if _mine != "" else "You're on your own again.")
			if e["on"] == Link.me:
				_load = e["who"]
				town.call("subtitle", "You're carrying %s. G to throw them." % World.person_name(_load))
			elif e["on"] == "" and e["who"] == _load:
				_load = ""
		"trip":
			walker.stun(1.3)
			Sounds.play("thud", 0.9)
			town.call("subtitle", "You both go over. The leg blames you.")
		"wheels":
			if e["who"] == Link.me:
				walker.wheels = e["on"]
			var on: Node3D = walker.rig if e["who"] == Link.me else (others[e["who"]]["rig"] if others.has(e["who"]) else null)
			if on != null:
				var old := on.get_node_or_null("wheels")
				if old != null:
					old.free()
				if e["on"]:
					on.add_child(wheelchair())


func _process(delta: float) -> void:
	_log_left = maxf(0.0, _log_left - delta)
	_log.modulate.a = clampf(_log_left, 0.0, 1.0)


## What you can do with the friend in front of you.
func menu(who: String) -> Control:
	var page := PanelContainer.new()
	var box := VBoxContainer.new()
	page.add_child(box)
	var l := Label.new()
	l.text = "%s\n%d%% themselves" % [World.person_name(who), roundi(World.body(who).original_share() * 100.0)]
	box.add_child(l)
	if World.body(who).movement() == "roll":
		GameHud.button(box, "Pick up the head", func() -> void: _do("lift", {"who": who}))
	else:
		GameHud.button(box, "Climb on", func() -> void: _do("ride", {"who": who}))
	if World.flag("taking") > 0:
		GameHud.button(box, "Ask for something from their bag" if World.flag("taking") == 1 else "Help yourself to their bag", func() -> void: _do("swipe", {"who": who}))
	var give := Label.new()
	give.text = "Give or lend them:"
	box.add_child(give)
	for id in World.bag(Link.me).slice(0, 8):
		GameHud.button(box, PartCatalog.part_name(World.ledger.kind_of(id)), func() -> void: _do("give", {"who": who, "part": id}))
	GameHud.button(box, "Never mind", func() -> void: town.call("_close_papers"))
	return page


func _do(kind: String, d: Dictionary) -> void:
	town.call("_close_papers")
	Link.to_host(kind, d)


static func wheelchair() -> Node3D:
	var n := Node3D.new()
	n.name = "wheels"
	BackRoom.box(n, Vector3(0.46, 0.05, 0.44), Vector3(0, 0.48, 0), Dressing.mat("red"))
	BackRoom.box(n, Vector3(0.46, 0.50, 0.05), Vector3(0, 0.78, -0.24), Dressing.mat("red"))
	for s: float in [-1.0, 1.0]:
		BackRoom.tube(n, 0.32, 0.32, 0.035, Vector3(s * 0.29, 0.32, -0.08), Dressing.mat("black"), 28).rotation.z = PI / 2
		BackRoom.tube(n, 0.27, 0.27, 0.040, Vector3(s * 0.29, 0.32, -0.08), Dressing.mat("tin"), 28).rotation.z = PI / 2
		BackRoom.tube(n, 0.08, 0.08, 0.03, Vector3(s * 0.22, 0.08, 0.32), Dressing.mat("black"), 16).rotation.z = PI / 2
		BackRoom.tube(n, 0.015, 0.015, 0.42, Vector3(s * 0.25, 0.68, 0.0), Dressing.mat("tin"), 8).rotation.x = PI / 2
	return n
