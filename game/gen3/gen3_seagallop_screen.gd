class_name Gen3SeagallopScreen
extends Gen3Scene # `seagallop.c`: the ferry between two harbours, seen from the side until the music has died away. Options: `from` and `to`, two of `SEAGALLOP_*`, and `music_playing`, whether the map's song is still heard.

const EASTWARD: Array[int] = [0x6FE, 0x6FC, 0x6F8, 0x6F0, 0x6E0, 0x4C0, 0x400, 0x440, 0x7FF, 0x6E0, 0x000] # `sTravelDirectionMatrix`: a bit for each harbour one may leave for.
const HARBOURS: Array = [[3, 5, 23, 32], [32, 4, 8, 5], [33, 4, 8, 5], [38, 0, 8, 5], [35, 5, 8, 5], [36, 2, 8, 5], [37, 2, 8, 5], [31, 6, 8, 5], [3, 8, 21, 7], [2, 59, 8, 5], [2, 58, 8, 5]] # `sSeag`: a map, and where one lands.
const SE_SHIP: int = 19
const SE_EXIT: int = 9
const VIEW := Rect2i(0, 24, 240, 112) # WIN0; it is dark around it.
const WATER_BANK: int = 4
const DRIFT: int = 6
const SPEED: int = 48 # In sixteenths of a pixel.
const HEIGHT: int = 92
const LEAVES: int = 300
const CROSSING: int = 140
const WAKE_EVERY: int = 5
const WAKES: Array[int] = [20, 20, 15]

var eastward: bool
var _assets: Gen3Assets
var _music_playing: Callable
var _scroll: int = 0
var _sailed: int = 0
var _gone: bool = false
var _wakes: Array[Vector2i] = [] # Where each is, and how many frames it has lasted.


func _init(game_data: GameData, options: Dictionary = {}) -> void:
	super(game_data)
	help_for = Gen3HelpTopics.OFF
	_assets = data.gen3_assets(&"voyage")
	_music_playing = options.get("music_playing", Callable())
	var from: int = int(options.get("from", 0))
	eastward = from >= EASTWARD.size() or EASTWARD[from] >> int(options.get("to", 0)) & 1 != 0
	fade(0, 16, 0)
	play(SE_SHIP)


static func destination(harbour: int) -> Dictionary: # One the table lacks is Vermilion City.
	var row: Array = HARBOURS[harbour if harbour < HARBOURS.size() else 0]
	return Gen3Warp.record(row[0], row[1], -1, row[2], row[3])


func _step() -> void:
	if clock > 0: # The task spends its first frame naming the next one.
		_scroll += DRIFT if eastward else -DRIFT
	if clock == CROSSING:
		fade_music(4)
		fade(0, 0, 16)
	elif clock > CROSSING and not fading() and not (_music_playing.is_valid() and _music_playing.call()):
		play(SE_EXIT)
		finish()
		return
	_sail()


func _sail() -> void: # `SpriteCB_Ferry`, then each wake's own.
	if not _gone:
		_sailed += SPEED if eastward else -SPEED
		if clock % WAKE_EVERY == 0:
			_wakes.append(Vector2i(_ferry_x(), 0))
		_gone = absi(_sailed >> 4) > LEAVES
	for index: int in _wakes.size():
		_wakes[index].y += 1
	_wakes = _wakes.filter(func(wake: Vector2i) -> bool: return wake.y <= WAKES[0] + WAKES[1] + WAKES[2] + 1)


func _ferry_x() -> int:
	return (0 if eastward else 240) + (_sailed >> 4)


func picture() -> Image:
	var view := Gen3Canvas.new()
	var side: String = "water_east" if eastward else "water_west"
	view.draw_wrapped(map_image(side, "water_tiles", colors_of("water_palette", _assets), Vector2i(32, 32), {"assets": _assets, "bank": WATER_BANK}), Vector2i(_scroll, 0))
	for index: int in range(_wakes.size() - 1, -1, -1):
		var stage: int = 0 if _wakes[index].y <= WAKES[0] else (1 if _wakes[index].y <= WAKES[0] + WAKES[1] else 2)
		centered(view, _sprite("ferry_wake", 4, stage * 16, 16), Vector2i(_wakes[index].x, HEIGHT))
	if not _gone:
		centered(view, _sprite("ferry", 8, 0, 64), Vector2i(_ferry_x(), HEIGHT))
	view.fade(shade, shade_color)
	var canvas := Gen3Canvas.new()
	canvas.draw(view.image, VIEW.position, VIEW)
	return canvas.image


func _sprite(name: String, columns: int, first: int, count: int) -> Image: # Drawn heading west.
	var drawn: Image = cached([name, first], func() -> Image: return Gen3Canvas.tiles(_assets.bytes(name), colors_of("ferry_palette", _assets), columns, first, count))
	return cached([name, first, "east"], Gen3Canvas.flipped.bind(drawn)) if eastward else drawn
