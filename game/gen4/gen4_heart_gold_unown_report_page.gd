class_name Gen4HeartGoldUnownReportPage
extends Gen4Page

## The Unown Report of the Ruins of Alph (`overlay_113.s`): a cover, the kinds that were caught, fourteen a page,
## and what was written down as the ruins gave up their secrets.

signal stepped

enum Entry { CANCEL, TITLE, NUMBER = 3, KINDS, PAGE, CHARACTERS = 15, FIRST_KIND = 20 }
enum Motion { CLOSE, BACK = 2, ON = 5 } ## Of the sprites: an arrow as it is, pressed and not to be had.

const ARCHIVE: StringName = &"a/2/3/9"
const BANK: int = 1
const LEVEL: int = 0x403E ## `VAR_UNOWN_REPORT_LEVEL`
const ORDERED_FROM: int = 4 ## The level the researchers have put the letters in order at.
const LETTERS: int = 26
const ON_A_PAGE: int = 14
const ON_A_SCREEN: int = 7
const NOTES: Array[Array] = [ ## `ov113_021E6BD0`: above and below, the level a text needs, the text and how many there are.
	[Vector3i(1, 6, 1), Vector3i(1, 7, 1)], [Vector3i(2, 8, 1), Vector3i(3, 9, 1)], [Vector3i(4, 10, 1), Vector3i(4, 11, 1)],
	[Vector3i(5, 12, 1), Vector3i(6, 13, 1)], [Vector3i(7, 14, 3), Vector3i(7, 17, 1)], [Vector3i(8, 18, 1), Vector3i(8, 19, 1)],
]
const COVER_MAPS: int = 10 ## Members: of the upper screen, the lower one's following it.
const LIST_MAPS: int = 12
const NOTE_MAPS: int = 14
const TEXT_LAYER: int = 1
const PAPER_LAYER: int = 2
const PICTURE_LAYER: int = 3
const TEXT_ROW: int = 12
const ICON_ROW: int = 3
const UPPER_TEXT := Rect2i(2, 3, 24, 20)
const LOWER_TEXT := Rect2i(2, 1, 24, 20)
const NUMBER_TEXT := Rect2i(28, 9, 3, 2)
const CLOSE_TEXT := Rect2i(25, 21, 6, 2)
const NAME_RIGHT: int = 176
const KIND_X: int = 48
const LINE: int = 24
const NOTE_AT := Vector2i(4, 24)
const UPPER_ICON := Vector2i(40, 29)
const LOWER_ICON := Vector2i(40, 13)
const CLOSE_AT := Vector2i(224, 176)
const ARROWS_AT: Array[Vector2i] = [Vector2i(236, 28), Vector2i(236, 132)]
const CLOSE_BOX := Rect2i(192, 160, 64, 32)
const ARROW_BOXES: Array[Rect2i] = [Rect2i(220, 16, 24, 21), Rect2i(220, 120, 24, 21)]
const FOLDS_OUT := Vector2i(2, 4) ## `FADE_TYPE_DOWNWARD_OUT` above and `FADE_TYPE_UPWARD_OUT` below: towards the hinge,
const FOLDS_IN := Vector2i(5, 3) ## and away from it.
const FOLD_STEPS: int = 6
const TURNS_SOUND: StringName = &"SEQ_SE_DP_SELECT"
const CLOSES_SOUND: int = 1501

var state: Gen4State
var kinds: Array[int] ## Unown's forms, in the report's order.
var pages: int
var page: int = 0
var _texts: PackedStringArray
var _pad: Gen4Pad
var _begun: bool = false
var _upper: Gen4Window
var _lower: Gen4Window
var _number: Gen4Window
var _close: Gen4Sprite
var _arrows: Array[Gen4Sprite] = []
var _icons: Array[Gen4Sprite] = []


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	_texts = data.gen4_text(BANK)
	kinds = listed(state.extra.get("dex", {}).get("letters", []), state.variable(LEVEL))
	pages = 1 + ceili(kinds.size() / float(ON_A_PAGE)) + notes_at(state.variable(LEVEL))
	_open_screens()
	_show_page()


static func listed(caught: Array, level: int) -> Array[int]: ## `ov113_021E5A7C`: as they were caught, or by the alphabet with the two marks after it.
	var out: Array[int] = []
	out.assign(caught)
	if level < ORDERED_FROM:
		return out
	var marks: Array[int] = out.filter(func(form: int) -> bool: return form >= LETTERS)
	var letters: Array[int] = []
	letters.assign(range(LETTERS))
	return (letters + marks).slice(0, out.size())


static func notes_at(level: int) -> int: ## Pages of them.
	return NOTES.filter(func(row: Array) -> bool: return row[0].x <= level).size()


func step(pad: Gen4Pad) -> void:
	_pad = pad
	if _begun:
		stepped.emit()
	else:
		_begun = true
		_run()
	bottom.step_sprites()


func _run() -> void:
	fade(DARK, 0)
	while true:
		await stepped
		if fading():
			continue
		if _pad.touched_in(CLOSE_BOX) or _pad.hit(PokeButton.B):
			sound(CLOSES_SOUND)
			_write_close()
			_close.play(Motion.CLOSE + 1, true)
			while not _close.finished():
				await stepped
			leave()
			return
		var by: int = _asked()
		if by != 0 and page + by >= 0 and page + by < pages:
			page += by
			_arrows[int(by > 0)].play((Motion.ON if by > 0 else Motion.BACK) + 1)
			sound(TURNS_SOUND)
			await _fold(FOLDS_OUT)
			_show_page()
			await _fold(FOLDS_IN)


