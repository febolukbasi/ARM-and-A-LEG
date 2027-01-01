class_name BagScreen
extends PanelContainer
## The mirror: take your own parts off and sew others on. Left and right are the wrong way round, as in any mirror.

signal closed

const QUICK: Array = [["staples", "Staples", "Holds fairly well. You'll jump at magnets. Nerve -0.3."], ["tape", "Duct tape", "Holds, more or less. People look. Charm -0.3."], ["gum", "Chewing gum", "Mint. You keep thinking about it. Focus -0.3."], ["fork", "A fork", "It's in there. Don't lean on it. Grip -0.3."]]

var outside := false                                                 # no mirror here: quick repairs only
var _with := "staples"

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
	title.text = ("Your bag. You are %d%% yourself." if outside else "The mirror. You are %d%% yourself.") % roundi(body.original_share() * 100)
	_list.add_child(title)
	if outside:
		_text("No mirror and no needle out here. You can put things back in a hurry, though. What with?")
		var ways := HFlowContainer.new()
		_list.add_child(ways)
		for q: Array in QUICK:
			var b := GameHud.button(ways, ("> %s <" if _with == q[0] else "%s") % q[1], func() -> void:
				_with = q[0]
				fill.call_deferred())
			b.tooltip_text = q[2]
		_text(QUICK[QUICK.map(func(q: Array) -> String: return q[0]).find(_with)][2])
	else:
		_text("Everything is the other way round in here. Double-check before you cut.")
	_text("In your bag" if not World.bag(Link.me).is_empty() else "Your bag is empty.")
	var bag := HFlowContainer.new()
	_list.add_child(bag)
	GameHud.bag_menus(bag, body, patch if outside else open_sewing, GameHud.nice if outside else in_mirror)
	if outside:
		GameHud.button(_list, "Close the bag", func() -> void: closed.emit())
		return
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


func patch(id: int, socket: StringName) -> void:
	Sounds.play("stitch", 0.6)
	Link.to_host("sew", {"part": id, "socket": socket, "fix": _with})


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
