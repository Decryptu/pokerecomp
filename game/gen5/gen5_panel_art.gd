class_name Gen5PanelArt
extends RefCounted

## The graphics of the touch panel in a battle of Generation 5 (`btlv_input.c`): a Poké Ball that opens
## and closes, the buttons that rise in it, the frame around them, a row of small balls for either party
## and the console's own bar. Everything goes by sixtieths of a second.

signal stepped

enum { BUTTONS, FRAME, WORDS, BALL } ## The four backgrounds.
enum Slide { MOVES, COMMAND } ## What the frame and the foe's balls make room for.

const TILES: int = 358 ## Members of `batt_obj`, as the sequels number them.
const COLOURS: Array[int] = [360, 359] ## Black 2's, and those of the three others.
const BALL_ART := Vector2i(381, 382)
const CELLS := Vector3i(420, 422, 423) ## Characters, cells and sequences,
const CELL_COLOURS: int = 421
const CORNERS := Vector3i(424, 425, 426) ## and the cursor's.
const BAG_ROW: int = 2
const TEXT_ROW: int = 13
const BAR_ROW: int = 15
const BALL_ROWS: int = 0x3
const TYPE_ROW: int = 8 ## Of the sprites' colours.
const SHOOT: int = 134 ## Members between a graphic and the one for a shoot of Pokéstar Studios.
const DARK := Vector3i(2, 2, 2)
const DIM: int = 12
const WORDS_AREA := Rect2i(0, 4, 32, 12)
const SMALL: float = 3.0 ## How much of itself the closed ball is shown by,
const CLOSER: float = 0.25 ## and by how much more or less at each tick.
const CLOSED_AT: int = 104
const OPEN_AT: int = 88
const MIDDLE: int = 256
const RISE := Vector2i(8, 8) ## Dots a tick, and for how many.
const FRAME_TICKS: int = 2
const FRAMES: Array[Array] = [[Vector2i(256, 0), Vector2i(0, 192)], [Vector2i(256, 0), Vector2i.ZERO]]
const HOLES: Array[Vector2i] = [Vector2i(64, 56), Vector2i(192, 56), Vector2i(64, 104), Vector2i(192, 104)]
const HOLE_GROWS: int = 8 ## Sequences.
const HOLE_SHRINKS: int = 9
const OWN_BALLS := Vector2i(88, 136)
const FOE_BALLS := Vector2i(148, 48)
const FOE_BALLS_UP: int = 24
const BALLS: int = 6
const FOE_BALL: int = 4
const CORNER_SEQUENCES: Array[int] = [0, 2, 1, 3, 1, 3]
const BADGE: int = 14
const BADGE_ROWS: Array[int] = [0, 1, 3, 2, 1] ## By weather.
const BADGE_AT: Array[Vector2i] = [Vector2i(5, -12), Vector2i(5, -12), Vector2i(1, -8), Vector2i(1, -8), Vector2i(1, -12)]
const BADGE_FROM := Vector2i(304, 32)
const BADGE_TO: int = 224
const BADGE_SPEED: int = 8
const FLASH: int = 8
const WHITE := Vector3i(31, 31, 31)

var words: Gen4Window
var cells: Gen4Cells
var corners: Array[Gen4Sprite] = []
var bar: Gen5StatusBar
var _surface: Gen4Surface
var _files: Gen4Files
var _sequel: bool
var _font: Gen4Font
var _dressed: int = 0
var _moving: int = 0
var _fades: Array[Array] = [] ## `[Gen5Fade, whether of the sprites]`
var _whole := PackedByteArray() ## As the file has them.
var _colours := PackedByteArray() ## As they are with nothing fading.
var _sprite_colours := PackedByteArray()
var _balls: Array[Array] = [[], []]
var _badge: Array[Gen4Sprite] = []


func _init(surface: Gen4Surface, data: GameData, shoot: bool = false) -> void:
	_surface = surface
	_dressed = SHOOT if shoot else 0
	_files = data.gen4_files()
	_sequel = Gen5Layout.family(data.id) == Gen5Layout.SECOND
	_font = Gen5Font.of(data)
	var colours: int = COLOURS[0 if data.id == &"black2" else 1]
	surface.colours.put(Nds2d.palette(_file(colours + _dressed)), 0, BAR_ROW * Gen4Palette.ROW)
	surface.sprite_colours.put(Nds2d.palette(_file(CELL_COLOURS)))
	Gen5Common.load_colours(data, surface.sprite_colours, Gen5Common.Icons.TYPE, TYPE_ROW)
	for number: int in [BUTTONS, FRAME, WORDS, BALL]:
		surface.set_priority(number, 0 if number == WORDS else 1)
	var tiles: PackedByteArray = Nds2d.characters(_file(TILES + _dressed))["pixels"]
	for number: int in [BUTTONS, FRAME]:
		surface.layer(number).resize(64, 64)
		surface.layer(number).put_tiles(tiles)
	_make_ball()
	words = surface.window(WORDS, WORDS_AREA, TEXT_ROW)
	words.fill(0)
	bar = Gen5StatusBar.new(surface, data, WORDS, BAR_ROW)
	cells = _cells(CELLS)
	for sequence: int in CORNER_SEQUENCES:
		corners.append(surface.sprite(_cells(CORNERS), sequence, Vector2i.ZERO))
	hide_corners()
	_whole = surface.colours.bytes.duplicate()
	_colours = _whole.duplicate()
	_sprite_colours = surface.sprite_colours.bytes.duplicate()


