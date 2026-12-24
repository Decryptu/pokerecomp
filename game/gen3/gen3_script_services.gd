class_name Gen3ScriptServices
extends RefCounted

## `scrcmd.c`'s frameless item, money, party, string and trainer-flag commands.

const VAR_RESULT: int = 0x800D
const VAR_0X8004: int = 0x8004
const PARTY_SIZE: int = 6
const COMMANDS: Array[String] = ["additem", "removeitem", "checkitem", "checkitemspace", "checkitemtype",
	"addpcitem", "checkpcitem", "addmoney", "removemoney", "checkmoney", "checkcoins", "addcoins", "removecoins",
	"bufferspeciesname", "bufferleadmonspeciesname", "bufferpartymonnick", "bufferitemname", "bufferitemnameplural",
	"buffermovename", "buffernumberstring", "bufferstdstring", "bufferstring", "checkplayergender", "getpartysize",
	"checkpartymove", "checktrainerflag", "settrainerflag", "cleartrainerflag", "setrespawn", "setworldmapflag",
	"comparestat", "bufferboxname", "bufferdecorationname", "buffertrainername", "buffertrainerclassname",
	"buffercontestname", "givemon", "giveegg", "setmonmove", "setmonmetlocation", "setmodernfatefulencounter",
	"checkmodernfatefulencounter", "adddecoration", "removedecoration", "checkdecor", "checkdecorspace",
	"getpokenewsactive", "getbraillestringwidth", "setberrytree", "trywondercardscript"]
const GIFT_COMMANDS: Array[String] = ["givemon", "giveegg", "setmonmove", "setmonmetlocation",
	"setmodernfatefulencounter", "checkmodernfatefulencounter"]
const DECOR_COMMANDS: Array[String] = ["adddecoration", "removedecoration", "checkdecor", "checkdecorspace"]
const CONTEST_NAMES: Array[String] = ["COOLNESS CONTEST", "BEAUTY CONTEST", "CUTENESS CONTEST", "SMARTNESS CONTEST", "TOUGHNESS CONTEST"]
const NATIONAL_DEX: Dictionary = {&"ruby": [0x836, 0x4046, 0x302], &"firered": [0x840, 0x404E, 0x6258], &"emerald": [0x896, 0x4046, 0x302]} # Flag, var and what the var holds.
const HOENN_DEX_COUNT: int = 202
const BRAILLE_WIDTH: int = 8
enum Given { PARTY, PC, NOWHERE } # `GiveMonToPlayer`'s results.
const VERSION_NAMES: Dictionary = {
	RomRegistry.RUBY: "RUBY", RomRegistry.SAPPHIRE: "SAPPHIRE", RomRegistry.FIRERED: "FIRERED",
	RomRegistry.LEAFGREEN: "LEAFGREEN", RomRegistry.EMERALD: "EMERALD",
}

var strings: Array[String] = ["", "", ""] # `gStringVar1` to `gStringVar3`, decoded.
var field_text: String = "" # `gStringVar4`, for `ShowFieldMessageStringVar4`.
var gender: int:
	get: return _events.gender
	set(value): _events.gender = value
var met_section: int = 0 # The current map's section, where a gift was met.
var map: Vector2i = Vector2i.ZERO # Its group and number.
var _data: GameData
var _events: Gen3EventData


func _init(data: GameData, events: Gen3EventData) -> void:
	_data = data
	_events = events
	if events.bag == null:
		events.bag = Gen3Bag.new(data, events)


func run(command: String, operands: Array, context: Gen3ScriptContext) -> bool: # False for a command the current data cannot honor, which the host reports as a fault.
	if command.begins_with("buffer"):
		return _buffer(command, operands)
	if command in ["checkmoney", "addmoney", "removemoney", "checkcoins", "addcoins", "removecoins"]:
		_money(command, operands)
		return true
	if command.ends_with("item") or command in ["checkitemspace", "checkitemtype"]:
		_item(command, operands)
		return true
	if command in GIFT_COMMANDS:
		_gift(command, operands)
		return true
	if command in DECOR_COMMANDS:
		_events.var_set(VAR_RESULT, int(decor(command, _events.var_get(int(operands[0])))))
		return true
	return _record(command, operands, context)


