class_name PokerHost
extends Node
## Runs the Flesh Poker table on the host: whose turn, the opponents' minds, and what happens between hands.
## Nothing here draws anything. Everybody, the host included, learns what happened through Link messages.

const SEATS := 4
const TURN_SECONDS := 90.0

var npcs: Array[String] = ["tony", "barry", "lenny"]
var game: FleshPoker
var minds: Dictionary = {}
var ready_people: Dictionary = {}
var quick := false
var seated: Dictionary = {}
var story: Node                                                      # the StoryHost, when there is a town around the table
var _closed := false
var _wait := 0.0
var _turn_left := TURN_SECONDS
var _last_turn := ""
var _winner := ""


func _ready() -> void:
	Link.from_person.connect(_on_person)
	Link.person_left.connect(_on_left)
	Link.person_joined.connect(_on_joined)
	for npc in npcs:
		World.ensure(npc)
		minds[npc] = PokerMind.new(npc, World.people[npc].get("poker", {}))
	for person: String in Link.roster:
		World.ensure(person)
	share_table()


func between_hands() -> bool:
	return game == null or game.phase == FleshPoker.Phase.DONE


## Players first, then locals until the table has company.
func seats() -> Array[String]:
	var out: Array[String] = []
	for person: String in Link.roster:
		if Link.here(person) and seated.has(person):
			out.append(person)
	if npcs.has("other"):                                                       # it always has a chair
		out.resize(mini(out.size(), SEATS - 1))
	for npc in npcs:
		if out.size() < SEATS:
			out.append(npc)
	return out


## The police are here. Whatever is on the table goes back where it came from, more or less.
func clear_out() -> void:
	_closed = true
	if game != null and not between_hands():
		for id in World.ledger.parts_at("table:"):
			var back: String = World.ledger.part(id)["owner"]
			World.ledger.move(id, "bag:" + (back if World.bodies.has(back) else "tony"))
		game = null
	seated.clear()
	ready_people.clear()
	share_table()
	Link.to_all("event", {"type": "scatter"})


## The other table, upstairs, or back down again.
func move_table() -> void:
	seated.clear()
	ready_people.clear()
	game = null
	minds.erase("other")
	_change_chairs()
	Link.to_all("event", {"type": "stand"})
	share_table()


func come_back() -> void:
	_closed = false
	share_table()


func _change_chairs() -> void:
	if story != null:
		if World.flag("final") == 1:
			npcs.assign(["other"])
			if not minds.has("other"):
				minds["other"] = PokerMind.new("other", story.call("habits"))
			return
		npcs.assign(["tony", "barry", "dave" if story.call("wants_dave") else "lenny"])
		for npc in npcs:
			World.ensure(npc)
			if not minds.has(npc):
				minds[npc] = PokerMind.new(npc, World.people[npc].get("poker", {}))


func start_hand() -> void:
	_change_chairs()
	for npc in npcs:                                                            # the host decides how hard they try
		var usual := PokerMind.DEFAULT.duplicate()
		usual.merge(story.call("habits") if npc == "other" else World.people[npc].get("poker", {}), true)
		var hard := Options.get_value("rivals") - 1
		usual["leaky"] = clampf(float(usual["leaky"]) - 0.25 * hard, 0.1, 1.0)
		usual["cheat"] = clampf(float(usual["cheat"]) * (1.0 + 0.7 * hard), 0.0, 0.6)
		minds[npc].habits = usual
	ready_people.clear()
	var bodies: Dictionary = {}
	for person in seats():
		var b := World.ensure(person)
		_lend(b)
		bodies[person] = b
	game = FleshPoker.new(World.ledger, "main", bodies)
	game.happened.connect(_on_event)
	for person in game.order:
		game.players[person]["tea"] = World.luck_from_tea(person)
		game.players[person]["bursting"] = World.bursting(person)
	share_table()
	Link.to_all("event", {"type": "deal"})
	share_views()
	_wait = _pause(1.2)


func share_table() -> void:
	Link.to_all("table", {"seats": game.order.duplicate() if not between_hands() else seats(), "playing": not between_hands(), "ready": ready_people.keys(), "hands": World.hands_played})


