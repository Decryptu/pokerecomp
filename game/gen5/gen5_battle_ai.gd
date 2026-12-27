class_name Gen5BattleAi
extends Gen5BattleChoice

## Runs the cartridge's `tr_ai` scripts, one for each bit of a trainer's flags: they score every move
## of a Pokémon against one target (`ai_trainer_ai.c`). [constant AI_COMMANDS] gives the method and
## the comparison of each command.

enum { IS_LESS, IS_MORE, IS_EQUAL, IS_OTHER, HAS_ANY, HAS_NONE }
enum { AI_DEFENDER, AI_ATTACKER, AI_DEFENDER_PARTNER, AI_ATTACKER_PARTNER }

const AI_COMMANDS: Array = [
	[&"if_random", IS_LESS], [&"if_random", IS_MORE], [&"if_random", IS_EQUAL], [&"if_random", IS_OTHER], [&"add_score"],
	[&"if_hp", IS_LESS], [&"if_hp", IS_MORE], [&"if_hp", IS_EQUAL], [&"if_hp", IS_OTHER], [&"if_ill", true], [&"if_ill", false],
	[&"if_condition", true], [&"if_condition", false], [&"if_badly_poisoned", true], [&"if_badly_poisoned", false], [&"if_flag", true], [&"if_flag", false],
	[&"if_side", true], [&"if_side", false],
	[&"if_loaded", IS_LESS], [&"if_loaded", IS_MORE], [&"if_loaded", IS_EQUAL], [&"if_loaded", IS_OTHER], [&"if_loaded", HAS_ANY], [&"if_loaded", HAS_NONE],
	[&"if_move", IS_EQUAL], [&"if_move", IS_OTHER], [&"if_in_list", true], [&"if_in_list", false], [&"if_attacks", true], [&"if_attacks", false],
	[&"load_turn"], [&"load_type"], [&"load_power"], [&"rate_damage"], [&"load_last_move"], [&"if_loaded", IS_EQUAL], [&"if_loaded", IS_OTHER],
	[&"if_speed"], [&"count_party"], [&"load_move"], [&"load_effect"], [&"load_ability"], [&"nothing"], [&"if_worth"], [&"if_party_ill", false],
	[&"if_party_ill", true], [&"load_weather"], [&"if_effect", IS_EQUAL], [&"if_effect", IS_OTHER],
	[&"if_stage", IS_LESS], [&"if_stage", IS_MORE], [&"if_stage", IS_EQUAL], [&"if_stage", IS_OTHER], [&"if_kills", true], [&"if_kills", false],
	[&"if_knows", true], [&"if_knows", false], [&"if_knows_effect", true], [&"if_knows_effect", false], [&"nothing"], [&"flee"], [&"nothing"], [&"nothing"],
	[&"load_item"], [&"load_item_effect"], [&"load_gender"], [&"load_is_fresh"], [&"load_stockpile"], [&"load_style"], [&"load_battle_type"], [&"load_used_item"],
	[&"nothing"], [&"load_power_of_loaded"], [&"load_effect_of_loaded"], [&"load_protect_chain"], [&"go_to"], [&"end"], [&"if_level"],
	[&"if_taunted", true], [&"if_taunted", false], [&"if_ally"], [&"rate_type"], [&"rate_ability"], [&"if_flash_fire"], [&"if_item"], [&"if_field"],
	[&"load_side"], [&"if_party_hurt"], [&"if_party_spent"], [&"load_fling_power"], [&"load_pp"], [&"if_last_resort"], [&"load_category"],
	[&"load_last_category"], [&"load_speed_rank"], [&"load_turns_out"], [&"if_party_stronger"], [&"if_strong_type"], [&"if_other_stronger"],
	[&"load_raises"], [&"load_stage_gap"], [&"nothing"], [&"nothing"], [&"nothing"], [&"rate_damage_with_partners"],
	[&"if_fainted", true], [&"if_fainted", false], [&"load_true_ability"], [&"if_substitute"], [&"load_species"],
	[&"if_turn_random", IS_LESS], [&"if_turn_random", IS_MORE], [&"if_turn_random", IS_EQUAL], [&"if_turn_random", IS_OTHER], [&"go_to_by_effect"],
	[&"if_foreseen"], [&"if_attack", IS_LESS], [&"if_attack", IS_MORE], [&"if_attack", IS_EQUAL],
]
const TELLTALE: Array[int] = [Ability.SHADOW_TAG, Ability.MAGNET_PULL, Ability.ARENA_TRAP] ## Abilities the AI knows about at once.
const PROTECTS: Array[int] = [Move.PROTECT, Move.DETECT, Move.ENDURE]
const FUTURE_SIGHT: int = 3 ## Of the effects of a place.
const FLEES: int = 4 ## Instead of a move's slot.

