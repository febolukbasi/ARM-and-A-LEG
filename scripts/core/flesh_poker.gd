class_name FleshPoker
extends RefCounted
## FLESH POKER, for 2 to 6 people.
## Everyone gets three cards and puts a part in the pot. Bet, then two shared cards go on the slab. Bet again.
## Best five cards take everything on the table. A part you bet leaves your body at once: bet the hand that
## holds your cards and one of them shows, bet your eyes and you cannot read anybody.
## Only the host runs this. Everyone else sees view_for(their name).

signal happened(event: Dictionary)

enum Phase { ANTE, FIRST, SECOND, DONE }

const NEVER: Array[StringName] = [&"head", &"heart"]
const MAX_RAISES := 2
const ANTE_MIN := 7

var phase := Phase.ANTE
var order: Array[String] = []
var players: Dictionary = {}
var slab: Array[int] = []
var turn := 0
var bet := 0
var raises := 0
var winner := ""
var ledger: PartLedger
var rng := RandomNumberGenerator.new()
var place: String
var _deck: Array[int] = []


func _init(in_ledger: PartLedger, table_id: String, bodies: Dictionary, seed_value := 0) -> void:
	ledger = in_ledger
	place = "table:" + table_id
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	for who: String in bodies:
		order.append(who)
		players[who] = {"body": bodies[who], "cards": [] as Array[int], "staked": 0, "stakes": [] as Array[int], "folded": false,
			"all_in": false, "acted": false, "away": false, "cheated": false, "tricks": 1, "accusations": 1, "shown": [] as Array[int]}
	for c in 52:
		_deck.append(c)
	for i in range(51, 0, -1):
		var j := rng.randi_range(0, i)
		var t := _deck[i]
		_deck[i] = _deck[j]
		_deck[j] = t
	for who in order:
		for i in 3:
			(players[who]["cards"] as Array[int]).append(_deck.pop_back())
		_update_shown(who)


func whose_turn() -> String:
	return "" if phase == Phase.DONE else order[turn]


## Sockets this player could put in the pot, cheapest first.
func can_stake(who: String) -> Array[StringName]:
	var body: Body = players[who]["body"]
	var out: Array[StringName] = []
	for socket: StringName in Body.SOCKETS:
		if not NEVER.has(socket) and body.part_in(socket) != 0 and worth(who, socket) > 0:
			out.append(socket)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return worth(who, a) < worth(who, b))
	return out


## An arm goes in with its hand, a leg with its foot.
func worth(who: String, socket: StringName) -> int:
	var body: Body = players[who]["body"]
	var sum := 0
	for s in _with_end(socket):
		sum += PartCatalog.value(body.kind_in(s))
	return sum


func to_call(who: String) -> int:
	return 0 if phase == Phase.ANTE else maxi(0, bet - (players[who]["staked"] as int))


func pot() -> Array[int]:
	return ledger.parts_at(place)


func pot_value() -> int:
	var sum := 0
	for id in pot():
		sum += PartCatalog.value(ledger.kind_of(id))
	return sum


## Everything a player can do goes through here. Returns "" or the reason it is not allowed.
func act(who: String, action: Dictionary) -> String:
	if phase == Phase.DONE:
		return "The game is over."
	if not players.has(who):
		return "You are not at this table."
	var me: Dictionary = players[who]
	if me["folded"]:
		return "You are out of this hand."
	match action.get("do", ""):
		"accuse": return _accuse(who, str(action.get("who", "")))
		"swap": return _swap(who, int(action.get("card", -1)))
		"peek": return _peek(who)
	if who != whose_turn():
		return "It is not your turn."
	match action.get("do", ""):
		"fold":
			if phase == Phase.ANTE:
				return "You sat down. Put something in."
			_fold(who, "folds")
		"check":
			if phase == Phase.ANTE or to_call(who) > 0 and not me["all_in"]:
				return "You need to put something in."
			_leak(who, false)
			_say({"type": "check", "who": who})
		"bet":
			var problem := _bet(who, action.get("sockets", []) as Array)
			if problem != "":
				return problem
		_:
			return "Nobody knows that move."
	me["acted"] = true
	_advance()
	return ""


