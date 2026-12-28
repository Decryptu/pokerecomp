class_name Gen5FilmCutIn
extends RefCounted

## The pictures that take the place of a scene in a finished film (`pokewood_cutin.c`): four sprites, moved by a small script.

const COMMANDS: Dictionary[int, StringName] = {
	0: &"_move", 3: &"_nudge", 4: &"_load", 5: &"_wait", 6: &"_say", 7: &"_hush", 8: &"_sound", 9: &"_wait_for_sounds", 10: &"_stop_sounds",
} ## 1 and 2 are in no script.
const SPRITES: int = 4
const PICTURES: Array[int] = [3, 7] ## Where the first ones are named, by the player's gender: colours, characters, cells, motion.
const HEADER: int = 11
const STEP: int = 9
const MIDDLE := Vector2i(128, 96)
const FAR: int = 256
const WAYS: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
]
const NUDGES: Array[int] = [1, 0, 2, 3] ## Of [constant WAYS].
const NUDGE: int = 10 ## Dots, and ticks.
const SPEED: int = 50 ## Dots a tick at first, for what comes to a stop.
const ANSWER: int = 10
const PRIORITY: int = 1

var _page: Gen5BattlePage
var _row: Dictionary
var _girl: bool
var _script: PackedByteArray
var _sprites: Array[Gen4Sprite] = []


func _init(page: Gen5BattlePage, row: Dictionary) -> void:
	_page = page
	_row = row
	_girl = int(page.battle.setup.get("player_gender", 0)) == 1
	_script = page.files.member(&"pokewood_cutin_script", int(row["member"]))


func _at(word: int) -> int:
	return _script.decode_u16(word * 2)


func play() -> void:
	_show(range(4).map(func(which: int) -> int: return _at(PICTURES[int(_girl)] + which)))
	await _page.wait(2)
	for step: int in (_script.size() / 2 - HEADER) / STEP:
		var words: Array = range(STEP).map(func(word: int) -> int: return _at(HEADER + step * STEP + word))
		await call(COMMANDS[words[0]], words.slice(1))
		await _page.wait(2)
	_drop()


func _show(members: Array) -> void:
	_drop()
	var cells: Gen4Cells = Gen4Cells.open(_page.files, &"pokewood_cutin_gra", members[1], members[2], members[3])
	var colours := Gen4Palette.new()
	colours.put(Nds2d.palette(_page.files.unpacked(&"pokewood_cutin_gra", members[0])))
	for index: int in SPRITES:
		_sprites.append(_page.top.sprite(cells, index, Vector2i.ZERO, PRIORITY, index))
		_sprites[index].palette = colours
		_sprites[index].playing = false
		_sprites[index].visible = false


func _drop() -> void:
	for sprite: Gen4Sprite in _sprites:
		sprite.queue_free()
	_sprites.clear()


func _load(with: Array) -> void:
	await _page.wait(1)
	_show(with.slice(4) if _girl else with.slice(0, 4))
	await _page.wait(1)


func _move(with: Array) -> void: ## In from the side, or out of the middle.
	var sprite: Gen4Sprite = _sprites[with[0]]
	var by: Vector2i = WAYS[with[2]] * FAR
	await _slide(sprite, MIDDLE if Vector2i(sprite.position) == MIDDLE else MIDDLE - by, by, with[3], with[1] == 1)
	await _page.wait(1)


func _slide(sprite: Gen4Sprite, from: Vector2i, by: Vector2i, ticks: int, brakes: bool) -> void:
	sprite.visible = true
	for tick: int in range(1, ticks + 1):
		sprite.position = from + (by if tick == ticks else braked(by, ticks, tick) if brakes else steady(by, ticks, tick))
		await _page.wait(1)


static func steady(by: Vector2i, ticks: int, tick: int) -> Vector2i: ## `LinearMotion_Update`
	var each: Vector2i = by * NdsFixed.ONE / ticks * tick
	return Vector2i(each.x >> NdsFixed.SHIFT, each.y >> NdsFixed.SHIFT)


static func braked(by: Vector2i, ticks: int, tick: int) -> Vector2i: ## `AccelMotion_Update`
	var far: float = by.length()
	var slower: float = (far - SPEED * ticks) * 2.0 / (ticks * ticks)
	return Vector2i((Vector2(by) / far * (SPEED * tick + slower * tick * tick / 2.0)).floor())


func _nudge(with: Array) -> void:
	var sprite: Gen4Sprite = _sprites[with[0]]
	var from := Vector2i(sprite.position)
	var by: Vector2i = WAYS[NUDGES[with[1]]] * NUDGE
	await _page.wait(1)
	await _slide(sprite, from, by, NUDGE, false)
	await _page.wait(1)
	await _slide(sprite, from + by, -by, NUDGE, false)
	await _page.wait(1)


func _wait(with: Array) -> void:
	await _page.wait(with[0] + 1)


func _say(with: Array) -> void:
	await _page.tell(_row["answer"][with[1]] if with[0] >= ANSWER else _row["lines"][with[1]][with[0]])


func _hush(_with: Array) -> void:
	await _page.hide_words()


func _sound(with: Array) -> void:
	_page.sound(with[0])
	await _page.wait(1)


func _wait_for_sounds(_with: Array) -> void:
	await _page.wait(1)
	while _page.playing(&"effect"):
		await _page.wait(1)


func _stop_sounds(_with: Array) -> void:
	_page.sounds.append({"kind": "stop_sounds"})
	await _page.wait(1)
