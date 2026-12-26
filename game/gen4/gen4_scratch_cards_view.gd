class_name Gen4ScratchCardsView
extends RefCounted

## The two screens of the Scratch-Off Cards: four cards to choose from on the lower one, then the chosen one over both,
## what each icon wins above and the nine cells below.

const ARCHIVE: StringName = &"scratch"
enum Row { MONS = 0, CARDS = 5, BOXES = 9, POPUP = 13 } ## Of the lower sprites' colours.
enum Box { CANCEL, NEXT, PAIR, PLATE }
const FILM: int = 0 ## Backgrounds, below
const CARD: int = 1
const TEXT: int = 2
const NAMES: int = 0 ## and above.
const LIST: int = 2
const TABLE: int = 3
const FILES: Dictionary = {CARD: [4, 6, 2], FILM: [7, 9, 1], LIST: [38, 40, 2], TABLE: [35, 37, 3]} ## Tiles, map and priority.
const WIDE: int = 64
const WHOLE := Rect2i(0, 0, 32, 24)
const LOW_ROW: int = 4 ## The first card's colours, on either screen.
const TOP_ROW: int = 1
const GLOWS: int = 22 ## The first of eight files with the boxes' colours.
const GLOWING: int = 8
const PAIR_ROW: int = 3
const CHOICES: int = 4
const CHOICE_AT := Vector2i(0, 36)
const CHOICE_APART: int = 56
const MIDWAY: Array = [[9, 9, 9, 8, 7, 6, 5, 4], [2, 2, 2, 1, 1, 1, 1, 1], [-8, -8, -8, -7, -7, -6, -5, -4], [-18, -16, -15, -14, -13, -12, -10, -8]] ## `xCardCenteringSteps`
const RISES: int = 4
const GROWS: float = 1.0 / 16.0
const ICON_AT := Vector2i(60, 26)
const ICON_APART: int = 42
const CELL_AT := Vector2i(57, 18)
const CELL_APART := Vector2i(67, 48)
const PAIR_AT := Vector2i(-36, -10) ## From a cell's icon.
const WON_AT := Vector2i(52, 68)
const WON_APART: int = 56
const POPUP_AT := Vector2i(38, 56)
const PLATE_AT := Vector2i(68, 68)
const BUTTON_AT: Array[Vector2i] = [Vector2i(88, 160), Vector2i(68, 160)]
const BEHIND: int = 20 ## The order of the cards at rest, the first the nearest.
const PACE: float = 1.0 ## `Sprite_SetAnimSpeed`
const AWAY: int = 256

var choices: Array[Gen4Sprite] = []
var popup: Gen4Sprite
var _page: Gen4Page
var _mons: Gen4Cells
var _icons: Array[Gen4Sprite] = []
var _hidden: Array[Gen4Sprite] = [] ## In the cells.
var _pair: Array[Gen4Sprite] = []
var _won: Array[Gen4Sprite] = []
var _plate: Gen4Sprite
var _button: Gen4Sprite
var _glows: Array[PackedByteArray] = []
var _whole := PackedByteArray() ## The film, untouched.
var _film := PackedByteArray()


func _init(page: Gen4Page) -> void:
	_page = page
	page.top.colours.load(page.files, ARCHIVE, 34, 0, 5)
	page.bottom.colours.load(page.files, ARCHIVE, 0, 0, 10)
	for number: int in [FILM, CARD]:
		_paint(page.bottom, number)
	for number: int in [LIST, TABLE]:
		_paint(page.top, number)
	page.bottom.set_priority(TEXT, 0)
	_whole = page.bottom.layer(FILM).tiles
	show_card(false)
	_dress_sprites()


func _paint(on: Gen4Surface, number: int) -> void:
	var from: Array = FILES[number]
	var layer: Gen4Layer = on.layer(number)
	if number != TABLE:
		layer.resize(WIDE, 32)
	layer.load_tiles(_page.files, ARCHIVE, from[0])
	layer.load_map(_page.files, ARCHIVE, from[1])
	on.set_priority(number, from[2])


