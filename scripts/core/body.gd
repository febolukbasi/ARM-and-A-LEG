class_name Body
extends RefCounted
## What one person is made of. Any part fits in any socket: the wrong one works, badly.
## The rest of the game asks can("two_hands"), never "is there a left hand".

signal changed(socket: StringName)

const SOCKETS: Dictionary = {
	&"head": "head", &"arm_l": "arm", &"arm_r": "arm", &"hand_l": "hand", &"hand_r": "hand",
	&"leg_l": "leg", &"leg_r": "leg", &"foot_l": "foot", &"foot_r": "foot", &"eye_l": "eye", &"eye_r": "eye",
	&"ear_l": "ear", &"ear_r": "ear", &"nose": "nose", &"tongue": "tongue", &"teeth": "teeth", &"skin": "skin",
	&"stomach": "stomach", &"kidney_l": "kidney", &"kidney_r": "kidney", &"liver": "liver", &"lungs": "lungs",
	&"heart": "heart", &"spine": "spine", &"kneecaps": "kneecaps", &"brain": "brain", &"buttocks": "buttocks",
}
const CARRIED_BY: Dictionary = {&"hand_l": &"arm_l", &"hand_r": &"arm_r", &"foot_l": &"leg_l", &"foot_r": &"leg_r"}
const STATS: Array[String] = ["luck", "steady", "nerve", "charm", "focus", "grip", "stitch"]
## How well a part does another part's job. Everything else does it at 0.15.
const STAND_INS: Dictionary = {
	"foot>hand": 0.4, "hand>foot": 0.45, "arm>leg": 0.55, "leg>arm": 0.5, "teeth>hand": 0.3, "tongue>hand": 0.25,
	"ear>nose": 0.3, "nose>ear": 0.3, "eye>ear": 0.2, "hand>ear": 0.25, "buttocks>head": 0.5, "stomach>brain": 0.4,
}
const FIXES: Dictionary = {"born": 1.0, "sewn": 0.9, "staples": 0.7, "tape": 0.55, "gum": 0.35, "fork": 0.3}
const REPAIRED := 0.45
## What a quick repair costs you, per part: people stare, things catch, magnets happen.
const TROUBLE: Dictionary = {"staples": "nerve", "tape": "charm", "gum": "focus", "fork": "grip"}

var person: String
var ledger: PartLedger
var boost: Dictionary = {}                                           # stat -> what today's small comforts add


func _init(who: String, in_ledger: PartLedger) -> void:
	person = who
	ledger = in_ledger


## Fills every socket with ordinary parts, except where special names another kind.
func grow(special: Dictionary = {}) -> void:
	for socket: StringName in SOCKETS:
		var kind: String = special.get(String(socket), "plain_" + (SOCKETS[socket] as String))
		if kind != "":
			ledger.create(kind, person, place(socket))


func place(socket: StringName) -> String:
	return "body:%s/%s" % [person, socket]


func part_in(socket: StringName) -> int:
	return ledger.in_socket(place(socket))


func kind_in(socket: StringName) -> String:
	return ledger.kind_of(part_in(socket))


## 0 is missing, 1 is perfect. A stand-in or a bad repair lands in between.
func quality(socket: StringName) -> float:
	var id := part_in(socket)
	if id == 0:
		return 0.0
	if CARRIED_BY.has(socket) and part_in(CARRIED_BY[socket]) == 0:
		return 0.0
	var wants: String = SOCKETS[socket]
	var is_a: String = PartCatalog.get_kind(ledger.kind_of(id))["slot"]
	var fit: float = 1.0 if is_a == wants else STAND_INS.get("%s>%s" % [is_a, wants], 0.15)
	return fit * float(ledger.part(id)["hold"])


func hands() -> float:
	return quality(&"hand_l") + quality(&"hand_r")


func can(what: String) -> bool:
	match what:
		"hold_cards": return hands() > 0.2 or quality(&"teeth") > 0.4 or quality(&"foot_l") + quality(&"foot_r") > 0.5
		"two_hands": return quality(&"hand_l") > 0.25 and quality(&"hand_r") > 0.25
		"speak": return quality(&"tongue") > 0.1 and quality(&"head") > 0.1 and quality(&"lungs") > 0.05
		"see": return (quality(&"eye_l") if sees(&"eye_l") else 0.0) + (quality(&"eye_r") if sees(&"eye_r") else 0.0) > 0.1
		"judge_depth": return quality(&"eye_l") > 0.5 and quality(&"eye_r") > 0.5
		"hear": return quality(&"ear_l") + quality(&"ear_r") > 0.1
		"hear_direction": return quality(&"ear_l") > 0.5 and quality(&"ear_r") > 0.5
		"walk": return quality(&"leg_l") > 0.3 and quality(&"leg_r") > 0.3
		"hop": return maxf(quality(&"leg_l"), quality(&"leg_r")) > 0.3
		"crawl": return quality(&"arm_l") + quality(&"arm_r") > 0.3
		"think": return quality(&"brain") > 0.0 or quality(&"head") > 0.0
	return true


