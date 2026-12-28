class_name Gen5Grottoes
extends RefCounted
## The sequels' Hidden Grottoes (`hidden_hollow.c`): each fills while one walks, with a Pokémon, an item or a hidden item.

enum Find { EMPTY, MON, ITEM, HIDDEN_ITEM }
enum Value { SPECIES, LEVEL, FORM, FEMALE, ITEM, HIDDEN_ITEM, HAS_HIDDEN_ITEM, WHICH }

const COUNT: int = 20
const CHANCE: int = 5 ## In a hundred, that an empty one fills.
const CHANCES: Array[int] = [1, 4, 15, 1, 4, 10, 25, 1, 4, 10] ## In a hundred, of each slot; the last slot has the rest.
const MONS: int = 3
const ITEMS: int = 7 ## The slots before are items that lie there.
const GROUPS: int = 4
const SLOT: int = 26 ## Bytes of a Pokémon's slot, whose four groups share it.
const ITEMS_AT: int = 6 * SLOT
const HIDDEN_AT: int = ITEMS_AT + 32
const ZONE: int = 518
const ARRIVAL := Vector3i(15, 0, 27)
const MIDDLE := Vector3i(15, 0, 12)
const BODY: int = 0xE0
const BALL: int = 110
const NO_HIDDEN_ITEM: int = 0x97F ## A flag, on when there is one.
const BALL_LIKE: Array[int] = [590, 591]

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func _kept() -> Dictionary:
	return _field.memory.get_or_add("grottoes", {})


func pass_steps() -> void: ## Every 256 of them.
	for which: int in COUNT:
		if not _kept().has(str(which)) and _field.below(100) < _field.powers.grotto_chance(CHANCE):
			fill(which)


func fill(which: int) -> void: ## `generateHollow`
	var group: int = _field.below(GROUPS)
	var slot: int = CHANCES.size()
	for turn: int in _field.powers.grotto_rolls():
		var drawn: int = _draw_slot()
		slot = drawn if drawn < CHANCES.size() else slot
		if slot < MONS:
			break
	put(which, slot, group, _field.below(100))


func _draw_slot() -> int:
	var roll: int = _field.below(100)
	var slot: int = 0
	while slot < CHANCES.size() and roll >= CHANCES[slot]:
		roll -= CHANCES[slot]
		slot += 1
	return slot


func put(which: int, slot: int, group: int, sex: int) -> void:
	_kept()[str(which)] = {"slot": slot, "group": group, "sex": sex}


func empty() -> void:
	var guest: Dictionary = _field.funfest.places.grotto(here())
	if guest.get("here", false):
		_field.funfest.places.empty_grotto(guest)
	else:
		_kept().erase(str(here()))


func here() -> int: ## The one entered last.
	return int(_field.memory.get("grotto", 0))


func _content() -> Dictionary:
	return _kept().get(str(here()), {})


func find() -> Find:
	var guest: Dictionary = _field.funfest.places.grotto(here())
	if not guest.is_empty():
		return Find.MON if guest.here else Find.EMPTY
	var content: Dictionary = _content()
	if content.is_empty():
		return Find.EMPTY
	return Find.MON if content.slot < MONS else Find.ITEM if content.slot < ITEMS else Find.HIDDEN_ITEM


func value(what: Value) -> int: ## `ScriptCommand_HiddenHollow_HiddenHollowGetParam`
	if what == Value.WHICH:
		return here()
	if what == Value.HAS_HIDDEN_ITEM:
		return int(find() == Find.HIDDEN_ITEM)
	var guest: Dictionary = _field.funfest.places.grotto(here())
	if guest.get("here", false):
		return _of_guest(guest, what)
	var content: Dictionary = _content()
	if content.is_empty():
		return 0
	var bytes: PackedByteArray = _field.files.member(&"scrcmd_hidden_hollow", here())
	var group: int = content.group
	var slot: int = content.slot
	var row: int = ((MONS if _field.data.id == RomRegistry.BLACK2 else 0) + slot) * SLOT
	match what:
		Value.SPECIES:
			return bytes.decode_u16(row + group * 2)
		Value.LEVEL:
			var lowest: int = bytes[row + 12 + group]
			return lowest + _field.below(maxi(bytes[row + 8 + group] - lowest, 1))
		Value.FORM:
			return bytes[row + 20 + group]
		Value.FEMALE:
			return int(content.sex < bytes[row + 16 + group])
		Value.ITEM:
			return bytes.decode_u16(ITEMS_AT + ((slot - MONS) * GROUPS + group) * 2)
	return bytes.decode_u16(HIDDEN_AT + ((slot - ITEMS) * GROUPS + group) * 2)


func _of_guest(guest: Dictionary, what: Value) -> int: ## Of a Funfest Mission.
	match what:
		Value.SPECIES:
			return guest.species
		Value.LEVEL:
			return Gen5Tables.of(_field.files, &"grotto_mission_levels")[here()]
		Value.FORM:
			return guest.form
		Value.FEMALE:
			return guest.female
	return 0


func enter(which: int) -> void: ## `EventHiddenHollowWarpIn_Callback`
	_field.memory["grotto"] = which
	await _go({"zone": ZONE, "at": ARRIVAL, "facing": Gen4Object.Way.NORTH}, Gen5FieldChanges.Look.CIRCLE, Gen5FieldChanges.Look.BLACK)


func leave() -> void:
	var rows: PackedByteArray = Gen5Tables.of(_field.files, &"grotto_entrances")
	var row: int = here() * 16
	var at := Vector3i(rows.decode_u32(row + 4), rows.decode_u32(row + 8), rows.decode_u32(row + 12))
	await _go({"zone": rows.decode_u16(row), "at": at, "facing": Gen4Object.Way.SOUTH}, Gen5FieldChanges.Look.WHITE, Gen5FieldChanges.Look.WHITE)


func _go(to: Dictionary, out: Gen5FieldChanges.Look, back: Gen5FieldChanges.Look) -> void:
	_field.crowd.set_paused(true)
	await _field.changes.cover(out)
	_field.changes.arrive(to)
	await _field.changes.uncover(back)
	_field.crowd.set_paused(false)


func lay_out() -> void: ## `SetupHiddenHollowEvents`
	_field.state.set_flag(NO_HIDDEN_ITEM, find() == Find.HIDDEN_ITEM)
	if find() not in [Find.MON, Find.ITEM]:
		return
	var species: int = value(Value.SPECIES) if find() == Find.MON else 0
	var look: int = BALL
	if species != 0 and species not in BALL_LIKE:
		look = Gen5ActorLooks.of_mon(_field.files, species, value(Value.FORM), value(Value.FEMALE))
	var body: Gen5Actor = _field.crowd.spawn(MIDDLE.x, MIDDLE.z, Gen4Object.Way.SOUTH, BODY, look, 0)
	body.script_id = 1 if find() == Find.MON else 2
