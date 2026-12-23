class_name Gen3PaletteFlash
extends RefCounted # palette_util.c's `RouletteFlash_*`: runs of a palette that pulse, or beat between one colour and their own.

const PULSES: int = 0x8000 # `FLASHUTIL_USE_EXISTING_COLOR`.
const ROW_BYTES: int = 8

enum State { OFF, OUT, BACK }

var base: PackedInt32Array # BGR555 colours, and as they now show.
var shown: PackedInt32Array
var _rows: Dictionary = {}
var _on: Dictionary = {}


func _init(palettes: PackedInt32Array) -> void:
	base = palettes
	shown = palettes.duplicate()


func add(id: int, settings: PackedByteArray, offset: int = 0) -> void: # `RouletteFlash_Add`; [param settings] is a `struct RouletteFlashSettings`.
	if not _rows.has(id):
		_rows[id] = {"color": settings.decode_u16(0), "at": settings.decode_u16(2) + offset, "count": settings[4], "delay": settings[5], "cycles": settings[7] & 31}
		_rest(_rows[id])


func drop(id: int) -> void:
	_rows.erase(id)


func _rest(row: Dictionary) -> void:
	row.merge({"state": State.OFF, "wait": 0, "cycle": 0, "by": 1}, true)


func start(flags: int) -> void: # `RouletteFlash_Enable`.
	for id: int in _rows:
		if flags >> id & 1 != 0:
			_on[id] = true
			_rows[id]["state"] = State.OUT


func stop() -> void: # `RouletteFlash_Stop` for them all.
	for id: int in _on:
		if _rows.has(id):
			_restore(_rows[id])
			_rest(_rows[id])
	_on.clear()


func step() -> void:
	for id: int in _on:
		var row: Dictionary = _rows[id]
		if int(row["wait"]) > 0:
			row["wait"] -= 1
			continue
		row["wait"] = row["delay"]
		if int(row["color"]) & PULSES != 0:
			_pulse(row)
		else:
			_beat(row)


func _restore(row: Dictionary) -> void:
	for index: int in range(row["at"], int(row["at"]) + int(row["count"])):
		shown[index] = base[index]


func _beat(row: Dictionary) -> void: # `RouletteFlash_FlashPalette`.
	if row["state"] == State.BACK:
		_restore(row)
		row["state"] = State.OUT
		return
	for index: int in range(row["at"], int(row["at"]) + int(row["count"])):
		shown[index] = row["color"]
	row["state"] = State.BACK


func _pulse(row: Dictionary) -> void: # `RouletteFlash_FadePalette`.
	for index: int in range(row["at"], int(row["at"]) + int(row["count"])):
		shown[index] = _shifted(shown[index], base[index], row)
	row["cycle"] += 1
	if int(row["cycle"]) > int(row["cycles"]):
		row["cycle"] = 0
		row["by"] = -int(row["by"])
		row["state"] = State.BACK if row["state"] == State.OUT else State.OUT


func _shifted(color: int, home: int, row: Dictionary) -> int: # Each channel a step on, stopping at the end of its range or back at its own value.
	var by: int = row["by"]
	var out: int = 0
	for shift: int in [0, 5, 10]:
		var now: int = color >> shift & 31
		var own: int = home >> shift & 31
		var low: int = own if row["state"] == State.BACK and by < 0 else 0
		var high: int = own if row["state"] == State.BACK and by > 0 else 31
		out |= (now + by if now + by >= low and now + by <= high else now) << shift
	return out
