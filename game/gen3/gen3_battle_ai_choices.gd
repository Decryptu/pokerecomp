class_name Gen3BattleAiChoices
extends Gen3BattleAi # What a battler no player holds does with its turn: switch, use an item or pick a move, and who it sends in.

const AI_SCRIPT_CHECK_BAD_MOVE: int = 1
const AI_SCRIPT_TRY_TO_FAINT: int = 2
const AI_SCRIPT_CHECK_VIABILITY: int = 4
const AI_SCRIPT_DOUBLE_BATTLE: int = 0x80
const AI_SCRIPT_ROAMING: int = 0x20000000
const AI_SCRIPT_SAFARI: int = 0x40000000
const AI_SCRIPT_FIRST_BATTLE: int = 0x80000000
const AI_ALL_CHECKS: int = AI_SCRIPT_CHECK_BAD_MOVE | AI_SCRIPT_TRY_TO_FAINT | AI_SCRIPT_CHECK_VIABILITY
const AI_THINKERS: int = Type.TRAINER | Type.FIRST_BATTLE | Type.SAFARI | Type.ROAMER # A wild Pokémon's own move is drawn at random.
const NO_TRAINER_ITEMS: int = Type.LINK | Type.SAFARI | FRONTIER | Type.EREADER_TRAINER | Type.SECRET_BASE | Type.TRAINER_TOWER | Type.INGAME_PARTNER
const AI_ITEM_FULL_RESTORE: int = 1
const AI_ITEM_HEAL_HP: int = 2
const AI_ITEM_CURE_CONDITION: int = 3
const AI_ITEM_X_STAT: int = 4
const AI_ITEM_GUARD_SPEC: int = 5
const AI_ITEM_NOT_RECOGNIZABLE: int = 6
const ITEM_HEAL_AT: int = 6 # Where an effect that raises no EVs keeps the HP it restores.
const X_ITEM_BITS: Array = [[0, 0x0F, 0x01], [1, 0xF0, 0x02], [1, 0x0F, 0x04], [2, 0x0F, 0x08], [2, 0xF0, 0x20], [0, 0x30, 0x80]] # `[byte, mask, AI_itemFlags]`.
const ABSORBERS: Dictionary = {TYPE_FIRE: ABILITY_FLASH_FIRE, TYPE_WATER: ABILITY_WATER_ABSORB, TYPE_ELECTRIC: ABILITY_VOLT_ABSORB}
const MANY_RAISED_STAGES: int = 3


func _load_trainer_items() -> void: # `BattleAI_HandleItemUseBeforeAISetup`.
	trainer_items.clear()
	if _is(Type.TRAINER) and type_flags & NO_TRAINER_ITEMS == 0 and trainer_a != Gen3TrainerBattle.TRAINER_SECRET_BASE:
		for item: Variant in data.trainer_party(trainer_a).get("items", []):
			if int(item) != 0:
				trainer_items.append(int(item))


func _ai_flags() -> int:
	var out: int = 0
	if _is(Type.SAFARI):
		out = AI_SCRIPT_SAFARI
	elif _is(Type.ROAMER):
		out = AI_SCRIPT_ROAMING
	elif _is(Type.FIRST_BATTLE) and engine != &"firered":
		out = AI_SCRIPT_FIRST_BATTLE
	elif facility_ai >= 0:
		out = facility_ai
	elif type_flags & (Type.EREADER_TRAINER | FRONTIER | Type.TRAINER_TOWER | Type.SECRET_BASE) != 0 and engine != &"ruby":
		out = AI_ALL_CHECKS
	elif _is(Type.WILD_SCRIPTED):
		out = AI_SCRIPT_CHECK_BAD_MOVE
	elif _is(Type.LEGENDARY_FRLG):
		out = AI_ALL_CHECKS
	else:
		out = int(data.trainer_party(trainer_a).get("ai_flags", 0))
		out |= int(data.trainer_party(trainer_b).get("ai_flags", 0)) if _is(Type.TWO_OPPONENTS) else 0
	return out | AI_SCRIPT_DOUBLE_BATTLE if _is_double() and engine == &"emerald" else out


