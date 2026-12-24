class_name Gen3ContestBoard
extends RefCounted # The results' picture, contest_util.c's: the four rows with their points and bars, the text that slides along the bottom and the winner's banner.

enum Slide { AWAY, ENTERING, THERE, LEAVING }

const SEATS: int = Gen3ContestEffects.SEATS
const MOST_POINTS: int = 10
const FLASHING: int = 6 * 16 # The bank of the stars and hearts.
const FLASHES: Array[Vector2i] = [Vector2i(11, 0x2ECE), Vector2i(8, 0x7FFF), Vector2i(14, 0x77BE)]
const ICON_BANK: int = 10
const ICON_TILE: int = 0x200
const ICON_BYTES: int = 0x180
const STAR: int = 0x60B2 # Unearned; the next is counted, and the one after is still to be.
const HEART: int = 0x60A2
const BLACK_HEART: int = 0x60A6
const POINTS_AT := Vector2i(19, 5)
const ROW: int = 3
const BAR_CELLS: int = 11
const LONGEST: int = BAR_CELLS * 8
const BAR_TILE: int = 0x504C
const PLACE_TILE: int = 0x5043
const TITLE_AT := Vector2i(5, 1)
const RANKS: Dictionary = {&"emerald": [Rect2i(0, 0, 10, 2), Rect2i(0, 2, 10, 2), Rect2i(0, 4, 10, 2), Rect2i(0, 6, 10, 2)], &"ruby": [Rect2i(0, 0, 9, 2), Rect2i(9, 0, 8, 2), Rect2i(17, 0, 8, 2), Rect2i(0, 2, 9, 2)]}
const TITLES: Array[Rect2i] = [Rect2i(17, 2, 10, 2), Rect2i(0, 4, 11, 2), Rect2i(11, 4, 10, 2), Rect2i(21, 4, 10, 2), Rect2i(0, 6, 10, 2)] # Ruby's, by category.
const WINNER_BANK: int = 9
const WINNER_GLOW: int = 0x6F8D
const TEXT_TOP: int = 128
const TEXT_AWAY: int = 240
const TEXT_GONE: int = -256
const TEXT_SPEED: int = 1088
const BANNER: int = 32 # Half of its height.
const FULL_WIDTH: int = 240
const PICTURE := {"shape": 0, "size": 3, "priority": 0}
const SCRAP := {"shape": 0, "size": 0, "priority": 0}
const MOST_SCRAPS: int = 40
const SCRAP_KINDS: int = 17
const SE_PIN: int = 21
const SE_BOO: int = 22
const SE_PLACE: int = 24

var stage := Gen3BattleStage.new()
var contest: Gen3Contest
var sounds: Array[Dictionary] = []
var slide: Slide = Slide.AWAY
var flashing: bool = false
var placed: int = 0 # Standings shown.
var growing: int = 0 # Bars on the move.
var picture_state: Slide = Slide.AWAY
var _data: GameData
var _engine: StringName
var _pictures: Gen3Assets
var _font: Gen3Font
var _stream: Gen3Random
var _bars: Array[int] = [0, 0, 0, 0]
var _lengths: Array[Vector2i] = [] # What each round's points fill of a bar.
var _box: Image
var _box_x: int = TEXT_AWAY
var _box_target: int = 0
var _box_rest: int = 0
var _box_stays: int = -1
var _scraps: Gen3TileSheet
var _picture: Gen3BattleSprite
var _tidied: bool = false


func _init(data: GameData, rules: Gen3Contest, font: Gen3Font, stream: Gen3Random) -> void:
	_data = data
	_engine = Gen3FieldInput.ENGINES[data.id]
	contest = rules
	_font = font
	_stream = stream
	_pictures = data.gen3_assets(&"contest")
	_lengths = lengths(contest)
	stage.window_on = 3
	stage.window_out = 0x2E
	stage.win_h[1] = FULL_WIDTH
	stage.win_v[1] = TEXT_TOP << 8 | TEXT_TOP + 32
	_load_colors()
	_load_layers()
	_write_title()
	for index: int in SEATS:
		_write_row(index)
	for bg: int in 4:
		stage.layers[bg].changed()
	stage.create_task(_drift, 20)


func close() -> void:
	for sprite: Gen3BattleSprite in stage.sprites:
		sprite.callback = Callable()
	for task: Gen3BattleTask in stage.tasks:
		task.run = Callable()


func _load_colors() -> void:
	stage.palette.load(_pictures.bytes("results_palette"), 0)
	stage.palette.load(_ink(), 15 * 16)
	for index: int in SEATS:
		stage.palette.load(Gen3Pictures.icon_palette(_data, contest.seats[index].row()), (ICON_BANK + index) * 16)


