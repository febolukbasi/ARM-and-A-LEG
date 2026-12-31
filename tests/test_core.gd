extends SceneTree
## Rules only, no graphics: parts, bodies, sewing, cards and Flesh Poker.
## godot --headless --path . -s tests/test_core.gd

var _checks := 0
var _failures := 0
var _rng := RandomNumberGenerator.new()


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		if _failures < 25:
			print("FAIL ", what)


func _initialize() -> void:
	_rng.seed = 7
	_test_data()
	_test_ledger()
	_test_bodies()
	_test_sewing()
	_test_cards()
	_test_odds()
	_test_poker()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	var kinds := PartCatalog.kinds()
	check(kinds.size() >= 50, "at least 50 kinds of part")
	var slots := Body.SOCKETS.values()
	for id: String in kinds:
		var k: Dictionary = kinds[id]
		for field: String in ["slot", "name", "value", "stats", "power", "flaw", "memory"]:
			check(k.has(field), "%s has %s" % [id, field])
		check(slots.has(k["slot"]), "%s fits a known slot" % id)
		for s: String in k["stats"]:
			check(Body.STATS.has(s), "%s: known stat %s" % [id, s])
		if k.has("visual"):
			check(ResourceLoader.exists("res://assets/parts_light/%s.glb" % k["visual"]), "%s has its model" % id)


func _test_ledger() -> void:
	var l := PartLedger.new()
	var a := l.create("plain_hand", "ann", "body:ann/hand_l")
	var b := l.create("plain_foot", "bob", "body:bob/foot_l")
	check(l.create("plain_hand", "ann", "body:ann/hand_l") == 0, "a full socket takes no second part")
	check(not l.move(a, "body:bob/foot_l"), "cannot move into a full socket")
	check(l.place_of(a) == "body:ann/hand_l", "a refused move changes nothing")
	check(not l.move(a, "city", "bag:bob"), "a move from the wrong place is refused")
	check(l.swap(a, b) and l.in_socket("body:ann/hand_l") == b and l.in_socket("body:bob/foot_l") == a, "swap")
	for i in 3000:
		var places := ["body:ann/hand_l", "body:bob/foot_l", "bag:ann", "city", "body:ann/foot_r"]
		l.move([a, b].pick_random(), places[_rng.randi() % 5])
	check(l.problems().is_empty(), "ledger adds up after 3000 random moves")
	var copy := PartLedger.new()
	copy.from_data(JSON.parse_string(JSON.stringify(l.to_data())))
	check(copy.problems().is_empty() and copy.place_of(a) == l.place_of(a) and copy.kind_of(b) == "plain_foot", "save and load")


func _test_bodies() -> void:
	var l := PartLedger.new()
	var body := Body.new("ann", l)
	body.grow()
	check(body.missing().is_empty() and is_equal_approx(body.original_share(), 1.0), "a new body is complete")
	check(body.movement() == "walk" and body.can("two_hands") and body.can("speak"), "a new body works")
	var sockets: Array = Body.SOCKETS.keys()
	for round_ in 1500:                                       # random missing parts, always a way to move
		for s: StringName in sockets:
			if _rng.randf() < 0.45:
				body.lose(s, "city")
		check(["walk", "hop", "crawl", "roll"].has(body.movement()) and body.pace() > 0.2, "can always move")
		var loose := l.parts_at("city")
		for id in loose:                                       # anything goes anywhere
			for s: StringName in sockets:
				if body.part_in(s) == 0:
					check(body.attach(id, s, ["sewn", "tape", "gum", "fork", "staples"].pick_random(), _rng.randf()), "any part fits any socket")
					break
	check(l.problems().is_empty() and l.parts_at("").size() == sockets.size(), "no part was lost or copied")
	var b2 := Body.new("bob", l)
	b2.grow({"hand_l": "dealer_hand", "tongue": "judge_tongue"})
	check(b2.has_kind("dealer_hand") and b2.stat("steady") > 1.9, "special parts give stats")
	b2.lose(&"arm_l", "city")
	check(b2.quality(&"hand_l") == 0.0 and not b2.can("two_hands"), "no arm, no use of the hand")
	b2.lose(&"foot_r", "city")
	var foot: int = l.parts_at("city").filter(func(i: int) -> bool: return l.kind_of(i) == "plain_foot")[0]
	b2.lose(&"hand_r", "city")
	b2.attach(foot, &"hand_r")
	check(b2.quality(&"hand_r") > 0.2 and b2.quality(&"hand_r") < 0.6, "a foot works as a hand, badly")
	b2.attach(l.parts_at("city")[0], &"foot_r", "gum", 0.0)
	var fell := 0
	for i in 60:
		fell += b2.sneeze(1.0, _rng.randf, "city").size()
	check(fell > 0 and l.problems().is_empty(), "a sneeze shakes off badly fixed parts")


