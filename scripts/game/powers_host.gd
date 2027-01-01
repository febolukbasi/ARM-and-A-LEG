class_name PowersHost
extends Node
## The host's half of what special parts do by themselves. What you see and feel is in powers.gd; what happens at the
## card table is in flesh_poker.gd and poker_mind.gd. The words are in data/parts.json.

const SAILORS: Array[String] = ["docker", "shanks", "pawl", "moira"]
const FEARED := 15.0                                                 # a wanted hand is always a little interesting
const SMALL: Array[String] = ["plain_ear", "plain_nose", "plain_eye", "plain_teeth", "plain_kneecaps", "plain_kidney"]
const SHOVE_REACH := 2.8

var town: TownHost
var story: StoryHost
var streets: Node3D                                                  # the Town scene, for where the passers-by are
var _next: Dictionary = {}
var _tick := 0.0


func _ready() -> void:
	Link.from_person.connect(_on_person)


static func has(person: String, kind: String) -> bool:
	return World.body(person).has_kind(kind)


## True once every so many seconds for this person and this thing.
func _due(person: String, what: String, least: float, most: float) -> bool:
	var key := person + "/" + what
	if not _next.has(key):
		_next[key] = World.clock + randf_range(least, most)
	if World.clock < float(_next[key]):
		return false
	_next[key] = World.clock + randf_range(least, most)
	return true


func _ready_again(person: String, what: String, seconds: float) -> bool:
	var key := person + "/" + what
	if World.clock < float(_next.get(key, -1.0)):
		return false
	_next[key] = World.clock + seconds
	return true


func _process(delta: float) -> void:
	_tick += delta
	if _tick < 0.5:
		return
	_tick = 0.0
	for p in story.players():
		if has(p, "wanted_hand") and World.heat < FEARED:
			World.heat = FEARED
		if World.flag("dog_" + p) == World.day and _due(p, "dog", 12, 22):
			_fetch(p)
		if has(p, "pickpocket_hand") and World.flag("chase") == 0 and _due(p, "steal", 45, 85):
			steal(p)


## One hat at a time. Taking the same one again puts it back.
func _hat(person: String, n: int) -> void:
	if n < 1 or n >= Shops.HATS.size() or story.where(person).distance_to(Shops.HAT_ROOM) > 8.0:
		return
	if World.flag("hat_" + person) == n:
		World.flags["hat_" + person] = 0
		story.tell(person, "You put it back. The skull looks relieved, then cold.")
	elif World.body(person).part_in(&"head") == 0:
		story.tell(person, "You have nowhere to put a hat.")
	else:
		World.flags["hat_" + person] = n
		story.tell(person, ["", "A bowler. You look like you own a small bank. (+5% to charm)", "A traffic cone. The police will be looking for a person. (They lose you for a few seconds.)", "A lampshade. Very calming, once your eyes adjust. (Fever fades three times as fast.)", "A sailor's cap. Several boats lean towards you. (+10% with harbour people)"][n])
	story.share()


## Hot, green, and good for the seams.
func _soak(person: String) -> void:
	if story.where(person).distance_to(Shops.SPA) > 7.0:
		return
	if World.flag("soak_" + person) == World.day:
		story.tell(person, "You've had your bath today. The bath needs time to itself.")
		return
	World.flags["soak_" + person] = World.day
	story.night.fever[person] = 0.0
	story.night.share()
	var better := 0
	var b := World.body(person)
	for socket: StringName in Body.SOCKETS:
		var id := b.part_in(socket)
		if id != 0 and float(World.ledger.part(id)["hold"]) < 0.95:
			World.ledger.part(id)["hold"] = minf(float(World.ledger.part(id)["hold"]) + 0.15, 0.95)
			World.touch(id)
			better += 1
	Link.to_person(person, "event", {"type": "bath"})
	story.tell(person, "You get in. It gets in too. Something brushes past and says \"pardon me\".\nYour fever is gone%s." % (", and %d loose part%s sewn tighter by whatever that was" % [better, " was" if better == 1 else "s were"] if better > 0 else ""))
	World.save_game()


