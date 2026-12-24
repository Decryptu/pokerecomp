class_name Gen3SramMons
extends RefCounted # pokemon.c's `BoxPokemon` and `Pokemon` as [Gen3Mon]'s rows: four substructs in an order the personality picks, under a key and a checksum.

const BOX_BYTES: int = 80
const PARTY_BYTES: int = 100
const SECURE: int = 0x20
const PART: int = 12
const ORDERS: Array[String] = ["0123", "0132", "0213", "0312", "0231", "0321", "1023", "1032", "2013", "3012", "2031", "3021",
	"1203", "1302", "2103", "3102", "2301", "3201", "1230", "1320", "2130", "3120", "2310", "3210"] # Where growth, attacks, condition and the rest stand.
const GAMES: Array[String] = ["", "sapphire", "ruby", "emerald", "firered", "leafgreen"] # `VERSION_*`; the others keep their number.
const JAPANESE: int = 1
const ENGLISH: int = 2
const EGG_NAME: Array[int] = [0x60, 0x6F, 0x8B, 0xFF] # `sJapaneseEggNickname`.
const RIBBONS: Array[String] = ["champion", "winning", "victory", "artist", "effort", "marine", "land", "sky", "country", "national", "earth", "world"]
const MAIL_BYTES: int = 36
const NO_MAIL: int = 0xFF
const NAME: int = 10
const OWNER: int = 7


static func read_box(data: GameData, bytes: PackedByteArray, at: int) -> Dictionary: # `{}` for an empty slot, `{"refusal"}` for a broken one.
	if bytes[at + 0x13] & 2 == 0:
		return {}
	var block := Gen3SramBlock.new(data, _opened(bytes.slice(at, at + BOX_BYTES)), false)
	var mon: Dictionary = {"status": 0, "hp": 0, "stats": [0, 0, 0, 0, 0, 0]}
	_box(block, mon)
	if _sum(block.bytes) != block.bytes.decode_u16(0x1C) or int(mon["species"]) == 0:
		return {"refusal": "a Pokémon in the cartridge save is damaged"}
	if int(mon["language"]) == ENGLISH:
		mon.erase("language")
	for slot: int in range(Gen3Mon.MOVES - 1, -1, -1):
		if int(mon["moves"][slot]) == 0:
			Gen3Mon.forget_move(mon, slot)
	Gen3Mon.calculate_stats(data, mon)
	return mon


static func read_party(data: GameData, bytes: PackedByteArray, at: int) -> Dictionary:
	var mon: Dictionary = read_box(data, bytes, at)
	if mon.has("species"):
		_party(Gen3SramBlock.new(data, bytes.slice(at, at + PARTY_BYTES), false), mon)
		if data.species(int(mon["species"])).has("form_stats"):
			mon["stats"] = [mon["stats"][0]] + Gen3Mon.stats_of(mon, data.species(int(mon["species"]))["form_stats"], int(mon["level"])).slice(1)
	return mon


static func write_box(data: GameData, bytes: PackedByteArray, at: int, mon: Dictionary) -> void:
	var block := Gen3SramBlock.new(data, PackedByteArray(), true)
	block.bytes.resize(BOX_BYTES)
	if not mon.is_empty():
		_box(block, mon)
		block.bytes.encode_u16(0x1C, _sum(block.bytes))
		block.bytes = _closed(block.bytes)
	for index: int in BOX_BYTES:
		bytes[at + index] = block.bytes[index]


static func write_party(data: GameData, bytes: PackedByteArray, at: int, mon: Dictionary, mail: int = NO_MAIL) -> void:
	write_box(data, bytes, at, mon)
	var block := Gen3SramBlock.new(data, bytes.slice(at, at + PARTY_BYTES), true)
	if mon.is_empty():
		block.bytes.fill(0)
	elif data.species(int(mon["species"])).has("form_stats"): # The save keeps the normal form's; each cartridge puts its own over them.
		_party(block, mon.merged({"stats": Gen3Mon.stats_of(mon, data.species(int(mon["species"]))["stats"], int(mon["level"]))}, true))
	else:
		_party(block, mon)
	block.bytes[0x55] = mail
	for index: int in range(BOX_BYTES, PARTY_BYTES):
		bytes[at + index] = block.bytes[index]


static func _party(block: Gen3SramBlock, mon: Dictionary) -> void:
	block.number(mon, "status", 0x50, 4)
	block.number(mon, "level", 0x54)
	block.number(mon, "hp", 0x56, 2)
	block.numbers(mon, "stats", 0x58, 6, 2)


