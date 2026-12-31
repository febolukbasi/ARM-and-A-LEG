extends SceneTree
## Does every special part do what its label says? Each check wears one part, in the real town, without graphics.
## godot --headless --fixed-fps 60 --path . -s tests/test_powers.gd

var _checks := 0
var _failures := 0
var town: Node
var link: Node
var world: Node
var story: Node
var pw: Node
var events: Array[Dictionary] = []
var subs: Array[String] = []


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _wear(kind: String, socket: StringName) -> void:
	var b: Body = world.body("p1")
	if b.part_in(socket) != 0:
		b.lose(socket, "city")
	b.attach(world.ledger.create(kind, "roland", "bag:p1"), socket, "sewn", 1.0)


func _strip(socket: StringName) -> void:
	var b: Body = world.body("p1")
	var slot: String = Body.SOCKETS[socket]
	b.lose(socket, "city")
	b.attach(world.ledger.create("plain_" + slot, "p1", "bag:p1"), socket, "sewn", 1.0)


func _go(at: Vector3) -> void:
	town.walker.global_position = at
	town.walker.velocity = Vector3.ZERO
	town.host.where["p1"] = at


func _said(bit: String) -> bool:
	return events.any(func(e: Dictionary) -> bool: return str(e.get("text", "")).contains(bit))


func _got(type: String) -> bool:
	return events.any(func(e: Dictionary) -> bool: return e["type"] == type)


func _table(kinds: Dictionary) -> FleshPoker:
	var led := PartLedger.new()
	var bodies := {}
	for who: String in ["me", "you"]:
		var b := Body.new(who, led)
		for s: StringName in Body.SOCKETS:
			b.attach(led.create(kinds[who][s] if kinds.has(who) and kinds[who].has(s) else "plain_" + (Body.SOCKETS[s] as String), who, "bag:" + who), s, "born", 1.0)
		bodies[who] = b
	return FleshPoker.new(led, "t", bodies)


func _run() -> void:
	link = root.get_node("Link")
	world = root.get_node("World")
	link.from_host.connect(func(kind: String, data: Dictionary) -> void:
		if kind == "event":
			events.append(data))
	link.solo()
	world.reset()
	world.hands_played = 1
	town = (load("res://scenes/town.tscn") as PackedScene).instantiate()
	root.add_child(town)
	await _wait(0.3)
	story = town.story
	story._tomas_in = 9999.0
	pw = story.powers
	await _hands()
	await _senses()
	await _legs()
	_nights()
	_tongues()
	_cards()
	check(world.ledger.problems().is_empty(), "every part is in one place")
	var words := 0
	for k: String in PartCatalog.kinds():
		if not k.begins_with("plain_"):
			words += 1
	print("%d special kinds" % words)
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _hands() -> void:
	_wear("pickpocket_hand", &"hand_l")
	_go(town.people.place(0) + Vector3(0.8, 0, 0))
	var bag: int = world.bag("p1").size()
	var stole := false
	for i in 12:
		_go(town.people.place(0) + Vector3(0.8, 0, 0))
		pw.steal("p1")
		stole = stole or world.bag("p1").size() > bag
	check(stole, "pickpocket's hand steals something")
	_strip(&"hand_l")
	_wear("wanted_hand", &"hand_l")
	world.heat = 0.0
	await _wait(1.2)
	check(world.heat >= 14.0, "wanted hand keeps the police interested (%.1f)" % world.heat)
	_strip(&"hand_l")
	world.heat = 0.0
	_wear("boxer_arm", &"arm_l")
	events.clear()
	_go(town.people.place(1) + Vector3(0.7, 0, 0))
	pw._shove("p1", "ped1")
	check(_got("bump") and _got("swing"), "boxer's arm knocks a passer-by")
	events.clear()
	pw._shove("p1", "ped1")
	check(not _got("bump"), "no machine-gun punches")
	town.powers.struck_by({"type": "raid"})
	check(town.walker._stun > 1.0, "boxer's arm flinches at whistles")
	town.walker.stun(0.0)
	_strip(&"arm_l")
	events.clear()
	await _wait(1.0)
	pw._shove("p1", "ped1")
	check(not _got("swing"), "a plain arm does not punch")
	_wear("surgeon_hand", &"hand_l")
	var sew: Control = load("res://scripts/game/sewing_screen.gd").new()
	root.add_child(sew)
	sew.open(world.ledger.create("plain_ear", "p1", "bag:p1"), &"ear_l", 1.0, true)
	check(sew.drifts, "surgeon's hand wanders")
	sew.free()
	_strip(&"hand_l")


