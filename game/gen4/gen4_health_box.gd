class_name Gen4HealthBox
extends Gen4Picture

## A battler's name, level, condition and HP on the battlefield (`healthbox.c`). The cartridge copies
## small parts over the sprite's characters; the same tiles are drawn here into a picture of its own.

enum Kind { PLAYER, FOE, PLAYER_LEFT, FOE_LEFT, PLAYER_RIGHT, FOE_RIGHT, SAFARI, PARK }
enum Part { GREEN = 2, YELLOW = 11, RED = 20, EXP = 29, PLAIN = 38, CAUGHT = 59, FEMALE = 60, MALE = 62, GENDERLESS = 64, HP = 66, END = 68, SLASH = 69, NUMBERS_LEFT = 70, NUMBERS_RIGHT = 71 }
enum Shown { NONE, SCROLL_IN, SCROLL_OUT }

const ARCHIVE: StringName = &"batt_obj"
const SHEETS: Array[int] = [191, 188, 200, 194, 203, 197, 253, 253] ## Characters by [enum Kind].
const SHEETS_DIAMOND: Array[int] = [127, 124, 136, 130, 139, 133, 189, 189]
const ARROW: Array[int] = [185, 121] ## Cells and animation are the two members before; Diamond's second.
const PALETTES: Array[int] = [71, 35]
const SAFARI_PALETTES: Array[int] = [81, 45]
const PLACES: Array[Vector2i] = [Vector2i(192, 116), Vector2i(58, 36), Vector2i(192, 103), Vector2i(64, 16), Vector2i(198, 132), Vector2i(58, 45), Vector2i(192, 116), Vector2i(192, 116)]
const DIAMOND_PLAYER_X: int = 198
const ORDERS: Array[int] = [23, 24, 28, 26, 25, 27, 23, 23]
const ARROW_ORDER: int = 17
const ARROW_X: int = -72
const LEAD: Array[int] = [5, 7, 6, 7, 6, 7, 6, 6] ## Tiles of the name before the sheet's second half.
const LEVEL_BOTTOMS: Dictionary = {Part.FEMALE: 72, Part.MALE: 74, Part.GENDERLESS: 76}
const LEVEL_DIAMOND: Dictionary = {Part.FEMALE: 60, Part.MALE: 62, Part.GENDERLESS: 64} ## One tile high, drawn between two rows.
const CONDITIONS: Array[int] = [Part.PLAIN, 47, 50, 53, 44, 41] ## None, asleep, poisoned, burned, frozen, paralysed.
const BLANK_DIAMOND: int = 56
const NAME: int = 8 ## Tiles.
const WIDE: int = 13 ## Tiles of the Safari Zone's lines.
const HP_CELLS: int = 6
const EXP_CELLS: int = 12
const FULL: int = 8
const EXP_FIRST: int = 5
const REACH: int = 160 ## Pixels a box scrolls by.
const PACE: int = 24
const SAFARI_TEXTS: Array[int] = [950, 951] ## `battle_strings`: what they are, and how many are left.
const PARK_TEXTS: Array[int] = [1220, 1221]
const LAST_LEVEL: int = 100
const FLASH := Color8(41, 239, 230)
const FLASH_STEP: int = 2
const FLASH_MOST: int = 10
const BOB_DEGREES: int = 20
const BOB_REACH: float = 1.5

var data: GameData
var kind: Kind
var panel: Dictionary = {}
var numbers: bool = false ## HP as figures in place of the bar, in double battles.
var arrow: Gen4Sprite
var _diamond: bool
var _home: Vector2i
var _slide: int = 0
var _goes: Shown = Shown.NONE
var _bobs: bool = false
var _degrees: int = 0
var _flash: Vector2i = Vector2i.ZERO ## How strong, and which way.
var _parts: Array[Image] = []
var _places: Dictionary = {} ## Tile number: its corner in the picture.
var _colours: PackedByteArray


static func on(surface: Gen4Surface, source: GameData, which: Kind) -> Gen4HealthBox:
	var out := Gen4HealthBox.new()
	surface.add_child(out)
	out._open(surface, source, which)
	return out


