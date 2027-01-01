class_name DentistScreen
extends PanelContainer
## The Russian Dentist, from the front. Click a tooth to pull it; tap first if you like. Every number is the real chance.

signal closed

var _box := VBoxContainer.new()
var _tapping := false
var _v: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(1000, 0)
	_box.add_theme_constant_override("separation", 12)
	add_child(_box)
	Link.to_host("dentist", {})


func show_game(v: Dictionary) -> void:
	_v = v
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var head := _text("The Russian Dentist")
	GameHud.heading(head, 34)
	var g: Dictionary = v["game"]
	if g.is_empty():
		_text("One of its ten teeth is on a spring. Put something in, pull teeth, stop when you dare. Each tooth pulled makes the prize bigger. If it bites, it keeps what you put in." + ("\nFEVER NIGHT: every prize is worth half as much again." if v["hot"] else ""))
		_stakes()
		return
	var over: String = g["over"]
	_text({"": "In the mouth: worth %d.  Stop now and win parts worth %d on top.  One more tooth: %d." % [g["value"], g["prize"], g["next"]], "bitten": "SNAP. The mouth chews thoughtfully. It was tooth %d." % (int(g["bad"]) + 1), "won": "You take everything back out and count it. The bad one was tooth %d." % (int(g["bad"]) + 1)}[over])
	var jaw := HBoxContainer.new()
	jaw.alignment = BoxContainer.ALIGNMENT_CENTER
	jaw.add_theme_constant_override("separation", 5)
	_box.add_child(jaw)
	for i in (g["risks"] as Array).size():
		var r: float = g["risks"][i]
		var sound := ""
		for h: Array in g["heard"]:
			if h[0] == i:
				sound += "\nhollow" if h[1] else "\nsolid"
		var gone := r < 0.0
		var b := GameHud.button(jaw, "" if gone else "%d\n%.0f%%%s" % [i + 1, r * 100.0, sound], func() -> void: Link.to_host("dentist", {"do": "tap" if _tapping and int(g["taps"]) > 0 else "pull", "i": i}))
		b.custom_minimum_size = Vector2(90, 124 + 10 * absf(i - 4.5))
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var ivory := Color(0.92, 0.88, 0.74) if i % 3 else Color(0.86, 0.78, 0.56)
		GameHud.paper(b, Color(0.30, 0.07, 0.09) if gone else (Color(0.95, 0.35, 0.35) if over != "" and i == int(g["bad"]) else ivory))
		for style: String in ["normal", "hover", "focus", "pressed", "disabled"]:
			var s := b.get_theme_stylebox(style) as StyleBoxFlat
			s.corner_radius_bottom_left = 34
			s.corner_radius_bottom_right = 34
			if gone or over != "":
				s.bg_color = Color(0.22, 0.05, 0.07) if gone else (Color(0.95, 0.35, 0.35) if i == int(g["bad"]) else ivory)
		b.disabled = gone or over != ""
	if over == "":
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_box.add_child(row)
		var t := GameHud.button(row, "Little hammer (%d taps)" % g["taps"] if not _tapping else "Hammer in hand: click a tooth to tap it", func() -> void:
			_tapping = not _tapping
			show_game(_v))
		t.disabled = int(g["taps"]) <= 0
		if int(g["taps"]) <= 0:
			_tapping = false
		var stop := GameHud.button(row, "Take it out and collect", func() -> void: Link.to_host("dentist", {"do": "stop"}))
		stop.disabled = int(g["prize"]) <= 0
		_text("The spring tooth sounds hollow 80% of the time. A good tooth does it 30% of the time. The percentages already count that.")
	else:
		_tapping = false
		_stakes()


func _stakes() -> void:
	_text("What goes in?" if not (_v["stakes"] as Array).is_empty() else "You have nothing left that fits. The mouth looks sorry.")
	var row := HFlowContainer.new()
	_box.add_child(row)
	var body := World.body(Link.me)
	for s: StringName in _v["stakes"]:
		GameHud.part_button(row, body.kind_in(s), "%s\nworth %d" % [GameHud.nice(s).capitalize(), PartCatalog.value(body.kind_in(s))], func() -> void: Link.to_host("dentist", {"do": "stake", "socket": s}))
	GameHud.way_out(_box, "Walk away", func() -> void:
		Link.to_host("dentist", {"do": "leave"})
		closed.emit())


func _text(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 950
	_box.add_child(l)
	return l
