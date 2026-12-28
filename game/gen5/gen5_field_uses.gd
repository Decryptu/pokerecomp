class_name Gen5FieldUses
extends NdsFieldMoves
## What the menus do to the field: moves (`event_hm_event.c`), the bicycle, ropes, rods and the like (`event_item_use_event.c`).

enum Answer { ALLOWED, NOT_HERE, WITH_PARTNER, ALREADY }

const MOVES: Dictionary[int, StringName] = {
	15: &"cut", 57: &"surf", 127: &"waterfall", 70: &"strength", 19: &"fly", 148: &"flash", 100: &"teleport", 91: &"dig", 230: &"sweet_scent",
	448: &"chatter", 291: &"dive",
}
const SCRIPTS: Dictionary[StringName, int] = {
	&"cut": 0x2715, &"surf": 0x2713, &"waterfall": 0x2717, &"strength": 0x2711, &"dive": 0x271C, &"flash": 0x2718, &"teleport": 0x2719, &"dig": 0x271A,
}
const OFFERED: Array[int] = [15, 57, 127, 70, 19, 148, 100, 91, 291] ## The moves an item may stand for.
const TREE: int = 108
const CARRIES: Array[StringName] = [&"surf", &"waterfall", &"fly", &"teleport", &"dig", &"dive", &"rope", &"bike", &"rod"] ## Not for two.
const NO_SCENT: int = 0x2793
const NO_SCENT_IN_RAIN: int = 0x2794
const SOUND_FLASH: StringName = &"SEQ_SE_FLD_127"
const FLASH_FRAMES: int = 16
const HALLS: Array[int] = [75, 76, 150, 151, 422] ## Zones for playing together, and the Battle Subway.
const ENTRALINK := Vector2i(279, 316) ## The first and the last of its zones, its forest's and the gates' with it.
const RUINS: Array[int] = [245, 246, 247, 248]
const RUIN_ROCKS: Dictionary[StringName, Array] = { ## The zone, its rock, the flag that is on afterwards and the two scripts.
	&"flash": [246, Vector2i(14, 26), 0xD7, 0x271D, 0x28EC], &"strength": [247, Vector2i(40, 26), 0xD6, 0x271E, 0x28ED],
}

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func _around() -> NdsField:
	return _field


func _offered() -> Array:
	return OFFERED


func _machine_move(item: int) -> int:
	return Gen5Bag.machine_move(_field.data, item) if Gen5Bag.is_hidden(item) else 0


func _fits(move: int) -> bool:
	return can(MOVES[move]) == Answer.ALLOWED


func can(what: StringName) -> Answer: ## A move of [constant MOVES], `&"rope"`, `&"bike"` or `&"rod"`.
	if what == &"surf" and _field.player.form() == Gen5FieldPlayer.Form.SURF:
		return Answer.ALREADY
	if not _is_here(what):
		return Answer.NOT_HERE
	return Answer.WITH_PARTNER if what in CARRIES and _field.pair.together() else Answer.ALLOWED


func _is_here(what: StringName) -> bool:
	if what == &"bike":
		return _bike_fits(_field.player.body.under)
	if _field.zone in HALLS or _field.zone >= ENTRALINK.x and _field.zone <= ENTRALINK.y:
		return false
	match what:
		&"cut", &"strength", &"surf", &"waterfall":
			return _is_ahead(what)
		&"fly", &"teleport":
			return _field.header.fly
		&"dig", &"rope":
			return _field.header.escape_rope
		&"flash":
			return _at_ruin(what) or _field.header.projection == 1 and _field.dark and not _field.lit
		&"dive":
			return _field.changes.dive_place() >= 0
		&"rod":
			return not _field.encounters.fishing.place().is_empty()
	return true


func _is_ahead(what: StringName) -> bool:
	var before: Gen4Object = _field.player.in_front()
	var square: int = _field.player.square_ahead(_field.player.body.facing)
	match what:
		&"cut":
			return before != null and before.gfx == TREE
		&"strength":
			return _at_ruin(what) or before != null and Gen5FieldPushing.is_boulder(before) and before.solid
		&"surf":
			return _field.input.may_surf(square)
	return _field.input.at_waterfall(square)


func _bike_fits(under: int) -> bool:
	if Gen5FieldTiles.stops_bikes(under):
		return false
	return _field.player.form() == Gen5FieldPlayer.Form.BIKE or _field.header.bike and _field.player.form() == Gen5FieldPlayer.Form.WALK


