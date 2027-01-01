class_name ModesHost
extends Node
## The Marrow Games: one at a time, for everybody in town. Host only. Players see "job" events with their own target.

const PLACES: Array[Vector3] = [Vector3(-30, 0, 4.6), Vector3(-20, 0, 1.0), Vector3(5, 0, -4.6), Vector3(14, 0, 4.6), Vector3(34, 0, 4.6), Vector3(24.3, 0, -20), Vector3(24.3, 0, -36), Vector3(41, 0, -12), Vector3(-39, 0, -25), Vector3(-10, 0, -53), Vector3(18, 0, -55), Vector3(50, 0, -27), Vector3(70, 0, -10), Vector3(92, 0, -35), Vector3(66, 0, -50), Vector3(85, 0, 2)]
const LAP: Array[Vector3] = [Vector3(41.5, 0, 0), Vector3(41.5, 0, -53), Vector3(-39.5, 0, -53), Vector3(-39.5, 0, 0), Vector3(0, 0, 0)]
const DASH: Array[Vector3] = [Vector3(-20, 0, 1.0), Vector3(-39, 0, 0), Vector3(-39, 0, -30), Vector3(-39, 0, -53), Vector3(-20, 0, -54)]
const DOOR := Vector3(0, 0, 3.0)
const HIDEOUT := Vector3(10, 0, -56.0)
const KIDNEY := Vector3(24.3, 0, -26)
const SECONDS: Dictionary = {"hunt": 150.0, "race": 120.0, "tied": 100.0, "surgery": 75.0, "kidney": 180.0}
const TITLES: Dictionary = {"hunt": "THE GREAT LIMB HUNT", "race": "WHEELCHAIR DERBY", "tied": "THREE-LEGGED GETAWAY", "surgery": "COMPETITIVE SURGERY", "kidney": "CAPTURE THE KIDNEY"}

var story: StoryHost
var mode := ""
var left := 0.0
var score: Dictionary = {}                                           # person (or a local) -> points
var spots: Array[Vector3] = []
var holder := ""
var _lap: Dictionary = {}
var _safe := 0.0
var _fell := 0.0
var _tick := 0.0
var _pairs: Dictionary = {}


func _ready() -> void:
	Link.from_host.connect(func(kind: String, e: Dictionary) -> void:
		if kind == "event" and e["type"] == "sewn" and mode == "surgery" and score.has(e["who"]):
			score[e["who"]] = maxf(score[e["who"]], float(e["neat"]) * 100.0))
	Link.person_left.connect(func(p: String) -> void:
		score.erase(p)
		if holder == p:
			holder = ""
			spots.assign([story.where(p)]))


func begin(what: String) -> String:
	if mode != "":
		return "There's one going on. Follow the finger."
	if World.flag("chase") == 1 or not SECONDS.has(what):
		return "Not with the police about."
	mode = what
	left = SECONDS[what]
	score.clear()
	_lap.clear()
	_pairs.clear()
	holder = ""
	_safe = 0.0
	for p in story.players():
		score[p] = 0.0
		_lap[p] = 0
	match mode:
		"hunt":
			var all := PLACES.duplicate()
			all.shuffle()
			spots.assign(all.slice(0, 8))
			_say("Eight limbs have been hidden about the city. They don't want to be found. Most wins.")
		"race":
			for p: String in score:
				Link.to_all("event", {"type": "wheels", "who": p, "on": true})
			_rival("@denise", Vector3(3, 0, 1.2))
			_say("Once round the block, on wheels. Kneeless Denise is racing as well. She's never lost. She's never stopped, either.")
		"tied":
			var ps := score.keys()
			for i in range(0, ps.size() - 1, 2):
				_pairs[ps[i]] = ps[i + 1]
				_pairs[ps[i + 1]] = ps[i]
			if ps.size() % 2 == 1:                                                # the odd one out gets a cousin
				_pairs[ps[-1]] = "@kev"
				_rival("@kev", story.where(ps[-1]) + Vector3(1.0, 0, 0))
			_say("You've robbed a bank. You've got %s's leg tied to yours. Stay close, or you'll both go over." % World.person_name((_pairs[ps[0]] as String).trim_prefix("@")))
		"surgery":
			for p: String in score:
				if World.body(p).part_in(&"ear_l") != 0:
					World.body(p).lose(&"ear_l", "bag:" + p)
				else:
					World.touch(World.ledger.create("plain_ear", "oops", "bag:" + p))
			_say("A nurse takes everybody's left ear. Sew it back on! Neatest wins. Use your bag, here, now.")
		"kidney":
			spots.assign([KIDNEY])
			_rival("@collector", HIDEOUT + Vector3(0, 0, 2))
			_say("There's a kidney in Vein Alley. Get it to the front door of the House. A Collector wants it too. Touch whoever's got it, and it's yours.")
	_show()
	return ""


func _rival(who: String, at: Vector3) -> void:
	story._actor(who + "#9", at, "game")
	score[who] = 0.0
	_lap[who] = 0


func _say(text: String) -> void:
	for p: String in score:
		if not p.begins_with("@"):
			story.tell(p, "%s\n%s" % [TITLES[mode], text])


func _at(who: String) -> Vector3:
	return story.actors[who + "#9"]["at"] if who.begins_with("@") else story.where(who)


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _target(p: String) -> Vector3:
	match mode:
		"race": return LAP[mini(int(_lap[p]), LAP.size() - 1)]
		"tied": return DASH[mini(int(_lap[p]), DASH.size() - 1)]
		"kidney": return DOOR if holder == p else (_at(holder) if holder != "" else spots[0])
		"hunt":
			var best := Vector3.INF
			for s in spots:
				if flat(s, story.where(p)) < flat(best, story.where(p)):
					best = s
			return best
	return story.where(p)


