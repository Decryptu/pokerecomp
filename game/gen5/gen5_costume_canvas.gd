class_name Gen5CostumeCanvas
extends Node2D

## Draws [Gen5CostumePiece]s on a [Gen4Surface], those further away first; and on those not yet looked at, a badge.

const BADGE_BELOW: float = 8.0

var props: Gen5Wardrobe
var shown: Array[Gen5CostumePiece] = []
var badge: Texture2D
var badged: Dictionary[Gen5CostumePiece, bool] = {}


func _init(all: Gen5Wardrobe) -> void:
	props = all
	texture_filter = TEXTURE_FILTER_NEAREST


func show_props(list: Array[Gen5CostumePiece]) -> void:
	shown = list
	shown.sort_custom(func(one: Gen5CostumePiece, other: Gen5CostumePiece) -> bool: return one.depth < other.depth)
	queue_redraw()


func _draw() -> void:
	for prop: Gen5CostumePiece in shown:
		_put(props.picture(prop.number, prop.tone), prop.middle(props), prop.size, prop.turn)
		if badged.has(prop):
			_put(badge, prop.seen + Vector2(0.0, BADGE_BELOW), prop.size)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _put(picture: Texture2D, at: Vector2, size: float, turn: int = 0) -> void:
	draw_set_transform(at, turn * Gen5Puppet.TURN, Vector2.ONE * size)
	draw_texture(picture, -picture.get_size() / 2.0)
