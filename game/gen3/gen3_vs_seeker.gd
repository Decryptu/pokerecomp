class_name Gen3VsSeeker
extends Gen3Rematches # vs_seeker.c's rules: FireRed's and LeafGreen's trainers, asked for another battle by an item that a hundred steps charge. Wishes are by local id.

enum Reply { NOBODY, UNFOUGHT, REMATCHES }
enum Answer { ANY, YES, NO }

const ITEM: int = 362
const PARTIES: int = 6
const SKIP: int = 0xFFFF
const CHARGED: int = 100
const REFUSALS: int = 30 # Of 100.
const CHARGING: int = 0x801 # `FLAG_SYS_VS_SEEKER_CHARGING`: trainers are waiting for their battle.
const WAITED: String = "charging" # The steps since then, beside [constant WALKED]'s, in [member Gen3EventData.registered_trainers].
const STAGE_FLAGS: Array[int] = [0, 0x292, 0x896, 0x897, 0x82C, 0x844] # What each further team waits for: the item, Celadon, Fuchsia, the Hall of Fame, the link with Hoenn.
const MAP_TYPES: Array[int] = [1, 2, 3]
const SHUT_MAPS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 97), Vector2i(1, 109), Vector2i(1, 121)] # Viridian Forest, Mt. Ember, Berry Forest, Pattern Bush.
const REACH := Vector2i(7, 5)
const FACE_TYPES: Array[int] = [7, 8, 9, 10] # `GetRandomFaceDirectionMovementType`.
const FACE_DOWN: int = 8
const STOP: int = Gen3ObjectEvents.RAISE_HAND_TYPES[0]
const JUMP: int = Gen3ObjectEvents.RAISE_HAND_TYPES[1]
const SWIM: int = Gen3ObjectEvents.RAISE_HAND_TYPES[2]
const JUMPERS: Array[int] = [17, 18, 19, 20, 22, 23, 24, 25, 26, 28, 29, 30, 37, 39, 40, 41, 42, 45, 46, 54, 56, 62] # By `OBJ_EVENT_GFX_*`.
const SWIMMERS: Array[int] = [36, 43, 44]
const UNFOUGHT_MARK: Array[int] = [0x62, Gen3Script.MOVEMENT_STEP_END]
const REFUSAL_MARK: Array[int] = [0x64, Gen3Script.MOVEMENT_STEP_END]
const REMATCH_MARK: Array[int] = [0x2D, 0x65, Gen3Script.MOVEMENT_STEP_END]
const PAUSE: Array[int] = [0x1C, 0x1C, 0x1C, Gen3Script.MOVEMENT_STEP_END]

var movements: Dictionary = {} # What the last [method ask_around] has each object slot do.
var _player: Gen3PlayerAvatar
var _objects: Gen3ObjectEvents
var _willing: Array[Dictionary] = []


func _init(data: GameData, events: Gen3EventData) -> void:
	super(data, events)
	teams = PARTIES


func bind(avatar: Gen3PlayerAvatar) -> void:
	_player = avatar
	_objects = avatar.objects


func usable() -> bool: # `FieldUseFunc_VsSeeker`'s maps.
	var camera: Gen3FieldCamera = _objects.camera
	return int(camera.header.get("map_type", 0)) in MAP_TYPES and Vector2i(camera.group, camera.number) not in SHUT_MAPS


func steps_left() -> int:
	return CHARGED - _count(WALKED)


func step(forced: bool = false) -> bool: # `UpdateVsSeekerStepCounter`: true once those who waited a hundred steps give up.
	if forced:
		return false
	if _events.bag != null and _events.bag.has(ITEM, 1):
		_events.registered_trainers[WALKED] = mini(_count(WALKED) + 1, CHARGED)
	if not _events.flag_get(CHARGING):
		return false
	_events.registered_trainers[WAITED] = _count(WAITED) + 1
	if _count(WAITED) < CHARGED:
		return false
	_forget()
	return true


func _count(key: String) -> int:
	return int(_events.registered_trainers.get(key, 0))


func _forget() -> void:
	_events.flag_clear(CHARGING)
	_events.registered_trainers.erase(WAITED)
	_events.registered_trainers.erase(READY)


func entered(_map: Array) -> void: # `MapResetTrainerRematches`.
	_forget()
	for object: Gen3ObjectEvents.ObjectEvent in _objects.objects:
		if object.movement_type in Gen3ObjectEvents.RAISE_HAND_TYPES:
			var type: int = _face_type()
			if object.active:
				object.x2 = 0
				object.jump_y = 0
				Gen3ObjectEvents.set_trainer_movement_type(object, type)


func settle() -> void: # `VsSeekerResetObjectMovementAfterChargeComplete`.
	for row: Dictionary in _trainers():
		if int(row["template"]["movement_type"]) not in Gen3ObjectEvents.RAISE_HAND_TYPES:
			continue
		var type: int = _face_type()
		if row["object"] != null:
			Gen3ObjectEvents.set_trainer_movement_type(row["object"], type)
		row["template"]["movement_type"] = type


func _face_type() -> int:
	return FACE_TYPES[_events.random.next() % FACE_TYPES.size()]