func _item(command: String, operands: Array) -> void:
	var bag: Gen3Bag = _events.bag
	var item: int = _events.var_get(int(operands[0]))
	var amount: int = _events.var_get(int(operands[1])) if operands.size() > 1 else 0
	var result: int = 0
	match command:
		"additem": result = int(bag.add(item, amount & 0xFF)) # scrcmd.c truncates these four quantities to u8.
		"removeitem": result = int(bag.remove(item, amount & 0xFF))
		"checkitem": result = int(bag.has(item, amount & 0xFF))
		"checkitemspace": result = int(bag.has_space(item, amount & 0xFF))
		"checkitemtype": result = bag.pocket_of(item)
		"addpcitem": result = int(bag.pc_add(item, amount))
		"checkpcitem": result = int(bag.pc_has(item, amount))
	_events.var_set(VAR_RESULT, result)


func _money(command: String, operands: Array) -> void:
	var bag: Gen3Bag = _events.bag
	if command.ends_with("money"):
		if int(operands[1]) != 0:
			return
		var amount: int = int(operands[0])
		match command:
			"addmoney": bag.add_money(amount)
			"removemoney": bag.remove_money(amount)
			"checkmoney": _events.var_set(VAR_RESULT, int(bag.money >= amount))
		return
	match command:
		"checkcoins": _events.var_set(int(operands[0]), bag.coins)
		"addcoins": _events.var_set(VAR_RESULT, int(not bag.add_coins(_events.var_get(int(operands[0])))))
		"removecoins": _events.var_set(VAR_RESULT, int(not bag.remove_coins(_events.var_get(int(operands[0])))))


func _buffer(command: String, operands: Array) -> bool:
	var slot: int = int(operands[0])
	if slot < 0 or slot >= strings.size():
		return false
	if command == "bufferstring":
		var row: Dictionary = _data.world_script_data("texts", Gen3Layout.rom_offset(int(operands[1])))
		if row.is_empty():
			return false
		var bytes := PackedByteArray(row["bytes"])
		strings[slot] = Gen3Text.decode_fixed(_events.game, bytes, 0, bytes.size())
		return true
	var value: int = _events.var_get(int(operands[1])) if operands.size() > 1 else 0
	var text: String = ""
	match command:
		"bufferspeciesname": text = String(_data.species(species(value)).get("name", ""))
		"bufferleadmonspeciesname": text = _lead_species_name()
		"bufferpartymonnick":
			if value >= _events.party.size():
				return false
			text = String(_events.party[value]["nickname"])
		"bufferitemname": text = _item_name(value)
		"bufferitemnameplural": text = _item_name_plural(value, _events.var_get(int(operands[2])))
		"buffermovename": text = String(_data.move(value).get("name", ""))
		"buffernumberstring": text = str(value)
		"bufferstdstring": text = _data.world_std_string(value)
		_: text = _record_name(command, value)
	strings[slot] = text
	return true


func _record_name(command: String, value: int) -> String:
	match command:
		"bufferboxname": return String(Gen3Storage.of(_data, _events).names[clampi(value, 0, Gen3Storage.BOXES - 1)])
		"bufferdecorationname": return String(Gen3FieldAssets.decoration(_data, value).get("name", ""))
		"buffertrainername": return _data.trainer_name(value)
		"buffertrainerclassname": return String(_data.trainer(value).get("class_name", ""))
	return CONTEST_NAMES[clampi(value, 0, CONTEST_NAMES.size() - 1)]


func species(internal: int) -> int: # The national number of a species id out of a script, a var or a cartridge table.
	return _data.gen3_species_number(internal)


func height(number: int) -> int: # In decimetres.
	return int(_data.dex_entry(number).get("height", 0))


func hoenn_species(hoenn_number: int) -> int:
	for number: int in range(1, _data.species_count() + 1):
		if int(_data.species(number)["hoenn_number"]) == hoenn_number:
			return number
	return 0


func in_hoenn_dex(number: int) -> bool:
	var place: int = int(_data.species(number).get("hoenn_number", 0))
	return place >= 1 and place <= HOENN_DEX_COUNT


func national_dex() -> bool:
	var row: Array = NATIONAL_DEX[Gen3FieldInput.ENGINES[_data.id]]
	return _events.flag_get(row[0]) and _events.var_get(row[1]) == row[2]


func enable_national_dex() -> void:
	var row: Array = NATIONAL_DEX[Gen3FieldInput.ENGINES[_data.id]]
	_events.flag_set(row[0])
	_events.var_set(row[1], row[2])


