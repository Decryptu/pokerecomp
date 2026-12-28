class_name Gen5PokedexAreasPage
extends Gen5PokedexRowsPage
## The sequels' list of habitats (`pokedex_area_list.c`). It answers `{"to": &"habitat" | &"list" | &"back" | &"closed"}`.

const HABITAT_BANK: int = 362
const TITLE_LINE: int = 56
const PLACE_AT := Vector2i(32, 64)
const PLACE_AREA := Rect2i(0, 0, 65, 65)
const SELECT_AT := Vector2i(32, 180)
const ARROW_X: int = 132
const CHECK_AT := Vector2i(184, 172)
const LEFT: int = 8 ## Tiles before a row.
const WIDE: int = 24
const NAME_AT := Vector2i(56, 4)
const LIT_ROW: int = 7
const KINDS: Array[Array] = [[1, 0, 0], [0, 1, 0], [1, 1, 0], [0, 1, 1], [1, 1, 1]] ## Of the pictures of a row,
const DONE: int = 5 ## which come again, first in the archive, for where nothing is left to be caught.
const PICTURES: int = 117
const PLAIN_ROW: int = 5
const DONE_ROW: int = 6
const MARK_X: int = 108
const MARK_ACROSS: int = 16
const MARKS: Dictionary[Gen5Habitats.Mark, Look] = {
	Gen5Habitats.Mark.WAITING: Look.WAITING, Gen5Habitats.Mark.CAUGHT: Look.CAUGHT, Gen5Habitats.Mark.SEEN: Look.SEEN,
}

var habitats: Gen5Habitats
var areas: Array[Dictionary]
var _pictures: Array[Image] = []
var _place: Gen4Sprite
var _around: Gen4Sprite


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	habitats = Gen5Habitats.new(dex)
	areas = habitats.open_areas()
	top.colours.load(files, ARCHIVE, member(51))
	top.sprite_colours.load(files, ARCHIVE, member(53))
	put(top, BACK, 59, 116)
	put(top, BAR, 59, 127)
	window(top, BAR, HEADING, INK, HEADING_ROW).write(font, data.gen4_text(HABITAT_BANK)[TITLE_LINE], 0, 4)
	_open_bottom(115, LIT_ROW + 1)
	_open_bar(ARROW_X, CHECK_AT)
	_open_select(SELECT_AT)
	_open_buttons()
	_place = _object(Look.PLACE, PLACE_AT, 10)
	_around = _object(Look.AROUND, Vector2i.ZERO, 0)
	var tiles: PackedByteArray = Nds2d.characters(files.unpacked(ARCHIVE, member(60)))["pixels"]
	for number: int in KINDS.size() * 2:
		_pictures.append(Gen5Window.tiled(tiles, Nds2d.screen(files.unpacked(ARCHIVE, member(PICTURES + number)))["entries"], Vector2i(WIDE, 3)))
	var zones: Array = areas.map(func(area: Dictionary) -> int: return area["zone"])
	_open_rows(areas.size(), maxi(0, zones.find(int(habitats.record().get("zone", 0)))), {"at": Vector2i(LEFT, 0), "wide": WIDE, "lit": LIT_ROW})


func _draw_row(number: int, row: Gen4Window) -> void:
	var area: Dictionary = areas[number]
	var known: Array[int] = habitats.kinds(area)
	var picture: int = maxi(0, KINDS.find([0, 1, 2].map(func(kind: int) -> int: return int(kind in known))))
	var done: bool = [0, 1, 2].all(func(kind: int) -> bool: return habitats.mark(area, kind) == Gen5Habitats.Mark.CAUGHT or not Gen5Habitats.has(area, kind))
	row.row = DONE_ROW if done else PLAIN_ROW
	row.put_image(_pictures[picture if done else picture + DONE], Vector2i.ZERO)
	row.colours(INK.x, INK.y, 0)
	row.write(font, data.world_map_header(0, area["zone"])["name"], NAME_AT.x, NAME_AT.y)


func _ride(number: int, above: bool) -> Array[Gen4Sprite]: ## A mark for each kind, the last one rightmost.
	var out: Array[Gen4Sprite] = []
	var known: Array[int] = habitats.kinds(areas[number])
	known.reverse()
	for place: int in known.size():
		var mark: Gen5Habitats.Mark = habitats.mark(areas[number], known[place])
		if mark != Gen5Habitats.Mark.NONE:
			out.append((top if above else bottom).sprite(cells(57, 63, 73), MARKS[mark], Vector2i(MARK_X - place * MARK_ACROSS, 12), MIDDLE, 0))
	return out


func _show(number: int) -> void:
	if areas.is_empty():
		return
	var many: int = habitats.kinds(areas[number]).size()
	_around.play(Look.AROUND + (many - 1) * 2)
	_around.position = Vector2i(MARK_X + MARK_ACROSS / 2 - many * MARK_ACROSS, list.cursor * 24 + 12)
	if pad.touched:
		_place.play(Look.PLACE_PUSHED, true)


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	_around.visible = bottom.layer(BACK).visible and not areas.is_empty() and not list.moving()


func _here() -> To:
	return To.HABITATS


func _touched() -> bool:
	var row: int = pad.touch.y / 24
	if pad.touched_in(PLACE_AREA):
		return await _choose(list.item(), true)
	if pad.touched and row < list.rows() and pad.touch.x < ACROSS.x:
		var place: int = maxi(0, (ACROSS.x - MARK_ACROSS - 1 - pad.touch.x) / MARK_ACROSS)
		if place < habitats.kinds(areas[list.scroll + row]).size():
			return await _pick(row)
	return await super()


func _choose(number: int, with_pen: bool = false) -> bool:
	if areas.is_empty():
		return false
	_around.play(Look.AROUND + (habitats.kinds(areas[number]).size() - 1) * 2 + 1, true)
	_place.play(Look.PLACE_PUSHED, true)
	await _enter(&"habitat", with_pen, FLASHES - 2)
	return true


func _keep() -> void:
	if not areas.is_empty():
		habitats.record()["zone"] = areas[list.item()]["zone"]