func _ai_sets_up() -> int: # `BattleAI_SetupAIData`; the scripts to run.
	ai_state = 0
	ai_result = 0
	ai_stack.clear()
	ai_user = active
	var unusable: int = _unusable_moves(active)
	for slot: int in 4:
		ai_scores[slot] = AI_NEUTRAL_SCORE if ai_moves & ~unusable & 1 << slot != 0 else 0
		ai_rolls[slot] = 100 - _next() % 16
	target = active ^ 1
	if _is_double():
		target = (_next() & 2) + (_side(active) ^ 1)
		if _gone(target):
			target ^= 2
	return _ai_flags()


func _ai_remembers() -> void: # `RecordLastUsedMoveByTarget`.
	var seen: Array[int] = mons[target if engine == &"emerald" else target >> 1].known_moves
	for slot: int in 4 if engine == &"emerald" else 8:
		if engine == &"emerald" and seen[slot] == mons[target].last_move:
			return
		if seen[slot] == 0:
			seen[slot] = mons[target].last_move
			return


func _ai_best_slot() -> int:
	var best: Array[int] = [0]
	for slot: int in range(1, 4):
		if mons[ai_user].moves[slot] == 0 or ai_scores[slot] < ai_scores[best[0]]:
			continue
		if ai_scores[slot] > ai_scores[best[0]]:
			best.assign([] if engine == &"emerald" else [slot]) # Ruby and FireRed list a new best move twice.
		best.append(slot)
	return best[_next() % best.size()]


func _ai_action() -> int: # What the scripts made of it: flee, watch or fight.
	if ai_state & AI_FLEE != 0:
		return B_ACTION_RUN
	return B_ACTION_SAFARI_WATCH_CAREFULLY if ai_state & AI_WATCH != 0 else B_ACTION_USE_MOVE


func _ai_picks_move() -> Array[int]: # `BattleAI_ChooseMoveOrAction` for the active battler: `[action, slot]`, the target in [member target].
	var before: int = current_move
	var out: Array[int] = [B_ACTION_USE_MOVE, 0]
	var flags: int = _ai_sets_up()
	if _is_double() and engine == &"emerald":
		out = _ai_picks_target()
	else:
		_ai_remembers()
		_ai_scores_moves(flags)
		out[0] = _ai_action()
		if out[0] == B_ACTION_USE_MOVE:
			out[1] = _ai_best_slot()
	current_move = before
	return out


func _ai_picks_target() -> Array[int]: # `ChooseMoveOrAction_Doubles`: scores its moves against every other battler; its partner only for a move worth it.
	var choices: Array = []
	var points: Array[int] = []
	for battler: int in BATTLERS:
		choices.append([B_ACTION_USE_MOVE, 0])
		points.append(-1)
		if battler == active or mons[battler].hp == 0:
			continue
		var flags: int = _ai_sets_up()
		target = battler
		if _side(battler) != _side(active):
			_ai_remembers()
		_ai_scores_moves(flags)
		choices[battler][0] = _ai_action()
		if choices[battler][0] == B_ACTION_USE_MOVE:
			choices[battler][1] = _ai_best_slot()
			points[battler] = ai_scores[choices[battler][1]]
			if battler == active ^ 2 and points[battler] < AI_NEUTRAL_SCORE:
				points[battler] = -1
	var best: Array[int] = []
	for battler: int in BATTLERS:
		if points[battler] == points.max():
			best.append(battler)
	target = best[_next() % best.size()]
	var out: Array[int] = [choices[target][0], choices[target][1]]
	return out


func _choose_move_alone() -> Array[int]: # `OpponentHandleChooseMove`: `[action, slot, target]`.
	var from: Gen3Battler = mons[active]
	if type_flags & AI_THINKERS == 0:
		var slot: int = _next() & 3
		while from.moves[slot] == 0:
			slot = _next() & 3
		var aimed: int = int(_move(from.moves[slot])["target"])
		if aimed & (MOVE_TARGET_USER_OR_SELECTED | MOVE_TARGET_USER) != 0:
			return [B_ACTION_USE_MOVE, slot, active]
		return [B_ACTION_USE_MOVE, slot, _next() & 2 if _is_double() else 0]
	var choice: Array[int] = _ai_picks_move()
	var kind: int = int(_move(from.moves[choice[1]])["target"])
	if kind & (MOVE_TARGET_USER_OR_SELECTED | MOVE_TARGET_USER) != 0:
		target = active
	if kind & MOVE_TARGET_BOTH != 0:
		target = _side(active) ^ 1
		if _gone(target):
			target ^= 2
	return [choice[0], choice[1], target]


