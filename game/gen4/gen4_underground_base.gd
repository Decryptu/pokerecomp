class_name Gen4UndergroundBase
extends RefCounted
## The player's Secret Base as it is met underground (`underground/secret_bases.c`): dug into a wall with a Digger
## Drill, entered with its door open or closed behind the player, and walked about in. With the door closed the room
## lies in another corner of the map than with the door open, where others could come in.

enum Line {
	USED = 33, CAVERN, MAKE_HERE, MOVE_HERE, DOOR, LEAVE_OPEN, CLOSE, OWN = 41, OPEN_AND_LEAVE = 47, LAUNCHES, LEAVE = 50,
	NOT_HERE = 54, CLOSED_UP = 56, BLOCKED = 68, NOT_IN_BASE = 74,
}
enum Tag { DOOR = 7100, NEW_DOOR, DRILL, DUST, CURSOR, PIECES } ## The last has a piece's place added.

const FIRST_DOOR: int = 429 ## `secret_base_entrance_north`, then the other ways.
const DRILL := Vector2i(91, 163) ## The model of `fldeff` and its animation.
const DRILLS: int = 31 ## Frames after its text.
const BLOCKS_AFTER: int = 12 ## Frames inside, until the door is closed.
const DOOR_MENU := Rect2i(16, 13, 15, 4)
const COUNTED: Array[String] = ["traps_triggered", "helped", "gifts_received", "flags_lost", "flags_recovered", "base_moved", "flags_captured"] ## What the later trophies tell of.
const FIRST_TOLD: int = 32

var base: Gen4SecretBase
var _tunnels: Gen4FieldPuzzleUnderground
var _field: Gen4Field


func _init(tunnels: Gen4FieldPuzzleUnderground) -> void:
	_tunnels = tunnels
	_field = tunnels.field
	base = Gen4SecretBase.new(tunnels.own, Gen4Tables.of(_field.files, &"goods"))


func inside() -> bool:
	return not Gen4Underground.in_tunnels(_tunnels.square().x, _tunnels.square().y)


func closed() -> bool:
	return inside() and _tunnels.square().x < Gen4SecretBase.WIDTH


func show() -> void: ## `SecretBases_DrawBaseEntrancesTask`, `SecretBase_LoadProps`
	if not base.active():
		return
	if not inside():
		_show_door(Tag.DOOR, base.entrance(), base.way())
		return
	for place: int in Gen4SecretBase.PIECES:
		if not base.piece(place).is_empty():
			_field.put(standing(place))


func _show_door(tag: Tag, at: Vector2i, way: int) -> void:
	_field.put({"kind": "prop_add", "tag": tag, "model": FIRST_DOOR + way, "at": Vector3(at.x + 0.5, 0.0, at.y + 0.5) * Gen4MapView.TILE})


func standing(place: int) -> Dictionary: ## The row that shows a piece.
	var corner: Vector2i = _tunnels.square() / Gen4SecretBase.WIDTH * Gen4SecretBase.WIDTH
	var there: Rect2i = base.area(place)
	return {"kind": "prop_add", "tag": Tag.PIECES + place, "model": model_of(base.piece(place)[0]), "at": middle(Rect2i(there.position + corner, there.size))}


static func middle(there: Rect2i) -> Vector3:
	return Vector3(there.position.x + there.size.x / 2.0, 1.0 / Gen4MapView.TILE, there.position.y + there.size.y / 2.0) * Gen4MapView.TILE


func model_of(thing: int) -> int: ## `AreaDataManager_GetMapPropModelID`: the area's list of props has the goods in their order, after its length.
	var area: PackedByteArray = _field.files.member(&"area_data", int(_field.header["area"]))
	return _field.files.member(&"area_build", area.decode_u16(0)).decode_u16(thing * 2)


func stops(at: Vector2i) -> bool: ## `SecretBases_AreCoordinatesWalkable`
	return inside() and base.good_at(at) != 0


