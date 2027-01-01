extends SceneTree
## The town without graphics. godot --headless --path . -s tests/test_town.gd            one player, all systems
## With "host" or "join" as an argument it becomes half of a two-player test (see run_town_net.sh).

var _checks := 0
var _failures := 0
var town: Node
var link: Node
var world: Node
var events: Array[Dictionary] = []


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _last(type: String) -> Dictionary:
	for i in range(events.size() - 1, -1, -1):
		if events[i]["type"] == type:
			return events[i]
	return {}


func _until(what: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if what.call():
			return true
		await _wait(0.1)
		t += 0.1
	return false


func _open(first_time: bool) -> void:
	world.hands_played = 0 if first_time else 1
	var t := Time.get_ticks_msec()
	town = (load("res://scenes/town.tscn") as PackedScene).instantiate()
	root.add_child(town)
	await _wait(0.2)
	print("town ready in %.1f s" % ((Time.get_ticks_msec() - t) / 1000.0))


func _run() -> void:
	link = root.get_node("Link")
	world = root.get_node("World")
	link.from_host.connect(func(kind: String, data: Dictionary) -> void:
		if kind == "event":
			events.append(data))
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		await _alone()
	else:
		await _together(args[0], int(args[1]) if args.size() > 1 else 2)
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _alone() -> void:
	link.solo()
	world.reset()
	await _open(true)
	check(town.table.sitting, "a new game starts at the casino table")
	for i in 5:
		town.next_intro()
	check(town._intro == -1, "the wake-up ends")
	var body: Body = world.body("p1")
	check(body.kind_in(&"heart") == "loaner_heart", "you have a loaner heart")
	town.table.get_node("Host").quick = true
	link.to_host("ready")
	check(await _until(func() -> bool: return town.table.hud.my_turn(), 5), "the first hand reaches you")
	link.to_host("poker", {"do": "bet", "sockets": [&"ear_l"]})
	await _wait(0.3)
	check(body.part_in(&"ear_l") == 0, "the ante leaves your body")
	check(town._low_pass.cutoff_hz < 10000.0, "one ear hears less")
	town.table.stand()
	check(await _until(func() -> bool: return not _last("won").is_empty(), 15), "the hand ends without you if you walk off")
	check(not town.walker.frozen, "you can walk again")
	# every movement type can climb the kerb and get through the casino door
	for missing: Array in [[], [&"leg_l"], [&"leg_l", &"leg_r"], [&"leg_l", &"leg_r", &"arm_l", &"arm_r"]]:
		for s: StringName in [&"leg_l", &"leg_r", &"arm_l", &"arm_r"]:
			if body.part_in(s) == 0:
				for id: int in world.bag("p1"):
					if world.ledger.kind_of(id) == "plain_" + String(s).left(3):
						body.attach(id, s)
						break
		for s: StringName in missing:
			body.lose(s, "bag:p1")
		town.walker.global_position = Vector3(1.5, 0.05, 1.5)
		await _wait(0.1)
		Input.action_press("forward")
		town.walker.face_towards(Vector3(1.5, 0.2, 4.6))
		var up := await _until(func() -> bool: return town.walker.global_position.z > 4.4, 9)
		town.walker.face_towards(Vector3(0, 0.2, 5.0))
		await _until(func() -> bool: return absf(town.walker.global_position.x) < 0.25, 6)
		town.walker.face_towards(Vector3(0, 0.2, 9.0))
		var in_ := await _until(func() -> bool: return town.walker.global_position.z > 7.0, 12)
		Input.action_release("forward")
		check(up and in_, "%s gets up the kerb (%s) and into the casino (%s)" % [body.movement(), up, in_])
	# tea
	for i in 5:
		link.to_host("tea")
	await _wait(0.1)
	check(is_equal_approx(world.luck_from_tea("p1"), 0.0005), "five cups are exactly 0.05% luck")
	check(world.bursting("p1"), "five cups have consequences")
	link.to_host("toilet")
	check(not world.bursting("p1"), "the bathroom helps")
	# a sneeze, and picking up what came off
	for id: int in world.bag("p1"):
		if world.ledger.kind_of(id) == "plain_leg" and body.part_in(&"leg_l") == 0:
			link.to_host("sew", {"part": id, "socket": "leg_l", "stitches": [Vector2(0.1, 0.9)]})
	await _wait(0.1)
	check(body.part_in(&"leg_l") != 0, "sewing works in the flat")
	var tries := 0
	while world.ledger.parts_at("ground:").is_empty() and tries < 200:
		tries += 1
		town.host.sneeze("p1", 1.0)
	await _wait(0.2)
	var lying: Array = world.ledger.parts_at("ground:")
	check(not lying.is_empty() and town._on_ground.has(lying[0]), "a badly sewn part ends up on the ground")
	link.to_host("pickup", {"part": lying[0]})
	check(world.ledger.place_of(lying[0]) == "bag:p1", "and can be picked up")
	town.walker.global_position = Vector3(-20, 0.2, 0)
	await _wait(0.1)
	world.ledger.move(lying[0], "ground:20.00,0.00,0.00")
	link.to_host("pickup", {"part": lying[0]})
	check(world.ledger.place_of(lying[0]).begins_with("ground:"), "nobody picks things up from across town")
	# time
	for i in 32:
		link.to_host("sleep")
	check(world.day == 33, "nights pass")
	check(body.part_in(&"head") != 0 and body.part_in(&"heart") != 0, "running out of days is not the end")
	check(world.ledger.problems().is_empty(), "every part is in one place")
	town._open_mirror()
	await _wait(0.1)
	check(town._bag != null, "the mirror opens")
	town._bag.closed.emit()
	for i in 12:
		town.people.chat(i)
	check(town._subtitle.text != "", "people talk")
	link.recall({"an old friend": "p4"})
	world.save_game()
	link.close()
	var parts: int = world.ledger.parts_at("").size()
	check(world.load_game() and world.ledger.parts_at("").size() == parts and world.day == 33, "save and load")
	check(link.tokens().get("an old friend") == "p4", "friends get their own bodies back from a save")


## role: "host", "join1", "join2"... many: how many people should turn up.
## join1 talks, climbs on the host, is thrown, and a part changes bags.
func _friends(role: String, many: int) -> void:
	if role == "join1":
		link.to_host("say", {"text": "Hello"})
		link.to_host("emote", {"n": 0})
	check(await _until(func() -> bool: return town.friends._lines.size() >= 1, 10), role + " hears people talk")
	await _wait(0.5)
	var p1 := "p1"
	if role == "host":
		for p: String in link.roster:
			if link.roster[p]["name"] == "join1":
				p1 = p
		var id: int = world.ledger.create("plain_nose", "p1", "bag:p1")
		world.touch(id)
		town.walker.global_position = Vector3(20, 0.2, 1.0)
		await _until(func() -> bool: return town._others[p1]["to"].distance_to(town.walker.global_position) < 1.6 and town.friends._load == p1, 15)
		check(town.friends._load == p1, "the host is carrying join1")
		town.walker.global_position = Vector3(28, 0.2, 1.0)
		await _until(func() -> bool: return (town._others[p1]["to"] as Vector3).distance_to(Vector3(28, 1.2, 1.0)) < 1.2, 8)
		check((town._others[p1]["to"] as Vector3).distance_to(Vector3(28, 1.2, 1.0)) < 1.2, "join1 comes along")
		link.to_host("give", {"who": p1, "part": id})
		check(world.ledger.place_of(id) == "bag:" + p1, "a part is lent")
		link.to_host("throw", {"turn": 0.0})
		await _until(func() -> bool: return (town._others[p1]["to"] as Vector3).z < -1.5, 8)
		check((town._others[p1]["to"] as Vector3).z < -1.5 and town.friends._load == "", "join1 is thrown")
		link.to_host("swipe", {"who": p1})
		await _until(func() -> bool: return world.ledger.place_of(id) == "bag:p1", 8)
		check(world.ledger.place_of(id) == "bag:" + p1 or world.ledger.place_of(id) == "bag:p1", "nothing is lost")
	elif role == "join1":
		await _until(func() -> bool: return (town._others["p1"]["to"] as Vector3).x > 19.0, 15)
		town.walker.global_position = Vector3(20.8, 0.2, 1.0)
		await _wait(0.6)
		link.to_host("ride", {"who": "p1"})
		check(await _until(func() -> bool: return town.walker.carried_by != null, 8), "join1 climbs on")
		check(await _until(func() -> bool: return town.walker.carried_by == null, 20), "and comes off again")
		await _wait(2.5)
	await _wait(1.0)


func _together(role: String, many: int) -> void:
	link.my_name = role
	link.set_token("town-test-" + role)
	world.reset()
	if role == "host":
		check(link.host(24633) == "", "hosting works")
	else:
		for tries in 6:                                                    # the host may still be loading
			link.join("127.0.0.1", 24633)
			if await _until(func() -> bool: return link.me != "", 6):
				break
		check(link.me.begins_with("p") and link.me != "p1", role + " joins")
	await _open(false)
	var place := func(person: String) -> float: return -5.0 + 2.0 * int(person.trim_prefix("p"))
	town.walker.global_position = Vector3(place.call(link.me), 0.2, 1.0)
	check(await _until(func() -> bool: return town._others.size() == many - 1, 60), "%s sees all %d others (%d)" % [role, many - 1, town._others.size()])
	await _wait(3.0)
	var people: Array = town._others.keys()
	for friend: String in people:
		check(absf((town._others[friend]["rig"] as Node3D).position.x - (place.call(friend) as float)) < 0.3, "%s sees %s in the right place" % [role, friend])
		check(world.ledger.parts_at("body:%s/" % friend).size() == 27, "%s knows what %s is made of" % [role, friend])
	await _friends(role, many)
	town._sit()
	if role == "host":
		town.table.get_node("Host").quick = true
	check(await _until(func() -> bool: return people.all(func(f: String) -> bool: return town.table.seats.has(f)) and town.table.seats.has(link.me), 30), role + " sees everybody at the table")
	await _wait(1.0)
	link.to_host("ready")
	check(await _until(func() -> bool: return town.table.hud.my_turn(), 40), role + " gets a turn")
	link.to_host("poker", {"do": "bet", "sockets": [&"liver"]})
	var done := false
	for i in 300:
		if not _last("won").is_empty():
			done = true
			break
		if many > 2 and role == "join1" and i == 4:                         # one person's cable falls out mid-hand
			link.close()
			return
		if town.table.hud.my_turn():
			link.to_host("poker", {"do": "fold" if town.table._view["owed"] > 0 else "check"})
		await _wait(0.15)
	check(done, role + " finishes a hand together")
	if many > 2:
		check(await _until(func() -> bool: return town._others.size() == many - 2, 10), role + " notices who left")
	check(world.ledger.problems().is_empty(), role + ": ledger adds up")
	await _wait(1.5 if role != "host" else 4.0)
