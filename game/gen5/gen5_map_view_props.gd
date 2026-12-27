class_name Gen5MapViewProps
extends RefCounted
## The things of the land that the field moves, hides or turns into others ([Gen5FieldProps]), on the map view.

class Shown extends RefCounted:
	var body: Gen4MapViewProp
	var on: Array[Gen5Thing.Motion] = [] ## Those that it follows, in the order of its player's tracks.


var _view: Gen5MapView
var _held: Dictionary[int, Shown] = {}
var _hidden: Dictionary[Vector3i, Gen4MapViewProp] = {}


func _init(view: Gen5MapView) -> void:
	_view = view


func step() -> void: ## After each of the field's.
	var from: Gen5FieldProps = _view.field().props
	for key: Vector3i in from.changed:
		_change(_of_land(key), from.changed[key])
	for id: int in _held.keys():
		if not from.held.has(id):
			_release(id)
	for id: int in from.held:
		_follow(id, from.held[id])
	for key: Vector3i in _hidden.keys():
		if not from.hidden.has(key):
			_view.show_prop(_hidden[key], true)
			_hidden.erase(key)
	for key: Vector3i in from.hidden:
		var body: Gen4MapViewProp = _of_land(key)
		if body != null and _hidden.get(key) != body:
			_view.show_prop(body, false)
			_hidden[key] = body


func close() -> void:
	for id: int in _held.keys():
		_release(id)
	_hidden.clear()


func _of_land(key: Vector3i) -> Gen4MapViewProp: ## Null while its block is not there.
	return _view.prop_of(Vector2i(key.x, key.y), key.z)


func _change(body: Gen4MapViewProp, index: int) -> void:
	if body != null and body.number != index and _view.area().model(index) != null:
		_view.free_prop(body)
		body.become(index, _view.area().model(index))


func _follow(id: int, prop: Gen5Prop) -> void:
	var own: Shown = _held.get(id)
	var body: Gen4MapViewProp = _of_land(prop.key) if prop.key != Gen5Prop.NOT_OF_LAND else own.body if own != null else _made(prop)
	if body == null:
		return
	if own == null or own.body != body:
		own = Shown.new()
		own.body = body
		_held[id] = own
	if prop.key == Gen5Prop.NOT_OF_LAND:
		_change(body, prop.index)
		var turned: Basis = Gen5MapViewBlock.turned(prop.turn)
		if body.position != prop.at or body.turn != turned:
			body.position = prop.at
			body.turn = turned
			body.update()
	var on: Array[Gen5Thing.Motion] = prop.motions.filter(func(motion: Gen5Thing.Motion) -> bool: return motion.on)
	if on != own.on:
		own.on = on
		_view.free_prop(body)
		var files: Array[PackedByteArray] = _view.area().movements(prop.index)
		body.play_files(Array(on.map(func(motion: Gen5Thing.Motion) -> PackedByteArray: return files[prop.motions.find(motion)]), TYPE_PACKED_BYTE_ARRAY, &"", null))
		body.pause(true)
	for track: int in on.size():
		body.seek(int(on[track].at), track)


func _made(prop: Gen5Prop) -> Gen4MapViewProp:
	return _view.add_prop(prop.index, prop.at / Gen4MapView.TILE, Gen5MapViewBlock.turned(prop.turn))


func _release(id: int) -> void: ## The land's own stands as it was made.
	var own: Shown = _held[id]
	_held.erase(id)
	if own.body.index < 0:
		_view.remove_prop(own.body)
	elif own.body.node != null:
		own.body.rest()
