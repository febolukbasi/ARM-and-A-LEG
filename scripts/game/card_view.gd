class_name CardView
extends Control
## Draws one card. No image files: everything is drawn with shapes, so it stays sharp at any size.

signal picked

var card := -1
var chosen := false
var note := ""


func _init(c := -1, height := 210.0) -> void:
	card = c
	custom_minimum_size = Vector2(height * 0.7, height)
	size = custom_minimum_size


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		picked.emit()


func _draw() -> void:
	paint(self, card, Rect2(Vector2.ZERO, size), chosen)
	if note != "":
		draw_string(GameHud.font("oswald"), Vector2(0, -8), note, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(1, 0.75, 0.7))


static func paint(on: CanvasItem, c: int, box: Rect2, lit := false) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.93, 0.89, 0.78) if c >= 0 else Color(0.42, 0.07, 0.11)
	style.set_corner_radius_all(int(box.size.y * 0.06))
	style.border_color = Color(1.0, 0.45, 0.62) if lit else Color(0.25, 0.16, 0.12)
	style.set_border_width_all(maxi(2, int(box.size.y * (0.03 if lit else 0.012))))
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = int(box.size.y * 0.03)
	on.draw_style_box(style, box)
	var u := box.size.y
	var mid := box.get_center()
	if c < 0:
		for i in 5:
			on.draw_arc(mid, u * (0.06 + 0.055 * i), 0, TAU, 40, Color(0.75, 0.28, 0.33), u * 0.012, true)
		return
	var ink := Color(0.66, 0.08, 0.10) if Cards.suit(c) in [0, 2] else Color(0.12, 0.11, 0.13)
	var rank := Cards.RANKS[Cards.rank(c)]
	var short := rank if rank.length() < 3 else rank.left(1)
	var font := GameHud.font("alfa-slab-one")
	on.draw_string(font, box.position + Vector2(u * 0.055, u * 0.18), short, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.16), ink)
	suit(on, Cards.suit(c), box.position + Vector2(u * 0.10, u * 0.255), u * 0.09, ink)
	suit(on, Cards.suit(c), mid + Vector2(0, u * 0.03), u * 0.34, ink)
	on.draw_string(font, box.position + Vector2(0, u * 0.93), rank if rank.length() > 2 else Cards.SUITS[Cards.suit(c)], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, int(u * 0.07), ink)


static func suit(on: CanvasItem, which: int, at: Vector2, s: float, ink: Color) -> void:
	var p := PackedVector2Array()
	match which:
		0:                                                             # a heart, with its pipes
			for i in 40:
				var a := TAU * i / 40.0
				p.append(at + Vector2(pow(sin(a), 3) * 0.48, -(0.40 * cos(a) - 0.155 * cos(2 * a) - 0.06 * cos(3 * a) - 0.03 * cos(4 * a))) * s)
			on.draw_line(at + Vector2(0.02, -0.2) * s, at + Vector2(0.10, -0.52) * s, ink, s * 0.12, true)
			on.draw_line(at + Vector2(-0.1, -0.2) * s, at + Vector2(-0.14, -0.46) * s, ink, s * 0.09, true)
		1:                                                             # liver: a wedge
			for i in 40:
				var a := TAU * i / 40.0
				var x := cos(a) * 0.55
				p.append(at + Vector2(x, sin(a) * (0.33 - 0.22 * x) - 0.12 * x) * s)
		2:                                                             # kidney: a bean
			for i in 40:
				var a := TAU * i / 40.0
				p.append(at + Vector2(cos(a) * 0.34 + 0.16 * cos(2 * a), sin(a) * 0.48) * s)
		3:                                                             # a tooth with two roots
			for q: Vector2 in [Vector2(-.36, -.32), Vector2(-.2, -.45), Vector2(0, -.37), Vector2(.2, -.45), Vector2(.36, -.32), Vector2(.36, -.05), Vector2(.27, .2), Vector2(.2, .5), Vector2(.09, .46), Vector2(0, .1), Vector2(-.09, .46), Vector2(-.2, .5), Vector2(-.27, .2), Vector2(-.36, -.05)]:
				p.append(at + q * s)
	on.draw_colored_polygon(p, ink)
