class_name TradeScreen
extends PanelContainer
## Captain Pawl's counter: something for something. You tick what you give and pick what you want.

signal closed

var _list: VBoxContainer
var _give: Dictionary = {}
var _want := 0
var _stock: Array = []


func _ready() -> void:
	custom_minimum_size = Vector2(1040, 720)
	var scroll := ScrollContainer.new()
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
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
	_text("PAWL'S PAWS, CLAWS AND PAWN", 28)
	_text("Pick one thing. Then put enough on the counter.", 20)
	var shop := HFlowContainer.new()
	_list.add_child(shop)
	var cost := 0
	for s: Array in _stock:
		var id: int = s[0]
		var part: Dictionary = World.ledger.part(id)
		if part.is_empty():
			continue
		if id == _want:
			cost = s[1]
		var b := GameHud.button(shop, "%s  (%d)" % [PartCatalog.part_name(part["kind"]), s[1]], func() -> void:
			_want = id
			fill())
		b.toggle_mode = true
		b.set_pressed_no_signal(id == _want)
		b.tooltip_text = _about(part)
	if _want != 0:
		_text(_about(World.ledger.part(_want)), 20)
	_text("Your bag" if not bag.is_empty() else "Your bag is empty. The mirror in your flat can help with that.", 20)
	var mine := HFlowContainer.new()
	_list.add_child(mine)
	var sum := 0
	for id in bag:
		var part: Dictionary = World.ledger.part(id)
		var v := PartCatalog.value(part["kind"])
		if _give.has(id):
			sum += v
		var b := GameHud.button(mine, "%s  (%d)" % [PartCatalog.part_name(part["kind"]), v], func() -> void:
			if _give.has(id):
				_give.erase(id)
			else:
				_give[id] = true
			fill())
		b.toggle_mode = true
		b.set_pressed_no_signal(_give.has(id))
		b.tooltip_text = _about(part)
	var deal := GameHud.button(_list, "Swap  (%d of %d)" % [sum, cost], func() -> void: Link.to_host("trade", {"take": _want, "give": _give.keys()}))
	deal.disabled = _want == 0 or sum < cost
	GameHud.button(_list, "Leave", func() -> void: closed.emit())


func _about(part: Dictionary) -> String:
	var kind := PartCatalog.get_kind(part["kind"])
	return "%s's. %s %s" % [World.person_name(part["owner"]), kind["power"], kind["flaw"]]


func _text(t: String, size: int) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)
