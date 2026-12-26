class_name Gen4VoltorbFlip
extends RefCounted

## Voltorb Flip's rules (`voltorb_flip_game.c`): 25 cards face down hide numbers and Voltorb. Every number turned over
## multiplies the coins, a Voltorb takes them, and the board is cleared once no two or three is left. How a round went
## decides the level of the next.

enum Card { NONE, ONE, TWO, THREE, VOLTORB }
enum Outcome { NONE, QUIT, WON, LOST }
enum Line { ROWS, COLUMNS }
const SIDE: int = 5
const CARDS: int = SIDE * SIDE
const LEVELS: int = 8
const MOST_COINS: int = 50000 ## What a board can be worth as well.
const TABLE: StringName = &"table/voltorb_flip" ## `sBoardConfigs`, then `sBoardIdDistribution`.
const BOARDS: int = 80
const BOARD_SIZE: int = 4
const BOARDS_A_LEVEL: int = 10
const KEPT: int = 5 ## Rounds that are remembered.
const LONG_ROUND: int = 8 ## Cards in each of them that lead straight to the last level,
const FROM_LEVEL: int = 5 ## from this one on.
const DEALS: int = 1000 ## Before a board that gives too much away is played after all.
const MISSES: int = 100
const TENSE: int = 75 ## Voltorb in a hundred of a line's hidden cards.

var cards := PackedByteArray()
var flipped := PackedByteArray()
var marks := PackedByteArray() ## A bit for each of the four marks of the memo: Voltorb, one, two and three.
var sums: Array[PackedInt32Array] = [] ## Of a [enum Line]'s five numbers.
var voltorbs: Array[PackedInt32Array] = []
var level: int = 1
var payout: int = 0
var most: int = 1 ## What the board is worth with all its numbers turned over.
var outcome: Outcome = Outcome.NONE
var _table: PackedByteArray
var _board: int = 0
var _flips: int = 0
var _rounds: Array[Dictionary] = [] ## The last one last.


func _init(table: PackedByteArray) -> void:
	_table = table
	for index: int in KEPT:
		_rounds.append({"outcome": Outcome.NONE, "flips": 0, "board": 0, "level": 0})
	_empty()


func _empty() -> void:
	for list: PackedByteArray in [cards, flipped, marks]:
		list.resize(CARDS)
		list.fill(0)
	sums = _tally(worth)
	voltorbs = _tally(worth)
	payout = 0
	outcome = Outcome.NONE
	_flips = 0


static func worth(card: int) -> int:
	return card if card <= Card.THREE else 0


static func line(card: int, which: Line) -> int:
	return card / SIDE if which == Line.ROWS else card % SIDE


# --- A round ---------------------------------------------------------------------------------------------------

func deal(random: Gen3Random) -> void:
	level = next_level()
	var drawn: int = random.next() % 100
	var chances: int = BOARDS * BOARD_SIZE + (LEVELS - level) * BOARDS
	_board = 0
	while _board < BOARDS - 1 and drawn >= _table[chances + _board]:
		_board += 1
	for attempt: int in DEALS:
		cards.fill(Card.ONE)
		for hidden: int in 3:
			_hide([Card.VOLTORB, Card.TWO, Card.THREE][hidden], _table[_board * BOARD_SIZE + hidden], random)
		voltorbs = _tally(func(card: int) -> int: return int(card == Card.VOLTORB))
		if _fair():
			break
	sums = _tally(worth)
	most = 1
	for card: int in cards:
		most = mini(most * maxi(worth(card), 1), MOST_COINS)


func _hide(card: Card, count: int, random: Gen3Random) -> void:
	var misses: int = 0
	while count > 0 and misses < MISSES:
		var at: int = random.next() % CARDS
		if cards[at] == Card.ONE:
			cards[at] = card
			count -= 1
		else:
			misses += 1


func _fair() -> bool: ## Whether few enough of the twos and threes share a line with no Voltorb.
	var free: Array[PackedInt32Array] = [PackedInt32Array([0, 0, 0, 0, 0]), PackedInt32Array([0, 0, 0, 0, 0])]
	var total: int = 0
	for card: int in CARDS:
		if worth(cards[card]) > 1 and (voltorbs[Line.ROWS][card / SIDE] == 0 or voltorbs[Line.COLUMNS][card % SIDE] == 0):
			free[Line.ROWS][card / SIDE] += 1
			free[Line.COLUMNS][card % SIDE] += 1
			total += 1
	var limits: int = _table[_board * BOARD_SIZE + 3]
	for index: int in SIDE:
		if maxi(free[Line.ROWS][index], free[Line.COLUMNS][index]) >= limits & 15:
			return false
	return total < limits >> 4


func _tally(value: Callable) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = [PackedInt32Array([0, 0, 0, 0, 0]), PackedInt32Array([0, 0, 0, 0, 0])]
	for card: int in CARDS:
		out[Line.ROWS][card / SIDE] += int(value.call(cards[card]))
		out[Line.COLUMNS][card % SIDE] += int(value.call(cards[card]))
	return out


func flip(card: int) -> void:
	flipped[card] = 1
	marks[card] = 0
	var number: int = worth(cards[card])
	if number > 0:
		_flips += 1
		payout = mini(maxi(payout, 1) * number, MOST_COINS)


func toggle(card: int, mark: int) -> bool: ## Whether [param mark] is on the card now.
	marks[card] ^= 1 << mark
	return marked(card, mark)


func marked(card: int, mark: int) -> bool:
	return marks[card] & 1 << mark != 0


func cleared() -> bool:
	return payout == most


func tense(card: int) -> bool: ## Whether the hidden cards beside this one are nearly all Voltorb.
	var out: bool = false
	for which: Line in [Line.ROWS, Line.COLUMNS]:
		var at: int = line(card, which)
		if voltorbs[which][at] == 0:
			return false
		var hidden: int = SIDE
		for other: int in CARDS:
			hidden -= int(line(other, which) == at and flipped[other] != 0)
		out = out or 100 * voltorbs[which][at] / hidden >= TENSE
	return out


# --- From one round to the next --------------------------------------------------------------------------------

func finish() -> void: ## `VoltorbFlipGameState_UpdateHistoryAndReset`
	_rounds.pop_front()
	_rounds.append({"outcome": outcome, "flips": _flips, "board": _board, "level": level})
	_empty()


func gained() -> int: ## Levels, over the last round.
	return level - int(_rounds[-1]["level"])


func next_level() -> int:
	var last: Dictionary = _rounds[-1]
	var from: int = int(last["board"]) / BOARDS_A_LEVEL + 1
	var won: bool = last["outcome"] == Outcome.WON
	if won and from >= LEVELS or from >= FROM_LEVEL and _rounds.all(_was_long):
		return LEVELS
	for goal: int in range(LEVELS - 1, 1, -1):
		if from >= goal and int(last["flips"]) >= goal or from >= goal - 1 and won:
			return goal
	return 1


static func _was_long(played: Dictionary) -> bool:
	return played["flips"] >= LONG_ROUND and played["outcome"] != Outcome.LOST
