class_name StoryHost
extends Node
## The host's half of everything that happens to you: conversations, quests, suspicion, raids, thefts, trading and who
## is in the car. What people say and what it leads to is in data/talk.json, data/quests.json and data/cards.json.
##
## Conversation effects ("do"): set/add FLAG N, heat N, give KIND [OWNER], give_any PERSON (your least valuable bag part),
## wear_from_bag / wear_from_me PERSON SLOT, cards NAME, trade PERSON, evidence, let_go, expose, return_stolen, seat_back, free_seat.
## game NAME (open a gambling game), mend (your loosest part), found (one of your own lost parts), calm N (fever).
## job NAME, swap_back PERSON, sip N (tea), take KIND|SLOT (out of your bag), give_named PERSON, give_odd, repo_pay N.
## Conditions ("if"): flag F N, min F|day N, bags N, borrowed N, named, worked, bag SLOT|any, wearing SLOT, heat N, tea. A leading ! means not.

const RAID_AT := 60.0
const SHOP := "shop:pawl"
const SHOP_SIZE := 7

var town: TownHost
var poker: Node                                                  # the PokerHost, once the table exists
var talk: Dictionary = {}
var cards: Dictionary = {}
var actors: Dictionary = {}                                      # "@name" -> {at, to, turn, speed, mode, ...}
var car: Dictionary = {"driver": "", "passenger": "", "back_l": "", "back_r": "", "roof_l": "", "roof_r": "", "at": Vector3(22, 0, 2.3), "turn": PI / 2}
var hidden: Dictionary = {}
var _open: Dictionary = {}                                       # person -> [who, node]
var _pending: Dictionary = {}                                    # person -> effect to run after the picture cards
var _calm := 0.0
var _chase_left := 0.0
var _tomas_in := 100.0
var _send := 0.0
var trials: Dictionary = {}
var trial: Trial
var defendant := ""
var _screened := false
var _nudges: Dictionary = {}
var roles: Dictionary = {}                                                     # friends in court: lawyer, prosecutor, juror
var modes: ModesHost
var home: HomeHost
var _spare: Array = []
var shifts: Dictionary = {}
var night: NightHost
var powers: PowersHost
var games: GamesHost
var jobs: JobsHost
var city: CityHost
var _due: Dictionary = {}                                        # person -> seconds left to answer
var _guests: Array[String] = ["The Critic", "Two Mikes", "A vegetarian (he makes exceptions)", "Mrs. Aldgate", "A couple who want someone local", "Sir Roland", "A man eating for one and a half"]


func _ready() -> void:
	talk = World.talk
	trials = JSON.parse_string(FileAccess.get_file_as_string("res://data/trials.json"))
	cards = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))
	Link.from_person.connect(_on_person)
	Link.person_joined.connect(func(_p: String, _b: bool) -> void: share.call_deferred())
	Link.person_left.connect(_on_left)
	for who: String in ["ferris", "rosa", "elbows", "pawl", "roland", "desmond", "critic", "judge", "nigel", "moira", "patella", "hogg", "docker"]:
		World.ensure(who)
	_stock()
	if World.flag("seat") == 1:
		_start_seat()
	elif World.flag("seat") == 2:
		_seat_waits()
	share()


func share() -> void:
	Link.to_all("story", {"flags": World.flags, "heat": World.heat, "car": _riders()})


func set_flag(what: String, to: int) -> void:
	if World.flag(what) == to:
		return
	World.flags[what] = to
	share()
	Link.to_all("event", {"type": "quest", "quest": what, "stage": to})


func heat(by: float) -> void:
	World.heat = clampf(World.heat + by, 0.0, 100.0)
	share()


func tell(person: String, text: String) -> void:
	Link.to_person(person, "event", {"type": "note", "text": text})


func where(person: String) -> Vector3:
	return town.where.get(person, Vector3.ZERO)


func players() -> Array[String]:
	var out: Array[String] = []
	for p: String in Link.roster:
		if Link.here(p) and town.where.has(p):
			out.append(p)
	return out


# ---------------------------------------------------------------- talking

func _near(person: String, who: String) -> bool:
	if who == "whole" and World.flag("chase") == 1:
		return _open.has(person) and _open[person][0] == "whole"
	if who == "repo":
		return jobs != null and jobs.jobs.has(person)
	if World.things.has(who):
		return World.allows(World.things[who]["if"]) and (World.things[who]["at"] as Vector3).distance_to(where(person)) < 5.0
	if who == "seat":
		return actors.has("@seat") and (actors["@seat"]["at"] as Vector3).distance_to(where(person)) < 5.0
	if poker != null and (poker.get("npcs") as Array).has(who):
		return Ways.room(where(person)) == "casino" and World.flag("chase") == 0
	var spot: Array = World.place(who)
	return spot.size() == 4 and Vector3(spot[0], spot[1], spot[2]).distance_to(where(person)) < 5.0


func start_talk(person: String, who: String) -> void:
	if not talk.has(who) or not _near(person, who):
		return
	if not World.things.has(who):
		powers.met(person, who)
	for entry: Array in talk[who]["start"]:
		if Array((entry[0] as String).split(";")).all(func(c: String) -> bool: return _is(person, c.strip_edges())):
			_go(person, who, entry[1])
			return


func _go(person: String, who: String, node: String) -> void:
	_due.erase(person)
	if node == "":
		_open.erase(person)
		Link.to_person(person, "talk", {})
		return
	_open[person] = [who, node]
	var n: Dictionary = talk[who]["nodes"][node]
	for what: String in n.get("do", []):
		_do(person, who, what)
	if not _open.has(person):
		return
	var options: Array = []
	for i in (n["options"] as Array).size():
		var o: Dictionary = n["options"][i]
		if (o.get("if", []) as Array).all(func(c: String) -> bool: return _is(person, c)):
			options.append([i, _filled(person, o["say"])])
	var text: String = n["text"] if n["text"] is String else (n["text"] as Array).pick_random()
	var out := {"who": who, "text": text, "options": options}
	if n.has("time"):
		out["time"] = n["time"]
		_due[person] = float(n["time"]) + 1.0                                # a second's grace for the journey
	if n.has("mash"):
		out["mash"] = (n["mash"] as Array).slice(0, 2)
	Link.to_person(person, "talk", out)


func _late(person: String) -> void:
	_go(person, _open[person][0], talk[_open[person][0]]["nodes"][_open[person][1]]["late"])


## The player's own computer counts how fast they hammer.
func _mashed(person: String, won: bool) -> void:
	if _open.has(person) and (talk[_open[person][0]]["nodes"][_open[person][1]] as Dictionary).has("mash"):
		_go(person, _open[person][0], talk[_open[person][0]]["nodes"][_open[person][1]]["mash"][2 if won else 3])


## Shows the true chance of a check, and names what you would be giving away.
func _filled(person: String, say: String) -> String:
	var a := say.find("{check ")
	if a >= 0:
		var words := say.substr(a + 7, say.find("}", a) - a - 7).split(" ")
		say = say.left(a) + "[%d%%]" % roundi(chance(person, words[0], words[1].to_float()) * 100)
	if say.contains("from your bag") and _cheapest(person) != 0:
		say = say.trim_suffix(".") + " [%s]" % PartCatalog.part_name(World.ledger.kind_of(_cheapest(person))).to_lower()
	return say


func chance(person: String, stat: String, base: float) -> float:
	return clampf(base / 100.0 + World.body(person).stat(stat) * 0.07 + World.body(person).stat("luck") + World.luck_from_tea(person) + PowersHost.persuasion(person, stat, _open[person][0] if _open.has(person) else ""), 0.05, 0.95)


func _pick(person: String, i: int) -> void:
	if not _open.has(person):
		return
	var who: String = _open[person][0]
	var node: String = _open[person][1]
	var options: Array = talk[who]["nodes"][node]["options"]
	if i < 0 or i >= options.size() or not _near(person, who):
		_go(person, who, "")
		return
	var o: Dictionary = options[i]
	if not (o.get("if", []) as Array).all(func(c: String) -> bool: return _is(person, c)):
		return
	for what: String in o.get("do", []):
		_do(person, who, what)
	if o.has("check"):
		var c: Array = o["check"]
		_go(person, who, c[2] if randf() < chance(person, c[0], float(c[1])) else c[3])
	else:
		_go(person, who, o["to"])