## Three small ones for one large one. The butcher rounds up, because it makes people nervous.
func _weigh(person: String) -> void:
	if story.where(person).distance_to(Shops.BUTCHER) > 7.0:
		return
	var small: Array = World.bag(person).filter(func(id: int) -> bool: return PartCatalog.value(World.ledger.kind_of(id)) <= 16 and World.ledger.kind_of(id) != "famous_leg")
	small.sort_custom(func(a: int, b: int) -> bool: return PartCatalog.value(World.ledger.kind_of(a)) < PartCatalog.value(World.ledger.kind_of(b)))
	if small.size() < 3:
		story.tell(person, "The needle doesn't move. Hogg wants three small parts from your bag. You have %d." % small.size())
		return
	var sum := 0.0
	var names: Array[String] = []
	for id: int in small.slice(0, 3):
		sum += PartCatalog.value(World.ledger.kind_of(id))
		names.append(PartCatalog.part_name(World.ledger.kind_of(id)).to_lower())
		World.ledger.move(id, "city")
	var best := ""
	for k: String in PartCatalog.kinds():
		var v := PartCatalog.value(k)
		if v <= sum * 1.15 and not PartCatalog.get_kind(k)["slot"] in ["heart", "head", "brain"] and k != "famous_leg" and (best == "" or v > PartCatalog.value(best) or (v == PartCatalog.value(best) and randf() < 0.5)):
			best = k
	World.touch(World.ledger.create(best, ["critic", "roland", "crumb"].pick_random(), "bag:" + person))
	Link.to_person(person, "event", {"type": "weighed"})
	story.tell(person, "%s on the scales. The needle thinks about it.\n\"Call it a %s,\" says Hogg, wrapping. \"Bit over. Is that all right?\"" % [", ".join(names).capitalize(), PartCatalog.part_name(best).to_lower()])
	World.save_game()


## Teeth from the sky: one good handful per heap, per storm, per person.
func _scoop(person: String, i: int) -> void:
	if World.flag("weather") != Weather.TEETH or i < 0 or i >= Weather.HAIL_SPOTS.size() or story.where(person).distance_to(Weather.HAIL_SPOTS[i]) > 3.5:
		return
	var key := "scoop_%s_%d" % [person, i]
	if World.flag(key) == World.flag("hail_n"):
		story.tell(person, "You've had the good ones.")
		return
	World.flags[key] = World.flag("hail_n")
	World.touch(World.ledger.create("plain_teeth", "city", "bag:" + person))
	Link.to_person(person, "event", {"type": "note", "text": "A handful of teeth, still warm. They don't match. Neither did yours."})


## The dog remembers who was kind to it today.
func _fetch(person: String) -> void:
	for id in World.ledger.parts_at("ground:"):
		if World.ledger.part(id)["owner"] == person or TownHost.spot(World.ledger.place_of(id)).distance_to(story.where(person)) < 25.0:
			World.ledger.move(id, "bag:" + person)
			story.tell(person, "The dog brings you a %s. It's wet. It's wagging." % PartCatalog.part_name(World.ledger.kind_of(id)).to_lower())
			return


## The hand has its own career.
func steal(person: String) -> void:
	if randf() < 0.25 and story._cheapest(person) != 0:
		var id := story._cheapest(person)
		World.ledger.move(id, TownHost.ground(story.where(person) + Vector3(0.7, 0, 0.3)))
		story.tell(person, "Your hand has robbed you. The %s is on the floor. It's sorry. It isn't." % PartCatalog.part_name(World.ledger.kind_of(id)).to_lower())
		return
	for i in int(streets.people.count()):
		if (streets.people.place(i) as Vector3).distance_to(story.where(person)) < 4.5:
			var k: String = SMALL.pick_random()
			World.touch(World.ledger.create(k, "house", "bag:" + person))
			story.heat(2)
			story.tell(person, "Your hand comes back with a %s. You didn't ask. It winks, somehow." % PartCatalog.part_name(k).to_lower())
			return