## A player whose connection drops is folded on their turn. Their parts stay accounted for.
func set_away(who: String, away: bool) -> void:
	if players.has(who):
		players[who]["away"] = away
		if away and whose_turn() == who:
			_leave_turn(who)


func active() -> Array[String]:
	var out: Array[String] = []
	for who in order:
		if not players[who]["folded"]:
			out.append(who)
	return out


## What one player is allowed to know.
func view_for(who: String) -> Dictionary:
	var people: Dictionary = {}
	for other in order:
		var p: Dictionary = players[other]
		var open: bool = other == who or (phase == Phase.DONE and not p["folded"] and active().size() > 1)
		people[other] = {"cards": (p["cards"] as Array).duplicate() if open else [], "shown": (p["shown"] as Array).duplicate(), "count": 3,
			"staked": p["staked"], "stakes": (p["stakes"] as Array).duplicate(), "folded": p["folded"], "away": p["away"], "all_in": p["all_in"]}
	return {"phase": phase, "turn": whose_turn(), "bet": bet, "slab": slab.duplicate(), "people": people, "order": order.duplicate(),
		"winner": winner, "pot": pot_value(), "raises_left": MAX_RAISES - raises}


## What the others can read in somebody who acts: -1 a weak hand, 1 a strong one, 0 nothing.
var reads: Dictionary = {}


## Honest leaks. Some parts give their owner away; smoke and simplicity hide it.
func _leak(who: String, betting: bool) -> void:
	reads.erase(who)
	var body: Body = players[who]["body"]
	if phase == Phase.ANTE or body.has_kind("tiny_brain"):
		return
	var tap := body.has_kind("dealer_hand")
	var glow := body.has_kind("drinker_nose") and betting
	var smoke := body.has_kind("smoker_lungs")
	if not (tap or glow or smoke):
		return
	var p := Cards.odds(players[who]["cards"], slab, maxi(active().size() - 1, 1), rng, 160)
	var fair := 1.0 / maxf(active().size(), 2.0)
	if p < fair * 0.8 and (tap or glow) and not smoke:
		reads[who] = -1
		_say({"type": "leak", "who": who, "how": "taps" if tap else "glows"})
	elif p > minf(fair * 1.4, 0.7) and smoke and rng.randf() < 0.6:
		reads[who] = 1
		_say({"type": "leak", "who": who, "how": "coughs"})


## Cards with a corner bent by somebody long ago. A gambler's eye knows them on sight.
static func marked(card: int) -> bool:
	return card % 4 == 1


func glimpses(who: String) -> Dictionary:
	var out: Dictionary = {}
	if (players[who]["body"] as Body).has_kind("gambler_eye") and phase != Phase.DONE:
		for other in order:
			if other != who and not players[other]["folded"]:
				var seen := (players[other]["cards"] as Array).filter(func(c: int) -> bool: return marked(c))
				if not seen.is_empty():
					out[other] = seen
	return out


func _peek(who: String) -> String:
	if not (players[who]["body"] as Body).has_kind("dealer_hand") or players[who].has("peeked") or phase == Phase.SECOND:
		return "Not with that hand."
	players[who]["peeked"] = true
	_say({"type": "peek", "who": who, "secret": true, "card": _deck.back()})
	return ""


## The chance shown to the player. Exact with an accountant's eye, otherwise rounded to 5%.
func shown_odds(who: String) -> float:
	var me: Dictionary = players[who]
	var rivals := maxi(active().size() - 1, 1)
	var seen: Array[int] = []
	for other in order:
		if other != who:
			for c: int in players[other]["shown"]:
				seen.append(c)
	var body: Body = me["body"]
	var sharp := body.has_kind("accountant_eye")
	var odds_rng := RandomNumberGenerator.new()
	odds_rng.seed = hash(me["cards"]) + slab.size()
	var p := Cards.odds(me["cards"], slab, rivals, odds_rng, 0 if sharp and rivals == 1 and slab.size() == 2 else 900)
	return p if sharp else snappedf(p, 0.05)