func _is(person: String, what: String) -> bool:
	if what == "":
		return true
	if what.begins_with("!"):
		return not _is(person, what.substr(1))
	var w := what.split(" ")
	match w[0]:
		"flag", "min": return World.allows([what])
		"bags": return World.bag(person).size() >= w[1].to_int()
		"stranger": return World.body(person).original_share() < 0.5
		"newface": return World.flag("face_" + person) > 0
		"deal": return World.flag("deal_" + person) == 1
		"nodeal": return World.flag("deal_" + person) != 1
		"named": return _named(person) != 0
		"worked": return World.flag("shift_day") > 0
		"borrowed":
			var n := 0
			for id in World.ledger.parts_at("body:%s/" % person):
				n += 1 if World.ledger.part(id)["owner"] != person and World.ledger.kind_of(id) != "loaner_heart" else 0
			return n >= w[1].to_int()
		"heat": return World.heat >= w[1].to_float()
		"tea": return float(World.cups.get(person, 0.0)) > 0.0
		"bag": return _cheapest(person) != 0 if w[1] == "any" else _in_bag(person, w[1]) != 0
		"kind": return _of_kind(person, w[1]) != 0
		"washing": return not World.ledger.parts_at("laundry:" + person).is_empty()
		"washed": return not World.ledger.parts_at("laundry:" + person).is_empty() and World.flag("wash_" + person) < World.day
		"fresh": return World.flag(w[1] + "_day") != World.day
		"wearing": return World.body(person).part_in(StringName(w[1])) != 0
	push_error("unknown condition: " + what)
	return false


func _in_bag(person: String, slot: String) -> int:
	for id in World.bag(person):
		if PartCatalog.get_kind(World.ledger.kind_of(id))["slot"] == slot:
			return id
	return 0


## Something with a story of its own, for people who want a name on the menu. Never the quest leg.
func _named(person: String) -> int:
	for id in World.bag(person):
		var kind := World.ledger.kind_of(id)
		if not kind.begins_with("plain_") and not kind in ["gold_teeth", "famous_leg", "loaner_heart"]:
			return id
	return 0


func _of_kind(person: String, kind: String) -> int:
	for id in World.bag(person):
		if World.ledger.kind_of(id) == kind:
			return id
	return 0


func _cheapest(person: String, dearest := false) -> int:
	var best := 0
	for id in World.bag(person):
		var v := PartCatalog.value(World.ledger.kind_of(id))
		if best == 0 or (v > PartCatalog.value(World.ledger.kind_of(best))) == dearest:
			best = id
	return best


func _do(person: String, who: String, what: String) -> void:
	var w := what.split(" ")
	match w[0]:
		"set": set_flag(w[1], w[2].to_int())
		"add": set_flag(w[1], World.flag(w[1]) + w[2].to_int())
		"heat": heat(w[1].to_float())
		"give":
			World.touch(World.ledger.create(w[1], w[2] if w.size() > 2 else "house", "bag:" + person))
			tell(person, "%s goes in your bag." % PartCatalog.part_name(w[1]))
		"give_any":
			var id := _cheapest(person)
			if id != 0:
				World.ledger.move(id, "bag:" + w[1])
		"wear_from_bag", "wear_from_me":
			var id := _in_bag(person, w[2]) if w[0] == "wear_from_bag" else World.body(person).part_in(StringName(w[2]))
			if id == 0:
				return
			if w[0] == "wear_from_me":
				World.body(person).lose(StringName(w[2]), "bag:" + w[1])
			World.body(w[1]).lose(StringName(w[2]), "city")
			World.body(w[1]).attach(id, StringName(w[2]))
			World.touch(id)
		"cards":
			var skin: Dictionary = World.ledger.part(World.body("barry").part_in(&"skin"))
			_show_cards(person, w[1], {"owner": "tattoo", "owner_part": World.person_name(skin.get("owner", "house")) + "'s arm"})
			if w[1] == "date":
				World.touch(World.ledger.create("pianist_hand", "barry", "bag:" + person))
		"mend":                                                              # sews your loosest part on for good
			var body := World.body(person)
			var worst := 0
			for socket: StringName in Body.SOCKETS:
				var id := body.part_in(socket)
				if id != 0 and float(World.ledger.part(id)["hold"]) < 0.999 and (worst == 0 or float(World.ledger.part(id)["hold"]) < float(World.ledger.part(worst)["hold"])):
					worst = id
			if worst == 0:
				tell(person, "Nothing is loose. He tightens your ear out of professional pride.")
			else:
				World.ledger.part(worst)["hold"] = 1.0
				World.touch(worst)
				tell(person, "Your %s is on properly now. The hands shake hands." % PartCatalog.part_name(World.ledger.kind_of(worst)).to_lower())
		"found":                                                             # one part you were born with, from the shop or the street
			for from: String in [SHOP, "city", "sea", "police", "ground:", "bag:pawl"]:
				for id in World.ledger.parts_at(from):
					if World.ledger.part(id)["owner"] == person and not World.ledger.part(id).has("cooked"):
						World.ledger.move(id, "bag:" + person)
						World.touch(id)
						tell(person, "Your own %s, in a brown envelope. It's pleased to see you, and trying not to show it." % PartCatalog.part_name(World.ledger.kind_of(id)).to_lower())
						return
			tell(person, "Nothing of yours has been handed in. She stamps your sleeve anyway.")
		"fever": night.add(person, w[1].to_float())
		"new_face", "old_face":
			var now := World.flag("face_" + person)
			var next := 0 if w[0] == "old_face" else [1, 2, 3, 4, 5, 6].filter(func(n: int) -> bool: return n != now).pick_random() as int
			World.flags["face_" + person] = next
			World.flags["life_" + person] = World.day
			if World.flag("faced_" + person) == 0 or World.flag("chase") == 0:
				heat(-World.heat)
			World.flags["faced_" + person] = 1
			share()
			Link.to_all("event", {"type": "face", "who": person})
		"hour":                                                              # a piece of last night comes back
			_show_cards(person, "h_" + w[1])
			set_flag("h_" + w[1], 1)
			set_flag("hours", World.flag("hours") + 1)
			if World.flag("night") < 3:
				set_flag("night", 2 if World.flag("hours") >= 4 else 1)
		"mode":
			var no := modes.begin(w[1])
			if no != "":
				tell(person, no)
		"build_other": _build_other()
		"final":
			if World.flag("chase") == 1 or not (poker as PokerHost).between_hands():
				tell(person, "There's a hand going on downstairs. It'd be rude.")
				return
			_build_other()
			for f: String in ["final_us", "final_them"]:
				set_flag(f, 0)
			set_flag("final", 1)
			(poker as PokerHost).move_table()
		"ending": _ending(person, w[1])
		"deal":
			World.flags["deal_" + person] = w[1].to_int()
			share()
		"from_police":
			var n := 0
			for id in World.ledger.parts_at("police").slice(0, 6):
				World.ledger.move(id, "bag:" + person)
				World.touch(id)
				n += 1
			tell(person, "You take back %d of your things. One of them had been promoted to sergeant." % n if n > 0 else "They haven't got anything of yours. You're almost hurt. You take a pencil.")
		"job": jobs.begin.call_deferred(person, w[1])
		"swap_back": city.swap_back(person, w[1])
		"sip": World.cups[person] = float(World.cups.get(person, 0.0)) + w[1].to_float()
		"give_named":
			if _named(person) != 0:
				World.ledger.move(_named(person), "bag:" + w[1])
		"give_odd":
			var kinds := PartCatalog.kinds().keys().filter(func(k: String) -> bool: return not PartCatalog.get_kind(k)["slot"] in ["heart", "head", "brain"] and k != "famous_leg")
			_do(person, who, "give %s stamp" % kinds.pick_random())
		"repo_pay":
			for i in w[1].to_int():
				_do(person, who, "give %s roland" % ["plain_arm", "plain_leg", "plain_kidney", "plain_ear", "plain_foot"].pick_random())
		"take":
			var id := _cheapest(person) if w[1] == "any" else (_of_kind(person, w[1]) if _of_kind(person, w[1]) != 0 else _in_bag(person, w[1]))
			if id != 0:
				World.ledger.move(id, "city")
				World.touch(id)
		"hand_over": World.body(person).lose(&"hand_l", "house")
		"take_off": World.body(person).lose(StringName(w[1]), "kept:%s:%s" % [w[2], person])
		"return_kept":
			for id in World.ledger.parts_at("kept:%s:%s" % [w[1], person]):
				World.ledger.move(id, "bag:" + person)
		"wear_kind":
			for id in World.ledger.parts_at("bag:" + w[1]):
				World.body(w[1]).lose(StringName(w[2]), "city")
				World.body(w[1]).attach(id, StringName(w[2]))
				World.touch(id)
				return
		"stomach_back":
			for id in World.ledger.parts_at("date:"):
				var owner := World.ledger.place_of(id).trim_prefix("date:")
				if not World.body(owner).attach(id, &"stomach", "born"):
					World.ledger.move(id, "bag:" + owner)
				World.touch(id)
		"calm": night.add(person, -w[1].to_float())
		"today": World.flags[w[1] + "_day"] = World.day
		"give_slot", "give_kind":
			var id := _in_bag(person, w[2]) if w[0] == "give_slot" else _of_kind(person, w[1])
			if id != 0:
				World.ledger.move(id, "bag:" + w[1] if w[0] == "give_slot" else w[2])
				if w[0] == "give_slot":
					for socket: StringName in Body.SOCKETS:
						if Body.SOCKETS[socket] == w[2] and World.body(w[1]).part_in(socket) != 0 and String(socket).ends_with("_l"):
							_spare = [id, socket]
		"take_from":
			for id in World.body(w[1]).lose(StringName(w[2]), "bag:" + person):
				tell(person, "%s goes in your bag. It takes a bow." % PartCatalog.part_name(World.ledger.kind_of(id)))
			if not _spare.is_empty():
				World.body(w[1]).attach(_spare[0], _spare[1])
				World.touch(_spare[0])
				_spare = []
		"trial": _open_trial(person, w[1])
		"shift": _open_shift(person)
		"laundry": night.laundry(person, w[1])
		"market": _market(person)
		"game": games.open(person, w[1])
		"trade": Link.to_person(person, "event", {"type": "trade"})
		"evidence":
			var id := _cheapest(person, true)
			if id != 0:
				World.ledger.move(id, "police")
				tell(person, "Evidence: one %s. The receipt is very neat." % PartCatalog.part_name(World.ledger.kind_of(id)).to_lower())
		"let_go": end_chase("")
		"expose": _expose()
		"return_stolen": _return_stolen(person)
		"seat_back":
			for id in World.ledger.parts_at("roam:seat"):
				if not World.body(World.ledger.part(id)["owner"]).attach(id, &"buttocks", "born"):
					World.ledger.move(id, "bag:" + person)
				World.touch(id)
			actors.erase("@seat")
			Link.to_all("event", {"type": "gone", "who": "@seat"})
		"free_seat":
			for id in World.ledger.parts_at("roam:seat"):
				World.ledger.move(id, "sea")
			actors.erase("@seat")
			Link.to_all("event", {"type": "gone", "who": "@seat"})
		_: push_error("unknown effect: " + what)


