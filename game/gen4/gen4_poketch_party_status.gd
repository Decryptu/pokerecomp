class_name Gen4PoketchPartyStatus
extends Gen4PoketchApp
## `party_status`: the party's icons with their health and what they hold; one that can fight cries and bounces
## under the pen, and a touch beside them all reads the party again.

const PLACES: Array[Vector2i] = [Vector2i(64, 36), Vector2i(160, 36), Vector2i(64, 84), Vector2i(160, 84), Vector2i(64, 132), Vector2i(160, 132)]
const BARS: Array[Vector2i] = [Vector2i(4, 8), Vector2i(16, 8), Vector2i(4, 14), Vector2i(16, 14), Vector2i(4, 20), Vector2i(16, 20)] ## Tiles.
const BAR := Vector2i(8, 1)
const BAR_PIXELS: int = 64
const BORDERS: Array[int] = [1, 2, 6] ## Tiles of a corner, the edge above and the edge at the left.
const EMPTY: int = 5
const FULL: int = 15 ## A colour, which a Pokémon that cannot fight or is unwell has all over.
const HELD := Vector2i(28, 21)
const STILL: int = 4
const UNWELL_ROW: int = 1
const FIRST_ROW: int = 2
const REACH := Rect2i(-16, -8, 32, 32) ## Around an icon's middle, for the pen.
const BOUNCE: int = 2
const WELL: Array[int] = [1, 8] ## Steps between two bounces and how many there are at least.
const UNWELL: Array[int] = [2, 4]

var _mons: Array[Dictionary] = [] ## `{icon, hp, unwell, egg, species, form}` as they were read.
var _slot: int = -1 ## Who bounces.
var _wait: int = 0
var _done: int = 0
var _side: int = BOUNCE


func open() -> void:
	surface.sprite_colours.put(row_of(FULL), UNWELL_ROW * Gen4Palette.ROW)
	colour_icons(FIRST_ROW)
	_read()


func _read() -> void:
	clear_sprites()
	surface.drop(FRONT)
	var back: Gen4Layer = surface.layer(FRONT)
	back.load_tiles(files, Gen4Poketch.ARCHIVE, 106)
	back.fill(TILES, EMPTY)
	var items: Gen4Cells = cells(109, 107, 108)
	_mons.clear()
	for slot: int in state.party.size():
		var mon: Dictionary = state.party[slot]
		var item: int = int(mon.item)
		if item != 0:
			add(items, int(Gen4Bag.pocket_of(watch.data, item) == Gen4Bag.Pocket.MAIL), PLACES[slot] + HELD)
		var one: Dictionary = {"hp": int(mon.hp), "unwell": int(mon.status) != 0, "egg": bool(mon.egg), "species": int(mon.species), "form": int(mon.form)}
		one.icon = icon(one.species, one.form, one.egg, STILL, PLACES[slot], 1, FIRST_ROW)
		if one.hp == 0 or one.unwell:
			one.icon.row = UNWELL_ROW
		_mons.append(one)
		_draw_bar(back, slot, filled(one.hp, Gen4Mon.max_hp(mon)))


func _draw_bar(back: Gen4Layer, slot: int, pixels: int) -> void:
	var at: Vector2i = BARS[slot]
	for below: bool in [false, true]:
		var y: int = at.y + 1 if below else at.y - 1
		var turned: int = int(below) * Nds2d.FLIP_Y
		back.fill(Rect2i(at.x - 1, y, 1, 1), BORDERS[0] | turned)
		back.fill(Rect2i(at.x, y, BAR.x, 1), BORDERS[1] | turned)
		back.fill(Rect2i(at.x + BAR.x, y, 1, 1), BORDERS[0] | turned | Nds2d.FLIP_X)
	back.fill(Rect2i(at.x - 1, at.y, 1, 1), BORDERS[2])
	back.fill(Rect2i(at.x + BAR.x, at.y, 1, 1), BORDERS[2] | Nds2d.FLIP_X)
	text_box(Rect2i(at, BAR)).fill_rect(Rect2i(0, 0, pixels, Nds2d.TILE), FULL)


static func filled(hp: int, most: int) -> int: ## `GetHealthbarFillAmount`: pixels, two by two; neither empty nor full unless it is.
	if hp == 0 or hp == most:
		return BAR_PIXELS if hp > 0 else 0
	return clampi(((hp << 12) / most * (BAR_PIXELS / 2)) >> 12, 1, BAR_PIXELS / 2 - 1) * 2


func step() -> void:
	var pen: Vector2i = held()
	var under: int = _at(pen)
	var tap: bool = tapped() != Gen4Pad.NO_TOUCH
	if tap and under < 0:
		_read()
		sound(PUSHED)
	if _slot >= 0:
		_bounce(under)
	elif tap and under >= 0 and _mons[under].hp > 0 and not _mons[under].egg:
		_slot = under
		_wait = 0
		_done = 0
		_side = BOUNCE
		cry(_mons[under].species, _mons[under].form)


func _at(pen: Vector2i) -> int:
	for slot: int in _mons.size():
		if pen != Gen4Pad.NO_TOUCH and Rect2i(PLACES[slot] + REACH.position, REACH.size).has_point(pen):
			return slot
	return -1


func _bounce(under: int) -> void: ## `Task_HandleMonIconBounce`
	var how: Array[int] = UNWELL if _mons[_slot].unwell else WELL
	if _done == how[1] and under != _slot:
		_mons[_slot].icon.position = Vector2(PLACES[_slot])
		_slot = -1
	elif _wait > 0:
		_wait -= 1
	else:
		_mons[_slot].icon.position = Vector2(PLACES[_slot] + Vector2i(0, _side))
		_done = mini(_done + 1, how[1])
		_side = -_side
		_wait = how[0]