func _choose_action_alone() -> int: # `AI_TrySwitchOrUseItem`.
	if _is(Type.TRAINER):
		if _should_switch():
			if mons[active].ai_switch_into == PARTY_SIZE:
				mons[active].ai_switch_into = _first_or(_best_replacement(), _reserves(active))
			mons[active].switch_into = mons[active].ai_switch_into
			return B_ACTION_SWITCH
		if _should_use_item():
			return B_ACTION_USE_ITEM
	return B_ACTION_USE_MOVE


func _ai_replacement(battler: int) -> int: # `OpponentHandleChoosePokemon`.
	active = battler
	var who: Gen3Battler = mons[battler]
	var slot: int = who.ai_switch_into
	if slot == PARTY_SIZE or _side(battler) == PLAYER:
		slot = _best_replacement()
		if slot == PARTY_SIZE:
			var out: Array[int] = [who.party_index, mons[battler ^ 2 if _is_double() else battler].party_index]
			slot = _first_or(slot, _slots(battler).filter(func(at: int) -> bool: return _row_alive(_party(battler)[at]) and not at in out))
	who.ai_switch_into = PARTY_SIZE
	who.switch_into = slot
	return slot


func _first_or(slot: int, others: Array) -> int:
	return slot if slot != PARTY_SIZE or others.is_empty() else int(others[0])


func _reserves(battler: int) -> Array: # The slots that may come in for a battler: alive, not out and not on the way.
	var out: Array[int] = [mons[battler].party_index, mons[battler].switch_into]
	if _is_double() and not _gone(battler ^ 2):
		out.append_array([mons[battler ^ 2].party_index, mons[battler ^ 2].switch_into])
	return _slots(battler).filter(func(slot: int) -> bool: return _row_alive(_party(battler)[slot]) and not slot in out)


func _should_switch() -> bool:
	var who: Gen3Battler = mons[active]
	if who.status2 & (STATUS2_WRAPPED | STATUS2_ESCAPE_PREVENTION) != 0 or who.status3 & STATUS3_ROOTED != 0:
		return false
	var foes: int = _side(active) ^ 1
	if _ability_on_side(foes, ABILITY_SHADOW_TAG) >= 0 or _ability_on_side(foes, ABILITY_ARENA_TRAP) >= 0:
		return false
	if _any_ability(ABILITY_MAGNET_PULL) and who.has_type(TYPE_STEEL) or arena != null or _reserves(active).is_empty():
		return false
	if _flees_perish_song() or _flees_wonder_guard() or _brings_absorber() or _sleeps_it_off():
		return true
	if _threatens(false) or _is_raised():
		return false
	return _brings_resister(MOVE_RESULT_DOESNT_AFFECT_FOE, 2) or _brings_resister(MOVE_RESULT_NOT_VERY_EFFECTIVE, 3)


func _leaves_for(slot: int) -> bool:
	mons[active].ai_switch_into = slot
	return true


func _flees_perish_song() -> bool:
	return mons[active].status3 & STATUS3_PERISH_SONG != 0 and mons[active].disable.perish_timer == 0 and _leaves_for(PARTY_SIZE)


func _beats(move: int, battler: int) -> bool:
	return move != 0 and _ai_type_calc(move, mons[battler].species, mons[battler].ability) & MOVE_RESULT_SUPER_EFFECTIVE != 0


