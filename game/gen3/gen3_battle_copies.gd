class_name Gen3BattleCopies
extends Gen3BattlePowers # The script commands that call another move, copy one, or trade what two battlers hold and are.

const UNCALLABLE: Array[int] = [MOVE_NONE, MOVE_SLEEP_TALK, MOVE_ASSIST, MOVE_MIRROR_MOVE, MOVE_METRONOME]
const TOO_LONG: Array[int] = [MOVE_FOCUS_PUNCH, MOVE_UPROAR] # What Sleep Talk leaves out besides the moves that charge.
const UNENCORED: Array[int] = [MOVE_STRUGGLE, MOVE_ENCORE, MOVE_MIRROR_MOVE]
const FORBIDDEN_TO_MIMIC: int = 0xFFFE # The list's first end; Metronome's and Assist's own run further.
const FORBIDDEN_END: int = 0xFFFF
const COPIED_PP: int = 5


func _forbidden(move: int, last: int) -> bool: # `sMovesForbiddenToCopy`, up to the end marker [param last].
	for at: int in _assets.bytes("uncopied_moves").size() / 2:
		var row: int = _table_word("uncopied_moves", at)
		if row == move:
			return true
		if row == last:
			return false
	return false


func _call_move(move: int) -> bool: # Runs another move's script in this one's place.
	hit_marker &= ~HITMARKER_ATTACKSTRING_PRINTED
	current_move = move
	target = _pick_target(move)
	return _jump(_effect_script(move))