func _test_sewing() -> void:
	var good: Array[Vector2] = []
	var bad: Array[Vector2] = []
	for i in 9:
		good.append(Vector2((i + 0.5) / 9.0, 0.03))
		bad.append(Vector2(0.1 + i * 0.01, 0.7))
	check(Sewing.neatness(good) > 0.85, "good stitches score high")
	check(Sewing.neatness(bad) < 0.1, "bad stitches score low")
	check(Sewing.neatness([] as Array[Vector2]) == 0.0, "no stitches, no hold")


func _hand(text: String) -> Array[int]:
	var out: Array[int] = []
	for t in text.split(" "):
		out.append("23456789TBWSA".find(t[0]) + 13 * "hlkt".find(t[1]))
	return out


func _test_cards() -> void:
	var ladder := ["2h 4l 6k 8t Bh", "2h 2l 6k 8t Bh", "2h 2l 6k 6t Bh", "2h 2l 2k 8t Bh", "Ah 2l 3k 4t 5h", "2h 3l 4k 5t 6h", "2h 4h 6h 8h Bh", "2h 2l 2k 8t 8h", "2h 2l 2k 2t 8h", "2h 3h 4h 5h 6h", "Th Bh Wh Sh Ah"]
	for i in range(1, ladder.size()):
		check(Cards.score(_hand(ladder[i])) > Cards.score(_hand(ladder[i - 1])), "%s beats %s" % [ladder[i], ladder[i - 1]])
	check(Cards.score(_hand("Ah Al 3k 4t 5h")) > Cards.score(_hand("Sh Sl Ak Wt Bh")), "aces beat surgeons")
	check(Cards.score(_hand("Ah 9l 3k 4t 5h")) > Cards.score(_hand("Ah 8l 7k 4t 5h")), "kickers count")
	check(Cards.score(_hand("Ah 9l 3k 4t 5h")) == Cards.score(_hand("Al 9h 3t 4k 5l")), "suits do not break ties")


## The odds on screen must match what really happens.
func _test_odds() -> void:
	for i in 3:
		var deck := range(52)
		deck.shuffle()
		var mine: Array[int] = [deck[0], deck[1], deck[2]]
		var slab: Array[int] = [deck[3], deck[4]]
		var exact := Cards.odds(mine, slab, 1, _rng, 0)
		var played := Cards.odds(mine, slab, 1, _rng, 6000)
		check(absf(exact - played) < 0.03, "exact %.3f and played %.3f odds agree" % [exact, played])


