class_name Gen5FieldChanges
extends RefCounted
## From one zone into another (`event_map_change.c`). A place to go to is `{zone, warp, from}`, or `{zone, at or rail, facing}`.

enum Look { BLACK, WHITE, DISSOLVE, SEASON, CIRCLE, UP, DOWN, LEFT, RIGHT, FACING }

const OUT_LOOKS: Array[Array] = [[9, 2, 9, 4, 9, 0], [0, 0, 0, 4, 0, 0], [0, 0, 2, 0, 0, 0], [1, 1, 1, 0, 1, 0], [9, 0, 9, 0, 2, 0], [0, 0, 0, 0, 0, 0]]
const IN_LOOKS: Array[Array] = [[9, 2, 0, 0, 9, 0], [0, 0, 0, 0, 0, 0], [9, 0, 2, 0, 9, 0], [1, 1, 1, 0, 1, 0], [9, 0, 0, 0, 2, 0], [0, 0, 0, 0, 0, 0]]
const BY_FACING: Array[Look] = [Look.UP, Look.DOWN, Look.LEFT, Look.RIGHT]
const WIPES: Dictionary[int, Vector2i] = { ## The [Gen4Wipe] that covers the screen and the one that uncovers it, where `WIPE_FUNCTIONS` has them from 6 to 11.
	Look.CIRCLE: Vector2i(16, 17), Look.UP: Vector2i(2, 3), Look.DOWN: Vector2i(4, 5), Look.LEFT: Vector2i(38, 7), Look.RIGHT: Vector2i(6, 39),
}
const WIPE_STEPS: int = 3 ## Six of the screen's frames.
const WIPED: int = 4 ## Until the event is over.
const DISSOLVE_FRAMES: int = 16
const SETTLE_FRAMES: int = 11 ## Until the windows are drawn again.
const SOUND_STAIRS: StringName = &"SEQ_SE_KAIDAN"
const SOUND_GATE: StringName = &"SEQ_SE_FLD_102"
const CAMERA_PAUSE: int = 16
const LAG_MAT: int = 1 ## What the steps of the cartridge's events take, before one is covered.
const LAG_WALK: int = 2
const LAG_DOOR: Vector2i = Vector2i(6, 4) ## Before one walks in and after.
const LAG_OPEN: int = 3
const MUSIC_FADE: int = 30
const BAY: int = 240
const DIVE_SPAN: int = 3
const DIVES: Array[Vector3i] = [Vector3i(0x320, 0x113, 241), Vector3i(0x311, 0x121, 242), Vector3i(0x32F, 0x121, 243), Vector3i(0x320, 0x133, 244)]

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


static func pack(place: Dictionary) -> Dictionary: ## As a save can keep it.
	var out: Dictionary = place.duplicate()
	for key: String in ["at", "rail", "from"]:
		if out.get(key) is Vector3i:
			out[key] = [out[key].x, out[key].y, out[key].z]
	return out


static func spot(value: Variant) -> Vector3i:
	return value if value is Vector3i else Vector3i(int(value[0]), int(value[1]), int(value[2]))


func here() -> Dictionary:
	var body: Gen5Actor = _field.player.body
	var out: Dictionary = {"zone": _field.zone, "facing": Gen4Object.Way.SOUTH}
	if body.rail:
		return out.merged({"rail": _field.rail_of(body)})
	return out.merged({"at": body.grid(), "height": body.position.y})


func take_warp(index: int) -> void: ## `EventMapChangeWarp_CreateFromEntity`
	var warp: Dictionary = _field.events.warps[index]
	var body: Gen5Actor = _field.player.body
	var outbound: Dictionary = pack(here()).merged({"warp": index})
	var to: Dictionary = {"zone": warp.zone, "warp": warp.warp, "from": Gen5Events.weight(warp, _field.rail_of(body) if body.rail else body.position)}
	if warp.transition == Gen5Events.Transition.MAT or not warp.rail and not Gen5Events._above(warp, body.position):
		to.from = Gen5Events.weight(warp, body.position if warp.transition == Gen5Events.Transition.MAT else body.position + _ahead())
	if warp.warp == Gen5Events.BACK:
		to = _field.memory.get("back", _field.fly_place(_field.zone))
	_field.memory["outbound"] = outbound
	if _field.header.matrix == 0 and _field.header_of(int(to.zone)).matrix != 0:
		_field.memory["way_out"] = _plain(outbound)
	await _through(to, warp.transition, true)


func _ahead() -> Vector3i:
	var step: Vector2i = Gen4Object.STEPS[_field.player.body.facing] * Gen4FieldGround.TILE
	return Vector3i(step.x, 0, step.y)


static func _plain(place: Dictionary) -> Dictionary: ## The square, whatever warp is there.
	var out: Dictionary = place.duplicate()
	out.erase("warp")
	return out


func _through(to: Dictionary, transition: int, may_turn: bool) -> void: ## `EventMapChangeWarp_Callback`
	var turned: int = new_season(to) if may_turn else -1
	var from: int = _field.zone
	_field.crowd.set_paused(true)
	await _go_out(to, transition, turned >= 0)
	arrive(to)
	_field.flare.show()
	await _come_in(from, _arrival_transition(to), turned)
	_field.show_name()
	_field.crowd.set_paused(false)


