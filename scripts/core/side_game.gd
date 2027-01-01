class_name SideGame
extends RefCounted
## What the smaller gambling games share: one stake, one opponent, a list of moves with their true chances, an ending.
## Only the host holds one of these; players see view().

var stake := 0
var value := 0
var bonus := 1.0
var stats: Dictionary = {}                                           # steady, charm, focus, nerve of the player
var spare_eyes := 0
var over := ""                                                       # "", "won", "lost" or "tie"
var said := ""                                                       # what just happened, in words


func begin(part: int, worth: int, times: float, body: Dictionary, eyes := 0) -> void:
	stake = part
	value = worth
	bonus = times
	stats = body
	spare_eyes = eyes
	_deal()


func _deal() -> void:
	pass


## [[text, {"do": ...}], ...] for the buttons. Numbers in the text are the real chances.
func moves() -> Array:
	return []


func act(_d: Dictionary) -> void:
	pass


## Worth of the parts you win on top of your own.
func prize() -> int:
	return floori(value * 0.95 * bonus)


func picture() -> Dictionary:
	return {}


func view() -> Dictionary:
	return {"value": value, "prize": prize(), "over": over, "said": said, "moves": moves() if over == "" else [], "pic": picture()}


func _s(what: String) -> float:
	return float(stats.get(what, 0.0))


static func pct(p: float) -> String:
	return "%d%%" % roundi(p * 100.0)
