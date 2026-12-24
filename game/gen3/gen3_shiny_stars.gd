class_name Gen3ShinyStars
extends RefCounted # `Task_ShinyStars` around a Pokémon that stands on the map: five gold stars go round it while five cross it.

const FRAMES: int = 42
const PICTURE: String = "233" # `ANIM_TAG_GOLD_STARS`.
const BETWEEN: int = 4 # Frames from one star to the next.
const ROUND: int = 16 # A battler's own circle is half as wide again, as its picture is.
const TURN: int = 12
const ACROSS := Vector2i(-22, 22)
const SPEED: int = 4
const WAIT: int = 4
const LARGE: Array = [0, Vector2i(16, 16)] # First tile and size, of the star each path begins with.
const SMALL: Array[Array] = [[4, Vector2i(8, 8)], [4, Vector2i(8, 8)], [4, Vector2i(8, 8)], [5, Vector2i(8, 8)]]


static func rows(world: Gen3WorldAPI, cell: Vector2, age: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var assets: Gen3Assets = world.data.gen3_assets(&"battle_anim")
	var colors: PackedByteArray = world.field.host.objects.sprites.weather.tinted(assets.bytes("palette_" + PICTURE).slice(0, 32))
	var middle: Vector2i = Vector2i(((cell + Vector2(Gen3WorldAPI.OFFSET)) * PokeWorldAPI.CELL_PIXELS).round()) + Vector2i(8, 4)
	for star: int in SMALL.size() + 1:
		var shape: Array = LARGE if star == 0 else SMALL[star - 1]
		for at: Vector2i in _places(age - star * BETWEEN):
			var first: int = int(shape[0]) * GbaTiles.TILE_BYTES
			out.append({"map_position": middle + at, "size": shape[1], "flip": Vector2i.ZERO, "priority": 1, "subpriority": 0, "colors": colors,
				"tiles": assets.bytes("picture_" + PICTURE).slice(first, first + (shape[1] as Vector2i).x * (shape[1] as Vector2i).y / 2)})
	return out


static func _places(age: int) -> Array[Vector2i]: # Of one star of each path, [param age] frames after they set out.
	var out: Array[Vector2i] = []
	if age >= 0 and age * TURN <= 255:
		out.append(Vector2i(Gen3Trig.sine(age * TURN) * ROUND >> 8, Gen3Trig.sine(age * TURN + 64) * ROUND >> 8))
	var crossed: Vector2i = ACROSS + Vector2i(SPEED, -SPEED) * (age - WAIT)
	if age >= WAIT and crossed.x <= -ACROSS.x:
		out.append(crossed)
	return out
