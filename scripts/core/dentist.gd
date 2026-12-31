class_name RussianDentist
extends RefCounted
## Ten teeth in a mechanical mouth. One is on a spring. You put a part of yourself in, pull teeth, and stop when you dare.
## Three taps tell you something: the bad tooth sounds hollow 80% of the time, a good one 30%. The odds shown are exact.

const TEETH := 10
const TAPS := 3
const HOLLOW_BAD := 0.80
const HOLLOW_GOOD := 0.30
const CUT := 0.90                                                    # what the House leaves you of a fair prize

var stake := 0
var value := 0
var bonus := 1.0                                                     # 1.5 on a Fever Night
var bad := 0
var taps := TAPS
var pulled: Array[int] = []
var heard: Array = []                                                # [tooth, hollow]
var over := ""                                                       # "", "bitten" or "won"
var _belief: Array[float] = []


func _init(part: int, worth: int, times := 1.0) -> void:
	stake = part
	value = worth
	bonus = times
	bad = randi() % TEETH
	for i in TEETH:
		_belief.append(1.0 / TEETH)


func tap(i: int) -> bool:
	if over != "" or taps <= 0 or i < 0 or i >= TEETH or pulled.has(i):
		return false
	taps -= 1
	var hollow := randf() < (HOLLOW_BAD if i == bad else HOLLOW_GOOD)
	heard.append([i, hollow])
	var sum := 0.0
	for k in TEETH:
		if hollow:
			_belief[k] *= HOLLOW_BAD if k == i else HOLLOW_GOOD
		else:
			_belief[k] *= 1.0 - (HOLLOW_BAD if k == i else HOLLOW_GOOD)
		sum += _belief[k]
	for k in TEETH:
		_belief[k] /= sum
	return true


func pull(i: int) -> bool:
	if over != "" or i < 0 or i >= TEETH or pulled.has(i):
		return false
	if i == bad:
		over = "bitten"
		return true
	pulled.append(i)
	var left := 1.0 - _belief[i]
	_belief[i] = 0.0
	for k in TEETH:
		_belief[k] /= left
	if pulled.size() == TEETH - 1:
		over = "won"
	return true


func stop() -> bool:
	if over != "" or pulled.is_empty():
		return false
	over = "won"
	return true


## The chance that this tooth bites, given everything you have heard.
func risk(i: int) -> float:
	return _belief[i]


## What you win on top of keeping your part, after pulling k teeth.
func prize(k := -1) -> int:
	var n := pulled.size() if k < 0 else k
	return floori(value * n / float(TEETH - n) * CUT * bonus) if n < TEETH else 0


func view() -> Dictionary:
	var risks: Array = []
	for i in TEETH:
		risks.append(-1.0 if pulled.has(i) else risk(i))
	return {"stake": stake, "value": value, "taps": taps, "heard": heard, "risks": risks, "prize": prize(), "next": prize(pulled.size() + 1) if pulled.size() < TEETH - 1 else prize(), "over": over, "bad": bad if over != "" else -1, "bonus": bonus}
