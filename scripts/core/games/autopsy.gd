class_name LiarsAutopsy
extends SideGame
## Five organs each, each one missing half the time. Take turns claiming how many are missing between the two of you,
## always higher, until somebody says "liar". Two wrong and you lose. Vince's ears twitch when he lies: 80%, against 20%.

const ORGANS := 5
const TWITCH_LIE := 0.8
const TWITCH_TRUE := 0.2

var mine: Array[bool] = []                                           # true: missing
var his: Array[bool] = []
var claim := 0
var claimed_by := ""
var lives := [2, 2]
var twitch := false
var felt := -1
var shown := false


func _deal() -> void:
	said = "He can hear which of his are missing. So can you, if you're honest."
	_open_up()


func _open_up() -> void:
	mine.clear()
	his.clear()
	for i in ORGANS:
		mine.append(randf() < 0.5)
		his.append(randf() < 0.5)
	claim = 0
	claimed_by = ""
	twitch = false
	felt = -1


## The chance that at least n are missing in total, when you know k of them already.
static func truth(n: int, k: int) -> float:
	var need := n - k
	if need <= 0:
		return 1.0
	var p := 0.0
	for i in range(need, ORGANS + 1):
		p += [1, 5, 10, 10, 5, 1][i] / 32.0
	return p


func _odds(n: int) -> float:
	return truth(n, mine.count(true)) if felt < 0 else (1.0 if mine.count(true) + felt >= n else 0.0)


func caught_chance() -> float:
	return clampf(0.40 - 0.05 * _s("steady"), 0.10, 0.60)


func moves() -> Array:
	var out: Array = []
	for n in range(claim + 1, mini(claim + 3, ORGANS * 2) + 1):
		out.append(["\"At least %d missing.\"  (%s true)" % [n, pct(_odds(n))], {"do": "claim", "n": n}])
	if claimed_by == "him":
		out.append(["\"Liar.\"  (%s he's wrong)" % pct(1.0 - _odds(claim)), {"do": "liar"}])
	if felt < 0:
		out.append(["Cheat: pat him down as a friend  (%s he notices, and that counts as a loss)" % pct(caught_chance()), {"do": "feel"}])
	return out


func act(d: Dictionary) -> void:
	if over != "":
		return
	match str(d.get("do", "")):
		"claim":
			var n := int(d.get("n", 0))
			if n > claim and n <= mini(claim + 3, ORGANS * 2):
				claim = n
				claimed_by = "you"
				_his_turn()
		"liar":
			if claimed_by == "him":
				_reveal("you")
		"feel":
			if felt < 0:
				if randf() < caught_chance():
					_lose_life(0, "\"That's my good side,\" says Vince, and takes a point for it.")
				else:
					felt = his.count(true)
					said = "You pat him on the back, and the side, and the other side. %d missing." % felt


func _his_turn() -> void:
	var k := his.count(true)
	var p := truth(claim, k)
	if p < 0.42 + randf_range(-0.10, 0.10) or claim >= ORGANS * 2:
		_reveal("him")
		return
	var n := claim + 1
	if truth(claim + 2, k) > 0.72 and randf() < 0.5:
		n = claim + 2
	claim = n
	claimed_by = "him"
	var lying := truth(n, k) < 0.5
	twitch = randf() < (TWITCH_LIE if lying else TWITCH_TRUE)
	said = "\"At least %d,\" says Vince.%s" % [n, " Across the room, his ears twitch." if twitch else " His ears don't move."]


func _reveal(caller: String) -> void:
	var total := mine.count(true) + his.count(true)
	var was_true := total >= claim
	var loser := (1 if was_true else 0) if caller == "him" else (0 if was_true else 1)
	_lose_life(loser, "%s Shirts up. You're short %d, he's short %d: %d, and the claim was %d." % ["\"Liar,\" says Vince." if caller == "him" else "\"Liar,\" you say.", mine.count(true), his.count(true), total, claim])


func _lose_life(loser: int, why: String) -> void:
	lives[loser] -= 1
	said = why + (" You lose the point." if loser == 0 else " He loses the point.")
	if lives[loser] <= 0:
		over = "lost" if loser == 0 else "won"
		shown = true
	else:
		_open_up()


func picture() -> Dictionary:
	return {"kind": "autopsy", "mine": mine, "his": his if shown else [], "lives": lives, "claim": claim, "by": claimed_by, "twitch": twitch}