func _file(number: int) -> PackedByteArray:
	return _files.unpacked(Gen5Arena.ARCHIVE, Gen5Arena.member(_sequel, number))


func _cells(members: Vector3i) -> Gen4Cells:
	return Gen4Cells.from_bytes(_file(members.x), _file(members.y), _file(members.z))


func _make_ball() -> void:
	var ball: Gen4Layer = _surface.layer(BALL)
	ball.resize(64, 64)
	ball.shown = Rect2i(0, 0, MIDDLE * 2, MIDDLE * 2)
	ball.step = 0
	ball.put_tiles(Nds2d.characters(_file(BALL_ART.x + _dressed))["pixels"])
	ball.copy_map(Nds2d.screen(_file(BALL_ART.y + _dressed))["entries"], ball.size.x, Rect2i(Vector2i.ZERO, ball.size), Vector2i.ZERO) # Row by row, as one that turns is.


func set_row(row: int, colours: PackedByteArray) -> void: ## What fades begin from, besides.
	_surface.colours.put(colours, row * Gen4Palette.ROW, Gen4Palette.ROW)
	for index: int in Gen4Palette.ROW * 4:
		_colours[row * Gen4Palette.ROW * 4 + index] = _surface.colours.bytes[row * Gen4Palette.ROW * 4 + index]


func load_row(row: int, member: int) -> void:
	set_row(row, Nds2d.palette(_file(member)))


func shade_row(row: int, sixteenths: int) -> void:
	set_row(row, Gen5Fade.blended(_whole.slice(row * Gen4Palette.ROW * 4, (row + 1) * Gen4Palette.ROW * 4), Vector3i.ZERO, sixteenths))


# --- The backgrounds -------------------------------------------------------------------------------------------------

func show_map(number: int, member: int) -> void:
	var map: Dictionary = Nds2d.screen(_file(member + _dressed))
	_surface.layer(number).put_map(map["entries"], map["width"])


func outline(member: int) -> void: ## Of who can be a target, on the half of the buttons where the moves were.
	var map: Dictionary = Nds2d.screen(_file(member + _dressed))
	_surface.layer(BUTTONS).copy_map(map["entries"], map["width"], Rect2i(0, 0, 32, 14), Vector2i(32, 2))


func scroll(number: int, at: Vector2i) -> void:
	_surface.layer(number).scroll = at


func let_see(buttons: bool, frame: bool, ball: bool) -> void:
	_surface.layer(BUTTONS).visible = buttons
	_surface.layer(FRAME).visible = frame
	_surface.layer(BALL).visible = ball


func busy() -> bool:
	return _moving > 0


func still() -> void:
	while _moving > 0:
		await stepped


func wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func hold_ball(times: float, at: int) -> void: ## `G2_SetBG3Affine`: at its hundred and twenty-eighth column and row [param at].
	var from := Vector2(MIDDLE / 2.0, at) - Vector2.ONE * MIDDLE / times + Vector2(0.5, 0.5) - Vector2.ONE * 0.01
	_surface.layer(BALL).transform = Transform2D(0.0, Vector2.ONE / times, 0.0, from)


func open_ball(on: bool) -> void:
	_moving += 1
	var ticks: int = roundi((SMALL - 1.0) / CLOSER)
	for tick: int in range(1, ticks + 1):
		await stepped
		var part: float = float(tick) / ticks if on else 1.0 - float(tick) / ticks
		hold_ball(lerpf(SMALL, 1.0, part), roundi(lerpf(CLOSED_AT, OPEN_AT, part)))
	_moving -= 1


func raise(to: Vector2i) -> void: ## The buttons, to where [param to] of their picture is at the screen's corner.
	_moving += 1
	for tick: int in range(RISE.y, -1, -1):
		await stepped
		scroll(BUTTONS, to - Vector2i(0, RISE.x * tick))
	_moving -= 1


func slide(way: Slide) -> void: ## `FieldFramesTask` and `ActorSlideTask`
	_moving += 1
	_slide_balls(FOE_BALLS.y if way == Slide.COMMAND else FOE_BALLS_UP)
	for at: Vector2i in FRAMES[way]:
		await wait(FRAME_TICKS)
		scroll(FRAME, at)
	_moving -= 1


func _slide_balls(to: int) -> void:
	_moving += 1
	while not _balls[1].is_empty() and (_balls[1][0] as Gen4Sprite).position.y != to:
		await stepped
		for ball: Gen4Sprite in _balls[1]:
			ball.position.y = move_toward(ball.position.y, to, 4.0)
	_moving -= 1


