class_name MarketScreen
extends PanelContainer
## Selling to Nervous Nigel: what it is, and what you say it is.

signal closed

var _list: VBoxContainer
var _pick := 0
var _v: Dictionary = {"goods": [], "claims": []}


func _ready() -> void:
	custom_minimum_size = Vector2(980, 0)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	add_child(_list)


func show_goods(v: Dictionary) -> void:
	_v = v
	if not (v["goods"] as Array).any(func(g: Array) -> bool: return g[0] == _pick):
		_pick = 0
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_text("What are you selling? He pays in parts." if not (v["goods"] as Array).is_empty() else "Your bag is empty. Nigel is relieved.")
	GameHud.heading(_list.get_child(0), 28)
	_text(v.get("news", ""))
	var row := HFlowContainer.new()
	_list.add_child(row)
	var value := 0
	for g: Array in v["goods"]:
		var part: Dictionary = World.ledger.part(g[0])
		if part.is_empty():
			continue
		if g[0] == _pick:
			value = g[1]
		var b := GameHud.button(row, "%s%s  (%d)" % [PartCatalog.part_name(part["kind"]), ", cooked" if part.has("cooked") else "", g[1]], func() -> void:
			_pick = g[0]
			show_goods(_v))
		b.toggle_mode = true
		GameHud.paper(b, Color(0.72, 0.55, 0.36))                               # cardboard price tags
		b.add_theme_font_override("font", GameHud.font("permanent-marker"))
		b.set_pressed_no_signal(g[0] == _pick)
	if _pick != 0:
		_text("What do you tell him about it?")
		for i in (v["claims"] as Array).size():
			var c: Array = v["claims"][i]
			GameHud.button(_list, "%s   %d%% he believes it, worth %d" % [c[0], c[1], roundi(value * float(c[2]))], func() -> void: Link.to_host("sell", {"part": _pick, "claim": i})).alignment = HORIZONTAL_ALIGNMENT_LEFT
	GameHud.button(_list, "Leave", func() -> void: closed.emit())
	reset_size()


func _text(t: String) -> void:
	var l := Label.new()
	l.text = t
	_list.add_child(l)
