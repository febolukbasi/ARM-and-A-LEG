class_name GameHud
extends CanvasLayer
## Everything flat on the screen at the poker table: your cards, what you can bet, odds, and the time between hands.

signal action(data: Dictionary)
signal deal_me_in
signal sew(part: int, socket: StringName, stitches: Array[Vector2])
signal unpick(socket: StringName)
signal leave

const PINK := Color(1.0, 0.45, 0.62)
const PAPER := Color(0.93, 0.89, 0.78)
const RULES := "FLESH POKER\n\n1. Everybody gets three cards and puts in a body part worth at least 7. It comes off at once.\n2. Bet, call or fold. To stay in, match what the others have put in.\n3. Two shared cards go on the slab. Bet once more.\n4. Best five cards take every part on the table.\n\nHolding cards takes hands. With one hand, one of your cards shows. With none, two of them do.\nNo eyes, no reading people. No ears, no hearing them tap the table when they lie.\nCheat once per hand: swap a card from your sleeve. The risk shown is the real risk.\nThink somebody cheated? Accuse them. If you are wrong, you pay them a part.\n\nHands, best first: straight flush, four of a kind, full house, flush, straight, three of a kind, two pairs, a pair.\nCard order: 2 to 10, Butcher, Widow, Surgeon, Ace."

var view: Dictionary = {}
var chosen: Array[StringName] = []
var card_pick := -1
var _root: Control
var _cards: HBoxContainer
var _slab: HBoxContainer
var _parts: VBoxContainer
var _actions: VBoxContainer
var _status: Label
var _odds: Label
var _log: Label
var _parts_panel: PanelContainer
var _between: PanelContainer
var _between_list: VBoxContainer
var _sewing: SewingScreen
var _rules: PanelContainer
var _dark: ColorRect
var _lines: Array[String] = []
var _waiting := false


static func nice(socket: StringName) -> String:
	var s := String(socket)
	if s.ends_with("_l"):
		return "left " + s.trim_suffix("_l")
	if s.ends_with("_r"):
		return "right " + s.trim_suffix("_r")
	return s


static func button(into: Node, text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(pressed)
	into.add_child(b)
	return b


static func font(name_: String) -> Font:
	return load("res://assets/fonts/%s.ttf" % name_)


const INK := Color(0.15, 0.10, 0.08)


## A sheet of typed paper: evidence, order tickets, the journal.
static func sheet(colour := Color(0.86, 0.80, 0.66), pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colour
	s.set_corner_radius_all(1)
	s.set_content_margin_all(pad)
	s.border_color = colour.darkened(0.28)
	s.border_width_bottom = 3
	s.border_width_right = 1
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 7
	s.shadow_offset = Vector2(2, 4)
	return s


## Makes a button look like a piece of paper you could slam on a desk.
static func paper(b: Button, colour := Color(0.86, 0.80, 0.66)) -> void:
	b.add_theme_stylebox_override("normal", sheet(colour))
	b.add_theme_stylebox_override("hover", sheet(colour.lightened(0.35)))
	b.add_theme_stylebox_override("focus", sheet(colour.lightened(0.35)))
	b.add_theme_stylebox_override("pressed", sheet(Color(0.93, 0.62, 0.66)))
	b.add_theme_stylebox_override("disabled", sheet(colour.darkened(0.45)))
	b.add_theme_font_override("font", font("special-elite"))
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, INK)


static func heading(l: Label, size := 32) -> void:
	l.add_theme_font_override("font", font("limelight"))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", PINK)


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 22
	t.default_font = font("crimson-text")
	t.set_font("font", "Button", font("oswald"))
	t.set_font_size("font_size", "Button", 20)
	var box := func(c: Color, edge: Color, pad: int) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.border_color = edge
		s.set_border_width_all(2)
		s.set_corner_radius_all(3)
		s.shadow_color = Color(0, 0, 0, 0.35)
		s.shadow_size = 5
		s.set_content_margin_all(pad)
		return s
	t.set_stylebox("panel", "PanelContainer", box.call(Color(0.09, 0.07, 0.08, 0.90), Color(0.35, 0.18, 0.21), 18))
	t.set_stylebox("normal", "Button", box.call(Color(0.24, 0.10, 0.14), Color(0.55, 0.25, 0.33), 11))
	t.set_stylebox("hover", "Button", box.call(Color(0.42, 0.15, 0.23), PINK, 11))
	t.set_stylebox("pressed", "Button", box.call(Color(0.62, 0.22, 0.34), PINK, 11))
	t.set_stylebox("focus", "Button", box.call(Color(0, 0, 0, 0), Color.WHITE, 11))
	t.set_stylebox("disabled", "Button", box.call(Color(0.13, 0.11, 0.12), Color(0.24, 0.20, 0.21), 11))
	t.set_stylebox("normal", "LineEdit", box.call(Color(0.05, 0.04, 0.05), Color(0.45, 0.25, 0.3), 10))
	t.set_color("font_color", "Button", PAPER)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.45, 0.45))
	t.set_color("font_color", "Label", PAPER)
	return t


