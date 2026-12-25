class_name Gen4FieldSeeker
extends RefCounted
## The Vs. Seeker, and the trainers it makes ready for another battle (`vs_seeker.c`).

enum Result { DONE, NO_BATTERY, NO_TRAINERS, NOBODY } ## `VS_SEEKER_USE_RESULT_*`

const SPINS: int = 0x31 ## `MOVEMENT_TYPE_*` of a trainer who wants to fight again.
const LOOKS_AROUND: int = 2
const FACING: Array[int] = [0xE, 0xF, 0x10, 0x11]
const DISGUISED: Array[int] = [0x33, 0x36]
const REACH := Rect2i(-7, -7, 15, 14)
const CHANCE: int = 50
const BATTERY: int = 100
const ROW: int = 12
const LEVELS: int = 6
const FIRST_UNLOCK: int = 0x97F ## `FLAG_UNLOCKED_VS_SEEKER_LVL_1`
const NOT_YET: int = 0xFFFF
const EMOTES: Array[int] = [0, 1] ## One mark, or two.
const RAISED: int = 30 ## Frames the device is held up.

var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func missing() -> int: ## Steps until the battery is full.
	return BATTERY - _field.state.variable(Gen4FieldFlags.VAR_VS_SEEKER_CHARGE)


func use() -> int: ## `VsSeeker_ExecuteTask`
	_field.crowd.set_paused(false)
	while _field.crowd.list.any(func(who: Gen4Object) -> bool: return who.walking):
		await _field.ticked
	_field.crowd.set_paused(true)
	if missing() > 0:
		return Result.NO_BATTERY
	var near: Array[Gen4Object] = _in_reach()
	if near.is_empty():
		return Result.NO_TRAINERS
	_field.sound(&"SEQ_SE_DP_VS_SEEKER_BEEP")
	_field.state.set_variable(Gen4FieldFlags.VAR_VS_SEEKER_CHARGE, 0)
	_field.player.put_on(Gen4FieldPlayer.Dress.LADDER)
	await _field.wait(RAISED)
	_field.player.dress()
	var ready: bool = false
	for who: Gen4Object in near:
		ready = _call(who) or ready
	await _field.wait(RAISED)
	return Result.DONE if ready else Result.NOBODY


func _in_reach() -> Array[Gen4Object]: ## `VsSeeker_CollectViableNpcs`
	var here: Vector3i = _field.player.body.tile
	var out: Array[Gen4Object] = []
	for who: Gen4Object in _field.crowd.list:
		if who.trainer < 1 or who.trainer > 8 or who.hidden or who.movement >= DISGUISED[0] and who.movement <= DISGUISED[1]:
			continue
		if REACH.has_point(Vector2i(who.tile.x - here.x, who.tile.z - here.z)):
			out.append(who)
	return out


func _call(who: Gen4Object) -> bool:
	if not _beaten(Gen4FieldSight.trainer_of(who.script_id)):
		_field.put({"kind": "emote", "object": who, "emote": EMOTES[0]})
		return true
	if who.movement == SPINS or _field.state.random.next() % 100 >= CHANCE:
		return false
	var pair: Array[Gen4Object] = [who]
	var other: Gen4Object = _field.crowd.partner_of(who)
	if other != null:
		pair.append(other)
	for one: Gen4Object in pair:
		_field.crowd.set_movement(one, SPINS)
		_field.put({"kind": "emote", "object": one, "emote": EMOTES[1]})
	_field.state.set_flag(Gen4FieldFlags.VS_SEEKER_USED, true)
	return true


func _beaten(trainer: int) -> bool:
	return _field.state.flag(Gen4FieldSight.DEFEATED + trainer)


func rematch(who: Gen4Object, trainer: int) -> int: ## `VsSeeker_GetRematchTrainerID`: 0 when they do not want to.
	if who == null or who.movement != SPINS:
		return 0
	var rows: PackedByteArray = _field.files.member(&"table/rematches")
	for at: int in range(0, rows.size() - ROW + 1, ROW):
		if rows.decode_u16(at) == trainer:
			return rows.decode_u16(at + _level(rows, at) * 2)
	return 0


func _level(rows: PackedByteArray, at: int) -> int: ## The first they were never beaten at, as far as the story has come.
	var level: int = LEVELS - 1
	for index: int in range(1, LEVELS):
		var id: int = rows.decode_u16(at + index * 2)
		if id == 0:
			level = index - 1
			break
		if id != NOT_YET and not _beaten(id):
			level = index
			break
	if level == 0 or _field.state.flag(FIRST_UNLOCK + level - 1):
		return level
	level -= 1
	while level > 0 and rows.decode_u16(at + level * 2) == NOT_YET:
		level -= 1
	return level


func calm(who: Gen4Object) -> void: ## `VsSeeker_SetMoveCodeForFacingDirection`, after the battle.
	for one: Gen4Object in [who, _field.crowd.partner_of(who)]:
		if one != null and one.movement == SPINS:
			_field.crowd.set_movement(one, FACING[one.facing])