func meets(at: Vector2i) -> bool: ## `SecretBases_CheckForEnterExit`: whether the way leads in or out.
	if not base.active() or _tunnels.traps.trap != Gen4UndergroundTraps.Trap.NONE:
		return false
	if at == base.entrance():
		_field.run_task(_ask_in)
	elif inside() and at % Gen4SecretBase.WIDTH == Gen4SecretBase.EXIT:
		_field.run_task(_ask_out)
	else:
		return false
	return true


func springs() -> bool: ## `SecretBases_CheckPlayerTriggeredTool`
	if not inside() or _tunnels.traps.trap != Gen4UndergroundTraps.Trap.NONE:
		return false
	var trap: int = base.tool_at(_tunnels.square())
	if trap == Gen4UndergroundTraps.Trap.NONE or base.good_at(_tunnels.square()) != 0:
		return false
	_field.run_task(_tunnels.traps.set_off_tool.bind(_tunnels.square(), trap))
	return true


func look(at: Vector2i) -> bool: ## `UndergroundPC_TryUsePC`, `SecretBases_CheckForInteractableGood`
	if not inside():
		return false
	var square: Vector2i = at % Gen4SecretBase.WIDTH - Gen4SecretBase.PC
	if square.y == 0 and square.x in [0, 1] and _field.player.body.facing == Gen4Object.Way.NORTH:
		_field.run_task(_use_pc)
		return true
	var told: int = base.says(base.good_at(at))
	if told == 0:
		return false
	_field.run_task(_tell.bind(told))
	return true


func _use_pc() -> void:
	await Gen4UndergroundPc.new(_tunnels).open()


func _tell(entry: int) -> void: ## `UndergroundRecords_PrintEntryForDecoration`
	var keys: Array[String] = Gen4UndergroundRecords.COUNTED + COUNTED
	Gen4UndergroundRecords.keep_score(_field.data, _tunnels.own)
	var number: String = str(_tunnels.own.counted(keys[entry - FIRST_TOLD]))
	await _field.ask({"kind": "notice", "text": Gen4Underground.text(_field.data, Gen4Underground.Text.RECORDS, entry, {6: number})})


func _say(entry: Line, slots: Dictionary = {}) -> void:
	await _field.ask({"kind": "say", "text": _tunnels.line(entry, slots)})


func _agrees() -> bool:
	return await _field.ask({"kind": "yes_no"}) == 1


func _ask_in() -> void: ## `SecretBases_EnterBasePromptTask`
	await _say(Line.OWN)
	var door: int = Gen4List.CANCEL
	if await _agrees():
		await _say(Line.DOOR)
		var rows: Array = [[_tunnels.line(Line.LEAVE_OPEN), 0], [_tunnels.line(Line.CLOSE), 1]]
		door = await _tunnels.list({"kind": "underground_list", "rows": rows, "area": DOOR_MENU})
	_field.put({"kind": "close_box"})
	if door != Gen4List.CANCEL:
		await _go_in(door == 1)


func _go_in(closes: bool) -> void:
	var room: Vector2i = Gen4SecretBase.DOORSTEP + (Vector2i.ZERO if closes else Vector2i(Gen4SecretBase.WIDTH, 0))
	await _go(room, Gen4Object.Way.NORTH)
	await _field.wait(BLOCKS_AFTER)
	if closes:
		_field.player.body.order(Gen4ObjectAction.SPOT_FAST + Gen4Object.Way.SOUTH)
		_field.sound(&"SEQ_SE_DP_DOOR")
		await _field.ask({"kind": "notice", "text": _tunnels.line(Line.BLOCKED)})


func _go(to: Vector2i, way: int) -> void: ## `SecretBases_MoveToFromSecretBaseTask`
	var heard: Array[Vector2i] = _tunnels.heard
	await _field.ask({"kind": "underground_way", "how": &"leave"})
	await _field.change_map(Gen4FieldPlaces.place(Gen4Underground.MAP, Gen4FieldPlaces.NO_WARP, to.x, to.y, way))
	(_field.features.puzzle as Gen4FieldPuzzleUnderground).heard = heard
	await _field.ask({"kind": "underground_way", "how": &"arrive"})


