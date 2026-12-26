class_name Gen4BattleAiChoice
extends Gen4BattleAiCommands

## What a trainer does with a turn besides attacking: switch out or use an item
## (`TrainerAI_PickCommand`, `TrainerAI_ShouldSwitch`, `TrainerAI_ShouldUseItem`).

const ANY_SLOT: int = 6 ## `aiSwitchedPartySlot` when it is left to [method _ai_next_slot].
const ABSORBERS: Dictionary[int, int] = {TYPE_FIRE: ABILITY_FLASH_FIRE, TYPE_WATER: ABILITY_WATER_ABSORB, TYPE_ELECTRIC: ABILITY_VOLT_ABSORB}
const AI_CURES: Array = [ ## What an item heals, the ailments it answers to and its bit in `usedItemCondition`.
	[&"heal_sleep", MON_CONDITION_SLEEP, 5], [&"heal_poison", MON_CONDITION_ANY_POISON, 4], [&"heal_burn", MON_CONDITION_BURN, 3],
	[&"heal_freeze", MON_CONDITION_FREEZE, 2], [&"heal_paralysis", MON_CONDITION_PARALYSIS, 1],
]
const RAISES: Array = [
	[&"attack_stages", BATTLE_STAT_ATTACK], [&"defense_stages", BATTLE_STAT_DEFENSE], [&"sp_attack_stages", BATTLE_STAT_SP_ATTACK], [&"sp_defense_stages", BATTLE_STAT_SP_DEFENSE],
	[&"speed_stages", BATTLE_STAT_SPEED], [&"accuracy_stages", BATTLE_STAT_ACCURACY],
]

var used_items: Array[Dictionary] = [{}, {}] ## The item each side's trainers are about to use: item, kind and condition.


func _ai_pick_command(battler: int) -> int: ## `PLAYER_INPUT_*`.
	if battle_type & BATTLE_TYPE_TRAINER == 0 and _side(battler) != 0:
		return PLAYER_INPUT_FIGHT
	if _ai_should_switch(battler):
		if mons[battler].ai_slot == ANY_SLOT:
			mons[battler].ai_slot = _ai_next_slot(battler)
		return PLAYER_INPUT_PARTY
	return PLAYER_INPUT_ITEM if _ai_should_use_item(battler) else PLAYER_INPUT_FIGHT


func _ai_bench(battler: int) -> Array[int]: ## Slots a trainer may still call on.
	var out: Array[int] = []
	var partner: int = battler if battle_type & (BATTLE_TYPE_TAG | BATTLE_TYPE_2VS2) != 0 else _partner(battler)
	var party: Array = _party(battler)
	for slot: int in party.size():
		if _is_mon(party[slot]) and int(party[slot]["hp"]) != 0 \
				and slot not in [mons[battler].party_slot, mons[partner].party_slot, mons[battler].ai_slot, mons[partner].ai_slot]:
			out.append(slot)
	return out


func _ai_should_switch(battler: int) -> bool:
	var who: Gen4Battler = mons[battler]
	if who.volatile & VOLATILE_CONDITION_TRAPPED != 0 or who.effects & MOVE_EFFECT_INGRAIN != 0 \
			or _count_ability(COUNT_ALL_BATTLERS_THEIR_SIDE, battler, ABILITY_SHADOW_TAG) != 0 or _count_ability(COUNT_ALL_BATTLERS_THEIR_SIDE, battler, ABILITY_ARENA_TRAP) != 0 \
			or _count_ability(COUNT_ALL_BATTLERS_EXCEPT_ME, battler, ABILITY_MAGNET_PULL) != 0 and _has_type(battler, TYPE_STEEL):
		return false
	var bench: Array[int] = _ai_bench(battler)
	if bench.is_empty():
		return false
	if who.effects & MOVE_EFFECT_PERISH_SONG != 0 and who.fx.perish_song_turns == 0:
		who.ai_slot = ANY_SLOT
		return true
	if _ai_faces_wonder_guard(battler) or _ai_does_nothing(battler, bench) or _ai_has_absorber(battler, bench) or _ai_sleeps_it_off(battler, bench):
		return true
	if _ai_has_strong_type(battler, false) or _ai_is_boosted(who):
		return false
	return _ai_has_answer(battler, bench, MOVE_STATUS_INEFFECTIVE, 2) or _ai_has_answer(battler, bench, MOVE_STATUS_NOT_VERY_EFFECTIVE, 3)