func _senses() -> void:
	_wear("lighthouse_eye", &"eye_l")
	await _wait(0.1)
	check(town.powers._lamp.visible, "lighthouse eye shines")
	events.clear()
	link.to_host("hide", {"on": true})
	check(not story.hidden.has("p1") and _said("wardrobe"), "and cannot hide")
	_wear("glass_eye", &"eye_l")
	await _wait(0.1)
	check(not town.powers._lamp.visible and town.powers._dark.visible, "glass eye is dark on that side")
	_strip(&"eye_l")
	await _wait(0.1)
	check(not town.powers._dark.visible, "two eyes see everything")
	_wear("priest_ear", &"ear_l")
	_go(town.people.place(2) + Vector3(1, 0, 0))
	check(town.powers.overhear() != "", "priest's ear overhears")
	_wear("boxer_ear", &"ear_l")
	story.night.night = 0.0
	story.night.fever.clear()
	story.night.add("p1", 10.0)
	check(absf(float(story.night.fever["p1"]) - 5.0) < 0.1, "boxer's ear halves fever")
	_strip(&"ear_l")
	story.night.fever.clear()
	_wear("drinker_nose", &"nose")
	await _wait(0.1)
	check(town.powers._nose.visible and town.powers._nose.text.contains("SOUP"), "drinker's nose points at soup")
	_strip(&"nose")
	_wear("baritone_lung", &"lungs")
	events.clear()
	pw._on_person("p1", "power", {"do": "sing"})
	check(_got("song"), "the lung sings")
	events.clear()
	pw._on_person("p1", "power", {"do": "sing"})
	check(not _got("song"), "and then rests")
	_strip(&"lungs")


func _legs() -> void:
	_go(Vector3(8, 0.3, 4.4))
	await _wait(0.6)
	_wear("divorced_kneecaps", &"kneecaps")
	town.walker.jump(0.1)
	check(town.walker.velocity.y > 6.0, "kneecaps agree: enormous jump")
	town.walker.velocity = Vector3.ZERO
	_go(Vector3(8, 0.3, 4.4))
	await _wait(0.8)
	town.walker.jump(0.5)
	check(town.walker.velocity.y < 3.0 and town.walker._push.length() > 5.0, "kneecaps disagree: sideways")
	_strip(&"kneecaps")
	var plain: float = world.body("p1").pace()
	_wear("dancer_leg", &"leg_l")
	check(world.body("p1").pace() > plain * 1.05, "dancer's leg is quick")
	_strip(&"leg_l")
	_wear("grandma_arm", &"arm_l")
	await _wait(0.2)
	check(town.walker._ray.target_position.z < -4.0, "grandma's arm reaches twice as far")
	_strip(&"arm_l")
	_wear("famous_leg", &"leg_l")
	town.walker._push = Vector3.ZERO
	var d: Vector3 = Ways.DOORS["diner"]
	_go(Vector3(d.x + 0.5, 0.3, d.z))
	town.powers._through_a_door("", "diner")
	check(town.walker._push.z < -3.0, "famous leg refuses stage right")
	town.walker._push = Vector3.ZERO
	_go(Vector3(d.x - 0.3, 0.3, d.z))
	town.powers._through_a_door("", "diner")
	check(town.walker._push.length() < 0.1, "and accepts stage left")
	world.flags.erase("autograph_p1")
	events.clear()
	pw._autograph("p1")
	check(_said("THE leg"), "famous leg is recognised")
	_strip(&"leg_l")
	_wear("crooked_spine", &"spine")
	var b: Body = world.body("p1")
	world.ledger.part(b.part_in(&"ear_l"))["hold"] = 0.05
	var fell := 0
	for i in 60:
		fell += b.sneeze(1.0, randf, "city").size()
	check(fell == 0, "crooked spine holds everything")
	_strip(&"spine")
	for i in 60:
		fell += b.sneeze(1.0, randf, "city").size()
	check(fell > 0, "without it, bad sewing falls off")
	for s: StringName in Body.SOCKETS:                                       # sixty sneezes take their toll
		if b.part_in(s) == 0:
			b.attach(world.ledger.create("plain_" + (Body.SOCKETS[s] as String), "p1", "bag:p1"), s, "sewn", 1.0)


func _nights() -> void:
	_wear("baritone_lung", &"lungs")
	events.clear()
	pw.new_day()
	check(_said("sang in your sleep"), "the lung sings at night")
	_strip(&"lungs")
	_wear("burglar_foot", &"foot_l")
	events.clear()
	for i in 40:
		pw.new_day()
	check(_got("wake_out"), "burglar's foot goes out")
	check(pw.slips_away("p1", story.where("p1") + Vector3(20, 0, 0), 40.0) and not pw.slips_away("p1", story.where("p1") + Vector3(2, 0, 0), 40.0), "and is hard to follow, unless they are close")
	_strip(&"foot_l")
	_wear("liver_hero", &"liver")
	world.bladder["p1"] = 0.0
	town.host._on_person("p1", "tea", {})
	check(float(world.bladder["p1"]) == 0.0, "the liver handles tea")
	for i in 60:
		pw.new_day()
	check(world.body("p1").part_in(&"liver") == 0, "and then goes to the pub")
	world.body("p1").attach(world.ledger.create("plain_liver", "p1", "bag:p1"), &"liver", "sewn", 1.0)
	_wear("critic_stomach", &"stomach")
	world.cups["p1"] = 10.0
	town.host._new_day()
	check(float(world.cups["p1"]) == 5.0, "critic's stomach keeps half the luck")
	_strip(&"stomach")
	town.host._new_day()
	check(float(world.cups["p1"]) == 0.0, "a plain one keeps none")
	_wear("auctioneer_jaw", &"teeth")
	world.ledger.create("plain_kidney", "p1", "bag:p1")
	events.clear()
	for i in 60:
		pw.after_hand("p1")
	check(_said("SOLD"), "the jaw buys things by accident")
	_strip(&"teeth")
	_wear("understudy_face", &"nose")
	pw.met("p1", "tony")
	check(world.flag("face_p1") > 0 and pw.slips_away("p1", story.where("p1"), 5.0) and not pw.slips_away("p1", story.where("p1"), 40.0), "the understudy borrows a face, for a while")
	_strip(&"nose")