func _ask_out() -> void: ## `SecretBases_ExitBasePromptTask`
	await _say(Line.OPEN_AND_LEAVE if closed() else Line.LEAVE)
	var leaves: bool = await _agrees()
	if leaves and closed():
		await _say(Line.LAUNCHES)
		leaves = await _agrees()
	_field.put({"kind": "close_box"})
	if leaves:
		await _go(base.entrance() + Gen4Object.STEPS[base.way()], base.way())


func drill(slot: int) -> void: ## `SecretBases_ProcessBaseCreateRequest`
	var at: Vector2i = _tunnels.ahead()
	if base.active() and at == base.entrance():
		await _refuse(Line.NOT_HERE)
	elif not Gen4Underground.in_tunnels(at.x, at.y):
		await _refuse(Line.NOT_IN_BASE)
	elif not _solid(at):
		await _refuse(Line.NOT_HERE)
	else:
		await _dig(slot, at)


func _solid(at: Vector2i) -> bool: ## The square and those on both sides of it.
	var step: Vector2i = Gen4Object.STEPS[_field.player.body.facing]
	var side := Vector2i(step.y, step.x).abs()
	return [at - side, at, at + side].all(func(square: Vector2i) -> bool: return _tunnels.walled(square.x, square.y))


func _refuse(entry: Line) -> void:
	await _field.ask({"kind": "notice", "text": _tunnels.line(entry)})


func _dig(slot: int, at: Vector2i) -> void: ## `SecretBases_DiggerDrillTask`
	var facing: int = _field.player.body.facing
	var way: int = Gen4UndergroundTraps.opposite(facing)
	_field.sound(&"SEQ_SE_DP_DORIRU")
	_field.put({
		"kind": "model_add", "tag": Tag.DRILL, "archive": Gen4MapViewModels.EFFECTS, "model": DRILL.x, "animations": PackedInt32Array([_tunnels.traps.animation(DRILL.y)]),
		"at": Vector3(_field.player.body.position) / Gen4MapViewPerson.UNITS + Vector3(at.x - _tunnels.square().x, 0.0, at.y - _tunnels.square().y) * Gen4MapView.TILE,
	})
	await _say(Line.USED, {3: Gen4Underground.text(_field.data, Gen4Underground.Text.TRAPS, Gen4UndergroundTrade.DRILL)})
	await _field.wait(DRILLS)
	_show_door(Tag.NEW_DOOR, at, way)
	_raise_dust(at)
	await _say(Line.CAVERN)
	await _say(Line.MOVE_HERE if base.active() else Line.MAKE_HERE)
	if await _agrees():
		_field.put({"kind": "close_box"})
		_tunnels.own.list("traps").remove_at(slot)
		_make(at, way)
		await _go_in(true)
		return
	_field.put({"kind": "prop_remove", "tag": Tag.NEW_DOOR})
	_raise_dust(at)
	await _refuse(Line.CLOSED_UP)


func _raise_dust(at: Vector2i) -> void: ## `ov5_021F5634`
	_field.put(_tunnels.traps.puff(Tag.DUST, at))
	_field.sound(&"SEQ_SE_DP_WIN_OPEN2")


func _make(at: Vector2i, way: int) -> void:
	if base.active():
		_tunnels.own.count("base_moved")
	var random: Gen3Random = _field.state.random
	base.dig(Gen4SdkRandom.new(random.next() << 16 | random.next()))
	base.open_at(at, way)
	_field.state.set_flag(Gen4SecretBase.FLAG, true)
	_field.journal.note(Gen4Journal.Place.BUILT_BASE)
	Gen4FieldRecords.score(_field.state, _field.family, Gen4Underground.Score.NEW_BASE)
