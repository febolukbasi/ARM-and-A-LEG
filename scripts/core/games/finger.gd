class_name FingerRoulette
extends SideGame
## A finger spins on a table with five people round it. Whoever it points at is out. Leave with your winnings after any
## spin you survive. It has feelings, so its odds aren't even, and everybody can see them.

const CUT := 0.95
const NAMES: Array[String] = ["You", "Lady Plenty", "Contralto Dolores", "The Critic", "Mister Palm"]

var weight: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]
var inside: Array[bool] = [true, true, true, true, true]
var times := 1.0
var spins := 0
var pointed := -1
var tried := false


func _deal() -> void:
	said = "\"It used to be mine,\" says Mister Palm. \"We don't speak.\""


func risk(i: int) -> float:
	var sum := 0.0
	for k in 5:
		if inside[k]:
			sum += weight[k]
	return weight[i] / sum if inside[i] else 0.0


func prize() -> int:
	return maxi(0, floori(value * (times - 1.0) * CUT * bonus))


func flatter_chance() -> float:
	return clampf(0.50 + 0.07 * _s("charm"), 0.10, 0.90)


func caught_chance() -> float:
	return clampf(0.30 - 0.05 * _s("steady"), 0.08, 0.60)


func moves() -> Array:
	var out: Array = [["Spin it  (%s it's you)" % pct(risk(0)), {"do": "spin"}]]
	if spins > 0:
		out.append(["Leave with your part, and %d worth of theirs" % prize(), {"do": "leave_table"}])
	if not tried:
		out.append(["Compliment its nail  (%s: half as likely to pick you. Otherwise half as likely again)" % pct(flatter_chance()), {"do": "flatter"}])
		out.append(["Cheat: wear a magnetic ring  (a quarter as likely to pick you. %s somebody sees, and you lose)" % pct(caught_chance()), {"do": "ring"}])
	return out


func act(d: Dictionary) -> void:
	if over != "":
		return
	match str(d.get("do", "")):
		"flatter":
			if not tried:
				tried = true
				if randf() < flatter_chance():
					weight[0] *= 0.5
					said = "The finger blushes up to the knuckle."
				else:
					weight[0] *= 1.5
					said = "It's a thumb person. It takes offence."
		"ring":
			if not tried:
				tried = true
				if randf() < caught_chance():
					over = "lost"
					pointed = 0
					said = "The ring jumps off your hand and sticks to the finger. They look very happy together. Everybody looks at you."
				else:
					weight[0] *= 0.25
					said = "The ring hums. Nobody hears it over the piano, or what there is of the piano."
		"spin":
			var left := inside.count(true)
			var at := randf()
			for i in 5:
				at -= risk(i)
				if inside[i] and at <= 0.0:
					pointed = i
					break
			spins += 1
			tried = false
			times *= left / float(left - 1)
			if pointed == 0:
				over = "lost"
				said = "It slows. It looks round the table. It points at you, and then it wags."
				return
			inside[pointed] = false
			said = "It points at %s. %s" % [NAMES[pointed], ["", "She hands over an earring, and the ear.", "She leaves on a very low note.", "He calls it \"derivative\" and pays up.", "\"Typical,\" says Mister Palm."][pointed]]
			for i in range(1, 5):                                             # it gets a taste for the people next to the last one
				weight[i] = 1.0
			weight[0] = 1.3 if absi(pointed - 0) in [1, 4] else 1.0
			if inside.count(true) == 1:
				over = "won"
				said += " There's only you left."
		"leave_table":
			if spins > 0:
				over = "won"
				said = "You get up. The finger watches you go."


func picture() -> Dictionary:
	return {"kind": "finger", "names": NAMES, "inside": inside, "risk": range(5).map(func(i: int) -> float: return risk(i)), "pointed": pointed, "spins": spins}