## How the Other You plays: the way you did. Needs a few hands before it is sure.
func habits() -> Dictionary:
	var bets := float(World.flag("hab_bet"))
	var moves := bets + World.flag("hab_check") + World.flag("hab_fold")
	return {"bluff": (World.flag("hab_bluff") + 1.5) / (bets + 8.0), "brave": clampf((bets + 4.0) / (moves + 8.0), 0.15, 0.9), "cheat": clampf(World.flag("hab_swap") / (moves + 8.0) * 2.0, 0.0, 0.35), "leaky": 0.5}


## Everything anybody lost to the House goes up the stairs and is sewn together. Shops and friends keep what they have.
func _build_other() -> void:
	var b := World.body("other")
	for id in World.ledger.parts_at(""):
		var p: Dictionary = World.ledger.part(id)
		var at: String = p["place"]
		if not Link.roster.has(p["owner"]) or at.begins_with("body:") or at.begins_with("table:") or at.begins_with("shop:") or at.begins_with("court:") or at == "police" or (at.begins_with("bag:") and Link.roster.has(at.trim_prefix("bag:"))):
			continue
		for socket in b.missing():
			if Body.SOCKETS[socket] == PartCatalog.get_kind(p["kind"])["slot"] and socket != &"heart" and b.attach(id, socket, "sewn", 0.9):
				World.touch(id)
				break
	for socket: StringName in [&"head", &"eye_l", &"ear_l", &"arm_l", &"hand_l", &"kidney_l"]:     # the least it can be made of
		if b.part_in(socket) == 0:
			var id := World.ledger.create("plain_" + str(Body.SOCKETS[socket]), "house", "city")
			if b.attach(id, socket, "staples"):
				World.touch(id)


func _final_hand(winner: String) -> void:
	set_flag("final_them" if winner == "other" else "final_us", World.flag("final_them" if winner == "other" else "final_us") + 1)
	var us := World.flag("final_us")
	var them := World.flag("final_them")
	var left := World.body("other").original_count(Link.roster.keys())
	if us < 3 and them < 3 and not (us > 0 and left == 0):
		Link.to_all("event", {"type": "note", "text": "You %d, the Other You %d. First to three." % [us, them]})
		return
	var won := us >= 3 or them < 3
	set_flag("final", 2 if won else 0)
	(poker as PokerHost).move_table()
	if won:
		Link.to_all("event", {"type": "note", "text": "It hasn't got anything left that's yours. It puts its cards down." if us < 3 else "Three hands. It puts its cards down. It looks relieved."})
	else:
		for p in players():
			_show_cards(p, "up_lost")
	World.save_game()


## Ways it can end. Nothing is taken away afterwards: the city is still there in the morning.
func _ending(person: String, which: String) -> void:
	for p in players():
		_show_cards(p, "end_" + which)
	set_flag("end_" + which, 1)
	set_flag("final", 0)
	set_flag("night", 9)
	set_flag("rent_over", 1)
	var all: Array = Link.roster.keys()
	if which == "new":
		for socket: StringName in Body.SOCKETS:                                  # it is you now, by law
			var id := World.body(person).part_in(socket)
			if id != 0:
				World.ledger.part(id)["owner"] = person
				World.touch(id)
	if which == "heart":
		for p: String in all:
			var b := World.body(p)
			b.lose(&"heart", "sea")
			b.attach(World.ledger.create("plain_heart", p, "city"), &"heart", "born")
			World.touch(b.part_in(&"heart"))
	if which in ["heart", "free", "trial"]:                                      # everything you ever lost, unless a friend is wearing it
		for id in World.ledger.parts_at(""):
			var at: String = World.ledger.part(id)["place"]
			var holder := at.trim_prefix("body:").trim_prefix("bag:").get_slice("/", 0)
			if all.has(World.ledger.part(id)["owner"]) and not all.has(holder) and not at.begins_with("table:") and World.ledger.kind_of(id) != "loaner_heart":
				World.ledger.move(id, "bag:" + str(World.ledger.part(id)["owner"]))
				World.touch(id)
	if which == "other":
		World.touch(World.ledger.create("plain_heart", "other", "body:other/heart"))
	World.save_game()


func _show_cards(person: String, which: String, fill := {}) -> void:
	var out: Array = []
	for line: String in cards[which]:
		out.append(line.format(fill))
	Link.to_person(person, "event", {"type": "cards", "lines": out})


# ---------------------------------------------------------------- messages from players