func _c_trymirrormove(_args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	var others: Array[int] = []
	for battler: int in (battler_count if engine != &"ruby" else 2):
		var move: int = from.last_taken_from[battler]
		if (battler != attacker or engine == &"ruby") and move != MOVE_NONE and move != MOVE_UNAVAILABLE:
			others.append(move)
	if from.last_taken_move != MOVE_NONE and from.last_taken_move != MOVE_UNAVAILABLE:
		return _call_move(from.last_taken_move)
	if others.is_empty():
		from.special.no_pressure = true
		return true
	if engine != &"ruby":
		return _call_move(others[_next() % others.size()])
	return _call_move(others[1 - (_next() & 1)] if others.size() > 1 else others[0])


func _c_metronome(_args: Array[int]) -> bool:
	var move: int = (_next() & 0x1FF) + 1
	while move >= MOVES_COUNT or _forbidden(move, FORBIDDEN_END):
		move = (_next() & 0x1FF) + 1
	return _call_move(move)


func _c_callenvironmentattack(_args: Array[int]) -> bool:
	hit_marker &= ~HITMARKER_ATTACKSTRING_PRINTED
	current_move = _table_word("nature_powers", environment)
	target = _pick_target(current_move)
	_push(_effect_script(current_move))
	return true


func _c_trychoosesleeptalkmove(args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	var barred: int = 0
	for slot: int in 4:
		var move: int = from.moves[slot]
		if move in UNCALLABLE or move in TOO_LONG or _effect_of(move) in CHARGED_EFFECTS:
			barred |= 1 << slot
	barred = _unusable_moves(attacker, barred, false)
	if barred == 0xF:
		return true
	var chosen: int = _next() & 3
	while barred & 1 << chosen != 0:
		chosen = _next() & 3
	called_move = from.moves[chosen]
	move_slot = chosen
	return _aim_called(args[0])


func _aim_called(address: int) -> bool:
	hit_marker &= ~HITMARKER_ATTACKSTRING_PRINTED
	target = _pick_target(called_move)
	return _jump(address)


func _c_assistattackselect(args: Array[int]) -> bool:
	var moves: Array[int] = []
	for slot: int in PARTY_SIZE:
		var row: Dictionary = _party(attacker)[slot]
		if slot == _user().party_index or row.is_empty() or bool(row["egg"]):
			continue
		for move: int in row["moves"]:
			if not move in UNCALLABLE and not _forbidden(move, FORBIDDEN_END):
				moves.append(move)
	if moves.is_empty():
		return _jump(args[0])
	called_move = moves[(_next() & 0xFF) * moves.size() >> 8]
	return _aim_called(after)


func _c_mimicattackcopy(args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	var move: int = _foe().last_move
	chosen_move = MOVE_UNAVAILABLE
	if move == MOVE_NONE or move == MOVE_UNAVAILABLE or from.status2 & STATUS2_TRANSFORMED != 0 or _forbidden(move, FORBIDDEN_TO_MIMIC) or from.slot_of(move) != 4:
		return _jump(args[0])
	from.moves[move_slot] = move
	from.pp[move_slot] = mini(COPIED_PP, int(_move(move)["pp"]))
	from.disable.mimicked |= 1 << move_slot
	_buff_move(text_buffer_1, move)
	return true


func _c_copymovepermanently(args: Array[int]) -> bool: # Sketch.
	var from: Gen3Battler = _user()
	var move: int = _foe().last_printed_move
	chosen_move = MOVE_UNAVAILABLE
	if from.status2 & STATUS2_TRANSFORMED != 0 or move in [MOVE_STRUGGLE, MOVE_NONE, MOVE_UNAVAILABLE, MOVE_SKETCH] or from.slot_of(move) != 4:
		return _jump(args[0])
	from.moves[move_slot] = move
	from.pp[move_slot] = int(_move(move)["pp"])
	active = attacker
	var row: Dictionary = _row(attacker)
	if move_slot < (row["moves"] as Array).size():
		row["moves"][move_slot] = move
		_store_pp(attacker, move_slot)
	_buff_move(text_buffer_1, move)
	return true


func _c_transformdataexecution(_args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	var to: Gen3Battler = _foe()
	chosen_move = MOVE_UNAVAILABLE
	if to.status2 & STATUS2_TRANSFORMED != 0 or to.status3 & STATUS3_SEMI_INVULNERABLE != 0:
		return _fails(B_MSG_TRANSFORM_FAILED, MOVE_RESULT_FAILED)
	from.status2 |= STATUS2_TRANSFORMED
	from.disable.disabled_move = MOVE_NONE
	from.disable.disable_timer = 0
	from.disable.transformed_personality = to.personality
	from.disable.mimicked = 0
	_buff_species(text_buffer_1, to.species)
	_copy_shape(from, to)
	active = attacker
	communication[CHOOSER] = B_MSG_TRANSFORMED
	return true


func _copy_shape(from: Gen3Battler, to: Gen3Battler) -> void: # `struct BattlePokemon` up to its PP: all but the HP, the level, the item and the status.
	var most: int = from.max_hp()
	from.species = to.species
	from.transformed_species = to.species
	from.stats = to.stats.duplicate()
	from.stats[0] = most
	from.moves = to.moves.duplicate()
	from.ivs = to.ivs.duplicate()
	from.stages = to.stages.duplicate()
	from.ability = to.ability
	from.types = to.types.duplicate()
	for slot: int in 4:
		from.pp[slot] = mini(COPIED_PP, int(_move(from.moves[slot])["pp"]))


func _c_disablelastusedattack(args: Array[int]) -> bool:
	var to: Gen3Battler = _foe()
	var slot: int = to.slot_of(to.last_move)
	if to.disable.disabled_move != MOVE_NONE or slot == 4 or to.pp[slot] == 0:
		return _jump(args[0])
	_buff_move(text_buffer_1, to.moves[slot])
	to.disable.disabled_move = to.moves[slot]
	to.disable.disable_timer = (_next() & 3) + 2
	return true


func _c_trysetencore(args: Array[int]) -> bool:
	var to: Gen3Battler = _foe()
	var slot: int = to.slot_of(to.last_move) if not to.last_move in UNENCORED else 4
	if to.disable.encored_move != MOVE_NONE or slot == 4 or to.pp[slot] == 0:
		return _jump(args[0])
	to.disable.encored_move = to.moves[slot]
	to.disable.encored_slot = slot
	to.disable.encore_timer = (_next() & 3) + 3
	return true


func _c_tryspiteppreduce(args: Array[int]) -> bool:
	var to: Gen3Battler = _foe()
	var move: int = to.last_move
	var slot: int = to.slot_of(move)
	var hides: bool = engine == &"ruby" and to.status3 & STATUS3_SEMI_INVULNERABLE != 0
	if move == MOVE_NONE or move == MOVE_UNAVAILABLE or hides or slot == 4 or to.pp[slot] <= 1:
		return _jump(args[0])
	var lost: int = mini(to.pp[slot], (_next() & 3) + 2)
	_buff_move(text_buffer_1, move)
	_buff_number(text_buffer_2, 1, lost, 1)
	to.pp[slot] -= lost
	active = target
	if _is_permanent(target, slot):
		_store_pp(target, slot)
	if to.pp[slot] == 0:
		_cancel_multi_turn(target)
	return true


func _c_jumpifnopursuitswitchdmg(args: Array[int]) -> bool: # A foe that meant to use Pursuit strikes before the switch.
	target = 1 - _side(attacker) + (0 if multihit_counter == 1 else 2)
	var from: Gen3Battler = _foe()
	var chases: bool = from.chosen_action == B_ACTION_USE_MOVE and from.chosen_move == MOVE_PURSUIT and from.move_target == attacker
	if not chases or from.status1 & (STATUS1_SLEEP | STATUS1_FREEZE) != 0 or _user().hp == 0 or from.disable.truant != 0:
		return _jump(args[0])
	action_order[_by_turn_order(target)] = B_ACTION_TRY_FINISH
	current_move = MOVE_PURSUIT
	if engine != &"ruby": # Which spends the PP of whatever slot was last in use.
		move_slot = from.chosen_slot
		chosen_slot = from.chosen_slot
	anim_turn = 1
	hit_marker &= ~HITMARKER_ATTACKSTRING_PRINTED
	return true


func _c_pursuitdoubles(args: Array[int]) -> bool:
	active = attacker ^ 2
	var partner: Gen3Battler = mons[active]
	if not _is_double() or _gone(active) or partner.chosen_action != B_ACTION_USE_MOVE or partner.chosen_move != MOVE_PURSUIT:
		return _jump(args[0])
	action_order[active] = B_ACTION_TRY_FINISH
	current_move = MOVE_PURSUIT
	anim_turn = 1
	attacker = active
	return true


func _c_tryswapitems(args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	var to: Gen3Battler = _foe()
	var lost: bool = knocked_off[_side(attacker)] & 1 << from.party_index != 0
	lost = lost or engine != &"ruby" and knocked_off[_side(target)] & 1 << to.party_index != 0
	if _is(Type.TRAINER_TOWER) or not _keeps_items() and (_side(attacker) == OPPONENT or lost):
		return _jump(args[0])
	var fixed: bool = [from.item, to.item].any(func(item: int) -> bool: return item == ITEM_ENIGMA_BERRY or _is_mail(item))
	if from.item == 0 and to.item == 0 or fixed:
		return _jump(args[0])
	if to.ability == ABILITY_STICKY_HOLD:
		last_ability = to.ability
		_record_ability(target, last_ability)
		return _go("NoItemSteal" if engine == &"ruby" else "StickyHoldActivates")
	_exchange(from, to)
	return true


func _exchange(from: Gen3Battler, to: Gen3Battler) -> void: # The user's own share waits in `changed_item` for the end of the move.
	var given: int = from.item
	var taken: int = to.item
	from.changed_item = taken
	_set_item(from.index, taken)
	from.item = 0
	_set_item(to.index, given)
	from.choice_move = 0
	to.choice_move = 0
	_buff_item(text_buffer_1, taken)
	_buff_item(text_buffer_2, given)
	if given != 0 and taken != 0:
		communication[CHOOSER] = B_MSG_ITEM_SWAP_BOTH
	else:
		communication[CHOOSER] = B_MSG_ITEM_SWAP_TAKEN if taken != 0 else B_MSG_ITEM_SWAP_GIVEN


func _c_tryrecycleitem(args: Array[int]) -> bool:
	var from: Gen3Battler = _user()
	active = attacker
	if from.used_item == 0 or from.item != 0:
		return _jump(args[0])
	last_item = from.used_item
	from.used_item = 0
	_set_item(attacker, last_item)
	return true


func _c_trycopyability(args: Array[int]) -> bool:
	if _foe().ability == ABILITY_NONE or _foe().ability == ABILITY_WONDER_GUARD:
		return _jump(args[0])
	_user().ability = _foe().ability
	last_ability = _foe().ability
	return true


func _c_tryswapabilities(args: Array[int]) -> bool:
	var own: int = _user().ability
	var other: int = _foe().ability
	if own == ABILITY_NONE and other == ABILITY_NONE or own == ABILITY_WONDER_GUARD or other == ABILITY_WONDER_GUARD or move_result & MOVE_RESULT_NO_EFFECT != 0:
		return _jump(args[0])
	_user().ability = other
	_foe().ability = own
	return true


func _c_forcerandomswitch(args: Array[int]) -> bool: # Whirlwind and Roar.
	if not _is(Type.TRAINER):
		_forces_out(args[0])
		return false
	var slots: Array = _slots(target)
	var ready: Array = slots.filter(func(slot: int) -> bool: return _row_alive(_party(target)[slot]))
	if ready.size() <= (2 if _is_double() and slots.size() == PARTY_SIZE else 1):
		return _jump(args[0])
	if not _forces_out(args[0]):
		return false
	var chosen: int = int(slots[_next() % slots.size()])
	while chosen == mons[target].party_index or _is_double() and chosen == mons[target ^ 2].party_index or not chosen in ready:
		chosen = int(slots[_next() % slots.size()])
	mons[target].switch_into = chosen
	return false


func _forces_out(failure: int) -> bool: # `TryDoForceSwitchOut`.
	var own: int = _user().level
	var other: int = _foe().level
	if own < other and ((_next() & 0xFF) * (own + other) >> 8) + 1 <= other / 4:
		script_at = failure
		return false
	script_at = _script("SuccessForceOut")
	return true
