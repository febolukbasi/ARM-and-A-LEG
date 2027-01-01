class_name BagScreen
extends PanelContainer
## The mirror: take your own parts off and sew others on. Left and right are the wrong way round, as in any mirror.

signal closed

const QUICK: Array = [["staples", "Staples", "Holds fairly well. You'll jump at magnets. Nerve -0.3."], ["tape", "Duct tape", "Holds, more or less. People look. Charm -0.3."], ["gum", "Chewing gum", "Mint. You keep thinking about it. Focus -0.3."], ["fork", "A fork", "It's in there. Don't lean on it. Grip -0.3."]]

var outside := false                                                 # no mirror here: quick repairs only
var _with := "staples"

var _list: VBoxContainer
var _chart: BodyChart
var _sewing: SewingScreen


func _ready() -> void:
	theme = GameHud.make_theme()
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 46)
	add_child(halves)
	_chart = BodyChart.new()
	halves.add_child(_chart)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 720
	halves.add_child(right)
	_list = VBoxContainer.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	right.add_child(_list)
	for l: Label in [_chart.title, _chart.about]:                                # what you're pointing at, under the bag
		_chart.remove_child(l)
		right.add_child(l)
	_chart.about.custom_minimum_size = Vector2(700, 84)
	_chart.can_pick = func(s: StringName) -> bool: return not outside and not FleshPoker.NEVER.has(s)
	_chart.namer = GameHud.nice if outside else in_mirror
	_chart.caption = func(s: StringName) -> String:
		var hold := roundi(float(World.ledger.part(_chart.body.part_in(s))["hold"]) * 100)
		return "" if hold >= 99 else "%d%%" % hold
	_chart.picked.connect(func(s: StringName) -> void:
		Sounds.squelch()
		Link.to_host("unpick", {"socket": s}))
	World.changed.connect(fill)
	fill()


static func in_mirror(socket: StringName) -> String:
	return GameHud.nice(StringName(String(socket).replace("_l", "_X").replace("_r", "_l").replace("_X", "_r"))) if String(socket).right(2) in ["_l", "_r"] else GameHud.nice(socket)


func fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var body := World.body(Link.me)
	var title := Label.new()
	_chart.show_body(body)
	GameHud.heading(title, 42)
	title.text = ("Your bag. You're %d%% yourself." if outside else "The mirror. You're %d%% yourself.") % roundi(body.original_share() * 100)
	_list.add_child(title)
	if outside:
		_text("No mirror and no needle out here. You can put things back in a hurry, though. What with?")
		var ways := HFlowContainer.new()
		_list.add_child(ways)
		for q: Array in QUICK:
			var b := GameHud.button(ways, q[1], func() -> void:
				_with = q[0]
				fill.call_deferred())
			b.toggle_mode = true
			b.set_pressed_no_signal(_with == q[0])
			b.tooltip_text = q[2]
		_text(QUICK[QUICK.map(func(q: Array) -> String: return q[0]).find(_with)][2])
	else:
		_text("Click a part to take it off. Everything is the other way round in here, so double-check before you cut.")
	_text("In your bag. Pick one, then where it goes. Wrong places work, badly." if not World.bag(Link.me).is_empty() else "Your bag is empty.")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.add_child(scroll)
	var bag := HFlowContainer.new()
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(bag)
	GameHud.bag_menus(bag, body, patch if outside else open_sewing, GameHud.nice if outside else in_mirror)
	GameHud.way_out(_list, "Close the bag" if outside else "Look away", func() -> void: closed.emit())


func patch(id: int, socket: StringName) -> void:
	Sounds.play("stitch", 0.6)
	Link.to_host("sew", {"part": id, "socket": socket, "fix": _with})


func _text(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 700                                             # without a width, one word per line and a panel as tall as a house
	_list.add_child(l)


func open_sewing(id: int, socket: StringName) -> void:
	if _sewing != null:
		_sewing.queue_free()
	_sewing = SewingScreen.new()
	_sewing.mirrored = true
	_sewing.theme = theme
	get_parent().add_child(_sewing)
	var body := World.body(Link.me)
	_sewing.open(id, socket, body.stat("steady"), body.can("two_hands"))
	_sewing.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_sewing.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sewing.grow_vertical = Control.GROW_DIRECTION_BOTH
	var done := func() -> void:
		_sewing.queue_free()
		_sewing = null
	_sewing.finished.connect(func(part: int, where: StringName, stitches: Array[Vector2]) -> void:
		Link.to_host("sew", {"part": part, "socket": where, "stitches": stitches})
		done.call())
	_sewing.cancelled.connect(done)


func _exit_tree() -> void:
	if _sewing != null:
		_sewing.queue_free()
