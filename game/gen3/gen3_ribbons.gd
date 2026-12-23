class_name Gen3Ribbons
extends RefCounted # A Pokémon's ribbons as the PokéNav lays them out: up to three rows of nine it won, then a row of gifts, and the one that is chosen.

const NAMES: Array[String] = ["champion", "cool", "beauty", "cute", "smart", "tough", "winning", "victory", "artist", "effort", "marine", "land", "sky", "country", "national", "earth", "world"]
const CONTESTS: Array[String] = ["cool", "beauty", "cute", "smart", "tough"] # Kept as a rank of 4, with a ribbon for each up to it.
const RANKS: int = 4
const FIRST_GIFT: int = 25
const ROW: int = 9
const GIFT_ROW: int = 3

var won: Array[int] = [] # Ribbon numbers, from the champion's 0,
var gifts: Array[int] = [] # and from [constant FIRST_GIFT].
var position: int = 0 # Rows of [constant ROW], the gifts on [constant GIFT_ROW].


func _init(mon: Dictionary) -> void: # `GetMonRibbons`.
	var number: int = 0
	for name: String in NAMES:
		var most: int = RANKS if name in CONTESTS else 1
		for rank: int in clampi(int(mon.get("ribbons", {}).get(name, 0)), 0, most):
			(gifts if number >= FIRST_GIFT else won).append(number + rank)
		number += most
	position = GIFT_ROW * ROW if won.is_empty() else 0


func at(cell: int) -> int: # The ribbon at [param cell], or -1.
	var row: Array[int] = gifts if cell >= GIFT_ROW * ROW else won
	var index: int = cell - GIFT_ROW * ROW if cell >= GIFT_ROW * ROW else cell
	return row[index] if index >= 0 and index < row.size() else -1


func cells() -> Array[int]: # Every taken place.
	var out: Array[int] = []
	out.assign(range(won.size()) + range(GIFT_ROW * ROW, GIFT_ROW * ROW + gifts.size()))
	return out


func move(way: Vector2i) -> bool: # `TrySelectRibbonUp` and the rest: whether another is chosen. A shorter row gives its last.
	var to: int = position
	if way.x != 0:
		var column: int = position % ROW + way.x
		to = position + way.x if column >= 0 and column < ROW and at(position + way.x) >= 0 else position
	else:
		var row: int = position / ROW + way.y
		while row >= 0 and row <= GIFT_ROW and at(row * ROW) < 0:
			row += way.y
		if row >= 0 and row <= GIFT_ROW:
			to = row * ROW + position % ROW
			while at(to) < 0:
				to -= 1
	var moved: bool = to != position
	position = to
	return moved
