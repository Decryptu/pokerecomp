class_name Gen4PokedexMeasures
extends RefCounted

## `pokedex_heightweight.c`: how a species and the player are set side by side in the Pokédex, and the
## scales they are weighed on (`ov21_021E737C.c`).

const ARCHIVE: StringName = &"zukan_data"
const WEIGHTS: int = 1
enum Who { MON, PLAYER }
const SCALES: Array[int] = [6, 5] ## Members by [enum Who] for a boy; those for a girl stand two before.
const PLACES: Array[int] = [10, 9]
const GIRL: int = -2
const WHOLE: float = 256.0
const PLAYER_WEIGHTS: Array[int] = [380, 340] ## Tenths of a kilogram.
const DEGREE: int = 182 ## In the hardware's circle of 65536.
const ARM: float = 56.0
const REST: int = 7 ## Rows from which on the arm no longer swings first.
const OUTCOMES: Array[Array] = [ ## Up to which difference, how fast the arm goes, how far, and the push that makes the lighter one jump.
	[0, 128, 0, 0], [10, 128, 728, 0], [20, 128, 546, 0], [30, 128, 728, 0], [40, 128, 910, 0], [50, 128, 1092, 0], [60, 128, 1274, 0], [70, 128, 1456, 0], [150, 128, 2730, 0],
	[300, 256, 2730, 0], [500, 384, 2730, 0], [750, 512, 2730, 0], [1050, 640, 2730, 0], [1550, 768, 2730, -2], [2350, 896, 2730, -4], [3500, 1024, 2730, -8], [65535, 1152, 2730, -16],
]
const SWINGING: int = 5 ## So many of the first rows swing.

var angle: int = 0 ## Clockwise: the player, on the right, goes down with it.
var _way: int = 0 ## 1 when the species is the heavier.
var _moves: Array[Vector2i] = [] ## Where the arm goes and how fast.
var _push: int = 0
var _steps: int = 0
var _hop := Vector2i.ZERO


func _init(files: Gen4Files, species: int, girl: bool) -> void:
	var difference: int = weight(files, species) - PLAYER_WEIGHTS[int(girl)]
	_way = 1 if difference >= 0 else -1
	var row: int = OUTCOMES.find_custom(func(each: Array) -> bool: return int(each[0]) >= absi(difference))
	var outcome: Array = OUTCOMES[row]
	if row < SWINGING:
		for time: int in 2:
			_moves.append_array([Vector2i(-3 * DEGREE * _way, DEGREE), Vector2i(3 * DEGREE * _way, DEGREE), Vector2i(0, DEGREE)])
	_moves.append(Vector2i(-int(outcome[2]) * _way, outcome[1]))
	_push = outcome[3]


static func weight(files: Gen4Files, species: int) -> int: ## Tenths of a kilogram.
	var bytes: PackedByteArray = files.member(ARCHIVE, WEIGHTS)
	return bytes.decode_s32(species * 4) if species * 4 + 3 < bytes.size() else 0


static func place(files: Gen4Files, species: int, side: Who, girl: bool) -> Vector2: ## How far down it stands, and how large it is.
	var from: int = GIRL if girl else 0
	var place_at: PackedByteArray = files.member(ARCHIVE, PLACES[side] + from)
	var scale: PackedByteArray = files.member(ARCHIVE, SCALES[side] + from)
	if species * 2 + 1 >= mini(place_at.size(), scale.size()):
		return Vector2(0, 1)
	return Vector2(place_at.decode_s16(species * 2), WHOLE / maxi(scale.decode_s16(species * 2), 1))


static func resized(cells: Gen4Cells, sequence: int, by: float) -> Array: ## `[cells, offset]`: the first cell of a sequence stretched, and how far its middle is from where the sprite stands.
	var cell: int = cells.sequences[sequence]["frames"][0]["cell"] if sequence < cells.sequences.size() else 0
	var image: Image = cells.image(cell)
	if image == null:
		return [Gen4Cells.new(), Vector2i.ZERO]
	var out: Image = image.duplicate()
	out.resize(maxi(roundi(image.get_width() * by), 1), maxi(roundi(image.get_height() * by), 1), Image.INTERPOLATE_NEAREST)
	var middle: Vector2 = Vector2(cells.offset(cell)) + Vector2(image.get_size()) / 2.0
	return [Gen4Cells.picture(out.get_data(), out.get_width(), out.get_height()), Vector2i((middle * by).round())]


# The scales.


func step() -> void:
	if not _moves.is_empty():
		var to: int = _moves[0].x
		angle = move_toward(angle, to, _moves[0].y)
		if angle == to:
			_moves.pop_front()
	elif _push != 0:
		_jump()


func settled() -> bool:
	return _moves.is_empty() and _push == 0


func _jump() -> void: ## `ov21_021E82C8`: up, down, and a shake.
	_steps += 1
	var last: int = -_push * 2
	if _steps <= last:
		_hop = Vector2i(0, _push * _steps + _steps * _steps / 2)
	elif _steps <= last + 2:
		_hop = Vector2i(2, 0)
	elif _steps <= last + 4:
		_hop = Vector2i(-2, 0)
	else:
		_hop = Vector2i.ZERO
		_push = 0


func end_of(side: Who) -> Vector2i: ## Where that end of the arm is from its middle.
	var out: Vector2 = Vector2.from_angle(angle * TAU / 65536.0) * ARM
	return Vector2i(out if side == Who.PLAYER else -out)


func on(side: Who) -> Vector2i: ## The same of the one who stands there.
	return end_of(side) + (_hop if (side == Who.PLAYER) == (_way > 0) else Vector2i.ZERO)
