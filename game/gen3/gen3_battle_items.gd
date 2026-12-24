class_name Gen3BattleItems
extends Gen3BattleCopies # Items used in place of a move: the player's, which the bag applies before the turn, and a trainer's, which their script does.

const INFATUATION: int = 0x80 # Bits of a `gItemEffect_*` that only a battle reads.
const DIRE_HIT: int = 0x30
const GUARD_SPEC: int = 0x80
const CONFUSION: int = 1
const SLEEP: int = 0x20
const STATUS_CURES: int = 0x3F
const HEALS_HP: int = 4
const HEALS_PP: int = 8
const STAT_BYTES: Array = [[0, 0x0F, 0, STAT_ATK], [1, 0x0F, 0, STAT_SPEED], [1, 0xF0, 4, STAT_DEF], [2, 0x0F, 0, STAT_SPATK], [2, 0xF0, 4, STAT_ACC]] # `[byte, mask, shift, stage]`, in the order `UseStatIncreaseItem` names them.
const BATTLE_STAGE_LIMIT: int = 12
const MIST_TURNS: int = 5
const CURE_TEXTS: Dictionary = {0x20: "woke_up", 0x10: "cured_poison", 0x08: "burn_healed", 0x04: "thawed", 0x02: "cured_paralysis", 0x01: "snapped_out"}
const LAST_BALL: int = 12
const ESCAPE_ITEMS: Array[int] = [ITEM_POKE_DOLL, ITEM_FLUFFY_TAIL]


func _use_battle_bytes(effect: PackedByteArray, user: int, helped: int) -> bool: # The half of `PokemonUseItemEffects` a party row knows nothing of; [param helped] is the battler the row stands for, or -1.
	var who: Gen3Battler = mons[user]
	var worked: bool = false
	if effect[0] & DIRE_HIT != 0 and who.status2 & STATUS2_FOCUS_ENERGY == 0:
		who.status2 |= STATUS2_FOCUS_ENERGY
		worked = true
	for row: Array in STAT_BYTES:
		var gained: int = (effect[row[0]] & int(row[1])) >> int(row[2])
		if gained != 0 and who.stages[row[3]] < BATTLE_STAGE_LIMIT:
			who.stages[row[3]] = mini(who.stages[row[3]] + gained, BATTLE_STAGE_LIMIT)
			worked = true
	if effect[3] & GUARD_SPEC != 0 and sides[_side(user)].mist_timer == 0:
		sides[_side(user)].mist_timer = MIST_TURNS
		worked = true
	return _clear_minds(effect, helped) or worked


func _clear_minds(effect: PackedByteArray, helped: int) -> bool:
	if helped < 0:
		return false
	var on: Gen3Battler = mons[helped]
	var before: int = on.status2
	if effect[0] & INFATUATION != 0:
		on.status2 &= ~STATUS2_INFATUATION
	if effect[3] & CONFUSION != 0:
		on.status2 &= ~STATUS2_CONFUSION
	var worked: bool = on.status2 != before
	if effect[3] & SLEEP != 0 and on.status1 & STATUS1_SLEEP != 0:
		on.status2 &= ~STATUS2_NIGHTMARE
	return worked


func _c_useitemonopponent(_args: Array[int]) -> bool: # Its healing is left to the script, as damage below zero.
	var who: Gen3Battler = mons[attacker]
	var effect: PackedByteArray = Gen3ItemEffect.row(data, last_item)
	if effect.is_empty():
		return true
	_use_battle_bytes(effect, attacker, attacker)
	var status: int = who.status1
	for bit: int in Gen3ItemEffect.CURES:
		if effect[3] & bit != 0:
			status &= ~int(Gen3ItemEffect.CURES[bit])
	_set_status(attacker, status)
	if effect[4] & HEALS_HP != 0 and who.hp != who.max_hp():
		var amount: int = effect[Gen3ItemEffect.ARGUMENTS]
		if amount == Gen3ItemEffect.HEAL_FULL:
			amount = who.max_hp() - who.hp
		move_damage = -amount
	return true


func _take_from_bag(user: int, answer: Dictionary) -> bool: # What the bag and party screens do with an item picked in battle; false when it was refused and said why.
	var item: int = int(answer.get("item", 0))
	last_item = item
	string_vars[1] = String(data.item(item).get("name", ""))
	_buff_words(text_buffer_2, String(setup.get("player_name", "")))
	if item == 0 or bag != null and not bag.has(item, 1):
		return false
	if item <= LAST_BALL:
		return _take_ball(item)
	if item in ESCAPE_ITEMS:
		if _is(Type.TRAINER):
			return _refuse_item("not_now")
		_spend(item)
		_say(_text("player_used"))
		return true
	if item == ITEM_POKE_FLUTE and engine == &"firered":
		return true
	var effect: PackedByteArray = Gen3ItemEffect.row(data, item)
	match int(_item(item)["battle_usage"]):
		1:
			return _give_medicine(user, item, effect, int(answer.get("party", mons[user].party_index)), int(answer.get("slot", 0)))
		2:
			return _boost(user, item, effect)
	return _refuse_item("not_now")