## Added to the chance of talking somebody round.
static func persuasion(person: String, stat: String, who: String) -> float:
	var extra := 0.0
	if stat == "charm" and has(person, "judge_tongue"):
		extra += 0.25
	if stat == "charm" and World.flag("hat_" + person) == 1:                 # a bowler. People listen to a bowler.
		extra += 0.05
	if World.flag("hat_" + person) == 4 and SAILORS.has(who):
		extra += 0.10
	if has(person, "tattoo_arm") and SAILORS.has(who):
		extra += 0.15
	return extra


func _on_person(person: String, kind: String, data: Dictionary) -> void:
	if kind != "power" or not town.where.has(person):
		return
	match str(data.get("do", "")):
		"shove": _shove(person, str(data.get("what", "")))
		"sing": _sing(person)
		"autograph": _autograph(person)
		"hat": _hat(person, int(data.get("n", 0)))
		"soak": _soak(person)
		"hand_club": _hand_club(person)
		"weigh": _weigh(person)
		"scoop": _scoop(person, int(data.get("i", -1)))
		"pet":
			World.flags["dog_" + person] = World.day
		"stroke":
			if World.flag("cat_" + person) != World.day:
				World.flags["cat_" + person] = World.day
				story.night.add(person, -6.0)


## Hands playing cards behind a wall, where nobody can see who's holding them. One game a day.
func _hand_club(person: String) -> void:
	if World.body(person).hands() <= 0.0 or story.where(person).distance_to(Shops.VENT) > 40.0:
		return
	if World.flag("club_" + person) == World.day:
		story.tell(person, "The hands have seen yours today. They're very polite about it. They wave it out.")
		return
	World.flags["club_" + person] = World.day
	if randf() < 0.3:
		story.tell(person, "Your hand lost. It won't say what at. It's been made to wash up, and it comes back smelling of lemons.")
		return
	story._do(person, "stamp", "give_odd")
	story.tell(person, "Your hand comes home late, a bit warm, with its winnings. Nobody in there could bluff. They've no faces.")


## An arm in the bag is an arm in the hand.
static func spare_arm(person: String) -> int:
	if World.body(person).hands() <= 0.0:
		return 0
	for id in World.bag(person):
		if PartCatalog.get_kind(World.ledger.kind_of(id))["slot"] == "arm":
			return id
	return 0


func _shove(person: String, what: String) -> void:
	var club := spare_arm(person)
	var arm := has(person, "boxer_arm") or club != 0
	if not (arm or has(person, "huge_foot")) or not _ready_again(person, "shove", 0.8) or person in story._riders():
		return
	Link.to_all("event", {"type": "swing", "who": person, "foot": not arm, "club": World.person_name(World.ledger.part(club)["owner"]) if club != 0 and not has(person, "boxer_arm") else ""})
	if what.begins_with("ped"):
		if (streets.people.place(what.trim_prefix("ped").to_int()) as Vector3).distance_to(story.where(person)) < SHOVE_REACH:
			story.heat(4)
			Link.to_all("event", {"type": "bump", "number": what.trim_prefix("ped").to_int()})
	elif story.actors.has(what) and (story.actors[what]["at"] as Vector3).distance_to(story.where(person)) < SHOVE_REACH:
		if what == "@tomas":
			story._tomas_caught(person)
		elif story.actors[what]["mode"] == "chase":
			story.actors[what]["out"] = 6.0
			story.heat(3)
			Link.to_all("event", {"type": "knocked", "who": what})
	elif Link.here(what) and what != person and story.where(what).distance_to(story.where(person)) < SHOVE_REACH:
		town.sneeze(what, 0.35)