func _on_person(person: String, kind: String, data: Dictionary) -> void:
	match kind:
		"look": share()
		"talk":
			if data.has("who"):
				start_talk(person, str(data["who"]))
			elif data.has("mash"):
				_mashed(person, data["mash"] == true)
			else:
				_pick(person, int(data.get("pick", -1)))
		"trade": _trade(person, data)
		"court": _court(person, data)
		"kitchen": _kitchen(person, data)
		"cook": _cook(person, data)
		"sell": _sell(person, data)
		"car": _car(person, str(data.get("do", "")))
		"grab": _grab(person, str(data.get("what", "")))
		"crash":
			if car["driver"] == person:
				for who: String in _riders():
					if who != "":
						var up := 1.6 if str(Car.SEATS.find_key(Car.SEATS.values()[_riders().find(who)])).begins_with("roof") else 1.0
						town.sneeze(who, clampf(float(data.get("force", 0.3)) * up, 0.0, 1.0))
						if who != person and float(data.get("force", 0.3)) > 0.5:
							Link.to_all("event", {"type": "bonnet", "who": who})
		"bump":
			if car["driver"] == person:
				_bump(str(data.get("what", "")))
		"hide":
			if data.get("on", false) and World.body(person).has_kind("lighthouse_eye"):
				tell(person, "You get in the wardrobe. The wardrobe lights up like a chapel. A ship turns towards it. You get out.")
			elif data.get("on", false):
				var seen := false
				for a: String in actors:
					seen = seen or (actors[a].get("mode", "") == "chase" and (actors[a]["at"] as Vector3).distance_to(where(person)) < 5.0)
				if seen:
					tell(person, "They're looking straight at you. And at the wardrobe.")
				else:
					hidden[person] = true
					Link.to_person(person, "event", {"type": "hidden", "on": true})
			else:
				hidden.erase(person)
				Link.to_person(person, "event", {"type": "hidden", "on": false})


func _on_left(person: String) -> void:
	_open.erase(person)
	_due.erase(person)
	hidden.erase(person)
	shifts.erase(person)
	if person == defendant:                                                # the court waits; you can start again
		_close_court()
	for seat: String in Car.SEATS:
		if car[seat] == person:
			car[seat] = ""
	share()


# ---------------------------------------------------------------- the car

## Who sits where, in the order of Car.SEATS. Empty seats are "".
func _riders() -> Array:
	return Car.SEATS.keys().map(func(seat: String) -> String: return car[seat])


func _car(person: String, what: String) -> void:
	if what == "out" or person in _riders():
		for seat: String in Car.SEATS:
			if car[seat] == person:
				car[seat] = ""
	elif what == "in" and where(person).distance_to(car["at"]) < 5.0:
		for seat: String in Car.SEATS:
			if car[seat] == "":
				car[seat] = person
				break
	share()


## The driver's computer noticed it hit somebody. Things come off, nobody dies, everybody complains.
func _bump(what: String) -> void:
	if what.begins_with("ped"):
		heat(5)
		Link.to_all("event", {"type": "bump", "number": what.trim_prefix("ped").to_int()})
	elif what == "@seat" and World.flag("seat") == 1:
		_seat_caught(car["driver"])
	elif what == "@tomas":
		_tomas_caught(car["driver"])
	elif actors.has(what) and actors[what].get("mode", "") == "chase" and float(actors[what].get("out", 0.0)) <= 0.0:
		actors[what]["out"] = 9.0
		heat(4)
		Link.to_all("event", {"type": "knocked", "who": what})


# ---------------------------------------------------------------- things that move by themselves

func _actor(who: String, at: Vector3, mode: String) -> Dictionary:
	actors[who] = {"at": at, "turn": 0.0, "speed": 0.0, "mode": mode}
	return actors[who]


func _process(delta: float) -> void:
	for p: String in _due.keys():
		_due[p] = float(_due[p]) - delta
		if float(_due[p]) <= 0.0:
			_late(p)
	_calm = maxf(0.0, _calm - delta)
	if World.heat > 0.0 and World.flag("chase") == 0:
		World.heat = maxf(0.0, World.heat - delta * 0.05)
	if car["driver"] != "" and town.where.has(car["driver"]):
		car["at"] = town.where[car["driver"]]
	_run_chase(delta)
	_run_seat(delta)
	_run_tomas(delta)
	for p: String in shifts:
		var k: Kitchen = shifts[p]
		var was := k.order
		k.step(delta)
		if k.order != was:
			_share_shift(p)
	_send += delta
	if _send > 0.08:
		_send = 0.0
		for who: String in actors:
			var a: Dictionary = actors[who]
			Link.stream_as(who, [a["at"], a["turn"], a["speed"], 0 if float(a.get("out", 0.0)) > 0.0 else 1])


func _step(a: Dictionary, goal: Vector3, speed: float, delta: float) -> void:
	var here: Vector3 = a["at"]
	var d := goal - here
	d.y = 0.0
	var go := minf(speed * delta, d.length())
	if d.length() > 0.01:
		a["turn"] = lerp_angle(a["turn"], atan2(d.x, d.z), 1.0 - exp(-8.0 * delta))
		here += d.normalized() * go
	here.y = 0.15 if Ways.room(here) != "" or absf(here.z) > 3.4 else 0.0
	a["at"] = here
	a["speed"] = speed if d.length() > 0.1 else 0.0


# ---------------------------------------------------------------- police

## Called by the table after each hand. It is an illegal game, after all.
func after_hand(npcs: Array, winner := "") -> void:
	if World.flag("final") == 1:
		_final_hand(winner)
		return
	for p in players():
		if npcs.has(p):
			powers.after_hand(p)
	heat(12.0 if npcs.has("dave") else 5.0)
	if World.heat >= RAID_AT and World.flag("chase") == 0 and _calm <= 0.0:
		raid()


func caught_cheating() -> void:
	heat(6)


## Dave takes Lenny's chair now and then. He is a policeman.
func wants_dave() -> bool:
	return World.flag("dave_out") == 0 and World.hands_played >= 2 and World.hands_played % 5 in [2, 3, 4]


func _expose() -> void:
	if World.flag("dave_out") == 0:
		set_flag("dave_out", 1)
		heat(-20)
		if poker != null:
			poker.call("share_table")


func raid() -> void:
	set_flag("chase", 1)
	_chase_left = 75.0
	for p in players():
		if World.flag("deal_" + p) == 1:                                    # somebody told them
			World.touch(World.ledger.create(["plain_eye", "plain_hand", "plain_kidney"].pick_random(), "whole", "bag:" + p))
			tell(p, "There's something in your coat that wasn't there before. Nobody seems to be chasing you. Try to look out of breath.")
			if players().size() > 1 and randf() < 0.3:
				World.flags["deal_" + p] = 9
				Link.to_all("event", {"type": "note", "text": "A notebook falls out of somebody's coat. It's very neat. It says: %s. They all turn round." % World.person_name(p)})
	var warned := World.flag("rosa_kind") >= 3
	Link.to_all("event", {"type": "raid", "warned": warned})
	if poker != null:
		poker.call("clear_out")
	var far := 9.0 if warned else 0.0                                    # friends in low places buy you a few seconds
	_actor("@constable#1", Vector3(-1.5, 0.15, 4.4 - far * 0.3), "chase")["wait"] = 2.0 + far
	_actor("@constable#2", Vector3(1.5, 0.15, 4.0 - far * 0.3), "chase")["wait"] = 3.0 + far
	_actor("@whole", Vector3(0, 0.15, 3.0), "chase")["wait"] = 4.0 + far