func _show() -> void:
	for p: String in score:
		if p.begins_with("@"):
			continue
		var how := ""
		match mode:
			"hunt": how = "%d found, %d left" % [score[p], spots.size()]
			"race": how = "corner %d of %d" % [int(_lap[p]) + 1, LAP.size()]
			"tied": how = "%s is tied to you" % World.person_name((_pairs.get(p, p) as String).trim_prefix("@"))
			"surgery": how = "best so far: %d%%" % score[p]
			"kidney": how = "YOU have it! To the House!" if holder == p else ("%s has it" % World.person_name(holder.trim_prefix("@")) if holder != "" else "nobody has it")
		Link.to_person(p, "event", {"type": "job", "text": "%s: %s." % [TITLES[mode], how], "left": left, "at": _target(p), "point": mode != "surgery"})


func _process(delta: float) -> void:
	if mode == "":
		return
	left -= delta
	_safe = maxf(0.0, _safe - delta)
	_fell = maxf(0.0, _fell - delta)
	_tick -= delta
	match mode:
		"hunt": _hunt()
		"race": _race(delta)
		"tied": _tied(delta)
		"kidney": _kidney(delta)
	if mode != "" and left <= 0.0:
		_end()
	elif mode != "" and _tick <= 0.0:
		_tick = 0.5
		_show()


func _hunt() -> void:
	for p: String in score:
		for s: Vector3 in spots.duplicate():
			if flat(story.where(p), s) < 2.2:
				spots.erase(s)
				score[p] += 1.0
				story._do(p, "house", "give_odd")
	if spots.is_empty():
		_end()


func _race(delta: float) -> void:
	var d: Dictionary = story.actors["@denise#9"]
	story._step(d, LAP[mini(int(_lap["@denise"]), LAP.size() - 1)], 4.6, delta)
	for p: String in score.keys():
		if flat(_at(p), LAP[mini(int(_lap[p]), LAP.size() - 1)]) < (3.6 if not p.begins_with("@") else 0.6):
			_lap[p] = int(_lap[p]) + 1
			score[p] = float(_lap[p])
			if int(_lap[p]) >= LAP.size():
				score[p] = 99.0
				_end()
				return


func _tied(delta: float) -> void:
	for p: String in _pairs.keys():
		var q: String = _pairs[p]
		if q.begins_with("@"):                                                    # he keeps up, more or less
			var far := flat(_at(q), story.where(p))
			story._step(story.actors[q + "#9"], Ways.next(_at(q), story.where(p)), 2.55 if far > 0.9 else 0.0, delta)
		elif not Link.here(q):
			continue
		if flat(_at(p), _at(q)) > 2.6 and _fell <= 0.0:
			_fell = 2.5
			for who: String in [p, q]:
				if not who.begins_with("@"):
					Link.to_person(who, "event", {"type": "trip"})
			if q.begins_with("@"):                                                  # dragged upright again
				story.actors[q + "#9"]["at"] = story.where(p) + Vector3(0.8, 0, 0)
		if flat(_at(p), DASH[int(_lap[p])]) < 3.2 and flat(_at(q), DASH[int(_lap[p])]) < 5.0:
			_lap[p] = int(_lap[p]) + 1
			score[p] = float(_lap[p])
			if not q.begins_with("@"):
				_lap[q] = _lap[p]
				score[q] = score[p]
			if int(_lap[p]) >= DASH.size():
				score[p] = 99.0
				if not q.begins_with("@"):
					score[q] = 99.0
				_end()
				return


func _kidney(delta: float) -> void:
	var c: Dictionary = story.actors["@collector#9"]
	var goal := HIDEOUT if holder == "@collector" else (_at(holder) if holder != "" else spots[0])
	story._step(c, Ways.next(c["at"], goal), 3.05 if holder == "@collector" else 2.75, delta)
	for p: String in score.keys():
		if p == holder or _safe > 0.0:
			continue
		if flat(_at(p), _at(holder) if holder != "" else spots[0]) < 1.5:
			holder = p
			_safe = 2.0
			_show()
	if holder != "" and flat(_at(holder), HIDEOUT if holder == "@collector" else DOOR) < 2.4:
		score[holder] = 99.0
		_end()


func _end() -> void:
	var best := 0.0
	for p: String in score:
		best = maxf(best, score[p])
	if mode in ["race", "tied", "kidney"] and best < 99.0:                      # nobody got there
		best = 100.0
	var won := score.keys().filter(func(p: String) -> bool: return score[p] >= best and best > 0.0)
	var names := ", ".join(won.map(func(p: String) -> String: return World.person_name(p.trim_prefix("@"))))
	var title: String = TITLES[mode]
	var wheels := mode == "race"
	mode = ""
	for p: String in score:
		if p.begins_with("@"):
			story.actors.erase(p + "#9")
			Link.to_all("event", {"type": "gone", "who": p + "#9"})
			continue
		if wheels:
			Link.to_all("event", {"type": "wheels", "who": p, "on": false})
		Link.to_person(p, "event", {"type": "job", "text": "", "left": 0.0, "at": Vector3.ZERO})
		story.tell(p, "%s\n%s" % [title, "%s! The crowd throws hats, and some of what was in them." % names if names != "" else "Nobody wins. The prize goes home with somebody from the crowd."])
		if won.has(p):
			World.touch(World.ledger.create(["gold_teeth", "boxer_arm", "dancer_leg", "gambler_eye", "baritone_lung"].pick_random(), "house", "bag:" + p))
	World.save_game()
