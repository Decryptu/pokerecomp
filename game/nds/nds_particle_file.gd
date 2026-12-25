class_name NdsParticleFile
extends RefCounted

## One SPA file of the DS particle library: the kinds of emitter it holds and their textures, which
## go into one picture so that a whole system is one draw. Lengths are in units of 1.0, angles in
## turns of 65536, colours as three channels of 31.

const MAGIC: String = " APS"
const HEADER: int = 32
const EMITTER: int = 88
const ONE: float = 4096.0
const WIDEST: int = 256 ## Of the picture the textures share, in texels.
enum Shape { POINT, SPHERE_SURFACE, RING, EVEN_RING, SPHERE, DISC, TUBE, CYLINDER, DOME_SURFACE, DOME }
enum Drawn { BILLBOARD, ALONG_BILLBOARD, POLYGON, ALONG_POLYGON }
enum Pull { GRAVITY, RANDOM, MAGNET, SPIN, PLANE, CONVERGENCE }
const PULL_SIZES: Array[int] = [8, 8, 16, 4, 8, 16]


class Kind: ## What one emitter and its particles are like.
	extends RefCounted
	var shape: Shape
	var axis_kind: int ## The circle's: Z, Y, X, or the emitter's own.
	var random_angle: bool
	var ends_itself: bool
	var follows: bool
	var shifted_animation: bool ## Looped animations start anywhere.
	var children_first: bool
	var parent_hidden: bool
	var in_view: bool ## Moved by its base after the camera and not before.
	var turns: bool
	var base: Vector3
	var count: float
	var radius: float
	var length: float
	var axis: Vector3
	var colour: Vector3
	var out_speed: float
	var axis_speed: float
	var scale: float
	var aspect: float
	var delay: int
	var slowest_turn: int
	var fastest_turn: int
	var angle: int
	var life: int
	var particle_life: int
	var scale_spread: int
	var life_spread: int
	var speed_spread: int
	var interval: int
	var alpha: int
	var drag: float
	var texture: int
	var loop: int
	var stretch: float ## Of a billboard along its way, the more so the more it is seen from the side.
	var scale_way: int
	var offset: Vector2
	var look: Look
	var scaling: Dictionary = {}
	var colouring: Dictionary = {}
	var fading: Dictionary = {}
	var changing: Dictionary = {}
	var child: Dictionary = {}
	var pulls: Array[Dictionary] = []


class Look: ## How a particle, or a particle's particle, stands in the scene.
	extends RefCounted
	var drawn: Drawn
	var diagonal: bool ## Turns about (1, 1, 1) and not about Y.
	var lying: bool ## In the XZ plane and not the XY one.
	var to_emitter: bool
	var tiles: Vector2


var kinds: Array[Kind] = []
var areas := PackedVector4Array() ## Of each texture in [member picture], in texels.
var wraps := PackedInt32Array() ## Repeat S and T, then flip S and T.
var picture: Image


static func open(bytes: PackedByteArray) -> NdsParticleFile: ## Null for anything else.
	if bytes.size() < HEADER or bytes.slice(0, 4).get_string_from_ascii() != MAGIC:
		return null
	var out := NdsParticleFile.new()
	var at: int = HEADER
	for number: int in bytes.decode_u16(8):
		at = out._read_kind(bytes, at)
	if at != bytes.decode_u32(24):
		return null
	out._read_textures(bytes, at, bytes.decode_u16(10))
	return out


static func _length(bytes: PackedByteArray, at: int) -> float:
	return bytes.decode_s32(at) / ONE


static func _short(bytes: PackedByteArray, at: int) -> float:
	return bytes.decode_s16(at) / ONE


static func _point(bytes: PackedByteArray, at: int) -> Vector3:
	return Vector3(_length(bytes, at), _length(bytes, at + 4), _length(bytes, at + 8))


static func _short_point(bytes: PackedByteArray, at: int) -> Vector3:
	return Vector3(_short(bytes, at), _short(bytes, at + 2), _short(bytes, at + 4))


static func channels(colour: int) -> Vector3:
	return Vector3(colour & 31, colour >> 5 & 31, colour >> 10 & 31)


