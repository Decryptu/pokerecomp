class_name Gen4UndergroundBoulder
extends RefCounted
## A boulder that falls before the player and has to be knocked to pieces with the pen (`Traps_ProcessBoulder`); that of
## a rock trap is half broken already.

enum State { SHADOW, WAITS, FALLS, LIES, CHIPPED, BREAKS }
enum Look { WHOLE, DUST, CHIP, BREAKING }

const ARCHIVE: StringName = &"ug_trap"
const TILES: int = 32 ## Whole; each worse picture is so many files further:
const WORSE: int = 3
const CELLS: int = 31
const SEQUENCES: int = 30
const COLOURS: int = 51
const SHADOW: int = 7050 ## Among the map's extra models.
const SHADOW_SIZE: float = 5.0
const SHADOW_GROWS: float = 0.2
const SHADOW_FRAMES: int = 20
const X: int = 128
const DOWN: int = 65
const SPEED: int = 5
const FASTER: int = 3
const RADIUS: int = 48
const SHAKES: int = 3
const HITS: int = 15 ## It takes this many and one more, from the first of these on:
const UNHURT: Dictionary[int, int] = {Gen4UndergroundTraps.Trap.ROCKFALL: -1, Gen4UndergroundTraps.Trap.ROCK: 5}
const HITS_EACH: int = 3 ## Until it looks worse.
const PIECES: int = 15 ## Sprites, the boulder among them.
const CHIPS_FLY: int = 20 ## Frames.
const CHIPS_FALL: int = 35 ## Pixels below the boulder's middle.
const BREAKS_FOR: int = 75
const BREAK_FRAMES: int = 8
const TREMBLES: int = 10
const CHIPS: Array[Array] = [ ## By how bad it is, those of all before it too: `[sprite, x, y from the boulder, its speeds]`.
	[[1, 128, -30, 2, -3]],
	[[2, 120, -30, -2, -3], [3, 100, -10, -2, -3]],
	[[4, 140, -10, 2, -3], [5, 140, -20, -2, -3], [6, 110, 0, -1, -2]],
	[[7, 128, -5, 3, -4], [8, 132, -15, -3, -4], [9, 112, 0, 1, -2], [10, 115, 2, 1, -2]],
	[[11, 105, -5, 2, -4], [12, 140, -15, -2, -4], [13, 135, -20, -2, -2], [14, 120, -11, 2, 0]],
]

var _page: Gen4FieldPage
var _pieces: Array[Gen4Sprite] = []
var _chips: Dictionary[int, Array] = {} ## Those in the air, `[at, speed]`.
var _state: State = State.SHADOW
var _timer: int = 0
var _y: int = 0
var _speed: int = SPEED
var _hurt: int
var _shake: int = 0


func _init(page: Gen4FieldPage, trap: int) -> void:
	_page = page
	_hurt = UNHURT[trap]
	page.top.sprite_colours.load(page.files, ARCHIVE, COLOURS)
	var cells: Gen4Cells = _picture(0)
	for index: int in PIECES:
		var piece: Gen4Sprite = page.top.sprite(cells, Look.CHIP, Vector2i.ZERO, 1, PIECES - index)
		piece.speed = Gen4Sprite.SPEED
		piece.visible = false
		_pieces.append(piece)
	if _hurt > 0:
		_wear()


func _picture(worse: int) -> Gen4Cells:
	return Gen4Cells.open(_page.files, ARCHIVE, TILES + worse * WORSE, CELLS, SEQUENCES)


func _wear() -> void:
	_pieces[0].change_cells(_picture(_hurt / HITS_EACH + 1))


static func hit(hurt: int) -> bool: ## Whether that many blows make it look worse.
	return hurt % HITS_EACH == HITS_EACH - 1


