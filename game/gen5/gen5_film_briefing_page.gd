class_name Gen5FilmBriefingPage
extends Gen5FilmHallPage

## What a film tells before it begins, line after line over its set.

const FIRST_BANK: int = 267
const LINES: int = 10 ## At most, for a boy and then for a girl;
const NOTHING: int = 20 ## the entry like which the first unused one is.
const AREA := Rect2i(2, 4, 28, 16)
const ROW: int = 16
const BLACK: int = 14
const BEFORE: int = 60
const DARKENS: int = 8
const DARK_FOR: int = 31
const STAYS: Array[int] = [720, 480, 240] ## By the speed of the text.

var _lines: Array[String] = []
var _stays: int
var _window: Gen5Window


func _init(game_data: GameData, state: Gen5State, film: int, people: int, star: String, may_leave: bool) -> void:
	super(game_data, film, people, Gen5Audience.draw(people), may_leave)
	_stays = STAYS[clampi(int(state.options.get("text_speed", 1)), 0, STAYS.size() - 1)]
	var texts: PackedStringArray = data.gen4_text(FIRST_BANK + film)
	for index: int in LINES:
		var line: String = texts[index + (LINES if state.gender == 1 else 0)]
		if line == texts[NOTHING]:
			break
		_lines.append(Gen4Text.filled(line, {0: star, 1: state.player_name}))
	_window = Gen5Window.open(top, data, 1, AREA)
	_window.palette.load(files, ART, 0, 0, 1)
	_window.colours(1, 2, BLACK)
	_window.fill(BLACK)
	var around: Gen4Layer = top.layer(1)
	var tiles := PackedByteArray()
	tiles.resize(2 * Nds2d.TILE_PIXELS)
	for pixel: int in range(Nds2d.TILE_PIXELS, tiles.size()):
		tiles[pixel] = BLACK
	around.put_tiles(tiles)
	around.palette = _window.palette
	around.fill(Rect2i(0, 0, 32, 32), 1)
	around.fill(AREA, 0)
	_show(0, WHOLE)


func _go_on() -> void:
	await wait(BEFORE)
	for level: int in range(FRAMES, DARKENS + 1, FRAMES):
		_show(0, WHOLE - level)
		await stepped
	await wait(DARK_FOR)
	for line: String in _lines:
		_window.fill(BLACK)
		_window.write(Gen5Font.of(data), line, 0, (AREA.size.y * Nds2d.TILE - (line.count("\n") + 1) * ROW) / 2)
		for level: int in range(FRAMES, WHOLE + 1, FRAMES):
			_show(level, HALF, (WHOLE - level) / 2)
			await stepped
		for frame: int in _stays / FRAMES:
			await stepped
			if pad.hit(PokeButton.A):
				break
		for level: int in range(WHOLE - FRAMES, -1, -FRAMES):
			_show(level, HALF, (level - WHOLE) / 2)
			await stepped


func _show(text: int, under: int, scroll: int = 0) -> void: ## In sixteenths.
	top.layer(1).add_up(text, under)
	top.layer(1).scroll.x = scroll
	_window.glow(Vector2i(text, under))
	_window.position.x = AREA.position.x * Nds2d.TILE - scroll
