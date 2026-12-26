class_name Gen4HeartGoldPhoneTalk
extends RefCounted

## What is said on the phone once [Gen4HeartGoldPhoneScripts] has chosen (`GearPhoneCall_*`), as steps for
## [Gen4HeartGoldPokegearCall]: `{say}` a text, `{song}` a fanfare to be waited for, or `{ask, told}`, one of the phone's
## menus and what answers it with more steps.

enum Menu { SAVINGS = 2, JOHTO_DEX = 3, ALL_DEXES = 4, NATIONAL_DEX = 5, YES_NO = 6 } ## In the order of the cartridge's.

const GREETINGS: int = 640
const RATTATA: int = 19
const CHERI_BERRY: int = 149
const BERRIES: int = 10
const POKE_BALL: int = 4
const BALLS := Vector2i(2, 3) ## What stands for a Poké Ball: the first of them, and how many.
const FISHER: int = 11 ## `TRAINERCLASS_FISHERMAN`
const LAND: Array[int] = [0x14, 0x2C, 0x44] ## By [enum Gen4HeartGoldPhoneBook.Hour], in a map's table.
const LAND_SLOTS: int = 12
const GOOD_ROD: int = 0x94
const ROD_SLOTS: int = 5
const NIGHT_SLOT: int = 3
const NIGHT_FISH: int = 0xC0
const VARIED_LINES: int = 11
const SAVES: int = 0x986
const MOST_PRESENTS: int = 5
const KURTS_VISITOR: int = 0x127
const KURT_WORKS: int = 0xAA2
const SAFARI_NAMES: int = 428
const SAFARI_AREAS: int = 6
const FAR: int = 0x9C9 ## `FLYPOINT_UNK25`, the way to the Safari Zone.

var _field: Gen4Field
var _call: Gen4HeartGoldPhoneScripts
var _lines: PackedStringArray
var _slots: Dictionary = {}


func _init(field: Gen4Field, chosen: Gen4HeartGoldPhoneScripts) -> void:
	_field = field
	_call = chosen


func steps(what: Vector2i) -> Array[Dictionary]: ## [param what] is what [Gen4HeartGoldPhoneScripts] answered.
	var book: Gen4HeartGoldPhoneBook = _call.book
	_lines = book.texts(_call.who)
	_slots = {0: _state().player_name, 1: book.name_of(_call.who), 2: _place(_call.map), 3: _place(book.map(_call.who))}
	match what.x:
		Gen4HeartGoldPhoneScripts.Way.BILL: return _bill()
		Gen4HeartGoldPhoneScripts.Way.MOTHER: return _mother()
		Gen4HeartGoldPhoneScripts.Way.OAK: return _oak()
		Gen4HeartGoldPhoneScripts.Way.DAY_CARE_LADY: return _day_care_lady()
		Gen4HeartGoldPhoneScripts.Way.DAY_CARE_MAN: return _day_care_man()
		Gen4HeartGoldPhoneScripts.Way.BUENA: return [_by_gender(3 + 2 * _call.hour), _say(10 + _draw(3))]
		Gen4HeartGoldPhoneScripts.Way.BUENA_CALLS: return _buena_calls()
		Gen4HeartGoldPhoneScripts.Way.FRIEND: return [_say(4 + _call.hour), _say(_of_place())]
		Gen4HeartGoldPhoneScripts.Way.FRIEND_CALLS: return [_say(7 + _call.hour), _say(10 + _draw(900) / 300 if _draw(1000) < 500 else 86 + _somewhere())]
		Gen4HeartGoldPhoneScripts.Way.KURT: return _kurt()
		Gen4HeartGoldPhoneScripts.Way.LEADER: return _leader()
		Gen4HeartGoldPhoneScripts.Way.LEADER_CALLS: return [_say(10), _say(11 if Gen4HeartGoldPhoneBook.seeks(_state(), _call.who) else 12 + _draw(3))]
		Gen4HeartGoldPhoneScripts.Way.BAOBA: return _baoba()
	return _by_table(what)


func _state() -> Gen4State:
	return _call.state


func _files() -> Gen4Files:
	return _call.book.data.gen4_files()


func _draw(many: int) -> int:
	return _call.below.call(many)


func _place(map: int) -> String:
	return _call.book.data.gen4_names(&"locations")[int(_field.header_of(map).label)]


func _say(line: int) -> Dictionary:
	return {"say": Gen4Text.filled(_lines[line], _slots)}


func _by_gender(line: int) -> Dictionary: ## A boy's line, before a girl's.
	return _say(line + _state().gender)


# --- By the table ----------------------------------------------------------------------------------------------

