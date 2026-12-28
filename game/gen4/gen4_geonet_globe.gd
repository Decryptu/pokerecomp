class_name Gen4GeonetGlobe
extends Gen4TitleView

## The globe of the GeoNet page (`WiFiEarth_Draw3DScene`): the earth, a card over each marked place and the pointer that stays
## in the middle, turned and seen from nearer or farther.

const ARCHIVE: StringName = &"wifi_earth"
enum Member { EARTH, SELF, POINTER, TODAY, BEFORE }
const CARDS: Dictionary = {Gen4Geonet.Met.TODAY: Member.TODAY, Gen4Geonet.Met.BEFORE: Member.BEFORE, Gen4Geonet.Met.SELF: Member.SELF}
const LENS: int = 0x5C1
const REST := Vector2i(0x1A40, 0x7C00) ## Where it is turned for who has registered no place.
const FAR: int = 296 ## The camera's two distances, and what it goes in a step.
const CLOSE: int = 80
const DOLLY: int = 8
const SHRINK: int = 128 ## What a card loses on each of those steps, in 4096ths.
const WHOLE: int = 4096
const PACE: int = 512 ## A step's turn by the keys, far away and close.
const CLOSE_PACE: int = 32
const DRAG_PACES: Dictionary = {&"diamond": Vector2i(64, 4)} ## The same two for each pixel the pen goes.
const DRAG_PACES_ELSEWHERE := Vector2i(85, 10)
const MOST_TILT: int = 0x4000 - 512
const OVER_CARDS: float = 0.01 ## The first drawn of two cards in one place is the one seen, and that is the pointer.

var angles := REST
var close_up: bool = false
var shown: bool = false
var _drag_paces: Vector2i
var _distance: int = FAR
var _size: int = WHOLE
var _turned := Node3D.new() ## All that lies on the globe.
var _late: Array = [] ## What is drawn on one step is seen on the next.


static func over(surface: Gen4Surface, files: Gen4Files, family: StringName, archive: StringName = ARCHIVE) -> Gen4GeonetGlobe:
	var out := Gen4GeonetGlobe.new()
	out._drag_paces = DRAG_PACES.get(family, DRAG_PACES_ELSEWHERE)
	out.z_index = Gen4Surface.plane(1, Gen4Surface.LAYERS - 1)
	surface.add_child(out)
	for member: int in Member.values():
		out.add(files, archive, member, [], Vector3(0.0, 0.0, OVER_CARDS if member == Member.POINTER else 0.0)).pose(Basis.IDENTITY)
		out.bodies[member].place.position = out.bodies[member].at
		out.bodies[member].place.visible = member in [Member.EARTH, Member.POINTER]
	out._room.add_child(out._turned)
	out.camera.set_half_view(LENS * Gen4MapViewCamera.TURN)
	out.light([Vector3.FORWARD, Vector3.ZERO], [WHITE, Vector3.ZERO])
	return out


## [param own] is the player's country and region, whose place it is turned to.
func enter(places: Array[Gen4Geonet.Place], own: Vector2i, near: bool = false) -> void:
	angles = REST
	close_up = near
	shown = true
	_distance = FAR
	_size = WHOLE
	while near and not zoom():
		pass
	for card: Node in _turned.get_children():
		_turned.remove_child(card)
		card.free()
	for place: Gen4Geonet.Place in places:
		if Vector2i(place.country, place.region) == own:
			place.met = Gen4Geonet.Met.SELF
			angles = place.at
		if place.met != Gen4Geonet.Met.NOBODY:
			_put(CARDS[place.met], place.at)


func _put(member: Member, at: Vector2i) -> void: ## `WiFiEarth_BuildMarkerOrientationMatrix`
	var card := MeshInstance3D.new()
	card.mesh = (bodies[member].place.get_child(0) as MeshInstance3D).mesh
	card.custom_aabb = Gen4ModelBody.AROUND
	card.basis = Basis(Vector3.BACK, TAU / 4.0) * Basis(Vector3.RIGHT, _angle(-at.y)) * Basis(Vector3.UP, _angle(at.x))
	_turned.add_child(card)


static func _angle(units: int) -> float: ## `FX_SinIdx` goes by sixteens.
	return (units & 0xFFF0) * Gen4MapViewCamera.TURN


func turn(ways: Array[int], drag: Vector2i) -> void: ## `WiFiEarth_HandleRotationInput`, [param drag] being the pen's pixels.
	var pace: Vector2i = Vector2i.ONE * (CLOSE_PACE if close_up else PACE)
	if drag != Vector2i.ZERO:
		pace = drag * (_drag_paces.y if close_up else _drag_paces.x)
	for way: int in ways:
		match way:
			PokeButton.LEFT:
				angles.y += pace.x
			PokeButton.RIGHT:
				angles.y -= pace.x
			PokeButton.UP:
				angles.x = mini(angles.x + pace.y, MOST_TILT)
			PokeButton.DOWN:
				angles.x = maxi(angles.x - pace.y, -MOST_TILT)


func zoom() -> bool: ## `WiFiEarth_UpdateZoomTransition`: a step of it, and whether it was the last.
	var way: int = -1 if close_up else 1
	var end: int = CLOSE if close_up else FAR
	if absi(end - _distance) <= DOLLY:
		_distance = end
		return true
	_distance += way * DOLLY
	_size += way * SHRINK
	return false


func step() -> void:
	visible = not _late.is_empty() and _late[0]
	if visible:
		var now: Vector2i = _late[1]
		var size := Vector3(_late[3], _late[3], WHOLE) / WHOLE
		bodies[Member.EARTH].place.basis = Basis(Vector3.RIGHT, _angle(now.x)) * Basis(Vector3.UP, _angle(now.y))
		bodies[Member.POINTER].place.scale = size
		_turned.basis = bodies[Member.EARTH].place.basis
		for card: Node3D in _turned.get_children():
			card.scale = size
		camera.look_at_from_position(Vector3(0.0, 0.0, _late[2]), Vector3.ZERO)
	_late = [shown, angles, _distance, _size]


func flush() -> void:
	if visible:
		super()
