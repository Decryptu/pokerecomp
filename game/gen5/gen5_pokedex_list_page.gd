class_name Gen5PokedexListPage
extends Gen5PokedexScreen

## The Pokédex's list (`pokedex_list.c`): the Pokémon of Unova or of the whole country, up to the last
## that was seen, or those that a search found. It answers `{"to": &"entry" | &"search" | &"list" |
## &"habitats" | &"back" | &"closed"}`; the record keeps the species it was left on.

const BANK: Array[int] = [276, 478]
enum Line { REGIONAL, NATIONAL, SEEN, OBTAINED, RESULTS, UNKNOWN = 7, TO_NATIONAL = 9, TO_REGIONAL, TO_HABITATS }
const ROWS: int = 7
const LIT: int = 2 ## Colours of the list: of a row, and of the one under the cursor to and fro.
const HEADINGS: Array[Rect2i] = [Rect2i(1, 0, 17, 3), Rect2i(2, 3, 13, 3), Rect2i(16, 3, 15, 3)]
const ACROSS := Vector2i(128, 232)
const ICONS := Rect2i(96, 0, 32, 168)
const RAIL := Rect2i(232, 8, 24, 152)
const PICTURE := Rect2i(0, 0, 96, 96)
const PICTURE_AT := Vector2i(48, 48)
const ICON_X: int = 112
const PICTURE_ROW: int = 11
const GLOW: int = 1
const ICON_ROW: int = 4
const INK := Vector2i(14, 15)
const COUNT_INK := Vector2i(12, 13)
const BUTTON_INK := Vector2i(15, 2)
const SHARES: Array[int] = [4, 4, 4, 6, 8, 9, 10, 11] ## Sixteenths of a row, from line to line of the upper screen, over what is behind it.
const WHOLE: int = 16
const NAME_AT := Vector2i(180, 4)
const NUMBER_X: int = 152
enum Look { START, SELECT, KNOB, RAIL, START_PUSHED, SELECT_PUSHED, FRAME, BUTTON = 13, BUTTON_ON, BUTTON_PUSHED = 42 }
enum To { REGIONAL, NATIONAL, HABITATS }
const BUTTON_AT: Array[Vector2i] = [Vector2i(32, 110), Vector2i(32, 133), Vector2i(32, 156)]
const BUTTON_TEXT: Array[Rect2i] = [Rect2i(0, 12, 7, 3), Rect2i(0, 15, 7, 3), Rect2i(0, 18, 7, 3)]
const BUTTON_AREAS: Array[Rect2i] = [Rect2i(0, 98, 65, 24), Rect2i(0, 122, 65, 24), Rect2i(0, 146, 65, 23)]
const FLASH: int = 5 ## Vertical blanks that the chosen row is lit and not.
const FLASHES: int = 5
const START_SPOTS: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(36, 180), Gen5Layout.SECOND: Vector2i(104, 180)}
const SELECT_SPOTS: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(104, 180), Gen5Layout.SECOND: Vector2i(36, 180)}
const START_ALONE: int = -32 ## The sequels' button without the other.
const ARROWS: Array[Gen5TouchBar.Round] = [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]
const DECIDED: StringName = &"SEQ_SE_DECIDE1"

var list: Gen5FrameList
var found: Array[int] ## National numbers.
var searched: bool
var _frames: Array[Image] = [] ## Of a row: caught, seen and unknown.
var _icons: Array[Dictionary] = [{}, {}]
var _picture: Gen4Sprite
var _unknown: Gen4Cells
var _frame: Gen4Sprite
var _knob: Gen4Sprite
var _start: Gen4Sprite
var _select: Gen4Sprite
var _buttons: Dictionary[To, Gen4Sprite] = {}
var _glow: Gen5Blink ## Of the frame around the picture.