func set_priority(priority: int) -> void: ## `Healthbox_SetPriority`.
	z_index = Gen4Surface.depth(priority, ORDERS[kind])


func _open(surface: Gen4Surface, source: GameData, which: Kind) -> void:
	data = source
	kind = which
	_diamond = Gen4Layout.family(data.id) == &"diamond"
	var files: Gen4Files = data.gen4_files()
	var sheet: int = (SHEETS_DIAMOND if _diamond else SHEETS)[kind]
	var way: int = 1 if kind >= Kind.SAFARI else -1
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, sheet, sheet + way, sheet + 2 * way)
	palette = Gen4Palette.new(Gen4Palette.ROW)
	palette.load(files, ARCHIVE, (SAFARI_PALETTES if kind >= Kind.SAFARI else PALETTES)[int(_diamond)], 0, 1)
	_colours = palette.bytes.duplicate()
	show_pixels(cells.image(0).duplicate(), cells.offset(0))
	_places = cells.places(0)
	_parts = _read_parts(files)
	_home = PLACES[kind]
	if _diamond and kind == Kind.PLAYER:
		_home.x = DIAMOND_PLAYER_X
	set_priority(0)
	if not foe():
		var member: int = ARROW[int(_diamond)]
		arrow = surface.sprite(Gen4Cells.open(files, ARCHIVE, member, member - 1, member - 2), 0, _home, 0, ARROW_ORDER)
		arrow.palette = palette
		arrow.speed = Gen4Sprite.SPEED
		arrow.visible = false
	_slide = _away()
	_settle()


static func _read_parts(files: Gen4Files) -> Array[Image]:
	var out: Array[Image] = []
	var bytes: PackedByteArray = Gen4Tables.of(files, &"healthbox_parts")
	for at: int in range(0, bytes.size(), Nds2d.TILE_PIXELS / 2):
		out.append(Image.create_from_data(Nds2d.TILE, Nds2d.TILE, false, Image.FORMAT_R8, Nds2d.nibbles(bytes.slice(at, at + Nds2d.TILE_PIXELS / 2))))
	return out


func foe() -> bool:
	return kind < Kind.SAFARI and kind & 1 != 0


func _put(image: Image, from: Rect2i, tile: int) -> void:
	if _places.has(tile):
		pixels.blit_rect(image, from, _places[tile])
		touch()


func _put_part(part: int, tile: int, count: int = 1) -> void:
	for index: int in count:
		_put(_parts[part + index], Rect2i(0, 0, Nds2d.TILE, Nds2d.TILE), tile + index)


func _put_strip(image: Image, row: int, first: int, count: int, tile: int) -> void: ## [param count] tiles of row [param row] of [param image] from the one numbered [param first].
	for index: int in count:
		_put(image, Rect2i((first + index) * Nds2d.TILE, row * Nds2d.TILE, Nds2d.TILE, Nds2d.TILE), tile + index)


func _put_low(image: Image, first: int, tile: int) -> void: ## One tile, four pixels lower than a row starts.
	_put_half(image, Rect2i(first * Nds2d.TILE, 0, Nds2d.TILE, Nds2d.TILE / 2), tile, Nds2d.TILE / 2)
	_put_half(image, Rect2i(first * Nds2d.TILE, Nds2d.TILE / 2, Nds2d.TILE, Nds2d.TILE / 2), tile + FULL, 0)


func _put_half(image: Image, from: Rect2i, tile: int, lower: int) -> void:
	if _places.has(tile):
		pixels.blit_rect(image, from, (_places[tile] as Vector2i) + Vector2i(0, lower))
		touch()


func _lead() -> int:
	return 6 if _diamond and kind == Kind.PLAYER else LEAD[kind]


func _blank() -> int:
	return BLANK_DIAMOND if _diamond else int(Part.PLAIN)


