class_name Gen5Dissolve
extends TextureRect
## The place one has left, kept on the screen under its windows until the next one shows through it
## (`EventGameTransition_RunDefaultFadeIn`), and coming nearer (`buildingEnterVBlankCallback`).

const NEARER: float = 0.0088

var _still: Gen5Still
var _gone: float = 0.0 ## Of its light, in a step.


func _init(screen: Gen4Surface) -> void:
	_still = Gen5Still.of(screen)
	texture = _still.get_texture()
	size = Gen4Surface.SIZE
	expand_mode = EXPAND_IGNORE_SIZE
	texture_filter = TEXTURE_FILTER_NEAREST
	pivot_offset = Vector2(128, 92)
	screen.add_child(self)


func let_go(frames: int) -> void:
	_gone = 1.0 / frames


func step() -> bool: ## Whether it is over.
	scale += Vector2.ONE * NEARER
	modulate.a -= _gone
	if modulate.a > 0.0:
		return false
	_still.queue_free()
	queue_free()
	return true