func register(mon: Dictionary) -> void: # `HandleSetPokedexFlag` for a Pokémon the player now owns.
	if not bool(mon["egg"]):
		_events.set_caught(int(mon["species"]))


func give(mon: Dictionary) -> Given: # `GiveMonToPlayer`.
	register(mon)
	if _events.party.size() < PARTY_SIZE:
		_events.party.append(mon)
		return Given.PARTY
	return Given.NOWHERE if Gen3Storage.send(_data, _events, mon).is_empty() else Given.PC


func _gift(command: String, operands: Array) -> void:
	var index: int = _events.var_get(int(operands[0])) if command != "setmonmove" else int(operands[0])
	var mon: Dictionary = _events.party[mini(index, _events.party.size() - 1)] if not _events.party.is_empty() else {}
	match command:
		"givemon":
			mon = Gen3Mon.create(_data, species(index), _events.var_get(int(operands[1])), _events.random, {"ot_id": _events.trainer_id, "ot_name": _events.player_name,
				"ot_gender": gender, "item": _events.var_get(int(operands[2])), "met_location": met_section})
			_events.var_set(VAR_RESULT, give(mon))
		"giveegg": _events.var_set(VAR_RESULT, give(Gen3Daycare.make_egg(_data, _events, species(index), {"met_location": Gen3Daycare.MET_SPECIAL_EGG})))
		"setmonmove": _set_move(mon, int(operands[1]), int(operands[2]))
		"setmonmetlocation": mon["met_location"] = int(operands[1])
		"setmodernfatefulencounter": mon["fateful"] = true
		"checkmodernfatefulencounter": _events.var_set(VAR_RESULT, int(bool(mon.get("fateful", false))))


func _set_move(mon: Dictionary, slot: int, move: int) -> void:
	if slot >= mon["moves"].size():
		Gen3Mon.add_move(_data, mon, move)
	else:
		Gen3Mon.replace_move(_data, mon, slot, move)


func decor(command: String, id: int) -> bool: # decoration_inventory.c, whose categories each hold so many.
	var owned: Array[int] = _events.decorations
	match command:
		"checkdecor": return id in owned
		"removedecoration":
			var found: bool = id in owned
			owned.erase(id)
			return found
	var category: int = int(Gen3FieldAssets.decoration(_data, id).get("category", -1))
	if category < 0 or owned.filter(func(other: int) -> bool: return int(Gen3FieldAssets.decoration(_data, other)["category"]) == category).size() >= Gen3FieldAssets.DECOR_LIMITS[category]:
		return false
	if command == "adddecoration":
		owned.append(id)
	return true


func berry_count_text(item: int, count: int) -> String: # `GetBerryCountString`.
	return "%s %s" % [_item_name(item).trim_suffix(" BERRY"), "BERRY" if count < 2 else "BERRIES"]


func buffer_tm_move(item: int) -> int: # `BufferTMHMMoveName`: true for an item in `ITEM_TM01` to `ITEM_HM08`, with its move in `gStringVar2`, or FRLG's 1.
	if item < Gen3Bag.TM01 or item > Gen3Bag.HM08:
		return 0
	strings[0 if _data.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN] else 1] = String(_data.move(_data.tmhm_move(item - Gen3Bag.TM01 + 1)).get("name", ""))
	return 1


func _item_name(item: int) -> String:
	return String(_data.item(item).get("name", ""))


func _item_name_plural(item: int, quantity: int) -> String: # `CopyItemNameHandlePlural`, with `GetBerryCountString` taking `gBerries`' short name from the item's.
	if item == Gen3Bag.POKE_BALL:
		return _item_name(item) if quantity < 2 else "POKé BALLS"
	if item >= Gen3Bag.FIRST_BERRY and item <= Gen3Bag.LAST_BERRY and quantity >= 2:
		return _item_name(item).trim_suffix("BERRY") + "BERRIES"
	return _item_name(item)


func _lead_species_name() -> String: # `GetLeadMonIndex`: the first Pokémon that is not an egg, else the first row.
	for mon: Dictionary in _events.party:
		if not bool(mon["egg"]):
			return String(_data.species(int(mon["species"])).get("name", ""))
	return String(_data.species(int(_events.party[0]["species"])).get("name", "")) if not _events.party.is_empty() else ""


