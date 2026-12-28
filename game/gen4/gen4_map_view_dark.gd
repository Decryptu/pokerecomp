class_name Gen4MapViewDark
extends RefCounted
## The lights in a room of black fog, the row `lamps`: props that are see-through cards without fog, or cones with a
## `tip` as wide as this share of their foot. The DS takes the fog off every pixel it blends something of the kind
## over, which is all that shows of the floor; the cards then darken it towards their edges.

const MOST: int = 16 ## As in [NdsModelShader].
const CARD: float = -1.0

var _view: Gen4MapView
var _lamps := PackedInt32Array()
var _tip: float = CARD
var _bounds: Dictionary[int, AABB] = {} ## Of each model.


func _init(view: Gen4MapView) -> void:
	_view = view


func take(row: Dictionary) -> bool:
	if row["kind"] != "lamps":
		return false
	_lamps = row["models"]
	_tip = row.get("tip", CARD)
	step()
	return true


func step() -> void:
	if _lamps.is_empty():
		return
	var spaces: Array[Transform3D] = []
	for prop: Gen4MapViewProp in _view.props():
		if prop.shown and prop.number in _lamps:
			spaces.append(_space_of(prop))
	light(_view.atlases(), spaces, _tip, MOST if _tip < 0.0 else 0)


## By the first [constant MOST] of those lamps, of which the first [param cards] are cards.
static func light(atlases: Array[NdsModelAtlas], spaces: Array[Transform3D], tip: float, cards: int) -> void:
	var rows := PackedVector4Array()
	for space: Transform3D in spaces:
		if rows.size() < MOST * 3 and not is_zero_approx(space.basis.determinant()):
			var back: Transform3D = space.affine_inverse()
			for axis: int in 3:
				rows.append(Vector4(back.basis.x[axis], back.basis.y[axis], back.basis.z[axis], back.origin[axis]))
	var count: int = rows.size() / 3
	rows.resize(MOST * 3)
	for atlas: NdsModelAtlas in atlases:
		atlas.set_parameter(&"lamps", count)
		atlas.set_parameter(&"lamp_rows", rows)
		atlas.set_parameter(&"lamp_tip", tip)
		atlas.set_parameter(&"lamp_cards", cards)


func _space_of(prop: Gen4MapViewProp) -> Transform3D: ## Where a card is a square of two by two, and a cone goes up from a circle of one to a height of one.
	var bounds: AABB = _bounds_of(prop)
	if _tip < 0.0:
		return prop.place() * Transform3D(Basis.from_scale(Vector3(bounds.size.x / 2.0, bounds.size.y / 2.0, 1.0)), bounds.get_center())
	var foot: Vector3 = bounds.get_center() - Vector3(0.0, bounds.size.y / 2.0, 0.0)
	return prop.place() * Transform3D(Basis.from_scale(bounds.size * Vector3(0.5, 1.0, 0.5)), foot)


func _bounds_of(prop: Gen4MapViewProp) -> AABB:
	if not _bounds.has(prop.number):
		_bounds[prop.number] = bounds_of(prop.model.baked)
	return _bounds[prop.number]


static func bounds_of(mesh: NdsModelMesh) -> AABB:
	var out := AABB()
	var begun: bool = false
	for places: PackedVector3Array in mesh.places:
		for place: Vector3 in places:
			out = out.expand(place) if begun else AABB(place, Vector3.ZERO)
			begun = true
	return out


func close() -> void:
	_lamps = PackedInt32Array()
	_bounds.clear()