func _at_ruin(what: StringName) -> bool:
	var row: Array = RUIN_ROCKS.get(what, [])
	if row.is_empty() or _field.zone != row[0] or _field.state.flag(row[2]):
		return false
	return row[1].x == _field.player.body.tile.x and absi(row[1].y - _field.player.body.tile.z) <= 1


func use(what: StringName, slot: int = -1, zone: int = -1) -> void: ## With the Pokémon in that place of the party, if any, and to that zone.
	match what:
		&"fly":
			_field.run_task(_field.travel.fly.bind(zone))
		&"sweet_scent":
			_field.run_task(_scent.bind(slot))
		&"bike":
			toggle_bike()
		&"rope":
			_field.run_task(_field.travel.escape.bind(what))
		&"rod":
			_field.run_task(_field.encounters.fishing.cast)
		&"chatter":
			_field.run_task(Gen5FieldChatot.new(_field).record.bind(slot))
		&"dowse":
			_field.dowses = not _field.dowses
		_:
			_by_script(what, slot)


func _by_script(what: StringName, slot: int) -> void:
	var ruin: bool = _at_ruin(what)
	_field.run_script(RUIN_ROCKS[what][3] if ruin else SCRIPTS[what])
	var given: Array[int] = [slot]
	_field.host.give(given)
	if ruin:
		_field.host.after = _field.run_script.bind(int(RUIN_ROCKS[what][4]))
	elif what == &"flash":
		_field.host.after = func() -> void: _field.run_task(_light_up)
	elif what == &"teleport" or what == &"dig":
		_field.host.after = func() -> void: _field.run_task(_field.travel.escape.bind(what))


func _light_up() -> void: ## `EventFlash_Callback`
	if _field.lit:
		return
	_field.set_lit(true)
	_field.sound(SOUND_FLASH)
	await _field.go_on(FLASH_FRAMES)


func _scent(slot: int) -> void: ## `EventSweetScent_Callback`
	_field.crowd.set_paused(true)
	if slot >= 0:
		await _field.scenes.start(&"calls", {"slot": slot})
	_field.crowd.set_paused(false)
	if _field.weather != Gen5ZoneWeather.SUNNY:
		_field.run_script(NO_SCENT_IN_RAIN)
		return
	_field.crowd.set_paused(true)
	await _field.scenes.start(&"scent", {})
	_field.crowd.set_paused(false)
	if not _field.encounters.meet(Gen5FieldEncounters.How.SWEET_SCENT):
		_field.run_script(NO_SCENT)


func toggle_bike() -> void: ## `Field_ToggleCycling`
	var form: Gen5FieldPlayer.Form = Gen5FieldPlayer.Form.WALK if _field.player.form() == Gen5FieldPlayer.Form.BIKE else Gen5FieldPlayer.Form.BIKE
	_field.player.change(form)
	if form == Gen5FieldPlayer.Form.BIKE:
		Gen5Counts.tally(_field, Gen5Counts.Id.RIDES)


## `X` and `Y`: the screens answer nothing, or `{use, slot, zone}` for [method use], or `{script}`.
func open(screen: StringName) -> bool:
	_field.run_task(_ask.bind(screen))
	return true


func _ask(screen: StringName) -> void:
	_field.crowd.set_paused(true)
	var wish: Variant = await _field.ask({"kind": "menu", "screen": screen})
	_field.crowd.set_paused(false)
	if not wish is Dictionary:
		return
	if wish.has("script"):
		_field.run_script(int(wish.script))
	elif wish.has("refuses"):
		var said: Array[int] = [int(wish.refuses), int(wish.item)]
		_field.run_script(Gen5FieldMenus.REFUSES)
		_field.host.give(said)
	elif wish.has("warp"):
		_field.run_task(Gen5Entralink.enter.bind(_field))
	elif wish.has("power"):
		_field.powers.use(_field, int(wish.power))
	elif wish.has("retires"):
		_field.run_task(_field.funfest.retire)
	elif wish.has("use"):
		if StringName(wish.use) == &"fly":
			Gen5Counts.tally(_field, Gen5Counts.Id.FLIGHTS)
		use(StringName(wish.use), int(wish.get("slot", -1)), int(wish.get("zone", -1)))
