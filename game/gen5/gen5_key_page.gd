class_name Gen5KeyPage
extends Gen5LinkPage
## A key of the sequels' Key System is won (`KeySystemFlow_SequenceGameClear`): it opens its lock, or passes by when that was open.

enum Told { EASY = 89, CHALLENGE, TREEHOLLOW, TOWER, IRON = 103, ICEBERG, EASY_AGAIN = 107, CHALLENGE_AGAIN, IRON_AGAIN, ICEBERG_AGAIN }
const OPENED: Dictionary[Gen5Keys.Kind, Vector3i] = { ## What it opens, and what is told, the first time and later.
	Gen5Keys.Kind.EASY: Vector3i(Text.EASY, Told.EASY, Told.EASY_AGAIN),
	Gen5Keys.Kind.CHALLENGE: Vector3i(Text.CHALLENGE, Told.CHALLENGE, Told.CHALLENGE_AGAIN),
	Gen5Keys.Kind.IRON: Vector3i(Text.IRON, Told.IRON, Told.IRON_AGAIN),
	Gen5Keys.Kind.ICEBERG: Vector3i(Text.ICEBERG, Told.ICEBERG, Told.ICEBERG_AGAIN),
}
const CITY_KEYS: Dictionary[StringName, Vector2i] = {RomRegistry.BLACK2: Vector2i(Told.TREEHOLLOW, 1), RomRegistry.WHITE2: Vector2i(Told.TOWER, 2)} ## And colours.
const COLOURS: Array[int] = [2, 1, 1, 1, 2] ## By [enum Gen5Keys.Kind].
const PLATE := Rect2i(128, 208, 0, -94) ## Where each comes from, and by how much.
const DROP := Rect2i(184, -32, 0, 136)
const PUSH := Rect2i(184, 104, 0, 18)
const PASS_IN := Rect2i(128, -32, 0, 136)
const PASS_OUT := Rect2i(128, 104, 0, 184)
const LOCK_FROM := Vector2i(56, 0) ## The plate.
const GLOW_AT := Vector2i(184, 114)
const NAME := Vector2i(16, 2)
const NAME_ROW: int = 3
const RISES: int = 70 ## Vertical blanks.
const DIP: float = -3.0 ## Dots a blank that the plate rises at first.
const HOLDS: int = 61
const AFTER: int = 121

var _kind: Gen5Keys.Kind
var _open: bool ## Its lock already.
var _key: Gen4Sprite


func _init(game_data: GameData, game_state: Gen4State, kind: Gen5Keys.Kind) -> void:
	super(game_data, game_state)
	_kind = kind
	_open = kind == Gen5Keys.Kind.CITY or Gen5Keys.usable(state, kind)
	Gen4Talk.drop(_title)
	top.drop(Layer.PICTURE)
	_key = _put(Motion.KEY, DROP.position)
	_key.show_cells(_open_cells().one_row(), Motion.KEY)
	_key.row = CITY_KEYS[data.id].y if kind == Gen5Keys.Kind.CITY else COLOURS[kind]


func _put(motion: Motion, at: Vector2i, order: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = top.sprite(_cells, motion, at, 1, order)
	out.speed = Gen5View.FRAMES
	out.visible = false
	return out


func _tell() -> void:
	sounds.append({"kind": "push_music", "id": SONG, "frames": 0})
	shade(DARK, 0, 0)
	await shaded()
	if _open:
		await _pass()
	else:
		await _unlock()
	Gen5Keys.win(state, _kind)
	shade(0, DARK, 0)
	await shaded()
	sounds.append({"kind": "pop_music", "out": 0, "in": 0})
	finish({})


func _move(sprites: Array[Gen4Sprite], way: Rect2i, frames: int, still_turning: Gen4Sprite = null) -> void: ## And until [param still_turning] is over.
	var from: Array[Vector2i] = []
	for sprite: Gen4Sprite in sprites:
		from.append(Vector2i(sprite.position) - Vector2i(sprites[0].position))
	var blank: int = 0
	while blank < frames or (still_turning != null and not still_turning.finished()):
		blank = mini(blank + 2, frames)
		for index: int in sprites.size():
			sprites[index].position = way.position + from[index] + way.size * blank / frames
		await stepped


func _fall(way: Rect2i) -> void: ## The key, turning about itself until it shows its face.
	_key.position = way.position
	_key.play(Motion.KEY, true)
	_key.visible = true
	sound(&"SEQ_SE_SW_KEYSYS_02")
	await _move([_key], way, 150)
	while _key.frame != 0:
		await stepped
	_key.speed = 0.0
	await wait(HOLDS)


func _pass() -> void:
	await _fall(PASS_IN)
	await _tell_of(_texts[CITY_KEYS[data.id].x if _kind == Gen5Keys.Kind.CITY else OPENED[_kind].z])
	await _move([_key], PASS_OUT, 40)


func _unlock() -> void:
	var opened: Vector3i = OPENED[_kind]
	var letters: Gen4Cells = Gen5Common.text_cells(Gen5Font.of(data), NAME, [[_texts[opened.x], 0, 0]], Vector2i(INKS.x, INKS.y))
	var plate: Array[Gen4Sprite] = [_put(Motion.PLATE, PLATE.position, 2), _put(Motion.OPEN, PLATE.position + LOCK_FROM, 1), top.sprite(letters, 0, PLATE.position, 1, 1)]
	plate[1].speed = 0.0
	plate[2].row = NAME_ROW
	await _rise(plate)
	await wait(HOLDS)
	await _fall(DROP)
	_key.play(Motion.TURN)
	_key.speed = Gen5View.FRAMES
	await _move([_key], PUSH, 80, _key)
	sound(&"SEQ_SE_SW_KEYSYS_03")
	_key.visible = false
	plate[1].speed = Gen5View.FRAMES
	await _over(plate[1])
	var glow: Gen4Sprite = _put(Motion.GLOW, GLOW_AT)
	glow.z_index = Gen4Surface.depth(0, 0)
	glow.visible = true
	sound(&"SEQ_SE_SW_KEYSYS_04")
	await _over(glow)
	await wait(AFTER)
	await _tell_of(_texts[opened.y])
	await _move(plate, Rect2i(PLATE.position + PLATE.size, -PLATE.size), 40)


func _tell_of(text: String) -> void: ## The box stays when it is over.
	await read_out(_box(top, TALK), text, Gen5Printer.FAST)


func _rise(plate: Array[Gen4Sprite]) -> void:
	for sprite: Gen4Sprite in plate:
		sprite.visible = true
	var length: float = absf(PLATE.size.y)
	var gains: float = (length - DIP * RISES) * 2.0 / (RISES * RISES)
	for blank: int in range(2, RISES + 1, 2):
		var up: float = DIP * blank + gains * blank * blank / 2.0
		for index: int in plate.size():
			plate[index].position = PLATE.position + Vector2i(LOCK_FROM.x if index == 1 else 0, floori(-up))
		await stepped


func _over(sprite: Gen4Sprite) -> void: ## Once its motion is.
	while not sprite.finished():
		await stepped
	sprite.visible = false
