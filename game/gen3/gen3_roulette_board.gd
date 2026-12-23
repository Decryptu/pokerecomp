class_name Gen3RouletteBoard
extends RefCounted # The roulette's table: what may be bet on, what that pays, and which squares the round's balls have taken.

const BALLS: int = 6
const SLOTS: int = 12
const ROW: int = 5 # A selection is `row + column`: 1 to 4 are whole columns, and 5, 10 and 15 whole rows.
const LAST_ROW: int = 15
const LAST_COLUMN: int = 4
const COLORS: int = 3
const PAYS: Array[int] = [0, 3, 4, 6, 12]
const SQUARE_PAY: int = 4
const JACKPOT: int = 12
const SPECIAL_RATE: int = 0x80 # In VAR_0x8004, beside the table's number.
const MOVES: Array[int] = [-ROW, ROW, -1, 1]
const FRIENDS: Dictionary = {285: 1, 276: 2} # Shroomish and Taillow in the party (`partySpeciesFlags`).
const MORNING: int = 4
const SELECTION_BYTES: int = 20
const SLOT_BYTES: int = 8
const TABLE_BYTES: int = 32
const RATES: Dictionary = { # Where each lies in a `struct RouletteTable`.
	"mon_start": 8, "mon_drop": 10, "mon_slowdown": 12, "bird_delay": 16, "bird_right": 18, "bird_left": 20, "ball_speed": 24, "distance": 26,
}

var table: int
var wager: int
var wide: int # `randDistanceHigh`, whose lower value brings each throw closer to the last.
var narrow: int
var wheel_step: int
var wheel_delay: int
var rates: Dictionary = {}
var drift: float # `var1C`, a stuck ball's speed.
var hour: int = 12
var friends: int = 0
var bet: int = 0
var hits: int = 0
var landed: Array[int] = []
var by_column: Array[int] = []
var by_row: Array[int] = []
var _selections: PackedByteArray
var _slots: PackedByteArray


func _init(assets: Gen3Assets, choice: int) -> void: # [param choice] is VAR_0x8004's.
	_selections = assets.bytes("squares")
	_slots = assets.bytes("slots")
	table = choice & 1
	wager = wager_of(assets, choice)
	var row: PackedByteArray = assets.bytes("tables").slice(table * TABLE_BYTES, (table + 1) * TABLE_BYTES)
	wide = row[1]
	narrow = row[2]
	wheel_step = row[3]
	wheel_delay = row[4]
	for name: String in RATES:
		rates[name] = row.decode_u16(RATES[name])
	drift = row.decode_float(28)
	clear()


static func wager_of(assets: Gen3Assets, choice: int) -> int: # `sTableMinBets[GET_MIN_BET_ID(choice)]`.
	return assets.bytes("wagers")[(choice & 1) + (2 if choice & SPECIAL_RATE != 0 else 0)]


static func friends_in(party: Array) -> int:
	var out: int = 0
	for mon: Dictionary in party:
		if not bool(mon.get("egg", false)):
			out |= int(FRIENDS.get(int(mon["species"]), 0))
	return out


func clear() -> void: # `ResetHits`.
	hits = 0
	landed = []
	by_column = [0, 0, 0, 0]
	by_row = [0, 0, 0]


func cell(selection: int) -> Vector2i: # Its highlight's first cell on the grid's layer.
	return Vector2i(_selections[selection * SELECTION_BYTES + 3], _selections[selection * SELECTION_BYTES + 4])


func highlight(selection: int) -> int:
	return _selections[selection * SELECTION_BYTES + 6]


func slot_of(selection: int) -> int:
	return _selections[selection * SELECTION_BYTES]


func flag(selection: int) -> int:
	return _selections.decode_u32(selection * SELECTION_BYTES + 8)


func covers(selection: int) -> int: # `inSelectionFlags`.
	return _selections.decode_u32(selection * SELECTION_BYTES + 12)


func flashes(selection: int) -> int:
	return _selections.decode_u16(selection * SELECTION_BYTES + 16)


func taken(selection: int) -> bool:
	return hits & flag(selection) != 0


func slot_square(slot: int) -> int:
	return _slots[slot * SLOT_BYTES + 2]


func slot_flag(slot: int) -> int:
	return _slots.decode_u32(slot * SLOT_BYTES + 4)


func record(slot: int) -> int: # `RecordHit`: the square that slot stands for; a full column or row is hit as a whole.
	var hit: int = slot_flag(slot)
	hits |= hit
	landed.append(slot_square(slot))
	for column: int in by_column.size():
		by_column[column] = _count(hit, column + 1, by_column[column], COLORS)
	for row: int in by_row.size():
		by_row[row] = _count(hit, (row + 1) * ROW, by_row[row], LAST_COLUMN)
	return landed[-1]


func _count(hit: int, selection: int, before: int, whole: int) -> int:
	var now: int = before + int(hit & covers(selection) != 0)
	if now >= whole:
		hits |= covers(selection)
	return now


func wins(square: int) -> bool: # `IsHitInBetSelection`.
	return covers(bet) & flag(square) != 0


func pay_row(selection: int) -> int: # `GetMultiplierAnimId`: the fewer squares are left to hit, the more they pay.
	if selection == 0:
		return 0
	if selection <= LAST_COLUMN:
		return 0 if by_column[selection - 1] >= COLORS else by_column[selection - 1] + 2
	if selection % ROW == 0:
		return 0 if by_row[selection / ROW - 1] >= LAST_COLUMN else by_row[selection / ROW - 1] + 1
	return 0 if taken(selection) else SQUARE_PAY


func pays(selection: int) -> int:
	return PAYS[pay_row(selection)]


func first_empty() -> int: # `Task_SelectFirstEmptySquare`; six balls cannot fill two rows.
	var row: int = ROW * 2 if taken(ROW) else ROW
	for column: int in range(1, LAST_COLUMN):
		if not taken(row + column):
			return row + column
	return row + LAST_COLUMN


static func moved(selection: int, direction: int) -> int: # `CanMoveSelectionInDir`; up, down, left and right wrap in their own column or row.
	var first: int = selection % ROW if direction < 2 else selection / ROW * ROW
	var last: int = first + (LAST_ROW if direction < 2 else LAST_COLUMN)
	if first == 0:
		first = ROW if direction < 2 else 1
	var to: int = selection + MOVES[direction]
	if to < first:
		to = last
	return first if to > last else to


func spread(thrown: int, draw: int) -> int: # `GetRandomForBallTravelDistance`: how many distances [param draw] chooses among.
	var early: bool = hour >= MORNING and hour < (11 if friends == 3 else 10)
	match friends:
		0: return _spread_alone(thrown, draw, early)
		3:
			if early:
				return narrow / 2 if thrown < BALLS or draw & 1 != 0 else 1
			return narrow / (4 if draw & 1 != 0 and thrown > BALLS else 2)
	if early:
		return narrow / 2 if thrown < BALLS * 2 or draw & 1 != 0 else 1
	return narrow / 2 if draw & 3 == 0 else narrow


func _spread_alone(thrown: int, draw: int, early: bool) -> int:
	var late: bool = thrown > BALLS * 2
	if early:
		return 1 if draw & 3 == 0 else narrow / 2
	if draw & 3 == 0:
		return narrow / 2 if late else narrow
	if draw & 0x8000 != 0:
		return narrow if late else wide
	return wide * 2
