class_name GameScreen
extends PanelContainer
## All the smaller gambling games, from the chair: the rules, a picture of the state of things, and buttons with the true odds.

signal closed

const INK := Color(0.16, 0.10, 0.09)
const RED := Color(0.72, 0.10, 0.14)
const BONE := Color(0.90, 0.85, 0.72)

var _box := VBoxContainer.new()
var _pic := Control.new()
var _d: Dictionary = {}
var _p: Dictionary = {}
var _t := 99.0                                                       # seconds since the last change, for the moving pictures
var _wait := 0.0                                                     # how long the picture plays before the words come
var _told := true
var _aim := -9.0                                                     # curling: chosen direction, or -9
var _clock := 0.0
var _which := -1                                                     # the Long Bet: what you are betting on


func _ready() -> void:
	custom_minimum_size = Vector2(1060, 0)
	_box.add_theme_constant_override("separation", 10)
	add_child(_box)
	_pic.custom_minimum_size = Vector2(1000, 300)
	_pic.clip_contents = true
	_pic.draw.connect(_paint)
	_pic.gui_input.connect(_click)


func _exit_tree() -> void:
	if not _pic.is_inside_tree():
		_pic.queue_free()


func show_game(d: Dictionary) -> void:
	var was := _p
	_d = d
	_p = (d["view"] as Dictionary).get("pic", {})
	_t = 0.0
	_wait = 0.0
	match _p.get("kind", ""):
		"curling":
			if (_p["path"] as Array).size() > 1 and _p["path"] != was.get("path", []):
				_wait = (_p["path"] as Array).size() / 15.0 * 0.5
		"finger":
			if int(_p["spins"]) != int(was.get("spins", 0)) and int(_p["spins"]) > 0:
				_wait = 2.6
				Sounds.play("card", 0.7)
		"rats":
			if not (_p["bars"] as Array).is_empty() and (was.get("bars", []) as Array).is_empty():
				_wait = 6.0
	_told = false
	_fill(_wait <= 0.0)


func _fill(told: bool) -> void:
	_told = told
	if _pic.get_parent() != null:
		_box.remove_child(_pic)
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	GameHud.heading(_text(_d["title"]), 34)
	var v: Dictionary = _d["view"]
	if _d["game"] == "long":
		_long()
		return
	if v.is_empty():
		_text(_d["rules"] + ("\nFEVER NIGHT: every prize is worth half as much again." if _d["hot"] else ""))
		_stakes()
		return
	if _p.get("sew", false):
		_text("%s\nRound %d. He'll be somewhere between %d%% and %d%% neat." % [v["said"], _p["round"], roundi(_p["span"][0] * 100), roundi(_p["span"][1] * 100)])
		var s := SewingScreen.new()
		_box.add_child(s)
		var body := World.body(Link.me)
		s.open(_d["part"], &"hand_l", body.stat("steady"), body.part_in(&"hand_l") != 0 and body.part_in(&"hand_r") != 0)
		s.finished.connect(func(_i: int, _w: StringName, stitches: Array[Vector2]) -> void: _send({"do": "sew", "stitches": stitches}))
		s.cancelled.connect(func() -> void: _send({"do": "sew", "stitches": []}))
		return
	_box.add_child(_pic)
	if not told:
		return
	_text(v["said"])
	if v["over"] == "":
		_text("You put in something worth %d. Winning pays %d more." % [v["value"], v["prize"]] if int(v["prize"]) > 0 else "You put in something worth %d." % v["value"], 18)
		for m: Array in v["moves"]:
			if m[0] != "":
				var b := GameHud.button(_box, m[0], func() -> void: _send(m[1]))
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		_stakes()


func _send(d: Dictionary) -> void:
	var out := d.duplicate()
	out["game"] = _d["game"]
	Link.to_host("game", out)


func _stakes() -> void:
	var list: Array = _d["stakes"]
	_text("What are you putting in?" if not list.is_empty() else "You have nothing left that they'd take. They're very nice about it.")
	var row := HFlowContainer.new()
	_box.add_child(row)
	for s: Array in list:
		GameHud.button(row, "%s  (%d)" % [s[1], PartCatalog.value(World.ledger.kind_of(s[0]))], func() -> void:
			if _d["game"] == "long":
				_send({"do": "bet", "part": s[0], "i": _which})
			else:
				_send({"do": "stake", "part": s[0]}))
	_leave()