func _test_poker() -> void:
	var tells_guilty := [0, 0]
	var tells_honest := [0, 0]
	var wins: Dictionary = {}
	for g in 700:
		var l := PartLedger.new()
		var bodies: Dictionary = {}
		var minds: Dictionary = {}
		var count := 2 + g % 5
		for i in count:
			var who := "p%d" % i
			var b := Body.new(who, l)
			b.grow({"eye_l": "gambler_eye"} if i == 0 else {})
			for s: StringName in Body.SOCKETS:                  # some arrive half gone
				if g % 3 == 0 and _rng.randf() < 0.5 and s != &"head":
					b.lose(s, "city")
			bodies[who] = b
			minds[who] = PokerMind.new(who, {"cheat": 0.3, "bluff": 0.4, "brave": 0.2 + 0.15 * i}, g * 10 + i + 1)
		var before := l.parts_at("").size()
		var game := FleshPoker.new(l, "t", bodies, g + 1)
		var steps := 0
		var refused := 0
		var antes: Dictionary = {}
		game.happened.connect(func(e: Dictionary) -> void:
			if e.get("ante", false):
				antes[e["who"]] = antes.get(e["who"], 0) + 1)
		while game.phase != FleshPoker.Phase.DONE and steps < 400:
			steps += 1
			var who := game.whose_turn()
			check(not game.players[who]["folded"], "a folded player never has the turn")
			var view := game.view_for("p0")
			for other: String in view["people"]:
				if other != "p0" and game.phase != FleshPoker.Phase.DONE:
					check((view["people"][other]["cards"] as Array).is_empty(), "nobody sees hidden cards")
			if _rng.randf() < 0.01:
				game.set_away(who, true)
				continue
			if _rng.randf() < 0.02:
				game.act(game.order[_rng.randi() % count], {"do": "accuse", "who": game.order[_rng.randi() % count]})
				continue
			if g % 4 == 1:                                        # nonsense input must never break the table
				game.act(game.order[_rng.randi() % count], {"do": ["bet", "check", "fold", "swap", "dance", ""][_rng.randi() % 6], "sockets": [Body.SOCKETS.keys()[_rng.randi() % 27], "elbow"].slice(0, 1 + _rng.randi() % 2), "card": _rng.randi_range(-2, 5)})
				if game.phase == FleshPoker.Phase.DONE or game.whose_turn() != who:
					continue
			var mind: PokerMind = minds[who]
			var action := mind.decide(game)
			if action.is_empty():
				continue
			var told := mind.shows_tell(game)
			var pile: Array = tells_guilty if mind.bluffing or game.players[who]["cheated"] else tells_honest
			pile[0] += int(told)
			pile[1] += 1
			var problem := game.act(who, action)
			if problem != "":
				refused += 1
				problem = game.act(who, {"do": "check"})
			if problem != "":
				problem = game.act(who, {"do": "fold"})
			if problem != "":                                    # ante with nothing cheap left
				var rest := game.can_stake(who)
				problem = game.act(who, {"do": "bet", "sockets": rest}) if not rest.is_empty() else "empty"
			if problem == "empty":
				game.set_away(who, true)
				problem = ""
			check(problem == "", "game %d: %s could not move (%s)" % [g, who, problem])
		check(game.phase == FleshPoker.Phase.DONE and game.winner != "", "game %d finishes" % g)
		check(l.problems().is_empty(), "game %d: every part is in one place" % g)
		check(l.parts_at("").size() == before, "game %d: no part vanished or doubled" % g)
		check(refused <= 1 or g % 3 == 0, "game %d: opponents make legal moves (%d refused)" % [g, refused])
		check(steps < 40 * count, "game %d: does not drag on (%d steps)" % [g, steps])
		for who: String in antes:
			check(antes[who] == 1, "game %d: %s paid the ante %d times" % [g, who, antes[who]])
		check(l.parts_at("table:").is_empty(), "game %d: nothing left on the table" % g)
		for who: String in bodies:
			check((bodies[who] as Body).part_in(&"head") != 0 or g % 3 == 0, "game %d: %s kept their head" % [g, who])
		wins[game.winner] = wins.get(game.winner, 0) + 1
	var guilty := float(tells_guilty[0]) / maxi(tells_guilty[1], 1)
	var honest := float(tells_honest[0]) / maxi(tells_honest[1], 1)
	print("wins ", wins, "  tells: guilty %.2f of %d, honest %.2f of %d" % [guilty, tells_guilty[1], honest, tells_honest[1]])
	check(guilty > honest * 3.0, "tells are worth watching for")