func _sing(person: String) -> void:
	if not has(person, "baritone_lung"):
		return
	if not _ready_again(person, "sing", 40.0):
		story.tell(person, "The lung is resting its voice. It has a scarf on.")
		return
	for a: String in story.actors:
		if story.actors[a]["mode"] == "chase" and (story.actors[a]["at"] as Vector3).distance_to(story.where(person)) < 18.0:
			story.actors[a]["out"] = maxf(float(story.actors[a].get("out", 0.0)), 6.0)
	Link.to_all("event", {"type": "song", "who": person, "at": story.where(person)})


func _autograph(person: String) -> void:
	if not has(person, "famous_leg") or World.flag("autograph_" + person) == World.day:
		return
	World.flags["autograph_" + person] = World.day
	var got := story.pay_out(person, 14.0, ["roland"])
	story.tell(person, "\"Is that THE leg?\" They ask it to sign something. It signs.\nThey give it a present: %s." % ", ".join(got))


## Called once a night.
func new_day() -> void:
	for p in story.players():
		if has(p, "baritone_lung"):
			story.heat(8)
			story.tell(p, "You sang in your sleep. All of the second act. The neighbours have written to the police, and to an agent.")
		if has(p, "burglar_foot") and randf() < 0.35:
			Link.to_person(p, "event", {"type": "wake_out"})
		if has(p, "liver_hero") and randf() < 0.30:
			var b := World.body(p)
			for socket: StringName in Body.SOCKETS:
				if b.kind_in(socket) == "liver_hero":
					b.lose(socket, TownHost.ground(Vector3(3.4, 0.15, 4.5)))
					story.tell(p, "Your liver has gone to the pub without you. Look on the pavement outside the House.")
					break
		if has(p, "understudy_face") and World.flag("face_" + p) > 0 and story._cheapest(p) != 0 and randf() < 0.30:
			var id := story._cheapest(p)
			World.ledger.move(id, "city")
			story.tell(p, "A man stopped you in the night. \"There you are,\" he said to your face, and took the %s it owed him. It wasn't your face. It was your %s." % [PartCatalog.part_name(World.ledger.kind_of(id)).to_lower(), PartCatalog.part_name(World.ledger.kind_of(id)).to_lower()])


## Called after every hand of cards.
func after_hand(person: String) -> void:
	if has(person, "pianist_hand"):
		story.heat(2)
		Link.to_all("event", {"type": "subtitle", "text": "%s bows to the table. Somebody at the back claps, and is asked for a name." % ("The pianist's hand")})
	if has(person, "auctioneer_jaw") and randf() < 0.2 and story._cheapest(person) != 0:
		var id := story._cheapest(person)
		var v := float(PartCatalog.value(World.ledger.kind_of(id)))
		var was := PartCatalog.part_name(World.ledger.kind_of(id)).to_lower()
		World.ledger.move(id, "city")
		var got := story.pay_out(person, maxf(v * randf_range(0.7, 1.4), 5.0), ["house"])
		story.tell(person, "Tony nodded. \"SOLD!\" says your jaw. That was your %s. You have bought: %s." % [was, ", ".join(got) if not got.is_empty() else "silence"])


## You wear the face of whoever you spoke to last.
func met(person: String, who: String) -> void:
	if has(person, "understudy_face"):
		var n := World.people.keys().find(who) + 1
		if n > 0 and World.people[who].has("head") and World.flag("face_" + person) != n:
			World.flags["face_" + person] = n
			story.share()


## Is this person hard to follow just now?
func slips_away(person: String, from_: Vector3, since: float) -> bool:
	if has(person, "lighthouse_eye"):
		return false
	if has(person, "burglar_foot") and from_.distance_to(story.where(person)) > 9.0:
		return true
	if World.flag("hat_" + person) == 2 and since < 8.0:                    # they were looking for a person, not roadworks
		return true
	return has(person, "understudy_face") and World.flag("face_" + person) > 0 and since < 12.0
