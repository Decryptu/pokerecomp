class_name Gen4BattleStage
extends Gen4BattleBag

## Script commands that show something: Pokémon, trainers and health boxes coming and going, texts,
## animations, HP, faints, sounds and money. Each turns into rows for the screen.

const FORCED_ANIMATIONS: Array[int] = [BATTLE_ANIMATION_SUB_OUT, BATTLE_ANIMATION_SUB_IN, BATTLE_ANIMATION_SUBSTITUTE_OUT, BATTLE_ANIMATION_SUBSTITUTE_IN]
const INSTANT_ZERO: int = 32767 ## `HP_CALC_INSTANT_ZERO`: the bar goes straight to nothing.
const PENALTIES: Array[int] = [2, 4, 6, 9, 12, 16, 20, 25, 30] ## By the number of badges.
const DEFAULT_PRIZE_ROW: int = 2 ## Where HeartGold and SoulSilver look when a class has no prize.
const BOX_DELAY: int = 4 ## Frames between two health boxes.
const FAINT_LEVEL_GAP: int = 30
const RECALL_TEXTS: Array = [[0, 984], [24, 985], [49, 988], [74, 986], [100, 987]] ## The share of the foe's HP taken since the last switch.
const SEND_OUT_TEXTS: Array = [[99, 982], [324, 983], [549, 981], [774, 980], [1000, 979]] ## The foe's HP in thousandths.


func _cmd_play_encounter_animation() -> void:
	_emit("intro")


func _cmd_set_pokemon_encounter() -> void:
	var selector: int = _read()
	for battler: int in _group(selector):
		if selector != BTLSCR_PLAYER:
			_emit("encounter", {"battler": battler, "mon": _look(battler)})
			_see(battler)


func _cmd_pokemon_slide_in() -> void:
	_bring_in("appear", _read())


func _cmd_pokemon_send_out() -> void:
	_bring_in("send_out", _read())


func _bring_in(kind: String, selector: int) -> void:
	for battler: int in _group(selector):
		if selector != BTLSCR_ALL_BATTLERS and _side(battler) != 0:
			_clear_side_exp(battler)
			_flag_exp(battler)
		_emit(kind, {"battler": battler, "mon": _look(battler)})
		_see(battler)
		if _side(battler) == 0:
			_take_part(battler)
	if selector != BTLSCR_ALL_BATTLERS and _side(_group(selector)[0]) == 0:
		_flag_exp(1)
		_flag_exp(3)


func _see(battler: int) -> void: ## `BattleSystem_DexFlagSeen`.
	var with_partner: bool = battle_type == BATTLE_TYPE_AI_PARTNER or battle_type == BATTLE_TYPE_TRAINER_WITH_AI_PARTNER
	var mon: Dictionary = _party_mon(battler, mons[battler].party_slot)
	if battle_type & BATTLE_TYPE_FRONTIER_LINK == 0 and (_side(battler) != 0 or with_partner):
		(results["seen"] as Array).append(mon)
	elif _side(battler) == 0 and int(mon.get("species", 0)) == SPECIES_BURMY:
		(results["seen"] as Array).append(mon)
		(results["own_forms"] as Array).append(int(mon.get("form", 0)))


func _take_part(battler: int) -> void: ## `BattleSystem_GetBattleParticipantMask`.
	if _is_player(battler):
		results["participants"] = int(results["participants"]) | 1 << mons[battler].party_slot


func _cmd_recall_pokemon() -> void:
	var selector: int = _read()
	for battler: int in _group(selector):
		if selector != BTLSCR_ENEMY or switching_mask & 1 << battler == 0:
			_emit("recall", {"battler": battler, "mon": _look(battler)})


func _cmd_delete_pokemon() -> void:
	_emit("delete", {"battler": _read_who()})


