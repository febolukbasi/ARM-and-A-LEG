class_name KneecapCurling
extends SideGame
## Three kneecaps each down a strip of frozen something. Closest to the button wins. They bounce off each other.
## The strip is 1 wide (x -0.5..0.5) and 2 long; the button is at (0, 1.5).

const BUTTON := Vector2(0, 1.5)
const R := 0.05
const DRAG := 0.55
const LONG := 2.0

var stones: Array = []                                               # [position, mine]
var thrown := 0
var path: Array = []                                                 # frames of the last throws, for showing
var breath := false


func _deal() -> void:
	said = "Denise goes second. She says it's only polite. It's also an advantage."


func wobble() -> float:
	return clampf(0.055 - 0.012 * _s("steady"), 0.012, 0.12)


func caught_chance() -> float:
	return clampf(0.35 - 0.05 * _s("steady"), 0.10, 0.60)


func moves() -> Array:
	var out: Array = [["", {"do": "throw"}]]                            # the screen draws its own needles for this one
	if not breath:
		out.append(["Cheat: breathe on the ice before her next throw  (%s she sees, and kicks your best one away)" % pct(caught_chance()), {"do": "breathe"}])
	return out


## Speed needed to stop at a distance, and back.
static func speed_for(distance: float) -> float:
	return sqrt(2.0 * DRAG * distance)


func act(d: Dictionary) -> void:
	if over != "":
		return
	match str(d.get("do", "")):
		"breathe":
			if breath:
				return
			breath = true
			if randf() < caught_chance():
				var best := _nearest(true)
				if best >= 0:
					stones.remove_at(best)
				said = "\"Warm in here,\" says Denise, and puts her foot through your best stone."
				path = []
			else:
				said = "You breathe on the ice. It goes soft and a bit emotional."
				set_meta("soft", true)
		"throw":
			var aim := clampf(float(d.get("aim", 0.0)), -1.0, 1.0)
			var power := clampf(float(d.get("power", 0.0)), 0.0, 1.0)
			if not is_finite(aim) or not is_finite(power):
				return
			path = []
			var off := wobble()
			_throw(aim * 0.22 + randfn(0.0, off * 0.6), speed_for(power * LONG) + randfn(0.0, off), true)
			var her := 0.075
			if has_meta("soft"):
				her = 0.24
				remove_meta("soft")
			var goal := BUTTON
			var block := _nearest(false)                                     # she throws at the button, or at your stone if it's sitting on it
			if block >= 0 and stones[block][1] and (stones[block][0] as Vector2).distance_to(BUTTON) < 0.10:
				goal = (stones[block][0] as Vector2) + Vector2(0, 0.12)
			_throw(atan2(goal.x, goal.y) + randfn(0.0, her * 0.5), speed_for(goal.length()) + randfn(0.0, her), false)
			thrown += 1
			var mine := _nearest(true)
			var hers := _nearest(false, true)
			var a := INF if mine < 0 else (stones[mine][0] as Vector2).distance_to(BUTTON)
			var b := INF if hers < 0 else (stones[hers][0] as Vector2).distance_to(BUTTON)
			if thrown >= 3:
				over = "tie" if a == b else ("won" if a < b else "lost")
				said = ["\"Closest wins. That's you. Well thrown, for somebody with knees.\"", "\"Closest wins. That's me. I'd shrug but I'd fold.\"", "\"Everything's in the gutter. We'll call it a draw.\""][0 if over == "won" else (1 if over == "lost" else 2)]
			else:
				said = ("You're closest." if a < b else ("She's closest." if b < a else "Nobody is anywhere near.")) + " %d to go." % (3 - thrown)


## index of the stone nearest the button: mine, hers only, or anybody's
func _nearest(mine: bool, only_hers := false) -> int:
	var best := -1
	for i in stones.size():
		if (mine and not stones[i][1]) or (only_hers and stones[i][1]):
			continue
		if best < 0 or (stones[i][0] as Vector2).distance_to(BUTTON) < (stones[best][0] as Vector2).distance_to(BUTTON):
			best = i
	return best


func _throw(angle: float, speed: float, mine: bool) -> void:
	stones.append([Vector2.ZERO, mine])
	var v: Array[Vector2] = []
	for s: Array in stones:
		v.append(Vector2.ZERO)
	v[v.size() - 1] = Vector2(sin(angle), cos(angle)) * maxf(speed, 0.1)
	var dt := 1.0 / 60.0
	for frame in 400:
		var moving := false
		for i in stones.size():
			if v[i].length() > 0.0:
				stones[i][0] += v[i] * dt
				v[i] = v[i].move_toward(Vector2.ZERO, DRAG * dt)
				moving = true
		for i in stones.size():
			for k in i:
				var gap: Vector2 = stones[i][0] - stones[k][0]
				if gap.length() < R * 2.0 and gap.length() > 0.0001:
					var n := gap.normalized()
					var push := (v[k] - v[i]).dot(n)
					if push > 0.0:
						v[i] += n * push * 0.95
						v[k] -= n * push * 0.95
					stones[i][0] += n * (R * 2.0 - gap.length())
		if frame % 4 == 0:
			path.append(stones.map(func(s: Array) -> Array: return [s[0], s[1]]))
		if not moving:
			break
	stones = stones.filter(func(s: Array) -> bool: return absf(s[0].x) < 0.5 and s[0].y < LONG and s[0].y > 0.15)
	path.append(stones.map(func(s: Array) -> Array: return [s[0], s[1]]))


func picture() -> Dictionary:
	return {"kind": "curling", "path": path if not path.is_empty() else [stones], "thrown": thrown}