func _by_table(what: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_change(_call.changes(what.y))
	if what.x == Gen4HeartGoldPhoneScripts.Way.LIVELY:
		var species: PackedStringArray = _call.book.data.gen4_names(&"species_names")
		_slots[10] = species[_own_mon()]
		_slots[11] = species[_wild_mon()]
	out.append_array(_greeting())
	out.append(_say(_line(what)))
	return out


func _greeting() -> Array[Dictionary]: ## `PhoneCall_PrintGreeting`
	var row: int = _call.book.greeting(_call.who)
	if row == Gen4HeartGoldPhoneBook.NOBODY:
		return []
	var line: int = _files().member(&"table/phone_greetings")[row * 12 + int(_call.incoming) * 6 + _call.hour * 2 + _state().gender]
	return [{"say": Gen4Text.filled(_call.book.data.gen4_text(GREETINGS)[line], _slots)}]


func _line(what: Vector2i) -> int:
	var line: int = _call.line(what.y, _state().gender)
	if what.x != Gen4HeartGoldPhoneScripts.Way.VARIED:
		return line
	var drawn: int = _draw(VARIED_LINES)
	if _call.line(what.y, 0) == _call.line(what.y, 1):
		return line + drawn
	return line + drawn * 2 + _state().gender


func _change(what: Vector3i) -> void: ## `PhoneCall_ApplyGenericNPCcallSideEffect`
	match what.x:
		Gen4HeartGoldPhoneScripts.Change.OTHER_FLAG, Gen4HeartGoldPhoneScripts.Change.FLAG:
			_state().set_flag(what.z, what.y != 0)
		Gen4HeartGoldPhoneScripts.Change.FIGHT:
			Gen4HeartGoldPhoneBook.seek(_state(), _call.who)
		Gen4HeartGoldPhoneScripts.Change.GIFT:
			var item: int = what.z
			if item == CHERI_BERRY:
				item += _draw(BERRIES)
			elif item == POKE_BALL:
				item = BALLS.x + _draw(BALLS.y)
			Gen4HeartGoldPhoneBook.promise(_state(), _call.who, item)
		Gen4HeartGoldPhoneScripts.Change.WORD:
			_slots[4] = _lines[what.z + _draw(what.y)]


func _own_mon() -> int: ## `getRandomTrainerMon`
	var party: Array = Gen4Mon.trainer_party(_call.book.data, _call.book.trainer(_call.who))
	return int(party[_draw(party.size())]["species"]) if not party.is_empty() else RATTATA


func _wild_mon() -> int: ## `getRandomEncounterSlot`: one that lives where they are.
	var table: PackedByteArray = Gen4EncounterTables.table(_call.book.data, _call.book.map(_call.who))
	if table.is_empty():
		return RATTATA
	if _call.book.class_id(_call.who) != FISHER:
		return table.decode_u16(LAND[_call.hour] + _draw(LAND_SLOTS) * 2)
	var slot: int = _draw(ROD_SLOTS)
	return table.decode_u16(NIGHT_FISH if slot == NIGHT_SLOT and _call.hour == Gen4HeartGoldPhoneBook.Hour.NIGHT else GOOD_ROD + slot * 4 + 2)


# --- Those who know the player ---------------------------------------------------------------------------------

func _mother() -> Array[Dictionary]:
	var gear: Dictionary = Gen4HeartGoldPhoneBook.gear(_state())
	var sum: int = int(gear.get("savings", 0))
	_slots[10] = str(sum)
	var out: Array[Dictionary] = []
	var asks: int = 22
	if _call.about != Gen4HeartGoldPhoneScripts.About.SCRIPT:
		out.append(_say(7 + int(_field.header_of(_call.map).mom_call)))
		if (gear.get("presents", []) as Array).size() >= MOST_PRESENTS:
			out.append(_say(21))
			return out
		asks = (23 if _state().flag(SAVES) else 24) if sum != 0 else 27 if _state().flag(SAVES) else 28
	out.append(_say(asks))
	out.append({"ask": Menu.SAVINGS, "told": func(answer: int) -> Array[Dictionary]:
		_state().set_flag(SAVES, answer == 0)
		return [_say(25 if answer == 0 else 26)]})
	return out


func _bill() -> Array[Dictionary]:
	var out: Array[Dictionary] = _greeting()
	var storage := Gen4Storage.new(_call.book.data, _state())
	var free: int = 0
	for box: int in Gen4State.BOXES:
		free += Gen4State.BOX_SLOTS - storage.count(box)
	_slots[10] = storage.name_of(int((_state().extra.get("storage", {}) as Dictionary).get("current", 0)))
	_slots[11] = str(free)
	out.append_array([_by_gender(3), _say(9 if free == 0 else 5 + _draw(3)), _say(8)])
	return out


func _oak() -> Array[Dictionary]:
	var menu: Menu = Menu.JOHTO_DEX
	if _call.has_national():
		menu = Menu.NATIONAL_DEX if _state().flag(Gen4HeartGoldPhoneScripts.JOHTO_DONE) else Menu.ALL_DEXES
	return [_by_gender(13), _say(15), {"ask": menu, "told": _oak_judges.bind(menu)}]


func _oak_judges(answer: int, menu: Menu) -> Array[Dictionary]:
	var national: bool = answer == 0 and menu == Menu.NATIONAL_DEX or answer == 1 and menu == Menu.ALL_DEXES
	if answer != 0 and not national:
		return [_say(21)]
	var files: Gen4Files = _files()
	_slots[5] = str(Gen4FieldRecords.count(files, _state().dex_seen, not national))
	_slots[6] = str(Gen4FieldRecords.count(files, _state().dex_caught, not national))
	var judged: Array = (_field.scripts.helper(Gen4ScriptAwards) as Gen4ScriptAwards).oak_says(national)
	var out: Array[Dictionary] = [_say(20), {"song": judged[1], "say": _say(judged[0])["say"]}]
	if (Gen4FieldRecords.national_done if national else Gen4FieldRecords.regional_done).call(files, _state(), _field.family):
		_state().set_flag(Gen4HeartGoldPhoneScripts.ALL_DONE if national else Gen4HeartGoldPhoneScripts.JOHTO_DONE)
	else:
		out.append(_say(21))
	return out


func _day_care_man() -> Array[Dictionary]:
	var guests: Array[Dictionary] = _guests()
	for index: int in guests.size():
		_slots[10 + index] = guests[index]["nickname"]
	if _field.daycare.has_egg():
		return [_say(2), _say(3)]
	var out: Array[Dictionary] = [_say(2), _say(4 + guests.size())]
	if guests.size() == 2:
		out.append(_say(7 + _field.daycare.bond_level()))
	out.append(_say(11))
	return out


func _guests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(_field.daycare.guests().filter(func(mon: Dictionary) -> bool: return not mon.is_empty()))
	return out


func _day_care_lady() -> Array[Dictionary]:
	var guests: Array[Dictionary] = _guests()
	if guests.is_empty():
		return [_by_gender(3), _say(10)]
	var out: Array[Dictionary] = [_by_gender(3), _say(5)]
	for index: int in guests.size():
		if _field.daycare.gained(index) != 0:
			_slots[10] = guests[index]["nickname"]
			_slots[11] = str(_field.daycare.gained(index))
			out.append(_say(6))
	out.append(_say(8 if out.size() > 2 and guests.size() == 1 else 9))
	return out


func _buena_calls() -> Array[Dictionary]:
	if _call.on_air():
		return [_by_gender(15 + 2 * _call.hour), _say(36)]
	var topic: int = _draw(14 if _state().flag(Gen4HeartGoldPhoneScripts.CLEARED) else 11)
	return [_by_gender(15 + 2 * _call.hour), _by_gender(34) if topic == 13 else _say(21 + topic)]


func _of_place() -> int: ## `GearPhoneCall_GetEthanLyraMessage`: about where the player is.
	var maps: PackedByteArray = _files().member(&"table/phone_routes")
	for index: int in maps.size() / 2:
		if maps.decode_u16(index * 2) == _call.map:
			return 13 + index
	return 10 + _draw(3)


func _somewhere() -> int: ## `ov101_021F3D34`: a place the player could know.
	var known: int = int(Gen4HeartGoldPhoneBook.gear(_state()).get("maps", 0))
	var open: Array[bool] = [true, _state().flag(FAR), known > 0, known > 1]
	var needs: PackedByteArray = _files().member(&"table/phone_places")
	var out: Array[int] = []
	for index: int in needs.size():
		if open[needs[index]]:
			out.append(index)
	return out[_draw(out.size())]


func _kurt() -> Array[Dictionary]:
	var made: Array = _state().extra.get("kurt", [0, 0])
	var line: int = 5
	if int(made[1]) != 0:
		line = 4 if _state().flag(KURT_WORKS) else 3
		_slots[10] = _call.book.data.gen4_names(&"item_names")[Gen4ScriptJohto.KURTS_BALLS[int(made[0])]]
		_slots[11] = str(int(made[1]))
	return [_say(6 if _state().flag(KURTS_VISITOR) else 2), _say(line)]


func _leader() -> Array[Dictionary]: ## `GearPhoneCall_GymLeader_Outgoing`: whether they come to the Dojo.
	if _call.here():
		return [_say(1)]
	if _state().badge_count() < Gen4HeartGoldPhoneScripts.BADGES:
		return [_say(2), _say(3)]
	if Gen4HeartGoldPhoneBook.seeks(_state(), _call.who):
		return [_say(2), _say(9)]
	if not _call.suits_now():
		return [_say(2), _say(4)]
	return [_say(2), _say(5), {"ask": Menu.YES_NO, "told": func(answer: int) -> Array[Dictionary]:
		if answer != 0:
			return [_say(7)]
		Gen4HeartGoldPhoneBook.seek(_state(), _call.who)
		return [_say(6)]}]


func _baoba() -> Array[Dictionary]: ## Which areas of the Safari Zone somebody new has come to.
	var areas: Array = (_state().extra.get("safari", {}) as Dictionary).get("news", [])
	if areas.is_empty():
		return [_by_gender(38)]
	if areas.size() >= SAFARI_AREAS:
		return [_by_gender(24)]
	for index: int in areas.size():
		_slots[10 + index] = _call.book.data.gen4_text(SAFARI_NAMES)[int(areas[index])]
	return [_by_gender(14 + 2 * (areas.size() - 1))]
