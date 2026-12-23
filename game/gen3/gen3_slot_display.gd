class_name Gen3SlotDisplay
extends RefCounted # The lit panel beside Mauville's reels: `sDigitalDisplayScenes` and the callbacks that move its letters.

enum Scene { INSERT, STOP, WIN, LOSE, REEL_TIME, REGULAR, BIG }

const SCENES: Array = [ # Each letter's row of [constant LETTERS], then of [constant MOVES]; its number among its kind is its order there.
	[[25, 34, 0], [2, 0, 0], [9, 16, 0]],
	[[10, 1, 0], [11, 2, 0], [12, 3, 0], [13, 4, 0], [5, 5, 0], [8, 6, 0]],
	[[3, 7, 0], [8, 17, 0]],
	[[4, 8, 0], [6, 9, 0], [6, 10, 1], [6, 11, 2], [6, 12, 3]],
	[[0, 13, 0], [1, 14, 0], [7, 15, 0]],
	[[22, 18, 0], [23, 19, 1], [24, 20, 2], [14, 21, 3], [15, 22, 4], [16, 23, 5], [17, 24, 6], [18, 25, 7], [8, 17, 0]],
	[[19, 26, 0], [20, 27, 1], [21, 28, 2], [14, 29, 3], [15, 30, 4], [16, 31, 5], [17, 32, 6], [18, 33, 7], [8, 17, 0]],
]
const LETTERS: Array = [ # By `DIG_SPRITE_*`: the first tile, the sheet's columns and rows, then the part's first column and width.
	[0, 8, 6, 0, 8], [0x30, 8, 2, 0, 8], [0x40, 8, 2, 0, 8], [0x60, 8, 3, 0, 8], [0x80, 8, 4, 0, 8],
	[0xE0, 4, 4, 0, 4], [0x100, 4, 4, 0, 4], [0x114, 2, 2, 0, 2], [0x130, 6, 6, 0, 6], [0x178, 4, 3, 0, 4],
	[0x50, 8, 2, 0, 2], [0x50, 8, 2, 2, 2], [0x50, 8, 2, 4, 2], [0x50, 8, 2, 6, 2],
	[0xA0, 8, 2, 0, 2], [0xA0, 8, 2, 2, 1], [0xA0, 8, 2, 3, 2], [0xA0, 8, 2, 5, 1], [0xA0, 8, 2, 6, 2],
	[0xB0, 8, 3, 0, 3], [0xB0, 8, 3, 3, 2], [0xB0, 8, 3, 5, 3], [0xC8, 8, 3, 0, 3], [0xC8, 8, 3, 3, 2], [0xC8, 8, 3, 5, 3],
]
const SMALL_SMOKE: Array = [0x110, 2, 2, 0, 2]
const A_BUTTON: int = 5
const SMOKE: int = 6
const NUMBER: int = 7
const EMPTY: int = 25
const FLIP: int = 1 << 6 # `ANIMCMD_FRAME`'s hFlip, above the six bits of its duration.
const STILL: Array = [[[0, 1]]]
const FLASHING: Array = [[0, 30], [1, 30], [Gen3SpriteAnim.JUMP, 0]]
const ANIMS: Dictionary = { # By `DIG_SPRITE_*`.
	A_BUTTON: [FLASHING, [[1, 1]]],
	NUMBER: [[[0, 1]], [[1, 1]], [[2, 1]], [[3, 1]], [[4, 1]]],
	8: [[[0, 16], [1, 16], [0, 16], [1, 16 | FLIP], [Gen3SpriteAnim.JUMP, 0]], [[0, 1]]],
	9: [FLASHING],
}
const MOVES: Array[StringName] = [ # `sDigitalDisplay_SpriteCallbacks`.
	&"_still", &"_drop", &"_drop", &"_drop", &"_drop", &"_focus", &"_rock", &"_still", &"_still",
	&"_smoke", &"_smoke", &"_smoke", &"_smoke", &"_slide_right", &"_slide_left", &"_slide_number", &"_still", &"_shine_ball",
	&"_gather", &"_gather", &"_gather", &"_gather", &"_gather", &"_gather", &"_gather", &"_gather",
	&"_spiral", &"_spiral", &"_spiral", &"_spiral", &"_spiral", &"_spiral", &"_spiral", &"_spiral", &"_unveil",
]
const RIGHT: int = 208 # The panel's middle, where words come to rest.
const HOLD: int = 90
const SMOKE_DRIFT: Array[Vector2i] = [Vector2i(4, 4), Vector2i(-4, 4), Vector2i(4, -4), Vector2i(-4, -4)]
const GATHER_FROM: Array[Vector2i] = [Vector2i(0, -32), Vector2i(-40, 0), Vector2i(0, -32), Vector2i(0, -48), Vector2i(48, 0), Vector2i(0, -48), Vector2i(24, 0), Vector2i(0, -48)]
const GATHER_DELAYS: Array[int] = [16, 12, 16, 0, 0, 4, 8, 8]
const SPIRAL_ANGLES: Array[int] = [160, 192, 224, 104, 80, 64, 48, 24]
const SHINE_FRAMES: Array[int] = [4, 4, 4, 25]
const PALETTE: int = 0xC0

