class_name TradeScreen
extends PanelContainer
## Captain Pawl's counter: something for something. You tick what you give and pick what you want.

signal closed

var _list: VBoxContainer
var _give: Dictionary = {}
var _want := 0
var _scrolled: Array[int] = [0, 0]
var _stock: Array = []


func _ready() -> void:
	custom_minimum_size = Vector2(1500, 860)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	add_child(_list)
	Link.from_host.connect(_on_host)
	World.changed.connect(fill)
	Link.to_host("trade")


func _on_host(kind: String, data: Dictionary) -> void:
	if kind == "shop":
		_stock = data["stock"]
		fill()


func fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var bag := World.bag(Link.me)
	for id: int in _give.keys():
		if not bag.has(id):
			_give.erase(id)
	if not _stock.any(func(s: Array) -> bool: return s[0] == _want):
		_want = 0
	_text("Pawl's Paws, Claws and Pawn", 42)
	GameHud.heading(_list.get_child(0), 42)
	var counters := HBoxContainer.new()
	counters.add_theme_constant_override("separation", 40)
	counters.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_child(counters)
	var shop := _counter(counters, "On the shelf. Pick one thing.", 0)
	var cost := 0
	for s: Array in _stock:
		var id: int = s[0]
		var part: Dictionary = World.ledger.part(id)
		if part.is_empty():
			continue
		if id == _want:
			cost = s[1]
		var b := GameHud.part_button(shop, part["kind"], "%s\nworth %d" % [PartCatalog.part_name(part["kind"]), s[1]], func() -> void:
			_want = id
			fill())
		b.toggle_mode = true
		b.set_pressed_no_signal(id == _want)
		b.tooltip_text = _about(part)
	var mine := _counter(counters, "From your bag. Put enough on the counter." if not bag.is_empty() else "Your bag is empty. The mirror in your flat can help with that.", 1)
	var sum := 0
	for id in bag:
		var part: Dictionary = World.ledger.part(id)
		var v := PartCatalog.value(part["kind"])
		if _give.has(id):
			sum += v
		var b := GameHud.part_button(mine, part["kind"], "%s\nworth %d" % [PartCatalog.part_name(part["kind"]), v], func() -> void:
			if _give.has(id):
				_give.erase(id)
			else:
				_give[id] = true
			fill())
		b.toggle_mode = true
		b.set_pressed_no_signal(_give.has(id))
		b.tooltip_text = _about(part)
	_text(_about(World.ledger.part(_want)) if _want != 0 else " ", 22)
	var deal := GameHud.button(_list, "Swap  (%d of %d)" % [sum, cost], func() -> void: Link.to_host("trade", {"take": _want, "give": _give.keys()}))
	GameHud.primary(deal).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	deal.disabled = _want == 0 or sum < cost
	GameHud.way_out(_list, "Leave", func() -> void: closed.emit())


func _counter(into: Node, words: String, which: int) -> HFlowContainer:
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(side)
	var l := Label.new()
	l.text = words
	side.add_child(l)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	scroll.set_deferred("scroll_vertical", _scrolled[which])                    # refilling shouldn't throw you back to the top
	scroll.get_v_scroll_bar().value_changed.connect(func(v: float) -> void: _scrolled[which] = int(v))
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(flow)
	return flow


func _about(part: Dictionary) -> String:
	var kind := PartCatalog.get_kind(part["kind"])
	return "%s's. %s %s" % [World.person_name(part["owner"]), kind["power"], kind["flaw"]]


func _text(t: String, size: int) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1400
	_list.add_child(l)
