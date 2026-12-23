class_name Gen3Ride
extends RefCounted # intro_credits_graphics.c: the roadside three layers deep that the opening and the credits of Ruby, Sapphire and Emerald ride past.

const SIGHTS: Dictionary = { # The layers' run, then the palettes of the two back layers, of the small things between them and of the grass; whether the middle layer rises with the road; which colours take turns.
	&"sea": ["cloud", "cloud_day", "puff_day", "grass_day", false, 9],
	&"sea_dusk": ["cloud", "cloud_dusk", "puff_dusk", "grass_dusk", false, 9],
	&"forest": ["tree", "tree_day", "bush_day", "grass_day", true, 9],
	&"forest_dusk": ["tree", "tree_dusk", "tree_dusk", "grass_dusk", true, 0],
	&"town_night": ["house", "house_night", "roof_night", "grass_night", true, 12],
}
const WINDOWS: Array = [[0x3D27, 0x295], [0x31C, 0x3D27]] # The town's two lights, one of them out at a time.
const THINGS: Dictionary = { # The sheet, then `[first tile, tiles, x, y, speed]` for each, the ones in front first.
	"cloud": ["puffs", [
		[0, Vector2i(4, 4), 72, 32, 0xC00], [0, Vector2i(4, 4), 158, 32, 0xC00],
		[16, Vector2i(2, 2), 192, 40, 0x800], [16, Vector2i(2, 2), 56, 40, 0x800],
		[20, Vector2i(2, 1), 100, 44, 0x400], [20, Vector2i(2, 1), 152, 44, 0x400],
		[22, Vector2i(2, 1), 8, 46, 0x100], [22, Vector2i(2, 1), 56, 46, 0x100], [22, Vector2i(2, 1), 240, 46, 0x100],
	]],
	"tree": ["bushes", [
		[0, Vector2i(4, 4), 16, 88, 0x2000], [0, Vector2i(4, 4), 80, 88, 0x2000], [0, Vector2i(4, 4), 144, 88, 0x2000], [0, Vector2i(4, 4), 208, 88, 0x2000],
		[16, Vector2i(2, 4), 40, 88, 0x1000], [16, Vector2i(2, 4), 104, 88, 0x1000], [16, Vector2i(2, 4), 168, 88, 0x1000], [16, Vector2i(2, 4), 232, 88, 0x1000],
		[24, Vector2i(2, 4), 56, 88, 0x800], [24, Vector2i(2, 4), 120, 88, 0x800], [24, Vector2i(2, 4), 184, 88, 0x800], [24, Vector2i(2, 4), 248, 88, 0x800],
	]],
	"house": ["roofs", [
		[0, Vector2i(4, 4), 24, 88, 0x1000], [0, Vector2i(4, 4), 64, 88, 0x1000], [0, Vector2i(4, 4), 104, 88, 0x1000],
		[0, Vector2i(4, 4), 144, 88, 0x1000], [0, Vector2i(4, 4), 184, 88, 0x1000], [0, Vector2i(4, 4), 224, 88, 0x1000],
	]],
}
const MAP_TILES := Vector2i(32, 32)
const MAP_BYTES: int = 0x800
const GRASS_BANK: int = 15
const BICYCLE_DROP: int = 8

var assets: Gen3Assets
var base: int = 0 # `gIntroCredits_MovingSceneryVBase`.
var rise: int = 0 # `gIntroCredits_MovingSceneryVOffset`.
var frozen: bool = false
var _sight: Array
var _speeds: Array
var _scrolls: Array[int] = [0, 0, 8 << 16]
var _things: Array = [] # `[image, x, y, speed]`, x in sixteen bits of fraction.
var _swapped: bool = false
var _images: Dictionary = {}


