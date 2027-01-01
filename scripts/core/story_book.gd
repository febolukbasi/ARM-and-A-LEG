class_name StoryBook
extends RefCounted
## Reads the stories in data/stories/*.txt into the same shape as data/talk.json, so writing one needs no code.
##
## ? id | Title              a quest; lines after it are "stage  journal text"
## @ id | Name | x y z | model size height | Prompt | conditions      a thing in the world you can use (it talks like a person)
## # id                      a person or thing; what follows is theirs
## ^ conditions -> node      how a conversation starts, tried before the older ones
## = node      + node        a new node, or more answers for an existing one
## ~ seconds -> node         too slow, and you go there
## ! presses seconds good bad    hammer the space bar
## > Words [if: a; b] [do: x; y] [check: nerve 50 good bad] -> node       an answer. "->" alone ends the conversation
## Anything else is what they say. More lines are other things they might say. "\n" breaks a line.

const FOLDER := "res://data/stories/"

var talk: Dictionary = {}
var quests: Dictionary = {}
var things: Dictionary = {}
var _adding := false


static func read(into: Dictionary = {}, journal: Dictionary = {}) -> StoryBook:
	var b := StoryBook.new()
	b.talk = into
	b.quests = journal
	for file in DirAccess.get_files_at(FOLDER):
		if file.ends_with(".txt"):
			b._parse(FileAccess.get_file_as_string(FOLDER + file), file)
	return b


func _parse(text: String, file: String) -> void:
	var who := ""
	var node: Dictionary = {}
	var quest := ""
	var starts := 0
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("//"):
			continue
		var rest := line.substr(1).strip_edges()
		match line[0]:
			"?":
				var f := rest.split("|")
				quest = f[0].strip_edges()
				quests[quest] = {"title": f[1].strip_edges(), "stages": {}}
			"@":
				var f := rest.split("|")
				var at := f[2].strip_edges().split_floats(" ", false)
				var m := f[3].strip_edges().split(" ", false)
				things[f[0].strip_edges()] = {"name": f[1].strip_edges(), "at": Vector3(at[0], at[1], at[2]), "turn": at[3] if at.size() > 3 else 0.0, "model": m[0], "size": m[1].to_float(), "up": m[2].to_float(), "prompt": f[4].strip_edges(), "if": _list(f[5]) if f.size() > 5 else []}
				quest = ""
			"#":
				who = rest
				quest = ""
				starts = 0
				if not talk.has(who):
					talk[who] = {"start": [], "nodes": {}}
			"^":
				var f := rest.split("->")
				(talk[who]["start"] as Array).insert(starts, [f[0].strip_edges(), f[1].strip_edges()])
				starts += 1
			"=":
				_adding = false
				node = {"text": [], "options": []}
				if (talk[who]["nodes"] as Dictionary).has(rest):
					push_error("%s: %s/%s is there twice" % [file, who, rest])
				talk[who]["nodes"][rest] = node
			"+":
				_adding = true
				node = talk[who]["nodes"][rest]
			"~":
				var f := rest.split("->")
				node["time"] = f[0].to_float()
				node["late"] = f[1].strip_edges()
			"!":
				var f := rest.split(" ", false)
				node["mash"] = [f[0].to_int(), f[1].to_float(), f[2], f[3]]
			">":
				_answer(node, rest)
			_:
				if quest != "":
					quests[quest]["stages"][line.get_slice(" ", 0)] = line.substr(line.find(" ") + 1).strip_edges()
				else:
					(node["text"] as Array).append(line.replace("\\n", "\n"))


func _answer(node: Dictionary, line: String) -> void:
	var cut := line.rfind("->")
	var o := {"say": line.left(cut), "to": line.substr(cut + 2).strip_edges()}
	for key: String in ["if", "do", "check"]:
		var a: int = (o["say"] as String).find("[%s:" % key)
		if a >= 0:
			var b: int = (o["say"] as String).find("]", a)
			var inside := (o["say"] as String).substr(a + key.length() + 2, b - a - key.length() - 2)
			o["say"] = (o["say"] as String).left(a) + (o["say"] as String).substr(b + 1)
			if key == "check":
				var w := inside.split(" ", false)
				o["check"] = [w[0], w[1].to_float(), w[2], w[3]]
			else:
				o[key] = _list(inside)
	o["say"] = (o["say"] as String).strip_edges()
	if o.has("check"):
		o["say"] += " {check %s %s}" % [o["check"][0], o["check"][1]]
	var list: Array = node["options"]
	if _adding and not list.is_empty() and list[-1]["to"] == "" and not list[-1].has("do"):
		list.insert(list.size() - 1, o)                                    # a goodbye stays at the bottom
	else:
		list.append(o)


static func _list(t: String) -> Array:
	var out: Array = []
	for w in t.split(";"):
		if w.strip_edges() != "":
			out.append(w.strip_edges())
	return out
