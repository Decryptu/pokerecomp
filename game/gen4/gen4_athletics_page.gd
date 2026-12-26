class_name Gen4AthleticsPage
extends Gen4Page

## What the four record screens of the Pokéathlon Dome share (overlay 98). Backgrounds keep the cartridge's
## numbers: 0 to 3 are on the touch screen, 4 to 7 on the other.

const GRAPHICS: StringName = &"a/1/7/7"
const BANK: int = 314
const NAMES_BANK: int = 313 ## Courses, medals and events.
const FIRST_MEDAL: int = 15
const FIRST_EVENT: int = 20
const SPECIES_BANK: int = 237
const ON_ONE: int = 4 ## Backgrounds a screen has.
## Characters, colours, cells and animations of a set of sprites.
const MARKS: Array[int] = [1, 0, 2, 3] ## The cursor and the crowns.
const MEDALS: Array[int] = [5, 4, 6, 7]
const DIGITS: Array[int] = [9, 8, 10, 11]
enum Mark { STAR_OFF, STAR_ON, CURSOR = 8, CURSOR_TOUCHED, RETURN = 12, RETURN_TOUCHED }
const STAR_STEP: int = 16
const RETURN_AREA := Rect2i(192, 160, 64, 32)
const RETURN_AT := Vector2i(224, 176)
const SOUND: StringName = &"SEQ_SE_DP_SELECT"

var athletics: Gen4Athletics
var _texts: PackedStringArray
var _windows: Array[Gen4Window] = []


func _init(game_data: GameData, state: Gen4State) -> void:
	super(game_data)
	athletics = Gen4Athletics.new(state)
	_texts = data.gen4_text(BANK)
	_dress()
	fade(DARK, 0)


func _dress() -> void: ## Everything a screen shows as it opens.
	pass


func screen(ground_number: int) -> Gen4Surface:
	return bottom if ground_number < ON_ONE else top


func ground(number: int, priority: int, tiles: int = -1, map: int = -1) -> Gen4Layer:
	var out: Gen4Layer = screen(number).layer(number % ON_ONE)
	screen(number).set_priority(number % ON_ONE, priority)
	if tiles >= 0:
		out.load_tiles(files, GRAPHICS, tiles)
	if map >= 0:
		out.load_map(files, GRAPHICS, map)
	return out


func windows(rows: Array[Array]) -> void: ## Each a background, then a place in tiles.
	for row: Array in rows:
		_windows.append(text_window(screen(row[0]), row[0] % ON_ONE, Rect2i(row[1], row[2], row[3], row[4])))
		_windows[-1].colours(Gen4Font.INK, Gen4Font.SHADOW, 0)


func say(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Text.filled(_texts[entry], slots)


func put(number: int, text: String, x: int = 0, y: int = 0, font: int = Gen4Font.SYSTEM) -> void:
	_windows[number].fill(0)
	_windows[number].write(Gen4Font.of(data, font), text, x, y)


func centre(number: int, text: String, font: int = Gen4Font.SYSTEM) -> void:
	_windows[number].fill(0)
	_windows[number].write_centred(Gen4Font.of(data, font), text)


func wipe_window(number: int) -> void:
	_windows[number].fill(0)


static func padded(number: int, places: int) -> String: ## `PRINTING_MODE_RIGHT_ALIGN`
	return str(number).lpad(places, Gen4SummaryText.DIGIT_SPACE)


func species_name(species: int) -> String:
	return data.gen4_text(SPECIES_BANK)[species]


func course_name(course: int) -> String:
	return data.gen4_text(NAMES_BANK)[course]


func medal_name(course: int) -> String:
	return data.gen4_text(NAMES_BANK)[FIRST_MEDAL + course]


func event_name(event: int) -> String:
	return data.gen4_text(NAMES_BANK)[FIRST_EVENT + event]


func piece(on: Gen4Surface, shape: Array[int], sequence: int, at: Vector2i, priority: int = 0, order: int = 0, row: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = on.sprite(Gen4Cells.open(files, GRAPHICS, shape[0], shape[2], shape[3]).one_row(), sequence, at, priority, order)
	out.palette = Gen4Palette.new()
	out.palette.load(files, GRAPHICS, shape[1])
	out.row = row
	out.speed = Gen4Sprite.SPEED
	return out


func star_row(on: Gen4Surface, at: Vector2i, lit: int, priority: int = 0, order: int = 0) -> Array[Gen4Sprite]:
	var out: Array[Gen4Sprite] = []
	for index: int in Gen4Athletics.TROPHIES:
		out.append(piece(on, MARKS, Mark.STAR_ON if index < lit else Mark.STAR_OFF, at + Vector2i(index * STAR_STEP, 0), priority, order))
	return out


## [param number] as sprites, the units at [param at] and each next one [param step] to the left; without the zeros ahead of it.
func digits(on: Gen4Surface, at: Vector2i, step: int, count: int, number: int, order: int = 0) -> void:
	var text: String = str(number).lpad(count)
	for place: int in count:
		if text[place] != " ":
			piece(on, DIGITS, int(text[place]), at - Vector2i((count - 1 - place) * step, 0), 0, order)


func picture(out: Gen4Sprite, species: int, form: int, gender: int, shiny: bool = false, personality: int = 0) -> void: ## The first frame of its front.
	var made: Array = Gen4Pics.of(data, species, gender, Gen4Pics.Face.FRONT, shiny, form, personality)
	out.show_cells(made[0])
	out.palette = Gen4Palette.new(Gen4Palette.ROW)
	out.palette.put(made[1])
	out.playing = false
	out.visible = true


func icon(on: Gen4Surface, at: Vector2i, priority: int, order: int, moving: bool) -> Gen4Sprite: ## Shown once [method change_icon] tells whose it is.
	var out: Gen4Sprite = on.sprite(Gen4Pics.icon(data, 0), int(moving), at, priority, order)
	out.palette = Gen4Palette.new()
	out.palette.put(Gen4Pics.icon_colours(data))
	out.playing = moving
	out.speed = Gen4Sprite.SPEED
	out.visible = false
	return out


func change_icon(out: Gen4Sprite, species: int, form: int) -> void:
	out.change_cells(Gen4Pics.icon(data, species, form))
	out.row = Gen4Pics.icon_row(data, species, form)
	out.visible = true


func turn_back() -> void:
	sound(SOUND)
	leave()


func step(pad: Gen4Pad) -> void:
	if not fading():
		_answer(pad)
	top.step_sprites()
	bottom.step_sprites()


func _answer(_pad: Gen4Pad) -> void:
	pass