func _ready() -> void:
	_root = Control.new()
	_root.theme = make_theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_dark = ColorRect.new()
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := ShaderMaterial.new()
	shade.shader = Shader.new()
	shade.shader.code = "shader_type canvas_item;\nuniform float left_eye = 1.0;\nuniform float right_eye = 1.0;\nvoid fragment(){\n\tfloat l = 1.0 - smoothstep(0.30, 0.52, UV.x);\n\tfloat r = smoothstep(0.48, 0.70, UV.x);\n\tfloat both = 1.0 - max(left_eye, right_eye);\n\tCOLOR = vec4(0.03, 0.0, 0.005, max(max(l * (1.0 - left_eye), r * (1.0 - right_eye)), both) * 0.97);\n}"
	_dark.material = shade
	_root.add_child(_dark)
	_status = _label(Vector2(0, 18), 26, HORIZONTAL_ALIGNMENT_CENTER)
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_status.offset_top = 18
	_slab = HBoxContainer.new()
	_slab.add_theme_constant_override("separation", 14)
	_slab.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_slab.offset_top = 92
	_slab.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(_slab)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 14)
	_cards.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_cards.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cards.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cards.offset_bottom = -26
	_root.add_child(_cards)
	_parts_panel = _panel(Control.PRESET_LEFT_WIDE)
	_parts_panel.offset_right = 345
	_parts_panel.offset_top = 330
	_parts_panel.offset_left = 24
	_parts_panel.offset_bottom = -24
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_parts_panel.add_child(scroll)
	_parts = VBoxContainer.new()
	_parts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_parts)
	var right := _panel(Control.PRESET_BOTTOM_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.grow_vertical = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -24
	right.offset_bottom = -24
	right.custom_minimum_size.x = 370
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 9)
	right.add_child(_actions)
	_odds = Label.new()
	_odds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_odds.custom_minimum_size.x = 330
	_log = _label(Vector2(24, 20), 18, HORIZONTAL_ALIGNMENT_LEFT)
	_log.size.x = 520
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_between = _panel(Control.PRESET_CENTER)
	_between.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_between.grow_vertical = Control.GROW_DIRECTION_BOTH
	_between_list = VBoxContainer.new()
	_between_list.add_theme_constant_override("separation", 10)
	_between_list.custom_minimum_size.x = 760
	_between.add_child(_between_list)
	_rules = _panel(Control.PRESET_CENTER)
	_rules.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rules.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	var text := Label.new()
	text.text = RULES
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 900
	box.add_child(text)
	button(box, "Fine", func() -> void: _rules.hide())
	_rules.add_child(box)
	_rules.hide()
	var corner := HBoxContainer.new()
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -24
	corner.offset_top = 20
	_root.add_child(corner)
	button(corner, "Rules", func() -> void: _rules.visible = not _rules.visible)
	button(corner, "Leave", func() -> void: leave.emit())
	refresh()


func _panel(preset: Control.LayoutPreset) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(preset)
	_root.add_child(p)
	return p


