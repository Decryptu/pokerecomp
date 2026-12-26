class_name Gen4PoketchMap
extends Gen4PoketchApp
## What the watch's two maps of the region have in common (`poketch_map.c`): the player's place, and those that
## stay a secret until something leads there.

const TILES_AT: int = 117
const CURSOR: int = 0 ## Sequences: the player, then the marks of the marking map, small and big, and the secret places.
const PLACES: int = 14
const SECRETS: Array[Vector2i] = [Vector2i(32, 42), Vector2i(50, 42), Vector2i(168, 122), Vector2i(194, 58)]
const FIRST := Vector2i(26, 24)
const BLOCK: int = 6 ## Pixels.
const FIRST_ROW: int = 5 ## Of the region's blocks; those above are off the screen.
const BLOCKS := Vector2i(30, 33)

var _look: Gen4Cells
var _cursor: Gen4Sprite
var _block := Vector2i(-1, -1)


func put_map(map: int, cursor_order: int, secrets_order: int) -> void:
	paper(TILES_AT, map)
	_look = cells(120, 118, 119)
	_block = _here()
	_cursor = add(_look, CURSOR, spot(_block), cursor_order)
	for which: int in SECRETS.size():
		if Gen4FieldFlags.place_revealed(state, which):
			add(_look, PLACES + which, SECRETS[which], secrets_order)


func follow() -> void: ## The player walked.
	if watch.moved and _here() != _block:
		_block = _here()
		_cursor.position = Vector2(spot(_block))


func _here() -> Vector2i: ## `PoketchMap_GetPlayerLocation`
	var field: Gen4Field = watch.field()
	return field.places.whereabouts(int(field.header.matrix) == 0, field.player.body.tile).block


static func spot(block: Vector2i) -> Vector2i: ## `PoketchMap_GetPositionOnMap`
	var x: int = block.x if block.x < BLOCKS.x else 0
	var y: int = block.y if block.y < BLOCKS.y else 0
	return Vector2i(FIRST.x + x * BLOCK, FIRST.y + (y - FIRST_ROW) * BLOCK if y >= FIRST_ROW else 0)
