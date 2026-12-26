class_name Gen4CreditsRider
extends RefCounted

## The player on a bicycle in Platinum's credits (`ECCommon_AnimatePlayerSprite`): pedals, and now and then looks round,
## blinking. The eyes are four tiles written over the picture, so there is one sprite with them open and one with them shut.

const FIRST: Array[int] = [27, 32] ## Lucas' and Dawn's five files: eyes, characters, cells, sequences and colours.
const EYES: Array[int] = [0x1D, 0x45] ## The first of the tiles written over, two on each of two rows of 8.
const BYTE_PIXELS: int = 2
const AT := Vector2i(192, 160)
const PRIORITY: int = 1
const ORDER: int = 51
enum { PEDALS, LOOKS, SCARF }
const RESTLESS: int = 16 ## Turns of the pedals before a look round.
const ODDS: int = 5
const OPEN_FOR: int = 40
const SHUT_FOR: int = 1

var _sprites: Array[Gen4Sprite] = [] ## Eyes open, and shut.
var _scarf: Gen4Sprite
var _random: Gen3Random
var _turns: int = 0 ## Of the pedals; -1 while looking round.
var _shut: bool = false ## What the next blink shows.
var _wait: int = 0
var _blinks: int = 0


func _init(files: Gen4Files, surface: Gen4Surface, state: Gen4State, tint: Color, sixteenths: int) -> void:
	_random = state.random
	var gender: int = state.gender
	var first: int = FIRST[gender]
	var colours := Gen4Palette.new(Gen4Palette.ROW)
	colours.load(files, Gen4CreditsPage.ARCHIVE, first + 4)
	colours.blend(0, Gen4Palette.ROW, tint, sixteenths, colours.bytes.duplicate())
	var open: Gen4Cells = Gen4Cells.open(files, Gen4CreditsPage.ARCHIVE, first + 1, first + 2, first + 3)
	var shut: Gen4Cells = Gen4Cells.open(files, Gen4CreditsPage.ARCHIVE, first + 1, first + 2, first + 3)
	var eyes: PackedByteArray = Nds2d.characters(files.unpacked(Gen4CreditsPage.ARCHIVE, first))["pixels"]
	for source: int in shut.sources: # Every pose has a face of its own.
		_draw_over(shut, source * BYTE_PIXELS + EYES[gender] * Nds2d.TILE_PIXELS, eyes.slice(4 * Nds2d.TILE_PIXELS))
	_scarf = _sprite(surface, open, SCARF, colours) # The further of the two: it is under what comes after it.
	_sprites = [_sprite(surface, open, PEDALS, colours), _sprite(surface, shut, PEDALS, colours)]
	_sprites[1].visible = false


static func _draw_over(cells: Gen4Cells, first: int, eyes: PackedByteArray) -> void: ## [param first]: a pixel of the characters.
	for tile: int in 4:
		var to: int = first + (tile % 2 + tile / 2 * 8) * Nds2d.TILE_PIXELS
		for dot: int in (Nds2d.TILE_PIXELS if to < cells.pixels.size() else 0):
			cells.pixels[to + dot] = eyes[tile * Nds2d.TILE_PIXELS + dot]


static func _sprite(surface: Gen4Surface, cells: Gen4Cells, sequence: int, colours: Gen4Palette) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(cells, sequence, AT, PRIORITY, ORDER)
	out.palette = colours
	out.speed = Gen4Sprite.SPEED
	return out


func step() -> void:
	if _turns == -1:
		_blink()
	if _sprites[0].finished():
		_turn()
	_scarf.step()
	for sprite: Gen4Sprite in _sprites:
		sprite.step()


func _blink() -> void:
	if _wait > 0:
		_wait -= 1
		return
	_sprites[0].visible = not _shut
	_sprites[1].visible = _shut
	_wait = SHUT_FOR if _shut else OPEN_FOR
	if not _shut:
		if _blinks % 3 != 0:
			_blinks += 1
		elif _random.next() & 1 != 0:
			_wait = _random.next() % 10
			_blinks += 1
	_shut = not _shut


func _turn() -> void:
	_turns += 1
	var next: int = PEDALS
	if _turns > RESTLESS and _random.next() % ODDS == 0:
		next = LOOKS
		_turns = -1
	for sprite: Gen4Sprite in _sprites:
		sprite.play(next, true)


func close() -> void:
	for sprite: Gen4Sprite in [_scarf, _sprites[0], _sprites[1]]:
		sprite.queue_free()
