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

static var _kept: Dictionary = {}
var view: Dictionary = {}
var chosen: Array[StringName] = []
var card_pick := -1
var _root: Control
var _cards: Control
var _dusk: TextureRect
var _slab: HBoxContainer
var _chart: BodyChart
var _pot: HBoxContainer
var _plates_at: Control
var _plates: Dictionary = {}
var _did: Dictionary = {}
var _blaming := ""
var _fade: Tween
var _actions: VBoxContainer
var _status: Label
var _log: Label
var _between: VBoxContainer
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


## The button that closes a screen. Escape presses it too.
static func way_out(into: Node, text: String, pressed: Callable) -> Button:
	var b := button(into, text + "   [Esc]", pressed)
	b.add_to_group("way_out")
	return b


static func part_button(into: Node, kind: String, words: String, pressed: Callable) -> Button:
	return part_card(button(into, "", pressed), kind, words)


static func font(name_: String) -> Font:
	return _keep("res://assets/fonts/%s.ttf" % name_)


## Things drawn by hand must stay loaded, or they turn into white squares.
static func _keep(path: String) -> Resource:
	if not _kept.has(path):
		_kept[path] = load(path)
	return _kept[path]


const SHADER := "shader_type canvas_item;\nuniform float left_eye = 1.0;\nuniform float right_eye = 1.0;\nvoid fragment(){\n\tfloat l = 1.0 - smoothstep(0.30, 0.52, UV.x);\n\tfloat r = smoothstep(0.48, 0.70, UV.x);\n\tfloat both = 1.0 - max(left_eye, right_eye);\n\tCOLOR = vec4(0.03, 0.0, 0.005, max(max(l * (1.0 - left_eye), r * (1.0 - right_eye)), both) * 0.97);\n}"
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


static func picture(kind: String) -> Texture2D:
	return _keep("res://assets/ui/parts/%s.png" % kind)


static func flat(c: Color, pad := 12, round := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(round)
	s.set_content_margin_all(pad)
	s.content_margin_left = pad + 8
	s.content_margin_right = pad + 8
	return s


## Darkness at one edge of the screen, so words can lie on the picture without a box.
static func shade(into: Node, side: Side, how_far: float, strength := 0.85) -> TextureRect:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.025, 0.012, 0.02, strength))
	g.gradient.set_color(1, Color(0.025, 0.012, 0.02, 0.0))
	g.fill_from = [Vector2(0, 0), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)][side]
	g.fill_to = [Vector2(1, 0), Vector2(0, 1), Vector2(0, 0), Vector2(0, 0)][side]
	var t := TextureRect.new()
	t.texture = g
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	into.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	match side:
		SIDE_LEFT: t.anchor_right = how_far
		SIDE_TOP: t.anchor_bottom = how_far
		SIDE_RIGHT: t.anchor_left = 1.0 - how_far
		SIDE_BOTTOM: t.anchor_top = 1.0 - how_far
	return t


## The one thing on a screen you most likely want to press.
static func primary(b: Button) -> Button:
	for n: Array in [["normal", PINK], ["hover", PINK.lightened(0.25)], ["focus", PINK.lightened(0.25)], ["pressed", PINK.darkened(0.2)], ["disabled", Color(0.25, 0.18, 0.21, 0.85)]]:
		var s := flat(n[1], 14, 34)
		s.content_margin_left = 34
		s.content_margin_right = 34
		b.add_theme_stylebox_override(n[0], s)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color(0.14, 0.03, 0.07))
	b.add_theme_font_size_override("font_size", 28)
	return b


