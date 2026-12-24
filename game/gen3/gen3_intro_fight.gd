class_name Gen3IntroFight
extends Gen3IntroBand # FireRed and LeafGreen's Gengar and Nidorino: they come in, one swipes, the other leaps, and all goes black.

const NIDORINO: int = 33
const CEL: int = 0x8000
const GENGAR_Y: int = 0x1F000
const GENGAR_IN: int = 0xEF00
const HALF: int = 120 # Gengar only shows right of here until it has come far enough.
const BOUNCE: int = 30
const PIECES: Array = [[0, 8, 64, Vector2i(0, 0), Vector2i(63, 63)], [64, 4, 32, Vector2i(64, 0), Vector2i(0, 63)], [96, 8, 64, Vector2i(0, 64), Vector2i(63, 0)], [160, 4, 32, Vector2i(64, 64), Vector2i(0, 0)]] # `gengar_back`'s four sprites: the first tile, columns, tiles, place and the point it grows from.
const BACK_AT := Vector2i(17, 40)
const NIDORINO_JOINT := Vector2i(0, 42)
const SWIPE_TIME: int = 12

var _nidorino := Gen3IntroNidorino.new()
var _field_x: int = 0
var _slow: bool = false
var _gengar := {"x": 0x1800, "speed": 0x400, "moves": 0, "cel": 0, "low": 0, "timer": 0, "still": false, "lift": Vector2i.ZERO}
var _here: bool = false
var _swing: Dictionary = {}
var _landed: bool = false
var _swipe: int = -1
var _tuft: Dictionary = {}
var _back: bool = false
var _zoom: int = -1


func _init(game_data: GameData) -> void:
	super(game_data)
	whiten()
	acts = [
		_open, _enter, _pass.bind(30, _nidorino.start.bind(Gen3IntroNidorino.Move.CRY)), _settled, _pass.bind(30, _raise), _hit, _settled_again,
		_pass.bind(16, _leap), _settled, _hop_again, _settled, _pass.bind(20, _nidorino.start.bind(Gen3IntroNidorino.Move.ATTACK)), _turn_back, _charge,
		_pass.bind(8, func() -> void: tint([&"view"], -2, 0, 16, BLACK)), faded, _pass.bind(60, Callable()),
	]


func _open() -> bool:
	if timer < 3:
		return false
	tints.erase(&"view")
	_nidorino.start(Gen3IntroNidorino.Move.ENTER)
	_here = true
	return true


func _enter() -> bool:
	if timer == 16:
		_tuft = {"x": 296 << 5, "slow": false}
	return _settled() and int(_gengar["x"]) >= GENGAR_IN


func _pass(frames: int, then: Callable) -> bool:
	if timer <= frames:
		return false
	if then.is_valid():
		then.call()
	return true


func _settled() -> bool:
	return _nidorino.move == Gen3IntroNidorino.Move.NONE


func _raise() -> void: # `Scene3_StartGengarAttack`.
	_gengar["still"] = true
	_swing = {"state": 0, "timer": 0, "wave": 64, "reach": Vector2i(32, 6)}


func _hit() -> bool:
	if _landed:
		_nidorino.start(Gen3IntroNidorino.Move.RECOIL)
	return _landed


func _settled_again() -> bool:
	if _settled():
		_gengar["still"] = false
	return _settled()


func _leap() -> void:
	_nidorino.hop(8, 12, 5)


func _hop_again() -> bool:
	_leap()
	return true


func _turn_back() -> bool: # Gengar's own layer gives way to sprites, which can grow.
	if _gengar["low"] != 0:
		return false
	_gengar["still"] = true
	_back = true
	return true


func _charge() -> bool:
	if timer == 48:
		tint([&"field"], 2, 0, 16, WHITE)
	if timer <= 120:
		return false
	_zoom = 0
	return true


func _move() -> void:
	if not _here:
		return
	if not _tuft.is_empty():
		_step_tuft()
	_field_x -= 0x20 if _slow else 0x400 # The scroll reaches the screen a frame before the sprites do, so it slows as the tuft arrives.
	_nidorino.step()
	if _nidorino.cried:
		sounds.append({"kind": "cry", "species": NIDORINO, "mode": 1})
	if _gengar["x"] < GENGAR_IN:
		_come()
	if not _gengar["still"]:
		_gengar["timer"] += 1
		if _gengar["timer"] >= BOUNCE:
			_gengar["timer"] = 0
			_gengar["low"] = int(_gengar["low"]) ^ 1
			_gengar["cel"] = _gengar["low"]
	if not _swing.is_empty():
		_step_swing()
	if _swipe >= 0:
		_swipe += 1
	if _zoom >= 0:
		_zoom = mini(_zoom + 1, 8)