func show_panel(values: Dictionary) -> void: ## `HealthBox_DrawInfo` with everything.
	panel = values.duplicate()
	if kind >= Kind.SAFARI:
		show_balls(int(panel["safari_balls"]))
		return
	_draw_level()
	_draw_name(String(panel["name"]), 0, NAME, 24 - _lead())
	var caught: bool = kind == Kind.FOE and bool(panel.get("caught", false))
	if foe():
		_put_part(Part.CAUGHT if caught else _blank(), 40 - _lead())
	show_condition(int(panel["condition"]))
	show_hp(int(panel["hp"]))
	show_exp(int(panel.get("exp", 0)), int(panel.get("exp_next", 1)))


func _draw_name(text: String, bank_row: int, wide: int, tile: int) -> void: ## Into the sheet's first half as far as it goes, then into its second.
	var scratch := Gen4Window.new(Vector2i(wide, 2))
	scratch.colours(14, 2, 15)
	scratch.fill(15)
	scratch.write(Gen4Font.of(data), text)
	var lead: int = FULL * 3 - tile if bank_row == 0 else 6
	for row: int in 2:
		_put_strip(scratch.pixels, row, 0, lead, tile + row * FULL)
		_put_strip(scratch.pixels, row, lead, wide - lead, 80 + bank_row * 16 + row * FULL)
	scratch.free()


func _draw_level() -> void:
	var part: int = [Part.MALE, Part.FEMALE, Part.GENDERLESS][clampi(int(panel.get("gender", 2)), 0, 2)]
	var tile: int = 88 - _lead()
	for index: int in 2:
		if _diamond:
			_put_low(_parts[int(LEVEL_DIAMOND[part]) + index], 0, tile + index)
		else:
			_put_part(part + index, tile + index)
			_put_part(int(LEVEL_BOTTOMS[part]) + index, tile + index + FULL)
	var figures: Gen4Window = _figures(int(panel["level"]), 0)
	for index: int in 3:
		_put_low(figures.pixels, index, tile + 2 + index)
	figures.free()


func _figures(value: int, places: int) -> Gen4Window: ## Three tiles; free it.
	var out := Gen4Window.new(Vector2i(3, 1))
	out.colours(14, 2, 15)
	out.fill(15)
	Gen4Digits.number(out, data, value, Vector2i.ZERO, places)
	return out


func show_condition(condition: int) -> void:
	panel["condition"] = condition
	var part: int = CONDITIONS[condition] if condition > 0 and condition < CONDITIONS.size() else _blank()
	_put_part(part, 41 - _lead(), 3)


func show_hp(value: int, exact: float = -1.0) -> void: ## [param exact] is how far a bar on its way has got.
	panel["hp"] = value
	var most: int = maxi(int(panel["max"]), 1)
	if foe() or not numbers:
		_draw_hp(exact if exact >= 0.0 else float(value), most, value)
	if kind == Kind.PLAYER or not foe() and numbers:
		var tile: int = 104 if kind == Kind.PLAYER else 96
		var figures: Gen4Window = _figures(value, 3)
		_put_strip(figures.pixels, 0, 0, 3, tile)
		figures.free()
		figures = _figures(most, 0)
		_put_strip(figures.pixels, 0, 0, 3, tile + 4)
		figures.free()


func _draw_hp(now: float, most: int, goal: int) -> void:
	var filled: int = int(now * HP_CELLS * FULL / most)
	if filled == 0 and goal > 0:
		filled = 1
	var part: int = [Part.GREEN, Part.YELLOW, Part.RED][bar_colour(filled)]
	var first: int = 97 if kind == Kind.PLAYER and not _diamond else 96
	for index: int in HP_CELLS:
		var tile: int = first + index
		if foe():
			tile = 39 if index == 0 else 95 + index
		_put_part(part + clampi(filled - index * FULL, 0, FULL), tile)


static func bar_colour(filled: int, most: int = HP_CELLS * FULL) -> int: ## `App_BarColor`: 0 green, 1 yellow, 2 red.
	if filled * 256 > most * 256 / 2:
		return 0
	return 1 if filled * 256 > most * 256 / 5 else 2


func in_danger() -> bool: ## Its bar is red.
	var most: int = maxi(int(panel.get("max", 1)), 1)
	var filled: int = int(panel.get("hp", 0)) * HP_CELLS * FULL / most
	return int(panel.get("hp", 0)) > 0 and bar_colour(maxi(filled, 1)) == 2