## Only words. A pink stitch appears beside the one you're pointing at.
static func bare(b: Button, size := 22) -> Button:
	var off := StyleBoxEmpty.new()
	off.set_content_margin_all(5)
	off.content_margin_left = 18
	var on := flat(Color(0, 0, 0, 0), 5, 0)
	on.border_width_left = 5
	on.border_color = PINK
	on.content_margin_left = 30
	on.content_margin_right = 0
	for n: String in ["normal", "disabled"]:
		b.add_theme_stylebox_override(n, off)
	for n: String in ["hover", "focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(n, on)
	for c: String in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(c, PINK)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	b.add_theme_constant_override("outline_size", 6)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


## A part you can pick up: its picture, its name, and what it's worth.
static func part_card(b: Button, kind: String, words: String) -> Button:
	b.icon = picture(kind)
	b.text = words
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(158, 208)
	b.add_theme_font_size_override("font_size", 18)
	return b


static func key_cap(into: Node, key: String) -> Label:
	var l := Label.new()
	l.text = key
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font("oswald"))
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_stylebox_override("normal", sheet(Color(0.90, 0.86, 0.76), 4))
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	l.custom_minimum_size.x = 34
	into.add_child(l)
	return l


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 23
	t.default_font = font("crimson-text")
	t.set_font("font", "Button", font("oswald"))
	t.set_font_size("font_size", "Button", 21)
	var panel := flat(Color(0.05, 0.03, 0.042, 0.95), 30, 6)
	panel.shadow_color = Color(0, 0, 0, 0.5)
	panel.shadow_size = 40
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("normal", "Button", flat(Color(1.0, 0.86, 0.88, 0.07), 10))
	t.set_stylebox("disabled", "Button", flat(Color(1.0, 0.86, 0.88, 0.025), 10))
	t.set_stylebox("pressed", "Button", flat(Color(PINK, 0.42), 10))
	t.set_stylebox("hover_pressed", "Button", flat(Color(PINK, 0.52), 10))
	for n: String in ["hover", "focus"]:
		var s := flat(Color(PINK, 0.20), 10)
		s.border_width_left = 4
		s.border_color = PINK
		t.set_stylebox(n, "Button", s)
	var field := flat(Color(0, 0, 0, 0.35), 10, 0)
	field.border_width_bottom = 2
	field.border_color = Color(PAPER, 0.5)
	t.set_stylebox("normal", "LineEdit", field)
	var lit := field.duplicate() as StyleBoxFlat
	lit.border_color = PINK
	t.set_stylebox("focus", "LineEdit", lit)
	t.set_stylebox("panel", "TooltipPanel", sheet())
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 20)
	t.set_stylebox("panel", "PopupMenu", flat(Color(0.07, 0.04, 0.055, 0.98), 14, 4))
	t.set_stylebox("hover", "PopupMenu", flat(Color(PINK, 0.3), 4))
	t.set_font_size("font_size", "PopupMenu", 22)
	t.set_constant("v_separation", "PopupMenu", 10)
	t.set_constant("h_separation", "HFlowContainer", 10)
	t.set_constant("v_separation", "HFlowContainer", 10)
	t.set_color("font_color", "Button", PAPER)
	t.set_color("font_disabled_color", "Button", Color(PAPER, 0.32))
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
	var shade_ := ShaderMaterial.new()
	shade_.shader = Shader.new()
	shade_.shader.code = SHADER
	_dark.material = shade_
	_root.add_child(_dark)
	shade(_root, SIDE_LEFT, 0.34, 0.9)
	shade(_root, SIDE_BOTTOM, 0.36)
	_dusk = shade(_root, SIDE_BOTTOM, 0.62, 1.0)
	shade(_root, SIDE_TOP, 0.17, 0.75)
	_plates_at = Control.new()
	_plates_at.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_plates_at.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_plates_at)
	_pot = HBoxContainer.new()
	_pot.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(_pot)
	_pot.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_pot.offset_top = 14
	_log = _label(Vector2.ZERO, 25, HORIZONTAL_ALIGNMENT_CENTER)
	_log.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_log.offset_top = 88
	_slab = HBoxContainer.new()
	_slab.add_theme_constant_override("separation", 12)
	_root.add_child(_slab)
	_slab.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_slab.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_slab.offset_top = 66
	_status = _label(Vector2.ZERO, 25, HORIZONTAL_ALIGNMENT_CENTER)
	_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_status.offset_top = -330
	_cards = Control.new()
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_cards)
	_cards.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_chart = BodyChart.new()
	_root.add_child(_chart)
	_chart.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_chart.position = Vector2(34, 1080 - BodyChart.AREA.y - 22)
	_chart.set_anchors_preset(Control.PRESET_BOTTOM_LEFT, true)
	_chart.can_pick = func(s: StringName) -> bool: return my_turn() and not FleshPoker.NEVER.has(s)
	_chart.caption = func(s: StringName) -> String: return str(value_of(_chart.body, s)) if my_turn() and not FleshPoker.NEVER.has(s) else ""
	_chart.picked.connect(func(s: StringName) -> void:
		if chosen.has(s):
			chosen.erase(s)
		else:
			chosen.append(s)
			Sounds.squelch()
		_fill_parts(World.body(Link.me))
		_fill_actions())
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 10)
	_root.add_child(_actions)
	_actions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_actions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_actions.offset_right = -44
	_actions.offset_bottom = -40
	_actions.custom_minimum_size.x = 360
	_between = VBoxContainer.new()
	_between.add_theme_constant_override("separation", 14)
	_between.alignment = BoxContainer.ALIGNMENT_END
	_root.add_child(_between)
	_between.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_between.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_between.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_between.offset_bottom = -44
	_between.custom_minimum_size.x = 860
	_rules = PanelContainer.new()
	_root.add_child(_rules)
	_rules.add_theme_stylebox_override("panel", sheet(Color(0.84, 0.78, 0.63), 44))
	_rules.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_rules.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rules.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	var text := Label.new()
	text.text = RULES
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 900
	text.add_theme_font_override("font", font("special-elite"))
	text.add_theme_font_size_override("font_size", 20)
	text.add_theme_color_override("font_color", INK)
	box.add_child(text)
	primary(button(box, "Fine", func() -> void: _rules.hide())).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rules.add_child(box)
	_rules.hide()
	var corner := HBoxContainer.new()
	_root.add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -36
	corner.offset_top = 20
	bare(button(corner, "Rules", func() -> void: _rules.visible = not _rules.visible))
	bare(button(corner, "Get up", func() -> void: leave.emit()))
	refresh()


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
	while _lines.size() > 2:
		_lines.pop_front()
	_log.text = "\n".join(_lines)
	_log.modulate.a = 1.0
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_interval(3.5 + 0.05 * line.length())
	_fade.tween_property(_log, "modulate:a", 0.0, 0.8)
	_fade.tween_callback(_lines.clear)