func _asked() -> int:
	for index: int in ARROW_BOXES.size():
		if _pad.touched_in(ARROW_BOXES[index]):
			return 2 * index - 1
	if _pad.hit(PokeButton.UP):
		return -1
	return int(_pad.hit(PokeButton.DOWN))


func _fold(types: Vector2i) -> void:
	for time: int in Gen4Wipe.last(types.x, FOLD_STEPS):
		top.cover(Gen4Wipe.covered(types.x, time, FOLD_STEPS))
		bottom.cover(Gen4Wipe.covered(types.y, time, FOLD_STEPS))
		await stepped
	var hidden: Array[Rect2i] = []
	if types == FOLDS_OUT:
		hidden.append(Rect2i(Vector2i.ZERO, Gen4Surface.SIZE))
	top.cover(hidden)
	bottom.cover(hidden)
	await stepped


# --- What is seen ----------------------------------------------------------------------------------------------

func _open_screens() -> void:
	for surface: Gen4Surface in [top, bottom]:
		var lower: int = int(surface == bottom)
		surface.colours.load(files, ARCHIVE, 4 + lower)
		surface.colours.put(Gen4Font.battle_colours(data), TEXT_ROW * Gen4Palette.ROW)
		for layer: int in [PAPER_LAYER, PICTURE_LAYER]:
			surface.layer(layer).load_tiles(files, ARCHIVE, 6 + lower)
		surface.layer(PICTURE_LAYER).load_map(files, ARCHIVE, 8 + lower)
		surface.sprite_colours.load(files, ARCHIVE, 0)
		surface.sprite_colours.put(Gen4Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW)
	_upper = _window(top, UPPER_TEXT)
	_lower = _window(bottom, LOWER_TEXT)
	_number = _window(bottom, NUMBER_TEXT)
	_number.colours(15, 2, 0)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 1, 2, 3)
	_close = bottom.sprite(cells, Motion.CLOSE, CLOSE_AT, 2, 0)
	_close.speed = Gen4Sprite.SPEED
	for index: int in ARROWS_AT.size():
		_arrows.append(bottom.sprite(cells, Motion.BACK, ARROWS_AT[index], 2, index + 1))
	_write_close()


func _window(surface: Gen4Surface, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = surface.window(TEXT_LAYER, area, TEXT_ROW)
	out.colours(1, 2, 0)
	return out


func _write_close() -> void:
	var label: Gen4Window = _window(bottom, CLOSE_TEXT)
	label.colours(15, 7, 0)
	label.fill(0)
	label.write_centred(Gen4Font.of(data, Gen4HeartGoldTouchList.FONT), _texts[Entry.CANCEL])


func _show_page() -> void: ## `ov113_021E5DA4`
	for window: Gen4Window in [_upper, _lower, _number]:
		window.fill(0)
	for icon: Gen4Sprite in _icons:
		icon.queue_free()
	_icons.clear()
	var note: int = page - (pages - notes_at(state.variable(LEVEL)))
	if page == 0:
		_show_cover()
	elif note < 0:
		_show_kinds(ON_A_PAGE * (page - 1))
	else:
		_lay(NOTE_MAPS)
		_show_note(_upper, NOTES[note][0])
		_show_note(_lower, NOTES[note][1])
	_print(_number, Gen4Text.filled(_texts[Entry.PAGE], {0: str(page + 1), 1: str(pages)}))
	_arrows[0].play(Motion.BACK + (2 if page == 0 else 0))
	_arrows[1].play(Motion.ON + (2 if page == pages - 1 else 0))


func _lay(maps: int) -> void:
	top.layer(PAPER_LAYER).load_map(files, ARCHIVE, maps)
	bottom.layer(PAPER_LAYER).load_map(files, ARCHIVE, maps + 1)


func _print(window: Gen4Window, text: String, at: Vector2i = Vector2i.ZERO, font: int = Gen4Font.SYSTEM) -> void:
	Gen4Printer.new(window, Gen4Font.of(data, font), text, at).finish()


func _show_cover() -> void:
	_lay(COVER_MAPS)
	_print(_upper, _texts[Entry.TITLE], Vector2i(0, 56))
	_upper.write_right(Gen4Font.of(data), state.player_name, NAME_RIGHT, 72)
	_print(_lower, _texts[Entry.NUMBER], Vector2i(4, 60))
	_print(_lower, Gen4Text.filled(_texts[Entry.KINDS], {0: Gen4SummaryText.padded(kinds.size(), 2)}), Vector2i(4, 76))


func _show_kinds(first: int) -> void:
	_lay(LIST_MAPS)
	for index: int in mini(kinds.size() - first, ON_A_PAGE):
		var form: int = kinds[first + index]
		var above: bool = index < ON_A_SCREEN
		var down := Vector2i(0, LINE * (index % ON_A_SCREEN))
		(_upper if above else _lower).write(Gen4Font.of(data), _texts[Entry.FIRST_KIND + form], KIND_X, down.y)
		var icon: Gen4Sprite = (top if above else bottom).sprite(Gen4Pics.icon(data, Gen4PokedexRecords.UNOWN, form), 0, (UPPER_ICON if above else LOWER_ICON) + down, 1, 0)
		icon.row = ICON_ROW + Gen4Pics.icon_row(data, Gen4PokedexRecords.UNOWN)
		_icons.append(icon)


func _show_note(window: Gen4Window, note: Vector3i) -> void: ## The characters found on a floor are in the Unown's own.
	if note.x > state.variable(LEVEL):
		return
	for entry: int in range(note.y, note.y + note.z):
		if entry == Entry.CHARACTERS:
			_print(window, _texts[entry], Vector2i(NOTE_AT.x, 0), Gen4Font.UNOWN)
		else:
			_print(window, _texts[entry], NOTE_AT)