## How someone gets about. There is always an answer, so nobody can be stuck.
func movement() -> String:
	for way: String in ["walk", "hop", "crawl"]:
		if can(way):
			return way
	return "roll"


## 1 is normal walking speed.
func pace() -> float:
	var knees := lerpf(0.75, 1.0, minf(quality(&"kneecaps"), 1.0))
	if has_kind("dancer_leg"):
		knees *= 1.35
	match movement():
		"walk": return lerpf(0.45, 1.0, (quality(&"leg_l") + quality(&"leg_r") + quality(&"foot_l") + quality(&"foot_r")) * 0.25) * knees
		"hop": return 0.6 * knees
		"crawl": return 0.35
	return 0.3


func stat(what: String) -> float:
	var sum := float(boost.get(what, 0.0))
	for socket: StringName in SOCKETS:
		var id := part_in(socket)
		if id != 0:
			var stats: Dictionary = PartCatalog.get_kind(ledger.kind_of(id)).get("stats", {})
			sum += float(stats.get(what, 0.0)) * quality(socket)
			if TROUBLE.get(ledger.part(id).get("fix", ""), "") == what:
				sum -= 0.3
			if what == "charm" and ledger.part(id).get("clean", false):     # freshly laundered
				sum += 1.0
	return sum


## A glass eye is very good company, but it does not see.
func sees(socket: StringName) -> bool:
	return part_in(socket) != 0 and kind_in(socket) != "glass_eye"


func has_kind(kind: String) -> bool:
	for socket: StringName in SOCKETS:
		if kind_in(socket) == kind and quality(socket) > 0.2:
			return true
	return false


func missing() -> Array[StringName]:
	var out: Array[StringName] = []
	for socket: StringName in SOCKETS:
		if part_in(socket) == 0:
			out.append(socket)
	return out


## Under Marrow's law you stop being you below one half.
func original_share() -> float:
	var own := 0
	for socket: StringName in SOCKETS:
		var id := part_in(socket)
		if id != 0 and ledger.part(id)["owner"] == person:
			own += 1
	return float(own) / SOCKETS.size()


func original_count(people: Array) -> int:
	var n := 0
	for socket: StringName in SOCKETS:
		var id := part_in(socket)
		if id != 0 and people.has(ledger.part(id)["owner"]):
			n += 1
	return n


## Takes a part off. It ends up in the given place, along with anything attached to the end of it.
func lose(socket: StringName, to: String) -> Array[int]:
	var out: Array[int] = []
	var id := part_in(socket)
	if id == 0:
		return out
	if ledger.move(id, to):
		out.append(id)
		ledger.remember(id, "left %s" % person)
		changed.emit(socket)
	return out


## Puts a part in a socket. neatness is 0 to 1 and comes from the sewing game.
func attach(id: int, socket: StringName, fix := "sewn", neatness := 1.0) -> bool:
	if not SOCKETS.has(socket) or ledger.part(id).has("cooked") or not ledger.move(id, place(socket)):
		return false
	var data := ledger.part(id)
	data["fix"] = fix
	data["hold"] = clampf(float(FIXES.get(fix, 0.5)) * lerpf(REPAIRED, 1.0, neatness), 0.1, 1.0)
	ledger.remember(id, "joined %s as a %s" % [person, socket])
	changed.emit(socket)
	return true


## What a sneeze of the given force shakes loose. chance_roll returns 0 to 1.
func sneeze(force: float, chance_roll: Callable, to: String) -> Array[StringName]:
	var gone: Array[StringName] = []
	if has_kind("crooked_spine"):                                          # it holds everything up, whatever the weather
		return gone
	for socket: StringName in SOCKETS:
		var id := part_in(socket)
		if id == 0 or socket == &"head" or socket == &"heart":
			continue
		var hold := float(ledger.part(id)["hold"])
		if hold < 0.95 and float(chance_roll.call()) < (1.0 - hold) * force:
			lose(socket, to)
			gone.append(socket)
	return gone
