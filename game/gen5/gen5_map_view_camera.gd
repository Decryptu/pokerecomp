class_name Gen5MapViewCamera
extends Gen4MapViewCamera
## The camera of the drawn field: where [Gen5FieldCamera] says, thirty times a second.

const BY_W := Vector3(0.0, 0.0, 8.0) ## Where depth is kept by W, the fog's measure is the distance alone, in eighths of a unit.

var _off := Vector3.BACK
var _by_w: bool = false


func look(from: Gen5FieldCamera) -> bool: ## True when what is seen near and far has changed, by which fog is measured.
	var span := Vector2(from.near, from.far)
	var anew: bool = span != clip or from.by_w != _by_w
	if anew:
		_by_w = from.by_w
		set_clip(span)
	if half_view != from.half_view * TURN:
		set_half_view(from.half_view * TURN)
	target = from.aim
	_off = from.eye - from.aim
	distance = _off.length()
	_place()
	return anew


func turn() -> float: ## Around, 0 when it looks to the north.
	return atan2(_off.x, _off.z)


func flatness() -> float: ## The cosine of how steeply it looks down.
	return Vector2(_off.x, _off.z).length() / maxf(_off.length(), 1.0)


func away() -> Vector3:
	return _off


func fog_depth() -> Vector3:
	return BY_W if _by_w else super()