func _flees_wonder_guard() -> bool:
	var foe: int = active ^ 1
	if _is_double() or mons[foe].ability != ABILITY_WONDER_GUARD or mons[active].moves.any(func(move: int) -> bool: return _beats(move, foe)):
		return false
	for slot: int in _slots(active):
		var row: Dictionary = _party(active)[slot]
		if slot == mons[active].party_index or not _row_alive(row):
			continue
		for move: Variant in row["moves"]:
			if _beats(int(move), foe) and _next() % 3 < 2:
				return _leaves_for(slot)
	return false


func _threatened_by() -> int: # The move that last hit the active battler, if it does damage; else 0.
	var move: int = mons[active].last_landed_move
	return 0 if move == MOVE_UNAVAILABLE or _power_of(move) == 0 else move


func _row_ability(row: Dictionary) -> int:
	return _ability_of(int(row["species"]), 1 if int(row["ability_num"]) != 0 else 0)


func _brings_absorber() -> bool: # `FindMonThatAbsorbsOpponentsMove`.
	if _threatens(true) and _next() % 3 != 0:
		return false
	var move: int = _threatened_by()
	var wanted: int = ABSORBERS.get(int(_move(move)["type"]), 0)
	if move == 0 or wanted == 0 or mons[active].ability == wanted:
		return false
	for slot: int in _reserves(active):
		if _row_ability(_party(active)[slot]) == wanted and _next() & 1 != 0:
			return _leaves_for(slot)
	return false


func _sleeps_it_off() -> bool: # `ShouldSwitchIfNaturalCure`.
	var who: Gen3Battler = mons[active]
	if who.status1 & STATUS1_SLEEP == 0 or who.ability != ABILITY_NATURAL_CURE or who.hp < who.max_hp() / 2:
		return false
	if who.last_landed_move in [0, MOVE_UNAVAILABLE] and _next() & 1 != 0:
		return _leaves_for(PARTY_SIZE)
	if _power_of(who.last_landed_move) == 0 and _next() & 1 != 0:
		return _leaves_for(PARTY_SIZE)
	if _brings_resister(MOVE_RESULT_DOESNT_AFFECT_FOE, 1) or _brings_resister(MOVE_RESULT_NOT_VERY_EFFECTIVE, 1):
		return true
	return _next() & 1 != 0 and _leaves_for(PARTY_SIZE)


func _threatens(surely: bool) -> bool: # `HasSuperEffectiveMoveAgainstOpponents`, which one time in ten overlooks each move unless asked not to.
	var first: int = active ^ 1 if engine == &"emerald" else PLAYER
	for foe: int in [first, first ^ 2] if _is_double() else [first]:
		if _gone(foe):
			continue
		for move: int in mons[active].moves:
			if _beats(move, foe) and (surely or _next() % 10 != 0):
				return true
	return false


func _is_raised() -> bool: # `AreStatsRaised`.
	var total: int = 0
	for stage: int in mons[active].stages:
		total += maxi(stage - DEFAULT_STAT_STAGE, 0)
	return total > MANY_RAISED_STAGES


func _brings_resister(flags: int, odds: int) -> bool: # `FindMonWithFlagsAndSuperEffective`.
	var move: int = _threatened_by()
	if move == 0 or mons[active].last_hit_by == Gen3Battler.NO_BATTLER:
		return false
	var foe: int = mons[active].last_hit_by
	for slot: int in _reserves(active):
		var row: Dictionary = _party(active)[slot]
		if _ai_type_calc(move, int(row["species"]), _row_ability(row)) & flags == 0:
			continue
		for own: Variant in row["moves"]:
			if _beats(int(own), foe) and _next() % odds == 0:
				return _leaves_for(slot)
	return false


func _best_replacement() -> int: # `GetMostSuitableMonToSwitchInto`: the best match by type that also has an answer, else whoever would hit hardest.
	var who: Gen3Battler = mons[active]
	if who.switch_into != PARTY_SIZE and engine != &"ruby":
		return who.switch_into
	var foe: int = active ^ 1
	if _is_double():
		foe = _next() & 2
		if _gone(foe):
			foe ^= 2
	var left: Array = _reserves(active)
	while not left.is_empty():
		var best: int = -1
		var most: int = 0
		for slot: int in left:
			var match_up: int = _match_up(mons[foe].types, _types_of(int(_party(active)[slot]["species"])))
			if match_up > most:
				most = match_up
				best = slot
		if best < 0:
			break
		if (_party(active)[best]["moves"] as Array).any(func(move: Variant) -> bool: return int(move) != 0 and _type_calc(int(move), active, foe) & MOVE_RESULT_SUPER_EFFECTIVE != 0):
			return best
		left.erase(best)
	return _hardest_hitter(foe)


