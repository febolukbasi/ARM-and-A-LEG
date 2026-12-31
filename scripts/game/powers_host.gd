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
		if has(p, "pickpocket_hand") and World.flag("chase") == 0 and _due(p, "steal", 45, 85):
			steal(p)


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


func _shove(person: String, what: String) -> void:
	var arm := has(person, "boxer_arm")
	if not (arm or has(person, "huge_foot")) or not _ready_again(person, "shove", 0.8) or person in story._riders():
		return
	Link.to_all("event", {"type": "swing", "who": person, "foot": not arm})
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
	return has(person, "understudy_face") and World.flag("face_" + person) > 0 and since < 12.0
