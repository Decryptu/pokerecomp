class_name Gen4ScriptJohto
extends Gen4ScriptCommands
## The script commands of Johto's own errands: apricorns and Kurt, mother's savings and presents, who is met on
## the phone, and gifts with a letter or a past.

const LINES: Array[int] = [752, 211, 30, 435] ## The clerks' texts (`ov01_022067C8`).
enum Boughs { STANDS, SHAKES, LETS_GO } ## What an apricorn tree does, as its pace.
const REACH_FRAMES: int = 25
const SHAKE_FRAMES: int = 32
const LET_GO_FRAMES: int = 8
const FALLING: int = 270 ## `SPRITE_BONMI_R`, the first colour.
const FALLS_FROM: int = 12
const FALL: Array[int] = [4, 3, 3, 2, 2, 1, 1, 0, 0, -1, -2, -3, -4, -5, -6, -7] ## `sApricornJumpDy`
const UNIT: int = 4096
const APRICORNS: int = 7
const APRICORNS_TEXT: Array[int] = [21, 7]
const MOST_APRICORNS: int = 99
const STAND_OWNERS: int = 14 ## Lines of the apricorns' texts, as the next.
const JUICES: int = 19
const KURTS_BALLS: Array[int] = [493, 498, 494, 497, 496, 492, 495] ## By colour (`_020F68D0`).
const POKE_BALL: int = 4
const CONTACT: int = 20 ## Bytes of a row of the phone book.
const NOBODY: int = 0xFF
const CHERI_BERRY: int = 149
const PASSWORDS: Array[int] = [0x4033, 30, 40] ## Buena's word of the day: its variable, how many there are, and the first line of texts.
const KENYA: int = 7 ## Its number among the trades.
const TOGEPI: int = 175
const TOGEPI_FAMILY: Array[int] = [175, 176, 468]
const EXTRASENSORY: int = 326
const FROM_MR_POKEMON: int = 13 ## Of the places gifts come from.
const PICHU: int = 172
const PICHU_LEVEL: int = 30
const PICHU_MOVES: Array[int] = [0x10E, 0x158, 0xCF, 0xDC]
const LEAVES: int = 5
const LUCKY: Array[int] = [0x15, 0x2A, 0x33] ## Suction Cups, Magnet Pull, Keen Eye.
const BLESSED: Array[int] = [0x20, 0x69] ## Serene Grace, Super Luck.
const LUCK: int = 5
const ROCK_ODDS: Array[int] = [25, 45, 55, 65, 75, 85, 95, 100] ## Below which each place of a rock's list is drawn.
const ROCK_TABLES: Array[StringName] = [&"table/smash_items", &"table/smash_items_alph", &"table/smash_items_cliff"]


func _party() -> Gen4ScriptParty:
	return host.helper(Gen4ScriptParty) as Gen4ScriptParty


func _names() -> Gen4ScriptNames:
	return host.helper(Gen4ScriptNames) as Gen4ScriptNames


func _gear() -> Dictionary:
	return (host.helper(Gen4ScriptGold) as Gen4ScriptGold).gear()


func cmd_get_std_msg_naix(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], LINES[values[0]] if values[0] < LINES.size() else 0)
	return false


# --- Apricorns -------------------------------------------------------------------------------------------------

func _apricorns() -> Dictionary: ## How many by colour.
	return state.extra.get_or_add("apricorns", {})


func _at_kurts() -> Array: ## The colour he works on, and how many.
	return state.extra.get_or_add("kurt", [0, 0])