func _arrival_transition(to: Dictionary) -> int:
	var index: int = int(to.get("warp", -1))
	return _field.events.warps[index].transition if index >= 0 and index < _field.events.warps.size() else Gen5Events.Transition.NONE


func new_season(to: Dictionary) -> int: ## The one shown before, or -1 where nothing changes or nobody would see it.
	var before: int = _field.clock.season
	return before if _field.clock.calendar() != before and Gen5Area.is_outside(_field.files, _field.header_of(int(to.zone)).area) else -1


func arrive(to: Dictionary) -> void:
	_field.enter_zone(to)
	var index: int = int(to.get("warp", -1))
	if index >= 0 and index < _field.events.warps.size() and _field.events.warps[index].warp == Gen5Events.BACK:
		_field.memory["back"] = _field.memory.get("outbound", {})


func _go_out(to: Dictionary, transition: int, dark: bool) -> void: ## `EventWarpSequence_CreateOut`
	var look: Look = Look.BLACK if dark else _look(OUT_LOOKS, _field.zone, int(to.zone))
	match transition:
		Gen5Events.Transition.PAD:
			await _field.travel.rise()
		Gen5Events.Transition.GATE:
			_change_song(to)
			_field.sound(SOUND_GATE)
			await cover(Look.DISSOLVE)
		Gen5Events.Transition.NONE, Gen5Events.Transition.MAT:
			_change_song(to)
			if look != Look.DISSOLVE:
				_field.sound(SOUND_STAIRS)
			await _field.wait(LAG_MAT)
			await cover(look)
		Gen5Events.Transition.WALK_IN, Gen5Events.Transition.WALK_IN_TWICE:
			_change_song(to)
			await walk()
			await _field.wait(LAG_WALK)
			if look != Look.DISSOLVE:
				_field.sound(SOUND_STAIRS)
			await cover(look)
		_:
			await _enter_door(to, transition, look)


func _enter_door(to: Dictionary, transition: int, look: Look) -> void: ## `EntranceEffect_DepartureCallback`
	var door: int = _field.props.door_at(_field.player.body.position + _ahead())
	_field.camera.start_entrance(transition, false)
	_field.props.open(door, true)
	while _field.camera.moving():
		await _field.ticked
	if _field.camera.jumped():
		await _field.wait(CAMERA_PAUSE)
	if transition == Gen5Events.Transition.DOOR:
		await _field.wait(LAG_DOOR.x)
	await walk()
	_change_song(to)
	await _field.wait(LAG_DOOR.y)
	if door < 0 and look != Look.DISSOLVE:
		_field.sound(SOUND_STAIRS)
	await cover(look)
	_field.camera.end_entrance()


func _come_in(from: int, transition: int, turned: int) -> void: ## `EventWarpSequence_CreateIn`
	var look: Look = Look.SEASON if turned >= 0 else _look(IN_LOOKS, from, _field.zone)
	var plain: bool = transition in [Gen5Events.Transition.NONE, Gen5Events.Transition.MAT, Gen5Events.Transition.PAD, Gen5Events.Transition.GATE]
	_field.pair.arrive(transition in [Gen5Events.Transition.WALK_IN, Gen5Events.Transition.WALK_IN_TWICE])
	match transition:
		Gen5Events.Transition.PAD:
			await _field.travel.come_down()
		Gen5Events.Transition.GATE:
			await uncover(Look.DISSOLVE)
		Gen5Events.Transition.NONE, Gen5Events.Transition.MAT:
			await uncover(look, turned)
		Gen5Events.Transition.WALK_IN, Gen5Events.Transition.WALK_IN_TWICE:
			await uncover(look, turned)
			await walk()
		_:
			await _leave_door(transition, look, turned)


func _leave_door(transition: int, look: Look, turned: int) -> void: ## `EntranceEffect_ArrivalCallback`
	var body: Gen5Actor = _field.player.body
	var door: int = _field.props.door_at(body.position)
	var camera_first: bool = transition <= Gen5Events.Transition.GATE and body.facing <= Gen4Object.Way.SOUTH
	body.hidden = true
	_field.camera.start_entrance(transition, true)
	await uncover(look, turned)
	if camera_first:
		_field.camera.go_entrance()
	await _field.wait(LAG_OPEN)
	_field.props.open(door, true)
	while _field.props.playing(door):
		await _field.ticked
	body.hidden = false
	await walk()
	if _field.camera.jumped():
		await _field.wait(CAMERA_PAUSE)
	if not camera_first:
		_field.camera.go_entrance()
	_field.props.open(door, false)
	while _field.props.playing(door) or _field.camera.moving():
		await _field.ticked
	_field.props.release(door)
	_field.camera.end_entrance()


func walk() -> void: ## One square ahead, whatever is there.
	var body: Gen5Actor = _field.player.body
	body.drop_action()
	body.paused = false
	_field.pair.let_go(true)
	body.order(Gen4ObjectAction.WALK + body.facing)
	while not body.finished():
		await _field.ticked
	body.release()


