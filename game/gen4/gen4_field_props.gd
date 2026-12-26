class_name Gen4FieldProps
extends RefCounted
## The doors and moving stairs a map's props make (`ov5_021D431C.c`): which prop is one, and playing its animations
## through whoever draws it, under a tag as `MapPropOneShotAnimationManager` does.

enum Turn { OPEN, CLOSE, OPEN_INSIDE, CLOSE_INSIDE } ## Four animations tell the way in from the way out.

const DOORS: Array[int] = [66, 67, 68, 69, 246, 70, 427, 456, 260, 312, 313, 438, 444, 441, 442, 298, 484, 128, 527, 75] ## Platinum's, by model.
const SLIDING: Array[int] = [70, 298, 456, 427, 484, 75]
const CHIME_DOOR: int = 442
const LIFT_DOOR: int = 75 ## The camera goes on as before, and so it does for these of Johto.
const PLAIN_ROOM_DOORS: Array[int] = [63, 162, 197] ## `ov01_021EA1F4`, in a building.
const PLAIN_DOOR: int = 124 ## Anywhere else.
const STAIRS: Array[int] = [130, 131, 425, 426]
const HEARTGOLD_STAIRS: Array[int] = [11, 13, 12, 14]
const OPENING: Array[StringName] = [&"", &"SEQ_SE_DP_DOOR_OPEN", &"SEQ_SE_DP_DOOR10", &"SEQ_SE_PL_DOOR_OPEN5", &"SEQ_SE_GS_HIKIDO_OPEN"] ## By kind of door.
const CLOSING: Array[StringName] = [&"", &"SEQ_SE_DP_DOOR_CLOSE2", &"", &"", &"SEQ_SE_GS_HIKIDO_CLOSE"]
const NO_ANIMATION: int = 0xFFFFFFFF
const EVERYWHERE := Rect2i(-4096, -4096, 16384, 16384)

var _files: Gen4Files
var _heartgold: bool = false
var _put: Callable
var _tags: Dictionary[int, Dictionary] = {} ## The prop behind each tag.
var _playing: Dictionary[int, bool] = {}


func _init(files: Gen4Files, family: StringName, put: Callable) -> void:
	_files = files
	_heartgold = family == &"heartgold"
	_put = put


func forget() -> void: ## Another map is loaded.
	_tags.clear()
	_playing.clear()


func hold_door(ground: Gen4FieldGround, x: int, z: int, tag: int, outside: bool = false) -> bool: ## `DoorAnimation_FindDoorAndLoad`
	var area := Rect2i(x - 1, z - 1 if outside else z, 3, 1)
	var door: Dictionary = _heartgold_door(ground, area) if _heartgold else ground.prop(PackedInt32Array(DOORS), area)
	if door.is_empty():
		return false
	door["door"] = int(door.get("door", 2 if door.model in SLIDING else (3 if door.model == CHIME_DOOR else 1)))
	_tags[tag] = door
	return true


func hold_stairs(ground: Gen4FieldGround, x: int, z: int, way: int, tag: int) -> bool:
	var models := PackedInt32Array(HEARTGOLD_STAIRS if _heartgold else STAIRS)
	var stairs: Dictionary = ground.prop(models, Rect2i(x - 1 if way == Gen4Object.Way.WEST else x, z, 2, 1))
	if not stairs.is_empty():
		_tags[tag] = stairs
	return not stairs.is_empty()


## The first of some models anywhere around.
func hold(ground: Gen4FieldGround, models: Array, tag: int) -> bool: ## `FieldSystem_FindLoadedMapPropByModelIDs`
	var found: Dictionary = ground.prop(PackedInt32Array(models), EVERYWHERE)
	if not found.is_empty():
		_tags[tag] = found
	return not found.is_empty()


func hold_all(ground: Gen4FieldGround, model: int, first: int) -> int: ## Every copy, under [param first] and the tags after it: how many there are.
	var count: int = 0
	for prop: Dictionary in ground.props_in(EVERYWHERE):
		if int(prop.model) == model:
			_tags[first + count] = prop
			count += 1
	return count


func place_of(tag: int) -> Vector3: ## In units, on the whole map.
	return _tags[tag].at if _tags.has(tag) else Vector3.ZERO


## Adds a prop of the script's own at [param at], [param angles] being 65536ths of a turn about x, then y, then z.
## Several under one tag play their animations together.
func add(tag: int, model: int, at: Vector3, angles: Vector3 = Vector3.ZERO) -> void:
	_tags[tag] = {"model": model, "block": -1, "index": -1, "at": at, "turn": angles}
	_put.call({"kind": "prop_add", "tag": tag, "model": model, "at": at, "turn": angles})


## The same with a model of `fldeff` and the animations it is given there (`FieldEffectManager_LoadModel`): [method play] counts in [param moves].
func add_effect(tag: int, member: int, moves: PackedInt32Array, at: Vector3, angles: Vector3 = Vector3.ZERO, bright: bool = false, number: int = -1) -> void:
	_tags[tag] = {"model": member, "block": -1, "index": -1, "at": at, "turn": angles}
	_put.call({"kind": "prop_add", "tag": tag, "model": member, "at": at, "turn": angles, "moves": moves, "bright": bright, "number": number})


func has(tag: int) -> bool:
	return _tags.has(tag)


func move(tag: int, to: Vector3) -> void: ## `MapProp_SetPosition`, in units on the whole map.
	_place(tag, "at", to)


