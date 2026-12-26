class_name Gen4RecorderPrints
extends RefCounted

## The Vs. Recorder's Frontier record: the five prints with whom they were won from, which turn in and out, and the
## Battle Points (`ov62_02236CBC.c`).

const FIRST_VAR: Dictionary = {&"platinum": 0x404F, &"heartgold": 0x404D} ## `VAR_BATTLE_TOWER_PRINT_STATE`: Tower, Factory, Hall, Castle and Arcade,
const PLACES: Array[int] = [0, 1, 4, 3, 2] ## which are shown in another order.
const FIRST_WON: Dictionary = {&"platinum": 1, &"heartgold": 2} ## Of a print's states,
const SILVER: Dictionary = {&"platinum": [2], &"heartgold": [2, 3]} ## and which are shown in grey. In 1 and 3 the next is being fought for, which only HeartGold knows.
const PRINTS: Array[int] = [107, 108, 109, 110, 111, 130, 135] ## Archive members, by colour.
const PRINT_CELLS: Array[int] = [64, 38, 39]
const PRINT_ROWS := Vector2i(4, 6)
const UNKNOWN: int = 5
const BRAINS: Array[Vector2i] = [Vector2i(126, 125), Vector2i(292, 291), Vector2i(298, 297), Vector2i(91, 92), Vector2i(294, 293)] ## Pictures and their colours.
const PAIR: int = 3 ## The two of the Castle are in the Recorder's own archive,
const PAIR_CELLS := Vector2i(89, 90)
const BRAINS_ROW: int = 10
const PLAYER_ROW: int = 15
const PLAYER_BY := Vector2i(-32, -2)
const BRAIN_BY := Vector2i(16, -2)

const TILES: int = 62
const MAP: int = 68
const DIGITS: Array[int] = [66, 71, 72]
const DIGITS_ROW: int = 4
const DIGITS_AT := Vector2i(88, 72)
const DIGIT_WIDTH: int = 16
const DIGIT_COUNT: int = 4
const POINTS_SIGN: int = 10
const EXIT_CELLS: Array[int] = [50, 28, 29]
const EXIT := Rect2i(81, 153, 95, 23)
const LIT: int = Gen4RecorderPage.BUTTONS_LIT | 1 << DIGITS_ROW
const PAGE_ROWS: int = 0x4018

const MIDDLE := Vector2i(128, 106)
const RADII: Array[int] = [64, 64, 52, 52, 64]
const APART: int = 72
const FULL_TURN: int = 360
const TURN: int = 20
const SMALL: float = 0.2
const GROWTH: float = 0.05
const SETTLED: Array[Vector2i] = [Vector2i(128, 42), Vector2i(189, 87), Vector2i(172, 134), Vector2i(83, 134), Vector2i(66, 87)]

var _page: Gen4RecorderPage
var _prints: Array[Array] = [] ## For each the player, the brain and the print itself.
var _won: Array[bool] = []
var _points: Array[Gen4Sprite] = []
var _exit: Gen4RecorderButton


func _init(page: Gen4RecorderPage) -> void:
	_page = page


func show() -> void:
	_page.sound(&"SEQ_SE_PL_BREC20")
	await _begin()
	await _turn(true)
	await _page.clock.until(func() -> bool: return _page.pad.touched_in(EXIT))
	_page.sound(Gen4RecorderPage.ACCEPT)
	await _page.clock.steps(1)
	_page.sound(&"SEQ_SE_PL_BREC21")
	await _turn(false)
	await _end()