func pierce(on: bool) -> void: ## The four places of the moves open or close.
	_moving += 1
	var holes: Array[Gen4Sprite] = []
	for at: Vector2i in HOLES:
		holes.append(_surface.sprite(cells, HOLE_GROWS if on else HOLE_SHRINKS, at, 2))
	while not holes[0].finished():
		await stepped
		for hole: Gen4Sprite in holes:
			hole.advance(1.0)
	for hole: Gen4Sprite in holes:
		_surface.remove_child(hole)
		hole.queue_free()
	_moving -= 1


# --- Colours ---------------------------------------------------------------------------------------------------------

func fade(rows: int, from: int, to: int, wait_for: int = 0, colour := Vector3i.ZERO, sprites: bool = false) -> Gen5Fade:
	_fades = _fades.filter(func(row: Array) -> bool: return (row[0] as Gen5Fade).running)
	var out := Gen5Fade.new(_show_fade.bind(rows, sprites), Gen5Fade.PALETTES)
	_fades.append([out, sprites])
	out.start(from, to, wait_for, colour)
	return out


func _show_fade(by: Gen5Fade, rows: int, sprites: bool) -> void:
	var palette: Gen4Palette = _surface.sprite_colours if sprites else _surface.colours
	var from: PackedByteArray = _sprite_colours if sprites else _colours
	for row: int in Gen4Palette.ROW:
		if rows >> row & 1 != 0:
			var at: int = row * Gen4Palette.ROW
			palette.put(by.blend(from.slice(at * 4, (at + Gen4Palette.ROW) * 4)), at, Gen4Palette.ROW)


func fading() -> bool:
	return _fades.any(func(row: Array) -> bool: return (row[0] as Gen5Fade).running)


func flash(rows: int, sprites: bool = false, left: int = 0) -> void: ## The button that was pressed. The ball stays a little pale (`RestartFade` comes too soon).
	for way: Vector2i in [Vector2i(0, FLASH), Vector2i(FLASH, left)]:
		var by: Gen5Fade = fade(rows, way.x, way.y, 0, WHITE, sprites)
		while by.running:
			await stepped


func light(on: bool) -> void: ## The ball, while something is asked.
	fade(BALL_ROWS, DIM if on else 0, 0 if on else DIM, 1, DARK)


# --- Sprites ---------------------------------------------------------------------------------------------------------

func show_balls(side: int, balls: Array) -> void: ## 0 for none, 1 for one that is well, 2 for one that has fainted and 3 for one that ails.
	for index: int in BALLS:
		var at: Vector2i = FOE_BALLS - Vector2i(8 * index, 0) if side == 1 else OWN_BALLS + Vector2i(16 * index, 0)
		var how: int = int(balls[index]) if index < balls.size() else 0
		_balls[side].append(_surface.sprite(cells, how + side * FOE_BALL, at))


func drop_balls() -> void:
	for side: int in 2:
		drop(_balls[side])
		_balls[side] = []


func drop(sprites: Array) -> void:
	for sprite: Node in sprites:
		sprite.get_parent().remove_child(sprite)
		sprite.queue_free()


func show_badge(weather: int) -> void: ## `CreateBallSlideActors`
	drop_badge()
	if weather == 0:
		return
	for part: int in 2:
		var at: Vector2i = BADGE_FROM + (BADGE_AT[weather - 1] if part == 0 else Vector2i.ZERO)
		_badge.append(_surface.sprite(cells, BADGE + (weather if part == 0 else 0), at))
	_badge[1].row = BADGE_ROWS[weather - 1]
	_moving += 1
	while not _badge.is_empty() and _badge[1].position.x > BADGE_TO:
		await stepped
		for sprite: Gen4Sprite in _badge:
			sprite.position.x -= BADGE_SPEED
	_moving -= 1


func drop_badge() -> void:
	drop(_badge)
	_badge.clear()


func hide_corners() -> void:
	for corner: Gen4Sprite in corners:
		corner.visible = false


func show_corners(at: Array[Vector2i]) -> void: ## Four, and one or two more for an odd shape; one off the screen is not there.
	for index: int in corners.size():
		corners[index].visible = index < at.size() and at[index].x >= 0
		if corners[index].visible:
			corners[index].position = at[index]


func write(on: Gen4Window, text: String, middle: Vector2i, inks: Vector3i) -> void: ## [param middle] is the text's own across, and its top.
	on.colours(inks.x, inks.y, inks.z)
	on.write(_font, text, middle.x - _font.text_width(text) / 2, middle.y)


func tick() -> void:
	for row: Array in _fades:
		(row[0] as Gen5Fade).tick()
	for sprites: Array in [_balls[0], _balls[1], corners, _badge]:
		for sprite: Gen4Sprite in sprites:
			sprite.advance(1.0)
	bar.tick()
	stepped.emit()


func close() -> void:
	Parts.release(self)