## The last thing somebody did, under their name.
func did(who: String, what: String) -> void:
	_did[who] = what
	_fill_plates()


func show_view(v: Dictionary) -> void:
	if view.get("phase", -1) != v["phase"]:
		_did.clear()
	_blaming = ""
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
	_fill_pot()
	_fill_plates()
	_status.text = _advice()


## What's going on and what you could do about it, in one line.
func _advice() -> String:
	if not playing() or not (view["people"] as Dictionary).has(Link.me) or view["people"][Link.me]["folded"]:
		return ""
	if not my_turn():
		return ""
	if view["phase"] == FleshPoker.Phase.ANTE:
		return "Everybody puts something in first. Click a part of yourself worth %d or more." % view["ante"]
	var owed: int = view.get("owed", 0)
	return "Put in %d more to stay, or fold and lose what's already in." % owed if owed > 0 else "Nobody's asking for more. Check, or click a part to raise."


func _fill_pot() -> void:
	_empty(_pot)
	_pot.visible = playing()
	if not playing():
		return
	var ids := World.ledger.parts_at("table:")
	for id in ids.slice(0, 14):
		var t := TextureRect.new()
		t.texture = picture(World.ledger.kind_of(id))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(56, 56)
		_pot.add_child(t)
	var l := Label.new()
	l.text = "  worth %d" % view["pot"] if not ids.is_empty() else "Nothing on the table yet"
	l.add_theme_font_override("font", font("limelight"))
	l.add_theme_font_size_override("font_size", 30)
	_pot.add_child(l)