func step(pad: Gen4Pad) -> bool:
	_timer += 1
	match _state:
		State.SHADOW:
			_cast_shadow()
		State.WAITS:
			_grow_shadow()
			if _timer > SHADOW_FRAMES:
				_state = State.FALLS
				_pieces[0].play(Look.WHOLE)
		State.FALLS:
			_fall()
		State.LIES:
			_lie(pad)
		State.CHIPPED:
			_fly()
		State.BREAKS:
			return _break()
	return false


func _cast_shadow() -> void: ## `ov5_DrawGrowingFloorTexture`
	var at: Vector3i = _page.field.player.body.tile
	_page.effects.take(Gen4UndergroundTraps.floor_picture(SHADOW, Gen4UndergroundTraps.HOLE_PICTURE, Vector2i(at.x, at.z), 0.0))
	_page.sound(&"SEQ_SE_DP_FW466")
	_state = State.WAITS
	_timer = 0


func _grow_shadow() -> void:
	_page.effects.take({"kind": "model_set", "tag": SHADOW, "size": minf(_timer * SHADOW_GROWS, SHADOW_SIZE)})


func _fall() -> void:
	_grow_shadow()
	_pieces[0].position = Vector2(X, _y)
	_pieces[0].visible = true
	if _y <= DOWN:
		_y += _speed
		_speed += FASTER
		return
	_state = State.LIES
	_page.sound(&"SEQ_SE_DP_FW452")
	_page.effects.take({"kind": "model_remove", "tag": SHADOW})


func _lie(pad: Gen4Pad) -> void:
	if pad.touched and Vector2(pad.touch - Vector2i(X, _y)).length() < RADIUS:
		_shake = SHAKES
		_page.sound(&"SEQ_SE_DP_UG_023")
		_hurt += 1
		if hit(_hurt):
			_wear()
			_chip(_hurt / HITS_EACH)
	if _hurt > HITS:
		_state = State.BREAKS
		_timer = 0
		_shake = 0
	_tremble()


func _tremble() -> void:
	_shake = -(_shake + 1 if _shake < 0 else _shake)
	_pieces[0].position = Vector2(X + _shake, _y)


func _chip(bad: int) -> void:
	for stage: Array in CHIPS.slice(0, bad + 1):
		for chip: Array in stage:
			_chips[int(chip[0])] = [Vector2i(chip[1], _y + int(chip[2])), Vector2i(chip[3], chip[4])]
			_pieces[int(chip[0])].visible = true
	_state = State.CHIPPED
	_timer = 0


func _fly() -> void:
	for index: int in _chips.keys():
		var at: Vector2i = _chips[index][0] + _chips[index][1]
		_chips[index] = [at, _chips[index][1] + Vector2i(0, _timer)]
		_pieces[index].position = at
		if at.y > _y + CHIPS_FALL:
			_pieces[index].visible = false
			_chips.erase(index)
	if _timer == CHIPS_FLY:
		_state = State.LIES
	_tremble()


func _break() -> bool:
	if _timer == 1:
		_page.sound(&"SEQ_SE_DP_UG_026")
		_pieces[0].change_cells(_picture(HITS / HITS_EACH + 1))
		for index: int in range(1, 9):
			_raise_dust(index, Vector2i(70 + 12 * index, _y + 39 + index % 2))
		_raise_dust(10, Vector2i(100, _y + 21))
		_raise_dust(11, Vector2i(122, _y))
	_pieces[0].position = Vector2(X - TREMBLES / 2 + _page.field.below(TREMBLES), _y)
	_y += 1
	if _timer % BREAK_FRAMES != 0:
		_pieces[0].play(Look.BREAKING + _timer / BREAK_FRAMES, true)
	return _timer > BREAKS_FOR


func _raise_dust(index: int, at: Vector2i) -> void:
	_pieces[index].play(Look.DUST)
	_pieces[index].position = at
	_pieces[index].visible = true


func clear() -> void:
	_page.effects.take({"kind": "model_remove", "tag": SHADOW})
	for piece: Gen4Sprite in _pieces:
		piece.free()
	_pieces.clear()