func _come() -> void: # `Scene3_Task_GengarEnter`.
	_gengar["moves"] += 1
	if _gengar["moves"] >= 40 and _gengar["speed"] > 16:
		_gengar["speed"] -= 16
	_gengar["x"] = mini(int(_gengar["x"]) + int(_gengar["speed"]), GENGAR_IN)


func _step_tuft() -> void: # `SpriteCB_Grass`: the field slows down with it.
	_tuft["x"] -= 32 if _slow else 160
	var x: int = int(_tuft["x"]) >> 5
	if x <= 52:
		_slow = true
	if x <= -32:
		_tuft = {}


func _step_swing() -> void: # `Scene3_Task_GengarAttack`: the arm goes up, waits, and comes down.
	_swing["timer"] += 1
	var time: int = _swing["timer"]
	var last: int = 0
	match _swing["state"]:
		0:
			_gengar["cel"] = 2
			last = 1
		1:
			_swing["wave"] -= 2
			last = 16
		2:
			_landed = _landed or time == 14
			last = 16
		3:
			_swing["wave"] += 8
			last = 8
			if time == 4:
				_swipe = 0
				_gengar["cel"] = 3
				_swing["reach"] = Vector2i(48, 32)
		4:
			_swing["wave"] -= 8
			last = 4
			if time == last:
				_gengar["cel"] = 0
				_swing["wave"] = 64
	var reach: Vector2i = _swing["reach"]
	var wave: int = _swing["wave"]
	_gengar["lift"] = Vector2i(cosine(wave, reach.x), sine(wave, reach.y) - reach.y)
	if time >= last:
		_swing["state"] += 1
		_swing["timer"] = 0
		if _swing["state"] == 5:
			_swing = {}


func _draw(canvas: Gen3Canvas) -> void:
	var field: Image = scene_layer("field", "field_palette", 1)
	var white: Array = tints.get(&"field", [0, WHITE])
	canvas.draw_wrapped(tinted("field", field, white[0], white[1]), Vector2i(_field_x >> 8, 0), BAND)
	if not _here:
		return
	for grain: Dictionary in _nidorino.dust:
		if (int(grain["age"]) + int(grain["odd"])) >> 1 & 1 == 0:
			centered(canvas, cel("dust", "dust_palette", 2, Gen3IntroNidorino.dust_cel(grain["age"]) * 4, 4), (grain["at"] as Vector2i) / 16)
	var size: int = 256 + maxi(_zoom, 0) * 32
	var corner: Vector2i = _nidorino.at + _nidorino.offset - Vector2i(32, 32)
	_draw_from(canvas, cel("nidorino", "nidorino_palette", 8, _nidorino.cel * 64, 64), corner, NIDORINO_JOINT, size)
	if _back:
		for piece: Array in PIECES:
			_draw_from(canvas, cel("gengar_back", "gengar_palette", piece[1], piece[0], piece[2]), BACK_AT + piece[3], piece[4], size)
	if _swipe >= 0 and _swipe < SWIPE_TIME and _swipe & 1 == 0:
		var late: int = int(_swipe >= 8)
		centered(canvas, cel("swipe", "swipe_palette", 4, late * 32, 32), Vector2i(132, 78))
		centered(canvas, cel("swipe", "swipe_palette", 4, 64 + late * 8, 8), Vector2i(132, 118))
	if not _back:
		var lift: Vector2i = _gengar["lift"]
		var view: Rect2i = BAND
		if _gengar["x"] < CEL:
			view = Rect2i(HALF, BAND.position.y, BAND.size.x - HALF, BAND.size.y)
		var scroll := Vector2i((int(_gengar["x"]) >> 8) + lift.x, (GENGAR_Y + int(_gengar["cel"]) * CEL >> 8) + lift.y)
		canvas.draw_wrapped(scene_layer("gengar", "gengar_palette", 5, 64), scroll, view)
	if not _tuft.is_empty():
		centered(canvas, cel("tuft", "tuft_palette", 8, 0, 32), Vector2i(int(_tuft["x"]) >> 5, 112))


static func _draw_from(canvas: Gen3Canvas, sprite: Image, corner: Vector2i, joint: Vector2i, size: int) -> void: # `UpdateSpriteMatrixAnchorPos`: [param joint] stays where it is as the sprite grows.
	if size == 256:
		canvas.draw(sprite, corner)
		return
	var room: Vector2i = sprite.get_size()
	centered(canvas, Gen3Trig.sized(sprite, Vector2i(size, size)), corner + room / 2 + Vector2i(_kept(room.x, joint.x, size), _kept(room.y, joint.y, size)))


static func _kept(room: int, joint: int, size: int) -> int: # `GetAnchorCoord`.
	var grown: int = (room << 16) / (0x10000 / size)
	return joint - joint * grown / (room << 8) + (grown - (room << 8) >> 9)
