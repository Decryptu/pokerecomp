class_name Gen4MovieScene
extends RefCounted

## A scene of a [Gen4MoviePage]: what it does once, in order, and what goes on by itself meanwhile.

const FX: int = 12 ## Bits of a fraction in the games' own numbers.

var page: Gen4MoviePage
var top: Gen4Surface
var bottom: Gen4Surface
var _acts: Array[Array] = [] ## `[count, Callable]`: each is done on the first step from that count on when the one before is over, one a step.
var _done: int = 0 ## Of the acts.
var _since: int ## The step of the last one done.


func _init(of: Gen4MoviePage) -> void:
	page = of
	top = page.top
	bottom = page.bottom
	_since = page.count


func step() -> bool: ## Whether that was its last act.
	_move()
	if _now() >= int(_acts[_done][0]) and _is_free():
		_done += 1
		_since = page.count
		(_acts[_done - 1][1] as Callable).call()
	_move_after()
	return _done == _acts.size()


func halfway() -> bool: ## As the page's.
	return false


func _now() -> int: ## What the acts' counts are of.
	return page.count


func _is_free() -> bool: ## For the next act.
	return not page.fading()


func _move() -> void: ## What goes on by itself.
	pass


func _late() -> int: ## The step that is seen of all that the games hand over at the vertical blank: sprites, models and most scrolling. What is written at once is a step ahead of it.
	return page.count - 1


func _move_after() -> void: ## The same, begun by an act on its own step.
	pass


func _lay(surface: Gen4Surface, number: int, archive: StringName, tiles: int, map: int, priority: int, blocks := Vector2i.ONE) -> Gen4Layer: ## A background afresh, its map of [param blocks] of 32 by 32 tiles.
	surface.drop(number)
	var out: Gen4Layer = surface.layer(number)
	out.resize(blocks.x * 32, blocks.y * 32)
	out.load_tiles(page.files, archive, tiles)
	out.load_map(page.files, archive, map)
	surface.set_priority(number, priority)
	return out


func _sprite(surface: Gen4Surface, archive: StringName, members: Vector4i, row: int, at: Vector2i, priority: int, rows: int = 1) -> Gen4Sprite: ## [param members]: characters, colours, cells and sequences, the colours going to [param rows] from [param row] on.
	surface.sprite_colours.load(page.files, archive, members.y, row, rows)
	var out: Gen4Sprite = surface.sprite(Gen4Cells.open(page.files, archive, members.x, members.z, members.w), 0, at, priority)
	out.row = row
	out.speed = Gen4Sprite.SPEED
	return out


func _fade(out: bool, steps: int, white: bool, screens: Array[Gen4Surface]) -> void: ## `StartScreenFade` with a `FADE_TYPE_BRIGHTNESS_*`.
	page.wipe(out, 0, steps, 1, white, Callable(), screens)