func _leave() -> void:
	GameHud.button(_box, "Walk away", func() -> void:
		_send({"do": "leave"})
		closed.emit())


func _long() -> void:
	_text(_d["rules"])
	var n := int(_d["bet"])
	if n > 0:
		_text("Your slip says: %s.\nHeld: one %s.\n\"%s\"" % [_d["offers"][n - 1][0], (_d["held"] as String).to_lower(), _d["offers"][n - 1][1]])
		_leave()
		return
	for i in (_d["offers"] as Array).size():
		var b := GameHud.button(_box, _d["offers"][i][0], func() -> void:
			_which = i
			_fill(true))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.set_pressed_no_signal(i == _which)
	if _which >= 0:
		_text("\"%s\"" % _d["offers"][_which][1])
		_stakes()
	else:
		_leave()


func _text(t: String, size := 23) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1000
	_box.add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	_clock += delta
	_pic.queue_redraw()
	if not _told and _t >= _wait:
		_fill(true)


# ---------------------------------------------------------------- pictures

func _needle(speed: float) -> float:
	return sin(_clock * speed)


func _click(event: InputEvent) -> void:
	var c := event as InputEventMouseButton
	if c != null and c.pressed and c.button_index == MOUSE_BUTTON_LEFT:
		aim_or_throw()


func aim_or_throw() -> void:
	if _p.get("kind", "") != "curling" or not _told or _d["view"]["over"] != "":
		return
	if _aim < -1.0:
		_aim = _needle(2.1)
		_clock = 0.0
		Sounds.play("card", 1.3, -8)
	else:
		_send({"do": "throw", "aim": _aim, "power": absf(_needle(1.5))})
		_aim = -9.0
		Sounds.play("step_1", 0.6)


