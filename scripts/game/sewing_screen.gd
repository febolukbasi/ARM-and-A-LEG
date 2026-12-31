class_name SewingScreen
extends PanelContainer
## Sewing, for real: click along the wound. Even, close stitches hold; messy ones come off when you sneeze.

signal finished(part: int, socket: StringName, stitches: Array[Vector2])
signal cancelled

const MAX := 14
var part := 0
var socket := &""
var stitches: Array[Vector2] = []
var shake := 0.0
## In a mirror your hand goes the other way.
var mirrored := false
## A surgeon's hand has its own ideas about where this should go.
var drifts := false
var _cloth: Control
var _info: Label
var _time := 0.0
var _colour := Color(0.80, 0.56, 0.45)


func open(id: int, where: StringName, steadiness: float, two_hands: bool) -> void:
	part = id
	socket = where
	drifts = World.body(Link.me).has_kind("surgeon_hand")
	shake = clampf((9.0 - 2.2 * steadiness) + (0.0 if two_hands else 12.0), 1.0, 26.0)
	custom_minimum_size = Vector2(900, 560)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var title := Label.new()
	title.text = "Sewing on: %s  →  %s" % [PartCatalog.part_name(World.ledger.kind_of(id)), GameHud.nice(where)]
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	_info = Label.new()
	box.add_child(_info)
	_cloth = Control.new()
	_cloth.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cloth.clip_contents = true
	_cloth.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_cloth.draw.connect(_paint)
	_cloth.gui_input.connect(_poke)
	box.add_child(_cloth)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	GameHud.button(row, "Tie the knot", func() -> void: finished.emit(part, socket, stitches))
	GameHud.button(row, "Start again", func() -> void: stitches.clear(); _refresh())
	GameHud.button(row, "Leave it", func() -> void: cancelled.emit())
	_refresh()


func _refresh() -> void:
	var n := Sewing.neatness(stitches)
	var words := "will not hold" if n < 0.25 else ("do not sneeze" if n < 0.5 else ("holds, mostly" if n < 0.78 else "beautiful work"))
	_info.text = "Click along the wound, close to it and evenly spaced. %d stitches, neatness %d%%: %s." % [stitches.size(), roundi(n * 100), words]
	_cloth.queue_redraw()


func _seam(x: float) -> Vector2:
	var s := _cloth.size
	return Vector2(lerpf(s.x * 0.06, s.x * 0.94, x), s.y * 0.5 + sin(x * 7.0 + part) * s.y * 0.10 + sin(x * 17.0) * s.y * 0.025)


func _hand() -> Vector2:
	var at := _cloth.get_local_mouse_position()
	if mirrored:
		at.x = _cloth.size.x - at.x
	if drifts:
		at.y += maxf(0.0, sin(_time * 0.9)) ** 6.0 * 34.0
	return at + Vector2(sin(_time * 7.3) + sin(_time * 3.1), cos(_time * 6.1) + sin(_time * 4.7)) * shake * 0.5


func _process(delta: float) -> void:
	_time += delta
	if _cloth != null:
		_cloth.queue_redraw()


func _poke(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT or stitches.size() >= MAX:
		return
	add_at(_hand())


func add_at(at: Vector2) -> void:
	var x := inverse_lerp(_cloth.size.x * 0.06, _cloth.size.x * 0.94, at.x)
	stitches.append(Vector2(clampf(x, 0, 1), clampf((at.y - _seam(x).y) / (_cloth.size.y * 0.22), -1, 1)))
	Sounds.play("stitch", randf_range(0.9, 1.15))
	_refresh()


func _paint() -> void:
	var s := _cloth.size
	_cloth.draw_rect(Rect2(Vector2.ZERO, s), _colour)
	var other := PackedVector2Array([Vector2(0, s.y), Vector2(0, _seam(0).y)])
	var line := PackedVector2Array()
	for i in 61:
		line.append(_seam(i / 60.0))
	line[0].x = 0
	line[60].x = s.x
	other.append_array(line)
	other.append_array([Vector2(s.x, _seam(1).y), s])
	_cloth.draw_colored_polygon(other, _colour.darkened(0.28).lerp(Color(0.5, 0.35, 0.3), 0.3))
	_cloth.draw_polyline(line, Color(0.42, 0.03, 0.05), 20, true)
	_cloth.draw_polyline(line, Color(0.70, 0.08, 0.09), 9, true)
	var last := Vector2.INF
	for i in stitches.size():
		var at := _seam(stitches[i].x) + Vector2(0, stitches[i].y * s.y * 0.22)
		if last != Vector2.INF:
			_cloth.draw_line(last + Vector2(5, 20), at - Vector2(5, 20), Color(0.09, 0.08, 0.10, 0.45), 2, true)
		_cloth.draw_line(at - Vector2(6, 22), at + Vector2(6, 22), Color(0.08, 0.07, 0.09), 5, true)
		for e: Vector2 in [at - Vector2(6, 22), at + Vector2(6, 22)]:
			_cloth.draw_circle(e, 5, Color(0.45, 0.10, 0.10))
		last = at
	var h := _hand()
	_cloth.draw_line(h, h + Vector2(46, -60), Color(0.85, 0.87, 0.9), 4, true)
	_cloth.draw_circle(h, 3, Color.WHITE)
