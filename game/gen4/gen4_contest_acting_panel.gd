class_name Gen4ContestActingPanel
extends RefCounted
## The acting round's lower screen (`ov17_0223F7E4`): the contest's name, or the four moves, or the three judges to
## choose from by the pen or by the keys.

const EXIT: int = 3 ## Beside the judges, back to the moves.
const NOTHING: int = -1
const BUTTONS: int = 0 ## Backgrounds.
const BACKDROP: int = 2
const EMPTY: int = 0xFFFF
const TITLE: Array[int] = [9, 31, 7, 8] ## The tiles, the colours, and what the two backgrounds show.
const PLAIN: Array[int] = [11, 40, EMPTY, 29]
const MOVES: Array[int] = [11, 40, 6, 29]
const JUDGES: Array[int] = [11, 40, 10, 29]
const TITLE_COLOURS := Vector2i(38, 2) ## By the kind of contest, and the row they go to.
const TITLES_AT: Array[int] = [127, 159]
const MOVE_GRID: Array = [[0, 1], [2, 3]]
const JUDGE_GRID: Array = [[0, 1, 2], [3, 3, 3]]
const MOVE_AREAS: Array[Rect2i] = [Rect2i(8, 8, 112, 88), Rect2i(136, 8, 112, 88), Rect2i(8, 104, 112, 88), Rect2i(136, 104, 112, 88)]
const JUDGE_AREAS: Array[Rect2i] = [Rect2i(0, 8, 80, 120), Rect2i(88, 8, 80, 120), Rect2i(176, 8, 79, 120), Rect2i(0, 136, 255, 56)]
const MOVE_TILES: Array[Rect2i] = [Rect2i(1, 0, 14, 12), Rect2i(17, 0, 14, 12), Rect2i(1, 12, 14, 12), Rect2i(17, 12, 14, 12)]
const JUDGE_TILES: Array[Rect2i] = [Rect2i(0, 0, 10, 16), Rect2i(11, 0, 10, 16), Rect2i(22, 0, 10, 16), Rect2i(0, 16, 32, 8)]
const GONE_TILES: Array[int] = [0x214, 0x211, 0x20E, 0x20B] ## How much farther on are those of a button without a move.
const PRESSED: Array[int] = [0x180, 0xC0] ## The same, for one all the way in and half out.
const MOVE_ROW: int = 4 ## Of colours: one for each button.
const USED_ROW: int = 8 ## What a button's colours are for a move that cannot be shown.
const KIND_COLOURS: Array[int] = [3, 4, 1, 2, 0]
const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(128, 0), Vector2i(0, 96), Vector2i(128, 96)] ## Of each move's button, for what is on it.
const MOVE_AT := Vector2i(19, 32)
const LINES_AT: Array[Vector2i] = [Vector2i(19, 64), Vector2i(19, 80)]
const ICON_AT := Vector2i(39, 48)
const HEARTS_AT := Vector2i(63, 52)
const ICON_TILES: Array[int] = [48, 52, 51, 53, 54]
const ICON := Vector2i(49, 50)
const HEART := Vector3i(45, 46, 47)
const HEAD := Vector3i(42, 43, 44)
const INKS := Vector3i(1, 2, 0)
const MOVE_INKS := Vector3i(1, 7, 8)
const JUDGE_INKS := Vector3i(1, 9, 10)
const TEXT_ROW: int = 3 ## Of the sprites' colours.
const CURSOR_ROW: int = 4
const FLASH: Array[int] = [10, 5, 0]

var page: Gen4ContestPage
var screen: Gen4Surface
var art: Gen4ContestArt
var rules: Gen4ContestActing
var known: Array[int] = [] ## The player's moves, 0 for none.
var _cursor: Gen4BattleCursor
var _parts: Array = [[], [], [], []] ## What is on each button.
var _map: PackedInt32Array
var _spots: Dictionary[Array, Vector2i] = {} ## Where the keys left each grid.


func _init(of: Gen4ContestPage, acting: Gen4ContestActing, moves: Array[int]) -> void:
	page = of
	screen = of.bottom
	art = of.art
	rules = acting
	known = moves
	screen.set_priority(BUTTONS, 2)
	screen.set_priority(BACKDROP, 3)
	art.sprite_colours(screen.sprite_colours, 4, 0, 3)
	art.sprite_colours(screen.sprite_colours, 9, TEXT_ROW, 1)
	_cursor = Gen4BattleCursor.new(page, CURSOR_ROW, 0, 5)
	show_title()