func _begin() -> void:
	for sixteenths: int in range(2, Gen4RecorderPage.WHOLE + 1, 2):
		await _page.clock.steps(1)
		_page.pale_menu(sixteenths)
	await _page.clock.steps(2)
	_page.show_buttons(false)
	_page.dots[0].show(false)
	_page.swapped = false
	_page.load_rows(Gen4RecorderPage.Part.SECOND_SPRITES, Gen4RecorderPage.PAPERS[_page.recorder.colour()], DIGITS_ROW, 1)
	_page.shade(Gen4RecorderPage.Part.SECOND_SPRITES, LIT, Gen4RecorderPage.WHOLE, _page.light)
	await _page.clock.steps(Gen4RecorderVideo.LOADING)
	_page.second.layer(2).load_tiles(_page.files, Gen4Recorder.ARCHIVE, TILES)
	_page.second.layer(2).load_map(_page.files, Gen4Recorder.ARCHIVE, MAP)
	_page.second.layer(2).mix(0, Gen4RecorderVideo.UNDER.x)
	_page.second.layer(2).visible = true
	_exit = _page.exit_button(EXIT_CELLS, Gen4RecorderVideo.EXIT_AT, Gen4RecorderVideo.Said.EXIT)
	_add_points()
	_add_prints()


func _end() -> void:
	await _page.clock.steps(1)
	for made: Array in _prints + [_points]:
		for each: Gen4Sprite in made:
			_page.discard(each)
	_exit.discard()
	_page.second.drop(2)
	_page.second.set_priority(2, Gen4RecorderPage.PRIORITIES[2])
	_page.second.layer(2).visible = false
	await _page.clock.steps(1)
	_page.swapped = true
	_page.restore_menu()
	await _page.clock.steps(1)
	_page.shade(Gen4RecorderPage.Part.SECOND, PAGE_ROWS, 0, _page.light)
	for sixteenths: int in range(Gen4RecorderPage.WHOLE - 2, -1, -2):
		await _page.clock.steps(1)
		_page.pale_menu(sixteenths)
	await _page.clock.steps(1)


# --- What is on it --------------------------------------------------------------------------------------------------

func _add_points() -> void:
	var cells: Gen4Cells = Gen4Cells.open(_page.files, Gen4Recorder.ARCHIVE, DIGITS[0], DIGITS[1], DIGITS[2])
	var number: String = str(int(_page.state.extra.get("battle_points", 0))).lpad(DIGIT_COUNT, " ")
	for index: int in DIGIT_COUNT + 1:
		var digit: int = POINTS_SIGN if index == DIGIT_COUNT else int(number[index])
		_points.append(_page.second.sprite(cells, digit, DIGITS_AT + Vector2i(DIGIT_WIDTH * index, 0), 0, index))
		_points[index].row = DIGITS_ROW
		_points[index].visible = index == DIGIT_COUNT or number[index] != " "


func _add_prints() -> void:
	var colours: Gen4Palette = _page.first.sprite_colours
	var own: Vector2i = Gen4RecorderSides.PLAYERS[clampi(_page.state.gender, 0, 1)]
	var player: Gen4Cells = _trainer(own)
	colours.load(_page.files, Gen4RecorderSides.TRAINERS, own.y, PLAYER_ROW, 1)
	colours.load(_page.files, Gen4Recorder.ARCHIVE, PRINTS[_page.recorder.colour()], PRINT_ROWS.x, PRINT_ROWS.y)
	var print_cells: Gen4Cells = Gen4Cells.open(_page.files, Gen4Recorder.ARCHIVE, PRINT_CELLS[0], PRINT_CELLS[1], PRINT_CELLS[2]).one_row()
	var family: StringName = Gen4Layout.family(_page.data.id)
	for index: int in PLACES.size():
		var won: int = _page.state.variable(int(FIRST_VAR[family]) + PLACES[index])
		_won.append(won >= int(FIRST_WON[family]))
		var cell: int = PLACES[index] if _won[index] else UNKNOWN
		var archive: StringName = Gen4Recorder.ARCHIVE if index == PAIR else Gen4RecorderSides.TRAINERS
		colours.load(_page.files, archive, BRAINS[index].y, BRAINS_ROW + index, 1)
		var brain: Gen4Cells = Gen4Cells.open(_page.files, archive, BRAINS[index].x, PAIR_CELLS.x, PAIR_CELLS.y).one_row() if index == PAIR else _trainer(BRAINS[index])
		_prints.append([_sprite(player, 1, index, PLAYER_ROW), _sprite(brain, 0 if index == PAIR else 1, PLACES.size() + index, BRAINS_ROW + index),
			_sprite(print_cells, cell, 2 * PLACES.size() + index, PRINT_ROWS.x + cell)])
		if won in SILVER[family]:
			_grey(colours, PRINT_ROWS.x + cell)


