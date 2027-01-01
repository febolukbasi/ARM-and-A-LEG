class_name HomeHost
extends Node
## What the flat does for you: the fridge, the jar, the wallpaper and small comforts. Host only.

## Each works once a day. Tiny, and each has a price: {stat: amount}.
const TREATS: Dictionary = {
	"socks": [{"luck": 0.001, "charm": -0.1}, "You put on the lucky socks. They aren't a pair. Luck +0.10%. People can tell. Charm -0.1."],
	"nap": [{"nerve": 0.2, "focus": -0.1}, "Four minutes on the sofa. You dream you're a sofa. Nerve +0.2. Focus -0.1."],
	"stretch": [{"grip": 0.2}, "You touch your toes. Somebody's toes. Grip +0.2. Something goes \"tick\"."],
	"cigar": [{"charm": 0.2, "steady": -0.1}, "Half a cigar, found. You feel like a man who owns a boat. Charm +0.2. Steady hands -0.1."],
	"soup": [{"focus": 0.2}, "Cold soup from the fridge. It was yesterday's. It remembers. Focus +0.2. You'll need the toilet."],
	"cream": [{"steady": 0.2, "grip": -0.2}, "Hand cream. It was next to the butter. It might be the butter. Steady hands +0.2. Grip -0.2."]}
const PAPERS := 5

var story: StoryHost


func _ready() -> void:
	Link.from_person.connect(_on_person)


func _on_person(person: String, kind: String, d: Dictionary) -> void:
	if kind != "home" or Ways.room(story.where(person)) != "flat":
		return
	var id := int(d.get("part", 0))
	match str(d.get("do", "")):
		"treat": treat(person, str(d.get("what", "")))
		"store": _put(person, id, "bag:" + person, "fridge:home", "The %s goes in next to the milk. The milk moves over.")
		"fetch": _put(person, id, "fridge:home", "bag:" + person, "You take out the %s. It's cold, and it says so.")
		"jar":
			for old in World.ledger.parts_at("jar:home"):
				_put(person, old, "jar:home", "bag:" + person, "The %s comes out of its jar. It had just got comfortable.")
			if id != 0:
				_put(person, id, "bag:" + person, "jar:home", "The %s goes in the good jar. It turns to face the room.")
		"paper": story.set_flag("paper", (World.flag("paper") + 1) % PAPERS)


func _put(person: String, id: int, from: String, to: String, words: String) -> void:
	if World.ledger.move(id, to, from):
		World.touch(id)
		story.tell(person, words % PartCatalog.part_name(World.ledger.kind_of(id)).to_lower())
		World.save_game()


func treat(person: String, what: String) -> void:
	if not TREATS.has(what):
		return
	if World.flag("%s_%s" % [what, person]) == World.day:
		story.tell(person, "Once a day is a treat. Twice is a problem.")
		return
	World.flags["%s_%s" % [what, person]] = World.day
	var b := World.body(person)
	for stat: String in TREATS[what][0]:
		b.boost[stat] = float(b.boost.get(stat, 0.0)) + float(TREATS[what][0][stat])
	Link.to_person(person, "event", {"type": "boost", "boost": b.boost.duplicate(), "text": TREATS[what][1]})
	if what == "soup":
		World.bladder[person] = float(World.bladder.get(person, 0.0)) + 1.0
	elif what == "stretch":
		story.town.sneeze(person, 0.3)


func new_day() -> void:
	for p in story.players():
		World.body(p).boost.clear()
		Link.to_person(p, "event", {"type": "boost", "boost": {}, "text": ""})
