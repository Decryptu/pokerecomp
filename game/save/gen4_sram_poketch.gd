class_name Gen4SramPoketch
extends RefCounted
## Sinnoh's watch in a cartridge save (`struct Poketch`), beside [Gen4PoketchRecord]'s row.

const COUNT_AT: int = 1 ## How many applications are owned, then the one shown and a byte for each.
const APP_AT: int = 2
const OWNED_AT: int = 3
const STEPS_AT: int = 0x24
const ALARM_AT: int = 0x28
const DOTS_AT: int = 0x2A
const MARKS_AT: int = 0xA4
const MONTH_AT: int = 0xA8
const MARKERS_AT: int = 0xA9
const HISTORY_AT: Dictionary[StringName, int] = {&"diamond": 0xB6, &"platinum": 0xB8}
const HISTORY_ROW: Dictionary[StringName, int] = {&"diamond": 4, &"platinum": 8} ## Species, the icon's form and, in Platinum, the form.
const FORM_AT: int = 4
const HEAD: Dictionary = {"on": [0, 1], "dotted": [2, 1], "colour": [3, 3]} ## Bits, the third of them telling that the player drew.
const COUNTS: int = 1 ## The bit that lets steps be counted.
const ALARM: Dictionary = {"set": [0, 1], "hour": [1, 5], "minute": [6, 6]}

var _block: Gen4SramBlock
var _at: int
var _family: StringName


func _init(block: Gen4SramBlock, at: int, family: StringName) -> void:
	_block = block
	_at = at
	_family = family


func run(extra: Dictionary) -> void:
	if _block.writing and not extra.has("poketch"):
		return
	var row: Dictionary = extra.get_or_add("poketch", {})
	if _block.writing:
		Gen4PoketchRecord.complete(row)
	_head(row)
	_block.fields(row, {"app": [APP_AT, 1], "steps": [STEPS_AT, 4], "marks": [MARKS_AT, 4], "month": [MONTH_AT, 1]}, _at)
	_alarm(row)
	_markers(row)
	_history(row)


func _head(row: Dictionary) -> void:
	var head: Dictionary = {"on": int(row.get("on", false)), "dotted": int(row.has("dots")), "colour": row.get("colour", 0)}
	for name: String in HEAD:
		_block.bits(head, name, _at, HEAD[name][0], HEAD[name][1], 1)
	var dots: int = _at + DOTS_AT
	if not _block.writing:
		row.merge({"on": head.on != 0, "colour": head.colour, "apps": range(Gen4PoketchRecord.App.size()).filter(func(app: int) -> bool: return _block.bytes[_at + OWNED_AT + app] != 0)})
		if head.dotted != 0:
			row["dots"] = Marshalls.raw_to_base64(_block.bytes.slice(dots, dots + Gen4PoketchRecord.DOTS))
		return
	var apps: Array = row.apps
	_block.bits({"counts": int(Gen4PoketchRecord.App.PEDOMETER in apps)}, "counts", _at, COUNTS, 1, 1)
	_block.put(_at + COUNT_AT, 1, apps.size())
	for app: int in Gen4PoketchRecord.App.size():
		_block.bytes[_at + OWNED_AT + app] = int(app in apps)
	var drawn: PackedByteArray = Marshalls.base64_to_raw(String(row.get("dots", "")))
	for index: int in mini(drawn.size(), Gen4PoketchRecord.DOTS):
		_block.bytes[dots + index] = drawn[index]


func _alarm(row: Dictionary) -> void:
	var parts: Dictionary = {}
	if _block.writing:
		parts = {"set": row.alarm[0], "hour": row.alarm[1], "minute": row.alarm[2]}
	_block.packed(parts, ALARM, _at + ALARM_AT)
	if not _block.writing:
		row["alarm"] = [parts.set, parts.hour, parts.minute]


func _markers(row: Dictionary) -> void:
	var flat: Dictionary = {}
	if _block.writing:
		flat["markers"] = (row.markers as Array).reduce(func(all: Array, at: Array) -> Array: return all + at, [])
	_block.numbers(flat, "markers", _at + MARKERS_AT, Gen4PoketchRecord.MARKERS.size() * 2)
	if not _block.writing:
		row["markers"] = range(Gen4PoketchRecord.MARKERS.size()).map(func(index: int) -> Array: return [flat.markers[index * 2], flat.markers[index * 2 + 1]])


func _history(row: Dictionary) -> void:
	var list: Array = row.history if _block.writing else []
	var size: int = HISTORY_ROW[_family]
	for index: int in Gen4PoketchRecord.HISTORY:
		var at: int = _at + HISTORY_AT[_family] + index * size
		if not _block.writing:
			if _block.peek(at, 2) == 0:
				break
			list.append([_block.peek(at, 2), _block.peek(at + (FORM_AT if size > FORM_AT else 2), 2)])
			continue
		var mon: Array = list[index] if index < list.size() else [0, 0]
		_block.put(at, 2, mon[0])
		_block.put(at + 2, 2, mon[1] if Gen4Pics.ICONS.has(mon[0]) else 0)
		if size > FORM_AT:
			_block.put(at + FORM_AT, 4, mon[1])
	row["history"] = list