func turn(tag: int, angles: Vector3) -> void: ## `MapProp_GetRotation`, as for [method add].
	_place(tag, "turn", angles)


func turn_of(tag: int) -> Vector3:
	return _tags[tag].get("turn", Vector3.ZERO) if _tags.has(tag) else Vector3.ZERO


func stretch(tag: int, by: Vector3) -> void:
	_place(tag, "stretch", by)


func show(tag: int, shown: bool) -> void: ## `MapProp_SetHidden`
	_place(tag, "shown", shown)


func fade(tag: int, alpha: int) -> void: ## `NNS_G3dMdlSetMdlAlphaAll`: 31 is whole.
	_place(tag, "alpha", alpha)


func pace(tag: int, by: float) -> void: ## How many pictures of what it plays go by in a frame.
	_place(tag, "pace", by)


func _place(tag: int, what: String, value: Variant) -> void:
	if not _tags.has(tag) or _tags[tag].get(what) == value:
		return
	var prop: Dictionary = _tags[tag]
	prop[what] = value
	_put.call({"kind": "prop_place", "tag": tag, "block": prop.block, "index": prop.index, what: value})


func take_away(tag: int) -> void:
	let_go(tag)
	_put.call({"kind": "prop_remove", "tag": tag})


func _heartgold_door(ground: Gen4FieldGround, area: Rect2i) -> Dictionary: ## `ov01_021E90E4`: the animation list says what is a door.
	for prop: Dictionary in ground.props_in(area):
		var kind: PackedByteArray = _list(ground, prop.model)
		if kind.size() > 4 and kind[4] != 0:
			prop["door"] = kind[4]
			return prop
	return {}


func _list(ground: Gen4FieldGround, model: int) -> PackedByteArray:
	return _files.member(&"room_anime_list" if _heartgold and ground.indoors else &"bm_anime_list", model)


func animations(ground: Gen4FieldGround, model: int) -> int: ## `MapPropAnimationManager_GetPropAnimationCount`
	var row: PackedByteArray = _list(ground, model)
	var out: int = 0
	for at: int in range(8 if _heartgold else 4, row.size() - 3, 4):
		out += 0 if row.decode_u32(at) == NO_ANIMATION else 1
	return out


func turn_door(ground: Gen4FieldGround, tag: int, opens: bool, from_inside: bool = false) -> void: ## `DoorAnimation_PlayOpenAnimation`
	if not _tags.has(tag):
		return
	var door: Dictionary = _tags[tag]
	var which: int = (Turn.OPEN if opens else Turn.CLOSE) + (2 if from_inside and animations(ground, door.model) == 4 else 0)
	play(tag, which, (OPENING if opens else CLOSING)[mini(door.door, OPENING.size() - 1)])


func play(tag: int, which: int, sound: StringName = &"", loops: int = 1, reversed: bool = false) -> void: ## For ever with no [param loops].
	if not _tags.has(tag):
		return
	_playing[tag] = loops > 0
	_put.call(_animation(tag, PackedInt32Array([which]), {"loops": loops, "reversed": reversed}))
	if sound != &"":
		_put.call({"kind": "sound", "id": sound})


func play_all(tag: int, which: PackedInt32Array, of: int = -1, ended: bool = false) -> void: ## Several at once, its own or the model [param of]'s, over with the longest.
	if not _tags.has(tag):
		return
	_playing[tag] = not ended
	_put.call(_animation(tag, which, {"of": of, "ended": ended} if of >= 0 else {"ended": ended}))


func leave_at_end(tag: int, which: int, reversed: bool = false) -> void: ## As if it had been played before.
	if not _tags.has(tag):
		return
	_playing.erase(tag)
	_put.call(_animation(tag, PackedInt32Array([which]), {"ended": true, "reversed": reversed}))


func still(tag: int) -> void: ## As its model was made, even one whose copies all move.
	if _tags.has(tag):
		_playing.erase(tag)
		_put.call(_animation(tag, PackedInt32Array(), {"ended": true}))


func rest(tag: int) -> void: ## What its model does by itself again.
	if _tags.has(tag):
		_playing.erase(tag)
		_put.call({"kind": "prop_rest", "tag": tag, "block": _tags[tag].block, "index": _tags[tag].index, "bare": true})


func _animation(tag: int, which: PackedInt32Array, how: Dictionary) -> Dictionary:
	var prop: Dictionary = _tags[tag]
	how.merge({"kind": "prop_animation", "tag": tag, "model": prop.model, "block": prop.block, "index": prop.index, "animations": which})
	return how


func moves_camera(ground: Gen4FieldGround, tag: int) -> bool:
	if not _tags.has(tag):
		return false
	var model: int = _tags[tag].model
	if _heartgold:
		return model not in PLAIN_ROOM_DOORS if ground.indoors else model != PLAIN_DOOR
	return model != LIFT_DOOR


func model_of(tag: int) -> int:
	return _tags[tag].model if _tags.has(tag) else -1


func finished(tag: int) -> bool: ## `MapPropOneShotAnimationManager_IsAnimationLoopFinished`
	return not _playing.get(tag, false)


func done(tag: int) -> void: ## Told by whoever draws the props.
	_playing.erase(tag)


func let_go(tag: int) -> void: ## `MapPropOneShotAnimationManager_UnloadAnimation`
	_tags.erase(tag)
	_playing.erase(tag)
	_put.call({"kind": "prop_rest", "tag": tag})