func cmd_anim_apricorn_tree(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(_shake.bind(host.target, values[0]))
	return true


func _shake(tree: Gen4Object, into: int) -> void: ## `Task_AnimApricornTree`
	var fruit: int = field.berries.apricorn(tree)
	set_result(into, fruit >= 0)
	if fruit < 0:
		return
	field.player.put_on(Gen4FieldPlayer.Dress.SHAKE)
	await field.wait(REACH_FRAMES)
	field.player.dress()
	tree.set_pace(Boughs.SHAKES)
	field.sound(&"SEQ_SE_GS_KI_YURERU")
	await field.wait(SHAKE_FRAMES)
	field.berries.picked().append(tree.data[0])
	tree.set_pace(Boughs.LETS_GO)
	await field.wait(LET_GO_FRAMES)
	await _fall(fruit)
	tree.set_pace(Boughs.STANDS)


func _fall(fruit: int) -> void: ## `DoApricornJump`: off the tree, towards the player.
	var player: Gen4Object = field.player.body
	var back: Vector2i = -Gen4Object.STEPS[player.facing]
	var apricorn := Gen4Object.new()
	apricorn.map = field.map
	apricorn.gfx = FALLING + fruit
	apricorn.put(player.ahead(player.facing), Gen4Object.Way.SOUTH)
	field.crowd.adopt(apricorn)
	field.settle(apricorn)
	apricorn.position.y += FALLS_FROM * UNIT
	field.sound(&"SEQ_SE_GS_FW255E")
	for up: int in FALL:
		apricorn.position += Vector3i(back.x, up, back.y) * UNIT
		await field.ticked
	field.crowd.remove(apricorn)


func _fruit_of(tree: Gen4Object) -> int:
	return maxi(field.files.member(&"table/tree_apricorns")[tree.data[0]] - 1, 0)


func cmd_apricorn_tree_get_apricorn(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _fruit_of(host.target))
	return false


func cmd_give_apricorn_from_tree(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var held: int = _apricorns().get(values[0], 0)
	var fits: bool = held + values[1] <= MOST_APRICORNS
	if fits:
		_apricorns()[values[0]] = held + values[1]
	set_result(values[2], fits)
	return false


func cmd_buffer_apricorn_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _names().write(values[0], field.line(APRICORNS_TEXT[0], APRICORNS_TEXT[1] + (values[1] if values[1] < APRICORNS else 0)))


func cmd_get_total_apricorn_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _apricorns().values().reduce(func(sum: int, more: Variant) -> int: return sum + int(more), 0))
	return false


func cmd_get_kurt_quantity(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], int(_at_kurts()[1]))
	return false


