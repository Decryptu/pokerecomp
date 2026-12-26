class_name Gen4MapViewDark
extends RefCounted
## The lights in a room of black fog, the row `lamps`: props that are see-through cards without fog. The DS takes the
## fog off every pixel it blends something of the kind over, which is all that shows of the floor; the cards then
## darken it towards their edges.

const MOST: int = 8 ## As in [NdsModelShader].

var _view: Gen4MapView
var _lamps := PackedInt32Array()
var _bounds: Dictionary[int, AABB] = {} ## Of each model.


func _init(view: Gen4MapView) -> void:
	_view = view


func take(row: Dictionary) -> bool:
	if row["kind"] != "lamps":
		return false
	_lamps = row["models"]
	step()
	return true


func step() -> void:
	if _lamps.is_empty():
		return
	var places := PackedVector3Array()
	var halves := PackedVector2Array()
	for prop: Gen4MapViewProp in _view.props():
		if prop.shown and prop.number in _lamps and places.size() < MOST:
			var card: AABB = prop.place() * _bounds_of(prop)
			places.append(card.get_center())
			halves.append(Vector2(card.size.x, card.size.y) / 2.0)
	_view.atlas.set_parameter(&"lamps", places.size())
	places.resize(MOST)
	halves.resize(MOST)
	_view.atlas.set_parameter(&"lamp_places", places)
	_view.atlas.set_parameter(&"lamp_halves", halves)


func _bounds_of(prop: Gen4MapViewProp) -> AABB:
	if not _bounds.has(prop.number):
		var out := AABB()
		var begun: bool = false
		for places: PackedVector3Array in prop.model.baked.places:
			for place: Vector3 in places:
				out = out.expand(place) if begun else AABB(place, Vector3.ZERO)
				begun = true
		_bounds[prop.number] = out
	return _bounds[prop.number]


func close() -> void:
	_lamps = PackedInt32Array()
	_bounds.clear()
