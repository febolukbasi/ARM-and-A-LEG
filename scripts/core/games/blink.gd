class_name BlinkGame
extends SideGame
## A staring contest with Gary. Every look dries the eyes; the drier, the likelier the blink. Spare eyes are legal.

var dry := 10.0
var his := 10.0
var beat := 0
var warned := false
var left := 0                                                        # fresh eyes still to use


func _deal() -> void:
	left = mini(spare_eyes, 3)
	said = "Gary sits down opposite. \"Ready when you are,\" he says, pleasantly. That's the worst part."


static func risk(d: float) -> float:
	return clampf((d - 35.0) / 65.0, 0.0, 1.0) ** 1.4


func stare() -> float:
	return clampf(13.0 - 1.2 * _s("nerve"), 7.0, 18.0)


func caught_chance() -> float:
	return clampf(0.40 - 0.05 * _s("steady"), 0.10, 0.60)


func moves() -> Array:
	var out: Array = [
		["Stare  (%s you blink)" % pct(risk(dry + stare())), {"do": "stare"}],
		["Squint to rest them  (%s you blink. 1 in 5 the waiter calls it; twice and you lose)" % pct(risk(dry - 8.0)), {"do": "squint"}],
		["Pull a face at him  (%s you blink. Dries him nearly twice as fast)" % pct(risk(dry + stare() + 4.0)), {"do": "face"}],
		["Cheat: blow across the table  (%s he notices, and you lose)" % pct(caught_chance()), {"do": "blow"}]]
	if left > 0:
		out.append(["Swap in a fresh eye from your bag  (%d left. He can't object)" % left, {"do": "swap"}])
	return out


func act(d: Dictionary) -> void:
	if over != "":
		return
	var harder := randf_range(4.5, 9.0)
	match str(d.get("do", "")):
		"stare": dry += stare()
		"squint":
			dry = maxf(0.0, dry - 8.0)
			if randf() < 0.2:
				if warned:
					over = "lost"
					said = "\"That's twice,\" says the waiter. \"That's a blink with extra steps.\""
					return
				warned = true
		"face":
			dry += stare() + 4.0
			harder *= 1.9
		"blow":
			if randf() < caught_chance():
				over = "lost"
				said = "\"Bit draughty,\" says Gary. Everybody in the room turns round. You lose, and you apologise, and it isn't enough."
				return
			harder += 20.0
		"swap":
			if left <= 0:
				return
			left -= 1
			dry = 8.0
		_: return
	beat += 1
	his += harder
	var me := randf() < risk(dry)
	var him := randf() < risk(his)
	if me and him:
		over = "tie"
		said = "You both blink. It's a tie. Gary says, \"Well, that was nice,\" and means it."
	elif me:
		over = "lost"
		said = "You blink. When you open them, Gary is exactly the same, only slightly closer."
	elif him:
		over = "won"
		said = "Gary blinks. The room gasps. A woman faints into somebody else's arms, and keeps them."
	else:
		said = ("\"Squinting,\" says the waiter. \"That's one.\" " if warned and d["do"] == "squint" else "") + ["Gary looks at you the way you'd look at a parked car.", "Gary's left eye has gone a little pink.", "Something at the edge of Gary's eye gives a small, private twitch.", "Gary's eyes are as dry as crackers. He's humming."][clampi(int(his / 24.0), 0, 3)]


func picture() -> Dictionary:
	return {"kind": "blink", "dry": dry, "his": his if over != "" else float(clampi(int(his / 24.0), 0, 3)) * 24.0 + 12.0, "over": over, "left": left}
