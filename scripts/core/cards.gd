class_name Cards
extends RefCounted
## A 52-card deck for Marrow: hearts, livers, kidneys and teeth. A card is a number from 0 to 51.

const SUITS: Array[String] = ["hearts", "livers", "kidneys", "teeth"]
const RANKS: Array[String] = ["2", "3", "4", "5", "6", "7", "8", "9", "10", "Butcher", "Widow", "Surgeon", "Ace"]
const HANDS: Array[String] = ["nothing much", "a pair", "two pairs", "three of a kind", "a straight", "a flush", "a full house", "four of a kind", "a straight flush"]


static func rank(card: int) -> int:
	return card % 13


static func suit(card: int) -> int:
	return card / 13


static func card_name(card: int) -> String:
	return "%s of %s" % [RANKS[rank(card)], SUITS[suit(card)]]


static func hand_name(score: int) -> String:
	return HANDS[score >> 20]


## Bigger is better. Exactly five cards.
static func score(hand: Array[int]) -> int:
	var counts := PackedInt32Array()
	counts.resize(13)
	var flush := true
	for c in hand:
		counts[c % 13] += 1
		flush = flush and c / 13 == hand[0] / 13
	var high := 0
	var kinds := PackedInt32Array([0, 0, 0, 0, 0])
	for n: int in [4, 3, 2, 1]:
		for r in range(12, -1, -1):
			if counts[r] == n:
				kinds[n] += 1
				high = high * 13 + r
	var straight := -1
	if kinds[1] == 5:
		for r in range(12, 3, -1):
			if counts[r] and counts[r - 1] and counts[r - 2] and counts[r - 3] and counts[r - 4]:
				straight = r
		if counts[12] and counts[0] and counts[1] and counts[2] and counts[3]:
			straight = 3
	var type := 0
	if straight >= 0:
		type = 8 if flush else 4
		high = straight
	elif kinds[4]: type = 7
	elif kinds[3] and kinds[2]: type = 6
	elif flush: type = 5
	elif kinds[3]: type = 3
	elif kinds[2] == 2: type = 2
	elif kinds[2] == 1: type = 1
	return (type << 20) + high


## Chance that these cards win against some number of unknown hands. Ties count as half.
## Exact when the slab is known and there is one opponent, otherwise sampled.
static func odds(mine: Array[int], slab: Array[int], rivals: int, rng: RandomNumberGenerator, samples := 600, known: Array[int] = []) -> float:
	var deck: Array[int] = []
	for c in 52:
		if not mine.has(c) and not slab.has(c) and not known.has(c):
			deck.append(c)
	var won := 0.0
	var total := 0
	if slab.size() == 2 and rivals == 1 and samples <= 0:
		var me := score(mine + slab)
		for a in deck.size():
			for b in range(a + 1, deck.size()):
				for c in range(b + 1, deck.size()):
					var them := score([deck[a], deck[b], deck[c], slab[0], slab[1]] as Array[int])
					won += 1.0 if me > them else (0.5 if me == them else 0.0)
					total += 1
		return won / total
	var need := 2 - slab.size() + rivals * 3
	for s in maxi(samples, 1):
		for i in need:
			var j := rng.randi_range(i, deck.size() - 1)
			var t := deck[i]
			deck[i] = deck[j]
			deck[j] = t
		var board: Array[int] = slab.duplicate()
		var k := 0
		while board.size() < 2:
			board.append(deck[k])
			k += 1
		var me := score(mine + board)
		var share := 1.0
		for r in rivals:
			var them := score([deck[k], deck[k + 1], deck[k + 2], board[0], board[1]] as Array[int])
			k += 3
			if them > me:
				share = 0.0
				break
			if them == me:
				share *= 0.5
		won += share
	return won / maxi(samples, 1)