class Letter:
	var kind: int = 0
	var move: StringName
	var number: int = 0
	var at := Vector2i.ZERO
	var off := Vector2i.ZERO
	var state: int = 0
	var count: int = 0
	var beat: int = 0
	var turns: int = 0
	var busy: bool = true
	var hidden: bool = false
	var small: bool = false
	var mosaic: int = 0
	var anim: Gen3SpriteAnim

var scene: int = -1
var _screen_ref: WeakRef
var _screen: Gen3Scene:
	get: return _screen_ref.get_ref()
var _assets: Gen3Assets
var _reels: Gen3HoennReels
var _letters: Array[Letter] = []
var _veil := Rect2i() # Where WIN0 keeps the letters out of sight.
var _shine: int = -1


func _init(screen: Gen3Scene, assets: Gen3Assets, reels: Gen3HoennReels) -> void:
	_screen_ref = weakref(screen)
	_assets = assets
	_reels = reels


func open(which: int) -> void: # `CreateDigitalDisplayScene`.
	close()
	scene = which
	for row: Array in SCENES[which]:
		_add(row[0], MOVES[row[1]], _place(row[1]), row[2])


func _place(index: int) -> Vector2i:
	var places: PackedByteArray = _assets.bytes("display_places")
	return Vector2i(places.decode_s16(index * 4), places.decode_s16(index * 4 + 2))


func _add(kind: int, move: StringName, at: Vector2i, number: int) -> void:
	var letter := Letter.new()
	letter.kind = kind
	letter.move = move
	letter.at = at
	letter.number = number
	letter.anim = Gen3Scene.anim(ANIMS.get(kind, STILL))
	_letters.append(letter)


func close() -> void:
	scene = -1
	_letters.clear()
	_veil = Rect2i()
	_shine = -1


func busy() -> bool: # Not `IsDigitalDisplayAnimFinished`.
	return _letters.any(func(letter: Letter) -> bool: return letter.busy)


func step() -> void:
	for letter: Letter in _letters.duplicate():
		call(letter.move, letter)
		letter.anim.animate()


func _still(letter: Letter) -> void:
	letter.busy = false


func _drop(letter: Letter) -> void: # `SpriteCB_DigitalDisplay_Stop`.
	if letter.state == 0:
		letter.count += 1
		letter.state = int(letter.count > 8)
	elif letter.state == 1:
		letter.at.y = mini(letter.at.y + 2, 0x30)
		if letter.at.y == 0x30:
			letter.state = 2
			letter.busy = false