func _tongues() -> void:
	story._open.erase("p1")
	var before: float = story.chance("p1", "charm", 50.0)
	_wear("judge_tongue", &"tongue")
	check(story.chance("p1", "charm", 50.0) > before + 0.15 or before > 0.75, "judge's tongue persuades")
	var p: Array = world.place("nigel")
	_go(Vector3(p[0], p[1], p[2]) + Vector3(0.8, 0, 0))
	var id: int = world.ledger.create("plain_kidney", "p1", "bag:p1")
	events.clear()
	story._sell("p1", {"part": id, "claim": 1})
	check(world.ledger.place_of(id) == "bag:p1" and _said("perfectly ordinary"), "and cannot lie at the market")
	_strip(&"tongue")
	_wear("butcher_nose", &"nose")
	events.clear()
	story._sell("p1", {"part": id, "claim": 0})
	check(world.ledger.place_of(id) != "bag:p1" and _said("THIS WAS"), "butcher's nose announces the owner")
	_strip(&"nose")
	check(pw.persuasion("p1", "charm", "shanks") == 0.0, "sailors have no reason yet")
	_wear("tattoo_arm", &"arm_l")
	check(pw.persuasion("p1", "charm", "shanks") > 0.1, "sailors trust the tattoo")
	_strip(&"arm_l")


func _cards() -> void:
	var leaks := {}
	for way: Array in [["dealer_hand", &"hand_l"], ["drinker_nose", &"nose"], ["smoker_lungs", &"lungs"], ["tiny_brain", &"brain"], ["plain_nose", &"nose"]]:
		leaks[way[0]] = [0, 0]
		for i in 250:
			var g := _table({"me": {way[1]: way[0]}})
			for t in 3:
				if g.phase == FleshPoker.Phase.ANTE:
					var who := g.whose_turn()
					var all := g.can_stake(who)
					g.act(who, {"do": "bet", "sockets": all.slice(0, 1) if g.worth(who, all[0]) >= FleshPoker.ANTE_MIN else all.slice(0, 5)})
			if g.phase == FleshPoker.Phase.ANTE or g.phase == FleshPoker.Phase.DONE:
				continue
			if not (g.players["me"]["body"] as Body).has_kind(way[0]):
				g.players["me"]["body"].attach(g.ledger.create(way[0], "me", "bag:me"), way[1], "sewn", 1.0)
			g._leak("me", true)
			if g.reads.has("me"):
				leaks[way[0]][0 if g.reads["me"] < 0 else 1] += 1
	print("leaks [weak, strong]: ", leaks)
	check(leaks["dealer_hand"][0] > 20 and leaks["dealer_hand"][1] == 0, "dealer's hand taps on bad cards only")
	check(leaks["drinker_nose"][0] > 20, "drinker's nose glows on a bluff")
	check(leaks["smoker_lungs"][0] == 0 and leaks["smoker_lungs"][1] > 5, "smoke hides bad cards, coughs at good ones")
	check(leaks["tiny_brain"] == [0, 0] and leaks["plain_nose"] == [0, 0], "a tiny brain gives nothing away")
	var g := _table({"me": {&"eye_l": "gambler_eye", &"hand_l": "dealer_hand"}, "you": {&"eye_l": "gambler_eye"}})
	var right := true
	var any := false
	for i in 80:
		g = _table({"me": {&"eye_l": "gambler_eye", &"hand_l": "dealer_hand"}})
		var seen := g.glimpses("me")
		for other: String in seen:
			any = true
			for c: int in seen[other]:
				right = right and FleshPoker.marked(c) and (g.players[other]["cards"] as Array).has(c)
		right = right and g.glimpses("you").is_empty()
	check(any and right, "gambler's eye sees real marked cards, and only marked ones")
	check(g._peek("me") == "" and g._peek("me") != "" and g._peek("you") != "", "one peek per game, with the right hand")
	var h := _table({"me": {&"hand_l": "pianist_hand"}})
	var k := _table({})
	check(h.swap_risk("me") < k.swap_risk("me"), "pianist's hand makes cheating safer (%.2f < %.2f)" % [h.swap_risk("me"), k.swap_risk("me")])
