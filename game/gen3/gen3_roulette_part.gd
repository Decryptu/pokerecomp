class_name Gen3RoulettePart
extends RefCounted # One of the roulette's moving sprites: `x`, `y`, `x2`, `y2`, `data[]` and its callback's name.

var at := Vector2i.ZERO
var by := Vector2i.ZERO
var data: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var anim: Gen3SpriteAnim
var affine: Gen3AffineAnim
var shown: bool = false
var act: StringName = &""
var gone: bool = false


func _init(sequences: Array, where: Vector2i = Vector2i.ZERO) -> void:
	anim = Gen3Scene.anim(sequences)
	at = where


func replay(number: int) -> void:
	anim.paused = false
	anim.start(number)


func animate() -> void: # `AnimateSprite`.
	anim.animate()
	if affine != null:
		affine.animate()
