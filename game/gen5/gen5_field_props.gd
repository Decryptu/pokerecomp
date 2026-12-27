class_name Gen5FieldProps
extends RefCounted
## The things of the land that scripts and doors move, known by a number each once they are held. Who draws the field
## shows [member held] in place of the ones they stand for, and leaves out those of [member hidden].

enum Play { FORWARD, BACKWARD, LOOP, HOLD }

const NONE: int = -1
const REACH := Vector2(2.0, 3.0) * 16.0 ## Units to each side of the place asked about.

var things: Gen5PropSet
var held: Dictionary[int, Gen5Prop] = {}
var hidden: Dictionary[Vector3i, bool] = {} ## Block and place in its list.
var changed: Dictionary[Vector3i, int] = {} ## The model it has now.
var _field: Gen5Field
var _next: int = 0
var _laid: Dictionary[Vector2i, Array] = {} ## What a block's list puts there.


func _init(field: Gen5Field) -> void:
	_field = field


func enter_zone(area: Gen5Area) -> void: ## The land is another.
	things = Gen5PropSet.of(_field.files, area)
	held.clear()
	hidden.clear()
	changed.clear()
	_laid.clear()


func forget_land() -> void: ## It has been changed.
	_laid.clear()


func _of_block(block: Vector2i) -> Array:
	if not _laid.has(block):
		var land: Gen4Land = _field.ground.land(block.x, block.y)
		var span: float = _field.ground.side * 16.0
		var middle := Vector3((block.x + 0.5) * span, 0.0, (block.y + 0.5) * span)
		_laid[block] = things.lay(land as Gen5Land, middle) if land != null else []
	return _laid[block]


func find(kind: int, x: int, z: int) -> int: ## The nearest of a kind (1 is a door, 0 anything) around a square, or [constant NONE].
	return _nearest(kind, Vector2(x, z) * 16.0)


func door_at(at: Vector3i) -> int:
	return _nearest(Gen5PropSet.DOOR, Vector2(at.x, at.z) / Gen4Object.UNIT)


func around(kind: int, at: Vector3i, squares: int) -> int: ## The nearest so many squares away at most from somebody's place.
	return _nearest(kind, Vector2(at.x, at.z) / Gen4Object.UNIT, Vector2.ONE * squares * 16.0)


func _nearest(kind: int, at: Vector2, reach: Vector2 = REACH) -> int:
	var best := Vector3i.ZERO
	var nearest: float = INF
	var span: float = _field.ground.side * 16.0
	var first := Vector2i(((at - reach) / span).floor())
	var last := Vector2i(((at + reach) / span).floor())
	for z: int in range(maxi(first.y, 0), last.y + 1) if _field.ground.matrix != null else []:
		for x: int in range(maxi(first.x, 0), last.x + 1):
			var rows: Array = _of_block(Vector2i(x, z))
			for number: int in rows.size():
				var away: Vector2 = (Vector2(rows[number].at.x, rows[number].at.z) - at).abs()
				if away.x > reach.x or away.y > reach.y or away.length() >= nearest or kind != 0 and things.kind(rows[number].index) != kind:
					continue
				nearest = away.length()
				best = Vector3i(x, z, number)
	return _hold(best) if nearest < INF else NONE


func _hold(key: Vector3i) -> int:
	for id: int in held:
		if held[id].key == key:
			return id
	var row: Dictionary = _of_block(Vector2i(key.x, key.y))[key.z]
	return _keep(Gen5Prop.from(things, row.merged({"index": changed.get(key, row.index)}, true), key))


func _keep(prop: Gen5Prop) -> int:
	_next += 1
	held[_next] = prop
	return _next


func create(id: int, at: Vector3, turn: int = 0) -> int: ## `FieldPropSystem_CreateHandleNew`: one that the land has not, in units.
	return _keep(Gen5Prop.from(things, {"index": things.index_of(id), "at": at, "turn": turn}))


func release(prop: int) -> void: ## The land's own is back.
	held.erase(prop)


func play(prop: int, animation: int, how: Play = Play.FORWARD, with_sound: bool = false) -> void:
	if not held.has(prop):
		return
	held[prop].play(animation, how == Play.LOOP, -1.0 if how == Play.BACKWARD else 1.0)
	var sounds: Array = Gen5PropSet.SOUNDS.get(things.type(held[prop].index), [])
	if with_sound and animation < sounds.size():
		_field.sound(sounds[animation])


func open(door: int, on: bool) -> void: ## With the sound of its kind.
	play(door, int(not on), Play.FORWARD, true)


func pause(prop: int, on: bool) -> void:
	if held.has(prop):
		held[prop].set_paused(on)


func to_end(prop: int, animation: int) -> void: ## Shows the last picture of it.
	if held.has(prop):
		held[prop].finish(animation)


func playing(prop: int) -> bool: ## False once a play forward or backward has ended.
	return held.has(prop) and held[prop].playing()


func show(prop: int, on: bool) -> void:
	if not held.has(prop):
		return
	if on:
		hidden.erase(held[prop].key)
	else:
		hidden[held[prop].key] = true
	release(prop)


func change_model(prop: int, id: int) -> void:
	if held.has(prop):
		changed[held[prop].key] = things.index_of(id)
		held[prop].become(things, things.index_of(id))


func step() -> void:
	for prop: Gen5Prop in held.values():
		prop.step()
