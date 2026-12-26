class_name Gen4SealsWorn
extends RefCounted

## The seals on the capsule of the touch screen (`placement.c`). The places keep where each is while the capsule is
## decorated, whatever [method stand] shows.

const MIDDLE := Vector2i(190, 70) ## Of the capsule while it is decorated.
const REACH: int = 60
const GRIP: int = 10
const NONE: int = 0xFF
const LOOSE := Color(7.0 / 8.0, 7.0 / 8.0, 7.0 / 8.0, 0.5) ## 7 sixteenths of it over 8 of what is behind.

var kinds: Array[int] = []
var spots: Array[Vector2i] = []
var _orders: Array[int] = []
var _sprites: Array[Gen4Sprite] = []
var _view: Gen4SealsView


func _init(view: Gen4SealsView) -> void:
	_view = view
	for list: Array in [kinds, spots, _orders, _sprites]:
		list.resize(Gen4Seals.PLACES)


func wear(capsule: Array, aside: Vector2i = Vector2i.ZERO) -> void: ## [param aside] as for [method stand].
	for place: int in range(Gen4Seals.PLACES - 1, -1, -1): # The first is the nearest.
		drop(place)
		if int(capsule[place * Gen4Seals.SEAL]) != 0:
			_put(place, int(capsule[place * Gen4Seals.SEAL]), Vector2i(int(capsule[place * Gen4Seals.SEAL + 1]), int(capsule[place * Gen4Seals.SEAL + 2])))
	stand(aside)


func stand(aside: Vector2i) -> void: ## Off their places by so much.
	for place: int in Gen4Seals.PLACES:
		if _sprites[place] != null:
			_sprites[place].position = spots[place] + aside


func bytes() -> Array:
	var out: Array = []
	for place: int in Gen4Seals.PLACES:
		out.append_array([kinds[place], spots[place].x, spots[place].y])
	return out


func free_place() -> int:
	return kinds.find(0)


func take(kind: int, at: Vector2i) -> int: ## A new one, under the pen: its place.
	var place: int = free_place()
	_put(place, kind, at)
	_raise(place)
	return place


func grab(at: Vector2i) -> int: ## The place of the seal there, or -1.
	for place: int in Gen4Seals.PLACES:
		if kinds[place] != 0 and Rect2i(spots[place] - Vector2i(GRIP, GRIP), Vector2i(GRIP, GRIP) * 2).has_point(at):
			_raise(place)
			return place
	return -1


func move(place: int, at: Vector2i) -> void:
	spots[place] = at
	_sprites[place].position = at
	_sprites[place].modulate = Color.WHITE if holds(place) else LOOSE


func holds(place: int) -> bool: ## Whether it is on the capsule.
	return int(Vector2(spots[place]).distance_to(MIDDLE)) <= REACH


func drop(place: int) -> void:
	if _sprites[place] != null:
		_sprites[place].queue_free()
	_sprites[place] = null
	kinds[place] = 0
	spots[place] = Vector2i.ZERO


func _put(place: int, kind: int, at: Vector2i) -> void:
	kinds[place] = kind
	spots[place] = at
	_orders[place] = 0
	_sprites[place] = _view.seal(kind, "worn", at, 0)


func _raise(place: int) -> void: ## `SealPlacement_SetSealRenderPriorities`
	for other: int in Gen4Seals.PLACES:
		if kinds[other] != 0:
			_order(other, 0 if other == place else _orders[other] + (1 if _orders[other] == 0 else 2))


func _order(place: int, order: int) -> void:
	_orders[place] = order
	_sprites[place].z_index = Gen4Surface.depth(1, order)


func sort() -> void: ## `SealPlacement_UpdateSeals`: the places from the nearest on, equal ones as the cartridge's passes leave them.
	var order: Array = range(Gen4Seals.PLACES)
	var rank: Array = order.map(func(place: int) -> int: return _orders[place] if kinds[place] != 0 else NONE)
	for first: int in Gen4Seals.PLACES - 1:
		for at: int in range(Gen4Seals.PLACES - 1, first, -1):
			if rank[order[at - 1]] >= rank[order[at]]:
				var kept: int = order[at]
				order[at] = order[at - 1]
				order[at - 1] = kept
	var had: Array = [kinds.duplicate(), spots.duplicate(), _sprites.duplicate()]
	for place: int in Gen4Seals.PLACES:
		kinds[place] = had[0][order[place]]
		spots[place] = had[1][order[place]]
		_sprites[place] = had[2][order[place]]
		if kinds[place] != 0:
			_order(place, place)