## [param species] is what it lists, [param from_search] whether a search found them.
func _init(game_data: GameData, game_state: Gen4State, species: Array[int], from_search: bool = false) -> void:
	super(game_data, game_state)
	found = species
	searched = from_search
	texts = data.gen4_text(BANK[int(later)])
	_open_top()
	_open_bottom()
	_open_list()


func _open_top() -> void:
	top.colours.load(files, ARCHIVE, member(51), 0, 5)
	top.sprite_colours.put(Gen5Pics.icon_colours(data))
	put(top, BACK, 59, 65)
	put(top, BAR, 59, 71)
	var title: Gen4Window = window(top, BAR, HEADINGS[0], INK, 4)
	title.write(font, texts[Line.NATIONAL if dex.mode() == Gen5Dex.Mode.NATIONAL else Line.REGIONAL], 0, 4)
	var numbers: Array[int] = dex.national() if dex.mode() == Gen5Dex.Mode.NATIONAL else dex.regional()
	if not searched:
		_count(HEADINGS[1], texts[Line.SEEN], 72, dex.total(numbers, false), 104)
	_count(HEADINGS[2], texts[Line.RESULTS if searched else Line.OBTAINED], 88, found.size() if searched else dex.total(numbers, true), 120)


func _count(area: Rect2i, words: String, right: int, number: int, number_right: int) -> void:
	var out: Gen4Window = window(top, BAR, area, COUNT_INK, 4)
	out.write_right(font, words, right, 4)
	out.write_right(font, str(number), number_right, 4)


func _open_bottom() -> void:
	bottom.colours.load(files, ARCHIVE, member(49), 0, 4)
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW)
	put(bottom, BACK, 58, 64)
	Gen5Common.load_bar(bottom, data, BAR, BAR_ROW)
	bottom.sprite_colours.load(files, ARCHIVE, member(53))
	_glow = _blink(bottom.sprite_colours, 53, GLOW)
	bottom.sprite_colours.put(Gen5Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW)
	var round_ones: Dictionary = {
		Gen5TouchBar.Round.RETURN: Vector2i(232, 168), Gen5TouchBar.Round.CLOSE: Vector2i(208, 168),
		Gen5TouchBar.Round.RIGHT: Vector2i(160, 168), Gen5TouchBar.Round.LEFT: Vector2i(136, 168),
	}
	if not searched:
		round_ones[Gen5TouchBar.Round.CHECK] = Vector2i(188, 172)
	bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, round_ones, 1)
	bar.apart = ARROWS
	if not searched:
		bar.cover(Gen5TouchBar.Round.CHECK, Rect2i(184, 168, 24, 24))
		bar.checked = Gen5Shortcuts.has(state, Gen5Shortcuts.Kind.POKEDEX)
	_start = _object(Look.START, START_SPOTS[family], 0)
	if _has_select():
		_select = _object(Look.SELECT, SELECT_SPOTS[family], 0)
	elif later:
		_start.position.x += START_ALONE
	for sprite: Gen4Sprite in [_start, _select]:
		if sprite != null:
			_riders.append(sprite)
	if later and dex.has_habitats() and not searched:
		_open_buttons()