func step() -> void:
	_cursor.step()


func _open(look: Array[int]) -> void: ## `ov17_0223F9C4`
	_empty()
	art.colours(screen.colours, look[1])
	for part: Array in [[BUTTONS, look[2]], [BACKDROP, look[3]]]:
		var layer: Gen4Layer = screen.layer(part[0])
		layer.visible = part[1] != EMPTY
		if layer.visible:
			art.tiles(layer, look[0])
			art.map(layer, part[1])
	_map = screen.layer(BUTTONS).entries.duplicate()


func _empty() -> void:
	for button: Array in _parts:
		for part: Node2D in button:
			part.queue_free()
		button.clear()


func show_title() -> void: ## `ov17_0223FBD4`
	_open(TITLE)
	var titles: Array[String] = [page.contest.rank_title(), page.contest.kind_title()]
	for index: int in titles.size():
		_write(0, titles[index], Vector2i(Gen4Surface.SIZE.x / 2, TITLES_AT[index]), INKS, Gen4Font.SYSTEM, true)
	art.colours(screen.colours, TITLE_COLOURS.x, TITLE_COLOURS.y, 1, page.contest.kind)


func _write(button: int, text: String, at: Vector2i, inks: Vector3i, font: int, centred: bool = false) -> void:
	var how: Dictionary = {"inks": inks, "row": TEXT_ROW, "order": 50, "font": font, "centred": centred}
	(_parts[button] as Array).append(Gen4ContestLabel.on(screen, page.data, text, at, how))


func _put(button: int, members: Vector3i, at: Vector2i, row: int, order: int) -> void:
	(_parts[button] as Array).append(art.sprite(screen, members, at, row, Vector2i(1, order)))


# --- The moves -------------------------------------------------------------------------------------------------

func ask_move() -> int: ## Which of the four.
	_open(PLAIN)
	await page.ticked
	_open(MOVES)
	var kinds: PackedByteArray = Gen4Tables.of(page.files, &"contest_button_colours")
	var used: PackedByteArray = screen.colours.bytes.slice(USED_ROW * Gen4Palette.ROW * 4, (USED_ROW + 1) * Gen4Palette.ROW * 4)
	for slot: int in known.size():
		if known[slot] == 0:
			_shift(MOVE_TILES[slot].grow_individual(0, -1, 0, 0), GONE_TILES[slot])
			screen.colours.put(used, (MOVE_ROW + slot) * Gen4Palette.ROW)
			continue
		var kind: int = rules.kind_of(known[slot])
		var colours: PackedByteArray = used if not allows(slot) else Nds2d.colours(kinds, KIND_COLOURS[kind] * Gen4Palette.ROW * 2, Gen4Palette.ROW)
		screen.colours.put(colours, (MOVE_ROW + slot) * Gen4Palette.ROW)
		_show_move(slot, kind)
	if known[MOVE_GRID[_spot(MOVE_GRID).y][_spot(MOVE_GRID).x]] == 0:
		_spots[MOVE_GRID] = Vector2i.ZERO
	return await _ask(MOVE_GRID, MOVE_AREAS, MOVE_TILES, allows)


func allows(slot: int) -> bool: ## No move twice in a row; where there is no other the cartridge waits forever, which is not kept.
	var others: Callable = func(move: int) -> bool: return rules.allows(Gen4SuperContest.PLAYER, move)
	return known[slot] != 0 and (rules.allows(Gen4SuperContest.PLAYER, known[slot]) or not known.any(others))


func _show_move(slot: int, kind: int) -> void: ## `ov17_0223FCAC`
	var from: Vector2i = CORNERS[slot]
	var effect: int = rules.effect_of(known[slot])
	_write(slot, page.data.gen4_names(&"move_names")[known[slot]], from + MOVE_AT, MOVE_INKS, Gen4Font.SUBSCREEN)
	var table: PackedByteArray = Gen4Tables.of(page.files, &"contest_effects")
	for line: int in LINES_AT.size():
		_write(slot, page.data.gen4_names(&"contest_effects")[table.decode_u16(effect * Gen4ContestActing.EFFECT_ROW + line * 2)], from + LINES_AT[line], INKS, Gen4Font.SYSTEM)
	_put(slot, Vector3i(ICON_TILES[kind], ICON.x, ICON.y), from + ICON_AT, 1, 48)
	var appeal: int = rules.appeal(effect)
	for heart: int in absi(appeal) / Gen4ContestActing.HEART:
		_put(slot, HEART, from + HEARTS_AT + Vector2i(heart * 8, 0), int(appeal < 0), 49)