func _ink() -> PackedByteArray:
	return (_pictures.bytes("text_palette") if _engine == &"emerald" else _data.gen3_assets(&"ui").bytes("text_palette")).slice(0, 32)


func _load_layers() -> void:
	var tiles: PackedByteArray = _pictures.bytes("results_tiles").duplicate()
	tiles.resize((ICON_TILE + SEATS * 16) * GbaTiles.TILE_BYTES)
	var blank := PackedByteArray()
	blank.resize(0x800)
	var maps: Array[PackedByteArray] = [_pictures.bytes("results_banner_map"), blank, _pictures.bytes("results_map"), _pictures.bytes("results_back_map")]
	for bg: int in 4:
		stage.layers[bg] = Gen3ContestLayer.new()
		stage.layers[bg].fill(tiles, maps[bg].slice(0, 0x800))
		stage.layers[bg].priority = 0 if bg == 0 else 3


func _write_title() -> void: # `LoadContestResultsTitleBarTilemaps`.
	var rank: Rect2i = RANKS[_engine][contest.rank]
	var at: Vector2i = TITLE_AT + Vector2i(rank.size.x, 0)
	if _engine == &"ruby":
		_copy_title(rank, 32, 0, TITLE_AT)
		_copy_title(TITLES[contest.category], 32, 0, at)
	else: # One piece after another: the ranks, the link's, the categories and the word itself.
		_copy_title(rank, 10, 0, TITLE_AT)
		_copy_title(Rect2i(0, contest.category * 2, 5, 2), 5, 90, at)
		_copy_title(Rect2i(0, 0, 6, 2), 6, 140, at + Vector2i(5, 0))
	_recolor(0, 4, contest.category)


func _copy_title(part: Rect2i, stride: int, from: int, to: Vector2i) -> void:
	var titles: PackedByteArray = _pictures.bytes("results_titles")
	for cell: int in part.get_area():
		var step := Vector2i(cell % part.size.x, cell / part.size.x)
		_put(2, titles.decode_u16((from + (part.position.y + step.y) * stride + part.position.x + step.x) * 2), Rect2i(to + step, Vector2i.ONE))


func _put(bg: int, tile: int, area: Rect2i, step: int = 0) -> void:
	(stage.layers[bg] as Gen3ContestLayer).put(tile, area, step)


func _recolor(top: int, rows: int, bank: int) -> void: # `CopyToBgTilemapBufferRect_ChangePalette`.
	var map: PackedByteArray = stage.layers[2].map
	for cell: int in range(top * 32, (top + rows) * 32):
		map.encode_u16(cell * 2, map.decode_u16(cell * 2) & 0xFFF | bank << 12)
	stage.layers[2].map = map


func _write_row(index: int) -> void:
	var seat: Gen3Contestant = contest.seats[index]
	var won: int = stars(seat.first_points)
	var liked: int = hearts(seat.second_points)
	_put(1, STAR, Rect2i(POINTS_AT + Vector2i(0, index * ROW), Vector2i(MOST_POINTS, 1)))
	_put(1, HEART, Rect2i(POINTS_AT + Vector2i(0, index * ROW + 1), Vector2i(MOST_POINTS, 1)))
	_put(1, STAR + 2, Rect2i(POINTS_AT + Vector2i(0, index * ROW), Vector2i(won, 1)))
	_put(1, HEART + 2 if liked > 0 else BLACK_HEART, Rect2i(POINTS_AT + Vector2i(0, index * ROW + 1), Vector2i(absi(liked), 1)))
	for row: int in 3:
		_put(1, (ICON_BANK + index) << 12 | ICON_TILE + index * 16 + row * 4, Rect2i(3, index * ROW + 4 + row, 4, 1), 1)
	_load_icon(index, 0)
	stage.layers[1].windows.append([_names(seat, index == Gen3Contest.PLAYER), Vector2i(56, (index * ROW + 4) * 8)])


func _load_icon(index: int, frame: int) -> void: # `LoadContestMonIcon`, which leaves the icon's first row out.
	var bytes: PackedByteArray = Gen3Pictures.icon_tiles(_data, contest.seats[index].row(), frame)
	var layer: Gen3BattleLayer = stage.layers[1]
	for at: int in ICON_BYTES:
		layer.tiles[(ICON_TILE + index * 16) * GbaTiles.TILE_BYTES + at] = bytes[0x80 + at]