func share_views() -> void:
	if game == null:
		return
	for person: String in Link.roster:
		if game.players.has(person):
			var view := game.view_for(person)
			if game.phase != FleshPoker.Phase.DONE and not game.players[person]["folded"]:
				view["odds"] = game.shown_odds(person)
				if World.body(person).has_kind("tiny_brain") and (game.slab.size() + World.hands_played) % 3 == 0:
					view["odds"] = -1.0                                             # it has forgotten what they mean
				var bent := game.glimpses(person)
				if not bent.is_empty():
					view["glimpse"] = "; ".join(bent.keys().map(func(o: String) -> String: return "%s has %s" % [World.person_name(o), ", ".join((bent[o] as Array).map(Cards.card_name))]))
				view["can_peek"] = World.body(person).has_kind("dealer_hand") and not game.players[person].has("peeked") and game.phase != FleshPoker.Phase.SECOND
				view["risk"] = game.swap_risk(person)
				view["owed"] = game.to_call(person)
				view["tricks"] = game.players[person]["tricks"]
				view["accusations"] = game.players[person]["accusations"]
				view["ante"] = FleshPoker.ANTE_MIN
			Link.to_person(person, "view", view)
		else:
			var watching := game.view_for("")
			Link.to_person(person, "view", watching)


func _process(delta: float) -> void:
	if between_hands():
		if _wait > 0.0:
			_wait -= delta
		return
	var who := game.whose_turn()
	if who != _last_turn:
		_last_turn = who
		_turn_left = TURN_SECONDS
		_wait = maxf(_wait, _pause(randf_range(1.1, 2.4)))
	if minds.has(who):
		_wait -= delta
		if _wait <= 0.0:
			_npc_turn(who)
			_wait = _pause(randf_range(1.1, 2.4))
	elif Link.roster.size() > 1:
		_turn_left -= delta
		if _turn_left <= 0.0:                                      # nobody can hold the table hostage
			_turn_left = TURN_SECONDS
			_force_move(who)
			share_views()


func _pause(seconds: float) -> float:
	return seconds * (0.02 if quick else 1.0)


func _npc_turn(who: String) -> void:
	var mind: PokerMind = minds[who]
	var action := mind.decide(game)
	if not action.is_empty():
		if mind.shows_tell(game):
			Link.to_all("event", {"type": "tell", "who": who})
		if game.act(who, action) != "":
			_force_move(who)
	share_views()


func _force_move(who: String) -> void:
	if game.act(who, {"do": "check"}) == "" or game.act(who, {"do": "fold"}) == "":
		return
	var all := game.can_stake(who)
	game.act(who, {"do": "bet", "sockets": all.slice(0, 1) if game.worth(who, all[0]) >= FleshPoker.ANTE_MIN else all})


func _on_event(event: Dictionary) -> void:
	if event.get("secret", false):
		Link.to_person(event["who"], "event", event)
		return
	Link.to_all("event", event)
	if event["type"] == "caught" and story != null and Link.roster.has(event["who"]):
		story.call("caught_cheating")
	if event["type"] == "won":
		World.hands_played += 1
		_winner = event["who"]
		_after_hand.call_deferred()


func _after_hand() -> void:
	for npc in npcs:
		_mend(npc)
	World.save_game()
	if story != null:
		story.call("after_hand", game.order, _winner)
	if game == null:                                                   # raided
		return
	_change_chairs()
	share_views()
	share_table()
	_last_turn = ""


## Locals sew back whatever they won or can pick up cheaply. Their needlework varies.
func _mend(npc: String) -> void:
	var b := World.body(npc)
	for source: String in ["bag:" + npc, "city"]:
		for id in World.ledger.parts_at(source):
			for socket in b.missing():
				if npc == "barry" and socket == &"skin":                     # he is waiting for the right one
					continue
				if Body.SOCKETS[socket] == PartCatalog.get_kind(World.ledger.kind_of(id))["slot"]:
					b.attach(id, socket, "sewn", randf_range(0.5, 1.0))
					World.touch(id)
					break
	var spare := World.bag(npc)
	while spare.size() > 6:                                          # the rest goes back into the city
		World.ledger.move(spare.pop_front(), "city")


