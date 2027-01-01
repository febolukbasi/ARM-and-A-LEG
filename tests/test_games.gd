extends SceneTree
## Are the smaller games' shown chances true, do they always end, and what do sensible players earn?
## godot --headless --path . -s tests/test_games.gd

var _seen := {}                                                      # "game shown" -> [n, happened, sum of shown]


func _note(what: String, p: float, happened: bool) -> void:
	var key := "%s %d" % [what, roundi(p * 20.0)]
	var was: Array = _seen.get(key, [0, 0, 0.0])
	_seen[key] = [was[0] + 1, was[1] + int(happened), was[2] + p]


func _initialize() -> void:
	var failed := 0
	var checks := 0
	for which: String in ["autopsy", "curling", "finger", "rats", "blink", "surgery"]:
		for way: String in ["sensible", "cheat", "random"]:
			var net := 0.0
			var won := 0
			var stuck := 0
			var n := 400 if which == "curling" else 6000
			for k in n:
				var g: SideGame = load("res://scripts/core/games/%s.gd" % which).new()
				g.begin(1, 20, 1.0, {"steady": 1.0, "charm": 1.0}, 1)
				var turns := 0
				while g.over == "" and turns < 300:
					turns += 1
					_move(g, which, way)
				stuck += int(g.over == "")
				net += g.prize() if g.over == "won" else (-20 if g.over == "lost" else 0)
				won += int(g.over == "won")
			print("%-8s %-9s wins %2.0f%%, earns %+.1f of a stake worth 20" % [which, way, 100.0 * won / n, net / n])
			checks += 2
			if stuck > 0 or absf(net / n) > 30.0:
				failed += 1
				print("FAIL %s %s: stuck %d" % [which, way, stuck])
			if way == "random" and net / n > 2.0:
				failed += 1
				print("FAIL %s pays people who don't think" % which)
	for key: String in _seen:
		var s: Array = _seen[key]
		if s[0] > 1500:
			checks += 1
			if absf(float(s[1]) / s[0] - s[2] / s[0]) > 0.045:
				failed += 1
				print("FAIL %s: shown %.3f, happened %.3f" % [key, s[2] / s[0], float(s[1]) / s[0]])
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


func _move(g: SideGame, which: String, way: String) -> void:
	var m: Array = g.moves()
	var d: Dictionary = (m.pick_random() as Array)[1]
	match which:
		"autopsy":
			var a := g as LiarsAutopsy
			if way != "random":
				d = {"do": "claim", "n": a.claim + 1}
				if way == "cheat" and a.felt < 0:
					d = {"do": "feel"}
				elif a.claimed_by == "him" and 1.0 - a._odds(a.claim) + (0.15 if a.twitch else -0.15) > 0.5:
					d = {"do": "liar"}
			var total := a.mine.count(true) + a.his.count(true)
			if d["do"] == "claim" and a.claimed_by == "" and a.felt < 0:
				_note("autopsy", a._odds(d["n"]), total >= d["n"])
		"curling":
			if way == "sensible" or d["do"] == "throw":
				d = {"do": "throw", "aim": randfn(0.0, 0.15), "power": 0.75 + randfn(0.0, 0.03)} if way != "random" else {"do": "throw", "aim": randf_range(-1, 1), "power": randf()}
		"finger":
			var f := g as FingerRoulette
			if way != "random":
				d = {"do": "leave_table"} if f.spins >= 2 else ({"do": "spin"} if f.tried else {"do": "flatter" if way == "sensible" else "ring"})
			if d["do"] == "spin":
				var p := f.risk(0)
				f.act(d)
				_note("finger", p, f.pointed == 0)
				return
		"rats":
			var r := g as RatOpera
			if way == "sensible" and r.mine >= 0:
				d = {"do": "sing"}
			elif way == "cheat" and r.mine >= 0 and r.meddled < 2:
				d = {"do": "honey"}
			if d["do"] == "sing":
				var p := r.risk(r.mine)
				r.act(d)
				_note("rats", p, r.over == "won")
				return
		"blink":
			var b := g as BlinkGame
			if way != "random":
				d = {"do": "swap"} if b.dry > 55.0 and b.left > 0 else ({"do": "blow"} if way == "cheat" and b.beat == 0 else ({"do": "squint"} if b.dry > 50.0 and not b.warned else ({"do": "face"} if b.dry < 40.0 else {"do": "stare"})))
			if d["do"] == "stare":
				var p := BlinkGame.risk(b.dry + b.stare())
				b.act(d)
				_note("blink", p, b.over == "lost" or b.over == "tie")
				return
		"surgery":
			var s := g as DoubleSurgery
			if d["do"] == "sew":
				var q := randf_range(0.55, 0.95) if way != "random" else randf_range(0.1, 0.7)
				var st: Array[Vector2] = []
				for i in 8:
					st.append(Vector2((i + 0.5) / 8.0, 1.0 - q))
				d = {"do": "sew", "stitches": st}
			elif way == "sensible" and s.round_ >= 2:
				d = {"do": "stop"}
	g.act(d)