func _focus(letter: Letter) -> void: # `SpriteCB_DigitalDisplay_AButtonStop`: out of a mosaic.
	if letter.state == 0:
		letter.count += 1
		letter.hidden = letter.count <= 0x20
		if not letter.hidden:
			letter.state = 1
			letter.count = 5
			letter.mosaic = 5
			letter.anim.start(1)
	elif letter.state == 1:
		letter.count = maxi(letter.count - (letter.beat >> 8), 0)
		letter.mosaic = letter.count
		letter.beat = (letter.beat & 0xFF) + 0x80
		if letter.count == 0:
			letter.state = 2
			letter.busy = false
			letter.anim.start(0)


func _rock(letter: Letter) -> void: # `SpriteCB_DigitalDisplay_PokeballRocking`: falls, bounces, then rocks.
	if letter.state < 2:
		letter.anim.paused = true
		letter.state = 1
		letter.at.y = mini(letter.at.y + 8, 0x70)
		if letter.at.y == 0x70:
			letter.count = 16
			letter.state = 2
	elif letter.state == 2:
		if letter.beat == 0:
			letter.at.y -= letter.count
			letter.count = -letter.count
			letter.turns += 1
			if letter.turns >= 2:
				letter.count = letter.count >> 2
				letter.turns = 0
				if letter.count == 0:
					letter.state = 3
					letter.busy = false
					letter.anim.paused = false
		letter.beat = (letter.beat + 1) & 7


func _smoke(letter: Letter) -> void:
	if letter.count >= 16:
		letter.small = not letter.small
		letter.count = 0
	else:
		letter.count += 1
	letter.off = SMOKE_DRIFT[letter.number] if letter.small else Vector2i.ZERO


func _slide(letter: Letter, by: int, rest: int, gone: int) -> void: # In to [param rest], a pause, and out past [param gone]; states run from 0.
	match letter.state:
		0:
			letter.at.x += by
			if (letter.at.x - rest) * by >= 0:
				letter.at.x = rest
				letter.state = 1
		1:
			letter.count += 1
			letter.state = 1 + int(letter.count > HOLD)
		2:
			letter.at.x += by
			letter.state = 2 + int((letter.at.x - gone) * by >= 0)
		3:
			letter.busy = false


func _slide_right(letter: Letter) -> void:
	_slide(letter, 4, RIGHT, 272)


func _slide_left(letter: Letter) -> void:
	_slide(letter, -4, RIGHT, 144)


func _slide_number(letter: Letter) -> void:
	if letter.beat < 4:
		if letter.beat == 0:
			letter.anim.start(maxi(_reels.spins_left - 1, 0))
		letter.beat += 1
		return
	_slide(letter, 4, RIGHT, 248)


func _shine_ball(letter: Letter) -> void: # `SpriteCB_DigitalDisplay_PokeballShining`.
	letter.busy = false
	letter.anim.start_if_different(1)
	_shine = letter.count
	letter.beat += 1
	if letter.beat >= SHINE_FRAMES[letter.count]:
		letter.count = (letter.count + 1) % SHINE_FRAMES.size()
		letter.beat = 0


func _gather(letter: Letter) -> void: # `SpriteCB_DigitalDisplay_RegBonus`.
	if letter.state == 0:
		letter.off = GATHER_FROM[letter.number]
		letter.count = GATHER_DELAYS[letter.number]
		letter.state = 1
	if letter.state == 1:
		letter.state = 1 + int(letter.count == 0)
		letter.count -= 1
	elif letter.state == 2:
		letter.off -= letter.off.sign() * 4


func _spiral(letter: Letter) -> void: # `SpriteCB_DigitalDisplay_BigBonus`.
	if letter.state == 0:
		letter.state = 1
		letter.count = 12
	letter.off = Vector2i(Gen3Scene.cosine(SPIRAL_ANGLES[letter.number], letter.count), Gen3Scene.sine(SPIRAL_ANGLES[letter.number], letter.count))
	letter.count = maxi(letter.count - 1, 0)


