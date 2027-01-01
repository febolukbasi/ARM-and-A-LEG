extends Node
## Every part and every body in the current game (autoload "World").
## The host changes things; everyone else receives copies of what changed.

signal changed

const SAVE := "user://save.json"
## How players look until they can choose for themselves.
const LOOKS: Array = [["driver", "lenny"], ["punk", "lenny"], ["bruiser", "tony"], ["scarface", "lenny"], ["dreamer", "tony"], ["pirate", "lenny"]]
## Faces Monsieur Visage has in the drawer.
const FACES: Array[String] = ["magician", "sailor", "clerk", "hippie", "twin", "hatter"]
const START: Dictionary = {"heart": "loaner_heart"}

var ledger := PartLedger.new()
var bodies: Dictionary = {}
var people: Dictionary = {}
## Conversations, the journal, and what the stories leave lying about.
var talk: Dictionary = {}
var quests: Dictionary = {}
var things: Dictionary = {}
var hands_played := 0
var day := 1
var clock := 0.0
var cups: Dictionary = {}
var bladder: Dictionary = {}
## What has happened so far, shared by everyone in the game, and how interested the police are (0 to 100).
var flags: Dictionary = {}
var heat := 0.0
var _dirty: Dictionary = {}


func _ready() -> void:
	people = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))
	talk = JSON.parse_string(FileAccess.get_file_as_string("res://data/talk.json"))
	quests = JSON.parse_string(FileAccess.get_file_as_string("res://data/quests.json"))
	things = StoryBook.read(talk, quests).things
	Link.from_host.connect(_on_host)
	Link.person_joined.connect(func(person: String, _back: bool) -> void: send_everything(person))
	ledger.moved.connect(_on_moved)


func reset() -> void:
	ledger.from_data({"next": 1, "parts": {}})
	bodies.clear()
	_dirty.clear()
	hands_played = 0
	day = 1
	cups.clear()
	bladder.clear()
	flags.clear()
	heat = 0.0


func body(person: String) -> Body:
	if not bodies.has(person):
		bodies[person] = Body.new(person, ledger)
	return bodies[person]


## Host only. Gives someone a body the first time they appear.
func ensure(person: String) -> Body:
	var b := body(person)
	if ledger.parts_at("body:%s/" % person).is_empty() and ledger.parts_at("bag:" + person).is_empty():
		b.grow(people[person].get("special", {}) if people.has(person) else START)
		for id in ledger.parts_at("body:%s/" % person):
			_dirty[id] = true
	return b


## Where somebody stands today. Some move every night.
func place(person: String) -> Array:
	if person == "other" and flag("end_other") == 1:                          # out, with a bus pass
		return [-8.0, 0.15, 5.0, 2.8]
	var p: Dictionary = people.get(person, {})
	if p.has("places"):
		return (p["places"] as Array)[day % (p["places"] as Array).size()]
	return p.get("place", [])


func flag(what: String) -> int:
	return int(flags.get(what, 0))


## Conditions that are the same for everybody: "flag NAME N", "min NAME N" (or "min day N"). A leading ! means not.
func allows(list: Array) -> bool:
	for c: String in list:
		var w := c.trim_prefix("!").split(" ")
		var n := day if w[1] == "day" else flag(w[1])
		if (n == w[2].to_int() if w[0] == "flag" else n >= w[2].to_int()) == c.begins_with("!"):
			return false
	return true


