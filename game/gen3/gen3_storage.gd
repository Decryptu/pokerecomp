class_name Gen3Storage
extends RefCounted # `gPokemonStorage`: fourteen named boxes of thirty Pokémon, JSON-safe through [method to_row].

const BOXES: int = 14
const SLOTS: int = 30
const COLUMNS: int = 6
const NAME_LENGTH: int = 8
const WALLPAPERS: int = 16
const FRIENDS: int = 16 # `WALLPAPER_FRIENDS`, which [Gen3Walda] paints.
const SEND_VAR: Dictionary = {&"firered": 0x4037, &"emerald": 0x4036} # `VAR_PC_BOX_TO_SEND_MON`, which Ruby lacks.
const FULL_FLAG: Dictionary = {&"firered": 0x843, &"emerald": 0x8D7} # `FLAG_SHOWN_BOX_WAS_FULL_MESSAGE`.

var current: int = 0
var sent: Dictionary = {} # Where [method send] last put one: `box` and `slot`.
var names: Array[String] = []
var wallpapers: Array[int] = []
var boxes: Array = [] # One Array of [constant SLOTS] Dictionaries a box; an empty slot is `{}`.
var _data: GameData


func _init(data: GameData = null) -> void: # `ResetPokemonStorageSystem`. [param data] restores a stored Pokémon's PP.
	_data = data
	for box: int in BOXES:
		names.append("BOX%d" % (box + 1))
		wallpapers.append(box % 4)
		var slots: Array = []
		slots.resize(SLOTS)
		slots.fill({})
		boxes.append(slots)


static func of(data: GameData, events: Gen3EventData) -> Gen3Storage: # The save's storage, made on first use.
	if events.storage == null:
		events.storage = Gen3Storage.new(data)
	return events.storage


static func send(data: GameData, events: Gen3EventData, mon: Dictionary) -> Dictionary: # `SendMonToPC`: [method add], and the box later messages name.
	var placed: Dictionary = of(data, events).add(mon)
	of(data, events).sent = placed
	var engine: StringName = Gen3FieldInput.ENGINES[events.game]
	if not placed.is_empty() and SEND_VAR.has(engine):
		if events.var_get(SEND_VAR[engine]) != int(placed["box"]):
			events.flag_clear(FULL_FLAG[engine])
		events.var_set(SEND_VAR[engine], int(placed["box"]))
	return placed


static func box_was_full(events: Gen3EventData) -> bool: # `ShouldShowBoxWasFullMessage`: true once for each box that overflowed.
	var engine: StringName = Gen3FieldInput.ENGINES[events.game]
	if not SEND_VAR.has(engine) or events.storage == null or events.flag_get(FULL_FLAG[engine]) or events.storage.current == events.var_get(SEND_VAR[engine]):
		return false
	events.flag_set(FULL_FLAG[engine])
	return true


func at(box: int, slot: int) -> Dictionary:
	return boxes[box][slot]


func add(mon: Dictionary) -> Dictionary: # `{"box", "slot"}` of the first free place from the current box on, or empty when all are full.
	for step: int in BOXES:
		var box: int = (current + step) % BOXES
		var slot: int = first_free(box)
		if slot >= 0:
			put(box, slot, mon)
			return {"box": box, "slot": slot}
	return {}


func put(box: int, slot: int, mon: Dictionary) -> void: # A `BoxPokemon` keeps neither HP nor status, and `BoxMonRestorePP` runs on every way in.
	if not mon.is_empty():
		mon["status"] = 0
		mon["hp"] = int((mon.get("stats", [0]) as Array)[0])
		if _data != null:
			Gen3Mon.heal(_data, mon)
	boxes[box][slot] = mon


func take(box: int, slot: int) -> Dictionary:
	var mon: Dictionary = boxes[box][slot]
	boxes[box][slot] = {}
	return mon


func move(from: Vector2i, to: Vector2i) -> void: # Box and slot; two Pokémon change places.
	var held: Dictionary = boxes[from.x][from.y]
	boxes[from.x][from.y] = boxes[to.x][to.y]
	boxes[to.x][to.y] = held


func first_free(box: int) -> int:
	return (boxes[box] as Array).find_custom(func(mon: Dictionary) -> bool: return mon.is_empty())


func count(box: int) -> int:
	return SLOTS - (boxes[box] as Array).count({})


func is_full() -> bool:
	return range(BOXES).all(func(box: int) -> bool: return first_free(box) < 0)


func to_row() -> Dictionary:
	return {"current": current, "names": names.duplicate(), "wallpapers": wallpapers.duplicate(), "boxes": boxes.duplicate(true)}


func from_row(row: Dictionary) -> void: # A missing or short part keeps its default.
	current = clampi(int(row.get("current", 0)), 0, BOXES - 1)
	for box: int in BOXES:
		names[box] = String(_part(row, "names", box, names[box]))
		wallpapers[box] = clampi(int(_part(row, "wallpapers", box, wallpapers[box])), 0, FRIENDS)
		var saved: Array = _part(row, "boxes", box, [])
		for slot: int in SLOTS:
			boxes[box][slot] = Gen3Mon.integers(saved[slot]) if slot < saved.size() else {}


static func _part(row: Dictionary, key: String, index: int, default: Variant) -> Variant:
	var list: Array = row.get(key, [])
	return list[index] if index < list.size() else default
