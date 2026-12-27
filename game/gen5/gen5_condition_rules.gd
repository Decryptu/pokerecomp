class_name Gen5ConditionRules
extends Gen5BattleIds

## What the conditions of a Pokémon do of themselves: at a turn's end, when they run out, and to the
## questions the engine asks (`handler_condition_effects.c`).

const PASSED: Array[int] = [ ## By a Baton Pass.
	CONFUSION, HEAL_BLOCK, GASTRO_ACID, LEECH_SEED, EMBARGO, PERISH_SONG, INGRAIN, MEAN_LOOK, LOCK_ON, MAGNET_RISE, CURSE, TELEKINESIS, AQUA_RING,
]
const BIND_EFFECTS: Dictionary = {
	Move.BIND: 0x276, Move.WRAP: 0x277, Move.FIRE_SPIN: 0x278, Move.MAGMA_STORM: 0x279, Move.CLAMP: 0x27A, Move.WHIRLPOOL: 0x27B, Move.SAND_TOMB: 0x27C,
}
const EFFECT_LEECH_SEED: int = 0x275


static func is_passed(condition: int) -> bool:
	return condition in PASSED


static func check_type(target: Gen5Battler, event: Gen5BattleEvent) -> void:
	if target.has(FORESIGHT) and target.condition_param(FORESIGHT) == event.defender_type:
		if Gen5Condition.flag_of(target.conditions[FORESIGHT]):
			event.claim(&"force_normal")
		else:
			event.claim(&"ignored")
	if event.type == Type.GROUND and (target.has(INGRAIN) or target.has(SMACK_DOWN)):
		event.claim(&"ignored")


static func check_floating(mon: Gen5Battler, event: Gen5BattleEvent) -> void:
	if mon.has(INGRAIN) or mon.has(SMACK_DOWN):
		event.fail = 1
	if mon.has(TELEKINESIS) or mon.has(MAGNET_RISE):
		event.claim(&"flag")


static func is_trapped(mon: Gen5Battler) -> bool:
	return mon.has(MEAN_LOOK) or mon.has(BIND)


static func end_turn(b: Gen5Battle, mon: Gen5Battler, condition: int) -> void: ## One that goes on.
	var damage: int = mon.residual_damage(condition)
	if damage != 0:
		b.condition_damage(mon, condition, damage)
	match condition:
		PERISH_SONG:
			var left: int = Gen5Condition.turns_of(mon.conditions[PERISH_SONG]) - mon.counts[PERISH_SONG]
			if left > 0 and not mon.is_fainted():
				_count_down(b, mon, left)
		LEECH_SEED:
			_leech(b, mon)
		INGRAIN:
			if not mon.is_full():
				b.drain(mon.id, NOBODY, mon.part_of_hp(16), [b.SET, 0x2E3, mon.id])
		AQUA_RING:
			if not mon.is_full() and not mon.is_fainted():
				b.drain(mon.id, NOBODY, mon.part_of_hp(16), [b.SET, 0x25C, mon.id])
		BIND:
			_squeeze(b, mon)
		ENCORE:
			if mon.pp_of_move(mon.condition_param(ENCORE)) == 0:
				b.cure([mon.id], ENCORE)


static func _count_down(b: Gen5Battle, mon: Gen5Battler, left: int) -> void:
	b.announce([b.SET, 0x35C, mon.id, left])


static func _leech(b: Gen5Battle, mon: Gen5Battler) -> void:
	var place: int = Gen5Condition.param_of(mon.conditions[LEECH_SEED])
	var source: int = b.places[place]
	if source == NOBODY:
		return
	var amount: int = mini(mon.part_of_hp(8), mon.hp)
	b.hurt(mon.id, amount, [b.SET, 0x262, mon.id], NOBODY, [EFFECT_LEECH_SEED, place, b.place_held(mon.id)])
	if b.went_well():
		b.drain(source, mon.id, amount)


static func _squeeze(b: Gen5Battle, mon: Gen5Battler) -> void:
	if mon.is_fainted():
		return
	var value: int = mon.conditions[BIND]
	var move: int = Gen5Condition.param_of(value)
	var effect: Array = [BIND_EFFECTS[move], b.place_held(mon.id), NOWHERE] if BIND_EFFECTS.has(move) else []
	b.hurt(mon.id, mon.part_of_hp(8 if Gen5Condition.flag_of(value) else 16), [b.SET, 0x174, mon.id, move], NOBODY, effect)


static func ended(b: Gen5Battle, mon: Gen5Battler, condition: int, was: int) -> void: ## One that has just run out.
	var text: Array = b.cured_text(condition, was, mon.id, 0)
	if not text.is_empty():
		b.announce(text)
	match condition:
		YAWN:
			var turns: int = b.between(2, 4)
			if mon.status() == 0:
				b.afflict(NOBODY, mon.id, SLEEP, Gen5Condition.turns(turns), {"shows": true})
		PERISH_SONG:
			_count_down(b, mon, 0)
			b.faint_now(mon.id)
		EMBARGO:
			b.check_item(mon.id, b.REACT_ANY)
		HEAL_BLOCK:
			b.check_item(mon.id, b.REACT_HP)