func look(person: String) -> Dictionary:
	if person == "barry" and body("barry").part_in(&"skin") != 0:             # dressed at last
		var dressed: Dictionary = (people["barry"] as Dictionary).duplicate()
		dressed["outfit"] = "barryskin"
		dressed["head"] = "barryskin"
		return dressed
	if people.has(person) and person != "other":
		return people[person]
	if person == "other" and not Link.roster.is_empty():                      # made from everybody who ever lost at this table
		var first := str(Link.roster.keys()[0])
		var you := look(first)
		return {"name": "The Other You", "outfit": you["outfit"], "head": LOOKS[(maxi(first.trim_prefix("p").to_int(), 1) - 1) % LOOKS.size()][0], "size": 1.0 if Link.roster.size() == 1 else 1.3, "nerves": 0.1, "gait": {}}
	var pick: Array = LOOKS[(maxi(person.trim_prefix("p").to_int(), 1) - 1) % LOOKS.size()]
	return {"name": person_name(person), "outfit": pick[1], "head": FACES[flag("face_" + person) - 1] if flag("face_" + person) > 0 else pick[0], "gait": {}, "nerves": 0.15}


func person_name(person: String) -> String:
	if people.has(person):
		return people[person]["name"]
	if things.has(person):
		return things[person]["name"]
	if Link.roster.has(person):
		return Link.roster[person]["name"]
	return "The House" if person == "house" else person


## A cup of tea is worth exactly 0.01% luck, up to ten cups. It wears off overnight.
func luck_from_tea(person: String) -> float:
	return 0.0001 * minf(float(cups.get(person, 0.0)), 10.0)


func bursting(person: String) -> bool:
	return float(bladder.get(person, 0.0)) >= 5.0


func bag(person: String) -> Array[int]:
	return ledger.parts_at("bag:" + person)


func touch(id: int) -> void:
	_dirty[id] = true


func send_everything(person: String) -> void:
	var all: Dictionary = {}
	for id in ledger.parts_at(""):
		all[id] = ledger.part(id)
	Link.to_person(person, "parts", {"all": true, "parts": all})


func save_game() -> void:
	if not Link.is_host():
		return
	var file := FileAccess.open(SAVE + ".new", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"version": 1, "hands": hands_played, "day": day, "cups": cups, "bladder": bladder, "flags": flags, "heat": heat, "friends": Link.tokens(), "ledger": ledger.to_data()}))
	file.close()
	DirAccess.rename_absolute(SAVE + ".new", SAVE)


## Returns false and starts fresh when there is no usable save. Parts left on a table belong to the dealer:
## quitting does not undo a bet.
func load_game() -> bool:
	reset()
	if not FileAccess.file_exists(SAVE):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not data is Dictionary or data.get("version", 0) != 1:
		return false
	ledger.from_data(data["ledger"])
	hands_played = int(data["hands"])
	day = int(data.get("day", 1))
	cups = data.get("cups", {})
	bladder = data.get("bladder", {})
	flags = data.get("flags", {})
	flags.erase("fever_night")
	flags.erase("chase")                                                       # nobody is still running after you
	heat = float(data.get("heat", 0.0))
	if not ledger.problems().is_empty():
		push_warning("Save is damaged: %s" % [ledger.problems()])
		reset()
		return false
	for id in ledger.parts_at("table:"):
		ledger.move(id, "bag:tony")
	for id in ledger.parts_at("tomas"):
		ledger.move(id, "shop:pawl")
	Link.recall(data.get("friends", {}))
	changed.emit()
	return true


func _on_moved(id: int, _from: String, _to: String) -> void:
	_dirty[id] = true


func _process(_delta: float) -> void:
	if _dirty.is_empty():
		return
	if Link.is_host():
		var some: Dictionary = {}
		for id: int in _dirty:
			some[id] = ledger.part(id)
		for person: String in Link.roster:
			if person != Link.me:
				Link.to_person(person, "parts", {"all": false, "parts": some})
	_dirty.clear()
	changed.emit()


func _on_host(kind: String, data: Dictionary) -> void:
	if kind == "story" and not Link.is_host():
		flags = data["flags"]
		heat = data["heat"]
	if kind != "parts" or Link.is_host():
		return
	if data["all"]:
		ledger.from_data({"next": 1, "parts": {}})
		bodies.clear()
	ledger.merge(data["parts"])
	changed.emit()