var client_random := Gen5Random.new() ## That of whoever chooses.
var ai_script: PackedByteArray = []
var ai_at: int = 0
var ai_own: Gen5Battler
var ai_foe: Gen5Battler
var ai_from: int = 0 ## The place of [member ai_own].
var ai_to: int = 0
var ai_slot: int = 0
var ai_move: int = 0
var ai_loaded: int = 0
var ai_scores: Array[int] = [0, 0, 0, 0]
var ai_done: bool = false
var ai_flees: bool = false
var ai_turn_random: int = 0

var _ai_slow: bool = false ## The console ran out of time over a command.
var _ai_guessed: int = 0 ## The species whose abilities it read last.
var _ai_methods: Array[Callable] = []
var _ai_seen_moves: Dictionary = {} ## By client and place, the first four moves it saw there.


func ai_score(flags: int, usable: Array[int]) -> void: ## [member ai_scores] of the moves of [member ai_own] against [member ai_foe].
	if _ai_methods.is_empty():
		for row: Array in AI_COMMANDS:
			var method := Callable(self, "_ai_" + row[0])
			_ai_methods.append(method.bind(row[1]) if row.size() > 1 else method)
	for slot: int in 4:
		ai_scores[slot] = 100 if slot in usable else 0
	_ai_remember_move()
	var number: int = 0
	while flags >> number != 0:
		if flags >> number & 1 != 0:
			ai_script = data.gen4_files().member(&"tr_ai", number)
			for slot: int in ai_own.move_count:
				_ai_run(slot)
		number += 1


func _ai_run(slot: int) -> void:
	ai_slot = slot
	ai_move = ai_own.slots[slot].id if ai_own.pp_of(slot) != 0 else 0
	if ai_move == 0 or is_beyond(ai_own, ai_foe, ai_move):
		ai_scores[slot] = 0
		return
	ai_at = 0
	ai_done = false
	while not ai_done:
		_ai_slow = ai_at == 0
		ai_at += 2
		_ai_methods[ai_script.decode_u16(ai_at - 2)].call()
		if _ai_slow and style == ROTATION and not ai_done:
			look_at_any()


func look_at(place: int) -> void:
	ai_to = place
	ai_foe = holder(place)


## One of a rotation's three. The console starts over with another whenever its thinking takes longer
## than a frame: after it reads a script or a species, or works out what a move does.
func look_at_any() -> void:
	var foes: Array = range(PLACES).filter(func(at: int) -> bool: return at & 1 != ai_from & 1 and holder(at) != null and not holder(at).is_fainted())
	look_at(foes[script_random.below(foes.size())])


func _ai_remember_move() -> void:
	var seen: Array = _ai_seen(ai_to)
	if ai_foe.last_move != 0 and ai_foe.last_move not in seen and seen.size() < 4:
		seen.append(ai_foe.last_move)


func _ai_seen(place: int) -> Array:
	return _ai_seen_moves.get_or_add(ai_own.id / PARTY_SIZE * PLACES + place, [])


## What a move would do, with nobody's knowledge of an Illusion; [param rolls] false for the least.
func ai_damage(attacker: Gen5Battler, target: Gen5Battler, number: int, rolls: bool) -> int:
	if number == 0 or move(number).power == 0:
		return 0
	simulating += 1
	var seen: Gen5Battler = seen_as(target)
	var act: Act = act_of(number, attacker)
	var out: int = damage_of(attacker, seen, act, effectiveness_of(attacker, seen, act, false), X1, false, rolls)[0]
	simulating -= 1
	return out


func ai_worth(number: int) -> int: ## The effectiveness of a move of [member ai_own].
	simulating += 1
	var out: int = effectiveness_of(ai_own, seen_as(ai_foe), act_of(number, ai_own), false)
	simulating -= 1
	return out


