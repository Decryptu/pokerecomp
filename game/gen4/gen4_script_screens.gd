class_name Gen4ScriptScreens
extends Gen4ScriptCommands
## The script commands that leave the map for another screen and read what was chosen there: the party, the bag,
## names, saving, the Pokétch, pictures of Pokémon, and what follows the Champion's defeat.

const NOBODY: int = 0xFF
const NO_MOVE: int = 4
const LEAVE: int = 7 ## `CANCEL` of the party's screen.
const NOTHING_CHOSEN: int = 0xFFFF
const NO_GIFT: int = 0xFF ## For four words that are none of the passwords.
const PRIMO_EGGS: Array[int] = [8, 9, 10]
const REGARDS: int = 99 ## The greeting until another is chosen, as `SaveMisc` begins.
const GREETING_FADE: int = 6
const CHAMPION: int = 32 ## `RIBBON_SINNOH_CHAMP`
const HALL_ROOMS: int = 30

enum Save { NONE = 1, FULL } ## `SaveType`

var _slot: int = LEAVE ## What the last screen of the party told.
var _looked: bool = false ## The summary was asked for instead.
var _move: int = NO_MOVE
var _item: int = 0
var _species: int = 0
var _prizes: Array = []


func _open(row: Dictionary, then: Callable = Callable()) -> bool:
	field.run_task(func() -> void:
		var told: Variant = await field.ask(row)
		if then.is_valid():
			await then.call(told))
	return true


func _show(screen: String, more: Dictionary = {}) -> bool:
	return _open({"kind": "screen", "screen": screen}.merged(more))


static func _whole(told: Variant, otherwise: int) -> int:
	return int(told) if (told is int or told is float) and int(told) >= 0 else otherwise


# --- Choosing a Pokémon ----------------------------------------------------------------------------------------

func _ask_party(how: String, more: Dictionary = {}) -> bool: ## Answered with a slot, `{slot, summary}` when its page is wanted first, or -1.
	return _open({"kind": "party", "how": how}.merged(more), func(told: Variant) -> void:
		_looked = told is Dictionary and told.get("summary", false)
		_slot = _whole(told.get("slot", -1) if told is Dictionary else told, LEAVE))