static func _box(block: Gen3SramBlock, mon: Dictionary) -> void: # On substructs in their own order, in the clear.
	block.number(mon, "personality", 0, 4)
	block.number(mon, "ot_id", 4, 4)
	block.text(mon, "nickname", 8, NAME)
	if block.writing:
		mon = mon.merged({"language": ENGLISH})
	if bool(mon.get("egg", false)): # Named in Japanese until it hatches.
		mon = mon.merged({"language": JAPANESE}, true)
		for index: int in EGG_NAME.size():
			block.bytes[8 + index] = EGG_NAME[index]
	block.number(mon, "language", 0x12)
	block.switch(mon, "egg", 0x13, 2)
	block.text(mon, "ot_name", 0x14, OWNER)
	block.number(mon, "markings", 0x1B)
	block.species(mon, "species", SECURE)
	block.number(mon, "item", SECURE + 2, 2)
	block.number(mon, "exp", SECURE + 4, 4)
	block.number(mon, "friendship", SECURE + 9)
	block.numbers(mon, "moves", SECURE + PART, 4, 2)
	block.numbers(mon, "pp", SECURE + PART + 8, 4)
	block.numbers(mon, "evs", SECURE + PART * 2, 6)
	block.numbers(mon, "contest", SECURE + PART * 2 + 6, 6)
	_bonuses(block, mon)
	_origin(block, mon, SECURE + PART * 3)
	if block.writing:
		block.bytes[0x13] |= 2


static func _bonuses(block: Gen3SramBlock, mon: Dictionary) -> void:
	if not block.writing:
		mon["pp_ups"] = range(4).map(func(slot: int) -> int: return block.bytes[SECURE + 8] >> slot * 2 & 3)
		return
	for slot: int in (mon["pp_ups"] as Array).size():
		block.bytes[SECURE + 8] |= (int(mon["pp_ups"][slot]) & 3) << slot * 2


static func _origin(block: Gen3SramBlock, mon: Dictionary, at: int) -> void: # `PokemonSubstruct3`.
	var row: Dictionary = mon.duplicate()
	var ribbons: Dictionary = row.get("ribbons", {})
	row["game"] = maxi(GAMES.find(String(row.get("met_game", ""))), 0)
	if row["game"] == 0:
		row["game"] = String(row.get("met_game", "")).to_int()
	block.number(row, "pokerus", at)
	block.number(row, "met_location", at + 1)
	block.bits(row, "met_level", at + 2, 0, 7, 2)
	block.bits(row, "game", at + 2, 7, 4, 2)
	block.bits(row, "ball", at + 2, 11, 4, 2)
	block.bits(row, "ot_gender", at + 2, 15, 1, 2)
	var ivs: Dictionary = {}
	for stat: int in 6:
		ivs[str(stat)] = row["ivs"][stat] if block.writing else 0
		block.bits(ivs, str(stat), at + 4, stat * 5, 5)
	block.bits(row, "egg", at + 4, 30)
	block.bits(row, "ability_num", at + 4, 31)
	for contest: int in Gen3Ribbons.CONTESTS.size():
		block.bits(ribbons, Gen3Ribbons.CONTESTS[contest], at + 8, contest * 3, 3)
	for ribbon: int in RIBBONS.size():
		block.bits(ribbons, RIBBONS[ribbon], at + 8, 15 + ribbon)
	block.switch(row, "fateful", at + 8, 31, 4)
	if block.writing:
		return
	for name: String in ribbons.keys():
		if int(ribbons[name]) == 0:
			ribbons.erase(name)
	mon.merge({"pokerus": row["pokerus"], "met_location": row["met_location"], "met_level": row["met_level"], "ball": row["ball"], "ot_gender": row["ot_gender"],
		"met_game": GAMES[row["game"]] if int(row["game"]) < GAMES.size() else str(row["game"]), "ivs": ivs.values(), "ability_num": row["ability_num"], "ribbons": ribbons})
	mon["egg"] = row["egg"] != 0
	if mon["egg"]:
		mon["nickname"] = Gen3Daycare.EGG_NAME
		mon["language"] = ENGLISH
	if row["fateful"]:
		mon["fateful"] = true


static func _sum(clear: PackedByteArray) -> int: # `CalculateBoxMonChecksum`.
	var sum: int = 0
	for at: int in range(SECURE, BOX_BYTES, 2):
		sum += clear.decode_u16(at)
	return sum & 0xFFFF


static func _opened(box: PackedByteArray) -> PackedByteArray:
	var clear: PackedByteArray = _keyed(box)
	var out: PackedByteArray = clear.slice(0, SECURE)
	for part: int in 4:
		var from: int = SECURE + ORDERS[clear.decode_u32(0) % 24][part].to_int() * PART
		out.append_array(clear.slice(from, from + PART))
	return out


static func _closed(clear: PackedByteArray) -> PackedByteArray:
	var out: PackedByteArray = clear.duplicate()
	for part: int in 4:
		var to: int = SECURE + ORDERS[clear.decode_u32(0) % 24][part].to_int() * PART
		for index: int in PART:
			out[to + index] = clear[SECURE + part * PART + index]
	return _keyed(out)


static func _keyed(box: PackedByteArray) -> PackedByteArray: # `EncryptBoxMon`, its own opposite.
	var out: PackedByteArray = box.duplicate()
	var word: int = box.decode_u32(0) ^ box.decode_u32(4)
	for at: int in range(SECURE, BOX_BYTES, 4):
		out.encode_u32(at, box.decode_u32(at) ^ word)
	return out


static func letter(block: Gen3SramBlock, row: Dictionary, at: int) -> void: # `struct Mail`, a [Gen3Mailbox] row.
	block.numbers(row, "words", at, Gen3Mailbox.WORDS, 2)
	block.text(row, "name", at + 0x12, 8)
	block.number(row, "trainer_id", at + 0x1A, 4)
	block.species(row, "species", at + 0x1E)
	block.number(row, "item", at + 0x20, 2)