func _label(at: Vector2, size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.position = at
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	return l


func tell_player(line: String) -> void:
	_lines.append(line)
	while _lines.size() > 6:
		_lines.pop_front()
	_log.text = "\n".join(_lines)


func show_view(v: Dictionary) -> void:
	view = v
	_waiting = false
	card_pick = -1
	refresh()


func waiting(yes: bool) -> void:
	_waiting = yes
	refresh()


func playing() -> bool:
	return not view.is_empty() and view["phase"] != FleshPoker.Phase.DONE


func my_turn() -> bool:
	return playing() and view["turn"] == Link.me


func refresh() -> void:
	var body := World.body(Link.me)
	var mat := _dark.material as ShaderMaterial
	mat.set_shader_parameter("left_eye", 1.0 if body.sees(&"eye_l") else 0.0)
	mat.set_shader_parameter("right_eye", 1.0 if body.sees(&"eye_r") else 0.0)
	_dark.visible = not body.sees(&"eye_l") or not body.sees(&"eye_r")
	_fill_cards()
	_fill_parts(body)
	_fill_actions()
	_fill_between(body)
	if not playing():
		_status.text = ""
	elif my_turn():
		_status.text = "Your turn.  On the table: %d" % view["pot"]
	else:
		_status.text = "%s is thinking.  On the table: %d" % [World.person_name(view["turn"]), view["pot"]]


func _fill_cards() -> void:
	_empty(_cards)
	_empty(_slab)
	if view.is_empty():
		return
	for c: int in view["slab"]:
		_slab.add_child(CardView.new(c, 150))
	if not (view["people"] as Dictionary).has(Link.me):
		return
	var me: Dictionary = view["people"][Link.me]
	if me["folded"] or not playing():
		return
	var mine: Array = me["cards"]
	for i in mine.size():
		var card := CardView.new(mine[i], 215)
		card.chosen = i == card_pick
		if (me["shown"] as Array).has(mine[i]):
			card.note = "others see this"
		card.picked.connect(func() -> void:
			card_pick = -1 if card_pick == i else i
			refresh())
		_cards.add_child(card)


func _fill_parts(body: Body) -> void:
	_empty(_parts)
	_parts_panel.visible = my_turn()
	if not my_turn():
		chosen.clear()
		return
	var title := Label.new()
	title.text = "What will you put in?"
	_parts.add_child(title)
	for socket: StringName in Body.SOCKETS:
		if body.part_in(socket) == 0 or FleshPoker.NEVER.has(socket):
			continue
		var kind := PartCatalog.get_kind(body.kind_in(socket))
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = chosen.has(socket)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%d   %s%s" % [value_of(body, socket), nice(socket), "" if (body.kind_in(socket)).begins_with("plain_") else "  (%s)" % kind["name"]]
		b.tooltip_text = "%s\n%s\n%s" % [kind["power"], kind["flaw"], kind["memory"]]
		b.clip_text = true
		b.toggled.connect(func(on: bool) -> void:
			chosen.erase(socket)
			if on:
				chosen.append(socket)
			_fill_actions())
		_parts.add_child(b)


## An arm is worth its hand as well, unless the hand is already counted.
func value_of(body: Body, socket: StringName) -> int:
	var sum := PartCatalog.value(body.kind_in(socket))
	for end: StringName in Body.CARRIED_BY:
		if Body.CARRIED_BY[end] == socket and not chosen.has(end):
			sum += PartCatalog.value(body.kind_in(end))
	return sum


func chosen_value() -> int:
	var sum := 0
	for s in chosen:
		sum += value_of(World.body(Link.me), s)
	return sum


func _fill_actions() -> void:
	if _odds.get_parent() != null:
		_odds.get_parent().remove_child(_odds)
	_empty(_actions)
	(_actions.get_parent() as Control).visible = playing() and (view["people"] as Dictionary).has(Link.me) and not view["people"][Link.me]["folded"]
	if not (_actions.get_parent() as Control).visible:
		return
	_actions.add_child(_odds)
	var rivals := -1
	for who: String in view["people"]:
		rivals += int(not view["people"][who]["folded"])
	_odds.text = "Chance to win against random cards: %s%d%%, with %d against you" % ["" if World.body(Link.me).has_kind("accountant_eye") else "about ", roundi(float(view.get("odds", 0)) * 100), rivals]
	if float(view.get("odds", 0)) < 0.0:
		_odds.text = "You look at the odds. They're numbers. You liked them better when they were shapes."
	if view.has("glimpse"):
		_odds.text += "\nMarked cards you can see: " + view["glimpse"]
	var ante: bool = view["phase"] == FleshPoker.Phase.ANTE
	var owed: int = view.get("owed", 0)
	var sum := chosen_value()
	if my_turn():
		var need: int = view["ante"] if ante else owed
		var text := "Put in %d" % sum if ante else ("Call with %d" % sum if sum == owed else ("Raise to %d" % sum if sum > owed and owed > 0 else "Bet %d" % sum))
		if sum < need:
			text = "Pick parts worth %d (now %d)" % [need, sum]
		var bet := button(_actions, text, func() -> void: action.emit({"do": "bet", "sockets": chosen.duplicate()}))
		bet.disabled = chosen.is_empty()
		if not ante and owed == 0:
			button(_actions, "Check", func() -> void: action.emit({"do": "check"}))
		if not ante:
			button(_actions, "Fold", func() -> void: action.emit({"do": "fold"}))
	if int(view.get("tricks", 0)) > 0:
		var cheat := button(_actions, "Cheat: swap a card (%d%% chance you're caught)" % roundi(float(view["risk"]) * 100), func() -> void: action.emit({"do": "swap", "card": card_pick}))
		cheat.disabled = card_pick < 0
		cheat.tooltip_text = "Click one of your cards first."
		cheat.add_theme_font_size_override("font_size", 17)
	if view.get("can_peek", false):
		button(_actions, "Peek at the next card (once a game)", func() -> void: action.emit({"do": "peek"})).add_theme_font_size_override("font_size", 17)
	if int(view.get("accusations", 0)) > 0:
		for who: String in view["order"]:
			if who != Link.me and not view["people"][who]["folded"]:
				button(_actions, "Accuse %s" % World.person_name(who), func() -> void: action.emit({"do": "accuse", "who": who})).add_theme_font_size_override("font_size", 17)


func _fill_between(body: Body) -> void:
	_between.visible = not playing() and _sewing == null
	if not _between.visible:
		return
	_empty(_between_list)
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 30)
	title.text = "Take a seat." if view.is_empty() else ("You won. That's all yours now." if view["winner"] == Link.me else "%s takes the table." % World.person_name(view["winner"]))
	_between_list.add_child(title)
	var info := Label.new()
	var gone := body.missing()
	info.text = "You are %d%% yourself. You get about by: %s." % [roundi(body.original_share() * 100), {"walk": "walking", "hop": "hopping", "crawl": "crawling", "roll": "rolling"}[body.movement()]]
	if not gone.is_empty():
		info.text += "\nMissing: " + ", ".join(gone.map(nice))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_between_list.add_child(info)
	var bag := World.bag(Link.me)
	if not bag.is_empty() and not gone.is_empty():
		var l := Label.new()
		l.text = "In your bag. Pick one, then where it goes. Wrong places work, badly."
		_between_list.add_child(l)
		var grid := HFlowContainer.new()
		_between_list.add_child(grid)
		bag_menus(grid, body, open_sewing, nice)
	var go := button(_between_list, "Waiting for the others..." if _waiting else "Deal me in", func() -> void: deal_me_in.emit())
	go.disabled = _waiting
	go.add_theme_font_size_override("font_size", 28)