func seen_as(mon: Gen5Battler) -> Gen5Battler:
	if mon.disguise.is_empty():
		return mon
	for other: Gen5Battler in client_of(mon.id).party:
		if is_same(other.record, mon.disguise):
			return other
	return mon


func _ai_most_damage(attacker: Gen5Battler, rolls: bool) -> int:
	var out: int = 0
	for slot: int in attacker.move_count:
		out = maxi(out, ai_damage(attacker, ai_foe, attacker.slots[slot].id, rolls))
	return out


func _ai_read() -> int:
	ai_at += 4
	return ai_script.decode_s32(ai_at - 4)


func _ai_read_place() -> int: ## `TrainerAI_GetTargetPosition`.
	var whose: int = _ai_read()
	var at: int = ai_from if whose in [AI_ATTACKER, AI_ATTACKER_PARTNER] else ai_to
	if whose not in [AI_DEFENDER_PARTNER, AI_ATTACKER_PARTNER] or style in [SINGLE, ROTATION]:
		return at
	return at ^ 2 if style == DOUBLES else (at / 2 % 2 + 1) * 2 + (at & 1)


func _ai_read_who() -> Gen5Battler:
	var place: int = _ai_read_place()
	var mon: Gen5Battler = holder(place)
	return mon if mon != null else ai_own if place & 1 == ai_from & 1 else ai_foe


func _ai_bench(place: int) -> Array[Gen5Battler]: ## The others of its client's party, a rotation's sides among them.
	var client: Client = clients[place_clients[place]]
	return client.party.slice(client.cover)


func _ai_jump_if(holds: bool) -> void:
	var by: int = _ai_read()
	if holds:
		ai_at += by


func _ai_test(op: int, left: int, right: int) -> void:
	var holds: bool = false
	match op:
		IS_LESS: holds = left < right
		IS_MORE: holds = left > right
		IS_EQUAL: holds = left == right
		IS_OTHER: holds = left != right
		HAS_ANY: holds = left & right != 0
		HAS_NONE: holds = left & right == 0
	_ai_jump_if(holds)


func _ai_nothing() -> void:
	pass


func _ai_end() -> void:
	ai_done = true


func _ai_flee() -> void:
	ai_flees = true


func _ai_go_to() -> void:
	_ai_jump_if(true)


func _ai_go_to_by_effect() -> void:
	var mode: int = _ai_read()
	var most: int = _ai_read()
	var table: int = _ai_read() + ai_at
	var effect: int = move(ai_move).effect
	if mode != 0 or effect > most:
		ai_done = true
	else:
		ai_at = table + ai_script.decode_s32(table + effect * 4)


func _ai_if_random(op: int) -> void:
	_ai_test(op, script_random.below(256), _ai_read())


func _ai_if_turn_random(op: int) -> void:
	_ai_test(op, ai_turn_random, _ai_read())


func _ai_add_score() -> void:
	ai_scores[ai_slot] = maxi(0, ai_scores[ai_slot] + _ai_read())


func _ai_if_hp(op: int) -> void:
	_ai_test(op, _ai_read_who().hp_ratio() >> 12, _ai_read())


func _ai_if_ill(wanted: bool) -> void:
	_ai_jump_if((_ai_read_who().status() != HEALTHY) == wanted)


func _ai_if_condition(wanted: bool) -> void:
	var mon: Gen5Battler = _ai_read_who()
	_ai_jump_if(mon.has(_ai_read()) == wanted)


func _ai_if_badly_poisoned(wanted: bool) -> void:
	_ai_jump_if(Gen5Condition.is_toxic(_ai_read_who().conditions[POISON]) == wanted)


func _ai_if_flag(wanted: bool) -> void:
	var mon: Gen5Battler = _ai_read_who()
	_ai_jump_if(mon.has_flag(_ai_read()) == wanted)


func _ai_if_side(wanted: bool) -> void:
	var side: int = _ai_read_place() & 1
	_ai_jump_if(has_side(side, _ai_read()) == wanted)


func _ai_load_side() -> void:
	var side: int = _ai_read_place() & 1
	ai_loaded = side_layers(side, _ai_read())


func _ai_if_field() -> void:
	_ai_jump_if(has_field(_ai_read()))


func _ai_if_foreseen() -> void:
	_ai_jump_if(hook_of(OF_POSITION, _ai_read_place(), FUTURE_SIGHT) != null)