func _record(command: String, operands: Array, context: Gen3ScriptContext) -> bool:
	var value: int = _events.var_get(int(operands[0])) if not operands.is_empty() else 0
	match command:
		"checkplayergender": _events.var_set(VAR_RESULT, gender)
		"getpartysize": _events.var_set(VAR_RESULT, _events.party.size())
		"checkpartymove": _check_party_move(int(operands[0]))
		"checktrainerflag": context.comparison = int(_events.flag_get(Gen3TrainerBattle.TRAINER_FLAGS_START + value))
		"settrainerflag": _events.flag_set(Gen3TrainerBattle.TRAINER_FLAGS_START + value)
		"cleartrainerflag": _events.flag_clear(Gen3TrainerBattle.TRAINER_FLAGS_START + value)
		"setrespawn": _events.set_heal_location(value)
		"setworldmapflag":
			_events.first_visit = not _events.flag_get(int(operands[0]))
			_events.flag_set(int(operands[0]))
		"comparestat":
			context.comparison = Gen3ScriptContext._compare(int(_events.stats.get(int(operands[0]), 0)), int(operands[1]))
		"getpokenewsactive": _events.var_set(VAR_RESULT, int(Gen3Television.new(_data, _events).news_active(int(operands[0]), map)))
		"setberrytree": _events.berries.plant(int(operands[0]), int(operands[1]), int(operands[2]), false)
		"getbraillestringwidth": _events.var_set(VAR_0X8004, _braille_width(int(operands[0])))
		"trywondercardscript": pass # No Wonder Card was ever received.
		_: return false
	return true


func _braille_width(pointer: int) -> int:
	var bytes := PackedByteArray(_data.world_script_data("braille", Gen3Layout.rom_offset(pointer)).get("bytes", []))
	var widest: int = 0
	var width: int = 0
	for code: int in bytes:
		width = 0 if code == Gen3Text.NEWLINE else width + BRAILLE_WIDTH
		widest = maxi(widest, width)
	return widest


func _check_party_move(move: int) -> void:
	_events.var_set(VAR_RESULT, PARTY_SIZE)
	for index: int in _events.party.size():
		var mon: Dictionary = _events.party[index]
		if not bool(mon["egg"]) and move in mon["moves"]:
			_events.var_set(VAR_RESULT, index)
			_events.var_set(VAR_0X8004, _data.gen3_species_id(int(mon["species"])))
			return


func usable_mons() -> int: # `GetMonsStateToDoubles_2`: how many unfainted, hatched Pokémon the player can send out.
	var count: int = 0
	for mon: Dictionary in _events.party:
		if not bool(mon["egg"]) and int(mon["hp"]) != 0:
			count += 1
	return count


func doubles_state() -> int: # `HasEnoughMonsForDoubleBattle`'s `PLAYER_HAS_*`: two usable 0, a lone Pokémon 1, one usable of several 2.
	if _events.party.size() == 1:
		return 1
	return 0 if usable_mons() > 1 else 2


func speech(pointer: int) -> String: # One of a script's texts by its pointer, filled in; empty for none.
	var row: Dictionary = _data.world_script_data("texts", Gen3Layout.rom_offset(pointer)) if pointer != 0 else {}
	if row.is_empty():
		return ""
	var bytes := PackedByteArray(row["bytes"])
	return filled(Gen3Text.decode_fixed(_events.game, bytes, 0, bytes.size()))


func filled(text: String) -> String:
	return Gen3Text.expand_placeholders(text, placeholders())


func placeholders() -> Dictionary: # The values of `GetExpandedPlaceholder`, the string buffers first so that their own placeholders expand too.
	var frlg: bool = _events.game in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	var rival: String = _events.rival_name
	if rival.is_empty():
		rival = ("GREEN" if gender == 0 else "RED") if frlg else ("MAY" if gender == 0 else "BRENDAN")
	return {"STR_VAR_1": strings[0], "STR_VAR_2": strings[1], "STR_VAR_3": strings[2], "UNKNOWN_STR": "", "KUN": "",
		"PLAYER": _events.player_name, "RIVAL": rival, "VERSION": VERSION_NAMES[_events.game],
		"AQUA": "AQUA", "MAGMA": "MAGMA", "ARCHIE": "ARCHIE", "MAXIE": "MAXIE", "KYOGRE": "KYOGRE",
		"GROUDON": "GROUDON"}
