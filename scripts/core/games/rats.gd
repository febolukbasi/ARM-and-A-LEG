class_name RatOpera
extends SideGame
## Five rats sing. Back one, then meddle if you like, then listen. Each rat's chance is its voice against all the voices.

const NAMES: Array[String] = ["Madame Butterfat", "Il Gnawo", "Ratsputin", "Donna Plague", "Little Ern"]
const CUT := 0.90

var voice: Array[float] = [30.0, 25.0, 20.0, 15.0, 10.0]
var mine := -1
var pays := 0.0
var meddled := 0
var bars: Array = []


func _deal() -> void:
	for i in 5:
		voice[i] = maxf(5.0, voice[i] + randf_range(-4.0, 4.0))
	said = "The eye in the door lets you look through it. Tonight: the death scene. It's all death scenes."


func risk(i: int) -> float:
	return voice[i] / (voice[0] + voice[1] + voice[2] + voice[3] + voice[4])


func prize() -> int:
	return floori(value * maxf(0.0, pays - 1.0) * bonus)


func caught_chance() -> float:
	return clampf(0.22 - 0.04 * _s("steady"), 0.05, 0.50)


func moves() -> Array:
	var out: Array = []
	if mine < 0:
		for i in 5:
			out.append(["%s  (%s, pays %.1f for 1)" % [NAMES[i], pct(risk(i)), CUT / risk(i)], {"do": "back", "i": i}])
		return out
	out.append(["Curtain up  (%s for %s)" % [pct(risk(mine)), NAMES[mine]], {"do": "sing"}])
	if meddled < 2:
		var top := _rival()
		out.append(["Sabotage: cheese in %s's wings  (%s you're seen and thrown out)" % [NAMES[top], pct(caught_chance())], {"do": "cheese"}])
		out.append(["Sabotage: honey for %s's throat  (%s you're seen and thrown out)" % [NAMES[mine], pct(caught_chance() * 0.5)], {"do": "honey"}])
	return out


func _rival() -> int:
	var top := -1
	for i in 5:
		if i != mine and (top < 0 or voice[i] > voice[top]):
			top = i
	return top


func act(d: Dictionary) -> void:
	if over != "":
		return
	match str(d.get("do", "")):
		"back":
			var i := int(d.get("i", -1))
			if mine < 0 and i >= 0 and i < 5:
				mine = i
				pays = CUT / risk(i)
				said = "%s bows. She's been told you have money." % NAMES[i] if i in [0, 3] else "%s bows. He's been told you have money." % NAMES[i]
		"cheese", "honey":
			if mine < 0 or meddled >= 2:
				return
			meddled += 1
			var cheese: bool = d["do"] == "cheese"
			if randf() < caught_chance() * (1.0 if cheese else 0.5):
				over = "lost"
				said = "An usher the size of a matchbox takes you by the ankle. You're barred. So is your stake."
			elif cheese:
				var top := _rival()
				voice[top] *= 0.5
				said = "%s smells it in the second verse and forgets who died." % NAMES[top]
			else:
				voice[mine] *= 1.3
				said = "%s gargles, and a small chandelier cracks." % NAMES[mine]
		"sing":
			if mine < 0:
				return
			var at := randf()
			var best := 4
			for i in 5:
				at -= risk(i)
				if at <= 0.0:
					best = i
					break
			for i in 5:                                                       # applause after each of eight verses; the winner ends on top
				var end := randf_range(0.78, 0.94) if i != best else 1.0
				var row: Array = []
				for k in 8:
					row.append(clampf(end * (k + 1) / 8.0 + randf_range(-0.07, 0.07) * (7 - k) / 7.0, 0.02, 1.0))
				bars.append(row)
			over = "won" if best == mine else "lost"
			said = "%s dies beautifully, for eleven minutes. Flowers. A standing ovation, about this high." % NAMES[best]


func picture() -> Dictionary:
	return {"kind": "rats", "names": NAMES, "mine": mine, "bars": bars, "risk": range(5).map(func(i: int) -> float: return risk(i))}