func swap_risk(who: String) -> float:
	var body: Body = players[who]["body"]
	var risk := 0.45 - 0.07 * body.stat("steady") + (0.0 if body.can("two_hands") else 0.20) + (0.12 if players[who].get("bursting", false) else 0.0) - (0.12 if body.has_kind("pianist_hand") else 0.0)
	return clampf(risk, 0.05, 0.85)


# ---------------------------------------------------------------- inside

func _with_end(socket: StringName) -> Array[StringName]:
	var out: Array[StringName] = [socket]
	for end: StringName in Body.CARRIED_BY:
		if Body.CARRIED_BY[end] == socket:
			out.append(end)
	return out


func _bet(who: String, sockets: Array) -> String:
	var me: Dictionary = players[who]
	var body: Body = me["body"]
	var chosen: Array[StringName] = []
	for s: Variant in sockets:
		for t in _with_end(StringName(str(s))):
			if not Body.SOCKETS.has(t) or NEVER.has(t):
				return "The House will not take that."
			if body.part_in(t) != 0 and not chosen.has(t):
				chosen.append(t)
	if chosen.is_empty():
		return "Pick something to bet."
	var sum := 0
	for s in chosen:
		sum += PartCatalog.value(body.kind_in(s))
	var need := ANTE_MIN if phase == Phase.ANTE else to_call(who)
	var everything := true
	for s in can_stake(who):
		everything = everything and chosen.has(s)
	if sum < need and not everything:
		return "That is worth %d. You need %d." % [sum, need]
	var total: int = (me["staked"] as int) + sum
	if total > bet and phase != Phase.ANTE:
		if raises >= MAX_RAISES and bet > (me["staked"] as int):
			total = bet                                                     # change is not given, but it is not a raise either
		elif raises >= MAX_RAISES:
			return "No more raises this round."
		else:
			raises += 1
			for other in order:
				if other != who:
					players[other]["acted"] = false
	var ids: Array[int] = []
	for s in chosen:
		ids.append_array(body.lose(s, place))
	(me["stakes"] as Array[int]).append_array(ids)
	var raised := total > bet and phase != Phase.ANTE
	me["staked"] = total
	me["all_in"] = everything
	bet = maxi(bet, total)
	_update_shown(who)
	_leak(who, true)
	_say({"type": "bet", "who": who, "sockets": chosen, "parts": ids, "worth": sum, "raise": raised, "ante": phase == Phase.ANTE, "all_in": everything})
	return ""


## Holding three cards takes a hand. With one hand a card shows now and then; with none, more of them do.
func _update_shown(who: String) -> void:
	var me: Dictionary = players[who]
	var body: Body = me["body"]
	var grip := body.hands()
	var showing := 0
	if grip < 0.25:
		showing = 1 if body.can("hold_cards") else 2
	elif grip < 1.1:
		showing = 1
	if body.missing().is_empty() and grip >= 1.1:
		showing = 0
	var cards: Array[int] = me["cards"]
	var shown: Array[int] = me["shown"]
	while shown.size() < showing:
		shown.append(cards[shown.size()])


func _fold(who: String, how: String) -> void:
	players[who]["folded"] = true
	if (players[who]["body"] as Body).has_kind("gambler_eye"):
		_say({"type": "leak", "who": who, "how": "weeps"})
	_say({"type": "fold", "who": who, "how": how})


func _swap(who: String, card: int) -> String:
	var me: Dictionary = players[who]
	if me["tricks"] <= 0:
		return "Your sleeve is empty."
	if card < 0 or card > 2:
		return "Pick one of your cards."
	if not (me["body"] as Body).can("hold_cards"):
		return "You have nothing to cheat with."
	var risk := swap_risk(who)
	me["tricks"] = 0
	if rng.randf() < risk:
		_say({"type": "caught", "who": who})
		_fold(who, "is thrown out of the hand")
		_after_removal()
		return ""
	me["cheated"] = true
	(me["cards"] as Array[int])[card] = _deck.pop_back()
	_update_shown(who)
	_say({"type": "swapped", "who": who, "secret": true})
	return ""


