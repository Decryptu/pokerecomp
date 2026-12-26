class_name Gen4UndergroundPc
extends RefCounted
## The PC in the player's Secret Base (`underground/pc.c`): goods are kept in it and put on display from it, the flags
## taken are listed, and with enough of them it scans the tunnels.

enum Line {
	FIRST = 0, EXIT = 5, ABOUT = 6, ABOUT_EXIT = 11, ON_HAND = 28, IN_PC = 32, WITHDRAWN = 36, STORED, PC_FULL, BAG_FULL, SCANS, SCAN_CANCEL = 43, ABOUT_SCANS,
	BOOTED = 48, DISPLAYED = 55, KEEP_CLOSED, NOTHING_SHOWN, NO_GOODS = 60,
}
enum Act { DECORATE, STORE, RECEIVE, FLAGS, RADAR }

const AREA := Vector3i(17, 3, 14) ## Where the menus are and how wide.
const SCANS_FROM: int = 3 ## The own flag's rank.
const DIMMED: int = -6
const NAME: int = 2 ## The slot of a good's name.

var _tunnels: Gen4FieldPuzzleUnderground
var _field: Gen4Field
var _own: Gen4Underground
var _base: Gen4SecretBase


func _init(tunnels: Gen4FieldPuzzleUnderground) -> void:
	_tunnels = tunnels
	_field = tunnels.field
	_own = tunnels.own
	_base = tunnels.base.base


func open() -> void: ## `UndergroundPC_Main`
	_field.sound(&"SEQ_SE_DP_PC_ON")
	while true:
		match await _choose():
			Act.DECORATE: await _decorate()
			Act.STORE: await _store()
			Act.RECEIVE: await _receive()
			Act.FLAGS:
				_field.put({"kind": "close_box"})
				await _field.ask({"kind": "underground_record", "lines": Gen4UndergroundRecords.taken(_field.data, _own)})
			Act.RADAR: await _open_radars()
			_:
				_field.sound(&"SEQ_SE_DP_PC_LOGOFF")
				_field.put({"kind": "close_box"})
				return


func _line(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Underground.text(_field.data, Gen4Underground.Text.PC, entry, slots)


func _choose() -> int:
	var rows: Array = Act.values().map(func(act: int) -> Array: return [_line(Line.FIRST + act), act])
	var helps: Array = Act.values().map(func(act: int) -> String: return _line(Line.ABOUT + act))
	if Gen4UndergroundRecords.flag(_own) < SCANS_FROM:
		rows.pop_back()
		helps.pop_back()
	var row: Dictionary = _menu(rows, helps, Line.EXIT, Line.ABOUT_EXIT)
	return await _tunnels.list(row.merged({"silent": [Act.DECORATE, Gen4List.CANCEL], "stays_for": [Act.DECORATE]}), &"pc")


func _menu(rows: Array, helps: Array, last: Line, about_last: int) -> Dictionary:
	rows.append([_line(last), Gen4List.CANCEL])
	helps.append(_line(about_last))
	return {"kind": "underground_list", "rows": rows, "helps": helps, "area": Rect2i(AREA.x, AREA.y, AREA.z, rows.size() * 2)}


func _tell(entry: int, slots: Dictionary = {}) -> void:
	await _field.ask({"kind": "notice", "text": _line(entry, slots)})


func _decorate() -> void: ## `UndergroundPC_DecorateTask`
	if _own.list("goods").is_empty():
		await _tell(Line.NO_GOODS)
	elif not _tunnels.base.closed():
		await _tell(Line.KEEP_CLOSED)
	else:
		_field.put({"kind": "close_box"})
		await _field.ask({"kind": "underground_decorate"})
		_field.state.set_flag(Gen4SecretBase.DECORATED, true)


func _store() -> void:
	while true:
		var bag: Array = _own.list("bag")
		var row: Dictionary = Gen4UndergroundPockets.listed(_field.data, Gen4Underground.Text.GOODS, bag)
		row.merge({"arrows": Gen4UndergroundList.ARROWS_AT, "moves": bag, "title": _line(Line.ON_HAND)})
		var slot: int = await _tunnels.list(row, &"store")
		if slot == Gen4List.CANCEL:
			return
		if not _own.has_room("goods"):
			await _tell(Line.PC_FULL)
			continue
		var good: int = int(bag.pop_at(slot))
		_own.list("goods").append(good)
		await _tell(Line.STORED, {NAME: _name(good)})


func _name(good: int) -> String:
	return Gen4Underground.text(_field.data, Gen4Underground.Text.GOODS, good)


func _receive() -> void:
	while true:
		var row: Dictionary = shelf(_field.data, _base, _own.list("goods"))
		row.merge({"arrows": Gen4UndergroundList.ARROWS_AT, "title": _line(Line.IN_PC)})
		var slot: int = await _tunnels.list(row, &"receive")
		if slot == Gen4List.CANCEL:
			return
		if _base.shows(slot):
			await _tell(Line.DISPLAYED)
		elif not _own.has_room("bag"):
			await _tell(Line.BAG_FULL)
		else:
			var good: int = int(_own.list("goods").pop_at(slot))
			_base.took(slot)
			_own.list("bag").append(good)
			await _tell(Line.WITHDRAWN, {NAME: _name(good)})


static func shelf(data: GameData, base: Gen4SecretBase, goods: Array) -> Dictionary: ## The PC's goods for the row `underground_list`, dull while on display.
	var row: Dictionary = Gen4UndergroundPockets.listed(data, Gen4Underground.Text.GOODS, goods)
	row.merge({"dull": range(goods.size()).map(base.shows), "moves": goods, "moved": base.moved})
	return row


func _open_radars() -> void:
	var kinds: Array = Gen4UndergroundScan.Kind.values()
	while true:
		_field.put({"kind": "close_box"})
		var rows: Array = kinds.map(func(kind: int) -> Array: return [_line(Line.SCANS + kind), kind])
		var helps: Array = kinds.map(func(kind: int) -> String: return _line(Line.ABOUT_SCANS + kind))
		var row: Dictionary = _menu(rows, helps, Line.SCAN_CANCEL, Line.ABOUT_SCANS + kinds.size())
		var kind: int = await _tunnels.list(row.merged({"silent": kinds, "stays_for": kinds if _tunnels.base.closed() else []}), &"pc_radar")
		if kind == Gen4List.CANCEL:
			return
		if _tunnels.base.closed():
			await _tell(Line.NOTHING_SHOWN + kind)
			continue
		_tunnels.scan = Gen4UndergroundScan.new(kind, _own, _tunnels.spots)
		_field.put({"kind": "scene_light", "to": DIMMED})
		await _tell(Line.BOOTED + kind)
		_field.put({"kind": "scene_light", "to": 0})
		_tunnels.scan = null
