class_name DoubleSurgery
extends SideGame
## You sew one on him, he sews one on you, and the neater job takes the pot. Stop, or double it and go again.
## His hands disagree with him, less each round as they warm up. His neatness is anywhere in the range shown.

var round_ := 1
var pot := 0
var mine := -1.0
var his := -1.0
var waiting := false                                                 # won a round, choosing


func _deal() -> void:
	said = "\"You do me, I'll do you, and we'll ask the nurse.\" The nurse is a mirror."


## His neatness this round: [lowest, highest].
func span() -> Vector2:
	return Vector2(0.20 + 0.12 * round_, 0.70 + 0.07 * round_)


func beats(q: float) -> float:
	return clampf(inverse_lerp(span().x, span().y, q), 0.0, 1.0)


func prize() -> int:
	return floori(pot * bonus)


func moves() -> Array:
	if not waiting:
		return [["", {"do": "sew"}]]                                       # the screen shows the wound
	var out: Array = [["Stop here: your part back, and %d worth of his" % prize(), {"do": "stop"}]]
	if round_ < 4:
		out.append(["Double or nothing: for %d  (he'll be between %s and %s neat)" % [floori(pot * 2 * bonus), pct(0.20 + 0.12 * (round_ + 1)), pct(0.70 + 0.07 * (round_ + 1))], {"do": "double"}])
	return out


func act(d: Dictionary) -> void:
	if over != "":
		return
	match str(d.get("do", "")):
		"sew":
			if waiting or not d.get("stitches") is Array:
				return
			var s: Array[Vector2] = []
			for v: Variant in (d["stitches"] as Array).slice(0, 14):
				if v is Vector2 and (v as Vector2).is_finite():
					s.append(v)
			mine = Sewing.neatness(s)
			his = randf_range(span().x, span().y)
			if mine > his:
				pot = maxi(1, floori(value * 0.5)) if pot == 0 else pot * 2
				waiting = true
				said = "You: %s. Him: %s. \"Oh, that's lovely,\" says the doctor, turning it over. His hands sulk." % [pct(mine), pct(his)]
				if round_ >= 4:
					over = "won"
					said += " \"That's all the blood I brought.\""
			else:
				over = "lost"
				said = "You: %s. Him: %s. \"Hold still,\" says the doctor. \"No, I've finished. I'm just fond of you.\"" % [pct(mine), pct(his)]
		"stop":
			if waiting:
				over = "won"
				said = "\"Wise,\" says the doctor. His hands make a chicken."
		"double":
			if waiting and round_ < 4:
				waiting = false
				round_ += 1
				said = "He cracks his knuckles. They crack back."


func picture() -> Dictionary:
	return {"kind": "surgery", "mine": mine, "his": his, "round": round_, "pot": pot, "sew": not waiting and over == "", "span": [span().x, span().y]}