func _trainers() -> Array[Dictionary]: # `GatherNearbyTrainerInfo`: everyone on the map who battles, with their object while they have one.
	var camera: Gen3FieldCamera = _objects.camera
	var out: Array[Dictionary] = []
	for template: Dictionary in _objects.templates:
		if int(template["trainer_type"]) in [Gen3TrainerSee.TrainerType.NORMAL, Gen3TrainerSee.TrainerType.BURIED]:
			var head: PackedByteArray = Gen3TrainerSee.script_head(_data, int(template["script_offset"]))
			out.append({"template": template, "local_id": int(template["local_id"]), "trainer": head.decode_u16(2) if head.size() > 3 else 0,
				"object": _objects.by_identity(int(template["local_id"]), camera.number, camera.group)})
	return out


func _in_sight() -> Array[Dictionary]: # `IsTrainerVisibleOnScreen`.
	var at: Vector2i = _player.object().current
	return _trainers().filter(func(row: Dictionary) -> bool:
		var away: Vector2i = (row["object"].current - at).abs() if row["object"] != null else REACH + Vector2i.ONE
		return away.x <= REACH.x and away.y <= REACH.y)


func anybody_near() -> bool: # `GetRematchableTrainerLocalId`.
	return _in_sight().any(func(row: Dictionary) -> bool: return not beaten(row["trainer"]) or next_team(row["trainer"]) != 0)


func next_team(trainer: int) -> int: # `GetNextAvailableRematchTrainer`: the first team not beaten yet, else the last; 0 for a trainer who never asks.
	var row: int = row_of(trainer)
	if row == NOBODY:
		return 0
	for index: int in range(1, PARTIES):
		if team(row, index) == 0:
			return index - 1
		if team(row, index) != SKIP and not beaten(team(row, index)):
			return index
	return PARTIES - 1


func opponent(trainer: int) -> int: # `GetRematchTrainerId`: a team the story has not come to yet leaves its place to the one before.
	var row: int = row_of(trainer)
	var index: int = next_team(trainer)
	if index == 0:
		return 0
	if not _events.flag_get(STAGE_FLAGS[index]):
		index -= 1
		while index > 0 and team(row, index) == SKIP:
			index -= 1
	return team(row, index)


func _last_talked() -> int:
	return _events.var_get(Gen3ScriptHost.VAR_LAST_TALKED)


func should_try(trainer: int) -> bool:
	return row_of(trainer) != NOBODY and (wants(_last_talked()) != 0 or beaten(trainer))


func is_ready(trainer: int) -> bool:
	return row_of(trainer, true) != NOBODY and wants(_last_talked()) != 0


func finished(_trainer: int) -> void: # `ClearRematchStateOfLastTalked`.
	_want(_last_talked(), 0)


func fought(trainer: int, selected: int) -> void: # `ClearRematchStateByTrainerId`: the one spoken to goes on facing the player, a partner looks down.
	var row: int = row_of(trainer, true)
	for other: Dictionary in _trainers() if row != NOBODY else []:
		if row_of(other["trainer"], true) != row:
			continue
		_events.random.next()
		_want(other["local_id"], 0)
		var object: Gen3ObjectEvents.ObjectEvent = other["object"]
		if object != null:
			var type: int = Gen3ObjectEvents.TRAINER_FACING_TYPES[object.facing]
			other["template"]["movement_type"] = type
			Gen3ObjectEvents.set_trainer_movement_type(object, type if _objects.objects.find(object) == selected else FACE_DOWN)


func ask_around() -> Reply: # `GetVsSeekerResponseInArea`, which spends the charge: fills [member movements].
	_events.registered_trainers.erase(WALKED)
	movements = {}
	_willing = []
	var met: Array[int] = []
	var unfought: bool = false
	for row: Dictionary in _in_sight():
		var trainer: int = row["trainer"]
		var mark: Array[int] = REFUSAL_MARK
		if not beaten(trainer):
			unfought = true
			mark = UNFOUGHT_MARK
		elif next_team(trainer) != 0 and _agrees(trainer, met):
			_want(row["local_id"], next_team(trainer))
			Gen3ObjectEvents.shift_still_coords(row["object"])
			_willing.append(row)
			mark = REMATCH_MARK
		met.append(trainer)
		Gen3ObjectEvents.unfreeze(row["object"])
		movements[_objects.objects.find(row["object"])] = PackedByteArray(mark)
	if _willing.is_empty():
		return Reply.UNFOUGHT if unfought else Reply.NOBODY
	_events.flag_set(CHARGING)
	_events.registered_trainers.erase(WAITED)
	return Reply.REMATCHES


func _agrees(trainer: int, met: Array[int]) -> bool: # Partners who share a battle answer alike.
	var roll: int = _events.random.next() % 100
	if trainer in met:
		return _willing.any(func(row: Dictionary) -> bool: return row["trainer"] == trainer)
	return roll >= REFUSALS


func raise_hands() -> void: # `StartAllRespondantIdleMovements`.
	for willing: Dictionary in _willing:
		var type: int = _idle(int(willing["template"]["graphics_id"]))
		for row: Dictionary in _trainers():
			if row["trainer"] != willing["trainer"]:
				continue
			row["template"]["movement_type"] = type
			if row["object"] != null:
				Gen3ObjectEvents.set_trainer_movement_type(row["object"], type)
			_want(row["local_id"], next_team(row["trainer"]))
	_willing = []


static func _idle(graphics: int) -> int: # `GetRunningBehaviorFromGraphicsId`.
	return JUMP if graphics in JUMPERS else SWIM if graphics in SWIMMERS else STOP