func _object(look: int, at: Vector2i, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(cells(57, 63, 73), look, at, 1, order)
	out.speed = Gen4Sprite.SPEED
	return out


func _has_select() -> bool: ## The sequels keep it for a search, with nothing in it.
	return not searched and (dex.has_habitats() if later else state.has_national_dex())


func _open_buttons() -> void: ## Without the National Pokédex, Unova's is where that one's would be.
	var places: Dictionary[To, int] = {To.REGIONAL: 1, To.HABITATS: 2}
	if state.has_national_dex():
		places = {To.REGIONAL: 0, To.NATIONAL: 1, To.HABITATS: 2}
	for to: To in places:
		var on: bool = to == int(dex.mode())
		_buttons[to] = _object(Look.BUTTON_ON if on else Look.BUTTON, BUTTON_AT[places[to]], 10)
		var words: Gen4Window = window(bottom, WINDOWS, BUTTON_TEXT[places[to]], BUTTON_INK)
		words.write(font, texts[[Line.TO_REGIONAL, Line.TO_NATIONAL, Line.TO_HABITATS][to]], 2, 7 - places[to])


func _open_list() -> void:
	var tiles: PackedByteArray = Nds2d.characters(files.unpacked(ARCHIVE, member(60)))["pixels"]
	var wide: int = 0
	for number: int in 3:
		var map: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, member(68 + number)))
		wide = map["width"]
		_frames.append(Gen5Window.tiled(tiles, map["entries"], Vector2i(wide, 3)))
	_unknown = cells(56, 62, 72)
	_frame = _object(Look.FRAME, PICTURE_AT, 10)
	if found.size() > ROWS:
		_object(Look.RAIL, Vector2i(252, 84), 10)
		_knob = _object(Look.KNOB, Vector2i(252, 12), 0)
	list = Gen5FrameList.new(self, {
		"count": found.size(), "visible": ROWS, "at": Vector2i(32 - wide, 0), "height": 3, "wide": wide, "plane": MIDDLE, "lit": LIT,
		"across": ACROSS, "bar": RAIL, "up": Rect2i(136, 168, 24, 24), "down": Rect2i(160, 168, 24, 24),
		"upper": func(y: int) -> Vector2i: return Vector2i(share_at(y), WHOLE - share_at(y)),
		"draw": _draw_row, "moved": _show_picture,
	})
	list.blink = _blink(bottom.colours, 49, LIT)
	list.open(maxi(0, found.find(dex.last())))
	_show_icons()
	_show_arrows()


static func share_at(y: int) -> int:
	return SHARES[clampi((y + 12) / 24, 0, SHARES.size() - 1)]


func _blink(colours: Gen4Palette, number: int, first: int) -> Gen5Blink:
	var own := Gen4Palette.new()
	own.load(files, ARCHIVE, member(number))
	var wide: int = Gen4Palette.ROW * 4
	return Gen5Blink.new(colours, first * Gen4Palette.ROW, own.bytes.slice(wide * first, wide * (first + 1)), own.bytes.slice(wide * (first + 1), wide * (first + 2)))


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


func _show_picture(number: int) -> void:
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


func _show_icons() -> void: ## One rides on each row whose Pokémon is known.
	for above: int in 2:
		var shown: Dictionary = _icons[above]
		var rows: Dictionary = list.windows[above]
		for number: int in shown.keys():
			if not rows.has(number):
				(shown[number] as Node).free()
				shown.erase(number)
		for number: int in rows:
			if dex.has(found[number], false):
				if not shown.has(number):
					shown[number] = _icon(found[number], top if above == 1 else bottom)
				var icon: Gen4Sprite = shown[number]
				var y: int = list.y_of(number, above == 1)
				icon.position = Vector2i(ICON_X, y + 8)
				icon.play(int(above == 0 and number == list.item()))
				if above == 1:
					icon.parts = Vector2i(share_at(y), WHOLE - share_at(y))


func _icon(species: int, screen: Gen4Surface) -> Gen4Sprite:
	var shown: Dictionary = dex.shown(species)
	var out: Gen4Sprite = screen.sprite(Gen5Pics.icon(data, species, shown.gender, shown.form), 0, Vector2i.ZERO, MIDDLE, 0)
	out.row = Gen5Pics.icon_row(data, species, shown.gender, shown.form) + (ICON_ROW if screen == bottom else 0)
	out.speed = Gen4Sprite.SPEED
	return out


func _show_arrows() -> void:
	bar.enable(ARROWS[0], list.item() > 0)
	bar.enable(ARROWS[1], list.item() < found.size() - 1)
	if _knob != null:
		_knob.position.y = list.knob(int(_knob.position.y))


# --- What it is told ----------------------------------------------------------------------------------------

func _live() -> void:
	await slide_in()
	while not finished:
		await clock.steps(1)
		await _heed()


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	_glow.step()
	_show_icons()