## The trainers a command speaks to. Two Pokémon of one trainer have only one, except where [param strict] is false in a tag battle.
func _trainers_of(selector: int, sliding_in: bool) -> Array[int]:
	var pair: bool = battle_type & BATTLE_TYPE_DOUBLES != 0 and (sliding_in or battle_type & BATTLE_TYPE_2VS2 == 0)
	var out: Array[int] = _group(selector)
	if not pair or out.size() < 2 or selector == BTLSCR_ENEMY and battle_type & BATTLE_TYPE_TAG != 0 and not sliding_in:
		return out
	return out.slice(0, 2 if selector == BTLSCR_ALL_BATTLERS else 1)


func _cmd_set_trainer_encounter() -> void:
	var selector: int = _read()
	var who: Array[int] = _trainers_of(selector, false)
	if selector == BTLSCR_ALL_BATTLERS and battle_type & BATTLE_TYPE_TAG != 0:
		who = [0, 1, 3]
	for battler: int in who:
		_emit("trainer", _trainer_row(battler))


func _trainer_row(battler: int) -> Dictionary:
	var trainer: Dictionary = trainers[_seat(battler)]
	return {
		"battler": battler, "class": int(trainer.get("class", 0)), "name": String(trainer.get("name", "")), "class_name": String(trainer.get("class_name", "")),
		"female": bool(trainer.get("female", false)),
	}


func _cmd_throw_pokeball() -> void:
	var who: Array[int] = _trainers_of(_read(), false)
	var manner: int = _read()
	for battler: int in who:
		_emit("trainer_throw", {"battler": battler, "manner": manner, "ball": mons[battler].ball})


func _cmd_trainer_slide_out() -> void:
	for battler: int in _trainers_of(_read(), false):
		_emit("trainer_slide", {"battler": battler, "out": true, "position": 0})


func _cmd_trainer_slide_in() -> void:
	var who: Array[int] = _trainers_of(_read(), true)
	var position: int = _read()
	for battler: int in who:
		var row: Dictionary = _trainer_row(battler)
		row.merge({"out": false, "position": position})
		_emit("trainer_slide", row)


func _cmd_background_slide_in() -> void:
	for battler: int in battler_count:
		_emit("panel", {"battler": battler})


func _cmd_health_box_slide_in() -> void:
	_show_boxes(_read(), 0)


func _cmd_health_box_slide_in_delay() -> void:
	var selector: int = _read()
	_show_boxes(selector, 0 if selector == BTLSCR_ALL_BATTLERS else BOX_DELAY)


func _show_boxes(selector: int, step: int) -> void:
	var delay: int = 0
	for battler: int in _group(selector):
		_show_box(battler, delay)
		delay += step


func _show_box(battler: int, delay: int) -> void:
	mons[battler].shown_hp = mons[battler].hp
	_emit("healthbox", {"battler": battler, "shown": true, "delay": delay, "panel": _panel(battler)})


func _cmd_health_box_slide_out() -> void:
	var selector: int = _read()
	for battler: int in _group(selector):
		if selector != BTLSCR_PLAYER or switching_mask & 1 << battler == 0:
			_emit("healthbox", {"battler": battler, "shown": false, "delay": 0})


func _refresh_box(battler: int) -> void: ## `BattleController_EmitRefreshHPGauge`.
	mons[battler].shown_hp = mons[battler].hp
	_emit("healthbox_refresh", {"battler": battler, "panel": _panel(battler)})


func _cmd_print_attack_message() -> void:
	if status_mask & SYSCTL_SKIP_ATTACK_MESSAGE == 0:
		var side: int = _side(attacker) * (1 + int(battle_type & BATTLE_TYPE_TRAINER != 0))
		var texts: PackedStringArray = data.gen4_names(&"attack_messages")
		var entry: int = move_cur * 3 + side
		_emit("message", {"text": Gen4Text.filled(texts[entry], {0: _nickname(_nickname_tag(attacker))}) if entry < texts.size() else "",
			"bank": Gen4Records.bank_number(data.id, &"attack_messages"), "entry": entry})
	status_mask |= SYSCTL_SKIP_ATTACK_MESSAGE
	status_mask_2 |= SYSCTL_ATTACK_MESSAGE_SHOWN