func _change_song(to: Dictionary) -> void:
	_field.music.change_to(int(to.zone), MUSIC_FADE)


func _look(table: Array[Array], from: int, to: int) -> Look:
	return table[mini(_field.header_of(from).transition, 5)][mini(_field.header_of(to).transition, 5)]


func cover(look: Look) -> void: ## `CallFieldMapEntranceOutTransition`
	look = BY_FACING[_field.player.body.facing] if look == Look.FACING else look
	if look == Look.WHITE:
		_field.fade_screens(Gen5FieldFade.MAIN_WHITE | Gen5FieldFade.SUB_WHITE, 0, Gen5FieldFade.FULL, -1)
	elif look == Look.BLACK or look == Look.SEASON:
		_field.fade_screens(Gen5FieldFade.MAIN_BLACK | Gen5FieldFade.SUB_BLACK, 0, Gen5FieldFade.FULL, -1)
	else:
		_field.fade_screens(Gen5FieldFade.SUB_BLACK, 0, Gen5FieldFade.FULL, -1)
	if look == Look.DISSOLVE:
		_field.put({"kind": "hold_picture"})
		return
	if WIPES.has(look):
		await _field.wait(1)
		_field.start_fade(true, WIPE_STEPS, 1, WIPES[look].x)
		await _field.wait(WIPE_STEPS + 1)
		_field.fades.main = -Gen5FieldFade.FULL
	await _faded()


func uncover(look: Look, season: int = -1) -> void: ## `CallFieldMapEntranceInTransition`
	look = BY_FACING[_field.player.body.facing] if look == Look.FACING else look
	if look == Look.SEASON or look == Look.DISSOLVE or look == Look.CIRCLE:
		_field.flare.drop()
	_field.flare.go()
	if look == Look.SEASON:
		await _field.ask({"kind": "screen", "screen": "season", "from": (season + 1) % 4, "to": _field.season()})
		_field.fades.clear()
		return
	if look == Look.DISSOLVE or look == Look.CIRCLE:
		_field.fades.main = 0
	if look == Look.DISSOLVE or look == Look.CIRCLE:
		_field.fade_screens(Gen5FieldFade.SUB_BLACK, Gen5FieldFade.FULL, 0, -1)
		_field.put({"kind": "dissolve", "frames": DISSOLVE_FRAMES})
		await _field.wait(DISSOLVE_FRAMES + SETTLE_FRAMES)
	elif WIPES.has(look):
		_field.fade_screens(Gen5FieldFade.SUB_BLACK, Gen5FieldFade.FULL, 0, -1)
		await _field.wait(1)
		_field.fades.main = 0
		_field.start_fade(false, WIPE_STEPS, 1, WIPES[look].y)
		await _field.wait(WIPE_STEPS + WIPED)
	else:
		var white: bool = look == Look.WHITE
		_field.fade_screens(Gen5FieldFade.MAIN_WHITE | Gen5FieldFade.SUB_WHITE if white else Gen5FieldFade.MAIN_BLACK | Gen5FieldFade.SUB_BLACK,
			Gen5FieldFade.FULL, 0, -1)
	await _faded()


func _faded() -> void:
	while _field.fading():
		await _field.ticked


func change(kind: StringName, to: Dictionary) -> void: ## [method Gen5Field.change_zone]
	var from: int = _field.zone
	match kind:
		&"warp":
			await _through(to, Gen5Events.Transition.NONE, bool(to.get("season", true)))
		&"warp_pad":
			await _through(to, Gen5Events.Transition.PAD, false)
		&"fake":
			var turned: int = new_season(to)
			await cover(Look.BLACK if turned >= 0 else _look(OUT_LOOKS, from, int(to.zone)))
			arrive(to)
			await uncover(Look.SEASON if turned >= 0 else _look(IN_LOOKS, from, _field.zone), turned)
		&"quicksand":
			await _field.travel.sink(to)
		&"union":
			arrive(to)
			await _field.travel.come_down()
		_:
			arrive(to)


func dive_place() -> int: ## `GetAbyssalRuinsDiveZoneID`: the ruin under the water there, or -1.
	var at: Vector3i = _field.player.body.grid()
	for row: Vector3i in DIVES if _field.zone == BAY else []:
		if Rect2i(row.x, row.y, DIVE_SPAN, DIVE_SPAN).has_point(Vector2i(at.x, at.z)):
			return row.z
	return -1


func dive() -> void: ## `EventMapChangeDiveIn_Callback`
	var there: int = dive_place()
	if there < 0:
		return
	_field.memory["surface"] = pack(here())
	await _under(_field.fly_place(there).merged({"facing": Gen4Object.Way.NORTH}, true), Look.BLACK)


func surface() -> void: ## `EventMapChangeDiveOut_Callback`: back to where one dived.
	await _under(_field.memory.get("surface", _field.fly_place(BAY)).merged({"facing": Gen4Object.Way.SOUTH}, true), Look.WHITE)


func _under(to: Dictionary, look: Look) -> void:
	await cover(look)
	arrive(to)
	await uncover(look)
	_field.show_name()
