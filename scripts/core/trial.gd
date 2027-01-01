class_name Trial
extends RefCounted
## One court case. Pure rules, no graphics. Content is in data/trials.json.
## You pick three jurors, question every sentence the witnesses say, prove some of them wrong, and close.
## favour runs from 0 (guilty) to 100 (innocent). More than 50 at the end sets you free.

const OBJECTIONS := 4
const LEADS := 4                                                 # for a friend who prosecutes
const VOTE := 7.0                                                # a friend in the jury box

var id := ""
var data: Dictionary = {}
var phase := "jury"                                              # jury, witness, closing, done
var favour := 39.0
var jurors: Array[int] = []
var witness := 0
var line := 0
var pressed := false
var objections := OBJECTIONS
var evidence: Array[String] = []
var said := ""
var innocent := false
var caught := 0                                                  # times you were seen to cheat
var mime := false
var stats: Dictionary = {}
var leads := LEADS
var led := false
var votes: Dictionary = {}                                       # friend: true for innocent


## stats: charm, nerve, focus. found: names of the evidence you have.
func _init(which: String, all: Dictionary, found: Array[String], who: Dictionary, no_tongue: bool) -> void:
	id = which
	data = all[which]
	evidence = found
	stats = who
	mime = no_tongue
	favour += clampf(float(who.get("charm", 0.0)) * 2.0, -8.0, 8.0)
	said = data["charge"]


func act(what: Dictionary) -> String:
	match str(what.get("do", "")):
		"juror": return _juror(int(what.get("i", -1)))
		"press": return _press()
		"next": return _next()
		"object": return _object(str(what.get("with", "")))
		"close": return _close(int(what.get("i", -1)))
	return "The judge looks at you."


func current() -> Dictionary:
	return data["witnesses"][witness]["lines"][line] if phase == "witness" else {}


## How much an argument of this kind moves the jury you picked: 1 is neutral.
func taste(style: String) -> float:
	var sum := 0.7
	for j in jurors:
		if data["jurors"][j]["likes"] == style:
			sum += 0.35
	return sum


func _juror(i: int) -> String:
	if phase != "jury" or i < 0 or i >= (data["jurors"] as Array).size() or jurors.has(i):
		return "Not that one."
	jurors.append(i)
	if jurors.size() == 3:
		phase = "witness"
		said = data["witnesses"][0]["intro"]
	return ""


func _press() -> String:
	if phase != "witness" or pressed:
		return "You already asked."
	pressed = true
	said = ("(You mime a question. It takes a while.) " if mime else "") + str(current()["press"])
	_move((1.3 + float(stats.get("nerve", 0.0)) * 0.3) * taste("nerve") * (0.7 if mime else 1.0))
	return ""


func _object(with: String) -> String:
	if phase != "witness":
		return "Nobody is speaking."
	if not evidence.has(with):
		return "You don't have that."
	if objections <= 0:
		return "\"One more word,\" says the judge, \"and I'll sit on you.\""
	if current().get("beaten", "") == with:
		said = current()["win"]
		evidence.erase(with)
		_move(7.0 * taste("proof") * (1.15 if mime else 1.0) * (1.6 if led else 1.0))        # everybody loves a good mime
		if data["evidence"][with].get("forged", false) and randf() < 0.35:
			said += "\nThe judge licks it, thoughtfully. \"This is still wet,\" he says."
			caught += 1
			_move(-9.0)
		_advance()
	else:
		objections -= 1
		said = "\"%s?\" says Judge Mandible. \"What has that got to do with it?\" The jury looks at its shoes. Some of them are its own." % data["evidence"][with]["name"]
		_move(-6.0)
	return ""


## The prosecutor puts words in the witness's mouth: worse if it stands, better for you if you can disprove it.
func lead() -> bool:
	if phase != "witness" or led or leads <= 0:
		return false
	leads -= 1
	led = true
	return true


func _next() -> String:
	if phase != "witness":
		return "Not now."
	said = str(current()["press"]) if current().get("tell", false) and not pressed else ""      # too good to miss
	_move(-float(current()["swing"]) * (0.8 if pressed else 1.0) * (1.8 if led else 1.0))     # an answer left standing counts against you
	_advance()
	return ""


func _advance() -> void:
	pressed = false
	led = false
	line += 1
	if line >= (data["witnesses"][witness]["lines"] as Array).size():
		line = 0
		witness += 1
		if witness >= (data["witnesses"] as Array).size():
			phase = "closing"
			said = (said + "\n\n").lstrip("\n") + "\"Closing words,\" says the judge. \"Keep it short. My lunch is getting up.\""
		else:
			said = (said + "\n\n").lstrip("\n") + str(data["witnesses"][witness]["intro"])


func _close(i: int) -> String:
	if phase != "closing" or i < 0 or i >= (data["closings"] as Array).size():
		return "Not yet."
	var style: String = data["closings"][i]["style"]
	_move((taste(style) - 0.7) * 14.0 + float(stats.get(style, stats.get("focus", 0.0))) * 1.5)
	for friend: String in votes:
		_move(VOTE if votes[friend] else -VOTE)
	phase = "done"
	innocent = favour > 50.0
	said = data["innocent"] if innocent else data["guilty"]
	return ""


func _move(by: float) -> void:
	favour = clampf(favour + by, 0.0, 100.0)


## Who stands in for the witness.
func body() -> String:
	return data["witnesses"][witness].get("body", ["crumb", "dave"][mini(witness, 1)])


func view() -> Dictionary:
	var out := {"role": data.get("role", "defend"), "title": data["title"], "phase": phase, "favour": roundi(favour), "said": said, "objections": objections, "mime": mime, "jurors": jurors.duplicate(), "all_jurors": data["jurors"], "led": led, "leads": leads, "votes": votes.duplicate()}
	if phase == "witness":
		out["who"] = data["witnesses"][witness]["name"]
		out["line"] = current()["text"]
		out["body"] = body()
		out["pressed"] = pressed
	if phase == "closing":
		out["closings"] = (data["closings"] as Array).map(func(c: Dictionary) -> String: return c["say"])
	out["evidence"] = evidence.map(func(e: String) -> Array: return [e, data["evidence"][e]["name"], data["evidence"][e]["about"]])
	if phase == "done":
		out["innocent"] = innocent
	return out