func _ai_if_loaded(op: int) -> void:
	_ai_test(op, ai_loaded, _ai_read())


func _ai_if_move(op: int) -> void:
	_ai_test(op, ai_move, _ai_read())


func _ai_if_effect(op: int) -> void:
	_ai_test(op, move(ai_move).effect, _ai_read())


func _ai_if_in_list(inside: bool) -> void: ## The end of the list, -1, counts as one of its values.
	var at: int = _ai_read() + ai_at
	var found: bool = false
	while not found:
		found = ai_script.decode_s32(at) == ai_loaded
		if ai_script.decode_s32(at) == -1:
			break
		at += 4
	_ai_jump_if(found == inside)


func _ai_if_attacks(wanted: bool) -> void:
	var found: bool = false
	for slot: int in ai_own.move_count:
		found = found or move(ai_own.slots[slot].id).power != 0
	_ai_jump_if(found == wanted)


func _ai_if_speed() -> void:
	var op: int = [IS_MORE, IS_LESS, IS_EQUAL][_ai_read()]
	_ai_test(op, speed_of(ai_own, true), speed_of(ai_foe, true))


func _ai_if_level() -> void:
	var op: int = [IS_MORE, IS_LESS, IS_EQUAL][_ai_read()]
	_ai_test(op, ai_own.level, ai_foe.level)


func _ai_if_worth() -> void:
	_ai_jump_if(ai_worth(ai_move) == _ai_read())


func _ai_if_strong_type() -> void:
	var found: bool = false
	for slot: int in ai_own.move_count:
		found = found or ai_worth(ai_own.slots[slot].id) >= DOUBLE
	_ai_jump_if(found)


func _ai_if_stage(op: int) -> void:
	var mon: Gen5Battler = _ai_read_who()
	var stage: int = mon.stages[_ai_read()]
	_ai_test(op, stage, _ai_read())


func _ai_if_attack(op: int) -> void: ## The original compares where it stands, not its Attack.
	var place: int = _ai_read_place()
	var mon: Gen5Battler = holder(place)
	_ai_test(op, place, mon.stat(SP_ATTACK) if mon != null else 0)


func _ai_if_kills(wanted: bool) -> void:
	_ai_read()
	_ai_jump_if((ai_foe.hp <= ai_damage(ai_own, ai_foe, ai_move, false)) == wanted)


func _ai_moves_known(whose: int, place: int) -> Array: ## All of its own side's, of the others those it saw.
	if whose == AI_DEFENDER:
		return _ai_seen(place)
	var mon: Gen5Battler = holder(place)
	if whose == AI_DEFENDER_PARTNER or mon == null or whose == AI_ATTACKER_PARTNER and mon.is_fainted():
		return []
	return mon.slots.slice(0, mon.move_count).map(func(slot: Gen5Battler.Slot) -> int: return slot.id)


func _ai_if_knows(wanted: bool) -> void:
	var whose: int = ai_script.decode_s32(ai_at)
	var known: Array = _ai_moves_known(whose, _ai_read_place())
	_ai_jump_if((_ai_read() in known) == wanted)


func _ai_if_knows_effect(wanted: bool) -> void:
	var whose: int = ai_script.decode_s32(ai_at)
	var place: int = _ai_read_place()
	var known: Array = _ai_moves_known(whose, place) if whose != AI_ATTACKER_PARTNER else []
	var effect: int = _ai_read()
	_ai_jump_if(known.any(func(number: int) -> bool: return move(number).effect == effect) == wanted)


func _ai_if_taunted(wanted: bool) -> void:
	_ai_jump_if(ai_foe.has(TAUNT) == wanted)


func _ai_if_ally() -> void:
	_ai_jump_if(ai_from & 1 == ai_to & 1)


func _ai_if_flash_fire() -> void:
	_ai_jump_if(_ai_read_who().has_flag(STAYS_FLASH_FIRE))


func _ai_if_item() -> void:
	var mon: Gen5Battler = _ai_read_who()
	_ai_jump_if(mon.item == _ai_read())


func _ai_if_fainted(wanted: bool) -> void:
	var mon: Gen5Battler = holder(_ai_read_place())
	_ai_jump_if((mon == null or mon.is_fainted()) == wanted)