func _refuse_item(text: String) -> bool:
	_say(_text(text))
	return false


func _spend(item: int) -> void:
	if bag != null:
		bag.remove(item, 1)


func _take_ball(item: int) -> bool:
	if bool(setup.get("storage_full", false)):
		return _refuse_item("box_full")
	_spend(item)
	return true


func _boost(user: int, item: int, effect: PackedByteArray) -> bool: # `ItemUseInBattle_StatIncrease`; of several effects only the last is told.
	if effect.is_empty() or not _use_battle_bytes(effect, user, user):
		return _refuse_item("no_item_effect")
	Gen3ItemEffect.use(data, _row(user), item, 0, map_section, 0, true)
	_spend(item)
	potential_item_battler = user
	target = user
	var told: int = 0
	for row: Array in STAT_BYTES:
		if effect[row[0]] & int(row[1]) != 0:
			told = STRINGID_DEFENDERSSTATROSE
			_buff_stat(text_buffer_1, row[3])
			_buff_string(text_buffer_2, STRINGID_STATROSE)
	if effect[0] & DIRE_HIT != 0:
		told = STRINGID_PKMNGETTINGPUMPED
	if effect[3] & GUARD_SPEC != 0:
		told = STRINGID_PKMNSHROUDEDINMIST
	if told != STRINGID_DEFENDERSSTATROSE:
		attacker = user
	_message(told, user)
	return true


func _battler_of(side: int, slot: int) -> int: # The battler a party slot is out as, or -1.
	for battler: int in _knows_battlers(side):
		if mons[battler].party_index == slot:
			return battler
	return -1


func _give_medicine(user: int, item: int, effect: PackedByteArray, slot: int, move_slot: int) -> bool: # `ItemUseCB_Medicine` and `ItemUseCB_PPRecovery`.
	var row: Dictionary = parties[_side(user)][slot] if slot >= 0 and slot < PARTY_SIZE else {}
	if effect.is_empty() or row.is_empty() or bool(row["egg"]):
		return _refuse_item("no_item_effect")
	var helped: int = _battler_of(_side(user), slot)
	var before: int = int(row["hp"])
	var worked: bool = _use_battle_bytes(effect, user, helped)
	if not Gen3ItemEffect.use(data, row, item, move_slot, map_section, 0, worked):
		return _refuse_item("no_item_effect")
	if not item in [ITEM_BLUE_FLUTE, ITEM_YELLOW_FLUTE, ITEM_RED_FLUTE]:
		_spend(item)
	_refresh(user, helped, row, before)
	string_vars[0] = String(row["nickname"])
	if int(row["hp"]) != before:
		results["healed"] = 1 if before != 0 and helped >= 0 and _side(user) == PLAYER else int(results["healed"])
		string_vars[1] = str(int(row["hp"]) - before)
		_say(_text("hp_restored"))
	else:
		_say(_text(_cure_text(effect)))
	return true


func _refresh(user: int, helped: int, row: Dictionary, before: int) -> void: # A battler takes over what its party row gained; one brought back to life stands on the field again, and anyone else may now fill the empty place.
	if before == 0 and int(row["hp"]) != 0:
		absent &= ~_bit(helped if helped >= 0 else user ^ 2)
	if helped < 0:
		return
	var who: Gen3Battler = mons[helped]
	var status: int = who.status1
	if before == 0:
		_load_battler(who)
		_throw_out(helped, {"revived": true})
		return
	who.hp = int(row["hp"])
	who.status1 = int(row["status"])
	for slot: int in (row["pp"] as Array).size():
		if _is_permanent(helped, slot):
			who.pp[slot] = int(row["pp"][slot])
	if who.hp != before:
		_emit("hp", {"battler": helped, "from": before, "to": who.hp, "max": who.max_hp()})
	if who.status1 != status:
		_show_status(helped)


func _cure_text(effect: PackedByteArray) -> String: # `GetMedicineItemEffectMessage` for what `GetItemEffectType` calls the item.
	var cures: int = effect[3] & STATUS_CURES
	if CURE_TEXTS.has(cures):
		return CURE_TEXTS[cures]
	if cures != 0:
		return "healthy"
	if effect[0] & INFATUATION != 0:
		return "over_love"
	return "pp_restored" if effect[4] & HEALS_PP != 0 else "no_item_effect"