static func _tiles(word: int, at: int, flips: int) -> Vector2:
	return Vector2(1 << (word >> at & 3), 1 << (word >> at + 2 & 3)) * Vector2(-1.0 if flips & 1 else 1.0, -1.0 if flips & 2 else 1.0)


func _read_kind(bytes: PackedByteArray, start: int) -> int:
	var out := Kind.new()
	kinds.append(out)
	var flags: int = bytes.decode_u32(start)
	out.shape = (flags & 15) as Shape
	out.axis_kind = flags >> 6 & 3
	out.turns = flags >> 12 & 1
	out.random_angle = flags >> 13 & 1
	out.ends_itself = flags >> 14 & 1
	out.follows = flags >> 15 & 1
	out.shifted_animation = flags >> 20 & 1
	out.children_first = flags >> 21 & 1
	out.parent_hidden = flags >> 22 & 1
	out.in_view = flags >> 23 & 1
	_read_numbers(bytes, start, out)
	out.look = _look(flags >> 4 & 3, flags >> 17 & 3, flags >> 19 & 1)
	out.look.to_emitter = bytes.decode_u32(start + 72) >> 31 & 1
	out.look.tiles = _tiles(bytes.decode_u32(start + 72), 24, bytes.decode_u32(start + 76) & 3)
	var at: int = start + EMITTER
	for part: Array in [[8, 12, _read_scaling], [9, 12, _read_colouring], [10, 8, _read_fading], [11, 12, _read_changing], [16, 20, _read_child]]:
		if flags >> int(part[0]) & 1:
			(part[2] as Callable).call(bytes, at, out)
			at += int(part[1])
	for pull: int in PULL_SIZES.size():
		if flags >> (24 + pull) & 1:
			out.pulls.append(_read_pull(bytes, at, pull as Pull))
			at += PULL_SIZES[pull]
	return at


static func _look(drawn: int, axis: int, plane: int) -> Look:
	var out := Look.new()
	out.drawn = mini(drawn, Drawn.ALONG_POLYGON) as Drawn
	out.diagonal = axis == 1
	out.lying = plane == 1
	return out


static func _read_numbers(bytes: PackedByteArray, at: int, out: Kind) -> void:
	out.base = _point(bytes, at + 4)
	out.count = _length(bytes, at + 16)
	out.radius = _length(bytes, at + 20)
	out.length = _length(bytes, at + 24)
	out.axis = _short_point(bytes, at + 28)
	out.colour = channels(bytes.decode_u16(at + 34))
	out.out_speed = _length(bytes, at + 36)
	out.axis_speed = _length(bytes, at + 40)
	out.scale = _length(bytes, at + 44)
	out.aspect = _short(bytes, at + 48)
	out.delay = bytes.decode_u16(at + 50)
	out.slowest_turn = bytes.decode_s16(at + 52)
	out.fastest_turn = bytes.decode_s16(at + 54)
	out.angle = bytes.decode_u16(at + 56)
	out.life = bytes.decode_u16(at + 60)
	out.particle_life = bytes.decode_u16(at + 62)
	out.scale_spread = bytes[at + 64]
	out.life_spread = bytes[at + 65]
	out.speed_spread = bytes[at + 66]
	out.interval = maxi(bytes[at + 68], 1)
	out.alpha = bytes[at + 69]
	out.drag = (bytes[at + 70] + 384) / 512.0
	out.texture = bytes[at + 71]
	out.loop = maxi(bytes[at + 72], 1)
	out.stretch = bytes.decode_u16(at + 73) / ONE
	out.scale_way = bytes[at + 75] >> 4 & 7
	out.offset = Vector2(_short(bytes, at + 80), _short(bytes, at + 82))


static func _read_scaling(bytes: PackedByteArray, at: int, out: Kind) -> void:
	out.scaling = {"start": _short(bytes, at), "middle": _short(bytes, at + 2), "end": _short(bytes, at + 4), "in": bytes[at + 6], "out": bytes[at + 7], "loop": bytes[at + 8] & 1}


static func _read_colouring(bytes: PackedByteArray, at: int, out: Kind) -> void:
	var flags: int = bytes[at + 8]
	out.colouring = {"start": channels(bytes.decode_u16(at)), "end": channels(bytes.decode_u16(at + 2)), "in": bytes[at + 4], "peak": bytes[at + 5], "out": bytes[at + 6],
		"random": flags & 1, "loop": flags >> 1 & 1, "smooth": flags >> 2 & 1}