# --- The judges ------------------------------------------------------------------------------------------------

func ask_judge() -> int: ## Which of the three, or [constant EXIT].
	_open(JUDGES)
	for judge: int in Gen4ContestActing.JUDGES:
		_write(judge, page.contest.judge_name(judge), Vector2i(40 + 88 * judge, 72), JUDGE_INKS, Gen4Font.SUBSCREEN, true)
	_write(EXIT, page.contest.lines[Gen4SuperContest.EXIT_TEXT], Vector2i(128, 164), JUDGE_INKS, Gen4Font.SUBSCREEN, true)
	_put(Gen4SuperContest.HEAD_JUDGE, HEAD, Vector2i(40 + 88 * Gen4SuperContest.HEAD_JUDGE, 96), 0, 49)
	return await _ask(JUDGE_GRID, JUDGE_AREAS, JUDGE_TILES, func(_button: int) -> bool: return true)


# --- Buttons ---------------------------------------------------------------------------------------------------

func _spot(grid: Array) -> Vector2i:
	return _spots.get(grid, Vector2i.ZERO)


func _ask(grid: Array, areas: Array[Rect2i], tiles: Array[Rect2i], allowed: Callable) -> int:
	var spot: Vector2i = _spot(grid)
	if _cursor.shown:
		_cursor.frame(areas[grid[spot.y][spot.x]])
	while true:
		await page.ticked
		var pressed: int = areas.find_custom(func(area: Rect2i) -> bool: return page.pad.touched_in(area))
		var by_pen: bool = pressed >= 0
		if not by_pen:
			if _cursor.wakes(page.pad) or not _cursor.shown:
				_cursor.frame(areas[grid[spot.y][spot.x]])
				continue
			var way: int = Gen4BattleCursor.way(page.pad)
			var next: Vector2i = spot if way < 0 else Gen4BattleCursor.across(grid, spot, way, [])
			if next != spot:
				spot = next
				page.sound(Gen4BattleCursor.SOUND)
				_cursor.frame(areas[grid[spot.y][spot.x]])
			elif page.pad.hit(PokeButton.A):
				pressed = grid[spot.y][spot.x]
			elif page.pad.hit(PokeButton.B) and grid == JUDGE_GRID:
				pressed = EXIT
		if pressed >= 0 and allowed.call(pressed):
			_leave(by_pen)
			_remember(grid, pressed)
			page.sound(&"SEQ_SE_DP_DECIDE")
			await _press(pressed, tiles[pressed], pressed + (MOVE_ROW if grid == MOVE_GRID else 0))
			return pressed
	return NOTHING


func _leave(by_pen: bool) -> void: ## After a key, the next question is asked with the cursor up.
	if by_pen:
		_cursor.hide()
	else:
		_cursor.clear()


func _remember(grid: Array, button: int) -> void:
	if grid == JUDGE_GRID and button == EXIT:
		return
	for y: int in grid.size():
		if button in (grid[y] as Array):
			_spots[grid] = Vector2i((grid[y] as Array).find(button), y)
			return


func _shift(area: Rect2i, by: int) -> void: ## `ov17_022403B0`
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			screen.layer(BUTTONS).put_entry(x, y, _map[y * 32 + x] + by)


func _press(button: int, area: Rect2i, row: int) -> void: ## `ov17_0224051C`, `ov17_02240658`: in and out again, while its colours flash.
	var plain: PackedByteArray = screen.colours.bytes.duplicate()
	var moves: Dictionary[int, Vector2i] = {0: Vector2i(PRESSED[0], -2), 2: Vector2i(PRESSED[1], 1)}
	for step: int in 4:
		if moves.has(step):
			_shift(area, moves[step].x)
			for part: Node2D in _parts[button]:
				part.position.y += moves[step].y
		if step < FLASH.size():
			screen.colours.blend(row * Gen4Palette.ROW, Gen4Palette.ROW, Color.WHITE, FLASH[step], plain)
		await page.ticked
	_empty()
