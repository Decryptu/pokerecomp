class_name Gen5ButtonRow
extends Gen5Buttons
## Such buttons side by side.


func _ways() -> Array[int]:
	return [PokeButton.LEFT, PokeButton.RIGHT]


func _place(index: int) -> Rect2i:
	return Rect2i(_area.position + Vector2i(index * _area.size.x, 0), _area.size)