static func _read_fading(bytes: PackedByteArray, at: int, out: Kind) -> void:
	var levels: int = bytes.decode_u16(at)
	out.fading = {"start": levels & 31, "middle": levels >> 5 & 31, "end": levels >> 10 & 31, "spread": bytes[at + 2], "loop": bytes[at + 3] & 1, "in": bytes[at + 4], "out": bytes[at + 5]}


static func _read_changing(bytes: PackedByteArray, at: int, out: Kind) -> void:
	out.changing = {"textures": bytes.slice(at, at + bytes[at + 8]), "step": bytes[at + 9], "random": bytes[at + 10] & 1, "loop": bytes[at + 10] >> 1 & 1}


static func _read_child(bytes: PackedByteArray, at: int, out: Kind) -> void:
	var flags: int = bytes.decode_u16(at)
	var look: Look = _look(flags >> 7 & 3, flags >> 9 & 3, flags >> 11 & 1)
	var word: int = bytes.decode_u32(at + 16)
	look.tiles = _tiles(word, 0, word >> 4 & 3)
	look.to_emitter = word >> 6 & 1
	out.child = {"pulled": flags & 1, "scaling": flags >> 1 & 1, "fading": flags >> 2 & 1, "turning": flags >> 3 & 3, "follows": flags >> 5 & 1, "coloured": flags >> 6 & 1,
		"spread": _short(bytes, at + 2), "end": _short(bytes, at + 4), "life": bytes.decode_u16(at + 6), "speed": bytes[at + 8] / 256.0, "scale": (bytes[at + 9] + 1) / 64.0,
		"colour": channels(bytes.decode_u16(at + 10)), "count": bytes[at + 12], "delay": bytes[at + 13], "interval": maxi(bytes[at + 14], 1), "texture": bytes[at + 15], "look": look}


static func _read_pull(bytes: PackedByteArray, at: int, kind: Pull) -> Dictionary:
	match kind:
		Pull.GRAVITY: return {"kind": kind, "by": _short_point(bytes, at)}
		Pull.RANDOM: return {"kind": kind, "by": _short_point(bytes, at), "interval": maxi(bytes.decode_u16(at + 6), 1)}
		Pull.SPIN: return {"kind": kind, "angle": bytes.decode_u16(at) * TAU / 65536.0, "axis": [Vector3.RIGHT, Vector3.UP, Vector3.BACK][mini(bytes.decode_u16(at + 2), 2)]}
		Pull.PLANE: return {"kind": kind, "y": _length(bytes, at), "spring": _short(bytes, at + 4), "bounces": bytes.decode_u16(at + 6) & 3 == 1}
	return {"kind": kind, "target": _point(bytes, at), "force": _short(bytes, at + 12)}


func _read_textures(bytes: PackedByteArray, start: int, count: int) -> void: ## In rows as high as their tallest.
	var at: int = start
	var pictures: Array[Image] = []
	var pen := Vector2i.ZERO
	var tall: int = 0
	for number: int in count:
		var word: int = bytes.decode_u32(at + 4)
		var area := Vector2i(8 << (word >> 4 & 15), 8 << (word >> 8 & 15))
		var texels: int = at + HEADER
		var colours: int = at + bytes.decode_u32(at + 12)
		pictures.append(NdsTexture.picture(word & 15, area, bytes.slice(texels, texels + bytes.decode_u32(at + 8)), bytes.slice(colours, colours + bytes.decode_u32(at + 16)), word >> 16 & 1))
		if pen.x + area.x > WIDEST:
			pen = Vector2i(0, pen.y + tall)
			tall = 0
		areas.append(Vector4(pen.x, pen.y, area.x, area.y))
		wraps.append(word >> 12 & 15)
		pen.x += area.x
		tall = maxi(tall, area.y)
		at += bytes.decode_u32(at + 28)
	picture = Image.create_empty(WIDEST, maxi(pen.y + tall, 1), false, Image.FORMAT_RGBA8)
	for number: int in count:
		var area: Vector4 = areas[number]
		picture.blit_rect(pictures[number], Rect2i(Vector2i.ZERO, Vector2i(int(area.z), int(area.w))), Vector2i(int(area.x), int(area.y)))