func _ai_mon_effectiveness(mon: Dictionary, move: int, foe: int) -> int:
	return _effectiveness(move, _party_move_type(mon, move), Gen4Mon.ability(data, mon), _ability(foe), _item_effect(foe), _type_of(foe, 0), _type_of(foe, 1))


func _ai_faces_wonder_guard(battler: int) -> bool: ## `AI_CannotDamageWonderGuard`.
	var foe: int = battler ^ 1
	if battle_type & BATTLE_TYPE_DOUBLES != 0 or mons[foe].ability != ABILITY_WONDER_GUARD:
		return false
	for move: int in mons[battler].moves:
		if move != 0 and _ai_effectiveness(battler, foe, move) & MOVE_STATUS_SUPER_EFFECTIVE != 0:
			return false
	var party: Array = _party(battler)
	for slot: int in party.size():
		if slot == mons[battler].party_slot or not _is_mon(party[slot]) or int(party[slot]["hp"]) == 0:
			continue
		for move: Variant in party[slot]["moves"]:
			if int(move) != 0 and _ai_mon_effectiveness(party[slot], int(move), foe) & MOVE_STATUS_SUPER_EFFECTIVE != 0 and _next() % 3 < 2:
				mons[battler].ai_slot = slot
				return true
	return false


func _ai_does_nothing(battler: int, bench: Array[int]) -> bool: ## `AI_OnlyIneffectiveMoves`.
	var foes: Array[int] = [0, 2 if battle_type & BATTLE_TYPE_DOUBLES != 0 else 0]
	var attacks: int = 0
	for move: int in mons[battler].moves:
		if move == 0 or _move(move).power == 0:
			continue
		attacks += 1
		for foe: int in foes:
			if mons[foe].hp == 0 or _ai_effectiveness(battler, foe, move) & MOVE_STATUS_INEFFECTIVE == 0:
				return false
	if attacks < 2:
		return false
	return _ai_calls_attacker(battler, bench, foes, true) or _ai_calls_attacker(battler, bench, foes, false)


func _ai_calls_attacker(battler: int, bench: Array[int], foes: Array[int], strong: bool) -> bool: ## First whoever hits hard, then whoever hits at all.
	for slot: int in bench:
		var mon: Dictionary = _party_mon(battler, slot)
		for move: Variant in mon["moves"]:
			if int(move) == 0 or _move(int(move)).power == 0:
				continue
			for foe: int in foes:
				var status: int = _ai_mon_effectiveness(mon, int(move), foe) if mons[foe].hp != 0 else 0
				if status & MOVE_STATUS_SUPER_EFFECTIVE != 0 and _next() % 3 < 2 if strong else status == 0 and _next() % 2 == 0:
					mons[battler].ai_slot = slot
					return true
	return false


func _ai_has_strong_type(battler: int, surely: bool) -> bool: ## `AI_HasSuperEffectiveMove`.
	var foes: Array[int] = [battler ^ 1]
	if battle_type & BATTLE_TYPE_DOUBLES != 0:
		foes.append(battler ^ 3)
	for foe: int in foes:
		if switching_mask & 1 << foe != 0:
			continue
		for move: int in mons[battler].moves:
			if move != 0 and _ai_effectiveness(battler, foe, move) & MOVE_STATUS_SUPER_EFFECTIVE != 0 and (surely or _next() % 10 != 0):
				return true
	return false


func _ai_has_absorber(battler: int, bench: Array[int]) -> bool: ## `AI_HasAbsorbAbilityInParty`.
	if _ai_has_strong_type(battler, true) and _next() % 3 != 0:
		return false
	var hit: Gen4BattleMove = _move(mons[battler].move_hit)
	if mons[battler].move_hit == 0 or hit.power == 0 or not ABSORBERS.has(hit.type) or _ability(battler) == ABSORBERS[hit.type]:
		return false
	for slot: int in bench:
		if Gen4Mon.ability(data, _party_mon(battler, slot)) == ABSORBERS[hit.type] and _next() & 1 != 0:
			mons[battler].ai_slot = slot
			return true
	return false


func _ai_has_answer(battler: int, bench: Array[int], resists: int, odds: int) -> bool: ## `AI_HasPartyMemberWithSuperEffectiveMove`.
	var who: Gen4Battler = mons[battler]
	if who.move_hit == 0 or who.move_hit_by == BATTLER_NONE or _move(who.move_hit).power == 0:
		return false
	var foe: int = who.move_hit_by
	for slot: int in bench:
		var mon: Dictionary = _party_mon(battler, slot)
		var types: Array = Gen4Mon.types(data, mon)
		var taken: int = _effectiveness(who.move_hit, _variable_type(foe, who.move_hit), _ability(foe), Gen4Mon.ability(data, mon), _hold_effect_of(int(mon["item"])).x, int(types[0]), int(types[1]))
		if taken & resists == 0:
			continue
		for move: Variant in mon["moves"]:
			if int(move) != 0 and _ai_mon_effectiveness(mon, int(move), foe) & MOVE_STATUS_SUPER_EFFECTIVE != 0 and _next() % odds == 0:
				who.ai_slot = slot
				return true
	return false