func _names(seat: Gen3Contestant, own: bool) -> Image: # `LoadContestMonName`.
	var ruby: bool = _engine == &"ruby"
	var out := Image.create_empty(112 if ruby else 96, 16, false, Image.FORMAT_RGBA8)
	var colors: PackedInt32Array = Gen3Canvas.colors(_ink())
	var ink := PackedInt32Array([colors[2 if own else 1], colors[8]])
	var style: StringName = Gen3Font.SMALL if ruby else Gen3Font.NARROW
	_font.draw(out, Vector2i(0, 0 if ruby else 2), seat.nickname, ink, style)
	_font.draw(out, Vector2i(50, 0 if ruby else 2), "/" + seat.trainer, ink, style)
	return out


static func stars(points: int) -> int: # `GetNumPreliminaryPoints`.
	return mini(ceili(points / 63.0), MOST_POINTS)


static func hearts(points: int) -> int: # `GetNumRound2Points`, which are under nothing when they are lost.
	return mini(ceili(absi(points) / 80.0), MOST_POINTS) * signi(points)


static func lengths(rules: Gen3Contest) -> Array[Vector2i]: # `CalculateContestantsResultData`: both rounds against the best total, or the least bad when all are under nothing.
	var totals: Array[int] = []
	for seat: Gen3Contestant in rules.seats:
		totals.append(seat.points)
	var best: int = absi(totals.max() if totals.max() >= 0 else totals.min())
	var out: Array[Vector2i] = []
	for seat: Gen3Contestant in rules.seats:
		var row := Vector2i(_length(seat.first_points, best), _length(absi(seat.second_points), best))
		var lost: bool = seat.second_points < 0
		if seat.place != 0 and row.x + (-row.y if lost else row.y) == LONGEST: # Only the winner's is full.
			if row.y > 0 and not lost:
				row.y -= 1
			elif row.x > 0:
				row.x -= 1
		out.append(row)
	return out


static func _length(points: int, best: int) -> int:
	var share: int = points * 1000 / maxi(best, 1)
	share = (share + 10 if share % 10 > 4 else share) / 10
	return (share * LONGEST * 256 / 100 + 0x80) >> 8


func frame() -> void: # `CB2_ShowContestResults`.
	stage.animate_sprites()
	_slide_text()
	stage.run_tasks()
	stage.palette.transfer()


func sound(id: int) -> void:
	sounds.append({"kind": "sound", "id": id})


func _drift(_id: int) -> void: # `Task_SlideContestResultsBg`.
	var back: Gen3BattleLayer = stage.layers[3]
	back.x += 2 if back.x + 2 <= 255 else 2 - 255
	back.y += 1 if back.y + 1 <= 255 else 1 - 255


func start_flashing() -> void:
	stage.create_task(_flash, 20)


func _flash(id: int) -> void: # `Task_FlashStarsAndHearts`.
	var task: Gen3BattleTask = stage.tasks[id]
	task.data[0] += 1
	if task.data[0] == 2:
		task.data[0] = 0
		task.data[1] += -1 if task.data[2] != 0 else 1
		if task.data[1] == 16 or task.data[1] == 0:
			task.data[2] = int(task.data[1] == 16)
		for row: Vector2i in FLASHES:
			stage.palette.blend(FLASHING + row.x, 1, task.data[1], row.y)
	flashing = task.data[1] != 0


func say(message: String, stays: int = -1) -> void: # `DrawResultsTextWindow` and `StartTextBoxSlideIn`: [param stays] counts down to the text's own leaving.
	var ruby: bool = _engine == &"ruby"
	var bytes: PackedByteArray = _pictures.bytes("results_box")
	var colors: PackedInt32Array = Gen3Canvas.colors(_pictures.bytes("results_box_palette"))
	var width: int = _font.width(message)
	var columns: int = (width + 7) / 8 if ruby else mini((width + 9) / 8, 30)
	_box = Image.create_empty((columns + 2) * 8, 32, false, Image.FORMAT_RGBA8)
	for column: int in columns + 2:
		var kinds: Array = [0, 4, 4, 2] if column == 0 else ([1, 5, 5, 3] if column == columns + 1 else [6, -1, -1, 7])
		for row: int in 4:
			if kinds[row] >= 0:
				var tile: Image = Gen3Canvas.tiles(bytes, colors, 1, kinds[row], 1)
				_box.blend_rect(tile, Rect2i(0, 0, 8, 8), Vector2i(column, row) * 8)
	_box.fill_rect(Rect2i(8, 8, columns * 8, 16), Color.hex(0xFFFFFFFF))
	_font.draw(_box, Vector2i(8 + (columns * 8 - width) / 2, 8 if ruby else 9), message, PackedInt32Array([colors[15], colors[14]]))
	_box_target = 112 - Gen3Text.encode(message).size() * 3 if ruby else (FULL_WIDTH - _box.get_width()) / 2
	_box_x = TEXT_AWAY
	_box_rest = 0
	_box_stays = stays
	slide = Slide.ENTERING


