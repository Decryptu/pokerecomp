class_name Gen4TallSprite
extends RefCounted

## A sprite of the Pokéathlon's: where both screens are one field, the touch screen under the other, it is seen
## on either (`G2dRenderer_SetSubSurfaceCoords`).

var parts: Array[Gen4Sprite] = [] ## One for each screen, from the top.
var under: int = Gen4Surface.SIZE.y ## Rows from the top of one screen to that of the other.
var at: Vector2i:
	set(value):
		at = value
		_place()
var visible: bool:
	set(value):
		for part: Gen4Sprite in parts:
			part.visible = value
	get:
		return parts[0].visible
var scale := Vector2.ONE: ## With [member about] staying in place.
	set(value):
		scale = value
		for part: Gen4Sprite in parts:
			part.enlarged = value
var about := Vector2.ZERO:
	set(value):
		about = value
		for part: Gen4Sprite in parts:
			part.about = value


func _init(screens: Array[Gen4Surface], cells: Gen4Cells, sequence: int, place: Vector2i, priority: int, order: int) -> void:
	for screen: Gen4Surface in screens:
		parts.append(screen.sprite(cells, sequence, place, priority, order))
		parts[-1].speed = Gen4Sprite.SPEED
	at = place


func _place() -> void:
	for index: int in parts.size():
		parts[index].position = at - Vector2i(0, index * under)


func dress(palette: Gen4Palette, row: int = 0) -> void:
	for part: Gen4Sprite in parts:
		part.palette = palette
		part.row = row


func play(sequence: int, again: bool = false) -> void:
	for part: Gen4Sprite in parts:
		part.play(sequence, again)


func show(sequence: int, place: Vector2i = at) -> void: ## From its beginning.
	at = place
	visible = true
	play(sequence, true)


func arrange(priority: int, order: int) -> void:
	for part: Gen4Sprite in parts:
		part.z_index = Gen4Surface.depth(priority, order)


func finished() -> bool:
	return parts[0].finished()
