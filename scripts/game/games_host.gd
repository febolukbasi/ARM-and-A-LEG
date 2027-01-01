class_name GamesHost
extends Node
## The host's half of the smaller gambling games and of the Long Bet. Rules are in scripts/core/games, words in data/games.json.
## What you lose stays with whoever won it ("kept:<them>:<you>"); beat them and the first thing they took comes back too.

var rules: Dictionary = {"autopsy": LiarsAutopsy, "curling": KneecapCurling, "finger": FingerRoulette, "rats": RatOpera, "blink": BlinkGame, "surgery": DoubleSurgery}
const BOOKIE := "odds"

var story: StoryHost
var games: Dictionary = {}                                           # person -> [which, SideGame, socket or &""]
var words: Dictionary = {}
var bets: Array = []


func _ready() -> void:
	words = JSON.parse_string(FileAccess.get_file_as_string("res://data/games.json"))
	bets = JSON.parse_string(FileAccess.get_file_as_string("res://data/long_bets.json"))
	Link.from_person.connect(func(person: String, kind: String, data: Dictionary) -> void:
		if kind == "game":
			_play(person, str(data.get("game", "")), data))
	Link.from_host.connect(_on_news)
	Link.person_left.connect(_left)
	for f: String in World.flags.keys():                                      # quitting does not undo a bet
		if f.begins_with("staked_") and World.flag(f) != 0:
			take(f.trim_prefix("staked_"), World.flag(f), "city")
			World.flags.erase(f)


## Walking out, or losing the connection, in the middle of a game loses it. Otherwise everybody would.
func _left(person: String) -> void:
	if games.has(person):
		var g: SideGame = games[person][1]
		if g.over == "":
			g.over = "lost"
			_settle(person)
		games.erase(person)


func _near(person: String, which: String) -> bool:
	if which == "long":
		return story._near(person, BOOKIE)
	var at: Array = words[which]["at"]
	return Vector3(at[0], at[1], at[2]).distance_to(story.where(person)) < 6.0


func open(person: String, which: String) -> void:
	story._go(person, "", "")
	_play(person, which, {})


func _play(person: String, which: String, data: Dictionary) -> void:
	if not (rules.has(which) or which == "long") or not _near(person, which):
		return
	var what := str(data.get("do", ""))
	if which == "long":
		_long(person, data)
		return
	if what == "leave":
		_left(person)
		return
	if games.has(person) and games[person][0] != which:
		_left(person)
	if what == "stake":
		if not games.has(person) or (games[person][1] as SideGame).over != "":
			_begin(person, which, int(data.get("part", 0)))
	elif what != "" and games.has(person):
		var g: SideGame = games[person][1]
		if g.over == "":
			if not _still_there(person):                                      # somebody walked off with the stake
				games.erase(person)
				World.flags.erase("staked_" + person)
			else:
				g.act(data)
				if g.over != "":
					_settle(person)
	_show(person, which)


func _begin(person: String, which: String, id: int) -> void:
	var at := World.ledger.place_of(id)
	var socket := &""
	if at.begins_with("body:%s/" % person):
		socket = StringName(at.get_slice("/", 1))
		if not NightHost.STAKES.has(socket) or (story.poker != null and (story.poker.get("seated") as Dictionary).has(person)):
			return
	elif at != "bag:" + person:
		return
	var body := World.body(person)
	var eyes := World.bag(person).filter(func(i: int) -> bool: return i != id and PartCatalog.get_kind(World.ledger.kind_of(i))["slot"] == "eye").size()
	var g: SideGame = rules[which].new()
	g.begin(id, PartCatalog.value(World.ledger.kind_of(id)), 1.5 if NightHost.hot() else 1.0, {"steady": body.stat("steady"), "charm": body.stat("charm"), "focus": body.stat("focus"), "nerve": body.stat("nerve")}, eyes)
	games[person] = [which, g, socket]
	World.flags["staked_" + person] = id
	World.save_game()


func _still_there(person: String) -> bool:
	var at := World.ledger.place_of((games[person][1] as SideGame).stake)
	return at == "bag:" + person or at.begins_with("body:%s/" % person)


