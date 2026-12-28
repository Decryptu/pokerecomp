class_name Gen5Gear
extends RefCounted
## What a player keeps of the C-Gear: whether it is theirs and on, and how they arranged it.

enum Kind { NONE, INFRARED, WIRELESS, ONLINE, GREEN }
const RECORD: String = "gear"
const ON: String = "c_gear" ## Beside the record, where the scripts ask for it.
const SKINS: int = 5
const COLUMNS: int = 9
const ROWS: int = 4
const MARKED: int = 0x80 ## The tile that shows its kind's mark.
const BEFORE: Dictionary[Kind, int] = {Kind.INFRARED: 0x40, Kind.ONLINE: 0x20, Kind.WIRELESS: 0x10} ## The one that showed it before, and will again.
const GREEN_ROWS: Array[Vector2i] = [Vector2i(0, 3), Vector2i(0, 3), Vector2i(0, 2), Vector2i(1, 2), Vector2i(1, 1)] ## First and last of a new board, by how far a column is from the middle.
const MIDDLE: Array[Kind] = [Kind.INFRARED, Kind.ONLINE, Kind.WIRELESS]
const PANELS: int = 6 ## Of the sequels, the last being the ground.
const PANEL_LOOKS: int = 6
const MARKS: Array[int] = [12, 21, 9]
const NOWHERE := Vector2i(-1, -1)

var kept: Dictionary
var on: bool:
	get:
		return bool(_extra.get(ON, false))
	set(value):
		kept["owned"] = owned or value
		_extra[ON] = value
var owned: bool:
	get:
		return bool(kept.get("owned", false)) or on
var skin: int:
	get:
		return int(kept.get("skin", 0))
	set(value):
		kept["skin"] = value % SKINS
var _extra: Dictionary


func give(switched_on: bool) -> void:
	kept["owned"] = true
	on = switched_on


func comes_on() -> bool: ## Whether it shows how it starts, which it does once each time it is switched on.
	var out: bool = on and not kept.get("shown", false)
	kept["shown"] = on
	return out


func _init(state: Gen4State) -> void:
	_extra = state.extra
	kept = _extra.get_or_add(RECORD, {})


func numbers(name: String, fresh: Array[int]) -> Array: ## One of the arrangements, as it first is if nothing was changed.
	return kept.get_or_add(name, fresh.duplicate())


func board() -> Array:
	return kept["board"] if kept.has("board") else kept.get_or_add("board", new_board())


static func new_board() -> Array:
	var out: Array = []
	for column: int in COLUMNS:
		var filled: Vector2i = GREEN_ROWS[absi(column - COLUMNS / 2)]
		for row: int in ROWS:
			var kind: Kind = Kind.GREEN if row >= filled.x and row <= filled.y and has(Vector2i(column, row)) else Kind.NONE
			out.append(MIDDLE[row] | MARKED if column == COLUMNS / 2 and row < MIDDLE.size() else kind)
	return out


static func has(cell: Vector2i) -> bool: ## Every other column has a tile less.
	return cell.x >= 0 and cell.x < COLUMNS and cell.y >= 0 and cell.y < ROWS - 1 + cell.x % 2


func at(cell: Vector2i) -> int:
	return int(board()[cell.x * ROWS + cell.y])


func kind(cell: Vector2i) -> Kind:
	return (at(cell) & 0xF) as Kind if on and has(cell) else Kind.NONE


func cells(of: Kind) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for row: int in ROWS:
		for column: int in COLUMNS:
			if has(Vector2i(column, row)) and kind(Vector2i(column, row)) == of:
				out.append(Vector2i(column, row))
	return out


func put(cell: Vector2i, new_kind: Kind) -> void: ## The mark goes to the new tile, and the one that had it is the next to have it.
	for other: Vector2i in cells(new_kind):
		_write(other, new_kind | (BEFORE.get(new_kind, 0) if at(other) & MARKED else 0))
	_write(cell, new_kind | (MARKED if BEFORE.has(new_kind) else 0))


func _write(cell: Vector2i, value: int) -> void:
	board()[cell.x * ROWS + cell.y] = value


func marked(of: Kind) -> Vector2i: ## Where the mark of a kind is; if it was painted over, it moves.
	var all: Array[Vector2i] = cells(of)
	for cell: Vector2i in all:
		if at(cell) & MARKED:
			return cell
	if all.is_empty():
		return NOWHERE
	var before: Array[Vector2i] = all.filter(func(cell: Vector2i) -> bool: return at(cell) & int(BEFORE[of]) != 0)
	var next: Vector2i = all[0] if before.is_empty() else before[-1]
	_write(next, of | MARKED)
	return next