func show_exp(value: int, next: int) -> void:
	panel["exp"] = value
	panel["exp_next"] = next
	if kind != Kind.PLAYER:
		return
	var filled: int = 0 if int(panel["level"]) >= LAST_LEVEL else exp_pixels(value, next)
	for index: int in EXP_CELLS:
		_put_part(Part.EXP + clampi(filled - index * FULL, 0, FULL), 51 + index if index < EXP_FIRST else 112 + index - EXP_FIRST)


static func exp_pixels(value: int, next: int) -> int:
	return value * EXP_CELLS * FULL / maxi(next, 1)


func show_balls(left: int) -> void: ## The Safari Zone's.
	panel["safari_balls"] = left
	var bank: PackedStringArray = data.gen4_text(Gen4Records.bank_number(data.id, &"battle_strings"))
	var texts: Array[int] = SAFARI_TEXTS if kind == Kind.SAFARI else PARK_TEXTS
	_draw_name(bank[texts[0]], 0, WIDE, 18)
	_draw_name(Gen4Text.filled(bank[texts[1]], {0: Gen4SummaryText.padded(left, 2)}), 1, WIDE, 34)


func turn_over() -> void: ## `Healthbox_ToggleHPDisplayMode`.
	if kind != Kind.PLAYER_LEFT and kind != Kind.PLAYER_RIGHT:
		return
	numbers = not numbers
	if numbers:
		if _diamond:
			_put_part(_blank(), 38, 2)
		else:
			_put_part(Part.NUMBERS_LEFT, 39)
			_put_part(Part.NUMBERS_RIGHT, 103)
		_put_part(Part.SLASH, 99)
	else:
		_put_part(Part.HP, 38, 2)
		_put_part(Part.END, 102)
		if not _diamond:
			_put_part(_blank(), 103)
	show_hp(int(panel["hp"]))


func _away() -> int:
	return -REACH if foe() else REACH


func scroll(shown: bool) -> void: ## `HealthBox_Scroll`.
	_goes = Shown.SCROLL_IN if shown else Shown.SCROLL_OUT
	visible = true
	_slide = _away() if shown else 0
	_settle()


func moving() -> bool:
	return _goes != Shown.NONE


func away() -> bool:
	return not visible or _slide == _away() and _goes == Shown.NONE


func point(chosen: bool) -> void: ## `HealthBox_EnableArrow` with `Healthbox_StartBobAnimation`.
	_bobs = chosen
	_degrees = 0
	if arrow != null:
		arrow.visible = chosen
	_settle()


func flash() -> void: ## `Healthbox_StartLevelUpFlash`.
	_flash = Vector2i(0, FLASH_STEP)


func tint(colour: Color, sixteenths: int) -> void: ## With the rest of the screen.
	palette.blend(0, Gen4Palette.ROW, colour, sixteenths, _colours)


func flashing() -> bool:
	return _flash.y != 0


func step() -> void:
	if _goes != Shown.NONE:
		var goal: int = 0 if _goes == Shown.SCROLL_IN else _away()
		_slide = move_toward(_slide, goal, PACE)
		if _slide == goal:
			visible = _goes == Shown.SCROLL_IN
			_goes = Shown.NONE
	if _flash.y != 0:
		_flash.x = clampi(_flash.x + _flash.y, 0, FLASH_MOST)
		palette.blend(0, Gen4Palette.ROW, FLASH, _flash.x, _colours)
		if _flash.x == FLASH_MOST:
			_flash.y = -FLASH_STEP
		elif _flash.x == 0:
			_flash.y = 0
	if _bobs:
		_degrees = (_degrees + BOB_DEGREES) % 360
	if arrow != null and arrow.visible:
		arrow.step()
	_settle()


func _settle() -> void:
	var lower: int = int(sin(deg_to_rad(_degrees)) * BOB_REACH) if _bobs else 0
	position = _home + Vector2i(_slide, lower)
	if arrow != null:
		arrow.position = Vector2i(position) + Vector2i(ARROW_X, 0)


func close() -> void:
	if arrow != null:
		arrow.queue_free()
	queue_free()