func _settle(person: String) -> void:
	World.flags.erase("staked_" + person)
	var which: String = games[person][0]
	var g: SideGame = games[person][1]
	var foe: String = words[which]["foe"]
	var kept := "kept:%s:%s" % [foe, person]
	if g.over == "lost":
		take(person, g.stake, kept)
		if which == "rats" or which == "blink" or which == "surgery":
			story.night.add(person, 3.0)
	elif g.over == "won":
		var got := story.pay_out(person, g.prize(), [foe, "roland", "critic"])
		var back := World.ledger.parts_at(kept)
		if not back.is_empty():
			World.ledger.move(back[0], "bag:" + person)
			got.append("your own %s, back again" % PartCatalog.part_name(World.ledger.kind_of(back[0])).to_lower())
		g.said += "\nYou win: %s." % (", ".join(got) if not got.is_empty() else "a mint")
		story.night.add(person, 5.0)
		World.flags["won_" + which] = World.flag("won_" + which) + 1
		story.share()
	World.save_game()


## Moves a stake off a body or out of a bag.
func take(person: String, id: int, to: String) -> void:
	var at := World.ledger.place_of(id)
	if at.begins_with("body:%s/" % person):
		World.body(person).lose(StringName(at.get_slice("/", 1)), to)
	elif at == "bag:" + person:
		World.ledger.move(id, to)


func stakes(person: String) -> Array:
	var out: Array = []
	for id in World.bag(person):
		if PartCatalog.value(World.ledger.kind_of(id)) > 0 and not World.ledger.part(id).has("cooked"):
			out.append([id, PartCatalog.part_name(World.ledger.kind_of(id))])
	out = out.slice(0, 16)
	for s in NightHost.STAKES:
		var id := World.body(person).part_in(s)
		if id != 0:
			out.append([id, "your " + GameHud.nice(s)])
	return out


func _show(person: String, which: String) -> void:
	var g: SideGame = games[person][1] if games.has(person) else null
	Link.to_person(person, "game", {"game": which, "title": words[which]["title"], "rules": words[which]["rules"], "view": g.view() if g != null else {}, "stakes": stakes(person), "hot": NightHost.hot(), "part": g.stake if g != null else 0})


# ---------------------------------------------------------------- the Long Bet: say what will happen, then make it happen

func _long(person: String, data: Dictionary) -> void:
	var n := World.flag("bet_" + person)
	var held := World.ledger.parts_at("bet:" + person)
	if n == 0 and str(data.get("do", "")) == "bet":
		var id := int(data.get("part", 0))
		var i := int(data.get("i", -1))
		if i >= 0 and i < bets.size() and stakes(person).any(func(s: Array) -> bool: return s[0] == id):
			take(person, id, "bet:" + person)
			World.flags["bet_" + person] = i + 1
			World.save_game()
			n = i + 1
			held = [id]
	var offers: Array = []
	for b: Dictionary in bets:
		offers.append(["%s  (pays %.1f for 1)" % [b["say"], b["pays"]], b["hint"]])
	Link.to_person(person, "game", {"game": "long", "title": "The Long Bet", "rules": "Say what will happen in Marrow before you next wake up. Then go and see that it does. Nobody at this table will ask how.", "offers": offers, "bet": n, "held": PartCatalog.part_name(World.ledger.kind_of(held[0])) if not held.is_empty() else "", "stakes": stakes(person), "view": {}, "hot": false, "part": 0})


func _on_news(kind: String, e: Dictionary) -> void:
	if kind != "event" or not Link.is_host():
		return
	for person: String in Link.roster:
		var n := World.flag("bet_" + person)
		if n == 0:
			continue
		if e["type"] == "day":
			for id in World.ledger.parts_at("bet:" + person):
				World.ledger.move(id, "kept:%s:%s" % [BOOKIE, person])
			World.flags["bet_" + person] = 0
			story.tell(person, "It didn't happen. The bookmaker keeps your stake. He says it's settling in.")
		elif e["type"] == bets[n - 1]["event"] and (e["type"] != "sneeze" or not (e["gone"] as Array).is_empty()):
			World.flags["bet_" + person] = 0
			for id in World.ledger.parts_at("bet:" + person):
				World.ledger.move(id, "bag:" + person)
				var got := story.pay_out(person, PartCatalog.value(World.ledger.kind_of(id)) * (float(bets[n - 1]["pays"]) - 1.0), ["odds", "roland"])
				story.tell(person, "THE LONG BET\n%s. And so they did.\nA boy on a bicycle brings your stake back, and %s." % [bets[n - 1]["say"], ", ".join(got) if not got.is_empty() else "a mint"])
			World.flags["won_long"] = World.flag("won_long") + 1
			story.share()
