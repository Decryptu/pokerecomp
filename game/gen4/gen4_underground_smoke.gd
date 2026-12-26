class_name Gen4UndergroundSmoke
extends RefCounted
## Smoke over the screen that the pen wipes away, thinner with every stroke (`Traps_ProcessSmoke`).

const ARCHIVE: StringName = &"ug_trap"
const TILES: int = 9
const COLOURS: int = 10
const BIG: int = 8 ## Its map; a small one is one of these:
const SMALL: Array[int] = [11, 12, 13, 14]
const LAYER: int = 2
const WIDE: int = 32
const THINNEST: int = 5 ## The last of the tiles.
const FEWEST: int = 13 ## With less than so many squares left it is gone.
const WIPED: Array[int] = [1, 2, 1, 2, 3, 2, 1, 2, 1] ## The square under the pen and those around it, row by row.

var _page: Gen4FieldPage
var _layer: Gen4Layer
var _before: Vector2i = Gen4Pad.NO_TOUCH


func _init(page: Gen4FieldPage, trap: int) -> void:
	_page = page
	page.top.colours.load(page.files, ARCHIVE, COLOURS, 0, 1)
	_layer = page.top.layer(LAYER)
	_layer.load_tiles(page.files, ARCHIVE, TILES)
	_layer.load_map(page.files, ARCHIVE, BIG if trap == Gen4UndergroundTraps.Trap.BIG_SMOKE else SMALL[page.field.below(SMALL.size())])
	page.top.set_priority(LAYER, 1)
	page.sound(&"SEQ_SE_DP_FPASA2")


## Thins the smoke of [param entries] around a square, whose tiles count up as it does. Whether there was any.
static func wipe(entries: PackedInt32Array, square: Vector2i) -> bool:
	var found: bool = false
	for index: int in WIPED.size():
		var at: Vector2i = square + Vector2i(index % 3 - 1, index / 3 - 1)
		var place: int = at.y * WIDE + at.x
		if at.x < 0 or at.x >= WIDE or place < 0 or place >= entries.size() or entries[place] == 0:
			continue
		found = true
		entries[place] += WIPED[index]
		if entries[place] > THINNEST:
			entries[place] = 0
	return found


static func stroke(from: Vector2i, to: Vector2i) -> Array[Vector2i]: ## The pixels from one place of the pen to the last before the other. `Traps_HandleSmokeTouch`
	var out: Array[Vector2i] = []
	var far: Vector2i = (to - from).abs()
	var way := Vector2i(1 if to.x > from.x else -1, 1 if to.y > from.y else -1)
	var steep: bool = far.y > far.x
	var most: int = maxi(far.x, far.y)
	var over: int = -most
	var at: Vector2i = from
	for index: int in most:
		out.append(at)
		over += 2 * mini(far.x, far.y)
		var aside: int = 0
		if over >= 0:
			over -= 2 * most
			aside = 1
		at += way * (Vector2i(aside, 1) if steep else Vector2i(1, aside))
	return out


func step(pad: Gen4Pad) -> bool:
	var before: Vector2i = _before
	_before = pad.touch
	if pad.touch == Gen4Pad.NO_TOUCH:
		return false
	if before != Gen4Pad.NO_TOUCH:
		var found: bool = false
		var entries: PackedInt32Array = _layer.entries
		for pixel: Vector2i in stroke(pad.touch, before):
			found = wipe(entries, pixel / Nds2d.TILE) or found
		_layer.put_map(entries, WIDE)
		if found and not _page.playing(&"effect"):
			_page.sound(&"SEQ_SE_DP_UG_025")
	return Array(_layer.entries).filter(func(entry: int) -> bool: return entry != 0).size() < FEWEST


func clear() -> void:
	_page.top.drop(LAYER)
