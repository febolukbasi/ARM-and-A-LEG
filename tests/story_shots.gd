extends SceneTree
## Pictures of the story content. xvfb-run godot --path . --fixed-fps 60 -s tests/story_shots.gd -- OUT_PREFIX a|b|c

var town: Node
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false                       # faster without a GPU; needs --fixed-fps 60
	for i in int(seconds * 60):
		await process_frame
	RenderingServer.render_loop_enabled = true


func _shot(name_: String) -> void:
	for f in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s_%s.png" % [out, name_])


func _look(from: Vector3, to: Vector3, wait := 0.5) -> void:
	town.walker.global_position = from
	town.host.where["p1"] = from
	town.walker.face_towards(to)
	await _wait(wait)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var link := root.get_node("Link")
	link.solo()
	var world := root.get_node("World")
	world.reset()
	world.hands_played = 1
	world.clock = 30.0
	town = (load("res://scenes/town.tscn") as PackedScene).instantiate()
	root.add_child(town)
	await _wait(0.4)
	var story: Node = town.story
	story._tomas_in = 9999.0
	match args[1]:
		"a":
			await _look(Vector3(-6.6, 0.15, -2.6), Vector3(-7.6, 1.45, -4.4))
			link.to_host("talk", {"who": "ferris"})
			await _shot("ferris")
			story._go("p1", "ferris", "")
			await _look(Vector3(-6.0, 0.15, 2.9), Vector3(-6.7, 0.7, 4.7))
			await _shot("rosa")
			await _look(Vector3(-16.4, 0.15, -3.2), Vector3(-17.4, 1.35, -5.1))
			await _shot("elbows")
			await _look(Vector3(1.6, 0.15, -8.6), Vector3(1.0, 1.4, -11.9))
			await _shot("pawl")
		"b":
			await _look(Vector3(18.5, 0.0, -0.8), Vector3(22, 0.8, 2.3))
			await _shot("car")
			await _look(Vector3(8.4, 0.15, -55.6), Vector3(10.6, 1.3, -58.3))
			await _shot("tibia")
			link.to_host("car", {"do": "out"})
			town.walker.global_position = town.car.global_position + Vector3(0, 0.2, 2)
			town.host.where["p1"] = town.walker.global_position
			link.to_host("car", {"do": "in"})
			await _wait(5.2)
			await _shot("drive")
			var body: Object = world.body("barry")
			world.touch(world.ledger.create("plain_skin", "elbows", "bag:p1"))
			for id: int in world.bag("p1"):
				body.attach(id, &"skin")
			link.to_host("car", {"do": "out"})
			await _look(Vector3(-0.3, 0.15, 11.0), Vector3(0, 1.2, 13.5), 0.8)
			await _shot("barry")
		"c":
			story.raid()
			await _look(Vector3(0.6, 0.15, 8.2), Vector3(-0.2, 1.3, 4.0), 5.0)
			town.walker.global_position = Vector3(1.0, 0.15, 11.5)
			town.walker.face_towards(Vector3(0, 1.3, 7.0))
			await _shot("raid")
			story.end_chase("")
			world.flags["seat"] = 1
			story._start_seat()
			story.actors["@seat"]["s"] = Ways.along(Vector3(6, 0, 0)) - 4.0
			town.walker.global_position = Vector3(9.5, 0.0, 1.8)
			town.walker.face_towards(Vector3(4.5, 0.6, 0))
			await _wait(0.35)
			await _shot("seat")
			story.actors.erase("@seat")
			world.touch(world.ledger.create("gold_teeth", "p1", "bag:p1"))
			await _look(Vector3(1.0, 0.15, -9.0), Vector3(1.0, 1.3, -11.9))
			town._open_trade()
			await _wait(0.2)
			await _shot("trade")
			await _look(Vector3(-39.9, 0.0, -44.0), Vector3(-30, 1.5, -58))
			await _shot("back")
		"d":
			await _look(Vector3(-10.4, 0.15, 1.5), Vector3(-11.6, 2.0, 6.0))
			await _shot("dinerout")
			await _look(Vector3(-9.6, 0.15, 7.0), Vector3(-12.6, 1.2, 14.0), 0.8)
			await _shot("diner")
			await _look(Vector3(-13.2, 0.15, 8.6), Vector3(-14.6, 1.3, 9.7), 0.8)
			await _shot("roland")
			world.touch(world.ledger.create("plain_foot", "p1", "bag:p1"))
			story._open_shift("p1")
			link.to_host("kitchen", {"do": "start", "way": "fry"})
			await _wait(1.4)
			await _shot("shift")
		"e":
			await _look(Vector3(26.0, 0.0, -1.0), Vector3(28.4, 2.6, 6.0))
			await _shot("courtout")
			await _look(Vector3(28.0, 0.15, 7.6), Vector3(28.0, 1.7, 15.0), 0.8)
			await _shot("courtroom")
			for e: String in ["ticket", "menu", "writing", "survey"]:
				world.flags["ev_" + e] = 1
			story._open_trial("p1", "hand")
			for i in 3:
				link.to_host("court", {"do": "juror", "i": i})
			await _wait(0.8)
			await _shot("trial")
			var v: Dictionary = story.trial.view()
			v.merge({"defendant": "p2", "name": "Your friend", "roles": {}})
			town._papers.show_trial(v)
			await _wait(0.1)
			await _shot("gallery")
			story._close_court()
			await _wait(0.2)
			var at: Array = world.place("nigel")
			var turn := Basis(Vector3.UP, at[3])
			var spot := Vector3(at[0], at[1], at[2])
			await _look(spot + turn * Vector3(0.5, 0, 2.9), spot + Vector3(0, 1.2, 0), 0.6)
			await _shot("nigel")
			world.touch(world.ledger.create("gold_teeth", "p1", "bag:p1"))
			var got: int = world.bag("p1")[0]
			story._market("p1")
			town._papers._pick = got
			story._market("p1")
			await _shot("market")
		"f":
			await _look(Vector3(43.0, 0.0, -24.0), Vector3(60, 4.4, -27.5))
			await _shot("arch")
			await _look(Vector3(60.0, 0.0, -20.0), Vector3(82, 4.6, -34))
			await _shot("square")
			await _look(Vector3(74.0, 0.0, -38.0), Vector3(74, 2.6, -50))
			await _shot("hall")
			await _look(Vector3(79.2, 0.1, -50.0), Vector3(75, 1.4, -54.4), 0.8)
			await _shot("moira")
		"g":
			await _look(Vector3(70.0, 0.0, -6.0), Vector3(67, 4.4, 6.0))
			await _shot("chapelout")
			await _look(Vector3(66.0, 0.15, 8.4), Vector3(66, 2.7, 19), 0.8)
			await _shot("chapel")
			await _look(Vector3(94.0, 0.0, -14.0), Vector3(118, 3.4, -30))
			await _shot("harbour")
		"h":
			await _look(Vector3(12.9, 0.15, 11.3), Vector3(11.3, 1.5, 10.95), 1.0)
			await _shot("mirror")
			await _look(Vector3(18.4, 0.15, 8.0), Vector3(12.4, 1.2, 13.0), 0.6)
			await _shot("flat")
			await _look(Vector3(1.6, 0.15, 14.2), Vector3(3.2, 1.55, 16.6), 0.8)
			await _shot("heart")
			await _look(Vector3(2.6, 0.15, -3.0), Vector3(0.3, 3.9, 6))
			await _shot("house")
		"i":
			world.day = 2
			await _look(Vector3(-3.2, 0.15, 12.9), Vector3(-4.7, 1.35, 14.5), 0.6)
			await _shot("mouth")
			link.to_host("dentist", {"do": "stake", "socket": "hand_l"})
			var d: Control = load("res://scripts/game/dentist_screen.gd").new()
			town._open_papers(d)
			await _wait(0.2)
			for t in 3:
				link.to_host("dentist", {"do": "tap", "i": t * 3})
			for t: int in [1, 2]:
				link.to_host("dentist", {"do": "pull", "i": t})
			town._place_papers()
			await _shot("dentist")
			town._close_papers()
		"j":
			await _look(Vector3(18.0, 0.15, 9.0), Vector3(19.7, 2.0, 9.1), 0.6)
			await _shot("wallgun")
			link.to_host("gun")
			link.to_host("load")
			town.night.fever["p1"] = 99.0
			town.night.add("p1", 5.0)
			await _look(Vector3(8.0, 0.15, 4.4), Vector3(-10, 3.4, -4), 4.0)
			town._note.text = ""
			await _shot("fever")
			await _look(Vector3(60.0, 0.0, -20.0), Vector3(82, 8.6, -44), 1.0)
			await _shot("moon")
		"n":
			world.clock = 60.0
			await _look(Vector3(74.4, 0.0, 2.4), Vector3(75.2, 1.5, 8.0), 0.8)
			await _shot("c_window")
			await _look(Vector3(75.6, 0.15, 12.2), Vector3(74.6, 1.5, 5.0), 0.8)
			await _shot("c_lookout")
			await _look(Vector3(78.4, 0.15, 7.6), Vector3(74.8, 1.35, 11.6), 0.6)
			await _shot("c_hats")
			await _look(Vector3(87.2, 0.15, 8.0), Vector3(83.0, 0.9, 12.4), 0.6)
			await _shot("c_spa")
			await _look(Vector3(95.4, 0.15, 8.4), Vector3(91.6, 1.3, 12.6), 0.6)
			await _shot("c_butcher")
			await _look(Vector3(8.4, 0.15, -7.0), Vector3(11.4, 1.35, -12.0), 0.6)
			await _shot("c_lost")
		"o":
			world.clock = 60.0
			await _look(Vector3(24.3, 0.15, -3.4), Vector3(24.3, 2.2, -18), 0.6)
			await _shot("c_alley")
			await _look(Vector3(24.3, 0.15, -14.0), Vector3(24.1, 2.6, -30), 0.6)
			await _shot("c_alley2")
			await _look(Vector3(69.0, 0.0, -52.0), Vector3(79, 9.5, -73), 0.6)
			await _shot("c_station")
			world.clock = 3.0
			await _look(Vector3(74.0, 14.0, -65.5), Vector3(78.5, 15.3, -73), 0.6)
			await _shot("c_platform")
			town.walker.global_position = Vector3(77.6, 14.05, -70.2)
			await _wait(0.1)
			town.railway._board()
			world.clock = 26.0
			await _wait(0.4)
			await _shot("c_ride")
			town.walker.face_towards(town.walker.global_position + Vector3(6, 1.0, -1.2))
			await _wait(0.3)
			await _shot("c_ride2")
			world.clock = 60.0
			await _wait(0.5)
		"p":
			world.clock = 450.0
			town.weather.pick(0.8)
			await _look(Vector3(-2, 0.1, -1.0), Vector3(16, 3.0, 4.0), 4.0)
			await _shot("c_day")
			await _look(Vector3(60.0, 0.0, -20.0), Vector3(82, 4.6, -34), 0.6)
			await _shot("c_daysquare")
			await _look(Vector3(94.0, 0.0, -14.0), Vector3(118, 3.4, -30), 0.4)
			await _shot("c_dayharbour")
			town.weather.pick(0.95)
			await _look(Vector3(18.0, 0.15, 1.6), Vector3(20.6, 0.4, 5.6), 1.5)
			await _shot("c_teeth")
			world.clock = 60.0
			town.weather.pick(0.6)
			await _look(Vector3(-2, 0.1, -1.0), Vector3(16, 3.0, 4.0), 8.0)
			await _shot("c_fog")
		"q":
			town.weather.pick(0.8)
			world.clock = 36.0
			await _look(Vector3(-6.2, 0.15, 3.0), Vector3(-8.2, 0.5, 5.15), 0.1)
			world.clock = 34.0
			await _wait(1.2)
			await _shot("c_dog")
			world.day = 3
			await _look(Vector3(73.6, 0.15, 11.2), Vector3(73.85, 1.3, 12.8), 0.6)
			await _shot("c_cat")
			await _look(Vector3(80.0, 0.0, -15.6), Vector3(80, 0.1, -19.5), 0.8)
			await _shot("c_pigeons")
			town.walker.global_position = Vector3(80, 0.05, -18.6)
			await _wait(0.8)
			await _shot("c_scatter")
			link.to_host("power", {"do": "hat", "n": 0})
		"t":
			var gh: Node = town.story.games
			for which: String in gh.words:
				var at: Array = gh.words[which]["at"]
				town.walker.global_position = Vector3(at[0], at[1], at[2] + 1.0)
				town.host.where["p1"] = town.walker.global_position
				var id: int = world.ledger.create("plain_hand", "p1", "bag:p1")
				link.to_host("game", {"game": which})
				link.to_host("game", {"game": which, "do": "stake", "part": id})
				for d: Dictionary in {"autopsy": [{"do": "claim", "n": 2}], "curling": [{"do": "throw", "aim": 0.1, "power": 0.74}], "finger": [], "rats": [{"do": "back", "i": 2}, {"do": "sing"}], "blink": [{"do": "stare"}, {"do": "stare"}], "surgery": []}[which]:
					d["game"] = which
					link.to_host("game", d)
				await _wait(1.6)
				await _shot("g_" + which)
				town._close_papers()
		"r", "s":
			world.clock = 60.0
			for shop: String in (["teeth_lamps", "laundry", "moi"] if args[1] == "r" else ["pawl", "oops", "eels"]):
				var plot: Array = load("res://scripts/core/ways.gd").ACROSS[shop]
				var mid: float = plot[0] + plot[1] * 0.5
				await _look(Vector3(mid + 0.6, 0.0, -2.6), Vector3(mid + 0.5, 1.9, -7.0), 0.8)
				await _shot("x_%s_out" % shop)
				await _look(Vector3(mid - 2.0, 0.15, -6.9), Vector3(mid + 1.0, 1.15, -11.6), 0.6)
				await _shot("x_" + shop)
		"1":
			world.day = 3
			world.flags["pet"] = 9
			world.flags["pet_hat"] = 1
			world.flags["paper"] = 2
			world.touch(world.ledger.create("gambler_eye", "vince", "jar:home"))
			world.touch(world.ledger.create("dancer_leg", "lenny", "fridge:home"))
			await _look(Vector3(14.9, 0.15, 11.2), Vector3(15.5, 1.7, 13.8), 0.6)
			await _shot("1_flat")
			var pet: Vector3 = town._things._all["pet"][0].global_position
			await _look(pet + Vector3(-0.5, 0, -0.9), pet + Vector3(0, 0.1, 0), 0.05)
			await _shot("1_pet")
			for f: String in ["arms", "rug", "hooks", "eye", "bowl"]:
				world.flags["furn_" + f] = 1
			world.changed.emit()
			await _look(Vector3(18.6, 0.15, 12.2), Vector3(12.6, 1.3, 9.0), 0.4)
			await _shot("1_home")
			await _look(Vector3(17.2, 0.15, 10.6), Vector3(19.0, 1.7, 13.9), 0.4)
			await _shot("1_home2")
			town.antics.decorate()
			await _wait(0.1)
			await _shot("1_shop")
			town._close_papers()
			town.antics.fridge()
			await _wait(0.2)
			await _shot("1_fridge")
			town._close_papers()
			town._open_mirror(true)
			await _wait(0.2)
			await _shot("1_bag")
			town._bag.closed.emit()
			await _look(Vector3(-20, 0.2, 2.0), Vector3(-25, 7.0, 7.0), 0.3)
			town.antics.swing()
			await _wait(0.25)
			await _shot("1_gut")
			await _look(Vector3(0, 0.2, 1.0), Vector3(-10, 1.5, 1.0), 1.5)
			town.antics.send("hand")
			await _wait(0.5)
			await _shot("1_hand")
			town.antics.recall()
			await _look(Vector3(24.0, 0.2, -19.4), Vector3(25.6, 0.3, -20.7), 0.6)
			await _shot("1_vent")
			town.antics.send("hand")
			town.antics.scout.global_position = Vector3(27.1, 0.5, -19.7)
			town.antics.scout.rotation.y = -PI / 2 - 0.55
			await _wait(0.4)
			await _shot("1_club")
		"2":
			await _look(Vector3(24.0, 0.05, -15.6), Vector3(25.1, 0.4, -18.0), 0.4)
			await _shot("2_box")
			await _look(Vector3(85.6, 0.05, -22.6), Vector3(87.2, 0.4, -20.5), 0.4)
			await _shot("2_case")
		"z":
			world.clock = 60.0
			await _look(Vector3(-5.3, 0.15, 3.6), Vector3(-5.6, 1.4, 5.4), 0.5)
			await _shot("z_sports")
			_others_shot()
			await _look(Vector3(2, 0.1, 1.5), Vector3(0, 0.9, -1.2), 1.0)
			await _shot("z_wheels")
			town.toggle_pause()
			await _wait(0.3)
			await _shot("z_settings")
			town.toggle_pause()
			link.to_host("say", {"text": "Is this your leg?"})
			story.modes.begin("hunt")
			await _wait(0.6)
			await _shot("z_hunt")
		"x":
			world.clock = 60.0
			for a: Array in [["rope", Vector3(0.6, 0.15, 12.9), Vector3(-0.15, 1.4, 17)]]:
				await _look(a[1], a[2], 0.5)
				await _shot("x_" + a[0])
			story._do("p1", "stairs", "set up 1")
			story._do("p1", "stairs", "build_other")
			for a: Array in [["stairs", Vector3(-0.1, 0.15, 14.6), Vector3(-0.15, 2.9, 22)], ["top", Vector3(-0.15, 4.4, 26.6), Vector3(0, 5.9, 37)], ["drawers", Vector3(3.0, 4.4, 29.0), Vector3(-5.5, 6.0, 33)], ["other", Vector3(1.0, 4.4, 33.3), Vector3(1.5, 5.8, 34.8)]]:
				await _look(a[1], a[2], 0.5)
				await _shot("x_" + a[0])
			story._do("p1", "other", "final")
			await _wait(0.5)
			town._sit()
			await _wait(1.0)
			await _shot("x_last")
		"y":
			world.clock = 60.0
			for a: Array in [["police_out", Vector3(65, 0, -56.5), Vector3(62.5, 2.4, -62)], ["police_in", Vector3(60.5, 0.15, -63.4), Vector3(64.0, 1.2, -69)], ["police_in2", Vector3(66.5, 0.15, -63.4), Vector3(60.0, 1.2, -69)], ["visage", Vector3(-17.9, 0.15, -10.2), Vector3(-17.2, 1.3, -12.0)], ["femur", Vector3(6.4, 0.15, -56.2), Vector3(5.8, 1.1, -58.0)], ["plane", Vector3(88.5, 0.02, -0.2), Vector3(90.5, 1.9, -6.0)]]:
				await _look(a[1], a[2], 0.5)
				await _shot("y_" + a[0])
		"u", "v", "w":
			world.clock = 60.0
			var ids: Array = world.things.keys().filter(func(t: String) -> bool: return not t in ["repo", "picket2"])
			for i in ids.size():
				if i % 3 != ["u", "v", "w"].find(args[1]):
					continue
				var t: Dictionary = world.things[ids[i]]
				for c: String in t["if"]:
					var w := c.trim_prefix("!").split(" ")
					if w[1] == "day":
						world.day = w[2].to_int()
					else:
						world.flags[w[1]] = w[2].to_int() + (1 if c.begins_with("!") else 0)
				world.changed.emit()
				await _look(t["at"] * Vector3(1, 0, 1) + Vector3(0.5 + sin(t["turn"]) * (2.3 + float(t["size"])), 0.15, cos(t["turn"]) * (2.3 + float(t["size"]))), t["at"] + Vector3(0, minf(float(t["up"]), 1.3), 0), 0.4)
				await _shot("t_" + ids[i])
		"k", "l", "m":
			var who: Array = {"k": ["denise", "vince", "palm", "phil", "oops", "mikes", "linda", "oliver", "mrh", "collective"], "l": ["ruth", "foot", "fandango", "loaf", "sedge", "pinch", "nick", "shanks", "vesper", "stamp"], "m": ["dolores", "moss", "plenty", "kev", "mrsh"]}[args[1]]
			for w: String in who:
				var p: Array = world.people[w]["places"][0] if world.people[w].has("places") else world.people[w]["place"]
				var at := Vector3(p[0], p[1], p[2])
				var ahead := Vector3(sin(p[3]), 0, cos(p[3]))
				await _look(at + ahead * 1.75, at + Vector3(0, 0.95, 0), 0.5)
				await _shot("p_" + w)
			if args[1] == "m":
				await _look(Vector3(-6.0, 0.15, -56.0), Vector3(-8.7, 0.6, -57.7), 0.5)
				await _shot("p_clive")
				for i in 3:
					var f: Vector3 = town.people.place([13, 0, 18][i])
					await _look(f + Vector3(2.4, 0, 1.6), f + Vector3(0, 0.9, 0), 0.2)
					await _shot("p_street%d" % i)
	quit()


func _others_shot() -> void:
	town._on_stream("p2", [Vector3(0, 0.1, -1.2), 0.4, 0.0, 1])
	town.friends.event({"type": "wheels", "who": "p2", "on": true}, town._others)
	town._on_stream("p3", [Vector3(-1.5, 1.15, -1.3), 0.4, 0.0, 1])
	town._on_stream("p4", [Vector3(-1.5, 0.1, -1.2), 0.4, 0.0, 1])