func _cmd_print_message() -> void:
	var made: Dictionary = _read_message()
	_message(made["id"], made["tags"], made["params"])


func _cmd_print_global_message() -> void:
	var made: Dictionary = _read_message()
	_message(made["id"], int(made["tags"]) | TAG_GLOBAL_MESSAGE, made["params"])


func _cmd_print_buffered_message() -> void:
	_print_buffer()


func _cmd_buffer_message() -> void:
	msg_buffer = _read_message()


func _cmd_buffer_local_message() -> void:
	var battler: int = _read_who()
	var made: Dictionary = _read_message()
	_message(made["id"], int(made["tags"]) | TAG_SIDE_LOCAL_MESSAGE, made["params"], battler)


func _cmd_play_move_animation() -> void:
	var move: int = msg_move if _read() == BTLSCR_MSG_TEMP else move_cur
	_play_move(move, attacker, defender)


func _cmd_play_move_animation_on_mons() -> void:
	var move: int = msg_move if _read() == BTLSCR_MSG_TEMP else move_cur
	var from: int = _read_who()
	_play_move(move, from, _read_who())


func _play_move(move: int, from: int, to: int) -> void:
	if status_mask & SYSCTL_PLAYED_MOVE_ANIMATION == 0 and animations_on or move == MOVE_TRANSFORM:
		status_mask |= SYSCTL_PLAYED_MOVE_ANIMATION
		_animation(move, 0, from, to)
	if not animations_on:
		_call_script(&"sub_seq", SUB_WAIT_MOVE_ANIMATION)


func _animation(move: int, effect: int, from: int, to: int) -> void: ## `BattleController_SetMoveAnimation`.
	var looks: Array = []
	for battler: int in battler_count:
		looks.append(_look(battler))
	_emit("animation", {
		"move": move, "effect": effect, "attacker": from, "defender": to, "damage": damage, "power": move_power if move_power != 0 else _move(move).power,
		"friendship": mons[from].friendship, "weather": field_mask if _weather_counts() else 0, "chance": move_effect_chance, "terrain": terrain, "mons": looks,
	})


func _cmd_flicker_mon() -> void:
	_emit("flicker", {"battler": _read_who()})


func _cmd_update_health_bar_value() -> void:
	var battler: int = _read_who()
	var who: Gen4Battler = mons[battler]
	hit_damage = -who.hp if who.hp + hp_calc <= 0 else hp_calc
	if hit_damage < 0:
		who.total_damage -= hit_damage
	who.hp = clampi(who.hp + hp_calc, 0, who.max_hp())
	_copy_to_party(battler)


func _cmd_update_health_bar() -> void:
	var battler: int = _read_who() # The bar moves before the points do.
	_show_hp(battler, 0 if hp_calc == INSTANT_ZERO else clampi(mons[battler].hp + hp_calc, 0, mons[battler].max_hp()))


func _show_hp(battler: int, to: int) -> void: ## `BattleController_EmitUpdateHPGauge`.
	var who: Gen4Battler = mons[battler]
	_emit("hp", {"battler": battler, "from": who.shown_hp, "to": to, "max": who.max_hp()})
	who.shown_hp = to


func _cmd_try_faint_mon() -> void:
	var battler: int = _read_who()
	if mons[battler].hp != 0:
		return
	fainted_mon = battler
	status_mask |= 1 << battler + SYSCTL_MON_FAINTED_SHIFT
	mons[battler].total_fainted += 1
	if _side(battler) != 0:
		return
	var foe: Gen4Battler = mons[1]
	if battler_count > 2 and mons[3].level > foe.level:
		foe = mons[3]
	Gen4Mon.adjust_friendship(data, _party_mon(battler, mons[battler].party_slot),
		Gen4Mon.Friendship.BATTLE_FAINT_STRONG if foe.level - mons[battler].level >= FAINT_LEVEL_GAP else Gen4Mon.Friendship.BATTLE_FAINT, map_header, random)


