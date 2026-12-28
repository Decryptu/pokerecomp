class_name Gen5FieldStrides
extends RefCounted
## What counts the player's steps (`CheckPerStepEvents`): phenomena, friendship, the voices of the Abyssal Ruins, eggs, repels and Hidden Grottoes.

const TOTAL_MOST: int = 9999
const FRIENDSHIP_EVERY: int = 128
const EGG: int = 0x8CA
const REPEL_ENDS: int = 0x2792
const REPEL_AGAIN: int = 0x27A0
const WARMTH: int = 0x100 ## A step's, of what [constant CYCLE] asks for.
const CYCLE: int = 0x10000
const GROTTO_EVERY: int = 256
const DEEP: String = "ruins_steps" ## In [member Gen5Field.memory].
const RUINS_ROW: int = 4

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func step() -> bool: ## Whether a script or a battle began.
	var memory: Dictionary = _field.memory
	memory["steps"] = (int(memory.get("steps", 0)) + 1) % (TOTAL_MOST + 1)
	_field.put({"kind": "step"})
	Gen5Counts.tally(_field, Gen5Counts.Id.STEPS)
	if _field.encounters.phenomenon.step():
		return true
	_befriend()
	if _echo():
		return true
	_field.daycare.step()
	_warm_eggs()
	if _field.daycare.hatching() >= 0:
		_field.run_script(EGG)
		return true
	if _repel():
		return true
	if _field.family == Gen5Layout.SECOND and int(memory.steps) % GROTTO_EVERY == 0:
		_field.grottoes.pass_steps()
	return false


func enter_zone() -> void: ## Only the steps under the sea count, from the way in.
	if _field.zone not in Gen5FieldUses.RUINS:
		_field.memory.erase(DEEP)


func in_ruins() -> int:
	return int(_field.memory.get(DEEP, 0))


func _echo() -> bool: ## `CheckAbyssalRuinsStepEvent`: sounds from afar, until the sea washes the player out.
	if _field.zone not in Gen5FieldUses.RUINS:
		return false
	var steps: int = in_ruins()
	_field.memory[DEEP] = steps + 1
	var rows: PackedByteArray = Gen5Tables.of(_field.files, &"ruins_steps")
	for at: int in range(0, rows.size(), RUINS_ROW):
		var last: bool = at + RUINS_ROW == rows.size()
		if steps == rows.decode_u16(at) or last and steps > rows.decode_u16(at):
			_field.run_script(rows.decode_u16(at + 2))
			return true
	return false


func _befriend() -> void:
	var memory: Dictionary = _field.memory
	memory["friendship_steps"] = (int(memory.get("friendship_steps", 0)) + 1) % FRIENDSHIP_EVERY
	if int(memory.friendship_steps) != 0:
		return
	for mon: Dictionary in _field.state.party:
		var before: int = int(mon.friendship)
		Gen5Mon.adjust_friendship(_field.data, mon, Gen5Mon.Friendship.WALK_CYCLE, _field.header.label, _field.state.random)
		mon.friendship = mini(before + _field.powers.friendship(int(mon.friendship) - before), Gen5Mon.MAX_FRIENDSHIP)


func _warm_eggs() -> void: ## `GameData_UpdateEggCycles`: an egg's friendship is what it still waits for.
	var warmth: int = int(_field.memory.get("egg_warmth", 0)) + _field.powers.share(Gen5PassPowers.Effect.HATCH, WARMTH)
	_field.memory["egg_warmth"] = warmth if warmth <= CYCLE else 0
	if warmth <= CYCLE:
		return
	var party: Array[Dictionary] = _field.state.party
	var hot: bool = party.any(func(mon: Dictionary) -> bool: return not mon.egg and int(mon.ability) in [Gen5Names.Ability.MAGMA_ARMOR, Gen5Names.Ability.FLAME_BODY])
	for mon: Dictionary in party:
		if mon.egg:
			mon.friendship = maxi(int(mon.friendship) - (2 if hot else 1), 0)


func _repel() -> bool:
	var left: int = int(_field.memory.get("repel", 0))
	if left == 0:
		return false
	_field.memory["repel"] = left - 1
	if left > 1:
		return false
	var next: int = NdsMods.renewal(_field.state, _field.data, Gen4BagRules.REPELS)
	if next != 0:
		_field.run_task(_renew.bind(next))
		return true
	var another: bool = _field.family == Gen5Layout.SECOND and _field.encounters.has_repel()
	_field.run_script(REPEL_AGAIN if another else REPEL_ENDS)
	return true


func _renew(item: int) -> void: ## A mod's offer, in place of the cartridge's line.
	await _field.ask({"kind": "say", "window": "system", "text": NdsMods.RENEW % _field.data.item_name(item)})
	var yes: bool = int(await _field.ask({"kind": "yes_no"})) == 0
	_field.put({"kind": "close_window"})
	if yes:
		_field.memory["repel_item"] = item
		_field.encounters.use_repel_again()
