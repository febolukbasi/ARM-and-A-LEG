class_name Kitchen
extends RefCounted
## One shift at the diner. Five orders. Each ingredient is cooked, or it goes up your sleeve.
## Cooking: heat climbs in its own rhythm; take it off inside the band the customer asked for.
## Smuggling: everything you take raises suspicion by its value, and suspicion is always shown.

const ORDERS := 5
const WAYS: Dictionary = {"fry": 0.34, "boil": 0.16, "reheat": 0.24}
const WISHES: Dictionary = {"still moving": [0.25, 0.45], "pink in the middle": [0.45, 0.66], "properly done": [0.64, 0.85]}

var order := 0
var kinds: Array[String] = []
var guests: Array[String] = []
var wishes: Array[String] = []
var pocket: Array[String] = []
var way := ""
var heat := 0.0
var suspicion := 0.0
var tips := 0
var last := ""
var done := false
var sly := 0.0


## sly: steady hands make smuggling less obvious.
func _init(stock: Array[String], people: Array, steady: float) -> void:
	kinds = stock.slice(0, ORDERS)
	sly = steady
	for i in ORDERS:
		guests.append(people[i % people.size()])
		wishes.append(WISHES.keys().pick_random())


func start(how: String) -> bool:
	if done or way != "" or not WAYS.has(how):
		return false
	way = how
	heat = 0.0
	return true


func step(delta: float) -> void:
	if way != "":
		heat += float(WAYS[way]) * delta
		if heat >= 1.15:
			_serve()


func serve() -> bool:
	if done or way == "":
		return false
	_serve()
	return true


func _serve() -> void:
	var q := quality(heat, wishes[order])
	tips += roundi(q * 10.0 * (1.2 if way == "fry" else 1.0))
	last = "%s: \"%s\"" % [guests[order], "Compliments to whoever this was." if q > 0.85 else ("It waved at me. I'll allow it." if heat < 0.3 else ("Edible. Which is what I was told about Uncle Ted." if q > 0.35 else ("It's burnt. It's burnt and it's crying." if heat > 0.8 else "It's cold. It asked for a blanket.")))]
	_next()


static func quality(at: float, wish: String) -> float:
	var band: Array = WISHES[wish]
	if at >= float(band[0]) and at <= float(band[1]):
		return 1.0
	return clampf(1.0 - (maxf(float(band[0]) - at, at - float(band[1]))) * 4.0, 0.0, 1.0)


func risk() -> float:
	return clampf(suspicion / 100.0, 0.0, 0.95)


func take() -> bool:
	if done or way != "":
		return false
	pocket.append(kinds[order])
	suspicion += maxf(6.0, (PartCatalog.value(kinds[order]) * 0.9 + pocket.size() * 5.0) * clampf(1.0 - sly * 0.08, 0.5, 1.2))
	last = "%s waits. You say the kitchen is \"out of that today\", and your coat says \"mmf\"." % guests[order]
	_next()
	return true


func _next() -> void:
	way = ""
	heat = 0.0
	order += 1
	done = order >= ORDERS


func view() -> Dictionary:
	var out := {"order": order, "of": ORDERS, "suspicion": roundi(suspicion), "risk": roundi(risk() * 100), "tips": tips, "last": last, "done": done, "way": way, "heat": heat, "pocket": pocket.map(func(k: String) -> String: return PartCatalog.part_name(k))}
	if not done:
		out.merge({"kind": kinds[order], "guest": guests[order], "wish": wishes[order], "band": WISHES[wishes[order]]})
	return out
