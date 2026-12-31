class_name NightHost
extends Node
## The host's half of everything feverish: each person's Fever, Fever Nights, the teeth shotgun, the Skin Laundry's
## tickets, and the Russian Dentist.

const NIGHT := 150.0
const MOUTHFUL := 4                                                  # shots in one set of teeth
const STAKES: Array[StringName] = [&"hand_l", &"hand_r", &"foot_l", &"foot_r", &"nose", &"tongue", &"ear_l", &"ear_r"]
const MOUTH := Vector3(-4.7, 0.15, 14.5)
const GUN := Vector3(19.70, 2.42, 9.3)
const RARE := 28

var town: TownHost
var story: StoryHost
var fever: Dictionary = {}
var night := 0.0
var games: Dictionary = {}
var _send := 0.0
var _quiet: Dictionary = {}                                          # person -> no fever for parts they hand over themselves
var _shot: Dictionary = {}


func _ready() -> void:
	Link.from_person.connect(_on_person)
	Link.person_left.connect(func(p: String) -> void: games.erase(p))
	World.ledger.moved.connect(_on_moved)
	Link.from_host.connect(_on_news)


static func hot() -> bool:
	return World.flag("fever_night") == 1


func add(person: String, by: float) -> void:
	if not Link.roster.has(person) or night > 0.0:
		return
	if by > 0.0 and World.body(person).has_kind("boxer_ear"):                # it has had worse
		by *= 0.5
	fever[person] = clampf(float(fever.get(person, 0.0)) + by, 0.0, 100.0)
	if fever[person] >= 100.0:
		_begin(person)
	share()


func share() -> void:
	Link.to_all("fever", {"all": fever, "night": night})


## Losing a part of yourself is exciting. Taking it off neatly at home is not.
func _on_moved(id: int, from: String, to: String) -> void:
	if not from.begins_with("body:"):
		return
	var person := from.trim_prefix("body:").get_slice("/", 0)
	if to == "bag:" + person or _quiet.has(person) or to.begins_with("body:"):
		return
	add(person, clampf(4.0 + PartCatalog.value(World.ledger.kind_of(id)) * 0.35, 4.0, 18.0))


func _on_news(kind: String, e: Dictionary) -> void:
	if kind != "event":
		return
	match e["type"]:
		"raid":
			for p in story.players():
				add(p, 15.0)
		"bump": add(story.car["driver"], 5.0)
		"caught": add(e["who"], 10.0)
		"day":
			for p: String in fever:
				fever[p] = maxf(0.0, float(fever[p]) - 40.0)
			share()
		"won":
			for w: Variant in (e["who"] if e["who"] is Array else [e["who"]]):
				if hot() and w is String and Link.roster.has(w):
					_rare(w)


func _begin(person: String) -> void:
	night = NIGHT
	World.flags["fever_night"] = 1
	for p in story.players():
		fever[p] = 100.0
	story.share()
	Link.to_all("event", {"type": "fever_on", "who": person})


func _end() -> void:
	night = 0.0
	World.flags["fever_night"] = 0
	for p: String in fever:
		fever[p] = 35.0
	story.share()
	share()
	Link.to_all("event", {"type": "fever_off"})


func _rare(person: String) -> void:
	var kinds := PartCatalog.kinds().keys().filter(func(k: String) -> bool: return PartCatalog.value(k) >= RARE and PartCatalog.get_kind(k)["slot"] != "head" and not k.begins_with("plain_") and k != "famous_leg")
	var k: String = kinds.pick_random()
	World.touch(World.ledger.create(k, ["roland", "judge", "critic", "whole"].pick_random(), "bag:" + person))
	story.tell(person, "Fever Night bonus: %s. It was under your chair. It says it was always under your chair." % PartCatalog.part_name(k).to_lower())


func _process(delta: float) -> void:
	if night > 0.0:
		night -= delta
		if night <= 0.0:
			_end()
	else:
		for p: String in fever:
			fever[p] = maxf(0.0, float(fever[p]) - delta * (0.09 if World.flag("hat_" + p) == 3 else 0.03))
	_send += delta
	if _send > 2.0:
		_send = 0.0
		if not fever.is_empty():
			share()


func _on_person(person: String, kind: String, data: Dictionary) -> void:
	match kind:
		"look": share()
		"tea": add(person, -12.0)
		"gun": _take_gun(person)
		"load": _load(person)
		"shoot": _shoot(person, str(data.get("what", "")))
		"dentist": _dentist(person, data)


# ---------------------------------------------------------------- the teeth shotgun

func _take_gun(person: String) -> void:
	if story.where(person).distance_to(GUN) > 4.5 or World.flag("gun_" + person) == 1:
		return
	World.flags["gun_" + person] = 1
	World.flags["shells_" + person] = 0
	story.share()
	story.tell(person, "GRANDFATHER'S SHOTGUN\nIt fires teeth. R: load it, from your bag or your face.  Left mouse: shoot.\nNobody dies. Everybody is furious.")


func _load(person: String) -> void:
	if World.flag("gun_" + person) == 0 or World.flag("shells_" + person) > 0:
		return
	var id := story._in_bag(person, "teeth")
	var own := id == 0
	if own:
		id = World.body(person).part_in(&"teeth")
		if id == 0:
			story.tell(person, "No teeth in your bag. No teeth in your face. You say \"bang\". It doesn't come out right.")
			return
		World.body(person).lose(&"teeth", "city")
	else:
		World.ledger.move(id, "city")
	World.flags["shells_" + person] = MOUTHFUL
	story.share()
	Link.to_all("event", {"type": "loaded", "who": person, "own": own})