func _heed() -> void:
	var done: Gen5TouchBar.Round = Gen5TouchBar.Round.NONE
	if not bar.pushing():
		var told: Gen5FrameList.Told = list.step(pad)
		_show_arrows()
		match told:
			Gen5FrameList.Told.PAGED_UP, Gen5FrameList.Told.PAGED_DOWN, Gen5FrameList.Told.TOP, Gen5FrameList.Told.BOTTOM:
				await _turn(ARROWS[int(told in [Gen5FrameList.Told.PAGED_DOWN, Gen5FrameList.Told.BOTTOM])])
				return
			Gen5FrameList.Told.CHOSEN:
				await _choose(list.item())
				return
		if not list.idle:
			return
		if await _touched():
			return
	done = bar.step(pad)
	if bar.heard != &"":
		sound(bar.heard)
		list.show_cursor(not bar.by_pen)
	match done:
		Gen5TouchBar.Round.CHECK:
			Gen5Shortcuts.put(state, Gen5Shortcuts.Kind.POKEDEX, bar.checked)
		Gen5TouchBar.Round.RETURN:
			await _leave(&"back")
		Gen5TouchBar.Round.CLOSE:
			await _leave(&"closed")


func _turn(arrow: Gen5TouchBar.Round) -> void:
	bar.enable(arrow, true)
	bar.flash(arrow)
	while bar.flashing() or list.moving():
		await clock.steps(1)
		pad.hush()
		list.step(pad)
		bar.step(pad)
	_show_arrows()


func _touched() -> bool: ## The page's own buttons; whether one was pressed.
	var row: int = pad.touch.y / 24
	if pad.touched_in(PICTURE):
		return await _choose(list.item(), true)
	if pad.touched_in(ICONS) and list.scroll + row < found.size() and dex.has(found[list.scroll + row], false):
		list.set_cursor(row)
		return await _choose(list.item(), true)
	if pad.hit(PokeButton.START) or pad.touched_in(_area_of(_start)):
		return await _push(_start, Look.START_PUSHED, &"search")
	if _select != null and (pad.hit(PokeButton.SELECT) or pad.touched_in(_area_of(_select))):
		return await _push(_select, Look.SELECT_PUSHED, _go_to(_next()))
	for to: To in _buttons:
		if pad.touched_in(BUTTON_AREAS[BUTTON_AT.find(Vector2i(_buttons[to].position))]) and to != int(dex.mode()):
			return await _push(_buttons[to], Look.BUTTON_PUSHED, _go_to(to))
	return false


static func _area_of(button: Gen4Sprite) -> Rect2i:
	return Rect2i(int(button.position.x) - 32, 168, 64, 24)


func _next() -> To:
	if dex.mode() == Gen5Dex.Mode.NATIONAL:
		return To.HABITATS if later else To.REGIONAL
	return To.NATIONAL if state.has_national_dex() else To.HABITATS


func _go_to(to: To) -> StringName:
	dex.set_mode(to as int)
	for other: To in _buttons:
		_buttons[other].play(Look.BUTTON_ON if other == to else Look.BUTTON)
	return &"habitats" if to == To.HABITATS else &"list"


func _push(button: Gen4Sprite, look: Look, to: StringName) -> bool:
	sound(DECIDED)
	button.play(look, true)
	while not button.finished():
		await clock.steps(1)
	await _leave(to)
	return true


func _choose(number: int, by_pen: bool = false) -> bool:
	if not dex.has(found[number], false):
		return false
	if by_pen:
		list.show_cursor(false)
	sound(DECIDED)
	clock.play(FLASH * FLASHES, func(tick: int) -> void: list.light((tick - 1) / FLASH % 2 == 1))
	await clock.settled()
	await _leave(&"entry")
	return true


func _leave(to: StringName) -> void:
	if dex.has(found[list.item()], false):
		dex.set_last(found[list.item()])
	await slide_out()
	finish({"to": to})
