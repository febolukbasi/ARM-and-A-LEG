class_name BagScreen
extends PanelContainer
## The mirror: take your own parts off and sew others on. Left and right are the wrong way round, as in any mirror.

signal closed

var _list: VBoxContainer
var _sewing: SewingScreen


func _ready() -> void:
	theme = GameHud.make_theme()
	custom_minimum_size = Vector2(980, 760)
	var scroll := ScrollContainer.new()
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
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
	title.add_theme_font_size_override("font_size", 30)
	title.text = "The mirror. You are %d%% yourself." % roundi(body.original_share() * 100)
	_list.add_child(title)
	_text("Everything is the other way round in here. Double-check before you cut.")
	_text("In your bag" if not World.bag(Link.me).is_empty() else "Your bag is empty.")
	var bag := HFlowContainer.new()
	_list.add_child(bag)
	GameHud.bag_menus(bag, body, open_sewing, in_mirror)
	_text("On you. Click to unpick it.")
	var on := HFlowContainer.new()
	_list.add_child(on)
	for socket: StringName in Body.SOCKETS:
		if body.part_in(socket) != 0 and not FleshPoker.NEVER.has(socket):
			var part: Dictionary = World.ledger.part(body.part_in(socket))
			var hold := roundi(float(part["hold"]) * 100)
			var b := GameHud.button(on, "%s%s" % [in_mirror(socket), "" if hold >= 99 else "  %d%%" % hold], func() -> void: Sounds.squelch(); Link.to_host("unpick", {"socket": socket}))
			b.tooltip_text = "%s's %s. %s" % [World.person_name(part["owner"]), PartCatalog.part_name(part["kind"]).to_lower(), PartCatalog.get_kind(part["kind"])["power"]]
	GameHud.button(_list, "Look away", func() -> void: closed.emit())


func _text(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
