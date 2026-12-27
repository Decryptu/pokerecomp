class_name Gen5FieldStrides
extends RefCounted
## What counts the player's steps (`CheckPerStepEvents`): phenomena, friendship, the voices of the Abyssal Ruins, eggs, repels and Hidden Grottoes.

const TOTAL_MOST: int = 9999
const FRIENDSHIP_EVERY: int = 128
const EGG: int = 0x8CA
const REPEL_ENDS: int = 0x2792
const REPEL_AGAIN: int = 0x27A0
const GROTTO_EVERY: int = 256
const RUINS: Array[int] = [245, 246, 247, 248] ## Inside.
const VOICES: Dictionary[int, int] = {0: 0x28E7, 100: 0x28E8, 300: 0x28E9, 450: 0x28EA, 500: 0x28EB}
const RUINS_MOST: int = 500 ## Steps, after which the last one is heard at each.
const RUINS_KEY: String = "ruins_steps"

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func step() -> bool: ## Whether a script or a battle began.
	var memory: Dictionary = _field.memory
	memory["steps"] = (int(memory.get("steps", 0)) + 1) % (TOTAL_MOST + 1)
	_field.put({"kind": "step"})
	if _field.encounters.phenomenon.step():
		return true
	_befriend()
	if _hear_ruins():
		return true
	if _field.daycare.step() or _field.daycare.hatching() >= 0:
		_field.run_script(EGG)
		return true
	if _repel():
		return true
	if _field.family == Gen5Layout.SECOND and int(memory.steps) % GROTTO_EVERY == 0:
		_field.grottoes.pass_steps()
	return false


func enter_zone() -> void:
	if _field.zone not in RUINS:
		_field.memory.erase(RUINS_KEY)


func ruins_steps() -> int:
	return _field.memory.get(RUINS_KEY, 0)


func _hear_ruins() -> bool: ## `UpdateAbyssalRuinsSteps`
	if _field.zone not in RUINS:
		return false
	var steps: int = ruins_steps()
	_field.memory[RUINS_KEY] = steps + 1
	if voice(steps) != 0:
		_field.run_script(voice(steps))
	return voice(steps) != 0


static func voice(steps: int) -> int: ## The script of the one heard after that many, or 0.
	return VOICES.get(mini(steps, RUINS_MOST), 0)


func _befriend() -> void:
	var memory: Dictionary = _field.memory
	memory["friendship_steps"] = (int(memory.get("friendship_steps", 0)) + 1) % FRIENDSHIP_EVERY
	if int(memory.friendship_steps) != 0:
		return
	for mon: Dictionary in _field.state.party:
		var before: int = int(mon.friendship)
		Gen5Mon.adjust_friendship(_field.data, mon, Gen5Mon.Friendship.WALK_CYCLE, _field.header.label, _field.state.random)
		mon.friendship = mini(before + _field.powers.friendship(int(mon.friendship) - before), Gen5Mon.MAX_FRIENDSHIP)


func _repel() -> bool:
	var left: int = int(_field.memory.get("repel", 0))
	if left == 0:
		return false
	_field.memory["repel"] = left - 1
	if left > 1:
		return false
	var another: bool = _field.family == Gen5Layout.SECOND and _field.encounters.has_repel()
	_field.run_script(REPEL_AGAIN if another else REPEL_ENDS)
	return true