func _cmd_play_faint_animation() -> void:
	_emit("faint", {"battler": fainted_mon, "mon": _look(fainted_mon)})
	status_mask &= ~(1 << fainted_mon + SYSCTL_MON_FAINTED_SHIFT)
	status_mask_2 |= 1 << fainted_mon + SYSCTL_PAYOUT_EXP_SHIFT
	mons[fainted_mon].actions[ACTION_PICK_COMMAND] = CONTROL_MOVE_END
	_clean_up_fainted(fainted_mon)


func _cmd_wait_button_ab_time() -> void:
	_emit("wait", {"frames": _read(), "skippable": true})


func _cmd_wait_time() -> void:
	_emit("wait", {"frames": _read(), "skippable": false})


func _cmd_play_sound() -> void:
	var battler: int = _read_who()
	_emit("sound", {"battler": battler, "id": _read()})


func _cmd_play_move_hit_sound() -> void:
	var strength: int = 2 if move_status & MOVE_STATUS_SUPER_EFFECTIVE != 0 else int(move_status & MOVE_STATUS_NOT_VERY_EFFECTIVE != 0)
	_emit("hit_sound", {"battler": _read_who(), "strength": strength})


func _cmd_play_bgm() -> void:
	var battler: int = _read_who()
	_emit("music", {"battler": battler, "id": _read()})


func _cmd_fade_out_battle() -> void:
	_emit("fade_out")


func _cmd_toggle_vanish() -> void:
	var battler: int = _read_who()
	_emit("vanish", {"battler": battler, "on": _read() != 0, "mon": _look(battler)})


func _cmd_set_health_box_status_icon() -> void:
	var battler: int = _read_who()
	_emit("status", {"battler": battler, "condition": _read()})


func _cmd_print_trainer_message() -> void:
	var battler: int = _read_who()
	_print_trainer_line(battler, _read())


func _cmd_print_buffered_trainer_message() -> void:
	_print_trainer_line(_read_who(), msg_temp)


func _cmd_play_battle_animation() -> void:
	var battler: int = _read_who()
	_play_effect(battler, battler, _read())


func _cmd_play_battle_animation_on_mons() -> void:
	var from: int = _read_who()
	var to: int = _read_who()
	_play_effect(from, to, _read())


func _cmd_play_battle_animation_from_var() -> void:
	var battler: int = _read_who()
	_play_effect(battler, battler, _var(_read()))


func _play_effect(from: int, to: int, effect: int) -> void:
	if (animations_on or effect in FORCED_ANIMATIONS) and _shows_effect(from, effect):
		_animation(0, effect, from, to)


func _name_trainer(entry: int, linked: int, tags: int, params: Array) -> void: ## Another player's class goes unsaid, in the [param linked] text.
	if battle_type & (BATTLE_TYPE_LINK | BATTLE_TYPE_FRONTIER) != BATTLE_TYPE_LINK:
		_message(entry, tags, params)
		return
	var format: String = TAG_FORMATS[tags]
	_message(linked, TAG_FORMATS.find(format.replace("k", "")), range(params.size()).filter(func(at: int) -> bool: return format[at] != "k").map(func(at: int) -> int: return params[at]))


func _one_against_one() -> bool: ## Only then a Pokémon is cheered on, and not before another player.
	return battler_count == 2 and battle_type & BATTLE_TYPE_LINK == 0


func _cmd_print_recall_message() -> void: ## `LoadRecallMessage`.
	var battler: int = _read_who()
	if _side(battler) != 0:
		_name_trainer(989, 990, TAG_TRCLASS_TRNAME_NICKNAME, [battler, battler, _nickname_tag(battler)])
		return
	var taken: int = (hp_temp - mons[1].hp) * 100 / hp_temp & 0xFFFF if hp_temp != 0 else 0
	_message(_text_up_to(RECALL_TEXTS, taken) if _one_against_one() else 985, TAG_NICKNAME, [_nickname_tag(battler)])