func _run_chase(delta: float) -> void:
	if World.flag("chase") == 0:
		return
	_chase_left -= delta
	var free: Array[String] = []
	for p in players():
		if not hidden.has(p) and not _open.has(p) and World.flag("deal_" + p) != 1:
			var lost := true
			for a: String in actors:
				lost = lost and (actors[a]["mode"] != "chase" or powers.slips_away(p, actors[a]["at"], 75.0 - _chase_left))
			if not lost:
				free.append(p)
	var nearest := INF
	for who: String in actors:
		var a: Dictionary = actors[who]
		if a["mode"] != "chase":
			continue
		a["wait"] = float(a.get("wait", 0.0)) - delta
		a["out"] = maxf(0.0, float(a.get("out", 0.0)) - delta)
		if a["wait"] > 0.0 or a["out"] > 0.0:
			a["speed"] = 0.0
			continue
		var target := ""
		for p in free:
			if target == "" or where(p).distance_to(a["at"]) < where(target).distance_to(a["at"]):
				target = p
		if target == "":                                                  # nobody in sight: look behind the curtains
			a["speed"] = 0.0
			a["turn"] = float(a["turn"]) + delta * 1.5
			continue
		var away := where(target).distance_to(a["at"])
		nearest = minf(nearest, away)
		_step(a, Ways.next(a["at"], where(target)), 1.7 if who == "@whole" else 3.35, delta)
		var driving: bool = target in _riders()
		if away < 1.15 and not driving and _blocked_with_face(target, who):
			return
		if away < 1.15 and not driving:
			if who.begins_with("@collector"):
				_do(target, "tibia", "give_any tibia")
				tell(target, "He takes something from your bag, straightens your collar, and hands you a survey.")
				end_chase("")
			else:
				_open[target] = ["whole", "caught"]
				_go(target, "whole", "caught")
			return
	if _chase_left <= 0.0 or (nearest > 30.0 and nearest < INF and _chase_left < 60.0) or (free.is_empty() and _open.is_empty() and _chase_left < 58.0):
		end_chase("They've gone back to the station to fill in a form about it.")


## Somebody else's face in the bag takes the blow. It lands in the street, where you can go back for it.
func _blocked_with_face(person: String, who: String) -> bool:
	var id := _of_kind(person, "understudy_face")
	if id == 0:
		return false
	var at := where(person)
	World.ledger.move(id, "ground:%.2f,%.2f,%.2f" % [at.x, maxf(at.y, 0.0) + 0.05, at.z])
	World.touch(id)
	actors[who]["out"] = 7.0
	heat(3)
	Link.to_all("event", {"type": "knocked", "who": who})
	tell(person, "You hold up %s's face. It takes the punch for you, and says \"Ow\" in a voice you know. Everybody stops to look at it. RUN." % World.person_name(World.ledger.part(id)["owner"]))
	return true


func end_chase(why: String) -> void:
	if World.flag("chase") == 0:
		return
	World.flags["chase"] = 0
	World.heat = minf(World.heat, 25.0)
	_calm = 120.0
	for who: String in actors.keys():
		if actors[who]["mode"] == "chase":
			actors.erase(who)
			Link.to_all("event", {"type": "gone", "who": who})
	for p: String in hidden.keys():
		hidden.erase(p)
		Link.to_person(p, "event", {"type": "hidden", "on": false})
	share()
	Link.to_all("event", {"type": "calm", "text": why})
	if poker != null:
		poker.call("come_back")


# ---------------------------------------------------------------- nights

## One strange thing per night at most, and never while something else is going on.
func new_day() -> void:
	home.new_day()
	if World.flag("night") == 0:
		set_flag("night", 1)
	powers.new_day()
	_stock()
	World.flags.erase("sold_today")
	for f: String in World.flags.keys():
		if f.begins_with("glut_"):
			World.flags.erase(f)
	for p in players():
		if World.flag("face_" + p) > 0 and World.flag("life_" + p) < World.day:
			_borrowed_life(p)
	if World.flag("alibi") == 1:
		set_flag("alibi", 2)
	for id in World.ledger.parts_at("court:"):                             # paperweights have served their time
		if World.day >= World.flag("court_until"):
			World.ledger.move(id, "bag:" + World.ledger.place_of(id).trim_prefix("court:"))
			set_flag("court", 9)
	var who: String = players().pick_random() if not players().is_empty() else Link.me
	var body := World.body(who)
	if city.new_day():
		return
	if World.flag("seat") == 0 and World.day >= 2 and World.ledger.part(body.part_in(&"buttocks")).get("owner", "") == who:
		body.lose(&"buttocks", "roam:seat")
		set_flag("seat", 1)
		_start_seat()
		_show_cards(who, "seat")
	elif World.flag("survey") == 0 and World.day >= 3 and (randf() < 0.35 or World.day >= 6):
		for socket: StringName in [&"kidney_l", &"ear_l", &"nose", &"kneecaps", &"ear_r"]:
			if body.part_in(socket) != 0:
				var part := PartCatalog.part_name(body.kind_in(socket)).to_lower()
				body.lose(socket, "crate:" + who)
				set_flag("survey", 1)
				_show_cards(who, "theft", {"part": part})
				return
	elif World.flag("court") == 0 and World.day >= 5:
		set_flag("court", 1)
		_show_cards(who, "summons")
	elif World.flag("stomach") == 0 and World.day >= 7 and World.ledger.part(body.part_in(&"stomach")).get("owner", "") == who:
		body.lose(&"stomach", "date:" + who)
		set_flag("stomach", 1)
		_show_cards(who, "stomach")
	elif World.flag("head") == 0 and World.day >= 9:
		set_flag("head", 1)
		_show_cards(who, "head")


## A new face comes with its old life, and your old face is out there having one of its own.
func _borrowed_life(person: String) -> void:
	World.flags["life_" + person] = World.day + randi_range(1, 2)
	match randi() % 6:
		0:
			_do(person, "roland", "give_any roland")
			tell(person, "There's a man at the door. Your new face owes him money. He takes something from your bag and says it was always a pleasure.")
		1:
			_do(person, "house", "give plain_liver ruth")
			tell(person, "A woman hugs you in the street. She was married to your face. She's brought you a liver. \"You never ate,\" she says.")
		2:
			heat(14)
			tell(person, "\"THAT'S HIM!\" shouts somebody. It isn't you. It's your face. It turns out it did a bank.")
		3:
			_do(person, "house", "give plain_hand house")
			tell(person, "Your OLD face has been seen doing good deeds. Somebody sends you a hand, to shake. You don't know what you did. You're a lovely man.")
		4:
			heat(-10)
			tell(person, "Your old face was arrested last night. It confessed to everything you ever did. It sounded relieved.")
		5:
			night.add(person, 6)
			tell(person, "You meet yourself, outside the diner. You both say sorry. You both go left.")


func _return_stolen(person: String) -> void:
	for id in World.ledger.parts_at("crate:"):
		var owner := World.ledger.place_of(id).trim_prefix("crate:")
		World.ledger.move(id, "bag:" + (owner if Link.here(owner) else person))
		tell(person, "Your %s is in the bag. It smells of aftershave." % PartCatalog.part_name(World.ledger.kind_of(id)).to_lower())


## Mr. Tibia looks out of the window for four seconds out of every nine.
static func tibia_looks_away(clock: float) -> bool:
	return fposmod(clock, 9.0) > 5.0


func _grab(person: String, what: String) -> void:
	match what:
		"crate":
			if where(person).distance_to(Vector3(12.6, 0.15, -57.8)) > 4.0:
				return
			if World.ledger.parts_at("crate:").is_empty():
				tell(person, "A crate of other people's knees. None of them are yours.")
			else:
				var clean := tibia_looks_away(World.clock)
				_return_stolen(person)
				set_flag("survey", 9)
				if clean:
					tell(person, "He's admiring the view. You were never here. You leave the survey: two stars.")
				elif World.flag("chase") == 0:
					tell(person, "\"I did ask about the crate,\" says Mr. Tibia, and folds his newspaper.")
					World.flags["chase"] = 1
					_chase_left = 40.0
					_actor("@collector#1", Vector3(7.0, 0.15, -58.0), "chase")["wait"] = 1.5
					share()
		"seat":
			if actors.has("@seat") and (actors["@seat"]["at"] as Vector3).distance_to(where(person)) < 4.0:
				if World.flag("seat") == 1:
					_seat_caught(person)
				else:
					start_talk(person, "seat")
		"tomas":
			if actors.has("@tomas") and (actors["@tomas"]["at"] as Vector3).distance_to(where(person)) < 4.0:
				_tomas_caught(person)
		"skin":                                                             # the crank of the washing line
			if World.flag("line") == 0 and where(person).distance_to(Vector3(-19, 0.15, -5)) < 4.0:
				set_flag("line", 1)
				heat(6)
				World.touch(World.ledger.create("plain_skin", "elbows", TownHost.ground(Vector3(-18.6, 0.15, -4.3))))
				tell(person, "The line squeaks. A skin flops down onto the pavement and lies there, embarrassed.")