func _init(ride_assets: Gen3Assets, sight: StringName, speeds: Array, view_base: int) -> void: # [param speeds] is `CreateBicycleBgAnimationTask`'s three, the grass first.
	assets = ride_assets
	_sight = SIGHTS[sight]
	_speeds = speeds
	base = view_base
	var things: Array = THINGS[_sight[0]]
	var bytes: PackedByteArray = assets.bytes(things[0])
	var colors: PackedInt32Array = Gen3Canvas.colors(assets.bytes(_sight[2]))
	for row: Array in things[1]:
		var cells: Vector2i = row[1]
		_things.append([Gen3Canvas.tiles(bytes, colors, cells.x, row[0], cells.x * cells.y), int(row[2]) << 16, row[3], row[4]])
	_scroll()


func step(counter: int, fading: bool = false) -> void: # One frame of the background's task, the small things' callbacks and `CycleSceneryPalette`.
	if frozen:
		return
	_scroll()
	for thing: Array in _things:
		thing[1] += thing[3]
		if thing[1] >> 16 > 255:
			thing[1] -= 288 << 16
	if counter & 3 == 0 and not fading:
		if int(_sight[5]) == 12:
			_swapped = counter & 4 == 0
		elif int(_sight[5]) != 0 and counter & 4 == 0:
			_swapped = not _swapped


func _scroll() -> void:
	for layer: int in 3:
		_scrolls[layer] -= int(_speeds[layer]) << 4


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw_wrapped(_layer(0), Vector2i(_scrolls[2] >> 16, base))
	var lift: int = base + (rise if _sight[4] else 0)
	for index: int in range(_things.size() - 1, -1, -1):
		var thing: Array = _things[index]
		Gen3Scene.centered(canvas, thing[0], Vector2i(thing[1] >> 16, thing[2] - lift))
	canvas.draw_wrapped(_layer(1), Vector2i(_scrolls[1] >> 16, lift))
	canvas.draw_wrapped(_grass(), Vector2i(_scrolls[0] >> 16, base + rise))


func _layer(index: int) -> Image: # The far layer, then the middle one, in the turn their two colours are at.
	return _once([index, _swapped], func() -> Image:
		var colors: PackedInt32Array = Gen3Canvas.colors(assets.bytes(_sight[1]), index == 0)
		var first: int = int(_sight[5])
		if first == 12 and colors.size() > 13:
			for light: int in 2:
				colors[first + light] = Gen3FieldVram.rgba(WINDOWS[int(_swapped)][light])
		elif _swapped and colors.size() > first + 1:
			var kept: int = colors[first]
			colors[first] = colors[first + 1]
			colors[first + 1] = kept
		var map: PackedByteArray = assets.bytes(String(_sight[0]) + "_map").slice(index * MAP_BYTES)
		return Gen3Canvas.tilemap(assets.bytes(String(_sight[0]) + "_tiles"), map, colors, MAP_TILES))


func _grass() -> Image:
	return _once("grass", func() -> Image:
		return Gen3Canvas.tilemap(assets.bytes("grass_tiles"), assets.bytes("grass_map"), Gen3Canvas.colors(assets.bytes(_sight[3])), MAP_TILES, {"bank": GRASS_BANK}))


func _once(key: Variant, make: Callable) -> Image:
	if not _images.has(key):
		_images[key] = make.call()
	return _images[key]


func rider(canvas: Gen3Canvas, who: String, pose: int, wheel: int, at: Vector2i, source: Gen3Assets = null) -> void: # `CreateIntroBrendanSprite` or its twin: [param pose] and [param wheel] are frames of the rider and the bicycle under them.
	var from: Gen3Assets = source if source != null else assets
	var colors: PackedInt32Array = Gen3Canvas.colors(from.bytes(who + "_palette"))
	Gen3Scene.centered(canvas, _once(["bicycle", who, wheel], func() -> Image: return Gen3Canvas.tiles(assets.bytes("bicycle"), colors, 8, wheel * 32, 32)), at + Vector2i(0, BICYCLE_DROP))
	Gen3Scene.centered(canvas, _once([who, pose], func() -> Image: return Gen3Canvas.tiles(from.bytes(who), colors, 8, pose * 64, 64)), at)
