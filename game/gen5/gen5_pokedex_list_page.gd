class_name Gen5PokedexListPage
extends Gen5PokedexRowsPage
## The Pokédex's list (`pokedex_list.c`). It answers `{"to": &"entry" | &"search" | &"list" | &"habitats" | &"back" | &"closed"}`.

const COUNTS: Array[Rect2i] = [Rect2i(2, 3, 13, 3), Rect2i(16, 3, 15, 3)]
const ICONS := Rect2i(96, 0, 32, 168)
const PICTURE := Rect2i(0, 0, 96, 96)
const PICTURE_AT := Vector2i(48, 48)
const ICON_X: int = 112
const PICTURE_ROW: int = 11
const ICON_ROW: int = 4
const COUNT_INK := Vector2i(12, 13)
const NAME_AT := Vector2i(180, 4)
const NUMBER_X: int = 152
const ARROW_X: int = 136
const CHECK_AT := Vector2i(188, 172)
const START_SPOTS: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(36, 180), Gen5Layout.SECOND: Vector2i(104, 180)}
const SELECT_SPOTS: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(104, 180), Gen5Layout.SECOND: Vector2i(36, 180)}
const START_ALONE: int = -32 ## The sequels' button without the other.

var found: Array[int] ## National numbers.
var searched: bool
var _frames: Array[Image] = [] ## Of a row: caught, seen and unknown.
var _picture: Gen4Sprite
var _unknown: Gen4Cells
var _frame: Gen4Sprite
var _start: Gen4Sprite


## [param species] is what it lists, [param from_search] whether a search found them.
func _init(game_data: GameData, game_state: Gen4State, species: Array[int], from_search: bool = false) -> void:
	super(game_data, game_state)
	found = species
	searched = from_search
	_open_top()
	_open_bottom(64, 4)
	bottom.sprite_colours.put(Gen5Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW)
	_open_bar(ARROW_X, Vector2i.ZERO if searched else CHECK_AT)
	_start = _object(Look.START, START_SPOTS[family], 0)
	_riders.append(_start)
	if _has_select():
		_open_select(SELECT_SPOTS[family])
	elif later:
		_start.position.x += START_ALONE
	if later and dex.has_habitats() and not searched:
		_open_buttons()
	_open_list()


func _open_top() -> void:
	top.colours.load(files, ARCHIVE, member(51), 0, 5)
	top.sprite_colours.put(Gen5Pics.icon_colours(data))
	put(top, BACK, 59, 65)
	put(top, BAR, 59, 71)
	var title: Gen4Window = window(top, BAR, HEADING, INK, HEADING_ROW)
	title.write(font, texts[Line.NATIONAL if dex.mode() == Gen5Dex.Mode.NATIONAL else Line.REGIONAL], 0, 4)
	var numbers: Array[int] = dex.national() if dex.mode() == Gen5Dex.Mode.NATIONAL else dex.regional()
	if not searched:
		_count(COUNTS[0], texts[Line.SEEN], 72, dex.total(numbers, false), 104)
	_count(COUNTS[1], texts[Line.RESULTS if searched else Line.OBTAINED], 88, found.size() if searched else dex.total(numbers, true), 120)


func _count(area: Rect2i, words: String, right: int, number: int, number_right: int) -> void:
	var out: Gen4Window = window(top, BAR, area, COUNT_INK, HEADING_ROW)
	out.write_right(font, words, right, 4)
	out.write_right(font, str(number), number_right, 4)


func _has_select() -> bool: ## The sequels keep it for a search, with nothing in it.
	return not searched and (dex.has_habitats() if later else state.has_national_dex())


func _open_list() -> void:
	var tiles: PackedByteArray = Nds2d.characters(files.unpacked(ARCHIVE, member(60)))["pixels"]
	var wide: int = 0
	for number: int in 3:
		var map: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, member(68 + number)))
		wide = map["width"]
		_frames.append(Gen5Window.tiled(tiles, map["entries"], Vector2i(wide, 3)))
	_unknown = cells(56, 62, 72)
	_frame = _object(Look.FRAME, PICTURE_AT, 10)
	_open_rows(found.size(), maxi(0, found.find(dex.last())), {"at": Vector2i(32 - wide, 0), "wide": wide, "lit": LIT, "pushed": LIT - 1})
	list.blink = blink(bottom.colours, 49)


func _draw_row(number: int, row: Gen4Window) -> void:
	var species: int = found[number]
	row.row = 1
	row.put_image(_frames[0 if dex.has(species, true) else 1 if dex.has(species, false) else 2], Vector2i.ZERO)
	row.colours(INK.x, INK.y, 0)
	var left: int = Gen4Surface.SIZE.x - row.tiles.x * Nds2d.TILE
	row.write(font, "%03d" % (species if dex.mode() == Gen5Dex.Mode.NATIONAL else dex.place(species)), NUMBER_X - left, NAME_AT.y)
	row.write(font, _name_of(species), NAME_AT.x - left, NAME_AT.y)


func _name_of(species: int) -> String:
	return String(data.species(species)["name"]) if dex.has(species, false) else texts[Line.UNKNOWN]


func _show(number: int) -> void:
	if _picture != null:
		_picture.free()
	var species: int = found[number]
	var known: bool = dex.has(species, false)
	var shown: Array = Gen5Pics.still(data, dex.shown(species)) if known else [_unknown, Nds2d.palette(files.unpacked(ARCHIVE, member(52)))]
	bottom.sprite_colours.put(shown[1], PICTURE_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	_picture = bottom.sprite(shown[0], 0, PICTURE_AT, 1, 0)
	_picture.row = PICTURE_ROW
	_picture.flip_x = known and not bool(data.species(species).get("no_flip", false))
	_frame.visible = known


func _ride(number: int, above: bool) -> Array[Gen4Sprite]: ## The icon of one that is known.
	return [_icon(found[number], top if above else bottom)] if dex.has(found[number], false) else [] as Array[Gen4Sprite]


func _icon(species: int, screen: Gen4Surface) -> Gen4Sprite:
	var shown: Dictionary = dex.shown(species)
	var out: Gen4Sprite = screen.sprite(Gen5Pics.icon(data, species, shown.gender, shown.form), 0, Vector2i(ICON_X, 8), MIDDLE, 0)
	out.row = Gen5Pics.icon_row(data, species, shown.gender, shown.form) + (ICON_ROW if screen == bottom else 0)
	out.speed = Gen4Sprite.SPEED
	return out


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	for number: int in list.riders[0]:
		for icon: Gen4Sprite in list.riders[0][number]:
			icon.play(int(number == list.item()))


func _touched() -> bool:
	var row: int = pad.touch.y / 24
	if pad.touched_in(PICTURE):
		return await _choose(list.item(), true)
	if pad.touched_in(ICONS) and list.scroll + row < found.size() and dex.has(found[list.scroll + row], false):
		return await _pick(row)
	if pad.hit(PokeButton.START) or pad.touched_in(_area_of(_start)):
		return await _push(_start, Look.START_PUSHED, &"search")
	return await super()


func _next() -> To:
	if dex.mode() == Gen5Dex.Mode.NATIONAL:
		return To.HABITATS if later else To.REGIONAL
	return To.NATIONAL if state.has_national_dex() else To.HABITATS


func _choose(number: int, with_pen: bool = false) -> bool:
	if not dex.has(found[number], false):
		return false
	await _enter(&"entry", with_pen, FLASHES)
	return true


func _keep() -> void:
	if dex.has(found[list.item()], false):
		dex.set_last(found[list.item()])