# ---------------------------------------------------------------- the runaway

func _start_seat() -> void:
	_actor("@seat", Ways.at(60.0), "seat")["s"] = 60.0


func _seat_waits() -> void:
	_actor("@seat", Vector3(17.6, 0.15, 4.9), "wait")["turn"] = 0.0


func _run_seat(delta: float) -> void:
	if not actors.has("@seat") or actors["@seat"]["mode"] != "seat":
		return
	var a: Dictionary = actors["@seat"]
	var speed := 4.9
	var dodge := 0.0
	for p in players():
		var d := where(p).distance_to(a["at"])
		if d < 7.0 and not p in _riders():           # they see you coming, somehow
			speed = 5.6
			dodge = 2.4 if (where(p) - (a["at"] as Vector3)).dot(Vector3(cos(a["turn"]), 0, -sin(a["turn"]))) < 0.0 else -2.4
	a["s"] = fposmod(float(a["s"]) + speed * delta, Ways.length())
	a["side"] = lerpf(float(a.get("side", 0.0)), dodge + sin(float(a["s"]) * 0.15), 1.0 - exp(-2.5 * delta))
	var ahead := Ways.at(float(a["s"]) + 0.5) - Ways.at(float(a["s"]))
	if ahead.length() > 0.01:
		a["turn"] = lerp_angle(a["turn"], atan2(ahead.x, ahead.z), 1.0 - exp(-6.0 * delta))
	a["at"] = Ways.at(a["s"]) + Vector3(cos(a["turn"]), 0, -sin(a["turn"])) * float(a["side"])
	a["speed"] = speed


func _seat_caught(person: String) -> void:
	set_flag("seat", 2)
	_seat_waits()
	Link.to_all("event", {"type": "caught_seat", "who": person})


# ---------------------------------------------------------------- Little Tomas

func _run_tomas(delta: float) -> void:
	if not actors.has("@tomas"):
		_tomas_in -= delta * (2.0 if players().any(func(p: String) -> bool: return World.body(p).has_kind("gold_teeth")) else 1.0)
		if _tomas_in > 0.0 or World.flag("chase") == 1:
			return
		_tomas_in = randf_range(140, 260)
		for p in players():
			if Ways.room(where(p)) == "" and _cheapest(p) != 0 and not p in _riders() and not _open.has(p):
				var a := _actor("@tomas", where(p) + Vector3([-5.0, 5.0].pick_random(), 0, 0), "creep")
				a["mark"] = p
				a["t"] = 0.0
				Link.to_person(p, "event", {"type": "subtitle", "text": "Something small is walking behind you."})
				return
		return
	var a: Dictionary = actors["@tomas"]
	a["t"] = float(a["t"]) + delta
	var mark: String = a["mark"]
	if a["mode"] == "creep":
		if not Link.here(mark) or Ways.room(where(mark)) != "" or float(a["t"]) > 25.0:
			_tomas_gone()
			return
		var away := where(mark).distance_to(a["at"])
		_step(a, Ways.next(a["at"], where(mark)), 3.4 if away > 1.2 else 0.0, delta)
		if away <= 1.3 and not a.has("tug"):
			a["tug"] = 2.6
			Link.to_person(mark, "event", {"type": "subtitle", "text": "A hand is resting on your bag. It isn't one of yours."})
		if a.has("tug"):
			a["tug"] = float(a["tug"]) - delta
			if float(a["tug"]) <= 0.0:
				var id := _cheapest(mark)
				if id == 0:
					_tomas_gone()
					return
				World.ledger.move(id, "tomas", "bag:" + mark)
				a["mode"] = "flee"
				a["t"] = 0.0
				a["s"] = Ways.along(a["at"])
				a["way"] = 1.0 if randf() < 0.5 else -1.0
				Link.to_person(mark, "event", {"type": "note", "text": "Little Tomas has your %s.\nNobody has ever seen the rest of him. Get after it!" % PartCatalog.part_name(World.ledger.kind_of(id)).to_lower()})
	else:
		a["s"] = float(a["s"]) + delta * 4.3 * float(a["way"])
		_step(a, Ways.at(a["s"]) + Vector3(0, 0, sin(float(a["t"]) * 1.7) * 1.8), 4.6, delta)
		if float(a["t"]) > 28.0:
			for id in World.ledger.parts_at("tomas"):
				World.ledger.move(id, SHOP)                              # you can always buy it back
			Link.to_person(mark, "event", {"type": "subtitle", "text": "The hand is gone. Captain Pawl may have something new in the window."})
			_tomas_gone()


func _tomas_caught(person: String) -> void:
	if not actors.has("@tomas"):
		return
	var mark: String = actors["@tomas"]["mark"]
	for id in World.ledger.parts_at("tomas"):
		World.ledger.move(id, "bag:" + mark)
	tell(person, "Got him! He shakes your hand, waves, and counts your fingers. You count them too.")
	_tomas_gone()


func _tomas_gone() -> void:
	actors.erase("@tomas")
	Link.to_all("event", {"type": "gone", "who": "@tomas"})


# ---------------------------------------------------------------- Captain Pawl

func _stock() -> void:
	var have := World.ledger.parts_at(SHOP)
	if have.size() >= SHOP_SIZE and World.day > 1:
		World.ledger.move(have.pick_random(), "city")
	var kinds := PartCatalog.kinds().keys().filter(func(k: String) -> bool: return not PartCatalog.get_kind(k)["slot"] in ["heart", "head", "brain"])
	while World.ledger.parts_at(SHOP).size() < SHOP_SIZE:
		World.touch(World.ledger.create(kinds.pick_random(), ["pawl", "ferris", "rosa", "tibia", "elbows"].pick_random(), SHOP))


## What he wants for a part. Charm helps a little.
func price(person: String, id: int) -> int:
	return ceili(PartCatalog.value(World.ledger.kind_of(id)) * clampf(1.2 - 0.05 * World.body(person).stat("charm"), 0.95, 1.4))


func _trade(person: String, data: Dictionary) -> void:
	if not _near(person, "pawl"):
		return
	var want := int(data.get("take", 0))
	if want == 0:
		var stock: Array = []
		for id in World.ledger.parts_at(SHOP):
			stock.append([id, price(person, id)])
		Link.to_person(person, "shop", {"stock": stock})
		return
	if World.ledger.place_of(want) != SHOP or not data.get("give") is Array:
		return
	var sum := 0
	var give: Dictionary = {}
	for id: Variant in (data["give"] as Array).slice(0, 40):
		if id is int and World.ledger.place_of(id) == "bag:" + person:
			give[id] = true
	for id: int in give:
		sum += PartCatalog.value(World.ledger.kind_of(id))
	if sum < price(person, want):
		tell(person, "\"I'm a pirate,\" says Pawl, \"not a charity.\"")
		return
	for id: int in give:
		World.ledger.move(id, SHOP)
	World.ledger.move(want, "bag:" + person)
	World.save_game()
	_trade(person, {})


# ---------------------------------------------------------------- court

func _open_trial(person: String, which: String) -> void:
	if trial != null:
		tell(person, "The court is busy with somebody else.")
		return
	var found: Array[String] = []
	for e: String in trials[which]["evidence"]:
		if World.flag("ev_" + e) == 1:
			found.append(e)
	var body := World.body(person)
	var all := trials
	if which == "clive" and World.flag("cl_fake") == 1:                     # you did sell him an elbow
		all = trials.duplicate(true)
		var l: Dictionary = all["clive"]["witnesses"][1]["lines"][1]
		l["press"] = (l["press"] as String).replace("\"Fifty-three,\" he says.", "\"Fifty-three,\" he says. \"It bends.\"")
	trial = Trial.new(which, all, found, {"charm": body.stat("charm"), "nerve": body.stat("nerve"), "focus": body.stat("focus")}, body.part_in(&"tongue") == 0)
	defendant = person
	_nudges.clear()
	roles.clear()
	_open.erase(person)
	Link.to_person(person, "talk", {})
	_share_trial()


