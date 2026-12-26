class_name Gen4UndergroundPockets
extends RefCounted
## What the player carries down in Sinnoh's Underground, out of its START menu (`underground/menus.c`): looked through,
## put in another order, buried, thrown away, or treasures put into the bag for the world above.

enum Line {
	BURIED = 58, SOMETHING_THERE = 59, NOT_IN_WALL = 60, NOT_THERE = 55, NOT_TRAP_IN_BASE = 73, NOT_IN_BASE = 84, IN_ITEMS = 79, NO_ROOM = 80, IN_MEDICINE = 81,
	SPHERE = 128, WHAT_TO_DO = 129, THREW_AWAY = 130, SET = 131, TRASH = 132, CANCEL = 133, BURY = 134, PUT_IN_BAG = 135,
}
enum Act { BURY, TRASH, KEEP }

const NAMES: Dictionary[StringName, Gen4Underground.Text] = {
	&"traps": Gen4Underground.Text.TRAPS, &"spheres": Gen4Underground.Text.THINGS, &"goods": Gen4Underground.Text.GOODS, &"treasures": Gen4Underground.Text.THINGS,
}
const POCKETS: Dictionary[StringName, String] = {&"traps": "traps", &"spheres": "spheres", &"goods": "bag", &"treasures": "treasures"}
const CLOSES: Dictionary[Gen4Underground.Text, Vector2i] = { ## The entries for CLOSE and for what it does.
	Gen4Underground.Text.TRAPS: Vector2i(34, 68), Gen4Underground.Text.THINGS: Vector2i(60, 61), Gen4Underground.Text.GOODS: Vector2i(0, 139),
}
const TOLD: Dictionary[Gen4Underground.Text, int] = {Gen4Underground.Text.TRAPS: 34, Gen4Underground.Text.THINGS: 62, Gen4Underground.Text.GOODS: 138} ## What each thing is follows this.
const OPTIONS: Dictionary[StringName, Array] = {&"traps": [Act.BURY, Act.TRASH], &"spheres": [Act.BURY, Act.TRASH], &"goods": [Act.TRASH], &"treasures": [Act.KEEP, Act.TRASH]}
const OPTION_TEXTS: Dictionary[Act, Line] = {Act.BURY: Line.BURY, Act.TRASH: Line.TRASH, Act.KEEP: Line.PUT_IN_BAG}
const NARROW: int = 6
const WIDE: int = 11
const RIGHT: int = 31
const BOTTOM: int = 17
const MEDICINES: Array[int] = [30, 31] ## Of the treasures, Revive and Max Revive.
const FIRST_SOUND: StringName = &"SEQ_SE_PL_SUTYA2"

var _tunnels: Gen4FieldPuzzleUnderground
var _field: Gen4Field
var _own: Gen4Underground


func _init(tunnels: Gen4FieldPuzzleUnderground) -> void:
	_tunnels = tunnels
	_field = tunnels.field
	_own = tunnels.own


static func about(bank: Gen4Underground.Text, thing: int) -> int: ## The entry that tells what a thing is.
	return TOLD[bank] + thing


## The rows of a pocket and what is told of each, with CLOSE at the end: for the row `underground_list`.
static func listed(data: GameData, bank: Gen4Underground.Text, things: Array, names: Array = []) -> Dictionary:
	var rows: Array = []
	var helps: Array = []
	for index: int in things.size():
		rows.append([names[index] if not names.is_empty() else Gen4Underground.text(data, bank, int(things[index])), index])
		helps.append(Gen4Underground.text(data, bank, about(bank, int(things[index]))))
	rows.append([Gen4Underground.text(data, bank, CLOSES[bank].x), Gen4List.CANCEL])
	helps.append(Gen4Underground.text(data, bank, CLOSES[bank].y))
	return {"kind": "underground_list", "rows": rows, "helps": helps}


func open(pocket: StringName) -> bool: ## False once a trap was tried on the ground: that leaves the menus.
	while true:
		var row: Dictionary = listed_in(pocket)
		row.merge({"arrows": Gen4UndergroundList.ARROWS_AT, "moves": _own.list(POCKETS[pocket])})
		var chosen: int = await _tunnels.list(row, pocket)
		if chosen == Gen4List.CANCEL:
			_field.put({"kind": "close_box"})
			return true
		if not await _choose(pocket, chosen):
			return false
	return true