func _trainer(members: Vector2i) -> Gen4Cells:
	return Gen4Cells.open(_page.files, Gen4RecorderSides.TRAINERS, members.x, Gen4RecorderSides.TRAINER_CELLS[0], Gen4RecorderSides.TRAINER_CELLS[1]).one_row()


func _sprite(cells: Gen4Cells, sequence: int, order: int, row: int) -> Gen4Sprite:
	var out: Gen4Sprite = _page.first.sprite(cells, sequence, Vector2i.ZERO, 0, order)
	out.row = row
	out.visible = false
	return out


static func _grey(colours: Gen4Palette, row: int) -> void: ## `ov62_022370D4`
	for index: int in range(row * Gen4Palette.ROW, (row + 1) * Gen4Palette.ROW):
		var now: Color = colours.colour(index)
		var light: int = roundi(now.r * 31) * 76 + roundi(now.g * 31) * 151 + roundi(now.b * 31) * 29 >> 8
		colours.set_colour(index, Gen4Palette.colour_of(light << 10 | light << 5 | light))


# --- Turning --------------------------------------------------------------------------------------------------------

func _turn(comes: bool) -> void: ## `ov62_022375A4`, and `ov62_022376C4` for the way out.
	var steps: int = FULL_TURN / TURN
	for time: int in range(1, steps + 1):
		await _page.clock.steps(1)
		var size: float = SMALL + GROWTH * time if comes else 1.0 - GROWTH * time
		for index: int in _prints.size():
			var angle: int = (index * APART + time * TURN) % FULL_TURN
			var way := Vector2i(Gen4Recorder.sine(angle) * (1 if comes else -1), -Gen4Recorder.cosine(angle)) * RADII[index]
			var last: bool = time == steps
			_place(index, SETTLED[index] * NdsFixed.ONE if last else MIDDLE * NdsFixed.ONE + way, 1.0 if comes and last else size, comes or not last)
		_blend(time, comes)


func _place(index: int, at: Vector2i, size: float, seen: bool) -> void: ## [param at] in 4096ths, less than a dot of which only the print itself keeps.
	var whole := Vector2i(at.x >> NdsFixed.SHIFT, at.y >> NdsFixed.SHIFT)
	for part: int in 3:
		var sprite: Gen4Sprite = _prints[index][part]
		sprite.position = whole + ([PLAYER_BY, BRAIN_BY, Vector2i.ZERO] as Array[Vector2i])[part]
		sprite.enlarged = Vector2(size, size)
		sprite.visible = seen and (part == 2 or _won[index])
	if size != 1.0:
		(_prints[index][2] as Gen4Sprite).about = Vector2(at - whole * NdsFixed.ONE) / NdsFixed.ONE / (1.0 - size)


func _blend(time: int, comes: bool) -> void:
	var own: int = mini(time * 2, Gen4RecorderVideo.SEEN) if comes else maxi(Gen4RecorderVideo.SEEN - time, 0)
	_page.second.layer(2).mix(own, Gen4RecorderVideo.UNDER.x - own * Gen4RecorderVideo.UNDER.y)
	var before: int = mini((time - 1) * 2, Gen4RecorderPage.WHOLE) # The sprites' colours are seen a step later.
	_page.shade(Gen4RecorderPage.Part.SECOND_SPRITES, LIT, Gen4RecorderPage.WHOLE - before if comes else before, _page.light)
	if not comes:
		_page.shade(Gen4RecorderPage.Part.SECOND, PAGE_ROWS, mini(time * 2, Gen4RecorderPage.WHOLE), _page.light)