func dismiss() -> void: # `StartTextBoxSlideOut`.
	_box_rest = 0
	slide = Slide.LEAVING


func _slide_text() -> void:
	if slide == Slide.THERE and _box_stays >= 0:
		_box_stays -= 1
		if _box_stays < 0:
			dismiss()
	elif slide == Slide.ENTERING and _box_x == _box_target:
		slide = Slide.THERE
	elif slide == Slide.ENTERING or slide == Slide.LEAVING:
		_box_rest += TEXT_SPEED
		_box_x -= _box_rest >> 8
		_box_rest &= 0xFF
		if slide == Slide.ENTERING:
			_box_x = maxi(_box_x, _box_target)
		elif _box_x < TEXT_GONE:
			_box_x = TEXT_AWAY
			slide = Slide.AWAY
	stage.foreground = [] if _box == null or _box_x >= TEXT_AWAY else [[_box, Vector2i(_box_x, TEXT_TOP)]]


func most(second: bool) -> int: # How many times a round's points are counted.
	var out: int = 0
	for seat: Gen3Contestant in contest.seats:
		out = maxi(out, absi(hearts(seat.second_points)) if second else stars(seat.first_points))
	return out


func count(second: bool, step: int) -> void: # `UpdateContestResultBars`: the last of everyone's points left is counted.
	var up: bool = false
	var down: bool = false
	for index: int in SEATS:
		var seat: Gen3Contestant = contest.seats[index]
		var points: int = hearts(seat.second_points) if second else stars(seat.first_points)
		var many: int = absi(points)
		if step >= many:
			continue
		var tile: int = STAR + 1 if not second else (HEART + 1 if points > 0 else HEART + 3)
		_put(1, tile, Rect2i(POINTS_AT + Vector2i(many - step - 1, index * ROW + int(second)), Vector2i.ONE))
		var length: int = _lengths[index].y if second else _lengths[index].x
		var reached: int = ((length << 16) / many * (step + 1) + 0x8000) >> 16
		var task: Gen3BattleTask = stage.tasks[stage.create_task(_grow, 10)]
		task.data[0] = index
		task.data[1] = reached if not second else _lengths[index].x + reached * signi(points)
		task.data[2] = signi(points)
		growing += 1
		up = up or points > 0
		down = down or points < 0
	stage.layers[1].changed()
	if down:
		sound(SE_BOO)
	if up:
		sound(SE_PIN)


func _grow(id: int) -> void: # `Task_UpdateContestResultBar`.
	var task: Gen3BattleTask = stage.tasks[id]
	var index: int = task.data[0]
	if _bars[index] == task.data[1]:
		growing -= 1
		stage.destroy_task(id)
	elif _bars[index] <= 0 if task.data[2] < 0 else _bars[index] >= LONGEST:
		_bars[index] = task.data[1]
	else:
		_bars[index] += task.data[2]
		for cell: int in BAR_CELLS:
			var filled: int = clampi(_bars[index] - cell * 8, 0, 8)
			_put(2, BAR_TILE + filled + (0 if filled < 4 else 11), Rect2i(7 + cell, index * ROW + 6, 1, 1))
		stage.layers[2].changed()


func show_places() -> void:
	for index: int in SEATS:
		var task: Gen3BattleTask = stage.tasks[stage.create_task(_show_place, 10)]
		task.data[0] = contest.seats[index].place
		task.data[1] = index
		task.data[11] = (3 - task.data[0]) * 40 + 1


func _show_place(id: int) -> void: # `Task_DrawFinalStandingNumber`: from the last to the first.
	var task: Gen3BattleTask = stage.tasks[id]
	task.data[11] -= 1
	if task.data[11] < 0:
		for row: int in 2:
			_put(2, PLACE_TILE + task.data[0] * 2 + row * 16, Rect2i(1, task.data[1] * ROW + 5 + row, 2, 1), 1)
		stage.layers[2].changed()
		placed += 1
		sound(SE_PLACE)
		stage.destroy_task(id)