func _cmd_print_send_out_message() -> void: ## `LoadSendOutMessage`.
	var battler: int = _read_who()
	if _side(battler) != 0:
		_name_trainer(972, 974, TAG_TRCLASS_TRNAME_NICKNAME, [battler, battler, _nickname_tag(battler)])
		return
	var left: int = mons[1].hp * 1000 / mons[1].max_hp() if mons[1].hp != 0 else 1000
	_message(_text_up_to(SEND_OUT_TEXTS, left) if _one_against_one() else 979, TAG_NICKNAME, [_nickname_tag(battler)])


static func _text_up_to(rows: Array, value: int) -> int:
	for row: Array in rows:
		if value <= int(row[0]):
			return row[1]
	return rows.back()[1]


func _cmd_print_encounter_message() -> void: ## `LoadBattleStartMessage`.
	_read()
	if battle_type & (BATTLE_TYPE_TAG | BATTLE_TYPE_2VS2) != 0:
		_name_trainer(992, 971, TAG_TRCLASS_TRNAME_TRCLASS_TRNAME, [1, 1, 3, 3])
	else:
		_name_trainer(969, 970, TAG_TRCLASS_TRNAME, [1, 1])


func _cmd_print_first_send_out_message() -> void: ## `LoadLeadMonMessage`.
	var battler: int = _read_who()
	var first: int = battler if battler_count == 2 or _side(battler) != 0 else 0
	var second: int = first ^ 2 if battler_count > 2 else first
	var names: Array = [_nickname_tag(first), _nickname_tag(second)]
	if _side(battler) != 0:
		if battle_type & (BATTLE_TYPE_TAG | BATTLE_TYPE_2VS2) != 0:
			_name_trainer(991, 976, TAG_TRCLASS_TRNAME_NICKNAME_TRCLASS_TRNAME_NICKNAME, [first, first, names[0], second, second, names[1]])
		elif battler_count > 2:
			_name_trainer(973, 975, TAG_TRCLASS_TRNAME_NICKNAME_NICKNAME, [first, first, names[0], names[1]])
		else:
			_name_trainer(972, 974, TAG_TRCLASS_TRNAME_NICKNAME, [first, first, names[0]])
	elif battle_type & BATTLE_TYPE_2VS2 != 0:
		_name_trainer(993, 977, TAG_TRCLASS_TRNAME_NICKNAME_NICKNAME, [battler ^ 2, battler ^ 2, _nickname_tag(battler ^ 2), _nickname_tag(battler)])
	elif battler_count > 2:
		_message(978, TAG_NICKNAME_NICKNAME, names)
	else:
		_message(979, TAG_NICKNAME, [names[0]])


func _cmd_pay_prize_money() -> void:
	var amount: int = 0
	if result_mask == BATTLE_RESULT_WIN:
		amount = _prize(1)
		if battle_type & BATTLE_TYPE_TAG != 0 or battle_type == BATTLE_TYPE_TRAINER_WITH_AI_PARTNER:
			amount += _prize(3)
		_give_money(amount)
	else:
		var highest: int = 0
		for mon: Dictionary in _party(0):
			highest = maxi(highest, int(mon["level"]) if _is_mon(mon) else 0)
		amount = mini(highest * 4 * PENALTIES[mini(badges, PENALTIES.size() - 1)], int(setup.get("money", 0)))
		_give_money(-amount)
	msg_temp = amount


func _prize(battler: int) -> int: ## `BattleScript_CalcPrizeMoney`: the last Pokémon's level counts.
	var party: Array = trainers[battler].get("party", [])
	var level: int = int(party.back()["level"]) if not party.is_empty() else 0
	var multiplier: int = _prize_multiplier(int(trainers[battler].get("class", 0)))
	var shared: bool = battle_type & BATTLE_TYPE_TAG != 0 or battle_type == BATTLE_TYPE_TRAINER_WITH_AI_PARTNER
	return level * 4 * prize_mul * (2 if battle_type & BATTLE_TYPE_DOUBLES != 0 and not shared else 1) * multiplier