func _dress_sprites() -> void:
	var low: Gen4Surface = _page.bottom
	low.sprite_colours.load(_page.files, ARCHIVE, 33, Row.MONS, 5)
	low.sprite_colours.load(_page.files, ARCHIVE, 13, Row.CARDS, 4)
	low.sprite_colours.load(_page.files, ARCHIVE, 17, Row.BOXES, 4)
	low.sprite_colours.load(_page.files, ARCHIVE, 21, Row.POPUP, 1)
	_page.top.sprite_colours.load(_page.files, ARCHIVE, 33, 0, 5)
	for number: int in GLOWING:
		_glows.append(Nds2d.palette(_page.files.unpacked(ARCHIVE, GLOWS + number)))
	_mons = Gen4Cells.open(_page.files, ARCHIVE, 32, 31, 30)
	var boxes: Gen4Cells = Gen4Cells.open(_page.files, ARCHIVE, 16, 15, 14)
	for icon: int in Gen4ScratchCard.ICONS:
		_icons.append(_hide(_page.top.sprite(_mons, icon, ICON_AT)))
	for cell: int in Gen4ScratchCard.CELLS:
		_hidden.append(_hide(low.sprite(_mons, 0, _cell(cell), 2, 10)))
	for number: int in CHOICES:
		choices.append(low.sprite(Gen4Cells.open(_page.files, ARCHIVE, 12, 11, 10), number, _choice(number, -AWAY), 1, BEHIND + number))
		choices[-1].row = Row.CARDS
	for number: int in 2:
		_pair.append(_hide(low.sprite(Gen4Cells.open(_page.files, ARCHIVE, 16, 15, 14).one_row(), Box.PAIR, Vector2i.ZERO, 2, 11), Row.BOXES + PAIR_ROW))
	_button = _hide(low.sprite(boxes, Box.NEXT, BUTTON_AT[Box.NEXT], 1, 0), Row.BOXES)
	_plate = _hide(low.sprite(boxes, Box.PLATE, PLATE_AT, 1, 0), Row.BOXES)
	popup = _hide(low.sprite(Gen4Cells.open(_page.files, ARCHIVE, 20, 19, 18), 0, POPUP_AT, 0, 10), Row.POPUP)
	for number: int in Gen4ScratchCard.TRIES:
		_won.append(_hide(low.sprite(_mons, 0, _winner(number))))


func _hide(sprite: Gen4Sprite, row: int = Row.MONS) -> Gen4Sprite:
	sprite.row = row
	sprite.visible = false
	return sprite


# --- Choosing -----------------------------------------------------------------------------------------------------

func _choice(number: int, aside: int) -> Vector2i:
	return CHOICE_AT + Vector2i(number * CHOICE_APART + aside, 0)


func place_choice(number: int, aside: int) -> void:
	choices[number].position = _choice(number, aside)
	choices[number].scale = Vector2.ONE
	choices[number].z_index = Gen4Surface.depth(1, BEHIND + number)


func raise_choice(number: int) -> void:
	choices[number].z_index = Gen4Surface.depth(1, 0)


func grow_choice(number: int, step: int) -> void:
	choices[number].position += Vector2(MIDWAY[number][step], -RISES) + (Gen4Sprite.CORNER - Gen4Sprite.WITHIN if step == 0 else Vector2.ZERO)
	choices[number].scale += Vector2(GROWS, GROWS)


func close_choices() -> void:
	for card: Gen4Sprite in choices:
		card.queue_free()
	choices.clear()


# --- The card played ----------------------------------------------------------------------------------------------

func _cell(cell: int) -> Vector2i:
	return CELL_AT + Vector2i(cell % Gen4ScratchCard.ACROSS, cell / Gen4ScratchCard.ACROSS) * CELL_APART


func _winner(number: int) -> Vector2i:
	return WON_AT + Vector2i(number * WON_APART, 0)


func show_card(on: bool) -> void:
	_page.bottom.layer(FILM).visible = on
	_page.bottom.layer(CARD).visible = on
	_page.top.layer(LIST).visible = on
	if on:
		_film = _whole.duplicate()
		_page.bottom.layer(FILM).put_tiles(_film)


func deal(card: Gen4ScratchCard, choice: int) -> void: ## [param card] as the one that was [param choice] of the four.
	_page.bottom.layer(CARD).repaint(WHOLE, LOW_ROW + choice)
	_page.top.layer(LIST).repaint(WHOLE, TOP_ROW + choice)
	for cell: int in _hidden.size():
		_hidden[cell].play(card.cells[cell])
	for sprite: Gen4Sprite in _icons + _hidden:
		sprite.visible = true