func _unveil(letter: Letter) -> void: # `SpriteCB_DigitalDisplay_AButtonStart`: the words open from the sides, then the button once a coin is in.
	letter.hidden = true
	if letter.state == 1 and _reels.bet > 0:
		letter.state = 2
		letter.count = 0
		_add(A_BUTTON, &"_wait", Vector2i(RIGHT, 116), 0)
	if letter.state & 1 != 0 or letter.state > 2:
		return
	letter.count += 2
	var half: int = maxi((32 if letter.state == 0 else 16) - letter.count, 0)
	_veil = Rect2i(RIGHT - half, 32 if letter.state == 0 else 104, half * 2, 104 if letter.state == 0 else 24)
	if letter.count > (51 if letter.state == 0 else 15):
		letter.state += 1
		_veil = Rect2i()


func _wait(_letter: Letter) -> void:
	pass


func draw(canvas: Gen3Canvas) -> void: # Lower letters lie in front.
	var order: Array[Letter] = _letters.filter(func(letter: Letter) -> bool: return not letter.hidden and letter.kind != EMPTY)
	order.sort_custom(func(one: Letter, other: Letter) -> bool: return one.at.y + one.off.y < other.at.y + other.off.y)
	for letter: Letter in order:
		var image: Image = _image(letter)
		var corner: Vector2i = letter.at + letter.off - image.get_size() / 2
		if letter.mosaic > 0:
			image = _blocky(image, letter.kind, corner, letter.mosaic + 1)
		if _veil.has_area() and _veil.intersects(Rect2i(corner, image.get_size())):
			_draw_veiled(canvas, image, corner)
		else:
			canvas.draw(image, corner)


func _draw_veiled(canvas: Gen3Canvas, image: Image, corner: Vector2i) -> void:
	var size: Vector2i = image.get_size()
	var top: int = clampi(_veil.position.y - corner.y, 0, size.y)
	var bottom: int = clampi(_veil.end.y - corner.y, 0, size.y)
	var left: int = clampi(_veil.position.x - corner.x, 0, size.x)
	var right: int = clampi(_veil.end.x - corner.x, 0, size.x)
	for part: Rect2i in [Rect2i(0, 0, size.x, top), Rect2i(0, bottom, size.x, size.y - bottom), Rect2i(0, top, left, bottom - top), Rect2i(right, top, size.x - right, bottom - top)]:
		if part.has_area():
			canvas.draw(image, corner + part.position, part)


func _colors() -> PackedInt32Array:
	if _shine >= 0 and _shine < 3:
		return _screen.colors_of("shine_palettes", _assets).slice(_shine * 16, _shine * 16 + 16)
	return _screen.colors_of("sprite_palettes", _assets).slice(PALETTE / 2, PALETTE / 2 + 16)


func _image(letter: Letter) -> Image:
	var part: Array = SMALL_SMOKE if letter.small else LETTERS[letter.kind]
	var flips: int = letter.number if letter.kind == SMOKE else int(letter.anim.h_flip)
	return _screen.cached(["letter", letter.kind, letter.small, letter.anim.image, flips, _shine], func() -> Image:
		var count: int = int(part[1]) * int(part[2])
		var sheet: Image = Gen3Canvas.tiles(_assets.bytes("display_tiles"), _colors(), part[1], int(part[0]) + letter.anim.image * count, count)
		var out: Image = sheet.get_region(Rect2i(int(part[3]) * 8, 0, int(part[4]) * 8, int(part[2]) * 8))
		if flips & 1 != 0:
			out.flip_x()
		if flips & 2 != 0:
			out.flip_y()
		return out)


func _blocky(image: Image, kind: int, corner: Vector2i, side: int) -> Image: # OBJ mosaic, whose blocks are the screen's.
	return _screen.cached(["mosaic", kind, corner, side], func() -> Image:
		var out: Image = image.duplicate()
		var bounds := Rect2i(Vector2i.ZERO, image.get_size())
		for y: int in bounds.size.y:
			for x: int in bounds.size.x:
				var from := Vector2i(x - (corner.x + x) % side, y - (corner.y + y) % side)
				out.set_pixel(x, y, image.get_pixelv(from) if bounds.has_point(from) else Color.TRANSPARENT)
		return out)