func _ai_if_substitute() -> void:
	_ai_jump_if(_ai_read_who().substitute != 0)


func _ai_if_last_resort() -> void:
	var mon: Gen5Battler = _ai_read_who()
	_ai_jump_if(mon.used_slots() >= mon.move_count and mon.move_count > 1)


func _ai_if_party_ill(wanted: bool) -> void:
	_ai_jump_if(_ai_bench(_ai_read_place()).any(func(mon: Gen5Battler) -> bool:
		return not mon.is_fainted() and (mon.status() != HEALTHY) == wanted))


func _ai_if_party_hurt() -> void: ## The original weighs the one that fights, and in the wrong unit.
	var place: int = _ai_read_place()
	_ai_jump_if(_ai_has_living_bench(place) and holder(place).hp_ratio() < 100)


func _ai_if_party_spent() -> void: ## Here too it looks at the one that fights.
	var place: int = _ai_read_place()
	var spent: bool = false
	if _ai_has_living_bench(place):
		var mon: Gen5Battler = holder(place)
		for slot: int in mon.move_count:
			spent = spent or mon.slots[slot].pp != mon.slots[slot].most
	_ai_jump_if(spent)


func _ai_has_living_bench(place: int) -> bool:
	return holder(place) != null and _ai_bench(place).any(func(mon: Gen5Battler) -> bool: return not mon.is_fainted())


func _ai_if_party_stronger() -> void:
	var rolls: bool = _ai_read() != 0
	var most: int = _ai_most_damage(ai_own, rolls)
	_ai_jump_if(_ai_bench(ai_from).any(func(mon: Gen5Battler) -> bool: return not mon.is_fainted() and _ai_most_damage(mon, rolls) > most))


func _ai_if_other_stronger() -> void:
	var mon: Gen5Battler = _ai_read_who()
	var rolls: bool = _ai_read() != 0
	_ai_jump_if(_ai_most_damage(ai_own, rolls) < ai_damage(mon, ai_foe, mon.last_move, rolls))


func _ai_rate_damage() -> void: ## 0 for none, 1 when another move does more, 2 for the best.
	var rolls: bool = _ai_read() != 0
	var damage: int = ai_damage(ai_own, ai_foe, ai_move, rolls)
	_ai_slow = _ai_slow or move(ai_move).power != 0
	ai_loaded = 0 if damage == 0 else 1 if _ai_has_stronger(ai_own, damage, rolls) else 2


func _ai_rate_damage_with_partners() -> void: ## Left as it was for one that fights alone.
	var rolls: bool = _ai_read() != 0
	var damage: int = ai_damage(ai_own, ai_foe, ai_move, rolls)
	if damage == 0:
		ai_loaded = 0
		return
	var client: Client = client_of(ai_own.id)
	for mon: Gen5Battler in client.party.slice(0, client.cover):
		if mon != ai_own and mon.can_battle():
			ai_loaded = 1 if _ai_has_stronger(mon, damage, rolls) else 2


func _ai_has_stronger(mon: Gen5Battler, damage: int, rolls: bool) -> bool: ## The slot of the move in question is left out, whoever holds it.
	for slot: int in mon.move_count:
		if slot != ai_slot and ai_damage(mon, ai_foe, mon.slots[slot].id, rolls) > damage:
			return true
	return false


func _ai_rate_type() -> void:
	var mon: Gen5Battler = _ai_read_who()
	ai_loaded = int(_ai_read() in mon.current_types())


func _ai_rate_ability() -> void:
	var guess: int = _ai_guess_ability()
	ai_loaded = int(guess == _ai_read())


func _ai_load_ability() -> void:
	ai_loaded = _ai_guess_ability()


func _ai_guess_ability() -> int: ## `GuessAbility`: sure of its own side's, and of what was shown at that place.
	var whose: int = ai_script.decode_s32(ai_at)
	var mon: Gen5Battler = _ai_read_who()
	if mon.has(GASTRO_ACID):
		return 0
	if whose in [AI_ATTACKER, AI_ATTACKER_PARTNER]:
		return mon.ability
	var shown: int = shown_abilities[place_held(mon.id)]
	if shown != 0 or mon.ability in TELLTALE:
		return shown if shown != 0 else mon.ability
	_ai_slow = _ai_slow or mon.species != _ai_guessed
	_ai_guessed = mon.species
	var kind: Dictionary = Gen5Mon.record(data, mon.species, mon.form)
	var could: Array = ((kind["abilities"] as Array) + [kind["hidden_ability"]]).filter(func(one: Variant) -> bool: return int(one) != 0)
	return int(could[script_random.below(could.size())])