## Nobody is ever locked out: the House staples something on so you can always sit down. It keeps count.
func _lend(b: Body) -> void:
	for tries in 3:
		var sum := 0
		for socket: StringName in Body.SOCKETS:
			if not FleshPoker.NEVER.has(socket) and b.part_in(socket) != 0:
				sum += PartCatalog.value(b.kind_in(socket))
		if sum >= FleshPoker.ANTE_MIN * 2:
			return
		for socket: StringName in [&"foot_l", &"kidney_l", &"hand_l", &"foot_r", &"liver"]:
			if b.part_in(socket) == 0:
				var kind := "plain_" + (Body.SOCKETS[socket] as String)
				var id := World.ledger.create(kind, "house", "city")
				b.attach(id, socket, "staples")
				World.touch(id)
				Link.to_all("event", {"type": "loan", "who": b.person, "part": id})
				break


func _on_person(person: String, kind: String, data: Dictionary) -> void:
	match kind:
		"look":                                                         # a screen has just opened and needs everything
			World.send_everything(person)
			share_table()
			share_views()
		"sit":
			if _closed:
				return
			seated[person] = true
			share_table()
			share_views()
		"stand":
			_get_up(person)
		"poker":
			if game == null or between_hands():
				return
			_remember_habit(person, data)
			var problem := game.act(person, data)
			if problem != "":
				Link.to_person(person, "event", {"type": "no", "why": problem})
			_wait = maxf(_wait, _pause(0.9))
			share_views()
		"ready":
			if not between_hands() or not seated.has(person):
				return
			ready_people[person] = true
			share_table()
			for other: String in Link.roster:
				if Link.here(other) and seated.has(other) and not ready_people.has(other):
					return
			start_hand()
		"sew":
			_sew(person, data)
		"unpick":
			if between_hands() or not game.order.has(person):
				var socket := StringName(str(data.get("socket", "")))
				if Body.SOCKETS.has(socket) and not FleshPoker.NEVER.has(socket):
					World.body(person).lose(socket, "bag:" + person)


## The House is always watching how you play. It will want to do it itself one day.
func _remember_habit(person: String, data: Dictionary) -> void:
	if person != game.whose_turn() or game.phase == FleshPoker.Phase.ANTE:
		return
	var what := str(data.get("do", ""))
	if what in ["bet", "check", "fold", "swap"]:
		World.flags["hab_" + what] = World.flag("hab_" + what) + 1
		if what == "bet" and game.players.has(person) and game.shown_odds(person) < 1.0 / maxi(game.active().size(), 1):
			World.flags["hab_bluff"] = World.flag("hab_bluff") + 1


func _sew(person: String, data: Dictionary) -> void:
	var id := int(data.get("part", 0))
	var socket := StringName(str(data.get("socket", "")))
	if (not between_hands() and game.order.has(person)) or World.ledger.place_of(id) != "bag:" + person:
		Link.to_person(person, "event", {"type": "no", "why": "Not now."})
		return
	var stitches: Array[Vector2] = []
	if data.get("stitches") is Array:
		for s: Variant in (data["stitches"] as Array).slice(0, 40):
			if s is Vector2 and (s as Vector2).is_finite():
				stitches.append(s)
	var fix := str(data.get("fix", "sewn"))
	var quick := Body.TROUBLE.has(fix)                                       # no needle: staples, tape, gum or a fork
	var neat: float = Body.FIXES[fix] if quick else Sewing.neatness(stitches)
	if World.body(person).attach(id, socket, fix if quick else "sewn", 1.0 if quick else neat):
		World.touch(id)
		Link.to_all("event", {"type": "sewn", "who": person, "part": id, "socket": socket, "neat": neat})
		World.save_game()


func _on_left(person: String) -> void:
	_get_up(person)


func _get_up(person: String) -> void:
	seated.erase(person)
	ready_people.erase(person)
	if game != null and not between_hands():
		game.set_away(person, true)
		share_views()
	share_table()


func _on_joined(person: String, returning: bool) -> void:
	World.ensure(person)
	if returning and game != null:
		game.set_away(person, false)
	share_table()
	share_views()
