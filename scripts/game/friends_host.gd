class_name FriendsHost
extends Node
## What friends do to each other: talk, climb on, be thrown, give and take parts. Host only.

const REACH := 3.2

var story: StoryHost
var on: Dictionary = {}                                              # rider -> whoever is carrying them
var _asked: Dictionary = {}                                          # person -> [who wants it, part]
var _quiet: Dictionary = {}                                          # person -> time of their last message


func _ready() -> void:
	Link.from_person.connect(_on_person)
	Link.person_left.connect(func(p: String) -> void:
		drop(p)
		for r: String in on.keys():
			if on[r] == p:
				drop(r))
	World.flags["taking"] = Options.get_value("friends")
	World.flags["deals_off"] = Options.get_value("deals_off")
	Options.changed.connect(func() -> void:
		for f: Array in [["taking", "friends"], ["deals_off", "deals_off"]]:
			if World.flag(f[0]) != Options.get_value(f[1]):
				story.set_flag(f[0], Options.get_value(f[1])))


func _close(a: String, b: String) -> bool:
	return a != b and Link.here(a) and Link.here(b) and story.where(a).distance_to(story.where(b)) < REACH


func _on_person(person: String, kind: String, d: Dictionary) -> void:
	var who := str(d.get("who", ""))
	match kind:
		"say":
			var now := Time.get_ticks_msec()
			var text := str(d.get("text", "")).strip_edges().strip_escapes().left(140)
			if text == "" or now - int(_quiet.get(person, -1000)) < 400:
				return
			_quiet[person] = now
			if World.body(person).part_in(&"tongue") == 0:
				text = tongueless(text)
			Link.to_all("event", {"type": "say", "who": person, "text": text})
		"emote":
			var n := int(d.get("n", -1))
			var line := emote(World.body(person), n)
			if line != "":
				Link.to_all("event", {"type": "say", "who": person, "text": line, "act": n})
		"ride":
			if on.has(person):
				drop(person)
			elif _close(person, who) and not on.values().has(who) and who != _top(person) and _height(who) + _above(person) < 3 and World.body(who).movement() in ["walk", "hop"]:
				_carry(person, who)
		"lift":                                                                # only people who can't object with their feet
			if _close(person, who) and World.body(who).movement() == "roll" and not on.has(who) and not on.has(person) and not on.values().has(person) and World.body(person).movement() in ["walk", "hop"]:
				_carry(who, person)
		"throw":
			for r: String in on.keys():
				if on[r] == person:
					drop(r, clampf(float(d.get("turn", 0.0)), -TAU, TAU) if is_finite(float(d.get("turn", 0.0))) else 0.0, true)
		"give":
			var id := int(d.get("part", 0))
			if _close(person, who) and World.ledger.move(id, "bag:" + who, "bag:" + person):
				World.touch(id)
				Link.to_all("event", {"type": "subtitle", "text": "%s gives %s a %s. It looks back once." % [World.person_name(person), World.person_name(who), PartCatalog.part_name(World.ledger.kind_of(id)).to_lower()]})
				World.save_game()
		"swipe": _swipe(person, who)
		"answer":
			if _asked.has(person):
				var a: Array = _asked[person]
				_asked.erase(person)
				if bool(d.get("yes", false)) and _close(person, a[0]):
					_take(a[0], person, a[1])
				else:
					story.tell(a[0], "%s says no. So does the part." % World.person_name(person))


## Takes the least useful thing in their bag. Nothing anybody is wearing, so nobody can be ruined by a friend.
func _swipe(person: String, who: String) -> void:
	if not _close(person, who) or World.flag("taking") == 0:
		return
	var bag := World.bag(who)
	if bag.is_empty():
		story.tell(person, "There's nothing in %s's bag. There's a note. It says NICE TRY." % World.person_name(who))
		return
	bag.sort_custom(func(a: int, b: int) -> bool: return PartCatalog.value(World.ledger.kind_of(a)) < PartCatalog.value(World.ledger.kind_of(b)))
	if World.flag("taking") == 2:
		_take(person, who, bag[0])
		return
	_asked[who] = [person, bag[0]]
	Link.to_person(who, "event", {"type": "asked", "text": "%s would like your %s." % [World.person_name(person), PartCatalog.part_name(World.ledger.kind_of(bag[0])).to_lower()]})


func _take(person: String, who: String, id: int) -> void:
	if World.ledger.move(id, "bag:" + person, "bag:" + who):
		World.touch(id)
		story.tell(person, "You have %s's %s. It waves to them." % [World.person_name(who), PartCatalog.part_name(World.ledger.kind_of(id)).to_lower()])
		story.tell(who, "Your bag's lighter. %s is whistling." % World.person_name(person))
		World.save_game()


## A stack is three people at most: legs, arms, and a head giving instructions.
func _height(who: String) -> int:
	return 1 + (_height(on[who]) if on.has(who) else 0)


## Whoever is at the top of your stack can't also be under you.
func _top(who: String) -> String:
	for r: String in on:
		if on[r] == who:
			return _top(r)
	return who


func _above(who: String) -> int:
	for r: String in on:
		if on[r] == who:
			return 1 + _above(r)
	return 0


func _carry(rider: String, by: String) -> void:
	on[rider] = by
	Link.to_all("event", {"type": "ride", "who": rider, "on": by, "head": World.body(rider).movement() == "roll"})


func drop(rider: String, turn := 0.0, thrown := false) -> void:
	if on.erase(rider):
		Link.to_all("event", {"type": "ride", "who": rider, "on": "", "thrown": thrown, "turn": turn})


## Without a tongue, most of a word gets left behind.
static func tongueless(text: String) -> String:
	var out := ""
	for c in text:
		var low := c.to_lower()
		var new: String = {"l": "w", "r": "w", "t": "h", "d": "gh", "s": "th", "z": "th", "n": "ng", "j": "h", "c": "k"}.get(low, low)
		out += new.to_upper() if c != low else new
	return out


## What you can express depends on what you have left to express it with.
static func emote(b: Body, n: int) -> String:
	var hand := b.part_in(&"hand_l") != 0 or b.part_in(&"hand_r") != 0
	var legs := b.part_in(&"leg_l") != 0 or b.part_in(&"leg_r") != 0
	match n:
		0: return "(waves)" if hand else "(waves, in spirit)"
		1: return "(points)" if hand else "(points with the chin)"
		2: return "(a very rude gesture)" if hand else "(looks at a hand in a shop window, rudely)"
		3: return "(bows)" if legs else "(is already down here)"
		4: return "(claps)" if b.part_in(&"hand_l") != 0 and b.part_in(&"hand_r") != 0 else ("(one hand, clapping)" if hand else "(blinks, twice, loudly)")
		5: return "(laughs)" if b.part_in(&"lungs") != 0 else "(shakes)"
	return ""