func _accuse(who: String, target: String) -> String:
	var me: Dictionary = players[who]
	if target == who or not players.has(target) or players[target]["folded"]:
		return "Accuse somebody who is still playing."
	if me["accusations"] <= 0:
		return "Nobody is listening to you any more."
	me["accusations"] = 0
	if players[target]["cheated"]:
		_say({"type": "accused", "who": who, "target": target, "right": true})
		_fold(target, "is thrown out of the hand")
		_after_removal()
		return ""
	var paid := &""
	for socket in can_stake(who):
		if socket != &"arm_l" and socket != &"arm_r":
			paid = socket
			break
	if paid != &"":
		(me["body"] as Body).lose(paid, "bag:" + target)
		_update_shown(who)
	_say({"type": "accused", "who": who, "target": target, "right": false, "paid": paid})
	return ""


func _after_removal() -> void:
	if active().size() <= 1:
		_finish()
	elif players[order[turn]]["folded"]:
		_advance()


func _leave_turn(who: String) -> void:
	_fold(who, "has left the table")
	players[who]["acted"] = true
	_after_removal()


func _advance() -> void:
	if active().size() <= 1:
		_finish()
		return
	for step in order.size():
		turn = (turn + 1) % order.size()
		var p: Dictionary = players[order[turn]]
		if p["folded"]:
			continue
		if p["away"]:
			_fold(order[turn], "has left the table")
			if active().size() <= 1:
				_finish()
				return
			continue
		var owes: bool = to_call(order[turn]) > 0 and not p["all_in"]
		if not p["acted"] and not p["all_in"] or owes or phase == Phase.ANTE and not p["acted"]:
			return
	_next_phase()


func _next_phase() -> void:
	for who in order:
		players[who]["acted"] = false
	raises = 0
	match phase:
		Phase.ANTE:
			phase = Phase.FIRST
			# everyone is level after the ante, whatever they put in
			for who in order:
				players[who]["staked"] = 0
			bet = 0
		Phase.FIRST:
			phase = Phase.SECOND
			slab = [_draw(), _draw()]
			_say({"type": "slab", "cards": slab.duplicate()})
		Phase.SECOND:
			_finish()
			return
	_say({"type": "phase", "phase": phase})
	turn = order.size() - 1
	for step in order.size():
		turn = (turn + 1) % order.size()
		var p: Dictionary = players[order[turn]]
		if p["folded"] or p["all_in"]:
			continue
		if p["away"]:
			_leave_turn(order[turn])
			return
		return
	_next_phase()


## The luckiest player at the table has a tiny chance of a kinder card. Luck of 0.0001 is exactly 0.01%.
func _draw() -> int:
	var card: int = _deck.pop_back()
	for who in active():
		var body: Body = players[who]["body"]
		if rng.randf() < body.stat("luck") + float(players[who].get("tea", 0.0)):
			var other: int = _deck.pop_back()
			var mine: Array[int] = players[who]["cards"]
			var fits := func(c: int) -> int: return mine.filter(func(m: int) -> bool: return m % 13 == c % 13).size() * 20 + c % 13
			return other if fits.call(other) > fits.call(card) else card
	return card


func _finish() -> void:
	if phase == Phase.DONE:
		return
	var left := active()
	var best := -1
	var ties: Array[String] = []
	if left.size() == 1:
		ties = left
	else:
		while slab.size() < 2:
			slab.append(_draw())
		for who in left:
			var s := Cards.score((players[who]["cards"] as Array[int]) + slab)
			if s > best:
				best = s
				ties = [who]
			elif s == best:
				ties.append(who)
	phase = Phase.DONE
	winner = ties[rng.randi_range(0, ties.size() - 1)]
	var won := pot()
	for id in won:
		ledger.remember(id, "was won by %s at Flesh Poker" % winner)
		ledger.move(id, "bag:" + winner)
	_say({"type": "won", "who": winner, "parts": won, "hand": Cards.hand_name(best) if best >= 0 else "", "tie": ties.size() > 1})


func _say(event: Dictionary) -> void:
	happened.emit(event)
