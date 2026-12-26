class_name Gen4UndergroundBubbles
extends RefCounted
## Bubbles that drift about the screen until the pen has burst every one (`Traps_ProcessBubbles`).

enum Size { LARGE, MEDIUM, SMALL }

const ARCHIVE: StringName = &"ug_trap"
const TILES: int = 6
const CELLS: int = 5
const SEQUENCES: int = 4
const COLOURS: int = 7
const COUNTS: Dictionary[int, int] = {Gen4UndergroundTraps.Trap.FOAM: 7, Gen4UndergroundTraps.Trap.BUBBLE: 20}
const RADII: Dictionary[Size, int] = {Size.LARGE: 32, Size.MEDIUM: 28, Size.SMALL: 24}
const MOST_LARGE: int = 2 ## In a trap of bubbles, foam has none.
const MEDIUM := Vector2i(5, 3) ## So many, and up to so many less one more.
const TURN: int = 0x10000
const HALF: int = 0x8000
const BREATHES: int = 0x250
const BREATHES_FASTER: int = 100 ## Each than the one before.
const BREATHES_BY: float = 1.0 / 20.0
const BLEND := Vector2i(14, 7)
const APART: int = 4 ## Pictures of their sequence.

var _glass: Gen4SpriteGlass
var _bubbles: Array[Gen4Sprite] = []
var _sizes: Array[Size] = []
var _at: Array[Vector2] = []
var _angles := PackedInt32Array()
var _breaths := PackedInt32Array()
var _burst: Array[bool] = []
var _page: Gen4FieldPage


static func sizes(count: int, large: int, up_to_medium: int) -> Array[Size]: ## The large ones are the last, and furthest from the eye.
	var out: Array[Size] = []
	for index: int in count:
		var from_last: int = count - 1 - index
		out.append(Size.LARGE if from_last < large else Size.MEDIUM if from_last < up_to_medium else Size.SMALL)
	return out


static func bounced(at: Vector2, angle: int, radius: int) -> int: ## The way it goes on from a side of the screen, or as it went.
	if at.y < radius or at.y >= Gen4Surface.SIZE.y - radius:
		angle = TURN - 1 - angle
	if at.x < radius or at.x >= Gen4Surface.SIZE.x - radius:
		angle = posmod(TURN - 1 - (angle - HALF), TURN)
	return angle


func _init(page: Gen4FieldPage, trap: int) -> void:
	_page = page
	var field: Gen4Field = page.field
	page.top.sprite_colours.load(page.files, ARCHIVE, COLOURS)
	_glass = Gen4SpriteGlass.new(page.top, 1, BLEND.x, BLEND.y)
	var cells: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, TILES, CELLS, SEQUENCES)
	var large: int = field.below(MOST_LARGE) + 1 if trap == Gen4UndergroundTraps.Trap.BUBBLE else 0
	_sizes = sizes(COUNTS[trap], large, large + MEDIUM.x + field.below(MEDIUM.y))
	for index: int in _sizes.size():
		var radius: int = RADII[_sizes[index]]
		_at.append(Vector2(field.below(Gen4Surface.SIZE.x - radius * 2) + radius, field.below(Gen4Surface.SIZE.y - radius * 2) + radius))
		_angles.append(field.below(TURN))
		_breaths.append(field.below(TURN))
		_burst.append(false)
		var bubble: Gen4Sprite = _glass.add(cells, _sizes[index] * 2, _at[index])
		bubble.set_frame(index * APART % maxi(cells.sequences[_sizes[index] * 2]["frames"].size(), 1))
		bubble.speed = Gen4Sprite.SPEED
		_bubbles.append(bubble)
	page.sound(&"SEQ_SE_DP_FAWA")


func step(pad: Gen4Pad) -> bool:
	for index: int in _bubbles.size():
		if not _burst[index]:
			_breathe(index)
	_glass.step()
	if not false in _burst:
		return true
	if pad.touched:
		_prick(pad.touch)
	for index: int in _bubbles.size():
		if not _burst[index]:
			var angle: float = _angles[index] * TAU / TURN
			_at[index] += Vector2(cos(angle), -sin(angle))
			_angles[index] = bounced(_at[index], _angles[index], RADII[_sizes[index]])
	return false


func _breathe(index: int) -> void:
	_bubbles[index].position = _at[index].floor()
	_breaths[index] = (_breaths[index] + BREATHES + index * BREATHES_FASTER) % TURN
	_bubbles[index].scale = Vector2.ONE * (1.0 - (sin(_breaths[index] * TAU / TURN) + 1.0) * BREATHES_BY)


func _prick(at: Vector2i) -> void: ## The nearest to the eye alone.
	for index: int in _bubbles.size():
		if not _burst[index] and _at[index].distance_to(at) < RADII[_sizes[index]]:
			_page.sound(&"SEQ_SE_DP_UG_022")
			_bubbles[index].play(_sizes[index] * 2 + 1)
			_burst[index] = true
			return


func clear() -> void:
	_page.sounds.append({"kind": "stop_sound", "id": &"SEQ_SE_DP_FAWA"})
	_glass.free()