func cmd_clear_kurt_apricorn(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	state.extra["kurt"] = [0, 0]
	return false


func cmd_get_kurt_ball(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var colour: int = int(_at_kurts()[0])
	set_result(values[0], KURTS_BALLS[colour] if colour < APRICORNS else POKE_BALL)
	return false


func cmd_open_apricorn_box_for_kurt(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Answered with the colour and how many are left with him.
	field.run_task(func() -> void:
		var told: Variant = await field.ask({"kind": "screen", "screen": "apricorns", "give": true})
		var given: Array = told if told is Array and int(told[1]) > 0 else []
		if not given.is_empty():
			state.extra["kurt"] = given
			_apricorns()[int(given[0])] = maxi(int(_apricorns().get(int(given[0]), 0)) - int(given[1]), 0))
	return true


func cmd_mix_aprijuice(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ScrCmd_740`: a stand's juice is drunk; whether it was.
	var number: int = values[0]
	field.run_task(func() -> void:
		var drunk: Variant = await field.ask({"kind": "screen", "screen": "aprijuice", "juice": number})
		set_result(values[1], int(drunk == true)))
	return true


func cmd_aprijuice_label(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ScrCmd_741`: whose juice a stand has, what it is and what it costs.
	var number: int = values[0] + Gen4HeartGoldAprijuice.STANDS.size()
	var juice: Dictionary = Gen4HeartGoldAprijuice.served(state, number)
	if juice.is_empty():
		number = (field.clock.weekday() + 2 * values[0]) % Gen4HeartGoldAprijuice.STANDS.size()
		juice = Gen4HeartGoldAprijuice.served(state, number)
	var price: int = Gen4HeartGoldAprijuice.price(juice)
	var owner: String = String(juice["name"]) if juice.has("name") else field.line(APRICORNS_TEXT[0], STAND_OWNERS + number)
	var rows: Array = [owner, field.line(APRICORNS_TEXT[0], JUICES + Gen4HeartGoldAprijuice.named(juice["flavours"])),
			str(price), str(Gen4HeartGoldAprijuice.strength(juice["flavours"])), str(int(juice["mild"]))]
	for slot: int in rows.size():
		_names().write(slot, rows[slot])
	set_result(values[1], number)
	set_result(values[2], price)
	set_result(values[3], int(juice["value"]))
	return false


# --- Mother ----------------------------------------------------------------------------------------------------

func _goods() -> Gen4ScriptGoods:
	return host.helper(Gen4ScriptGoods) as Gen4ScriptGoods


func _savings() -> int:
	return _goods().held("savings")


func cmd_check_bank_balance(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _savings() >= values[1])
	return false


func cmd_bank_or_wallet_is_full(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], (_savings() if values[0] == 0 else state.money) >= Gen4State.MAX_MONEY)
	return true


func cmd_show_bank_box(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _goods().show_purse("savings", values[0], values[1])


func cmd_update_bank_box(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _goods().refresh_purse()


func cmd_hide_bank_box(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _goods().close_purse()


func cmd_bank_transaction(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `BankTransaction`: 0 to save, 1 to take back.
	field.run_task(_move_money.bind(values[0] == 0, values[1]))
	return true


func _move_money(saves: bool, into: int) -> void:
	var from: int = state.money if saves else _savings()
	var most: int = mini(from, Gen4State.MAX_MONEY - (_savings() if saves else state.money))
	var told: Variant = await field.ask({"kind": "amount", "most": most, "saves": saves})
	var sum: int = clampi(int(told) if told is int or told is float else 0, 0, most)
	set_result(into, sum == 0)
	state.money += -sum if saves else sum
	_gear()["savings"] = _savings() + (sum if saves else -sum)


func _presents() -> Array: ## Rows of an item and how many, the oldest first.
	return _gear().get_or_add("presents", [])


func cmd_peek_mom_gift(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var next: Array = _presents()[0] if not _presents().is_empty() else [0, 0]
	set_result(values[0], int(next[0]))
	set_result(values[1], int(next[1]))
	return false


func cmd_take_mom_gift(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	_presents().pop_front()
	return false


func cmd_mom_gift_check(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], not _presents().is_empty())
	return false


# --- The phone and the radio -----------------------------------------------------------------------------------

func _contact(trainer: int) -> int: ## Where the phone book has somebody, or -1.
	var book: PackedByteArray = field.files.member(&"pmtel_book.dat")
	for at: int in range(4, book.size() - CONTACT + 1, CONTACT):
		if book.decode_u16(at + 4) == trainer:
			return at
	return -1


func cmd_load_phone_dat(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `LoadPhoneBookEntryI`, kept for the commands below.
	var at: int = _contact(values[0])
	field.memory["contact"] = at
	set_result(values[1], field.files.member(&"pmtel_book.dat")[at] if at >= 0 else NOBODY)
	return false


func cmd_get_phone_contact_msg_ids(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var at: int = int(field.memory.get("contact", -1))
	var who: int = field.files.member(&"pmtel_book.dat")[at] if at >= 0 else NOBODY
	set_result(values[1], field.files.member(&"table/phone_texts").decode_u16(who * 2) if at >= 0 else 0)
	set_result(values[2], (values[0] if values[0] <= 4 else 0) + 1 if at >= 0 else 0)
	return at < 0


func cmd_get_phone_contact_random_gift_berry(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var at: int = int(field.memory.get("contact", -1))
	var gift: int = field.files.member(&"pmtel_book.dat").decode_u16(at + 8) if at >= 0 else 0
	set_result(values[0], CHERI_BERRY + state.random.next() % 10 if gift == CHERI_BERRY else gift)
	return false


func cmd_get_phone_contact_gift_item(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Promised on the phone.
	var promised: Dictionary = _gear().get_or_add("gifts", {})
	var at: int = int(field.memory.get("contact", -1))
	var who: int = field.files.member(&"pmtel_book.dat")[at] if at >= 0 else NOBODY
	set_result(values[0], int(promised.get(who, 0)))
	promised.erase(who)
	return false


func cmd_clear_phone_rematch(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	(_gear().get_or_add("rematches", {}) as Dictionary).erase(values[0])
	return false


func cmd_get_buenas_password(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var word: int = state.variable(PASSWORDS[0]) % PASSWORDS[1]
	set_result(values[0], PASSWORDS[2] + word / 3 * 3)
	set_result(values[1], word % 3)
	return false


# --- Gifts -----------------------------------------------------------------------------------------------------

func cmd_give_loan_mon(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `NPCTrade_MakeAndGiveLoanMon`
	if state.party.size() < Gen4State.MOST_PARTY:
		var lent: Dictionary = (host.helper(Gen4ScriptMoves) as Gen4ScriptMoves).lent(values[0], values[1])
		if values[0] == KENYA:
			lent["mail"] = _kenya().kept()
		state.party.append(lent)
		field.own(lent)
	return false


func cmd_check_return_loan_mon(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `NPCTrade_CanGiveUpLoanMon`
	var mon: Dictionary = _party().mon(values[1])
	var why: int = 0
	if not (host.helper(Gen4ScriptMoves) as Gen4ScriptMoves).is_lent(mon, values[0]):
		why = 1
	elif int(mon.get("capsule", 0)) != 0:
		why = 3
	elif field.able_mons() < 2:
		why = 4
	elif int(mon.item) != 0:
		why = 2
	set_result(values[2], why)
	return false


func cmd_return_loan_mon(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.party.remove_at(values[0])
	return false


func _holds_mail(mon: Dictionary) -> bool:
	return Gen4Mail.is_mail(int(mon.get("item", 0)))


func _kenya() -> Gen4Mail: ## `NPCTrade_MakeKenyaMail`
	var names: int = Gen4ScriptMoves.TRADE_NAMES[field.family]
	return Gen4Mail.kenya(field.data, field.files.member(Gen4ScriptMoves.TRADES[field.family], KENYA), field.line(names, field.data.gen4_text(names).size() / 2 + KENYA))


func _is_kenya(mail: Variant) -> bool: ## `Mail_Compare`
	return Gen4Mail.read(mail).bytes() == _kenya().bytes()


func cmd_kenya_check(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Whether a Pokémon holds a letter; that letter, with the last operand.
	var mon: Dictionary = _party().mon(values[1])
	set_result(values[0], _holds_mail(mon) and (values[2] == 0 or _is_kenya(mon.get("mail", ""))))
	return false


func cmd_kenya_check_party_or_mailbox(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var there: bool = state.party.any(func(mon: Dictionary) -> bool: return _holds_mail(mon) and _is_kenya(mon.get("mail", "")))
	set_result(values[0], there or Gen4Mail.box(state).any(_is_kenya))
	return false


func cmd_mon_give_mail(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var mon: Dictionary = _party().mon(values[0])
	if _holds_mail(mon):
		Gen4Mail.take(mon)
	return false


func cmd_give_togepi_egg(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## It knows a move no Togepi hatches with.
	if state.party.size() < Gen4State.MOST_PARTY:
		field.daycare.give_egg(field.data.gen4_site(Gen2WorldCatalog.KIND_GIFT, 0).get("species", TOGEPI), Gen4ScriptParty.GIVER + FROM_MR_POKEMON)
		if not Gen4Mon.add_move(field.data, state.party[-1], EXTRASENSORY):
			Gen4Mon.replace_move(field.data, state.party[-1], Gen4Mon.MOVES - 1, EXTRASENSORY)
		state.extra["togepi"] = int(state.party[-1].personality)
		state.extra["togepi_gender"] = Gen4Mon.gender(field.data, state.party[-1])
	return false


static func from_togepi_egg(game_state: Gen4State, mon: Dictionary) -> bool: ## `MonIsFromTogepiEgg`
	return int(mon.get("species", 0)) in TOGEPI_FAMILY and int(mon.get("personality", 0)) == int(game_state.extra.get("togepi", -1))


func cmd_check_is_from_togepi_egg(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], from_togepi_egg(state, _party().mon(values[0])))
	return false


func cmd_give_spiky_ear_pichu(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if _party().give(PICHU, PICHU_LEVEL, 0, 1):
		for key: String in ["moves", "pp", "pp_ups"]:
			(state.party[-1][key] as Array).clear()
		for move: int in PICHU_MOVES:
			Gen4Mon.add_move(field.data, state.party[-1], move)
	return false


func cmd_get_shiny_leaf_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], _leaves(_party().mon(values[0])))
	return false


func _leaves(mon: Dictionary) -> int: ## The crown made of all five counts as a sixth.
	var out: int = 0
	for leaf: int in LEAVES:
		out += int(mon.get("leaves", 0)) >> leaf & 1
	return out + int(out == LEAVES and int(mon.leaves) >> LEAVES & 1 == 1)


func cmd_try_give_shiny_leaf_crown(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var mon: Dictionary = _party().mon(values[0])
	if _leaves(mon) == LEAVES:
		mon["leaves"] = int(mon.leaves) | 1 << LEAVES
	return false


func cmd_mon_add_contest_value(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var beauty: Array = _party().mon(values[0]).get("contest", [])
	if values[1] < beauty.size() and int(beauty[-1]) < 255:
		beauty[values[1]] = mini(int(beauty[values[1]]) + values[2], 255)
	return false


func cmd_get_tail_daycare_mon_species_and_nick(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var both: Array[Dictionary] = field.daycare.guests()
	var last: Dictionary = both[0] if both[1].is_empty() else both[1]
	set_result(values[0], int(last.get("species", 0)))
	return _names().write(0, String(last.get("nickname", "")))


func cmd_buffer_box_mon_nick(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var box: Variant = state.boxes[values[1] / Gen4State.BOX_SLOTS][values[1] % Gen4State.BOX_SLOTS]
	return _names().write(values[0], String(box.nickname) if box is Dictionary else "")


# --- What breaks under a hammer blow ---------------------------------------------------------------------------

func cmd_rock_smash_item_check(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `rock_smash_item.c`: a Pokémon may come out instead.
	set_result(values[1], false)
	set_result(values[2], 0)
	if field.encounters.smash():
		return true
	var row: PackedByteArray = field.files.member(&"a/2/5/3", field.map)
	var odds: int = row.decode_u16(0) if row.size() >= 4 else 0
	var lead: int = field.encounters.wild.ability()
	odds += LUCK * int(lead in LUCKY) + LUCK * int(values[0] != 0)
	if row.size() < 4 or row.decode_u16(0) == 0 or state.random.next() % 100 >= mini(odds, 100):
		return true
	var drawn: int = state.random.next() % 100
	var place: int = ROCK_ODDS.find_custom(func(below: int) -> bool: return drawn < below)
	if lead in BLESSED and place < ROCK_ODDS.size() - 1:
		place += 1
	set_result(values[1], true)
	set_result(values[2], field.files.member(ROCK_TABLES[row.decode_u16(2)]).decode_u16(place * 2))
	return true


# --- Cameron's photos ------------------------------------------------------------------------------------------

func cmd_cameron_photo(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `FieldSystem_TakePhoto`
	if not Gen4Photos.full(state):
		var posed: Dictionary = Gen4Photos.pose(field.data, state, values[0], field.player.ride, field.clock.now.call())
		field.run_task(func() -> void: await field.ask({"kind": "screen", "screen": "shoot", "photo": posed}))
	return true


func cmd_count_saved_photos(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4Photos.all(state).size())
	return false


func cmd_photo_album_is_full(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4Photos.full(state))
	return false


func cmd_open_photo_album(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(func() -> void: await field.ask({"kind": "screen", "screen": "album"}))
	return true