## The table says where on the screen each head is.
func place_plate(who: String, at: Vector2, seen: bool) -> void:
	if not _plates.has(who):
		var b := button(_plates_at, "", _blame.bind(who))
		bare(b, 23)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		for n: String in ["normal", "disabled", "hover", "focus", "pressed"]:
			b.add_theme_stylebox_override(n, StyleBoxEmpty.new())
		b.add_theme_constant_override("outline_size", 10)
		_plates[who] = b
		_fill_plates()
	var plate: Button = _plates[who]
	plate.visible = seen
	plate.position = at - Vector2(plate.size.x * 0.5, plate.size.y)


func forget_plate(who: String) -> void:
	if _plates.has(who):
		(_plates[who] as Button).queue_free()
		_plates.erase(who)


func _blame(who: String) -> void:
	if _blaming == who:
		_blaming = ""
		action.emit({"do": "accuse", "who": who})
	else:
		_blaming = who
	_fill_plates()


func _fill_plates() -> void:
	for who: String in _plates:
		var b: Button = _plates[who]
		var p: Dictionary = (view.get("people", {}) as Dictionary).get(who, {})
		var can: bool = playing() and int(view.get("accusations", 0)) > 0 and not p.is_empty() and not p["folded"]
		var state: String = _did.get(who, "")
		if not playing() or p.is_empty():
			state = ""
		elif p["away"]:
			state = "left"
		elif p["folded"]:
			state = "folded"
		elif view["turn"] == who:
			state = "thinking..."
		elif p["all_in"]:
			state = "all in"
		if can and _blaming == who:
			state = "Call them a cheat? Click again.\nIf you're wrong, you pay them a part."
		b.text = World.person_name(who) + ("\n" + state if state != "" else "")
		b.disabled = not can
		b.focus_mode = Control.FOCUS_ALL if can else Control.FOCUS_NONE
		b.tooltip_text = "Seen them cheat? Click." if can else ""
		var ink := PINK if playing() and (view["turn"] == who or _blaming == who) else (Color(PAPER, 0.5) if state == "folded" else PAPER)
		b.add_theme_color_override("font_color", ink)
		b.add_theme_color_override("font_disabled_color", ink)
		b.reset_size()


func _fill_cards() -> void:
	_empty(_cards)
	_empty(_slab)
	if view.is_empty():
		return
	if playing():
		for c: int in view["slab"]:
			_slab.add_child(CardView.new(c, 150))
	if not (view["people"] as Dictionary).has(Link.me):
		return
	var me: Dictionary = view["people"][Link.me]
	if me["folded"] or not playing():
		return
	var mine: Array = me["cards"]
	for i in mine.size():
		var card := CardView.new(mine[i], 232)
		var off := i - (mine.size() - 1) * 0.5
		card.chosen = i == card_pick
		card.pivot_offset = card.size * Vector2(0.5, 1.0)
		card.rotation = off * 0.07
		card.position = Vector2(off * 148 - card.size.x * 0.5, -card.size.y - 14 + absf(off) * 8 - (34 if card.chosen else 0))
		if (me["shown"] as Array).has(mine[i]):
			card.note = "others see this"
		card.picked.connect(func() -> void:
			card_pick = -1 if card_pick == i else i
			refresh())
		_cards.add_child(card)