func slide_card(aside: int) -> void: ## The paper alone, [param aside] from where it is played.
	for layer: Gen4Layer in [_page.bottom.layer(FILM), _page.bottom.layer(CARD), _page.top.layer(LIST)]:
		layer.scroll = Vector2i(-aside, 0)


func slide_icons(aside: int) -> void: ## What is printed on it.
	for icon: int in _icons.size():
		_icons[icon].position = ICON_AT + Vector2i(aside, icon * ICON_APART)
	for cell: int in _hidden.size():
		_hidden[cell].position = _cell(cell) + Vector2i(aside, 0)


func show_plate(on: bool) -> void:
	_plate.visible = on


func show_button(look: Box) -> void:
	_button.position = BUTTON_AT[look]
	_button.play(look)
	_button.visible = true
	press_button(false)


func press_button(on: bool) -> void:
	_button.speed = PACE if on else 0.0
	_button.play(_button.sequence, true)


func hide_button() -> void:
	_button.visible = false


func wear_off(cell: int, spots: Array[Vector2i]) -> void:
	var area: Rect2i = Gen4ScratchCard.film_of(cell).grow_individual(0, 0, 1, 1)
	for spot: Vector2i in spots:
		if area.has_point(spot):
			for y: int in range(spot.y - Gen4ScratchCard.NIB, spot.y + Gen4ScratchCard.NIB):
				for x: int in range(spot.x - Gen4ScratchCard.NIB, spot.x + Gen4ScratchCard.NIB):
					_film[(y >> 3 << 5 | x >> 3) << 6 | (y & 7) << 3 | x & 7] = 0
	_page.bottom.layer(FILM).put_tiles(_film)


func clear_film() -> void:
	_page.bottom.layer(FILM).visible = false


func light_pair(card: Gen4ScratchCard, clock: int) -> void:
	for number: int in _pair.size():
		_pair[number].position = _cell(card.opened[number]) + PAIR_AT
		_pair[number].visible = true
	_page.bottom.sprite_colours.put(_glows[clock % GLOWING], Row.BOXES * Gen4Palette.ROW, 4 * Gen4Palette.ROW)


func hide_pair() -> void:
	for box: Gen4Sprite in _pair:
		box.visible = false


# --- The prize ----------------------------------------------------------------------------------------------------

func show_win(card: Gen4ScratchCard) -> void:
	show_plate(true)
	for number: int in _won.size():
		_won[number].play(card.shown()[number])
		_won[number].visible = true
	popup.visible = true
	popup.speed = PACE
	popup.play(0, true)


func turn_dittos(card: Gen4ScratchCard, icon: int, coarse: int) -> void: ## Each as [param icon], in squares [param coarse] dots wider than one. They are the screen's, not the sprite's.
	var image: Image = _mons.image(int((_mons.sequences[icon]["frames"] as Array)[0]["cell"]))
	var offset: Vector2i = _mons.offset(int((_mons.sequences[icon]["frames"] as Array)[0]["cell"]))
	for number: int in _won.size():
		if card.shown()[number] == Gen4ScratchCard.DITTO:
			var corner: Vector2i = _winner(number) + offset
			_won[number].show_cells(Gen4Cells.picture(coarsened(image, corner, coarse + 1), image.get_width(), image.get_height()))
			_won[number].position = corner + image.get_size() / 2


static func coarsened(image: Image, corner: Vector2i, grain: int) -> PackedByteArray:
	var from: PackedByteArray = image.get_data()
	var size: Vector2i = image.get_size()
	var out := PackedByteArray()
	out.resize(from.size())
	for y: int in size.y:
		var source_y: int = y - (corner.y + y) % grain
		for x: int in size.x:
			var source_x: int = x - (corner.x + x) % grain
			if source_x >= 0 and source_y >= 0:
				out[y * size.x + x] = from[source_y * size.x + source_x]
	return out


func hide_win() -> void:
	popup.visible = false
	for number: int in _won.size():
		_won[number].visible = false
		_won[number].show_cells(_mons)
		_won[number].position = _winner(number)
