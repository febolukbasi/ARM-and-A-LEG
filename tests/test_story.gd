extends SceneTree
## Quests, police, thieves and the car, played without graphics.
## godot --headless --fixed-fps 60 --path . -s tests/test_story.gd [-- talk|quests|police|car|work|fever|games|stories|city|jobs|crime|end|sports|antics]   (no argument: everything)

var _checks := 0
var _failures := 0
var town: Node
var link: Node
var world: Node
var story: Node
var last_talk: Dictionary = {}


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _until(what: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if what.call():
			return true
		await _wait(0.05)
		t += 0.05
	return false


func _run() -> void:
	link = root.get_node("Link")
	world = root.get_node("World")
	link.from_host.connect(func(kind: String, data: Dictionary) -> void:
		if kind == "talk":
			last_talk = data)
	var only := OS.get_cmdline_user_args()
	for part: String in ["talk", "quests", "police", "car", "work", "fever", "games", "stories", "city", "jobs", "crime", "end", "sports", "antics"]:
		if only.is_empty() or only.has(part):
			await _open()
			await call("_" + part)
			check(world.ledger.problems().is_empty(), part + ": every part is in one place")
			town.free()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _open() -> void:
	link.solo()
	world.reset()
	world.hands_played = 1
	town = (load("res://scenes/town.tscn") as PackedScene).instantiate()
	root.add_child(town)
	await _wait(0.2)
	story = town.story
	story._tomas_in = 9999.0


func _go(at: Vector3) -> void:
	town.walker.global_position = at
	town.host.where["p1"] = at


func _bag(kind: String) -> int:
	return world.ledger.create(kind, "p1", "bag:p1")


func _say(start: String) -> bool:
	for o: Array in last_talk.get("options", []):
		if (o[1] as String).begins_with(start):
			link.to_host("talk", {"pick": o[0]})
			return true
	print("  no such option: ", start, " in ", last_talk)
	return false


## Every sentence of every conversation, with every effect, never leaves you stuck.
func _talk() -> void:
	for who: String in story.talk:
		if who == "seat":
			story.actors["@seat"] = {"at": Vector3(0, 0, 0), "turn": 0.0, "speed": 0.0, "mode": "wait"}
			_go(Vector3(0, 0, 1))
		elif who in ["barry", "tony", "lenny", "dave"]:
			_go(Vector3(0, 0.15, 9))
			if who == "dave":
				town.table.get_node("Host").npcs.assign(["tony", "barry", "dave"])
		elif who == "repo":
			story.jobs.jobs["p1"] = {"kind": "none", "left": 9999.0, "at": Vector3.ZERO, "step": 0}
		elif world.things.has(who):
			_go(world.things[who]["at"] + Vector3(0, 0, 1.2))
		elif who != "whole":
			var at: Array = world.place(who)
			_go(Vector3(at[0], at[1], at[2] + 1.2))
		for node: String in story.talk[who]["nodes"]:
			var n: Dictionary = story.talk[who]["nodes"][node]
			for i in (n["options"] as Array).size():
				_bag("plain_foot")
				_bag("plain_skin")
				world.heat = 20.0
				world.cups["p1"] = 1.0
				if world.things.has(who) and who != "repo":
					_allow(world.things[who]["if"])
				story._open["p1"] = [who, node]
				story._go("p1", who, node)
				if who == "whole":
					world.flags["chase"] = 1
				check(n.has("mash") or not (last_talk.get("options", []) as Array).is_empty(), "%s/%s has an answer" % [who, node])
				story._pick("p1", i)
				world.flags.erase("chase")
				story._close_court()
				story.shifts.clear()
				town._close_papers()
		story._go("p1", who, "")
		check(story._open.is_empty() and town._talk == null, who + ": conversations close")
	check(not town.walker.frozen or town._trade != null or town._intro >= 0, "you can walk after talking")


## Makes a thing's conditions true.
func _allow(list: Array) -> void:
	for c: String in list:
		var w := c.trim_prefix("!").split(" ")
		if w[1] == "day":
			world.day = maxi(world.day, w[2].to_int())
		elif w[0] == "flag":
			world.flags[w[1]] = w[2].to_int() + (1 if c.begins_with("!") else 0)


## Every sentence leads somewhere, can be reached, and every quest in the journal can be started, continued and finished.
func _stories() -> void:
	var sets: Dictionary = {}
	for who: String in story.talk:
		check(who in ["seat", "whole"] or world.people.has(who) or world.things.has(who), who + " exists")
		var nodes: Dictionary = story.talk[who]["nodes"]
		var seen: Dictionary = {}
		var todo: Array = (story.talk[who]["start"] as Array).map(func(e: Array) -> String: return e[1])
		if who == "whole":
			todo.append("caught")
		while not todo.is_empty():
			var id: String = todo.pop_back()
			if id == "" or seen.has(id):
				continue
			check(nodes.has(id), "%s/%s exists" % [who, id])
			if not nodes.has(id):
				continue
			seen[id] = true
			var n: Dictionary = nodes[id]
			check(not n["text"].is_empty(), "%s/%s says something" % [who, id])
			todo.append_array([n.get("late", "")] + (n["mash"] as Array).slice(2) if n.has("mash") else [n.get("late", "")])
			var always := n.has("mash")
			for e: String in n.get("do", []):
				_note(e, sets, who)
			for o: Dictionary in n["options"]:
				todo.append_array((o["check"] as Array).slice(2) if o.has("check") else [o["to"]])
				always = always or not o.has("if") or (n["options"] as Array).any(func(x: Dictionary) -> bool: return (x.get("if", []) as Array).size() == 1 and o["if"] == ["!" + x["if"][0]])
				for e: String in o.get("do", []):
					_note(e, sets, who)
			check(always, "%s/%s can always be left" % [who, id])
		for id: String in nodes:
			check(seen.has(id), "%s/%s can be reached" % [who, id])
	for q: String in world.quests:
		for stage: String in world.quests[q]["stages"]:
			check(q in ["seat", "survey", "court", "ferris", "stomach", "head", "plane", "case", "night"] or q + stage == "alibi2" or sets.has(q + " " + stage), "%s gets to stage %s" % [q, stage])
	check(world.quests.size() >= 30, "%d quests" % world.quests.size())
	print(world.quests.size(), " quests, ", story.talk.size(), " people and things to talk to")


func _note(e: String, sets: Dictionary, who: String) -> void:
	var w := e.split(" ")
	if w[0] == "set":
		sets[w[1] + " " + w[2]] = true
	if w[0] == "give":
		check(PartCatalog.kinds().has(w[1]), "%s: part %s exists" % [who, w[1]])
		check(w.size() < 3 or w[2] in ["house", "roland"] or world.people.has(w[2]) or world.things.has(w[2]), "%s: owner %s exists" % [who, e])


## Every event starts, does something and is over the next day. Your stomach and a swapped part always come back.
func _city() -> void:
	var city_script: GDScript = load("res://scripts/game/city_host.gd")
	for e: String in city_script.EVENTS:
		world.day = 4
		while city_script.event_on(world.day) != e:
			world.day += 2
		var mine: int = world.body("p1").parts().size() if world.body("p1").has_method("parts") else world.ledger.parts_at("body:p1/").size()
		check(story.city.new_day() and world.flag(e) != 0, e + " starts")
		town._show_cards([])
		if e == "swap":
			check(world.ledger.parts_at("kept:swap:p1").size() == 1, "something of yours is out there")
			story.city.swap_back("p1", city_script.PARTNERS[world.flag("swap") - 1])
			check(world.ledger.parts_at("kept:swap:p1").is_empty() and world.ledger.parts_at("body:p1/").size() == mine, "and comes back")
		if e == "sneeze":
			story.city._sneeze = 0.0
			await _wait(0.1)
		world.day += 1
		story.city.new_day()
		check(world.flag(e) == 0, e + " ends")
	world.body("p1").lose(&"stomach", "date:p1")
	story._do("p1", "dinner", "stomach_back")
	check(world.body("p1").part_in(&"stomach") != 0, "the stomach comes home")
	# the clock in a conversation
	_go(world.things["parcel"]["at"])
	world.day = 3
	link.to_host("talk", {"who": "parcel"})
	check(_say("(Talk") and float(last_talk.get("time", 0)) > 0.0, "the bomb has a clock")
	check(await _until(func() -> bool: return story._open["p1"][1] == "boom", 15.0), "and it goes off")
	check(_say("(Whose"), "nobody minds")
	_go(Vector3(19.0, 0.15, -8.0))
	link.to_host("talk", {"who": "oops"})
	story._go("p1", "oops", "b_hit")
	for i in 24:
		town._talk._press()
	check(story._open["p1"][1] == "b_king", "hammering works")
	story._go("p1", "oops", "")


func _crime() -> void:
	_go(Vector3(27, 0.15, 12))
	# a friend takes sides
	for p: String in ["p2", "p3"]:
		link.roster[p] = {"name": p, "here": true}
		story.town.where[p] = Vector3(27, 0.15, 11)
	story._open_trial("p1", "hand")
	story._court("p2", {"do": "juror", "i": 0})
	check(story.trial.jurors.is_empty(), "a friend who just watches can't run the case")
	story._court("p2", {"do": "role", "role": "lawyer"})
	story._court("p3", {"do": "role", "role": "lawyer"})
	check(story.roles == {"p2": "lawyer"}, "one lawyer at a time")
	for i in 3:
		story._court("p2", {"do": "juror", "i": i})
	check(story.trial.phase == "witness", "the lawyer picks the jury")
	story._court("p2", {"do": "leave"})
	check(story.trial != null, "the lawyer can't end it")
	story._court("p3", {"do": "role", "role": "prosecutor"})
	story.trial.favour = 50.0
	var swing: float = story.trial.current()["swing"]
	story._court("p3", {"do": "lead"})
	story._court("p3", {"do": "lead"})
	check(story.trial.leads == 3 and story.trial.led, "one leading question per answer")
	story._court("p2", {"do": "next"})
	check(absf(50.0 - story.trial.favour - swing * 1.8) < 0.01 and not story.trial.led, "a led witness hurts more")
	story._court("p1", {"do": "fire"})
	check(not story.roles.has("p2"), "a lawyer can be fired")
	story._court("p2", {"do": "role", "role": "juror"})
	story.trial.phase = "closing"
	var without: float = story.trial.favour
	story.trial.votes = {}
	story._court("p2", {"do": "vote", "for": true})
	story._court("p1", {"do": "close", "i": 0})
	var t: Object = story.trial
	var gain: float = (t.taste(t.data["closings"][0]["style"]) - 0.7) * 14.0 + float(t.stats.get(t.data["closings"][0]["style"], t.stats.get("focus", 0.0))) * 1.5
	check(absf(t.favour - without - gain - 7.0) < 0.01, "a friend on the jury counts")
	story._close_court()
	for p: String in ["p2", "p3"]:
		link.roster.erase(p)
		story.town.where.erase(p)
	await _wait(0.1)
	for id: String in story.trials:
		if id == "hand":
			continue
		for e: String in story.trials[id]["evidence"]:
			world.flags["ev_" + e] = 1
		world.flags["cl_fake"] = 1
		story._open_trial("p1", id)
		var steps := 0
		var words := ""
		while story.trial.phase != "done" and steps < 60:
			steps += 1
			match story.trial.phase:
				"jury": link.to_host("court", {"do": "juror", "i": story.trial.jurors.size()})
				"witness":
					var b: String = story.trial.current().get("beaten", "")
					link.to_host("court", {"do": "object", "with": b} if b != "" else {"do": "next"})
				"closing": link.to_host("court", {"do": "close", "i": 0})
			words += story.trial.said
			await _wait(0.02)
		if id == "clive":
			check(words.contains("Fifty-three") and words.contains("It bends."), "Clive's number is confirmed, and it bends")
		var bag: int = world.bag("p1").size()
		var won: bool = story.trial.innocent
		link.to_host("court", {"do": "leave"})
		check(story.trial == null and world.flag("done_" + id) == (1 if won else 2) and (not won or id == "house" or world.bag("p1").size() > bag), id + " ends and pays")
		await _wait(0.1)
		check(story.actors.is_empty(), "the witnesses go home")
	# a new face
	world.heat = 50.0
	var before: String = world.look("p1")["head"]
	story._do("p1", "visage", "new_face")
	await _wait(0.1)
	check(world.look("p1")["head"] != before and world.heat == 0.0 and town.walker.rig != null, "a new face, and nobody is looking for it")
	for i in 30:
		story._borrowed_life("p1")
	story._do("p1", "visage", "old_face")
	check(world.look("p1")["head"] == before, "your own face still fits")
	# a friend of the police
	story._do("p1", "whole", "deal 1")
	_go(Vector3(0, 0.15, 9))
	story.raid()
	await _wait(6.0)
	check(story._open.is_empty(), "the police run past an informer")
	story.end_chase("")
	_bag("plain_ear")
	world.ledger.move(world.bag("p1")[0], "police")
	story._do("p1", "locker", "from_police")
	check(world.ledger.parts_at("police").is_empty(), "the evidence room is emptied")


func _end() -> void:
	var w: CharacterBody3D = town.walker
	# the rope holds, then it doesn't
	w.global_position = Vector3(-0.15, 0.2, 14.6)
	w.rotation.y = PI
	Input.action_press("forward")
	await _wait(3.0)
	check(w.global_position.z < 16.9, "nobody gets past the rope")
	Input.action_release("forward")
	for h: String in ["tony", "pim", "ruth", "gary"]:
		world.flags["h_" + h] = 1
	world.flags["hours"] = 4
	_go(Vector3(-0.15, 0.15, 15.0))
	_lose_some()
	story.start_talk("p1", "stairs")
	check((last_talk["text"] as String).contains("undo itself"), "the rope lets you by")
	link.to_host("talk", {"pick": 0})
	await _wait(0.2)
	w.frozen = false
	w.global_position = Vector3(-0.15, 0.2, 14.9)
	var jump := 0.0
	var last := w.global_position
	Input.action_press("forward")
	for i in 400:
		await physics_frame
		jump = maxf(jump, last.distance_to(w.global_position))
		last = w.global_position
	Input.action_release("forward")
	check(w.global_position.y > 4.2 and w.global_position.z > 27.0 and jump < 0.5, "you can walk up the stairs: %s" % w.global_position)
	check(world.body("other").original_count(["p1"]) >= 2, "it is made of what you lost")
	_go(Vector3(1.0, 4.4, 33.0))
	# lose, then win
	var host: Node = story.poker
	host.quick = true
	story._do("p1", "other", "final")
	await _wait(0.1)
	check(host.npcs == (["other"] as Array[String]) and (town.table as Node3D).position.y > 4.0, "the table has been brought up")
	for k in 3:
		story.after_hand(["p1", "other"], "other")
	check(world.flag("final") == 0 and host.npcs.has("tony") and world.flag("up") == 1, "losing sends you down, and you can try again")
	story._do("p1", "other", "final")
	town._sit()
	await _wait(0.1)
	check(host.seats() == (["p1", "other"] as Array[String]), "two chairs, and you are both in them")
	var hands: int = world.hands_played
	for turn in 4000:
		if world.flag("final") != 1:
			break
		if host.between_hands():
			link.to_host("ready")
		elif host.game.whose_turn() == "p1":
			link.to_host("poker", PokerMind.new("p1", {}).decide(host.game))
		await process_frame
	check(world.hands_played > hands and world.flag("final") in [0, 2], "the last game finishes by itself (%d hands)" % (world.hands_played - hands))
	await _wait(0.2)
	check(not town.table.sitting and (town.table as Node3D).position.y < 1.0, "the table goes back down")
	# every ending
	for which: String in ["heart", "other", "house", "free", "trial", "new"]:
		_lose_some()
		world.flags["end_" + which] = 0
		story._ending("p1", which)
		await _wait(0.1)
		var b: Body = world.body("p1")
		match which:
			"heart": check(b.kind_in(&"heart") == "plain_heart", "your own heart is back")
			"new": check(b.original_count(["p1"]) == Body.SOCKETS.size() - b.missing().size(), "whoever you are, you are all yours")
			"free", "trial": check(world.ledger.parts_at("bag:tony").all(func(id: int) -> bool: return world.ledger.part(id)["owner"] != "p1"), "nothing of yours is left behind")
			"other": check(world.place("other")[2] < 6.0, "it is out in the street")
		check(world.flag("end_" + which) == 1 and world.flag("night") == 9 and (town._cards as Array).size() > 3, which + " is an ending")
	var day: int = world.day
	for i in 32:
		story.town._new_day()
	check(world.day == day + 32, "the city carries on")


func _lose_some() -> void:
	for s: StringName in [&"ear_l", &"foot_l", &"kidney_r"]:
		world.body("p1").lose(s, "bag:tony")


func _sports() -> void:
	# every message a player can send is one the network lets through
	var find := RegEx.create_from_string("Link\\.to_host\\(\"([a-z_]+)\"")
	for f: String in DirAccess.get_files_at("res://scripts/game"):
		if f.ends_with(".gd"):
			for m in find.search_all(FileAccess.get_file_as_string("res://scripts/game/" + f)):
				check(link.KINDS.has(m.get_string(1)), "%s sends %s, which guests may send" % [f, m.get_string(1)])
	var w: CharacterBody3D = town.walker
	for which: String in story.modes.SECONDS:
		_go(Vector3(0, 0.1, 1.5))
		await _wait(0.1)
		var bag: int = world.bag("p1").size()
		story._do("p1", "sports", "mode " + which)
		check(story.modes.mode == which, which + " starts")
		check(story.modes.begin("race") != "", "only one game at a time")
		await _wait(0.3)
		if which == "race":
			check(w.wheels, "you get wheels")
		for i in 3500:
			if story.modes.mode == "":
				break
			if which == "surgery":
				if i == 3:
					var ear: int = world.bag("p1").filter(func(id: int) -> bool: return world.ledger.kind_of(id) == "plain_ear")[0]
					link.to_host("sew", {"part": ear, "socket": &"ear_l", "stitches": [Vector2(0.1, 0.5), Vector2(0.3, 0.5), Vector2(0.5, 0.5), Vector2(0.7, 0.5), Vector2(0.9, 0.5)]})
					story.modes.left = 0.3
			else:
				var to: Vector3 = story.modes._target("p1")
				var here: Vector3 = story.where("p1")
				if which == "tied" and story.modes.flat(story.modes._at("@kev"), here) > 1.5:
					to = here                                                       # waits for his cousin
				_go(here + (Vector3(to.x, 0.1, to.z) - here).limit_length(0.25 if which == "tied" else 2.0))
			await _wait(0.03)
		check(story.modes.mode == "" and world.bag("p1").size() > bag - (1 if which == "surgery" else 0), which + " can be won")
		check(not w.wheels and story.actors.is_empty(), which + " tidies up")
	# left alone, every game ends by itself
	for which: String in story.modes.SECONDS:
		_go(Vector3(0, 0.1, 30))
		story.modes.begin(which)
		story.modes.left = 0.1
		await _wait(0.3)
		check(story.modes.mode == "", which + " ends when the time is up")
	var b: Body = world.body("p1")
	for n in 6:
		check(story.modes.get_script() != null and load("res://scripts/game/friends_host.gd").emote(b, n) != "", "gesture %d" % n)
	w.fly(0.0, true)
	check(w.velocity.length() > 8.0, "people fly when thrown")


func _antics() -> void:
	var w: CharacterBody3D = town.walker
	var a: Node = town.antics
	var b: Body = world.body("p1")
	# an eye over the road, a hand on an errand
	_go(Vector3(0, 0.2, 1.0))
	w.rotation.y = -PI / 2
	check(a.send("eye") and a.scout != null, "an eye is thrown")
	await _wait(1.5)
	check(a.scout.global_position.x > 4.0, "it lands some way off (%.1f)" % a.scout.global_position.x)
	a.recall()
	check(w.camera.current and not w.frozen, "and comes back")
	var nose: int = world.ledger.create("plain_nose", "barry", "ground:12.00,0.05,1.00")
	world.touch(nose)
	check(a.send("hand"), "a hand goes ahead")
	a.scout.global_position = Vector3(11.5, 0.2, 1.0)
	a._grab()
	a.recall()
	await _wait(0.1)
	check(world.ledger.place_of(nose) == "bag:p1", "the hand brings something home")
	# through the vent, on foot (on finger)
	_go(Vector3(24.6, 0.2, -20.6))
	w.rotation.y = -PI / 2
	a.send("hand")
	a.scout.global_position = Vector3(25.2, 0.3, -20.6)
	Input.action_press("forward")
	await _wait(1.0)
	Input.action_release("forward")
	check(a.scout.global_position.x > 27.0 and a.scout.global_position.y > 0.1 and a.scout.global_position.y < 1.6, "the hand gets into the club through the vent (%s)" % a.scout.global_position)
	a._grab()
	a.recall()
	await _wait(0.1)
	check(world.flag("club_p1") == world.day, "and is dealt in, once a day")
	# a rope of your own
	_go(Vector3(-20, 0.2, 2.0))
	await _wait(0.2)
	w.face_towards(Vector3(-25, 7.0, 7.0))
	await _wait(0.1)
	check(a.swing(), "your insides catch hold")
	var top := 0.0
	for i in 20:
		await _wait(0.1)
		top = maxf(top, w.global_position.y)
	check(top > 2.0 and not w.hauling.is_finite(), "up you go (%.1f m)" % top)
	# slipping
	world.touch(world.ledger.create("plain_ear", "barry", "ground:0.00,0.05,1.00"))
	_go(Vector3(0, 0.1, 1.2))
	await _wait(0.1)
	check(w.slippery, "what's been spilled is slippery")
	# repairs in a hurry
	b.lose(&"nose", "bag:p1")
	link.to_host("sew", {"part": world.bag("p1").filter(func(id: int) -> bool: return world.ledger.part(id)["owner"] == "p1")[0], "socket": &"nose", "fix": "gum"})
	check(b.part_in(&"nose") != 0 and absf(world.ledger.part(b.part_in(&"nose"))["hold"] - 0.35) < 0.01, "a nose held on with gum")
	check(b.stat("focus") < 0.0, "you keep thinking about the gum")
	link.to_host("sew", {"part": 1, "socket": &"nose", "fix": "born"})
	check(world.ledger.part(b.part_in(&"nose"))["fix"] == "gum", "nobody can claim to be born that way")
	# the flat
	_go(Vector3(15.5, 0.2, 10.0))
	await _wait(0.1)
	var luck := b.stat("luck")
	link.to_host("home", {"do": "treat", "what": "socks"})
	link.to_host("home", {"do": "treat", "what": "socks"})
	check(absf(b.stat("luck") - luck - 0.001) < 0.00001, "lucky socks, once a day")
	link.to_host("home", {"do": "store", "part": nose})
	check(world.ledger.place_of(nose) == "fridge:home", "a nose beside the milk")
	link.to_host("home", {"do": "fetch", "part": nose})
	link.to_host("home", {"do": "jar", "part": nose})
	await _wait(0.1)
	check(world.ledger.place_of(nose) == "jar:home" and a._jar != null, "a nose in the good jar")
	link.to_host("home", {"do": "paper"})
	check(world.flag("paper") == 1, "new wallpaper")
	var spare: int = world.ledger.create("plain_ear", "barry", "bag:p1")
	link.to_host("home", {"do": "buy", "what": "rug"})
	check(world.flag("furn_rug") == 1, "a rug with a past")
	link.to_host("home", {"do": "buy", "what": "rug"})
	link.to_host("home", {"do": "buy", "what": "throne"})
	await _wait(0.1)
	check(a._pieces.size() == 1, "one rug is plenty")
	a.decorate()
	a.fridge()
	a.jars()
	town._close_papers()
	a.radio()
	world.flags["pet"] = 9
	world.flags["pet_hat"] = 1
	world.day = 3
	world.changed.emit()
	await _wait(0.5)
	check(a._hat != null, "the hand has a hat")
	story.home.new_day()
	check(b.boost.is_empty(), "comforts wear off")
	town._open_mirror(true)
	check(town._bag.outside, "the bag opens in the street")
	town._bag.closed.emit()
	# an arm in the bag is a club
	var hit := 0
	world.touch(world.ledger.create("plain_arm", "barry", "bag:p1"))
	hit = town.powers.get_script().mine("boxer_arm") as int
	check(hit == 0 and town.powers.strike(""), "you can swing a spare arm")
	# a stack of three, and no more
	var f: Node = town.get_children().filter(func(n: Node) -> bool: return n.get_script() == load("res://scripts/game/friends_host.gd"))[0]
	f.on = {"p2": "p1", "p3": "p2"}
	check(f._height("p3") == 3 and f._above("p1") == 2 and f._top("p1") == "p3", "a stack of three")
	f.on.clear()
	check(world.ledger.problems().is_empty(), "ledger adds up")


func _jobs() -> void:
	for kind: String in ["courier", "repo", "queue", "marathon", "taxi"]:
		_go(Vector3(12.7, 0.15, 4.2))
		story.jobs.begin("p1", kind)
		var bag: int = world.bag("p1").size()
		if kind == "taxi":
			story.car["driver"] = "p1"
		for i in 12:
			if story.jobs.jobs.has("p1"):
				_go(story.jobs.jobs["p1"]["at"])
			await _wait(0.1)
			if story._open.has("p1"):                                       # the door opens
				world.ledger.create("plain_eye", "house", "bag:p1")
				story._go("p1", "repo", "")
		if kind == "queue":
			story.jobs.jobs["p1"]["left"] = 0.05
			await _wait(0.2)
		check(not story.jobs.jobs.has("p1") and world.bag("p1").size() > bag, kind + " can be done, and pays")
		story.car["driver"] = ""
		story.jobs.begin("p1", kind)
		_go(Vector3(200, 0, 200))
		story.jobs.jobs["p1"]["left"] = 0.05
		await _wait(0.2)
		check(not story.jobs.jobs.has("p1"), kind + " runs out of time")
	# the market tires of anything
	var id := _bag("plain_ear")
	var first: float = story.appetite(id)
	world.flags["glut_ear"] = 3
	check(story.appetite(id) < first, "the fourth ear is worth less than the first")


func _near(who: String) -> void:
	var at: Array = world.people[who]["place"]
	_go(Vector3(at[0], at[1], at[2] + (-1.2 if at[2] > 0 else 1.2)))


func _quests() -> void:
	for who: String in ["barry", "roland", "delphine", "palm"]:
		check(world.body(who).part_in(&"head") != 0, "%s has a real body to work on" % who)
	# one kidney, three owners; and the nose
	for f: String in ["ki_a", "ki_b", "ki_c"]:
		world.flags[f] = 1
	world.flags["kidney"] = 1
	_near("reg")
	link.to_host("talk", {"who": "reg"})
	check(_say("It's a timeshare") and world.flag("kidney") == 9, "Reg's kidney is shared out")
	_near("delphine")
	world.touch(world.ledger.create("gold_teeth", "house", "bag:p1"))
	link.to_host("talk", {"who": "delphine"})
	check(_say("I'll take the nose") and world.body("delphine").part_in(&"nose") == 0 and world.body("delphine").part_in(&"tongue") != 0 and world.bag("p1").any(func(id: int) -> bool: return world.ledger.part(id)["owner"] == "delphine"), "Delphine sells her own nose")
	link.to_host("talk", {"who": "delphine"})
	check(_say("Here. It's a nose") and world.body("delphine").part_in(&"nose") != 0 and world.flag("nose") == 9, "and gets one back")
	# Barry's date
	_go(Vector3(0, 0.15, 9.0))
	link.to_host("talk", {"who": "barry"})
	check(_say("You look worried") and _say("You need skin") and _say("I'll find you"), "Barry asks for skin")
	check(world.flag("skin") == 1, "the quest starts")
	_go(Vector3(-19, 0.15, -4.4))
	link.to_host("grab", {"what": "skin"})
	var fallen: Array = world.ledger.parts_at("ground:")
	check(fallen.size() == 1, "the washing line gives up a skin")
	link.to_host("grab", {"what": "skin"})
	check(world.ledger.parts_at("ground:").size() == 1, "but only one")
	link.to_host("pickup", {"part": fallen[0]})
	_go(Vector3(0, 0.15, 9.0))
	link.to_host("talk", {"who": "barry"})
	check(_say("Try this on") and _say("There.") and _say("Go get her"), "Barry gets dressed")
	check(world.flag("skin") == 9 and world.look("barry")["outfit"] == "barryskin", "Barry has skin")
	check(town._intro >= 0, "the date is told in cards")
	while town._intro >= 0:
		town.next_intro()
	check(world.bag("p1").any(func(id: int) -> bool: return world.ledger.kind_of(id) == "pianist_hand"), "and there's a reward")
	await _wait(0.2)
	# the runaway, on foot, by cutting it off
	_go(Vector3(17, 0.2, 9))
	link.to_host("sleep")
	check(world.flag("seat") == 1 and world.body("p1").part_in(&"buttocks") == 0, "day two: something has left")
	while town._intro >= 0:
		town.next_intro()
	await _wait(1.0)
	check(town.actors.has("@seat"), "it can be seen running")
	var was: Vector3 = story.actors["@seat"]["at"]
	await _wait(3.0)
	check((story.actors["@seat"]["at"] as Vector3).distance_to(was) > 8.0, "it runs")
	_go((story.actors["@seat"]["at"] as Vector3) + Vector3(1, 0, 1))
	link.to_host("grab", {"what": "seat"})
	check(world.flag("seat") == 2, "caught")
	_go(Vector3(17.6, 0.15, 3.6))
	link.to_host("talk", {"who": "seat"})
	check(_say("I'm sorry") and _say("Velvet") and _say("(Turn"), "you make up")
	check(world.flag("seat") == 9 and world.body("p1").part_in(&"buttocks") != 0, "back where they belong")
	# the theft
	seed(3)
	_go(Vector3(17, 0.2, 9))
	for i in 8:
		if world.flag("survey") == 0:
			link.to_host("sleep")
			while town._intro >= 0:
				town.next_intro()
	check(world.flag("survey") == 1 and world.ledger.parts_at("crate:").size() == 1, "one part is stolen by day six at the latest")
	_go(Vector3(10, 0.15, -57.2))
	link.to_host("talk", {"who": "tibia"})
	check(_say("Five.") and _say("Is the pen") and _say("It does"), "five stars")
	check(world.flag("survey") == 9 and world.ledger.parts_at("crate:").is_empty(), "and it comes back")
	# Ferris
	_go(Vector3(-7.6, 0.15, -3.4))
	link.to_host("talk", {"who": "ferris"})
	await _wait(0.5)
	var jaw := 0.0
	for k in 40:
		await process_frame
		jaw = maxf(jaw, town._speaker.face.get_shape(&"jaw_open"))
	check(town._speaker.find_children("*", "AudioStreamPlayer3D", true, false).size() == 1 and jaw > 0.1, "Ferris is heard, and his mouth moves (%.2f)" % jaw)
	check(_say("Would a cup") and _say("I'll put"), "Ferris would like tea")
	link.to_host("tea")
	link.to_host("talk", {"who": "ferris"})
	check(_say("Here. Two") and world.flag("ferris") == 9, "Ferris gets tea")
	# the shop
	_go(Vector3(1.0, 0.15, -9.0))
	for id: int in world.bag("p1"):
		world.ledger.move(id, "city")
	var want: int = world.ledger.parts_at("shop:pawl")[0]
	link.to_host("trade", {"take": want, "give": [_bag("smoker_lungs")]})
	var cheap: bool = story.price("p1", want) <= 7
	check((world.ledger.place_of(want) == "bag:p1") == cheap, "Pawl refuses a bad swap")
	var head := _bag("plain_head")
	link.to_host("trade", {"take": want, "give": [head, head, head, 999999, "x"]})
	check(world.ledger.place_of(want) == "bag:p1" and world.ledger.place_of(head) == "shop:pawl", "and accepts a good one")
	# Little Tomas
	story._go("p1", "ferris", "")
	_go(Vector3(-2, 0.15, 4.5))
	var before: Array = world.bag("p1")
	story._tomas_in = 0.0
	check(await _until(func() -> bool: return story.actors.has("@tomas"), 2), "Tomas turns up")
	check(await _until(func() -> bool: return not world.ledger.parts_at("tomas").is_empty(), 15), "and takes something if you let him")
	if not story.actors.has("@tomas"):
		return
	_go((story.actors["@tomas"]["at"] as Vector3) + Vector3(0.5, 0, 0))
	link.to_host("grab", {"what": "tomas"})
	check(world.bag("p1").size() == before.size() and not story.actors.has("@tomas"), "you can catch him")
	story._tomas_in = 0.0
	_go(Vector3(-2, 0.15, 4.5))
	await _until(func() -> bool: return not world.ledger.parts_at("tomas").is_empty(), 15)
	check(await _until(func() -> bool: return world.ledger.parts_at("tomas").is_empty(), 32) and world.bag("p1").size() == before.size() - 1, "or buy it back from Pawl later")


func _police() -> void:
	var table: Node = town.table
	table.get_node("Host").quick = true
	world.hands_played = 2
	world.heat = 58.0
	town._sit()
	await _wait(0.2)
	link.to_host("ready")
	await _wait(0.3)
	check((table.get_node("Host").npcs as Array).has("dave"), "Dave sits down")
	await _until(func() -> bool: return table.hud.my_turn(), 5)
	link.to_host("poker", {"do": "bet", "sockets": [&"liver"]})
	for i in 200:
		if world.flag("chase") == 1:
			break
		if table.hud.my_turn():
			link.to_host("poker", {"do": "fold" if table._view["owed"] > 0 else "check"})
		await _wait(0.1)
	check(world.flag("chase") == 1, "too much heat ends in a raid")
	await _wait(0.3)
	check(not table.sitting and not town.walker.frozen, "everybody is on their feet")
	check(world.ledger.parts_at("table:").is_empty(), "nothing is left on the table")
	_go(Vector3(4.6, 0.15, 14.6))
	link.to_host("hide", {"on": true})
	check(town._hiding, "the wardrobe is free")
	check(await _until(func() -> bool: return world.flag("chase") == 0, 40), "they give up")
	check(not town._hiding and not town.walker.frozen and world.heat <= 25.0, "and you come out")
	await _wait(0.3)
	town._sit()
	await _wait(0.3)
	check(table.get_node("Host").seated.has("p1"), "the table opens again")
	town.table.stand()
	# getting caught, all the way round the block
	for spot: Vector3 in [Vector3(-39, 0, -30), Vector3(30, 0.15, -4.5), Vector3(15.5, 0.15, 12)]:
		_go(spot)
		story.raid()
		check(await _until(func() -> bool: return story._open.has("p1"), 74), "they find you at %s" % spot)
		if story._open.has("p1"):
			_bag("plain_leg")
			_say("It's a fair cop")
			_say("Goodnight")
		check(world.flag("chase") == 0, "and let you go")
		await _wait(0.2)
	# somebody else's face takes the punch
	_go(Vector3(0, 0.15, 9))
	var face: int = world.ledger.create("understudy_face", "barry", "bag:p1")
	story.raid()
	check(await _until(func() -> bool: return str(world.ledger.place_of(face)).begins_with("ground:"), 74) and not story._open.has("p1"), "a face in the bag takes the punch")
	story.end_chase("")
	world.ledger.move(face, "city")
	# running works
	_go(Vector3(0, 0.15, 9))
	story.raid()
	_go(Vector3(41, 0, -50))
	check(await _until(func() -> bool: return world.flag("chase") == 0, 30), "far away is safe")
	# exposing the wrong and the right man
	_go(Vector3(0, 0.15, 9))
	table.get_node("Host").npcs.assign(["tony", "barry", "dave"])
	link.to_host("talk", {"who": "dave"})
	check(_say("(Loudly)") and world.flag("dave_out") == 1, "Dave is exposed")
	check(not story.wants_dave(), "and does not come back")


func _car() -> void:
	var car: Node = town.car
	_go(car.global_position + Vector3(0, 0.1, 2))
	link.to_host("car", {"do": "in"})
	check(car.mine and town.walker.riding, "you can get in")
	link.to_host("car", {"do": "out"})
	await _wait(0.2)
	check(not car.mine and not town.walker.frozen and town.walker.global_position.distance_to(car.global_position) < 4.0, "and out")
	for i in 7:                                                              # six fit, the seventh walks
		town.host.where["x%d" % i] = car.global_position
		story._car("x%d" % i, "in")
	check(story._riders() == ["x0", "x1", "x2", "x3", "x4", "x5"], "six people fit in the car")
	for i in 7:
		story._car("x%d" % i, "out")
		town.host.where.erase("x%d" % i)
	check(story._riders().all(func(r: String) -> bool: return r == ""), "and all get out")
	world.body("p1").lose(&"buttocks", "roam:seat")
	story.set_flag("seat", 1)
	story._start_seat()
	story.actors["@seat"]["s"] = Ways.along(car.global_position) - 60.0
	for way: String in ["two arms and legs", "one arm, no legs"]:
		if way != "two arms and legs":
			for s: StringName in [&"arm_l", &"leg_l", &"leg_r"]:
				world.body("p1").lose(s, "bag:p1")
		link.to_host("car", {"do": "in"})
		var s0: float = Ways.along(car.global_position)
		var done := 0.0
		var time := 0.0
		var stuck := 0.0
		var fast := 9.0 if way == "two arms and legs" else 6.5
		var turn_way := 1.0 if car.global_basis.z.x > 0.0 else -1.0
		Input.action_press("forward")
		while time < 100.0 and done < Ways.length():
			await physics_frame
			time += 1.0 / 60.0
			var s: float = Ways.along(car.global_position)
			done += wrapf((s - s0) * turn_way, -Ways.length() / 2, Ways.length() / 2)
			s0 = s
			var goal: Vector3 = car.to_local(Ways.at(s + turn_way * (5.0 + car.speed * 0.45)))
			var want := clampf(atan2(goal.x, goal.z) * 1.8, -1, 1)
			Input.action_release("left")
			Input.action_release("right")
			if absf(want) > 0.02:
				Input.action_press("left" if want > 0 else "right", absf(want))
			stuck = stuck + 1.0 / 60.0 if absf(car.speed) < 0.7 or stuck < 0.0 else 0.0
			if stuck > 1.2:
				stuck = -1.6
			if stuck < 0.0:                                                   # back off and try again, like anybody
				Input.action_release("forward")
				Input.action_press("back")
				Input.action_release("left")
				Input.action_release("right")
				Input.action_press("right" if want > 0 else "left")
				continue
			if car.speed > fast:
				Input.action_release("forward")
				if way != "two arms and legs":
					Input.action_press("back")
			elif car.speed < fast - 1.0:
				Input.action_release("back")
				Input.action_press("forward")
		for a: String in ["forward", "back", "left", "right"]:
			Input.action_release(a)
		print("lap with %s: %.0f m in %.0f s" % [way, done, time])
		check(done >= Ways.length(), "a lap with " + way)
		link.to_host("car", {"do": "out"})
	check(world.flag("seat") == 2, "the car catches the runaway")
	# into a wall
	_go(car.global_position)
	link.to_host("car", {"do": "in"})
	car.global_position = Vector3(10, 0.05, 0)
	car.rotation.y = PI
	car.speed = 12.0
	world.ledger.part(world.body("p1").part_in(&"ear_l"))["hold"] = 0.1
	var off := false
	for i in 12:
		car.global_position = Vector3(10, 0.05, 0)
		car.speed = 14.0
		await _wait(1.0)
		off = off or world.body("p1").part_in(&"ear_l") == 0
	check(off, "crashing shakes loose parts off")
	check(car.global_position.y < 0.4 and car.global_position.z > -7.0, "the car does not go through the wall")
	var hops := 0
	for i in 6:
		hops += 1 if absf(town.people.place(0).y - 0.15) < 0.1 else 0
	check(hops == 6, "pedestrians keep their feet on the ground")
	link.to_host("bump", {"what": "ped1"})
	link.to_host("bump", {"what": "ped999"})
	link.to_host("bump", {"what": "nonsense"})


func _at(who: String) -> void:
	var at: Array = world.place(who)
	_go(Vector3(at[0], at[1], at[2] + (1.2 if who != "judge" else -1.6)))
	link.to_host("talk", {"who": who})


func _wins_trial(fight: bool) -> void:
	var guard := 0
	while story.trial != null and story.trial.phase != "done" and guard < 60:
		guard += 1
		var t: Object = story.trial
		match t.phase:
			"jury": link.to_host("court", {"do": "juror", "i": [0, 3, 1][t.jurors.size()]})
			"witness":
				var b: String = t.current().get("beaten", "")
				if fight and t.evidence.has(b):
					link.to_host("court", {"do": "object", "with": b})
				else:
					link.to_host("court", {"do": "next"})
			"closing": link.to_host("court", {"do": "close", "i": 0})


## Court, the diner, the pan at home, the night market and the famous leg.
func _work() -> void:
	# the summons
	world.day = 5
	world.flags["court"] = 0
	story.new_day()
	await _wait(0.1)
	while world.flag("court") == 0 and world.day < 12:                      # the city and two other surprises come first
		world.day += 1
		story.new_day()
	check(world.flag("court") == 1, "the summons arrives by day 12")
	# evidence
	_at("elbows")
	check(_say("Did you wash") and world.flag("ev_ticket") == 1, "Grandma Elbows has the ticket")
	_at("desmond")
	check(_say("What was on the menu") and world.flag("ev_menu") == 1, "Desmond has the menu")
	_at("judge")
	check(_say("What do I need") and _say("(Give your left hand") and world.flag("ev_writing") == 1, "the hand writes a statement")
	_at("judge")
	check(_say("Ready"), "the trial starts")
	check(story.trial != null and _showing("court"), "the court is on the screen")
	link.to_host("court", {"do": "juror", "i": 99})
	check(story.trial.jurors.is_empty(), "nonsense jurors are refused")
	_wins_trial(true)
	check(story.trial.innocent, "three pieces of evidence win the case")
	link.to_host("court", {"do": "leave"})
	check(story.trial == null and town._papers == null and world.flag("court") == 9, "not guilty, and free to go")
	check(world.bag("p1").any(func(id: int) -> bool: return world.ledger.kind_of(id) == "judge_tongue"), "the judge leaves you his tongue")
	check(not story.actors.has("@crumb") and not story.actors.has("@dave"), "the witnesses go home")
	# guilty, and the hand comes back
	world.flags["court"] = 1
	for e: String in ["ticket", "menu", "writing", "survey"]:
		world.flags.erase("ev_" + e)
	_at("judge")
	_say("Ready")
	_wins_trial(false)
	check(not story.trial.innocent, "saying nothing loses the case")
	link.to_host("court", {"do": "leave"})
	check(world.flag("court") == 8 and world.body("p1").part_in(&"hand_l") == 0 and world.ledger.parts_at("court:").size() == 1, "the hand becomes a paperweight")
	world.day += 3
	story.new_day()
	check(world.flag("court") == 9 and world.ledger.parts_at("court:").is_empty(), "three days later it comes home")
	# a player who leaves in the middle of a trial
	world.flags["court"] = 1
	_at("judge")
	_say("Ready")
	link.to_host("court", {"do": "leave"})
	check(story.trial == null and world.flag("court") == 1, "leaving early means you can start again")
	# a shift, honestly
	_at("desmond")
	check(_say("Got any work") and _say("Give me the apron") and _showing("kitchen"), "a shift starts")
	var before: int = world.bag("p1").size()
	for i in 5:
		var k: Object = story.shifts["p1"]
		link.to_host("kitchen", {"do": "start", "way": "boil"})
		var band: Array = Kitchen.WISHES[k.wishes[k.order]]
		await _until(func() -> bool: return k.heat > float(band[0]) + 0.05, 8.0)
		link.to_host("kitchen", {"do": "serve"})
	check(story.shifts.is_empty() and world.bag("p1").size() == before + 1, "good cooking earns a tip")
	town._close_papers()
	_at("desmond")
	check(not _say_quiet("Got any work"), "one shift a day")
	# a shift, dishonestly, many times
	var caught := 0
	var shown := 0.0
	for n in 200:
		world.day += 1
		story._open_shift("p1")
		var k: Object = story.shifts["p1"]
		var had: int = world.bag("p1").size()
		link.to_host("kitchen", {"do": "take"})
		link.to_host("kitchen", {"do": "take"})
		for i in 3:
			shown = shown + k.risk() / 3.0
			k.way = "boil"
			k.heat = 1.0
			k.serve()
		story._share_shift("p1")
		caught += int(world.bag("p1").size() == had)
	check(absf(caught - shown) < 28.0, "the shown risk is true (caught %d, shown %.0f of 200)" % [caught, shown])
	town._close_papers()
	# the pan at home
	var foot := _bag("plain_foot")
	var plain: int = story.worth(foot)
	link.to_host("cook", {"part": foot, "way": "fry", "heat": 0.75})
	check(story.worth(foot) > plain, "good cooking raises the price")
	check(not world.body("p1").attach(foot, &"foot_l") and world.ledger.place_of(foot) == "bag:p1", "cooked feet can't be sewn on")
	var burnt := _bag("plain_foot")
	link.to_host("cook", {"part": burnt, "way": "fry", "heat": 1.1})
	check(story.worth(burnt) < plain, "burnt ones are nearly worthless")
	link.to_host("cook", {"part": burnt, "way": "fry", "heat": NAN})
	# the market moves, and pays
	var spots: Dictionary = {}
	for i in 3:
		world.day += 1
		spots[world.place("nigel")] = true
	check(spots.size() == 3, "the stall moves every night")
	_at("nigel")
	check(_say("I've got something to sell") and _showing("market"), "Nigel opens the stall")
	link.to_host("sell", {"part": foot, "claim": 0})
	check(world.ledger.place_of(foot) == "eaten", "somebody eats well tonight")
	link.to_host("sell", {"part": foot, "claim": 0})
	link.to_host("sell", {"part": burnt, "claim": 77})
	check(world.ledger.place_of(burnt) == "bag:p1", "nonsense is refused")
	town._close_papers()
	# the famous leg
	_at("nigel")
	check(_say("Any special jobs") and _say("Consider it") and world.flag("leg") == 1, "the contract")
	_bag("plain_leg")
	_at("roland")
	check(_say("I've brought you") and world.flag("leg") == 2, "Sir Roland swaps")
	check(world.body("roland").part_in(&"leg_l") != 0, "and still has two legs")
	var legs: int = world.bag("p1").filter(func(id: int) -> bool: return PartCatalog.get_kind(world.ledger.kind_of(id))["slot"] == "leg").size()
	_at("nigel")
	check(_say("One famous leg") and world.flag("leg") == 9, "delivered")
	var after: int = world.bag("p1").filter(func(id: int) -> bool: return PartCatalog.get_kind(world.ledger.kind_of(id))["slot"] == "leg").size()
	check(after == legs + 2, "three legs for one (%d, then %d)" % [legs, after])


func _say_quiet(start: String) -> bool:
	return (last_talk.get("options", []) as Array).any(func(o: Array) -> bool: return (o[1] as String).begins_with(start))


## By file name: naming the screens here would load them before the autoloads exist.
func _showing(what: String) -> bool:
	return town._papers != null and (town._papers.get_script() as Script).resource_path.ends_with(what + "_screen.gd")


func _fever() -> void:
	var night: Node = town.night
	var body: Body = world.body("p1")
	# the laundry
	_at("elbows")
	var skin := body.part_in(&"skin")
	check(_say("Could you wash mine") and world.ledger.place_of(skin) == "laundry:p1" and body.part_in(&"skin") == 0, "your skin goes in the wash")
	_at("elbows")
	check(_say("Is mine done"), "it is not ready the same day")
	world.day += 1
	_at("elbows")
	check(_say("I've come for my skin") and body.part_in(&"skin") != 0, "you leave in a skin")
	check(world.ledger.parts_at("laundry:").is_empty() and world.ledger.exists(skin), "and yours still exists")
	check(world.ledger.part(body.part_in(&"skin")).get("clean", false), "it is clean")
	var mixed := 0
	for i in 200:
		var now := body.part_in(&"skin")
		night.laundry("p1", "in")
		night.laundry("p1", "out")
		if body.part_in(&"skin") != now:
			mixed += 1
	check(mixed > 25 and mixed < 80, "about a quarter get mixed up (%d of 200)" % mixed)
	# the gun
	_go(Vector3(18.6, 0.2, 9.2))
	link.to_host("shoot", {"what": "ped1"})
	check(world.heat < 30.0 and not town._gun.visible, "no shooting without a gun")
	link.to_host("gun")
	await _wait(0.1)
	check(town._gun.visible and not town._gun_on_wall.visible, "the gun is in your hand")
	for id: int in world.bag("p1"):
		if world.ledger.kind_of(id).contains("teeth"):
			world.ledger.move(id, "city")
	link.to_host("load")
	check(world.flag("shells_p1") == 4 and body.part_in(&"teeth") == 0, "it takes your own teeth if it must")
	link.to_host("load")
	check(world.flag("shells_p1") == 4, "one set at a time")
	_go(town.people.place(1) + Vector3(0, 0, 3.0))
	town.people._all[1]["hold"] = 0.0
	town.walker.face_towards(town.people.place(1) + Vector3(0, 1.1, 0))
	await physics_frame
	await process_frame
	town.walker.face_towards(town.people.place(1) + Vector3(0, 1.1, 0))
	town.walker._bob("walk", 0.0, 0.0)
	check(town._gun.target() == "ped1", "you hit who you aim at (%s)" % town._gun.target())
	for i in 6:
		link.to_host("shoot", {"what": "ped1"})
		OS.delay_msec(470)
	check(world.flag("shells_p1") == 0, "four shots and it is empty")
	story.raid()
	_go(Vector3(0, 0.2, -2))
	world.flags["shells_p1"] = 1
	link.to_host("shoot", {"what": "@whole"})
	check(float(story.actors["@whole"].get("out", 0.0)) > 5.0, "teeth stop a policeman for a while")
	story.end_chase("")
	# the dentist
	_go(Vector3(-4.0, 0.2, 13.4))
	link.to_host("dentist", {"do": "stake", "socket": "heart"})
	check(not night.games.has("p1"), "no hearts in the mouth")
	var bitten := false
	var won := false
	for i in 60:
		if body.part_in(&"nose") == 0:
			body.attach(world.ledger.create("plain_nose", "p1", "bag:p1"), &"nose")
		var had: int = world.bag("p1").size()
		link.to_host("dentist", {"do": "stake", "socket": "nose"})
		var g: RefCounted = night.games["p1"]
		for k in 5:
			link.to_host("dentist", {"do": "pull", "i": k})
		link.to_host("dentist", {"do": "stop"})
		if g.over == "bitten":
			bitten = true
			check(body.part_in(&"nose") == 0, "a bite takes the nose")
		elif g.over == "won":
			won = true
			check(body.part_in(&"nose") != 0 and world.bag("p1").size() > had, "a win pays and gives the nose back")
		if won and bitten:
			break
	check(won and bitten, "both happen")
	# the night
	night._end()
	night.fever["p1"] = 95.0
	link.to_host("tea")
	check(absf(float(night.fever["p1"]) - 83.0) < 0.1, "tea cools you down")
	night.fever["p1"] = 95.0
	if body.part_in(&"liver") != 0:
		body.lose(&"liver", "table:main")
	await _wait(0.1)
	check(world.flag("fever_night") == 1 and night.night > 100.0, "losing a liver tips you over")
	check(town._fever.night > 0.0, "and your screen knows")
	link.to_host("dentist", {"do": "stake", "socket": "nose"})
	if night.games.has("p1") and night.games["p1"].over == "":
		check(night.games["p1"].bonus == 1.5, "the Dentist pays more tonight")
	var rich: int = world.bag("p1").size()
	link.to_all("event", {"type": "won", "who": "p1", "parts": [], "hand": "", "tie": false})
	check(world.bag("p1").size() == rich + 1, "something rare is under the chair")
	night.night = 0.05
	await _wait(0.3)
	check(world.flag("fever_night") == 0 and float(night.fever["p1"]) < 40.0, "and then it is morning, more or less")
	check(world.ledger.problems().is_empty(), "every part is in one place")


## Every smaller game through the real messages: nothing is lost except what was staked, and cheats can't send nonsense.
func _games() -> void:
	var seen: Array = [{}]
	link.from_host.connect(func(kind: String, d: Dictionary) -> void:
		if kind == "game":
			seen[0] = d)
	var words: Dictionary = story.games.words
	for which: String in words:
		seen[0] = {}
		link.to_host("game", {"game": which})
		check(seen[0].is_empty(), which + " can't be played from across town")
		var at: Array = words[which]["at"]
		_go(Vector3(at[0], at[1], at[2] + 1.0))
		for round_ in 6:
			for id: int in world.bag("p1"):
				world.ledger.move(id, "city")
			var id := _bag("plain_hand")
			link.to_host("game", {"game": which})
			check(not seen[0].is_empty() and not (seen[0]["stakes"] as Array).is_empty(), which + " opens")
			link.to_host("game", {"game": which, "do": "stake", "part": 999999})
			link.to_host("game", {"game": which, "do": "stake", "part": id})
			var turns := 0
			while seen[0]["view"].get("over", "x") == "" and turns < 200:
				turns += 1
				var d: Dictionary = (seen[0]["view"]["moves"].pick_random()[1] as Dictionary).duplicate()
				d["game"] = which
				if d["do"] == "throw":
					d["aim"] = NAN if turns == 1 else randf_range(-1, 1)
					d["power"] = randf()
				if d["do"] == "sew":
					d["stitches"] = [Vector2(0.5, 0.2), "x"]
				link.to_host("game", d)
			var over: String = seen[0]["view"].get("over", "x")
			var place: String = world.ledger.place_of(id)
			check(over in ["won", "lost", "tie"] and (place.begins_with("kept:") if over == "lost" else place == "bag:p1"), "%s ends: %s, stake at %s" % [which, over, place])
			town._on_host("game", seen[0])
			await _wait(0.1)
			link.to_host("game", {"game": which, "do": "leave"})
	_go(Vector3(0.3, 0.15, 7.0))
	link.to_host("talk", {"who": "vince"})
	check(_say("Deal me in") and seen[0]["game"] == "autopsy", "Vince deals you in")
	# the Long Bet
	_go(Vector3(9.6, 0.15, 4.4))
	link.to_host("talk", {"who": "odds"})
	check(_say("Show me the slate") and seen[0]["game"] == "long", "Mr. Odds shows the slate")
	var stake := _bag("plain_arm")
	link.to_host("game", {"game": "long", "do": "bet", "part": stake, "i": 0})
	check(world.ledger.place_of(stake) == "bet:p1" and world.flag("bet_p1") == 1, "the bookmaker holds the stake")
	var before: int = world.bag("p1").size()
	link.to_all("event", {"type": "raid", "warned": false})
	check(world.flag("bet_p1") == 1, "the wrong thing happening pays nothing")
	link.to_all("event", {"type": "bump", "number": 1})
	check(world.ledger.place_of(stake) == "bag:p1" and world.bag("p1").size() > before + 1, "the right thing pays")
	link.to_host("game", {"game": "long", "do": "bet", "part": stake, "i": 1})
	link.to_host("sleep")
	check(world.ledger.place_of(stake) == "kept:odds:p1" and world.flag("bet_p1") == 0, "a quiet night loses it")
	_go(Vector3(0.3, 0.15, 7.0))
	link.to_host("game", {"game": "blink"})
	var hand: int = world.body("p1").part_in(&"hand_l")
	_go(Vector3(-3.2, 0.15, 12.2))
	link.to_host("game", {"game": "blink", "do": "stake", "part": hand})
	link.to_host("game", {"game": "blink", "do": "leave"})
	check(world.ledger.place_of(hand) == "kept:gary:p1", "walking out in the middle is losing")
