class_name KitchenScreen
extends PanelContainer
## The pan. At work the host sends orders; at home you pick something from your bag.

signal closed

var home := false
var _v: Dictionary = {}
var _title := Label.new()
var _text := Label.new()
var _bar := Control.new()
var _row := HFlowContainer.new()
var _way := ""
var _heat := 0.0
var _part := 0
var _sizzle := AudioStreamPlayer.new()


func _ready() -> void:
	custom_minimum_size = Vector2(980, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	_title.add_theme_font_size_override("font_size", 28)
	box.add_child(_title)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 930
	box.add_child(_text)
	_bar.custom_minimum_size = Vector2(930, 54)
	_bar.draw.connect(_paint)
	box.add_child(_bar)
	box.add_child(_row)
	var s := (load("res://assets/audio/rain.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV      # rain and frying sound alike
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_sizzle.stream = s
	_sizzle.pitch_scale = 1.7
	_sizzle.volume_db = -80
	add_child(_sizzle)
	_sizzle.play()
	if home:
		_choose()


func show_shift(v: Dictionary) -> void:
	_v = v
	_way = v["way"]
	_heat = v["heat"]
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	if v["done"]:
		_title.text = "End of shift"
		var out := str(v["last"]) + "\n\n"
		if v["caught"]:
			out += "At the door, your coat sneezes. Desmond stops laughing. He takes everything back out of it, one by one, by name. \"See you tomorrow,\" he says, and starts laughing again."
		elif (v["pocket"] as Array).is_empty():
			out += "Desmond pats you down and finds nothing. He looks almost hurt."
		else:
			out += "Desmond pats you on the back. Your back pats him back. He doesn't notice. In your bag: " + ", ".join(v["pocket"]) + "."
		if v.has("tip"):
			out += "\nThe customers liked you. Your tip: %s." % str(v["tip"]).to_lower()
		_text.text = out
		_bar.visible = false
		GameHud.button(_row, "Hang up the apron", func() -> void: closed.emit())
		return
	_title.text = "Order %d of %d:  %s" % [int(v["order"]) + 1, v["of"], PartCatalog.part_name(v["kind"])]
	_text.text = (str(v["last"]) + "\n\n" if v["last"] != "" else "") + "%s would like it %s.\nTips %d.   Suspicion: %d%% chance that Desmond finds something at the door." % [v["guest"], v["wish"], v["tips"], v["risk"]]
	if _way == "":
		_ways(func(w: String) -> void: Link.to_host("kitchen", {"do": "start", "way": w}))
		GameHud.button(_row, "Slip it into your coat (worth %d)" % PartCatalog.value(v["kind"]), func() -> void: Link.to_host("kitchen", {"do": "take"}))
	else:
		GameHud.button(_row, "Off the heat!", func() -> void: Link.to_host("kitchen", {"do": "serve"})).grab_focus.call_deferred()


func _ways(go: Callable) -> void:
	for w: Array in [["fry", "Fry (fast)"], ["reheat", "Reheat (quicker than it looks)"], ["boil", "Boil (slow)"]]:
		GameHud.button(_row, w[1], func() -> void: go.call(w[0]))


func _choose() -> void:
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_title.text = "The ring by the kettle"
	_way = ""
	_heat = 0.0
	_v = {"band": Kitchen.WISHES["properly done"]}
	if _part == 0:
		_text.text = "What are we having? Cooked parts can't be sewn on again. Nigel's stall pays well for good cooking."
		for id in World.bag(Link.me):
			var part: Dictionary = World.ledger.part(id)
			if not part.has("cooked"):
				GameHud.button(_row, PartCatalog.part_name(part["kind"]), func() -> void:
					_part = id
					_choose())
	else:
		_text.text = "%s's %s. It's gone quiet. This is for good. Stop the heat inside the band." % [World.person_name(World.ledger.part(_part)["owner"]), PartCatalog.part_name(World.ledger.kind_of(_part)).to_lower()]
		_ways(func(w: String) -> void:
			_way = w
			for c in _row.get_children():
				_row.remove_child(c)
				c.queue_free()
			GameHud.button(_row, "Off the heat!", _done).grab_focus.call_deferred())
	GameHud.button(_row, "Leave it", func() -> void: closed.emit())


func _done() -> void:
	Link.to_host("cook", {"part": _part, "way": _way, "heat": _heat})
	_part = 0
	_way = ""
	await get_tree().create_timer(0.3).timeout
	if is_inside_tree():
		_choose()


func _process(delta: float) -> void:
	_sizzle.volume_db = -14.0 if _way != "" else -80.0
	if _way != "":
		_heat += float(Kitchen.WAYS[_way]) * delta
		if home and _heat >= 1.15:
			_done()
	_bar.queue_redraw()


func _paint() -> void:
	var s := _bar.size
	_bar.draw_rect(Rect2(0, 12, s.x, 30), Color(0.10, 0.06, 0.05))
	for i in 60:
		_bar.draw_rect(Rect2(s.x * i / 60.0, 14, s.x / 60.0, 26), Color(0.55, 0.16, 0.20).lerp(Color(0.42, 0.23, 0.09), i / 35.0) if i < 35 else Color(0.42, 0.23, 0.09).lerp(Color(0.04, 0.03, 0.03), (i - 35) / 22.0))
	if _v.has("band"):
		var b: Array = _v["band"]
		_bar.draw_rect(Rect2(s.x * float(b[0]), 8, s.x * (float(b[1]) - float(b[0])), 38), GameHud.PAPER, false, 4.0)
	var x := clampf(_heat, 0, 1) * s.x
	_bar.draw_line(Vector2(x, 0), Vector2(x, 54), Color.WHITE, 5.0)
