class_name CityHost
extends Node
## Marrow's calendar: one thing for the whole city every other day. Host only. The words are in data/stories/events.txt.

const EVENTS: Array[String] = ["sneeze", "tax", "notea", "swap", "marathon", "tv", "moon"]
const PARTNERS: Array[String] = ["vince", "gary", "denise", "moss", "brimble", "plenty"]
const SWAPS: Array[StringName] = [&"nose", &"ear_l", &"ear_r", &"kidney_l", &"liver"]
const NEWS: Dictionary = {
	"sneeze": ["THE MARROW MAIL\nSNEEZE SEASON", "\"Hold on to your nose,\" says doctor. \"Hold on to mine,\" says patient.", "Anything badly sewn may leave without notice. Hats are no help."],
	"tax": ["THE MARROW MAIL\nTAX DAY", "Inspectors want three per cent of everybody. The maths gets messy.", "Report to the board on the front street, and stand still."],
	"notea": ["THE MARROW MAIL\nTEA: NONE", "There's no tea. Repeat, there is no tea. Society to collapse within the hour. Sandwiches.", "The last bag in Marrow is outside the diner, on a cushion."],
	"swap": ["SWAP NIGHT", "At midnight everybody swapped one part with a stranger. It's tradition. It's nobody's fault.", "You have somebody else's {part}. Yours is out there, having breakfast. Ask around."],
	"marathon": ["THE MARROW MAIL\nCITY MARATHON TODAY", "Legs may enter without their owners. Owners may enter without their legs, but it's been pointed out that they don't win.", "Starts outside the House."],
	"tv": ["THE MARROW MAIL\nLIVE TONIGHT, FROM THE SQUARE", "\"Whose Is It Anyway?\" The show where somebody always finds out.", "Contestants wanted. Bring all of yourself, if it's yours."],
	"moon": ["THE MARROW MAIL", "WEATHER: fine. MOON: fine. There is nothing to report about the moon.", "The telescope in the Square is closed. Nobody looked through it. Stop asking."]}

var story: StoryHost
var _sneeze := 30.0


static func event_on(day: int) -> String:
	return EVENTS[(day - 4) / 2 % EVENTS.size()] if day >= 4 and day % 2 == 0 else ""


## Returns true if the city is busy today, so nothing private should happen as well.
func new_day() -> bool:
	for e in EVENTS:
		if e != "swap" and World.flag(e) in [1, 2]:
			World.flags[e] = 0
	if World.flag("swap") != 0:                                             # you had all day
		for p in story.players():
			swap_back(p, PARTNERS[World.flag("swap") - 1], false)
		World.flags["swap"] = 0
	var today := event_on(World.day)
	if today == "":
		return false
	start(today)
	return true


func start(today: String) -> void:
	World.flags[today] = 1
	var fill: Dictionary = {}
	if today == "swap":
		World.flags["swap"] = randi_range(1, PARTNERS.size())
	for p in story.players():
		if today == "swap":
			fill["part"] = _swap(p, PARTNERS[World.flag("swap") - 1])
			if fill["part"] == "":
				fill["part"] = "sympathy"
		Link.to_person(p, "event", {"type": "cards", "lines": (NEWS[today] as Array).map(func(l: String) -> String: return l.format(fill))})
	story.share()


func _swap(person: String, with: String) -> String:
	var body := World.body(person)
	for socket in SWAPS:
		if body.part_in(socket) != 0:
			var kind := body.kind_in(socket)
			body.lose(socket, "kept:swap:" + person)
			var id := World.ledger.create("plain_" + PartCatalog.get_kind(kind)["slot"], with, "bag:" + person)
			body.attach(id, socket)
			World.ledger.part(id)["swapped"] = socket
			World.touch(id)
			return PartCatalog.part_name(kind).to_lower()
	return ""


func swap_back(person: String, with: String, asked := true) -> void:
	for id in World.ledger.parts_at("kept:swap:" + person):
		var mine: Dictionary = {}
		for other in World.ledger.parts_at("body:%s/" % person):
			if World.ledger.part(other).has("swapped"):
				mine = {"id": other, "socket": World.ledger.part(other)["swapped"]}
		World.ledger.move(id, "bag:" + person)
		if not mine.is_empty():
			World.ledger.move(mine["id"], "bag:" + with)
			World.body(person).attach(id, StringName(mine["socket"]), "born")
		World.touch(id)
		if asked:
			World.touch(World.ledger.create("gold_teeth", with, "bag:" + person))
			story.tell(person, "You swap back. It's warm. They've left you some teeth, for the trouble.")
		else:
			story.tell(person, "Your own part is back on the doorstep this morning, a little hung over.")


func _process(delta: float) -> void:
	if World.flag("sneeze") != 1:
		return
	_sneeze -= delta
	if _sneeze < 0.0:
		_sneeze = randf_range(35.0, 60.0)
		for p in story.players():
			if Ways.room(story.where(p)) == "" and not story._open.has(p):
				Link.to_person(p, "event", {"type": "subtitle", "text": ["Across the street, somebody sneezes. There's applause. It was an ear.", "Ah. Ah. AH...", "A nose slides past, looking for its handkerchief."].pick_random()})
				story.town.sneeze(p, 0.25)
