class_name Gen4FieldSteps
extends RefCounted
## What counts the player's steps (`Field_ProcessStep`): poison, eggs, repels, friendship and the rest.

const POISON_EVERY: int = 4
const FRIENDSHIP_EVERY: int = 128
const AMITY_MOST: int = 10000
const SAFARI_STEPS: int = 500
const SEEKER_FULL: int = 100
const RADAR_FULL: int = 50
const FAINTED: int = 2003 ## Scripts: common 3, for poison.
const POISONS: int = 0x88 ## Poison, and bad poison, in a status.
const SAFARI_SCRIPTS: Array[int] = [8801, 8802]
const GOLD_SAFARI_SCRIPT: int = 8803
const SEEKER: int = 443
const RADAR: int = 431

var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func count() -> bool: ## Whether a script began.
	var memory: Dictionary = _field.memory
	memory["steps"] = int(memory.get("steps", 0)) + 1
	_field.put({"kind": "step"})
	Gen4FieldDeeds.did(_field.state, _field.family, Gen4FieldDeeds.Deed.STEP)
	_field.rings.walked()
	if _poison() or _safari():
		return true
	if _field.daycare.step():
		Gen4FieldDeeds.did(_field.state, _field.family, Gen4FieldDeeds.Deed.HATCHED)
		Gen4FieldDeeds.scored(_field.state, _field.family, Gen4FieldDeeds.Event.HATCHED)
		_field.run_script(2021 if _field.is_heartgold() else 2031)
		return true
	_charge()
	_field.rings.on_step()
	if _repel():
		return true
	_befriend()
	_field.follower.calm()
	return false


func _poison() -> bool: ## `Pokemon_DoPoisonDamage`: at the last point it lets go (`Pokemon_TrySurvivePoison`).
	var steps: int = (int(_field.memory.get("poison_steps", 0)) + 1) % POISON_EVERY
	_field.memory["poison_steps"] = steps
	if steps != 0:
		return false
	var hurt: bool = false
	var spent: bool = false
	for mon: Dictionary in _field.state.party:
		if mon.egg or int(mon.hp) == 0 or int(mon.status) & POISONS == 0:
			continue
		hurt = true
		mon.hp = maxi(int(mon.hp) - 1, 1)
		if int(mon.hp) == 1:
			spent = true
			Gen4Mon.adjust_friendship(_field.data, mon, Gen4Mon.Friendship.SURVIVED_POISON, _field.header.label, _field.state.random)
	if hurt:
		_field.put({"kind": "poison"})
	if spent:
		_field.run_script(FAINTED)
	return spent


func survive(slot: int) -> bool: ## `Pokemon_TrySurvivePoison`
	var mon: Dictionary = _field.state.party[slot]
	if int(mon.status) & POISONS == 0 or int(mon.hp) != 1:
		return false
	mon.status = 0
	return true


func _safari() -> bool:
	if not _field.state.flag(Gen4FieldFlags.SAFARI):
		return false
	var memory: Dictionary = _field.memory
	if int(memory.get("safari_balls", 0)) == 0:
		_field.run_script(GOLD_SAFARI_SCRIPT if _field.is_heartgold() else SAFARI_SCRIPTS[1])
		return true
	if _field.is_heartgold():
		return false
	memory["safari_steps"] = int(memory.get("safari_steps", 0)) + 1
	if int(memory.safari_steps) >= SAFARI_STEPS:
		_field.run_script(SAFARI_SCRIPTS[0])
		return true
	return false


func _charge() -> void: ## `VsSeeker_UpdateStepCount`, `RadarChargeStep`
	var state: Gen4State = _field.state
	if _field.is_heartgold():
		return
	_calm_down()
	if Gen4Bag.count(_field.data, state, SEEKER) > 0:
		var charge: int = state.variable(Gen4FieldFlags.VAR_VS_SEEKER_CHARGE)
		state.set_variable(Gen4FieldFlags.VAR_VS_SEEKER_CHARGE, mini(charge + 1, SEEKER_FULL))
	if Gen4Bag.count(_field.data, state, RADAR) > 0:
		_field.memory["radar_charge"] = mini(int(_field.memory.get("radar_charge", 0)) + 1, RADAR_FULL)


func _calm_down() -> void: ## A hundred steps after the Vs. Seeker, whoever turns on the spot stops.
	var state: Gen4State = _field.state
	if not state.flag(Gen4FieldFlags.VS_SEEKER_USED):
		return
	var steps: int = state.variable(Gen4FieldFlags.VAR_VS_SEEKER_STEPS) + 1
	if steps >= SEEKER_FULL:
		steps = 0
		state.set_flag(Gen4FieldFlags.VS_SEEKER_USED, false)
		for who: Gen4Object in _field.crowd.list:
			if who.movement == Gen4FieldSeeker.SPINS:
				_field.crowd.set_movement(who, Gen4FieldSeeker.LOOKS_AROUND)
	state.set_variable(Gen4FieldFlags.VAR_VS_SEEKER_STEPS, steps)


func _repel() -> bool: ## `Field_UpdateRepel`
	var left: int = int(_field.memory.get("repel", 0))
	if left == 0:
		return false
	_field.memory["repel"] = left - 1
	if left > 1:
		return false
	var next: int = _renewal()
	if next != 0:
		_field.run_task(_renew.bind(next))
	else:
		_field.run_script(2022 if _field.is_heartgold() else 2032)
	return true


func _renewal() -> int: ## [method Gen2ModHost.register_repel_renewal]'s offer, in place of the cartridge's line.
	var held: Dictionary = _field.state.item_counts()
	var repels: Dictionary = {}
	for item: int in Gen4BagRules.REPELS:
		if held.has(item):
			repels[item] = int(_field.data.item(item).get("hold_effect_parameter", 0))
	return Gen2ModHost.instance().repel_renewal_item(held, repels) if not repels.is_empty() and Gen2ModHost.instance() != null else 0


func _renew(item: int) -> void:
	await _field.ask({"kind": "say", "text": "REPEL's effect wore off.\nUse another %s?" % _field.data.item_name(item)})
	var yes: bool = int(await _field.ask({"kind": "yes_no"})) == 1
	_field.put({"kind": "close_box"})
	if yes:
		_field.sound(Gen4BagRules.use_here(_field.data, _field.state, item)["sound"])
		Gen4Bag.remove(_field.data, _field.state, item)


func _befriend() -> void: ## `Field_UpdateFriendship`, and the park where Pokémon are let out.
	var state: Gen4State = _field.state
	var id: int = Gen4FieldFlags.VAR_FRIENDSHIP_STEPS[_field.family]
	var steps: int = state.variable(id) + 1
	if steps >= FRIENDSHIP_EVERY:
		steps = 0
		for mon: Dictionary in state.party:
			if not mon.egg:
				Gen4Mon.adjust_friendship(_field.data, mon, Gen4Mon.Friendship.WALK_CYCLE, _field.header.label, state.random)
	state.set_variable(id, steps)
	if not _field.is_heartgold():
		state.set_variable(Gen4FieldFlags.VAR_AMITY_STEPS, mini(state.variable(Gen4FieldFlags.VAR_AMITY_STEPS) + 1, AMITY_MOST))