func _prize_multiplier(kind: int) -> int:
	var table: PackedByteArray = files.member(&"table/trainer_prizes")
	if family != &"heartgold":
		return table[kind] if kind < table.size() else 0
	for at: int in range(0, table.size() - 3, 4):
		if table.decode_u16(at) == kind:
			return table.decode_u16(at + 2)
	return table.decode_u16(DEFAULT_PRIZE_ROW * 4 + 2) if table.size() >= (DEFAULT_PRIZE_ROW + 1) * 4 else 0


func _give_money(amount: int) -> void:
	if amount != 0:
		setup["money"] = int(setup.get("money", 0)) + amount
		results["money"] = int(results["money"]) + amount
		_emit("money", {"change": amount})


func _cmd_add_pay_day_money() -> void:
	msg_temp = mini(pay_day * prize_mul, 0xFFFF)
	_give_money(msg_temp)


func _cmd_set_mosaic() -> void:
	var battler: int = _read_who()
	var size: int = _read()
	_emit("mosaic", {"battler": battler, "size": size, "wait": _read()})


func _cmd_change_form() -> void:
	var battler: int = _read_who()
	_emit("form", {"battler": battler, "mon": _look(battler)})


func _cmd_restore_sprite() -> void:
	_cmd_change_form()


func _cmd_refresh_sprite() -> void:
	_cmd_change_form()


func _cmd_set_battle_background() -> void:
	_emit("background", {"terrain": terrain})


func _cmd_show_battle_start_party_gauge() -> void:
	_party_gauge(true, true)


func _cmd_hide_battle_start_party_gauge() -> void:
	_party_gauge(false, true)


func _cmd_show_party_gauge() -> void:
	_party_gauge(true, false)


func _cmd_hide_party_gauge() -> void:
	_party_gauge(false, false)


func _party_gauge(shown: bool, starting: bool) -> void: ## The balls of a side's party.
	var battler: int = _read_who()
	_emit("party_gauge", {"battler": battler, "shown": shown, "starting": starting, "balls": _party_balls(battler)})


func _party_balls(battler: int) -> Array[int]: ## `PartyGaugeData_New`: 0 no Pokémon, 1 well, 2 fainted, 3 ailing. Two trainers show three each.
	var out: Array[int] = [0, 0, 0, 0, 0, 0]
	var two: bool = _side(battler) != 0 and (battle_type & BATTLE_TYPE_TAG != 0 or battle_type == BATTLE_TYPE_TRAINER_WITH_AI_PARTNER) \
			or battle_type == BATTLE_TYPE_FRONTIER_WITH_AI_PARTNER
	if two:
		_fill_balls(out, battler | 2, 0)
		_fill_balls(out, battler & 1, 3)
	else:
		_fill_balls(out, _seat(battler), 0)
	return out


func _fill_balls(out: Array[int], battler: int, at: int) -> void:
	var party: Array = _party(battler)
	for slot: int in mons[battler].party_order:
		if slot < party.size() and _is_mon(party[slot]) and at < out.size():
			out[at] = 2 if int(party[slot]["hp"]) == 0 else 3 if int(party[slot]["status"]) != 0 else 1
			at += 1


func _cmd_increment_game_record() -> void:
	var battler: int = _read_who()
	var kind: int = _read()
	_record(battler, kind, _read())


func _cmd_sprite_to_oam() -> void:
	_sprite_kind(true)


func _cmd_oam_to_sprite() -> void:
	_sprite_kind(false)


func _sprite_kind(object: bool) -> void:
	for battler: int in _group(_read()):
		_emit("sprite_kind", {"battler": battler, "object": object})
