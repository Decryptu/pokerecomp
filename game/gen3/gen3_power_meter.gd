class_name Gen3PowerMeter
extends RefCounted # The bolts along the top of Mauville's machine, `Task_CreatePikaPowerBolt`: Power symbols earn them, a won Reel Time spends them.

const SIZE: int = 16
const LIT: Array[int] = [0x9F, 0x9E, 0xAF] # The first, the middle and the last cell's tile.
const FIRST_CELL := Vector2i(3, 2)
const TURNS: Array = [[8, 32], [6, 32], [4, 16], [12, 2], [-12, 4], [12, 2], [12, 2], [-12, 4], [12, 2]] # `sAffineAnim_PikaPowerBolt`: 1/256 of a turn a frame, and its frames.
const LANDED: int = 98
const DRAIN_FRAMES: int = 20
const PALETTE: int = 4

var bolts: int = 0 # Those that show.
var _screen_ref: WeakRef
var _screen: Gen3Scene:
	get: return _screen_ref.get_ref()
var _assets: Gen3Assets
var _spark: int = -1 # Frames the newest bolt has spun, below 0 for none.
var _drain: int = -1


func _init(screen: Gen3Scene, assets: Gen3Assets) -> void:
	_screen_ref = weakref(screen)
	_assets = assets


func add() -> void:
	_spark = 0


func drain() -> void:
	_drain = 0


func busy() -> bool:
	return _spark >= 0 or _drain >= 0


func step() -> void:
	if _spark >= LANDED:
		_spark = -1
		bolts += 1
	if _drain >= 0:
		if _drain == 0:
			bolts -= 1
		_drain = (_drain + 1) % DRAIN_FRAMES if bolts > 0 else -1


func animate() -> void:
	if _spark >= 0:
		_spark += 1


func draw(canvas: Gen3Canvas) -> void:
	for index: int in bolts:
		var kind: int = 0 if index == 0 else 2 if index == SIZE - 1 else 1
		canvas.draw(_screen.cached(["bolt", kind], func() -> Image:
			return Gen3Canvas.tiles(_assets.bytes("tiles"), _screen.colors_of("palettes", _assets), 1, LIT[kind], 1)), (FIRST_CELL + Vector2i(index, 0)) * 8)


func draw_spark(canvas: Gen3Canvas) -> void:
	if _spark < 0:
		return
	var angle: int = _angle(_spark)
	var spark: Image = _screen.cached(["spark", angle], func() -> Image:
		var room := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(16, 16))
		var colors: PackedInt32Array = _screen.colors_of("sprite_palettes", _assets).slice(PALETTE * 16, PALETTE * 16 + 16)
		room.draw(Gen3Canvas.tiles(_assets.bytes("spark"), colors, 1), Vector2i(4, 4))
		return Gen3Canvas.rotated(room.image, TAU * angle / 256.0))
	Gen3Scene.centered(canvas, spark, (FIRST_CELL + Vector2i(bolts, 0)) * 8 + Vector2i(4, 4))


static func _angle(frames: int) -> int:
	var angle: int = 0
	var left: int = frames
	for turn: Array in TURNS:
		angle += int(turn[0]) * mini(left, turn[1])
		left = maxi(left - int(turn[1]), 0)
	return angle & 0xFF
