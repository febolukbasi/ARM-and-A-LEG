class_name PokerMind
extends RefCounted
## How somebody plays Flesh Poker. Only uses what they could really know. Tells are honest: they show more often
## when the person is bluffing or cheating, so watching people pays off.

const DEFAULT: Dictionary = {"bluff": 0.15, "brave": 0.5, "cheat": 0.05, "leaky": 0.6}

var who: String
var habits: Dictionary
var rng := RandomNumberGenerator.new()
var bluffing := false


func _init(name_: String, in_habits: Dictionary, seed_value := 0) -> void:
	who = name_
	habits = DEFAULT.duplicate()
	habits.merge(in_habits, true)
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()


## Returns an action for FleshPoker.act().
func decide(game: FleshPoker) -> Dictionary:
	var me: Dictionary = game.players[who]
	var options := game.can_stake(who)
	if game.phase == FleshPoker.Phase.ANTE:
		return {"do": "bet", "sockets": _worth_at_least(game, options, FleshPoker.ANTE_MIN + rng.randi_range(0, 8))}
	if me["tricks"] > 0 and game.phase == FleshPoker.Phase.FIRST and rng.randf() < float(habits["cheat"]) and game.act(who, {"do": "swap", "card": _worst(me["cards"])}) == "" and (me["folded"] or game.phase == FleshPoker.Phase.DONE):
		return {}
	var rivals := game.active().size() - 1
	var p := Cards.odds(me["cards"], game.slab, rivals, rng, 160)
	var fair := 1.0 / (rivals + 1)
	var owed := game.to_call(who)
	var brave := float(habits["brave"])
	if owed == 0:
		bluffing = p < fair and rng.randf() < float(habits["bluff"])
		if (p > fair + 0.18 - 0.1 * brave or bluffing) and game.raises < FleshPoker.MAX_RAISES and not options.is_empty():
			return {"do": "bet", "sockets": _worth_at_least(game, options, int(8 + 16 * (p if not bluffing else 0.6) * rng.randf_range(0.6, 1.3)))}
		return {"do": "check"}
	var bettor := _who_raised(game)
	var against := 0.0
	if bettor != "":                                                         # what can be read in the person who bet
		against = -0.14 * float(game.reads.get(bettor, 0))
		var them: Body = game.players[bettor]["body"]
		if them.has_kind("gold_teeth"):                                        # that smile
			against -= 0.07
		if them.has_kind("auctioneer_jaw"):                                    # going once, going what?
			against += rng.randf_range(-0.22, 0.22)
	var price := float(owed) / maxf(owed + game.pot_value(), 1.0)
	if p + against + 0.12 * (brave - 0.5) < price * 0.9 and not (bluffing and rng.randf() < 0.5):
		return {"do": "fold"}
	if options.is_empty():
		return {"do": "check"}
	var more := 0
	if p > 0.72 and game.raises < FleshPoker.MAX_RAISES and rng.randf() < 0.35 + 0.4 * brave:
		more = rng.randi_range(6, 18)
	return {"do": "bet", "sockets": _worth_at_least(game, options, owed + more)}


func _who_raised(game: FleshPoker) -> String:
	for other in game.active():
		if other != who and game.players[other]["staked"] == game.bet:
			return other
	return ""


## True when their tell shows. Bluffers and cheats leak it often, honest players now and then.
func shows_tell(game: FleshPoker) -> bool:
	var guilty: bool = bluffing or game.players[who]["cheated"]
	return rng.randf() < (float(habits["leaky"]) if guilty else 0.10)


func _worst(cards: Array[int]) -> int:
	var worst := 0
	for i in 3:
		if Cards.rank(cards[i]) < Cards.rank(cards[worst]):
			worst = i
	return worst


## Parts worth at least this much together, without wasting value or giving up both hands early.
func _worth_at_least(game: FleshPoker, options: Array[StringName], need: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var single := &""
	var best := 9999
	for s in options:
		var v := game.worth(who, s) + (8 if String(s).begins_with("hand") or String(s).begins_with("arm") else 0)
		if game.worth(who, s) >= need and v < best:
			best = v
			single = s
	if single != &"" and rng.randf() < 0.8:
		return [single]
	var sum := 0
	var left := options.duplicate()
	left.reverse()
	for s: StringName in left:
		if sum >= need:
			break
		if Body.CARRIED_BY.has(s) and out.has(Body.CARRIED_BY[s]):
			continue
		if (s == &"arm_l" and out.has(&"hand_l")) or (s == &"arm_r" and out.has(&"hand_r")) or (s == &"leg_l" and out.has(&"foot_l")) or (s == &"leg_r" and out.has(&"foot_r")):
			continue
		out.append(s)
		sum += game.worth(who, s)
	return out