func _ai_load_true_ability() -> void:
	ai_loaded = _ai_read_who().active_ability()


func _ai_load_turn() -> void:
	ai_loaded = turn


func _ai_load_type() -> void:
	const SECOND: Array[int] = [2, 3, 7, 8]
	const PARTNER: int = 5
	var which: int = _ai_read()
	if which == 4:
		ai_loaded = move(ai_move).type
		return
	var is_foe: bool = which in [0, 2, 5, 7]
	var place: int = ai_to if is_foe else ai_from
	if which >= PARTNER and style in [DOUBLES, TRIPLE]:
		place = place ^ 2 if style == DOUBLES else (place / 2 % 2 + 1) * 2 + (place & 1)
	var mon: Gen5Battler = holder(place)
	ai_loaded = (mon if mon != null else ai_foe if is_foe else ai_own).current_types()[int(which in SECOND)]


func _ai_load_power() -> void:
	ai_loaded = move(ai_move).power


func _ai_load_move() -> void:
	ai_loaded = ai_move


func _ai_load_effect() -> void:
	ai_loaded = move(ai_move).effect


func _ai_load_category() -> void:
	ai_loaded = move(ai_move).category


func _ai_load_pp() -> void:
	ai_loaded = ai_own.pp_of(ai_slot)


func _ai_load_last_move() -> void:
	ai_loaded = _ai_read_who().last_move


func _ai_load_last_category() -> void:
	ai_loaded = move(ai_foe.last_move).category


func _ai_load_power_of_loaded() -> void:
	ai_loaded = move(ai_loaded).power


func _ai_load_effect_of_loaded() -> void:
	ai_loaded = move(ai_loaded).effect if ai_loaded != 0 else -1


func _ai_load_protect_chain() -> void:
	var mon: Gen5Battler = _ai_read_who()
	ai_loaded = mon.in_a_row if mon.last_move in PROTECTS else 0


func _ai_count_party() -> void:
	ai_loaded = _ai_bench(_ai_read_place()).filter(func(mon: Gen5Battler) -> bool: return mon.can_battle()).size()


func _ai_load_weather() -> void:
	ai_loaded = weather


func _ai_load_item() -> void:
	ai_loaded = _ai_read_who().item


func _ai_load_item_effect() -> void:
	_ai_slow = true
	ai_loaded = int(item(_ai_read_who().item).get("hold_effect", 0))


func _ai_load_used_item() -> void:
	ai_loaded = _ai_read_who().used_item


func _ai_load_fling_power() -> void:
	var mon: Gen5Battler = _ai_read_who()
	ai_loaded = 0 if mon.has(EMBARGO) else int(item(mon.item).get("fling_power", 0))


func _ai_load_gender() -> void:
	ai_loaded = _ai_read_who().gender


func _ai_load_species() -> void:
	ai_loaded = _ai_read_who().species


func _ai_load_is_fresh() -> void:
	ai_loaded = int(not _ai_read_who().has_flag(STAYS_ACTED))


func _ai_load_stockpile() -> void:
	ai_loaded = _ai_read_who().counters[0]


func _ai_load_turns_out() -> void:
	ai_loaded = _ai_read_who().turns_out


func _ai_load_style() -> void:
	ai_loaded = style


func _ai_load_battle_type() -> void:
	ai_loaded = type


func _ai_load_speed_rank() -> void:
	var mon: Gen5Battler = _ai_read_who()
	var speed: int = speed_of(mon, true)
	ai_loaded = fighters().filter(func(other: Gen5Battler) -> bool: return other != mon and speed_of(other, true) > speed).size()


func _ai_load_raises() -> void:
	ai_loaded = 0
	for stage: int in _ai_read_who().stages.slice(ATTACK_STAGE, EVASION_STAGE + 1):
		ai_loaded += maxi(0, stage - NEUTRAL)


func _ai_load_stage_gap() -> void:
	var mon: Gen5Battler = _ai_read_who()
	var stat: int = _ai_read()
	ai_loaded = mon.stages[stat] - ai_own.stages[stat]
