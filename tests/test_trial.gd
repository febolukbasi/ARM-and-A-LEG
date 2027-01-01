extends SceneTree
## Plays every trial thousands of ways. godot --headless --path . -s tests/test_trial.gd

func _initialize() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/trials.json"))
	var bad := 0
	var checks := 0
	for id: String in all:
		var names: Array = (all[id]["evidence"] as Dictionary).keys()
		var beats: Dictionary = {}
		for w: Dictionary in all[id]["witnesses"]:
			for l: Dictionary in w["lines"]:
				if l.has("beaten"):
					beats[l["beaten"]] = true
		if beats.size() != names.size():
			print("FAIL some evidence in ", id, " is never useful"); bad += 1
		for style: String in ["good", "none", "random"]:
			for have in (names.size() + 1):
				var won := 0
				for n in 300:
					var mine: Array[String] = []
					names.shuffle()
					mine.assign(names.slice(0, have))
					var t := Trial.new(id, all, mine, {"charm": randi_range(-1, 4), "nerve": randi_range(-1, 4), "focus": randi_range(0, 3)}, n % 4 == 0)
					var steps := 0
					while t.phase != "done" and steps < 200:
						steps += 1
						match t.phase:
							"jury": t.act({"do": "juror", "i": randi() % 6 if style != "good" else [0, 3, 1][t.jurors.size()]})
							"witness":
								var b: String = t.current().get("beaten", "")
								if style == "good" and t.evidence.has(b):
									t.act({"do": "object", "with": b})
								elif style == "random" and randf() < 0.3 and not t.evidence.is_empty():
									t.act({"do": "object", "with": t.evidence.pick_random()})
								elif style != "none" and not t.pressed:
									t.act({"do": "press"})
								else:
									t.act({"do": "next"})
							"closing": t.act({"do": "close", "i": 0 if style == "good" else randi() % 3})
						for junk: Dictionary in [{}, {"do": "juror", "i": 99}, {"do": "close", "i": -4}, {"do": "object", "with": "a goose"}]:
							if t.phase != "jury" or junk.get("i", 0) == 99:
								t.act(junk)
					checks += 1
					if t.phase != "done" or t.favour < 0 or t.favour > 100:
						print("FAIL a trial that never ends: ", t.view()); bad += 1
					won += int(t.innocent)
				if (style == "good" and have == names.size() and won < 225) or (style == "none" and have == 0 and won > 60):
					print("FAIL %s is not fair: %s, %d" % [id, style, won]); bad += 1
				print("%s, %-6s with %d pieces of evidence: %d%% acquitted" % [id, style, have, won / 3])
	print("%d checks, %d failed" % [checks, bad])
	quit(1 if bad > 0 else 0)
