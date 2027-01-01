class_name CourtScreen
extends PanelContainer
## Your view of a trial. It sits at the bottom so you can still see the witness. Friends in the room can shout.

signal act(data: Dictionary)

var mine := true
var mouth: CharacterRig
var _heard := ""
var _box := VBoxContainer.new()


func _ready() -> void:
	custom_minimum_size = Vector2(1180, 0)
	_box.add_theme_constant_override("separation", 8)
	add_child(_box)


## Reads out whatever is new: the charge, the answer, or else the next statement.
func _read_out(v: Dictionary) -> void:
	for t: String in Array((v["said"] as String).split("\n\n")) + [v.get("line", "")]:
		if t == "" or _heard.contains(t):
			continue
		var judge := t.begins_with("Judge Mandible: ")
		var seconds := Sounds.voice("court", t, null if judge else mouth)
		if seconds > 0.0:
			if mouth != null and not judge:
				mouth.say(t, seconds)
			break
	_heard = v["said"] + "\n\n" + v.get("line", "")


func _exit_tree() -> void:
	Sounds.hush()
	if is_instance_valid(mouth):
		Sounds.hush(mouth)


func show_trial(v: Dictionary) -> void:
	_read_out(v)
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	mine = v["defendant"] == Link.me
	var role := str((v.get("roles", {}) as Dictionary).get(Link.me, ""))
	var acting := mine or role == "lawyer"
	_text(v["title"] + ("" if mine else "   (watching %s)" % v["name"]), 22, GameHud.PINK)
	GameHud.heading(_box.get_child(0), 30)
	var row := HBoxContainer.new()
	_box.add_child(row)
	var mood := ProgressBar.new()
	mood.value = v["favour"]
	mood.show_percentage = false
	mood.custom_minimum_size = Vector2(420, 20)
	mood.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mood)
	var l := Label.new()
	l.text = "  The jury: %d of 100. Over 50 wins it." % v["favour"]
	l.add_theme_font_size_override("font_size", 19)
	row.add_child(l)
	if v["said"] != "":
		_text(v["said"], 22, GameHud.PAPER)
	if not mine and v["phase"] != "done":
		_friend(v, role)
	elif mine and (v.get("roles", {}) as Dictionary).values().has("lawyer") and v["phase"] != "done":
		GameHud.button(_box, "Fire your lawyer", func() -> void: act.emit({"do": "fire"}))
	if not mine and role == "" and v["phase"] in ["witness", "closing"]:
		var shout := HBoxContainer.new()
		_box.add_child(shout)
		GameHud.button(shout, "Speak up for %s" % v["name"], func() -> void: act.emit({"do": "nudge", "for": true}))
		GameHud.button(shout, "Testify against them, happily", func() -> void: act.emit({"do": "nudge", "for": false}))
	match v["phase"]:
		"jury":
			_text("Pick three jurors. (%d of 3)" % (v["jurors"] as Array).size(), 21, Color.WHITE)
			var grid := GridContainer.new()
			grid.columns = 2
			_box.add_child(grid)
			for i in (v["all_jurors"] as Array).size():
				var j: Dictionary = v["all_jurors"][i]
				var b := GameHud.button(grid, "%s\n%s Likes %s." % [j["name"], j["about"], {"proof": "proof", "charm": "a good cry", "nerve": "nerve"}[j["likes"]]], func() -> void: act.emit({"do": "juror", "i": i}))
				b.disabled = not acting or (v["jurors"] as Array).has(i)
				b.custom_minimum_size.x = 570
				GameHud.paper(b, Color(0.80, 0.82, 0.76))
		"witness":
			_text("%s: \"%s\"" % [v["who"], v["line"]], 26, Color.WHITE)
			if acting:
				var acts := HBoxContainer.new()
				acts.add_theme_constant_override("separation", 10)
				_box.add_child(acts)
				var ask := GameHud.button(acts, "Mime a question" if v["mime"] else "Question that", func() -> void: act.emit({"do": "press"}))
				ask.disabled = v["pressed"]
				GameHud.button(acts, "Let it stand", func() -> void: act.emit({"do": "next"}))
				_text("Object with evidence (%d wrong guesses left):" % v["objections"] if not (v["evidence"] as Array).is_empty() else "You have no evidence. Somebody in town must.", 19, GameHud.PAPER)
				var papers := GridContainer.new()
				papers.columns = 2
				_box.add_child(papers)
				for e: Array in v["evidence"]:
					var b := GameHud.button(papers, "%s\n%s" % [e[1], e[2]], func() -> void: act.emit({"do": "object", "with": e[0]}))
					b.custom_minimum_size.x = 565
					b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					b.add_theme_font_size_override("font_size", 17)
					GameHud.paper(b)
					b.disabled = int(v["objections"]) <= 0
		"closing":
			for i in (v["closings"] as Array).size():
				var b := GameHud.button(_box, v["closings"][i], func() -> void: act.emit({"do": "close", "i": i}))
				b.disabled = not acting
		"done":
			if mine:
				GameHud.button(_box, "Leave the dock", func() -> void: act.emit({"do": "leave"}))
	reset_size()


## What a friend can be in somebody else's trial.
func _friend(v: Dictionary, role: String) -> void:
	var row := HBoxContainer.new()
	_box.add_child(row)
	match role:
		"":
			var taken: Array = (v.get("roles", {}) as Dictionary).values()
			for r: Array in [["lawyer", "Be their lawyer"], ["prosecutor", "Be the prosecutor"], ["juror", "Join the jury"]]:
				if r[0] == "juror" or not taken.has(r[0]):
					GameHud.button(row, r[1], func() -> void: act.emit({"do": "role", "role": r[0]}))
		"prosecutor":
			var b := GameHud.button(row, "Lead the witness (%d left). Hurts more, unless they can disprove it." % v["leads"], func() -> void: act.emit({"do": "lead"}))
			b.disabled = v["led"] or int(v["leads"]) <= 0 or v["phase"] != "witness"
		"juror":
			for yes: bool in [true, false]:
				var b := GameHud.button(row, "Vote innocent" if yes else "Vote guilty", func() -> void: act.emit({"do": "vote", "for": yes}))
				b.disabled = (v["votes"] as Dictionary).get(Link.me) == yes


func _text(t: String, size: int, colour: Color) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 1130
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	_box.add_child(l)