func light_winner() -> void: # `Task_StartHighlightWinnersBox` and `BounceMonIconInBox`.
	_recolor(contest.winner() * ROW + 4, ROW, WINNER_BANK)
	stage.layers[2].changed()
	stage.tasks[stage.create_task(_glow, 10)].data[12] = 1
	stage.create_task(_bounce, 8)


func _glow(id: int) -> void: # `Task_HighlightWinnersBox`.
	var task: Gen3BattleTask = stage.tasks[id]
	stage.palette.blend(WINNER_BANK * 16 + 1, 1, task.data[12], WINNER_GLOW)
	task.data[12] += -1 if task.data[13] != 0 else 1
	if task.data[12] == 16 or task.data[12] == 0:
		task.data[13] = int(task.data[12] == 16)


func _bounce(id: int) -> void: # `Task_BounceMonIconInBox`.
	var task: Gen3BattleTask = stage.tasks[id]
	task.data[10] += 1
	if task.data[10] > 14:
		task.data[10] = 0
		_load_icon(contest.winner(), task.data[11])
		stage.layers[1].changed()
		task.data[11] ^= 1


func present() -> void: # `Task_ShowWinnerMonBanner`: its picture, and the confetti.
	var row: Dictionary = contest.seats[contest.winner()].row()
	stage.palette.load(Gen3Pictures.palette(_data, row), Gen3Palette.OBJ_OFFSET)
	stage.palette.load(_pictures.bytes("confetti_palette").slice(0, 32), Gen3Palette.OBJ_OFFSET + 16)
	var sheet: Gen3TileSheet = Gen3TileSheet.of_pixels(Gen3Pictures.pixels(_data, row, false, 0), Gen3Pictures.SIDE)
	_picture = stage.sprites[stage.create_sprite(PICTURE, sheet, 0, FULL_WIDTH + 32, 80, 10)]
	_picture.callback = _enter
	picture_state = Slide.ENTERING
	_scraps = Gen3TileSheet.of_tiles(_pictures.bytes("confetti"))
	stage.create_task(_scatter, 10)


func open_banner(half: int) -> void:
	stage.win_h[0] = FULL_WIDTH if half > 0 else 0
	stage.win_v[0] = 80 - half << 8 | 80 + half


func _enter(sprite: Gen3BattleSprite) -> void: # `SpriteCB_WinnerMonSlideIn`.
	if sprite.data[0] < 10:
		sprite.data[0] += 1
		if sprite.data[0] == 10:
			sounds.append({"kind": "cry", "species": contest.seats[contest.winner()].species})
		return
	sprite.x = maxi(sprite.x - 6, 120)
	if sprite.x == 120:
		sprite.callback = Callable()
		picture_state = Slide.THERE


func dismiss_picture() -> void:
	_picture.callback = _leave
	picture_state = Slide.LEAVING


func _leave(sprite: Gen3BattleSprite) -> void:
	sprite.x -= 6
	if sprite.x < -32:
		sprite.callback = Callable()
		sprite.invisible = true
		picture_state = Slide.AWAY


func tidy() -> void: # `destroyConfetti`.
	_tidied = true


func _scatter(id: int) -> void: # `Task_CreateConfetti`.
	var task: Gen3BattleTask = stage.tasks[id]
	task.data[0] += 1
	if task.data[0] == 5:
		task.data[0] = 0
		if _falling() < MOST_SCRAPS:
			var scrap: Gen3BattleSprite = stage.sprites[stage.create_sprite(SCRAP, _scraps, 1, _stream.next() % 240 - 20, 44, 5)]
			scrap.data[0] = _stream.next() % 512
			scrap.data[1] = _stream.next() % 24 + 16
			scrap.data[2] = _stream.next() % 256 + 48
			scrap.tile = _stream.next() % SCRAP_KINDS
			scrap.callback = _fall
	if _tidied:
		stage.destroy_task(id)


func _falling() -> int:
	return stage.sprites.slice(0, Gen3BattleStage.MAX_SPRITES).filter(func(sprite: Gen3BattleSprite) -> bool: return sprite.in_use and sprite.sheet == _scraps).size()


func _fall(sprite: Gen3BattleSprite) -> void: # `SpriteCB_Confetti`.
	sprite.data[3] += sprite.data[0]
	sprite.x2 = sprite.data[1] * Gen3Trig.SINE[sprite.data[3] >> 8 & 0xFF] >> 8
	sprite.data[4] += sprite.data[2]
	sprite.x += sprite.data[4] >> 8
	sprite.data[4] &= 0xFF
	sprite.y += 1
	sprite.invisible = _tidied
	if sprite.x > FULL_WIDTH + 8 or sprite.y > 116:
		stage.destroy_sprite(sprite)