func _share_trial() -> void:
	var v := trial.view()
	v["defendant"] = defendant
	v["name"] = World.person_name(defendant)
	for p: String in roles.keys():                                         # somebody's connection fell out of the window
		if not Link.here(p):
			roles.erase(p)
	v["roles"] = roles.duplicate()
	for p in players():                                                    # friends in the room can watch
		if p == defendant or Ways.room(where(p)) == "court":
			Link.to_person(p, "court", v)
	var on_stand := ""
	if trial.phase == "witness":
		on_stand = "@" + str(trial.data["witnesses"][trial.witness].get("body", ["crumb", "dave"][mini(trial.witness, 1)]))
	if trial.id == "clive" and trial.witness == 1 and trial.line == 1 and not _screened:     # somebody has to look
		_screened = true
		var watching := players().filter(func(p: String) -> bool: return p != defendant and Ways.room(where(p)) == "court")
		if not watching.is_empty():
			var p: String = watching.pick_random()
			tell(p, "The Inspector beckons. YOU're the second witness. You go behind the screen.\n\nIt has a little hat on. It nods at you. You will never be able to describe this.\n\nNobody else can see this message. Go on. Tell them.")
	for who in _witnesses(on_stand):
		if who == on_stand and not actors.has(who):
			_actor(who, Vector3(25.6, 0.45, 13.4), "stand")["turn"] = 2.6
		elif who != on_stand and actors.has(who):
			actors.erase(who)
			Link.to_all("event", {"type": "gone", "who": who})


func _witnesses(also: String) -> Array:
	var out := actors.keys().filter(func(a: String) -> bool: return actors[a]["mode"] == "stand")
	if also != "" and not out.has(also):
		out.append(also)
	return out


## A friend in the court room takes a part in it. One lawyer, one prosecutor, any number of jurors.
func _court_role(person: String, data: Dictionary) -> void:
	match str(data.get("do", "")):
		"role":
			var role := str(data.get("role", ""))
			if trial.phase == "done" or role not in ["lawyer", "prosecutor", "juror"] or roles.has(person) or (role != "juror" and roles.values().has(role)):
				return
			roles[person] = role
			trial.said = World.person_name(person) + {"lawyer": " puts on a wig and is now a lawyer. That's the whole exam.", "prosecutor": " takes the prosecutor's chair. It's still warm. He's under it.", "juror": " squeezes into the jury box, onto somebody's lap."}[role]
		"lead":
			if roles.get(person, "") != "prosecutor" or not trial.lead():
				return
			trial.said = "%s, for the prosecution: \"%s\" The witness warms to it." % [World.person_name(person), ["And was it WORSE than that?", "Show the jury where it hurt. Show them again.", "Would you call it the worst thing you've ever seen? Would you like to?"].pick_random()]
		"vote":
			if roles.get(person, "") != "juror" or trial.phase == "done":
				return
			trial.votes[person] = bool(data.get("for", true))
		_:
			return
	_share_trial()


func _court(person: String, data: Dictionary) -> void:
	if trial != null and person != defendant and Ways.room(where(person)) == "court" and data.get("do", "") in ["role", "lead", "vote"]:
		_court_role(person, data)
		return
	if trial != null and person == defendant and data.get("do", "") == "fire":
		for p: String in roles.keys():
			if roles[p] == "lawyer":
				roles.erase(p)
				trial.said = "%s is fired, and has to give the wig back." % World.person_name(p)
		_share_trial()
		return
	if trial != null and person != defendant and data.get("do", "") == "nudge" and Ways.room(where(person)) == "court":
		var key := "%s:%s:%d" % [person, trial.phase, trial.witness]            # one word per friend per witness
		if trial.phase in ["witness", "closing"] and not _nudges.has(key):
			_nudges[key] = true
			var kind: bool = data.get("for", true)
			var good := randf() < chance(person, "charm", 65.0)
			trial._move((4.0 if kind else -4.0) * (1.0 if good else -0.5))
			trial.said = "%s, from the gallery: \"%s\" %s" % [World.person_name(person), ["I'd trust that hand with my life!", "That's my friend! Most of them!"].pick_random() if kind else ["GUILTY! Is it time yet?", "I've seen what's in the fridge!"].pick_random(), "The jury nods." if good else "The jury would rather they hadn't."]
			_share_trial()
		return
	if trial == null or (person != defendant and (roles.get(person, "") != "lawyer" or Ways.room(where(person)) != "court" or data.get("do", "") == "leave")):
		return
	if data.get("do", "") == "leave":
		if trial.phase == "done":
			_sentence()
		_close_court()
		return
	var problem := trial.act(data)
	if problem != "":
		Link.to_person(person, "event", {"type": "subtitle", "text": problem})
	_share_trial()


func _sentence() -> void:
	heat(8.0 * trial.caught)
	if trial.id != "hand":
		_verdict()
		return
	if World.flag("court") == 9:
		return
	if trial.innocent:
		World.touch(World.ledger.create("judge_tongue", "judge", "bag:" + defendant))
		tell(defendant, "The judge's tongue goes in your bag. It has already corrected you twice.")
		set_flag("court", 9)
	elif World.body(defendant).lose(&"hand_l", "court:" + defendant).is_empty():
		tell(defendant, "There is no left hand to punish. The court gives you a stern look instead, and a bill for the look.")
		set_flag("court", 9)
	else:
		World.flags["court_until"] = World.day + 3
		set_flag("court", 8)
	heat(-30)
	World.save_game()


## Somebody else's case. They pay in parts, if they have any left.
func _verdict() -> void:
	set_flag("done_" + trial.id, 1 if trial.innocent else 2)
	set_flag("case", 0)
	if trial.id == "house" and trial.innocent:
		_ending(defendant, "trial")
		return
	if trial.innocent:
		World.flags["cases_won"] = World.flag("cases_won") + 1
		var names: Array[String] = []
		for k: String in trial.data["pay"]:
			World.touch(World.ledger.create(k, "roland", "bag:" + defendant))
			names.append(PartCatalog.part_name(k).to_lower())
		tell(defendant, "Your client pays you: %s. You don't ask where it's from. It looks at you as if you should." % ", ".join(names))
	else:
		_do(defendant, "judge", "give_any judge")
		tell(defendant, "Your client shakes your hand, sadly, and keeps it for a bit too long. The court takes its fee from your bag.")
	if trial.id == "clive" and World.flag("cl_bet") > 0:
		if World.flag("cl_bet") == 2:
			for k: String in ["gold_teeth", "boxer_arm"]:
				World.touch(World.ledger.create(k, "odds", "bag:" + defendant))
			tell(defendant, "Mr. Odds pays up. Over fifty. He had to sit down.")
		World.flags["cl_bet"] = 0
	World.save_game()


func _close_court() -> void:
	trial = null
	_screened = false
	defendant = ""
	for p in players():
		Link.to_person(p, "court", {})
	for who: String in ["@crumb", "@dave"]:
		if actors.has(who):
			actors.erase(who)
			Link.to_all("event", {"type": "gone", "who": who})


# ---------------------------------------------------------------- work, cooking and the night market

func _open_shift(person: String) -> void:
	if World.flag("shift_day") == World.day:
		return
	World.flags["shift_day"] = World.day
	var kinds := PartCatalog.kinds().keys().filter(func(k: String) -> bool: return not PartCatalog.get_kind(k)["slot"] in ["heart", "head", "brain", "skin"] and k != "famous_leg")
	kinds.shuffle()
	var stock: Array[String] = []
	stock.assign(kinds.slice(0, Kitchen.ORDERS))
	_guests.shuffle()
	shifts[person] = Kitchen.new(stock, _guests, World.body(person).stat("steady"))
	_open.erase(person)
	Link.to_person(person, "talk", {})
	_share_shift(person)


