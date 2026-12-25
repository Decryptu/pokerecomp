class_name Gen4HeartGoldStorageGrid
extends RefCounted

## Where the pen presses and where the hand goes on Johto's box screen (`unk_02019BA4.c`), in each of
## its eleven arrangements. Pen and buttons take turns: after a touch the hand is away, and the first
## button only brings it back.

enum Layout { DEPOSIT, DEPOSIT_LIST, WITHDRAW, MOVE, LIST, PARTY, ITEMS, ITEM_PARTY, MARKS, BOXES, WALLPAPERS }
enum { NOTHING = -1, CANCEL = -2, MOVED = -3, WOKEN = -4 } ## What [method step] answers besides a place.
enum Part { NONE, BOX, PARTY, HEADER, TURN, SEE_PARTY, SEE_LIST, BACK, MENU, CLOSE, BOXES, DO, MARK, PAPER, CHANGE }
const PARTS: Array[Array] = [ ## By layout, the first place of each part.
	[[0, Part.PARTY], [6, Part.BACK], [7, Part.MENU], [11, Part.CLOSE]],
	[[0, Part.BOXES], [6, Part.TURN], [8, Part.DO], [9, Part.CLOSE]],
	[[0, Part.BOX], [30, Part.HEADER], [31, Part.TURN], [33, Part.BACK], [34, Part.MENU], [38, Part.CLOSE]],
	[[0, Part.BOX], [30, Part.HEADER], [31, Part.TURN], [33, Part.SEE_PARTY], [34, Part.SEE_LIST], [35, Part.BACK], [36, Part.MENU], [41, Part.CLOSE]],
	[[0, Part.BOX], [30, Part.PARTY], [36, Part.BACK], [37, Part.BOXES], [43, Part.TURN], [45, Part.CHANGE]],
	[[0, Part.PARTY], [6, Part.SEE_LIST], [7, Part.BACK], [8, Part.MENU], [13, Part.CLOSE]],
	[[0, Part.BOX], [30, Part.HEADER], [31, Part.TURN], [33, Part.SEE_PARTY], [34, Part.SEE_LIST], [35, Part.BACK], [36, Part.MENU], [37, Part.CLOSE]],
	[[0, Part.PARTY], [6, Part.SEE_LIST], [7, Part.BACK], [8, Part.MENU], [9, Part.CLOSE]],
	[[0, Part.MARK], [6, Part.DO], [7, Part.CLOSE]],
	[[0, Part.BOXES], [6, Part.TURN], [8, Part.DO], [9, Part.MENU], [11, Part.CLOSE]],
	[[0, Part.PAPER], [4, Part.TURN], [6, Part.DO], [7, Part.CLOSE]],
]
const WAYS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const WAKING: Array[int] = [PokeButton.A, PokeButton.B, PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const TABLE: StringName = &"table/storage_grids"
const BASE: int = 0x021F8614 ## Where [constant TABLE] stands in memory, for the addresses in it.
const INDEX: int = 0x4FC
const INDEX_ROW: int = 12
const AREA_ROW: int = 4
const SPOT_ROW: int = 8
const END: int = 0xFF
const RETURNS: int = 0x80 ## On a neighbour's number: the hand goes back to where it came from, if that is known.

var layout: Layout
var at: int = 0
var awake: bool = true ## Whether the buttons have the turn.
var areas: Array[Rect2i] = []
var spots: Array[Vector2i] = []
var ways: Array[PackedByteArray] = [] ## The neighbours of each place in the order of [constant WAYS].
var off: Array[int] = [] ## Places that cannot be reached for now.
var _table: PackedByteArray
var _back: int = NOTHING


func _init(table: PackedByteArray) -> void:
	_table = table


func lay_out(which: Layout, first: int = 0) -> void:
	layout = which
	areas = []
	spots = []
	ways = []
	off = []
	awake = true
	var pressed: int = _table.decode_u32(INDEX + which * INDEX_ROW) - BASE
	var places: int = _table.decode_u32(INDEX + which * INDEX_ROW + 4) - BASE
	while _table[pressed] != END:
		var corner := Vector2i(_table[pressed + 2], _table[pressed])
		areas.append(Rect2i(corner, Vector2i(_table[pressed + 3], _table[pressed + 1]) - corner))
		spots.append(Vector2i(_table[places], _table[places + 1]))
		ways.append(_table.slice(places + 4, places + SPOT_ROW))
		pressed += AREA_ROW
		places += SPOT_ROW
	put(first)


func put(place: int, back: int = NOTHING) -> void: ## The hand to [param place], from where it may go back to [param back].
	at = place
	_back = back


func part(place: int) -> Vector2i: ## A [enum Part], and which of its places.
	var out := Vector2i(Part.NONE, 0)
	for row: Array in PARTS[layout]:
		if place >= row[0]:
			out = Vector2i(row[1], place - int(row[0]))
	return out


func place_of(wanted: Part, number: int = 0) -> int: ## -1 for a part this layout is without.
	for row: Array in PARTS[layout]:
		if row[1] == wanted:
			return int(row[0]) + number
	return NOTHING


func touched(pad: Gen4Pad) -> int: ## The place the pen comes down on.
	for place: int in areas.size():
		if place not in off and pad.touched_in(areas[place]):
			return place
	return NOTHING


func step(pad: Gen4Pad) -> int: ## The place chosen by pen or button, or one of the answers above.
	if pad.touched:
		var pressed: int = touched(pad)
		if pressed != NOTHING:
			put(pressed)
			awake = false
		return pressed
	if not awake:
		if not WAKING.any(pad.hit):
			return NOTHING
		awake = true
		_back = NOTHING
		return WOKEN
	for way: int in WAYS.size():
		if pad.again(WAYS[way]):
			return MOVED if _move(way) else NOTHING
	if pad.hit(PokeButton.A):
		return at
	return CANCEL if pad.hit(PokeButton.B) else NOTHING


func _move(way: int) -> bool: ## `GridInputHandler_HandleDpad`
	var next: int = ways[at][way]
	if next & RETURNS != 0:
		next = _back if _back != NOTHING else next ^ RETURNS
	var skipped: bool = false
	while next in off:
		skipped = true
		var beyond: int = ways[next][way] & ~RETURNS
		if beyond == next or beyond == at:
			return false
		next = beyond
	if next == at:
		return false
	put(next, at if ways[next][way ^ 1] & RETURNS != 0 and not skipped else NOTHING)
	return true
