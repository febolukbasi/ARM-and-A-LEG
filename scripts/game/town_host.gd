class_name TownHost
extends Node
## The host's half of the town: tea, sleep, sneezes and things lying on the ground.

const LAST_DAY := 30
const EXTENSION := 10

## Person -> where they are, filled in by the town scene.
var where: Dictionary = {}
var story: Node
var _asleep: Dictionary = {}
var _sneeze_in: Dictionary = {}


func _ready() -> void:
	Link.from_person.connect(_on_person)
	Link.person_joined.connect(func(person: String, _back: bool) -> void: _tell_time(person))


func _on_person(person: String, kind: String, data: Dictionary) -> void:
	match kind:
		"look":
			_tell_time(person)
		"tea":
			if World.flag("notea") == 1:
				Link.to_person(person, "event", {"type": "note", "text": "The tin is empty. There's a note in it: WE'RE ALL GOING TO DIE. It's from you."})
				return
			World.cups[person] = float(World.cups.get(person, 0)) + 1.0
			if not World.body(person).has_kind("liver_hero"):
				World.bladder[person] = float(World.bladder.get(person, 0)) + 1.0
			Link.to_person(person, "event", {"type": "tea", "who": person, "cups": World.cups[person], "luck": World.luck_from_tea(person), "bursting": World.bursting(person), "tongue": World.body(person).part_in(&"tongue") != 0})
		"toilet":
			World.bladder[person] = 0.0
			Link.to_person(person, "event", {"type": "toilet", "who": person})
		"sleep":
			_asleep[person] = true
			for other: String in Link.roster:
				if Link.here(other) and not _asleep.has(other):
					Link.to_person(person, "event", {"type": "note", "text": "You lie down. The others are still up."})
					return
			_new_day()
		"pickup":
			var id := int(data.get("part", 0))
			var place: String = World.ledger.place_of(id)
			if place.begins_with("ground:") and where.has(person) and (where[person] as Vector3).distance_to(spot(place)) < (40.0 if data.get("hand", false) and World.body(person).hands() > 0.0 else 4.0):
				World.ledger.move(id, "bag:" + person, place)
				Link.to_person(person, "event", {"type": "note", "text": "%s's %s goes in your bag." % [World.person_name(World.ledger.part(id)["owner"]), PartCatalog.part_name(World.ledger.kind_of(id)).to_lower()]})


static func spot(place: String) -> Vector3:
	var n := place.trim_prefix("ground:").split(",")
	return Vector3(n[0].to_float(), n[1].to_float(), n[2].to_float()) if n.size() == 3 else Vector3.ZERO


static func ground(at: Vector3) -> String:
	return "ground:%.2f,%.2f,%.2f" % [at.x, at.y, at.z]


func _tell_time(person: String) -> void:
	Link.to_person(person, "town", {"clock": World.clock, "day": World.day})


func _new_day() -> void:
	_asleep.clear()
	World.day += 1
	for person: String in World.cups.keys():                                 # a critic's stomach makes a meal last
		World.cups[person] = floorf(float(World.cups[person]) * 0.5) if World.body(person).has_kind("critic_stomach") else 0.0
	World.bladder.clear()
	for person: String in Link.roster:
		_tell_time(person)
		if World.flag("end_house") == 1:                                         # a tenth of everyone
			var ids := World.ledger.parts_at("city")
			if not ids.is_empty():
				World.ledger.move(ids.pick_random(), "bag:" + person)
		if World.flag("rent_over") == 0 and World.day > LAST_DAY and (World.day - LAST_DAY - 1) % EXTENSION == 0:
			_collect_rent(person)
		else:
			Link.to_person(person, "event", {"type": "day", "day": World.day})
	if story != null:
		story.call("new_day")
	World.save_game()


## Out of time is not the end: the House takes a part and lets the heart tick for ten more days.
func _collect_rent(person: String) -> void:
	var body := World.body(person)
	for socket: StringName in [&"kidney_l", &"ear_l", &"foot_l", &"kidney_r", &"ear_r", &"nose", &"liver", &"kneecaps"]:
		if body.part_in(socket) != 0:
			var taken := PartCatalog.part_name(body.kind_in(socket)).to_lower()
			body.lose(socket, "city")
			Link.to_person(person, "event", {"type": "note", "text": "The loaner heart is overdue. The House has taken your %s and given you ten more days. There is a receipt." % taken})
			return
	Link.to_person(person, "event", {"type": "note", "text": "The House came to collect, looked at you, and left a sandwich."})


func _process(delta: float) -> void:
	for person: String in Link.roster:
		if not Link.here(person) or not where.has(person):
			continue
		_sneeze_in[person] = float(_sneeze_in.get(person, randf_range(45, 90))) - delta
		if _sneeze_in[person] <= 0.0:
			_sneeze_in[person] = randf_range(70, 150)
			sneeze(person, 0.45)


func sneeze(person: String, force: float) -> void:
	var body := World.body(person)
	var loose := false
	for socket: StringName in Body.SOCKETS:
		loose = loose or (body.part_in(socket) != 0 and float(World.ledger.part(body.part_in(socket))["hold"]) < 0.95)
	if not loose:                                                            # only the badly sewn need to worry
		return
	var at: Vector3 = where[person]
	var gone := body.sneeze(force, randf, ground(at + Vector3(randf_range(-0.8, 0.8), 0.0, randf_range(-0.8, 0.8))))
	Link.to_all("event", {"type": "sneeze", "who": person, "gone": gone})