func _word(at: Vector2, t: String, size := 22, colour := INK, middle := true) -> void:
	var f := GameHud.font("crimson-text")
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_pic.draw_string(f, at - Vector2(w * 0.5 if middle else 0.0, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


func _paint() -> void:
	var s := _pic.size
	match _p.get("kind", ""):
		"autopsy": _paint_autopsy(s)
		"curling": _paint_ice(s)
		"finger": _paint_finger(s)
		"rats": _paint_rats(s)
		"blink": _paint_eyes(s)
		"surgery":
			_pic.draw_rect(Rect2(Vector2.ZERO, s), Color(0.62, 0.74, 0.68))
			for i in 2:
				var q := float(_p[["mine", "his"][i]])
				_word(Vector2(s.x * (0.28 + 0.44 * i), s.y * 0.25), ["Your needlework", "His needlework"][i], 26)
				_pic.draw_rect(Rect2(s.x * (0.12 + 0.44 * i), s.y * 0.40, s.x * 0.32, 54), BONE)
				_pic.draw_rect(Rect2(s.x * (0.12 + 0.44 * i), s.y * 0.40, s.x * 0.32 * clampf(q * minf(_t * 1.2, 1.0), 0, 1), 54), RED)
				_word(Vector2(s.x * (0.28 + 0.44 * i), s.y * 0.75), "%d%%" % roundi(q * 100), 34)


const ORGAN: Array[String] = ["heart", "lungs", "liver", "stomach", "kidney"]
const ORGAN_AT: Array[Vector2] = [Vector2(0.56, 0.30), Vector2(0.40, 0.34), Vector2(0.42, 0.56), Vector2(0.58, 0.58), Vector2(0.50, 0.78)]
const ORGAN_TINT: Array[Color] = [Color(0.72, 0.10, 0.14), Color(0.86, 0.50, 0.52), Color(0.46, 0.16, 0.12), Color(0.86, 0.64, 0.42), Color(0.58, 0.20, 0.22)]


func _paint_autopsy(s: Vector2) -> void:
	_pic.draw_rect(Rect2(Vector2.ZERO, s), Color(0.20, 0.30, 0.27))
	for side in 2:
		var w := s.x * 0.34
		var o := Vector2(s.x * (0.06 + 0.54 * side), 8)
		var h := s.y - 16
		var body := PackedVector2Array()
		for p: Vector2 in [Vector2(0.42, 0), Vector2(0.58, 0), Vector2(0.60, 0.10), Vector2(0.84, 0.16), Vector2(0.92, 0.40), Vector2(0.76, 0.40), Vector2(0.72, 0.70), Vector2(0.78, 1.0), Vector2(0.22, 1.0), Vector2(0.28, 0.70), Vector2(0.24, 0.40), Vector2(0.08, 0.40), Vector2(0.16, 0.16), Vector2(0.40, 0.10)]:
			body.append(o + p * Vector2(w, h))
		_pic.draw_colored_polygon(body, Color(0.86, 0.66, 0.56) if side == 0 else Color(0.66, 0.60, 0.58))
		var organs: Array = _p[["mine", "his"][side]]
		for i in 5:
			var at := o + ORGAN_AT[i] * Vector2(w, h)
			if organs.is_empty():
				_word(at + Vector2(0, 10), "?", 34, Color(0.25, 0.12, 0.12))
			elif organs[i]:
				_pic.draw_arc(at, 20, 0, TAU, 24, Color(0.25, 0.06, 0.08), 3, true)
				_word(at + Vector2(0, 6), "gone", 15, Color(0.35, 0.05, 0.08))
			else:
				_pic.draw_circle(at, 23 + 2.0 * sin(_clock * 4.0 + i), ORGAN_TINT[i])
				_word(at + Vector2(0, 5), ORGAN[i], 14, Color(1, 0.95, 0.9))
		for k in int(_p["lives"][side]):
			_pic.draw_circle(Vector2(s.x * (0.45 + 0.10 * side), 40 + k * 34), 12, RED)
	if int(_p["claim"]) > 0:
		_word(Vector2(s.x * 0.5, s.y * 0.52), str(int(_p["claim"])), 84, BONE)
		_word(Vector2(s.x * 0.5, s.y * 0.66), "missing, %s" % ("you said" if _p["by"] == "you" else "Vince said"), 20, BONE)
	for k in 2:                                                              # his ears, on the table opposite
		var at := Vector2(s.x * 0.47 + k * s.x * 0.06, s.y * 0.88 + (4.0 * sin(_clock * 40.0) if _p["twitch"] and fmod(_clock, 1.2) < 0.35 else 0.0))
		_pic.draw_circle(at, 15, Color(0.80, 0.58, 0.50))
		_pic.draw_arc(at, 8, -1.5, 2.2, 14, Color(0.50, 0.26, 0.24), 3, true)


func _paint_ice(s: Vector2) -> void:
	# the strip lies on its side: thrown from the left
	_pic.draw_rect(Rect2(Vector2.ZERO, s), Color(0.60, 0.72, 0.76))
	for i in 26:
		var a := Vector2(fposmod(i * 197.3, s.x), fposmod(i * 83.1, s.y))
		_pic.draw_line(a, a + Vector2(60 + i * 3, 8 * sin(i)), Color(0.78, 0.87, 0.90, 0.5), 2, true)
	var k := s.x / 2.15
	var spot := func(p: Vector2) -> Vector2: return Vector2(30 + p.y * k, s.y * 0.5 + p.x * k)
	var b: Vector2 = spot.call(KneecapCurling.BUTTON)
	for r: Array in [[0.24, Color(0.72, 0.22, 0.22, 0.75)], [0.17, Color(0.90, 0.90, 0.88)], [0.10, Color(0.26, 0.36, 0.56)], [0.03, Color(0.95, 0.9, 0.8)]]:
		_pic.draw_circle(b, r[0] * k, r[1])
	var path: Array = _p["path"]
	var stones: Array = path[clampi(int(_t * 30.0), 0, path.size() - 1)] if not path.is_empty() else []
	for st: Array in stones:
		var at: Vector2 = spot.call(st[0])
		_pic.draw_circle(at + Vector2(2, 4), KneecapCurling.R * k, Color(0, 0, 0, 0.25))
		_pic.draw_circle(at, KneecapCurling.R * k, BONE if st[1] else Color(0.66, 0.40, 0.42))
		_pic.draw_arc(at, KneecapCurling.R * k * 0.6, 0.6, 3.4, 12, Color(0.55, 0.40, 0.34), 2, true)
	if not _told or _d["view"]["over"] != "":
		return
	var a := (_aim if _aim >= -1.0 else _needle(2.1)) * 0.22
	var far := KneecapCurling.LONG * (absf(_needle(1.5)) if _aim >= -1.0 else 0.35)
	_pic.draw_line(spot.call(Vector2.ZERO), spot.call(Vector2(sin(a), cos(a)) * far), RED, 5, true)
	_word(Vector2(s.x * 0.5, s.y - 14), "Click: which way" if _aim < -1.0 else "Click: how far", 24)


func _paint_finger(s: Vector2) -> void:
	_pic.draw_rect(Rect2(Vector2.ZERO, s), Color(0.13, 0.20, 0.15))
	var c := s * 0.5
	_pic.draw_circle(c, 105, Color(0.30, 0.10, 0.12))
	_pic.draw_arc(c, 105, 0, TAU, 60, Color(0.72, 0.56, 0.24), 4, true)
	var hit := int(_p["pointed"])
	for i in 5:
		var a := PI * 0.5 + TAU * i / 5.0
		var at := c + Vector2(cos(a) * 300, sin(a) * 118)
		var on: bool = _p["inside"][i] or (i == hit and not _told)
		_word(at, _p["names"][i], 24, BONE if on else Color(0.45, 0.42, 0.36))
		_word(at + Vector2(0, 24), "%d%%" % roundi(float(_p["risk"][i]) * 100) if on and _told else ("" if on else "out"), 20, Color(0.95, 0.55, 0.50))
	var goal := PI * 0.5 + TAU * maxi(hit, 0) / 5.0
	var turn := goal
	if hit < 0:
		turn = _clock * 0.3
	elif not _told:
		turn = goal + TAU * 5.0 * (1.0 - minf(_t / 2.5, 1.0)) ** 2.4
	var v := Vector2(cos(turn), sin(turn))
	var n := v.orthogonal()
	var skin := Color(0.90, 0.68, 0.58)
	_pic.draw_line(c - v * 62, c + v * 52, skin.darkened(0.15), 34, true)
	_pic.draw_circle(c + v * 54, 17, skin)
	_pic.draw_line(c - v * 58, c + v * 52, skin, 28, true)
	_pic.draw_colored_polygon(PackedVector2Array([c + v * 66 + n * 8, c + v * 44 + n * 10, c + v * 44 - n * 10, c + v * 66 - n * 8]), Color(0.86, 0.20, 0.30))
	_pic.draw_circle(c - v * 66, 17, Color(0.60, 0.06, 0.08))
	_pic.draw_circle(c - v * 68, 7, BONE)
	for k: float in [-6.0, 14.0]:
		_pic.draw_line(c + v * k + n * 11, c + v * k - n * 11, skin.darkened(0.3), 2, true)


func _paint_rats(s: Vector2) -> void:
	_pic.draw_rect(Rect2(Vector2.ZERO, s), Color(0.16, 0.03, 0.06))
	for i in 24:
		_pic.draw_line(Vector2(i * s.x / 23.0, 0), Vector2(i * s.x / 23.0 + 6 * sin(i), s.y * 0.30), Color(0.44, 0.06, 0.10), 20, true)
	_pic.draw_rect(Rect2(0, s.y * 0.80, s.x, s.y * 0.20), Color(0.34, 0.20, 0.10))
	var bars: Array = _p["bars"]
	var beat := clampf(_t / _wait * 8.0, 0.0, 7.999) if _wait > 0.0 and not _told else 7.999
	for i in 5:
		var x := s.x * (0.12 + 0.19 * i)
		var loud := 0.0
		if not bars.is_empty():
			var k := int(beat)
			loud = lerpf(0.0 if k == 0 else bars[i][k - 1], bars[i][k], beat - k)
		var open := 0.5 + 0.5 * sin(_clock * 11.0 + i * 2.0) if not bars.is_empty() and not _told else 0.1
		var y := s.y * 0.78
		_pic.draw_circle(Vector2(x, s.y * 0.60), 78, Color(1.0, 0.85, 0.5, 0.10 + 0.25 * loud))
		_pic.draw_arc(Vector2(x + 24, y - 6), 26, -0.4, 2.6, 16, Color(0.78, 0.52, 0.52), 5, true)
		var fur: Color = [Color(0.56, 0.50, 0.46), Color(0.34, 0.28, 0.26), Color(0.16, 0.14, 0.16), Color(0.72, 0.66, 0.60), Color(0.50, 0.36, 0.24)][i]
		_pic.draw_colored_polygon(PackedVector2Array([Vector2(x - 30 - 6 * (i % 3), y), Vector2(x - 16, y - 62), Vector2(x + 16, y - 62), Vector2(x + 30 + 6 * (i % 3), y)]), fur)
		var head := Vector2(x, y - 74 - open * 5)
		for e: float in [-1.0, 1.0]:
			_pic.draw_circle(head + Vector2(e * 18, -16), 11, Color(0.78, 0.52, 0.52))
			_pic.draw_line(head + Vector2(e * 6, 6), head + Vector2(e * 34, 2 + e * 3), Color(0.9, 0.9, 0.85, 0.7), 1, true)
		_pic.draw_circle(head, 21, fur)
		_pic.draw_circle(head + Vector2(0, 13), 3 + 7 * open, Color(0.35, 0.02, 0.05))
		_pic.draw_circle(head + Vector2(0, 3), 4, Color(0.90, 0.50, 0.55))
		for e: float in [-8.0, 8.0]:
			_pic.draw_circle(head + Vector2(e, -5), 3.5, Color(0.05, 0.02, 0.02))
		_word(Vector2(x, s.y * 0.90), _p["names"][i], 20, Color(1.0, 0.82, 0.4) if i == int(_p["mine"]) else BONE)
		_word(Vector2(x, s.y * 0.98), "%d%%" % roundi(float(_p["risk"][i]) * 100), 16, BONE)
		if loud > 0.0:
			_pic.draw_rect(Rect2(x - 50, 14, 100, 12), Color(0, 0, 0, 0.5))
			_pic.draw_rect(Rect2(x - 50, 14, 100 * loud, 12), Color(1.0, 0.78, 0.3))


func _paint_eyes(s: Vector2) -> void:
	_pic.draw_rect(Rect2(Vector2.ZERO, s), Color(0.84, 0.70, 0.62))
	_pic.draw_rect(Rect2(s.x * 0.5, 0, s.x * 0.5, s.y), Color(0.88, 0.74, 0.64))
	for side in 2:
		var dry := clampf(float(_p[["dry", "his"][side]]) / 100.0, 0.0, 1.0)
		var shut: bool = (_p["over"] == "lost" and side == 0) or (_p["over"] == "won" and side == 1) or _p["over"] == "tie"
		for k in 2:
			var c := Vector2(s.x * (0.14 + 0.22 * k + 0.5 * side), s.y * 0.46)
			var lid := PackedVector2Array()
			for i in 33:
				var a := TAU * i / 32.0
				lid.append(c + Vector2(cos(a) * 88, sin(a) * (4.0 if shut else 46.0)))
			_pic.draw_colored_polygon(lid, Color(0.96, 0.95, 0.91).lerp(Color(0.94, 0.66, 0.62), dry))
			if not shut:
				for v in int(dry * 16):
					var a := v * 2.4
					_pic.draw_line(c + Vector2(cos(a) * 80, sin(a) * 38), c + Vector2(cos(a + 0.2) * 44, sin(a + 0.2) * 26), Color(0.8, 0.12, 0.12, 0.8), 2, true)
				var look := Vector2(3.0 * sin(_clock * 0.7 + side), 2.0 * cos(_clock * 0.9)) if side == 0 else Vector2.ZERO       # Gary's don't move
				_pic.draw_circle(c + look, 34, [Color(0.30, 0.46, 0.36), Color(0.44, 0.34, 0.24)][side])
				_pic.draw_circle(c + look, 15, Color(0.03, 0.02, 0.02))
				_pic.draw_circle(c + look + Vector2(-10, -11), 6, Color(1, 1, 1, 0.9))
			lid.append(lid[0])
			_pic.draw_polyline(lid, Color(0.45, 0.24, 0.20), 5, true)
			_pic.draw_line(c + Vector2(-90, -72 + 8 * k), c + Vector2(84, -64 - 8 * k), [Color(0.25, 0.16, 0.10), Color(0.40, 0.28, 0.18)][side], 12, true)
		_word(Vector2(s.x * (0.25 + 0.5 * side), s.y * 0.90), "You: %d%% dry" % roundi(dry * 100) if side == 0 else "Gary", 24)