func _shoot(person: String, what: String) -> void:
	var now := Time.get_ticks_msec()
	if World.flag("gun_" + person) == 0 or now - int(_shot.get(person, -1000)) < 450 or story.hidden.has(person) or person in story._riders():
		return
	_shot[person] = now
	if World.flag("shells_" + person) <= 0:
		Link.to_person(person, "event", {"type": "click"})
		return
	World.flags["shells_" + person] = World.flag("shells_" + person) - 1
	Link.to_all("event", {"type": "shot", "who": person, "at": story.where(person), "what": what})
	story.heat(10.0 if what != "" else 3.0)
	add(person, 4.0)
	if what.begins_with("ped"):
		Link.to_all("event", {"type": "bump", "number": what.trim_prefix("ped").to_int(), "shot": true})
	elif story.actors.has(what) and (story.actors[what]["at"] as Vector3).distance_to(story.where(person)) < 30.0:
		if what == "@tomas":
			story._tomas_caught(person)
		elif story.actors[what]["mode"] == "chase":
			story.actors[what]["out"] = 9.0
			Link.to_all("event", {"type": "knocked", "who": what})
	elif Link.here(what) and what != person:                           # friends lose only what was badly sewn on
		town.sneeze(what, 0.5)
		story.tell(what, "%s has shot you with teeth. One of them is smiling." % World.person_name(person))


# ---------------------------------------------------------------- Skin Laundry

func laundry(person: String, what: String) -> void:
	var body := World.body(person)
	if what == "in":
		var id := body.part_in(&"skin")
		if id != 0:
			_quiet[person] = true
			body.lose(&"skin", "laundry:" + person)
			_quiet.erase(person)
			World.flags["wash_" + person] = World.day
			story.tell(person, "Your skin goes in with the whites. There's a breeze. There's a great deal of breeze.")
		return
	for id in World.ledger.parts_at("laundry:" + person):
		var mixed := randf() < 0.25
		var give := id
		if mixed:                                                       # yours is in Captain Pawl's window by now
			var whose: String = ["roland", "nigel", "rosa", "desmond"].pick_random()
			give = World.ledger.create("tattoo_skin" if not PartCatalog.get_kind("tattoo_skin").is_empty() else "plain_skin", whose, "bag:" + person)
			World.ledger.move(id, StoryHost.SHOP)
			story.tell(person, "It's a lovely wash. It also says %s inside the collar, and it's a size up.\nYours has turned up in Captain Pawl's window." % World.person_name(whose).to_upper())
		else:
			World.ledger.move(id, "bag:" + person)
			story.tell(person, "Pressed, folded and faintly lavender. You've never looked so good on a hanger.")
		World.ledger.part(give)["clean"] = true
		World.touch(give)
		if body.part_in(&"skin") == 0:
			body.attach(give, &"skin", "sewn", 1.0)


# ---------------------------------------------------------------- the Russian Dentist

func _dentist(person: String, data: Dictionary) -> void:
	if story.where(person).distance_to(MOUTH) > 4.0:
		return
	var body := World.body(person)
	var g: RussianDentist = games.get(person)
	match str(data.get("do", "")):
		"stake":
			var socket := StringName(str(data.get("socket", "")))
			if (g == null or g.over != "") and STAKES.has(socket) and body.part_in(socket) != 0 and not (World.ledger.parts_at("table:").size() > 0 and story.poker != null and (story.poker.get("seated") as Dictionary).has(person)):
				g = RussianDentist.new(body.part_in(socket), PartCatalog.value(body.kind_in(socket)), 1.5 if hot() else 1.0)
				games[person] = g
				World.flags["mouth_" + person] = STAKES.find(socket)
		"tap":
			if g != null:
				g.tap(int(data.get("i", -1)))
		"pull":
			if g != null and _still_in(person, g) and g.pull(int(data.get("i", -1))):
				if g.over == "bitten":
					var socket: StringName = STAKES[World.flag("mouth_" + person)]
					body.lose(socket, "city")
					Link.to_all("event", {"type": "bitten", "who": person, "socket": socket})
				else:
					add(person, 2.0 + 14.0 * maxf(0.0, g.risk(0)) )
		"stop":
			if g != null and _still_in(person, g):
				g.stop()
		"leave":
			games.erase(person)
			return
	if g != null and g.over == "won" and not g.has_meta("paid"):
		g.set_meta("paid", true)
		var got := story.pay_out(person, g.prize(), ["roland", "judge", "crumb"])
		story.tell(person, "The mouth lets go, and coughs up: %s." % (", ".join(got) if not got.is_empty() else "a mint"))
	if g != null and g.over != "":
		World.save_game()
	var stakes: Array = []
	for s in STAKES:
		if body.part_in(s) != 0:
			stakes.append(s)
	Link.to_person(person, "dentist", {"game": g.view() if g != null else {}, "stakes": stakes, "hot": hot()})


## Somebody may have stolen the hand while it was in the machine.
func _still_in(person: String, g: RussianDentist) -> bool:
	if World.ledger.place_of(g.stake).begins_with("body:" + person):
		return true
	games.erase(person)
	return false