func _ai_sleeps_it_off(battler: int, bench: Array[int]) -> bool: ## `AI_IsAsleepWithNaturalCure`.
	var who: Gen4Battler = mons[battler]
	if who.status & MON_CONDITION_SLEEP == 0 or _ability(battler) != ABILITY_NATURAL_CURE or who.hp < who.max_hp() / 2:
		return false
	if who.move_hit == 0 and _next() & 1 != 0 or _move(who.move_hit).power == 0 and _next() & 1 != 0:
		who.ai_slot = ANY_SLOT
		return true
	if _ai_has_answer(battler, bench, MOVE_STATUS_INEFFECTIVE, 1) or _ai_has_answer(battler, bench, MOVE_STATUS_NOT_VERY_EFFECTIVE, 1):
		return true
	if _next() & 1 != 0:
		who.ai_slot = ANY_SLOT
		return true
	return false


func _ai_is_boosted(who: Gen4Battler) -> bool: ## `AI_IsHeavilyStatBoosted`.
	var raises: int = 0
	for stage: int in who.stages:
		raises += maxi(0, stage - NEUTRAL)
	return raises >= 4


func _ai_should_use_item(battler: int) -> bool:
	var side: int = battler >> 1
	used_items[side] = {"item": 0, "kind": 0, "condition": 0}
	if battle_type & BATTLE_TYPE_TRAINER_WITH_AI_PARTNER == BATTLE_TYPE_TRAINER_WITH_AI_PARTNER and battler == 2 or mons[battler].effects & MOVE_EFFECT_EMBARGO != 0:
		return false
	var alive: int = _party(battler).reduce(func(sum: int, mon: Dictionary) -> int: return sum + int(_is_mon(mon) and int(mon["hp"]) != 0), 0)
	var found: bool = false
	for place: int in 4:
		var item: int = trainer_items[side][place]
		if item == 0 or place != 0 and alive > int(trainer_item_counts[side]) - place + 1:
			continue
		found = _ai_item_helps(battler, item, used_items[side]) or found
		if found:
			used_items[side]["item"] = item
			trainer_items[side][place] = 0
	return found


func _ai_item_helps(battler: int, item: int, use: Dictionary) -> bool:
	var who: Gen4Battler = mons[battler]
	var params: Dictionary = Gen4MonItems.params(data, item)
	if params.is_empty():
		return false
	if item == ITEM_FULL_RESTORE:
		return _ai_use(use, ITEM_AI_CATEGORY_FULL_RESTORE, who.hp != 0 and who.hp < who.max_hp() / 4)
	if bool(params[&"hp_restore"]):
		var heals: int = int(params[&"hp_restored"])
		return _ai_use(use, ITEM_AI_CATEGORY_RECOVER_HP, heals != 0 and who.hp != 0 and (who.hp < who.max_hp() / 4 or who.max_hp() - who.hp > heals))
	for row: Array in AI_CURES:
		if bool(params[row[0]]):
			return _ai_use(use, ITEM_AI_CATEGORY_RECOVER_STATUS, who.status & int(row[1]) != 0, int(use["condition"]) | 1 << int(row[2]))
	if bool(params[&"heal_confusion"]):
		return _ai_use(use, ITEM_AI_CATEGORY_RECOVER_STATUS, who.volatile & VOLATILE_CONDITION_CONFUSION != 0, int(use["condition"]) | 1)
	if who.fx.fake_out_turn < total_turns:
		return false
	for row: Array in RAISES:
		if int(params[row[0]]) != 0:
			return _ai_use(use, ITEM_AI_CATEGORY_STAT_BOOSTER, true, row[1])
	return _ai_use(use, ITEM_AI_CATEGORY_GUARD_SPEC, bool(params[&"guard_spec"]) and sides[1].mask & SIDE_CONDITION_MIST == 0)


static func _ai_use(use: Dictionary, kind: int, helps: bool, condition: int = -1) -> bool:
	if helps:
		use["kind"] = kind
		use["condition"] = int(use["condition"]) if condition < 0 else condition
	return helps