func listed_in(pocket: StringName) -> Dictionary: ## As [method listed].
	var things: Array = _own.list(POCKETS[pocket])
	if pocket != &"spheres":
		return listed(_field.data, NAMES[pocket], things)
	var names: Array = things.map(func(sphere: Array) -> String:
		return _tunnels.line(Line.SPHERE, {2: Gen4Underground.text(_field.data, Gen4Underground.Text.THINGS, int(sphere[0])), 6: "%02d" % int(sphere[1])}))
	return listed(_field.data, NAMES[pocket], things.map(func(sphere: Array) -> int: return int(sphere[0])), names)


func _choose(pocket: StringName, slot: int) -> bool:
	var things: Array = _own.list(POCKETS[pocket])
	var thing: int = int(things[slot][0] if pocket == &"spheres" else things[slot])
	if pocket == &"traps" and thing == Gen4UndergroundTrade.DRILL:
		await _tunnels.base.drill(slot)
		return false
	var name: String = Gen4Underground.text(_field.data, NAMES[pocket], thing)
	_field.put({"kind": "say", "text": _tunnels.line(Line.WHAT_TO_DO, {2: name}), "instant": true})
	var rows: Array = OPTIONS[pocket].map(func(act: Act) -> Array: return [_tunnels.line(OPTION_TEXTS[act]), act])
	rows.append([_tunnels.line(Line.CANCEL), Gen4List.CANCEL])
	var wide: int = WIDE if pocket == &"treasures" else NARROW
	var act: int = await _tunnels.list({"kind": "underground_list", "rows": rows, "area": Rect2i(RIGHT - wide, BOTTOM - rows.size() * 2, wide, rows.size() * 2)})
	match act:
		Act.BURY when pocket == &"traps":
			await _set_trap(slot, thing, name)
			return false
		Act.BURY:
			await _tell(_bury(slot, name))
		Act.TRASH:
			things.remove_at(slot)
			await _tell(_tunnels.line(Line.THREW_AWAY, {2: name}))
		Act.KEEP:
			await _tell(_keep(slot, thing, name))
	return true


func _tell(text: String) -> void: ## The box stays for the pocket that comes back.
	await _field.ask({"kind": "notice", "text": text, "keep": true})


func _refused(at: Vector2i) -> int: ## The line about a square nothing can be put in, or -1.
	if not Gen4Underground.in_tunnels(at.x, at.y):
		return Line.NOT_IN_BASE
	if _tunnels.occupied(at):
		return Line.NOT_THERE
	return Line.NOT_IN_WALL if _tunnels.walled(at.x, at.y) else -1


func _bury(slot: int, name: String) -> String: ## `Spheres_TryBurySphere`
	var at: Vector2i = _tunnels.ahead()
	var refused: int = _refused(at)
	if refused >= 0:
		return _tunnels.line(refused)
	var sphere: Array = _own.list("spheres")[slot]
	if not _tunnels.spots.bury(int(sphere[0]), int(sphere[1]), at):
		return _tunnels.line(Line.SOMETHING_THERE)
	_own.list("spheres").remove_at(slot)
	_field.sound(FIRST_SOUND)
	_field.state.set_flag(Gen4Underground.BURIED, true)
	if _field.family == &"platinum":
		Gen4FieldRecords.add(_field.state, Gen4Underground.RECORD_BURIED)
	_tunnels.sparkle(at)
	return _tunnels.line(Line.BURIED, {0: name, 1: str(int(sphere[1]))})


func _set_trap(slot: int, trap: int, name: String) -> void: ## `Traps_TryPlaceTrap`, `Traps_ProcessPlaceTrapResult`
	var at: Vector2i = _tunnels.ahead()
	var refused: int = _refused(at)
	_field.sound(FIRST_SOUND)
	if refused == Line.NOT_IN_BASE:
		refused = Line.NOT_TRAP_IN_BASE
	elif refused < 0 and _tunnels.spots.trap_at(at) != 0:
		refused = Line.SOMETHING_THERE
	if refused < 0:
		_tunnels.lay_trap(trap, at)
		_own.list("traps").remove_at(slot)
		_field.sound(&"SEQ_SE_DP_UG_008")
	await _field.ask({"kind": "notice", "text": _tunnels.line(refused if refused >= 0 else int(Line.SET), {3: name})})


func _keep(slot: int, thing: int, name: String) -> String:
	var item: int = Gen4Tables.of(_field.files, &"treasure_items").decode_u16((thing - Gen4Underground.FIRST_TREASURE) * 2)
	if not Gen4Bag.add(_field.data, _field.state, item, 1):
		return _tunnels.line(Line.NO_ROOM, {0: name})
	_own.list("treasures").remove_at(slot)
	return _tunnels.line(Line.IN_MEDICINE if thing in MEDICINES else Line.IN_ITEMS, {0: name})