## One menu per part in the bag, listing the empty places it could go. Right places first.
static func bag_menus(into: Node, body: Body, chosen_one: Callable, namer: Callable) -> void:      # cooked things stay in the bag
	var gone := body.missing()
	for id in World.bag(Link.me).slice(0, 24):
		var part: Dictionary = World.ledger.part(id)
		var menu := MenuButton.new()
		menu.flat = false
		menu.text = "%s's %s" % [World.person_name(part["owner"]), PartCatalog.part_name(part["kind"]).to_lower()]
		menu.disabled = gone.is_empty()
		var kind := PartCatalog.get_kind(part["kind"])
		menu.tooltip_text = "%s\n%s\n%s" % [kind["power"], kind["flaw"], kind["memory"]]
		var spots := gone.duplicate()
		spots.sort_custom(func(a: StringName, b: StringName) -> bool: return int(Body.SOCKETS[a] == kind["slot"]) > int(Body.SOCKETS[b] == kind["slot"]))
		for s: StringName in spots:
			menu.get_popup().add_item(namer.call(s) + ("" if Body.SOCKETS[s] == kind["slot"] else "   (that's wrong, but fine)"))
		menu.get_popup().index_pressed.connect(func(i: int) -> void: chosen_one.call(id, spots[i]))
		into.add_child(menu)


func open_sewing(id: int, socket: StringName) -> void:
	_sewing = SewingScreen.new()
	_root.add_child(_sewing)
	var body := World.body(Link.me)
	_sewing.open(id, socket, body.stat("steady"), body.can("two_hands"))
	_sewing.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_sewing.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sewing.grow_vertical = Control.GROW_DIRECTION_BOTH
	_sewing.finished.connect(func(part: int, where: StringName, stitches: Array[Vector2]) -> void:
		sew.emit(part, where, stitches)
		close_sewing())
	_sewing.cancelled.connect(close_sewing)
	refresh()


func close_sewing() -> void:
	if _sewing != null:
		_sewing.queue_free()
		_sewing = null
	refresh()


func _empty(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