func _share_shift(person: String) -> void:
	var k: Kitchen = shifts[person]
	var v := k.view()
	if k.done:
		var caught := not k.pocket.is_empty() and randf() < k.risk()
		v["caught"] = caught
		if caught:
			heat(6)
			World.flags["desmond_caught"] = World.flag("desmond_caught") + 1
		else:
			for kind in k.pocket:
				World.touch(World.ledger.create(kind, ["critic", "roland", "desmond", "pawl"].pick_random(), "bag:" + person))
		if k.tips >= 25:
			var tip: String = ["plain_ear", "plain_foot", "plain_kidney", "gold_teeth"][clampi((k.tips - 25) / 8, 0, 3)]
			World.touch(World.ledger.create(tip, "critic", "bag:" + person))
			v["tip"] = PartCatalog.part_name(tip)
		shifts.erase(person)
		World.save_game()
	Link.to_person(person, "kitchen", v)


func _kitchen(person: String, data: Dictionary) -> void:
	if not shifts.has(person):
		return
	var k: Kitchen = shifts[person]
	var ok := false
	match str(data.get("do", "")):
		"start": ok = k.start(str(data.get("way", "")))
		"serve": ok = k.serve()
		"take": ok = k.take()
	if ok:
		_share_shift(person)


## At home the pan is on your own computer; the host only accepts sensible results.
func _cook(person: String, data: Dictionary) -> void:
	var id := int(data.get("part", 0))
	var at := float(data.get("heat", 0.0))
	if World.ledger.place_of(id) != "bag:" + person or World.ledger.part(id).has("cooked") or not is_finite(at) or not data.get("way", "") in Kitchen.WAYS.keys() or World.ledger.kind_of(id) in ["famous_leg", "loaner_heart", "plain_heart"]:
		tell(person, "Not that one. You'd never forgive yourself.")
		return
	var part := World.ledger.part(id)
	var q := Kitchen.quality(at, "properly done")
	part["cooked"] = snappedf(q, 0.01)
	World.touch(id)
	tell(person, "%s, %s. %s" % [PartCatalog.part_name(part["kind"]), {"fry": "fried", "boil": "boiled", "reheat": "reheated"}[data["way"]], "It smells like Sunday." if q > 0.85 else ("Parts of it are food." if q > 0.35 else "The smoke alarm is a man. He's coughing.")])


## Every night the market wants one thing and is sick of another.
static func wanted(day: int) -> String:
	return ["ear", "leg", "kidney", "nose", "hand", "liver", "eye"][day * 3 % 7]


static func unwanted(day: int) -> String:
	return ["foot", "kneecaps", "lungs", "arm", "skin"][day * 2 % 5]


func appetite(id: int) -> float:
	var slot: String = PartCatalog.get_kind(World.ledger.kind_of(id))["slot"]
	return (1.5 if slot == wanted(World.day) else (0.6 if slot == unwanted(World.day) else 1.0)) * pow(0.85, World.flag("glut_" + slot)) * (0.8 if World.heat >= 40 else 1.0)


## Fair price of something at the market. Good cooking adds up to 80 per cent, bad cooking ruins it.
func worth(id: int) -> int:
	var part := World.ledger.part(id)
	return maxi(1, roundi(PartCatalog.value(part["kind"]) * (0.4 + 1.4 * float(part["cooked"]) if part.has("cooked") else (1.25 if part.get("clean", false) else 1.0))))


const PLURAL: Dictionary = {"ear": "ears", "leg": "legs", "kidney": "kidneys", "nose": "noses", "hand": "hands", "liver": "livers", "eye": "eyes", "foot": "feet", "kneecaps": "knees", "lungs": "lungs", "arm": "arms", "skin": "skin"}
const CLAIMS: Array = [["No story. It is what it is.", "", 100.0, 1.0], ["\"One careful owner.\"", "charm", 60.0, 1.35], ["\"It belonged to a dancer.\"", "charm", 42.0, 1.8], ["\"This was Sir Roland's.\"", "nerve", 25.0, 2.6]]


func _market(person: String) -> void:
	var goods: Array = []
	for id in World.bag(person):
		goods.append([id, roundi(worth(id) * appetite(id))])
	var claims: Array = []
	for c: Array in CLAIMS:
		claims.append([c[0], 100 if c[1] == "" else (0 if World.body(person).has_kind("judge_tongue") else roundi(chance(person, c[1], c[2]) * 100)), c[3]])
	Link.to_person(person, "market", {"goods": goods, "claims": claims, "news": "Tonight everybody wants %s. Nobody wants %s.%s\nLoyalty card: %d of 9 toes punched." % [PLURAL[wanted(World.day)], PLURAL[unwanted(World.day)], " Prices are down: the police are about." if World.heat >= 40 else "", World.flag("toes")]})


## Pays in parts, largest first, never more than it is worth. Returns their names.
func pay_out(person: String, sum: float, owners: Array) -> Array[String]:
	var got: Array[String] = []
	var kinds := PartCatalog.kinds().keys().filter(func(k: String) -> bool: return not PartCatalog.get_kind(k)["slot"] in ["heart", "head", "brain"] and k != "famous_leg")
	while got.size() < 5:
		var fits := kinds.filter(func(k: String) -> bool: return PartCatalog.value(k) <= sum)
		if fits.is_empty():
			break
		fits.sort_custom(func(a: String, b: String) -> bool: return PartCatalog.value(a) > PartCatalog.value(b))
		var k: String = fits.slice(0, 6).pick_random()
		sum -= PartCatalog.value(k)
		got.append(PartCatalog.part_name(k).to_lower())
		World.touch(World.ledger.create(k, owners.pick_random(), "bag:" + person))
	return got


func _sell(person: String, data: Dictionary) -> void:
	var id := int(data.get("part", 0))
	var i := int(data.get("claim", 0))
	if not _near(person, "nigel") or World.ledger.place_of(id) != "bag:" + person or i < 0 or i >= CLAIMS.size():
		return
	var c: Array = CLAIMS[i]
	var truth: bool = i == 3 and World.ledger.part(id)["owner"] == "roland"
	if i > 0 and not truth and World.body(person).has_kind("judge_tongue"):
		tell(person, "You open your mouth to lie. \"This is a perfectly ordinary %s,\" says the judge's tongue, \"and this person knows it.\"" % PartCatalog.part_name(World.ledger.kind_of(id)).to_lower())
		return
	var nosy := World.body(person).has_kind("butcher_nose")
	if nosy:
		heat(2)
	var believed: bool = c[1] == "" or truth or randf() < chance(person, c[1], c[2])
	var pay := worth(id) * appetite(id) * (float(c[3]) if believed else 0.6) * (1.25 if nosy and i == 0 else 1.0)
	var got := pay_out(person, pay, ["critic", "nigel", "roland", "crumb"])
	World.ledger.move(id, "eaten" if World.ledger.part(id).has("cooked") else "city")
	World.flags["glut_" + str(PartCatalog.get_kind(World.ledger.kind_of(id))["slot"])] = World.flag("glut_" + str(PartCatalog.get_kind(World.ledger.kind_of(id))["slot"])) + 1
	World.flags["toes"] = World.flag("toes") + 1
	if World.flag("toes") >= 9:
		World.flags["toes"] = 0
		World.touch(World.ledger.create("huge_foot", "nigel", "bag:" + person))
		got.append("a free foot, for your nine toes")
	if World.flag("sold_today") == 0 and randf() < 0.25:                    # he's a very ordinary shopper
		heat(6)
		Link.to_person(person, "event", {"type": "subtitle", "text": "A shopper asks you, \"Is this CRIME?\" and writes down the answer. His moustache is on upside down."})
	World.flags["sold_today"] = 1
	if not believed:
		heat(3)
	if nosy:
		Link.to_person(person, "event", {"type": "subtitle", "text": "Your nose, to the whole street: \"THIS WAS %s'S!\"" % World.person_name(World.ledger.part(id)["owner"]).to_upper()})
	tell(person, ("\"I knew it! I didn't know it. I'm so sorry I doubted you.\"" if believed and i > 0 else ("\"Thank you. Sorry. Thank you.\"" if i == 0 else "\"That's not true, is it? I'm sorry for noticing. I'll give you a bit less. Sorry.\"")) + ("\nYou get: " + ", ".join(got) + "." if not got.is_empty() else "\nHe gives you a button."))
	_market(person)
