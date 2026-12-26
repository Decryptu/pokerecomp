class_name Gen4FrontierPerson
extends RefCounted
## Somebody in a [Gen4FrontierRoom]: the pictures a map shows them with, flat on the screen, walking as a room's
## script tells them to (`ov104_02231F74.c`, `ov63_0222BE18.c`).

const CARD: int = 32
const TILE: int = 16
const FRAMES: float = 16.0 ## Of the walking animation in the time of one tile.
const WAYS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const PACES: Array[int] = [0, 8, 16, 4, -8, -16, -4, -2] ## Steps by each group of four commands; below 0 for as many on the spot.
const DELAYS: int = 32 ## The commands from here on.
const DELAY_STEPS: Array[int] = [1, 2, 4, 8, 15, 16, 32]
const APPEAR: int = 39
const VANISH: int = 40
const NEAR: int = 45 ## The order of one at the top of the room; those further down stand before them.
const UNDER: int = NEAR + 1 ## Of all their shadows.
const SHADOW := Vector2i(8, 14)

var at: Vector2i ## In pixels of the room.
var facing: int
var looks: int
var shown: bool = true
var shadow: Gen4Sprite
var _sprite: Gen4Sprite
var _sheet: Gen4MapViewSheet
var _colours: PackedByteArray
var _commands: Array[Vector2i] = [] ## A movement and how many times.
var _from: Vector2i
var _steps: int = 0 ## Left of the tile it walks, out of [member _pace].
var _pace: int = 0
var _walks: bool = false
var _frame: float = 0.0


func _init(page: Gen4Page, of_looks: int, way: int, place: Vector2i) -> void:
	looks = of_looks
	at = place
	facing = way
	_sheet = Gen4MapViewSheet.open(page.files, page.data.id, looks)
	var textures: NdsTexture = _sheet.pictures() if _sheet != null else null
	if textures == null:
		return
	var pictures: Array[PackedByteArray] = []
	for index: int in textures.count():
		pictures.append(textures.indices(index))
	var area: Vector2i = textures.size(0)
	_sprite = page.top.sprite(Gen4Cells.pictures(pictures, area.x, area.y), 0, at, Gen4FrontierRoom.PEOPLE)
	_sprite.palette = Gen4Palette.new()
	_colours = textures.colours(0, textures.format(0), true)
	_sprite.palette.put(_colours, 0, Gen4Palette.ROW)
	_sprite.playing = false
	_draw()


func drop() -> void:
	for own: Gen4Sprite in [_sprite, shadow]:
		if own != null:
			own.queue_free()


func dim(sixteenths: int) -> void:
	if _sprite != null:
		_sprite.palette.blend(0, Gen4Palette.ROW, Color.BLACK, sixteenths, _colours)


func order(commands: Array[Vector2i]) -> void:
	_commands.append_array(commands)


func moving() -> bool:
	return _steps > 0 or not _commands.is_empty()


func step() -> void:
	if _steps == 0:
		_begin()
	if _steps == 0:
		return
	_steps -= 1
	if _pace == 0:
		return
	if _walks:
		at = _from + WAYS[facing] * (TILE * (_pace - _steps) / _pace)
	_frame += FRAMES / _pace
	_draw()


func _begin() -> void:
	while _steps == 0 and not _commands.is_empty():
		var action: int = _commands[0].x
		_commands[0].y -= 1
		if _commands[0].y <= 0 or action >= DELAYS:
			_commands.pop_front()
		_pace = 0
		if action == APPEAR or action == VANISH:
			shown = action == APPEAR
		elif action >= DELAYS:
			_steps = DELAY_STEPS[action - DELAYS]
		else:
			_go(action)
	if _commands.is_empty() and _steps == 0:
		_rest()


func _go(action: int) -> void:
	if facing != action & 3:
		facing = action & 3
		_frame = 0.0
	_pace = absi(PACES[action >> 2])
	_walks = PACES[action >> 2] > 0
	_steps = _pace
	_from = at
	if _pace == 0:
		_rest()


func _rest() -> void:
	_frame = 0.0
	_draw()


func _draw() -> void:
	if _sprite == null or _sheet.motions.size() <= facing:
		return
	var motion: Vector3i = _sheet.motions[facing]
	_sprite.set_frame(0)
	_sprite.play(_sheet.picture_at(motion.x + fmod(_frame, motion.y - motion.x + 1)).x)


func stand(scroll: Vector2i) -> void:
	shadow.visible = shown
	shadow.position = Vector2(at - scroll + SHADOW)
	if _sprite == null:
		return
	_sprite.visible = shown
	_sprite.position = Vector2(at - scroll + Gen4FrontierRoom.HALF)
	_sprite.z_index = Gen4Surface.depth(Gen4FrontierRoom.PEOPLE, clampi(NEAR - at.y / 8, 0, NEAR))
