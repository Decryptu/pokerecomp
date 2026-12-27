class_name Gen4BattleCursor
extends RefCounted

## The four corners around what a button would press on the battle's bottom screen (`cursor_renderer.c`).
## They show once a key is pressed, and that key does nothing else; the pen puts them away.

const ARCHIVE: StringName = &"batt_obj"
const MEMBERS: Array[int] = [250, 251, 252, 80] ## Characters, cells, animation, colours.
const MEMBERS_DIAMOND: Array[int] = [186, 187, 188, 44]
const INSET: int = 8
const SPLIT: int = 4 ## The fifth sprite, for a group whose two rows are not as wide.
const CORNERS: int = 4
const SOUND: StringName = &"SEQ_SE_DP_SELECT"
const PREVIOUS: int = 0x80 ## In a neighbour: the button come from, or this one where there is none.
const WAYS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const BACK: Array[int] = [1, 0, 3, 2] ## The way opposite each.

var shown: bool = false ## Whether the buttons are what is played with.
var at: int = 0 ## Of [method walk].
var inset: int = INSET ## From the edges of what is touched.
var _moves: StringName = SOUND
var _page: Gen4Page
var _sprites: Array[Gen4Sprite] = []
var _from: int = -1


func _init(page: Gen4Page, row: int, priority: int, order: int) -> void:
	_page = page
	var cells: Gen4Cells = _open(row)
	for corner: int in CORNERS + 1:
		var sprite: Gen4Sprite = page.bottom.sprite(cells, _sequence(corner % CORNERS), Vector2i.ZERO, priority, order)
		sprite.row = row
		sprite.speed = 1.0
		sprite.visible = false
		_sprites.append(sprite)


func _open(row: int) -> Gen4Cells: ## Its colours go to [param row].
	var members: Array[int] = MEMBERS_DIAMOND if Gen4Layout.family(_page.data.id) == &"diamond" else MEMBERS
	_page.bottom.sprite_colours.load(_page.files, ARCHIVE, members[3], row, 1)
	return Gen4Cells.open(_page.files, ARCHIVE, members[0], members[1], members[2])


func _sequence(corner: int) -> int:
	return corner


func frame(area: Rect2i) -> void: ## Around [param area], what is touched.
	var box: Rect2i = area.grow(-inset)
	put([box.position, Vector2i(box.end.x, box.position.y), Vector2i(box.position.x, box.end.y), box.end])


func put(corners: Array, split: Array = []) -> void: ## [param split]: where the fifth stands and which corner it is.
	for corner: int in CORNERS:
		_sprites[corner].position = corners[corner]
		_sprites[corner].visible = shown
	_sprites[SPLIT].visible = shown and not split.is_empty()
	if not split.is_empty():
		_sprites[SPLIT].position = split[0]
		_sprites[SPLIT].play(split[1])


func hide() -> void: ## Until a key is pressed again.
	shown = false
	clear()


func clear() -> void:
	for sprite: Gen4Sprite in _sprites:
		sprite.visible = false


func wakes(pad: Gen4Pad) -> bool: ## Whether this step's key only brings it out.
	if shown or not (Gen4Pad.ANY + WAYS).any(func(button: int) -> bool: return pad.hit(button)):
		return false
	shown = true
	_page.sound(_moves)
	return true


static func way(pad: Gen4Pad) -> int: ## Of the four keys, or -1.
	return WAYS.find_custom(func(button: int) -> bool: return pad.hit(button))


## One step over [param grid], rows of button numbers of which [param absent] ones are passed over: where it goes from
## [param spot], which stays the same at an edge (`BattleSystem_MoveCursor`).
static func across(grid: Array, spot: Vector2i, towards: int, absent: Array) -> Vector2i:
	var by: Vector2i = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT][towards]
	var next: Vector2i = spot + by
	while next.y >= 0 and next.y < grid.size() and next.x >= 0 and next.x < (grid[next.y] as Array).size():
		if not int(grid[next.y][next.x]) in absent:
			return next if grid[next.y][next.x] != grid[spot.y][spot.x] else spot
		next += by
	return spot


func start(button: int) -> void: ## For [method walk].
	at = button
	_from = -1


## `BattleSubMenuCursorTick`: from [member at] to its neighbour in [param neighbours], four a button, passing over
## [param absent]. Answers whether it moved.
func walk(neighbours: Array, towards: int, absent: Array) -> bool:
	var next: int = int(neighbours[at][towards])
	if next & PREVIOUS != 0:
		next = _from if _from >= 0 else next ^ PREVIOUS
	var direct: bool = true
	while next in absent:
		direct = false
		var further: int = int(neighbours[next][towards]) & ~PREVIOUS
		if further == next or further == at:
			return false
		next = further
	if next == at:
		return false
	_from = at if direct and int(neighbours[next][BACK[towards]]) & PREVIOUS != 0 else -1
	at = next
	_page.sound(_moves)
	return true


func step() -> void:
	if shown:
		for sprite: Gen4Sprite in _sprites:
			sprite.step()