func _match_up(from: Array[int], to: Array[int]) -> int: # `ModulateByTypeEffectiveness` for both of a foe's types, in tenths and in a byte.
	var out: int = 10
	for type: int in from:
		for multiplier: int in _chart(type, to, false, to[0] != to[1]):
			out = out * multiplier / 10 & 0xFF
	return out


func _hardest_hitter(foe: int) -> int: # Every estimate is made with the move last used rather than the one looked at, and the best is kept in a byte.
	_ai_forget_damage()
	var best: int = PARTY_SIZE
	var most: int = 0
	for slot: int in _reserves(active):
		for move: Variant in _party(active)[slot]["moves"]:
			move_damage = 0
			if int(move) != 0 and _power_of(int(move)) != 1:
				_ai_damage(active, foe)
				_type_calc(int(move), active, foe)
			if most < move_damage:
				most = move_damage & 0xFF
				best = slot
	return best


func _item_kind(item: int, effect: PackedByteArray) -> int: # `GetAI_ItemType`.
	if item == ITEM_FULL_RESTORE:
		return AI_ITEM_FULL_RESTORE
	if effect[4] & 0x04 != 0:
		return AI_ITEM_HEAL_HP
	if effect[3] & 0x3F != 0:
		return AI_ITEM_CURE_CONDITION
	if effect[0] & 0x3F != 0 or effect[1] != 0 or effect[2] != 0:
		return AI_ITEM_X_STAT
	return AI_ITEM_GUARD_SPEC if effect[3] & 0x80 != 0 else AI_ITEM_NOT_RECOGNIZABLE


func _should_use_item() -> bool:
	if _side(active) == PLAYER:
		return false
	var alive: int = parties[OPPONENT].reduce(func(count: int, row: Dictionary) -> int: return count + int(_row_alive(row)), 0)
	for at: int in trainer_items.size():
		var item: int = trainer_items[at]
		var effect: PackedByteArray = Gen3ItemEffect.row(data, item)
		if at != 0 and alive > trainer_items.size() - at + 1 or item == 0 or effect.is_empty():
			continue
		mons[active].ai_item_type = _item_kind(item, effect)
		if mons[active].ai_item_type == AI_ITEM_NOT_RECOGNIZABLE:
			return false
		if _item_helps(mons[active], effect):
			mons[active].chosen_item = item
			trainer_items[at] = 0
			return true
	return false


func _item_helps(who: Gen3Battler, effect: PackedByteArray) -> bool:
	match who.ai_item_type:
		AI_ITEM_FULL_RESTORE:
			return who.hp != 0 and who.hp < who.max_hp() / 4
		AI_ITEM_HEAL_HP:
			return who.hp != 0 and (who.hp < who.max_hp() / 4 or who.max_hp() - who.hp > effect[ITEM_HEAL_AT])
		AI_ITEM_CURE_CONDITION:
			who.ai_item_flags = _cured_by(who, effect[3])
			return who.ai_item_flags != 0
		AI_ITEM_X_STAT:
			who.ai_item_flags = 0
			for row: Array in X_ITEM_BITS:
				who.ai_item_flags |= int(row[2]) if effect[row[0]] & int(row[1]) != 0 else 0
			return who.disable.first_turn != 0
	return who.disable.first_turn != 0 and sides[who.side()].mist_timer == 0


func _cured_by(who: Gen3Battler, cures: int) -> int: # The item effect's own bits number `AI_itemFlags` too.
	var ails: int = 1 if who.status2 & STATUS2_CONFUSION != 0 else 0
	for bit: int in Gen3ItemEffect.CURES:
		ails |= bit if who.status1 & int(Gen3ItemEffect.CURES[bit]) != 0 else 0
	return ails & cures