func cmd_select_move_tutor_pokemon(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _ask_party("choose")


func cmd_open_party_menu_for_union_room_battle(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _ask_party("battle")


func cmd_open_party_menu_for_trade(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _ask_party("trade")


func cmd_open_party_menu_for_daycare(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _ask_party("daycare", {"slot": values[0]})


func cmd_open_party_menu_for_contest(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var may: Callable = Gen4SuperContest.may_enter.bind(values[1], values[2])
	return _open({"kind": "party", "how": {"mode": Gen4PartyPage.Mode.CONTEST, "allowed": may}, "slot": values[0]}, func(told: Variant) -> void:
		_looked = false
		_slot = _whole(told, LEAVE))


func cmd_get_selected_party_slot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], NOBODY if _slot == LEAVE else _slot)
	return false


func cmd_get_contest_party_menu_result(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], NOBODY if _slot == LEAVE else _slot)
	set_result(values[1], _looked)
	return false


func cmd_get_day_care_party_menu_result(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_get_contest_party_menu_result(context, values)


func cmd_set_mon_summary(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _open({"kind": "screen", "screen": "summary", "slot": values[0]}, func(told: Variant) -> void: _slot = _whole(told, values[0]))


func cmd_get_mon_party_slot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _slot)
	return false


func cmd_select_party_mon_move(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _choose_move(values[0], 0)


func cmd_open_summary_screen_teach_move(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _choose_move(values[0], values[1])


func _choose_move(slot: int, learning: int) -> bool: ## Answered with one of the four, or -1.
	return _open({"kind": "screen", "screen": "choose_move", "slot": slot, "learning": learning}, func(told: Variant) -> void: _move = _whole(told, NO_MOVE))


func cmd_get_selected_party_mon_move(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], NOBODY if _move == NO_MOVE else _move)
	return false


func cmd_get_summary_selected_move_slot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _move)
	return false


func cmd_pokemon_summary_screen(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _choose_move(values[1], values[2])


func cmd_get_move_selection(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], _move)
	return false


func cmd_open_bag(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## For a soft patch: 0 for mulch, 1 for a Berry.
	return _open({"kind": "bag", "berries": values[0] != 0}, func(told: Variant) -> void: _item = _whole(told, 0))


func cmd_get_selected_item(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _item)
	return false


# --- Names -----------------------------------------------------------------------------------------------------

func _name(row: Dictionary, into: int, take: Callable) -> bool: ## 1 when the name stayed what it was.
	return _open({"kind": "naming"}.merged(row), func(told: Variant) -> void:
		var named: bool = told is String and not String(told).is_empty()
		if named:
			take.call(String(told))
		set_result(into, not named))


func cmd_open_pokemon_naming_screen(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var mon: Dictionary = field.memory.get("contest", {}).get("caught", {}) if values[0] == NOBODY else (host.helper(Gen4ScriptParty) as Gen4ScriptParty).mon(values[0])
	if mon.is_empty():
		return false
	return _name({"what": "pokemon", "mon": mon}, values[1], func(name: String) -> void: mon.nickname = name)


func cmd_open_shaymin_tablet_naming_screen(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _name({"what": "tablet"}, values[0], func(name: String) -> void: state.extra["tablet"] = name)


func cmd_name_rival(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _name({"what": "rival"}, values[0], func(name: String) -> void: state.rival_name = name)


# --- Saving ----------------------------------------------------------------------------------------------------

func cmd_check_save_type(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Save.FULL if field.saved else Save.NONE)
	return false


func cmd_open_save_info(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "save_info", "map": field.map})
	return false


func cmd_close_save_info(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "close_save_info"})
	return false


func cmd_try_save_game(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.store()
	return _open({"kind": "save"}, func(told: Variant) -> void: set_result(values[0], told is bool and told or told is int and told == 1))


func cmd_store_save_result(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## For whoever started the script.
	host.stored = values[0]
	return false


func cmd_check_is_hall_of_fame_corrupted(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], false)
	return false


# --- The Hall of Fame ------------------------------------------------------------------------------------------

func cmd_clear_game(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(_enter_hall.bind(false))
	return true


func cmd_hall_of_fame_credits(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(_enter_hall.bind(values[0] != 0))
	return true


## `ClearGame`: the team is remembered with its ribbon, the game saved at home, and after the credits the title
## screen returns. Red's defeat has the credits, not the Hall.
func _enter_hall(after_red: bool) -> void:
	var before: bool = state.flag(Gen4FieldFlags.CLEARED)
	if not after_red:
		_crown(before)
		await field.ask({"kind": "screen", "screen": "hall_of_fame", "again": before})
	field.memory["home"] = true ## The next session starts there; on a cartridge, which has no such note, the flag leads to the `special` place.
	field.places.remember("special", Gen4Field.room(field.family))
	field.places.remember("exit", Gen4Field.outside(field.family))
	state.set_flag(Gen4FieldFlags.CLUB, true)
	for mon: Dictionary in state.party:
		Gen4Mon.heal(field.data, mon)
	await field.ask({"kind": "screen", "screen": "ending_save"})
	await field.ask({"kind": "screen", "screen": "credits", "again": before, "red": after_red})
	put({"kind": "title"})


func _crown(before: bool) -> void:
	if not before:
		var date: Array = field.clock.date()
		state.extra["completed"] = [date[0], date[1], date[2], field.clock.hour(), field.clock.minute_number() % 60]
	if not field.is_heartgold():
		for slot: int in state.party.size():
			if not state.party[slot].egg:
				(host.helper(Gen4ScriptParty) as Gen4ScriptParty).award(slot, CHAMPION)
	state.set_flag(Gen4FieldFlags.CLEARED, true)
	if not field.is_heartgold():
		Gen4FieldRecords.add(state, Gen4FieldRecords.HALL_OF_FAME)
	var hall: Array = state.extra.get_or_add("hall_of_fame", [])
	var team: Array = state.party.filter(func(mon: Dictionary) -> bool: return not mon.egg).map(func(mon: Dictionary) -> Dictionary: return mon.duplicate(true))
	hall.append({"number": _victories() + 1, "date": field.clock.date(), "team": team})
	if hall.size() > HALL_ROOMS:
		hall.pop_front()


func _victories() -> int:
	var hall: Array = state.extra.get("hall_of_fame", [])
	return int(hall[-1].number) if not hall.is_empty() else 0


func cmd_get_league_victories(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _victories())
	return true


func cmd_open_pc_hall_of_fame_screen(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _show("hall_of_fame_records")


# --- The first Pokémon -----------------------------------------------------------------------------------------

func cmd_start_choose_starter_scene(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Answered with the species.
	if field.is_heartgold():
		field.run_task(_choose_in_johto)
		return true
	return _open({"kind": "screen", "screen": "starter"}, func(told: Variant) -> void: _species = _whole(told, 0))


func _choose_in_johto() -> void: ## `CreateStarter`, which fades and hands the Pokémon over by itself.
	field.start_fade(true, 6, 1, 0)
	await field.wait_fade()
	_species = _whole(await field.ask({"kind": "screen", "screen": "starter"}), 0)
	if _species != 0:
		(host.helper(Gen4ScriptParty) as Gen4ScriptParty).give(_species, 5, 0, 0)
		field.follower.refresh()
	field.start_fade(false, 6, 1, 1)
	await field.wait_fade()


func cmd_save_chosen_starter(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	state.set_variable(Gen4FieldFlags.VAR_STARTER, _species)
	return false


func cmd_set_starter_choice(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.set_variable(Gen4FieldFlags.VAR_STARTER, values[0])
	return false


# --- Other screens ---------------------------------------------------------------------------------------------

func cmd_open_region_map(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _show("town_map", {"wall": true})


func cmd_open_pokemon_storage(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _show("storage", {"mode": values[0]})


func cmd_open_seal_capsule_editor(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _show("seals")


func cmd_open_mailbox(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _show("mailbox")


func cmd_count_mail_in_mailbox(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Gen4Mail.count(state))
	return false


func cmd_open_geonet(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _show("geonet")


func cmd_start_signature_app(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _show("signature")


func cmd_show_diploma_sinnoh(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _show("diploma", {"which": Gen4DiplomaPage.Kind.REGION})


func cmd_show_diploma_national_dex(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _show("diploma", {"which": Gen4DiplomaPage.Kind.NATIONAL})


func cmd_show_diploma(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _show("diploma", {"which": values[0]})


func cmd_open_poffin_cooking(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _show("poffins", {"mode": values[0]})


func cmd_show_accessory_shop(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _show("accessories")


func cmd_open_slot_machine(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Turns [member Gen4State.coins] itself.
	var before: int = state.coins
	var since: int = field.clock.minute_number()
	return _open({"kind": "screen", "screen": "slots", "machine": values[0]}, func(_told: Variant) -> void: Gen4TelevisionNews.gambled(state, before, field.clock.minute_number() - since))


func cmd_open_scratch_off_cards_app(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Answered with up to three `[item, how many]`.
	return _open({"kind": "screen", "screen": "scratch_cards"}, func(told: Variant) -> void: _prizes = told if told is Array else [])


func cmd_free_scratch_off_cards_args(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return true


func cmd_get_scratch_off_cards_won_item(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var prize: Array = _prizes[values[0]] if values[0] < _prizes.size() else [0, 0]
	set_result(values[1], prize[0])
	set_result(values[2], prize[1])
	return false


func cmd_open_dress_up(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _open({"kind": "screen", "screen": "dress_up", "slot": values[0], "first": values[2] == 1}, func(told: Variant) -> void: set_result(values[1], _whole(told, 0)))


func _photo(which: String, values: PackedInt32Array) -> bool:
	var photos: Array = state.extra.get(which, [])
	var taken: bool = values[0] < photos.size() and not photos[values[0]].is_empty()
	set_result(values[1], not taken)
	return _show("photo", {"photo": photos[values[0]], "slot": values[0], "contest": which == "contest_photos"}) if taken else true


func cmd_show_dress_up_photo(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _photo("dress_up_photos", values)


func cmd_open_contest_photo(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _photo("contest_photos", values)


func _has_photo(which: String, values: PackedInt32Array) -> bool:
	var photos: Array = state.extra.get(which, [])
	set_result(values[1], values[0] < photos.size() and not photos[values[0]].is_empty())
	return false


func cmd_dress_up_photo_has_data(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _has_photo("dress_up_photos", values)


func cmd_contest_photo_has_data(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _has_photo("contest_photos", values)


func cmd_set_dress_up_photo_title(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var photos: Array = state.extra.get("dress_up_photos", [])
	if not photos.is_empty():
		photos[0]["title"] = values[0]
	return true


func cmd_start_library_tv(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _show("library_tv")


func cmd_show_intro_message(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `sub_0209ACF4`, not what its name says.
	return _show("sayings")


func cmd_show_intro_message_again(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `OpenIntroMessageScreen`
	return _greet(values[0])


func cmd_start_rankings_machine(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _show("rankings", {"page": values[0]})


func cmd_view_rankings(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _show("rankings", {"page": values[0], "mode": values[1]})


func cmd_unlock_mystery_gift(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	state.extra["mystery_gift"] = true
	return false


# --- Words chosen from a list ----------------------------------------------------------------------------------

func _choose_words(mode: int, result: int, into: PackedInt32Array) -> bool: ## Answered with their numbers, or nothing.
	return _open({"kind": "screen", "screen": "words", "mode": mode, "many": into.size()}, func(told: Variant) -> void:
		var words: Array = told if told is Array else []
		set_result(result, words.size() == into.size())
		for index: int in into.size():
			set_result(into[index], int(words[index]) if index < words.size() else NOTHING_CHOSEN))


func cmd_choose_custom_message_word(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _choose_words(values[0], values[1], values.slice(2))


func cmd_choose_two_custom_message_words(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _choose_words(values[0], values[1], values.slice(2))


func cmd_prompt_easy_chat(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _choose_words(0, values[0], values.slice(1))


func cmd_hg_2a9(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `sub_020961D8`
	return _greet(values[0])


func _greet(changed: int) -> bool: ## What the player says on meeting others far away. It lights the map again itself.
	var said: PackedByteArray = String(state.extra.get("battle_greeting", "")).hex_decode()
	var sentence: Gen4Sentence = Gen4Sentence.read(said, 0) if said.size() == Gen4Sentence.SIZE else Gen4Sentence.create(Gen4Sentence.Kind.UNION, 0, Gen4Words.first_of(field.data, Gen4Words.GREETING_BANK) + REGARDS)
	return _open({"kind": "screen", "screen": "words", "sentence": sentence}, func(told: Variant) -> void:
		set_result(changed, told is Gen4Sentence)
		if told is Gen4Sentence:
			said.resize(Gen4Sentence.SIZE)
			(told as Gen4Sentence).write(said, 0)
			state.extra["battle_greeting"] = said.hex_encode()
		field.start_fade(false, GREETING_FADE, 1, 1)
		await field.wait_fade())


func _password(words: PackedInt32Array) -> int:
	return Gen4Passwords.gift(field.data, state.trainer_id, [words[0], words[1], words[2], words[3]])


func cmd_get_wallpaper_from_custom_message_words(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Its number from 1, or nought for one the player has.
	var paper: int = _password(values.slice(1))
	var boxes: Dictionary = state.extra.get_or_add("storage", {})
	if paper < 0 or paper >= Gen4Storage.GIFTS:
		set_result(values[0], NO_GIFT)
	elif int(boxes.get("unlocked", 0)) >> paper & 1 != 0:
		set_result(values[0], 0)
	else:
		boxes["unlocked"] = int(boxes.get("unlocked", 0)) | 1 << paper
		set_result(values[0], paper + 1)
	return false


func cmd_primo_password_check1(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_get_wallpaper_from_custom_message_words(context, values)


func cmd_primo_password_check2(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var egg: int = _password(values.slice(1))
	set_result(values[0], egg if egg in PRIMO_EGGS else NO_GIFT)
	return false


# --- The Pokétch and the journal -------------------------------------------------------------------------------

func _poketch() -> Dictionary: ## `{on, apps}`
	return Gen4PoketchRecord.of(state)


func cmd_enable_poketch(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	_poketch()["on"] = true
	return ask(context, {"kind": "poketch"})


func cmd_check_poketch_enabled(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _poketch().on)
	return false


func cmd_register_poketch_app(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if not _has_app(values[0]):
		(_poketch().apps as Array).append(values[0])
	return false


func _has_app(app: int) -> bool:
	return (_poketch().apps as Array).any(func(own: Variant) -> bool: return int(own) == app)


func cmd_check_poketch_app_registered(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], _has_app(values[0]))
	return false


func cmd_hide_poketch(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## From the next map or full screen on.
	state.set_flag(Gen4PoketchRecord.HIDDEN, true)
	return false


func cmd_show_poketch(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	state.set_flag(Gen4PoketchRecord.HIDDEN, false)
	return false


func cmd_give_journal(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	state.set_flag(Gen4Journal.FLAG, true)
	field.journal.open_day(field.map)
	return false


func cmd_create_journal_event(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] in Gen4FieldJournal.EVENTS:
		field.journal.note(values[0], values[1])
	return false


# --- A Pokémon's picture in a window ---------------------------------------------------------------------------

func _picture(species: int, gender: int, form: int = 0, personality: int = 0) -> bool:
	put({"kind": "picture", "species": species, "gender": gender, "form": form, "personality": personality})
	return false


func cmd_draw_pokemon_preview(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.see(values[0])
	return _picture(values[0], values[1])


func cmd_draw_pokemon_preview_from_party_slot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var mon: Dictionary = (host.helper(Gen4ScriptParty) as Gen4ScriptParty).mon(values[0])
	return _picture(int(mon.species), Gen4Mon.gender(field.data, mon), int(mon.form), int(mon.personality))


func cmd_remove_pokemon_preview(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "close_picture"})
	return true


func cmd_set_pokemon_preview_anim(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "picture_moves"})
	return true


func cmd_wait_pokemon_preview_anim(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return ask(context, {"kind": "wait_picture"})