func _fill_parts(body: Body) -> void:
	if not my_turn():
		chosen.clear()
	_chart.chosen = chosen
	_chart.show_body(body)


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
	_empty(_actions)
	_actions.visible = playing() and (view["people"] as Dictionary).has(Link.me) and not view["people"][Link.me]["folded"]
	if not _actions.visible:
		return
	var rivals := -1
	for who: String in view["people"]:
		rivals += int(not view["people"][who]["folded"])
	var odds := Label.new()
	odds.text = "%d%%" % roundi(float(view.get("odds", 0)) * 100)
	odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	odds.add_theme_font_override("font", font("limelight"))
	odds.add_theme_font_size_override("font_size", 76)
	odds.add_theme_constant_override("line_spacing", -12)
	_actions.add_child(odds)
	var what := _small("%s, against %d random %s" % ["to win, exactly" if World.body(Link.me).has_kind("accountant_eye") else "to win, more or less", rivals, "hand" if rivals == 1 else "hands"])
	if float(view.get("odds", 0)) < 0.0:
		odds.text = "?"
		what.text = "You look at the odds. They're numbers. You liked them better when they were shapes."
	if view.has("glimpse"):
		what.text += "\nMarked cards you can see: " + view["glimpse"]
	var ante: bool = view["phase"] == FleshPoker.Phase.ANTE
	var owed: int = view.get("owed", 0)
	var sum := chosen_value()
	if my_turn():
		var need: int = view["ante"] if ante else owed
		var text := "Put it in (%d)" % sum if ante else ("Call (%d)" % sum if sum == owed else ("Raise to %d" % sum if sum > owed and owed > 0 else "Bet %d" % sum))
		if sum < need:
			text = "%d of %d" % [sum, need]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		if ante or owed > 0 or not chosen.is_empty():
			var bet := primary(button(_actions, text, func() -> void: action.emit({"do": "bet", "sockets": chosen.duplicate()})))
			bet.disabled = chosen.is_empty()
			_actions.add_child(row)
		else:
			primary(button(_actions, "Check", func() -> void: action.emit({"do": "check"})))
			_actions.add_child(row)
		if not ante:
			if owed == 0 and not chosen.is_empty():
				button(row, "Check", func() -> void: action.emit({"do": "check"})).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(row, "Fold", func() -> void: action.emit({"do": "fold"})).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		_small("%s is thinking." % World.person_name(view["turn"]))
	if int(view.get("tricks", 0)) > 0:
		if card_pick < 0:
			_small("Click one of your cards to swap it from your sleeve.")
		else:
			button(_actions, "Swap it from your sleeve.  %d%% you're caught" % roundi(float(view["risk"]) * 100), func() -> void: action.emit({"do": "swap", "card": card_pick}))
	if view.get("can_peek", false):
		button(_actions, "Peek at the next card (once a game)", func() -> void: action.emit({"do": "peek"}))


func _small(words: String) -> Label:
	var l := Label.new()
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 360
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 7)
	_actions.add_child(l)
	return l


func _fill_between(body: Body) -> void:
	_between.visible = not playing() and _sewing == null
	_dusk.visible = _between.visible                                       # words over a bright heap of limbs need a dark ground
	if not _between.visible:
		return
	_empty(_between)
	var title := Label.new()
	heading(title, 46)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "Flesh Poker" if view.is_empty() else ("You won. That's all yours now." if view["winner"] == Link.me else "%s takes the table." % World.person_name(view["winner"]))
	_between.add_child(title)
	var info := Label.new()
	var gone := body.missing()
	info.text = "You're %d%% yourself, and you get about by %s." % [roundi(body.original_share() * 100), {"walk": "walking", "hop": "hopping", "crawl": "crawling", "roll": "rolling"}[body.movement()]]
	if view.is_empty():
		info.text = "Three cards each, two shared. The best hand keeps every part on the table.\n" + info.text
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_constant_override("outline_size", 8)
	info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_between.add_child(info)
	var bag := World.bag(Link.me)
	if not bag.is_empty() and not gone.is_empty():
		info.text += " These are in your bag. Sew something on?"
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size.y = 218
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_between.add_child(scroll)
		var row := HBoxContainer.new()
		scroll.add_child(row)
		bag_menus(row, body, open_sewing, nice)
	elif not gone.is_empty():
		info.text += "\nNothing's gone for good. Win it back, or get up and swap for another one at Pawl's."
	var go := primary(button(_between, "Waiting for the others..." if _waiting else "Deal me in", func() -> void: deal_me_in.emit()))
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.disabled = _waiting


## One menu per part in the bag, listing the empty places it could go. Right places first.
static func bag_menus(into: Node, body: Body, chosen_one: Callable, namer: Callable) -> void:      # cooked things stay in the bag
	var gone := body.missing()
	for id in World.bag(Link.me).slice(0, 24):
		var part: Dictionary = World.ledger.part(id)
		var menu := MenuButton.new()
		menu.flat = false
		var what := PartCatalog.part_name(part["kind"])
		part_card(menu, part["kind"], ("Your own " + what.to_lower()) if part["owner"] == Link.me else (what if what.contains("'s") else "%s's %s" % [World.person_name(part["owner"]), what.to_lower()]))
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
