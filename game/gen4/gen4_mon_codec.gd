class_name Gen4MonCodec
extends RefCounted

## `BoxPokemon` (136 bytes) and `Pokemon` (236) as the cartridge keeps them: four blocks of 32 bytes in an
## order the personality picks, each word XORed with the generator seeded by their checksum, and the party
## part by the personality. To and from the Dictionary of [Gen4Mon].

const BOX_SIZE: int = 136
const PARTY_SIZE: int = 236
const BLOCKS_AT: int = 8
const BLOCK: int = 32
const NAME_LENGTH: int = 11
const TRAINER_NAME_LENGTH: int = 8
const MAIL_AT: int = 156
const SEALS_AT: int = 212
const ANY_ORDERS: int = 24
const OLD_LOCATIONS: Array = [[0, 111], [2000, 2010], [3000, 3076]] ## `sub_0201708C`: the places Diamond and Pearl know; later ones are kept apart.
const FARAWAY: int = 3002 ## What Diamond and Pearl are told instead.
const GAMES: Dictionary = {RomRegistry.DIAMOND: 10, RomRegistry.PEARL: 11, RomRegistry.PLATINUM: 12, RomRegistry.HEARTGOLD: 7, RomRegistry.SOULSILVER: 8,
	RomRegistry.WHITE: 20, RomRegistry.BLACK: 21, RomRegistry.WHITE2: 22, RomRegistry.BLACK2: 23}


static func order_of(personality: int) -> Array[int]: ## `BoxPokemon_GetDataBlock`: where blocks A, B, C and D lie.
	var pick: int = (personality >> 13 & 31) % ANY_ORDERS
	var left: Array[int] = [0, 1, 2, 3] ## The blocks in the order they are stored.
	var stored: Array[int] = []
	for place: int in 4:
		var group: int = [6, 2, 1, 1][place]
		stored.append(left.pop_at(pick / group))
		pick %= group
	var out: Array[int] = []
	for block: int in 4:
		out.append(stored.find(block))
	return out


static func crypt(bytes: PackedByteArray, from: int, to: int, seed_value: int) -> void: ## `EncodeData`; the same call undoes it.
	var random := Gen3Random.new()
	random.value = seed_value
	for at: int in range(from, to, 2):
		bytes.encode_u16(at, bytes.decode_u16(at) ^ random.next())


static func checksum(bytes: PackedByteArray) -> int: ## `Pokemon_GetDataChecksum`, over the decrypted blocks.
	var sum: int = 0
	for at: int in range(BLOCKS_AT, BOX_SIZE, 2):
		sum += bytes.decode_u16(at)
	return sum & 0xFFFF


static func opened(plain: PackedByteArray) -> Array[PackedByteArray]: ## Decrypts [param plain] in place and gives blocks A to D; none when nobody is there or the checksum fails.
	var blocks: Array[PackedByteArray] = []
	if plain.size() < BOX_SIZE:
		return blocks
	crypt(plain, BLOCKS_AT, BOX_SIZE, plain.decode_u16(6))
	var order: Array[int] = order_of(plain.decode_u32(0))
	if checksum(plain) != plain.decode_u16(6) or plain.decode_u16(BLOCKS_AT + order[0] * BLOCK) == 0:
		return blocks
	for block: int in 4:
		blocks.append(plain.slice(BLOCKS_AT + order[block] * BLOCK, BLOCKS_AT + (order[block] + 1) * BLOCK))
	return blocks


## The record of a stored Pokémon; empty when nothing is there or its checksum fails. [param bytes] of 136 are a boxed one.
static func decode(data: GameData, bytes: PackedByteArray) -> Dictionary:
	var plain: PackedByteArray = bytes.duplicate()
	var blocks: Array[PackedByteArray] = opened(plain)
	if blocks.is_empty():
		return {}
	var mon: Dictionary = _read(plain, blocks)
	mon["leaves"] = blocks[1][25]
	mon["nickname"] = Gen4Text.decode(blocks[2].slice(0, NAME_LENGTH * 2))
	mon["ot_name"] = Gen4Text.decode(blocks[3].slice(0, TRAINER_NAME_LENGTH * 2))
	mon["egg_location"] = _location(int(mon["egg_location"]), blocks[1].decode_u16(28))
	mon["met_location"] = _location(int(mon["met_location"]), blocks[1].decode_u16(30))
	mon["ball_hgss"] = blocks[3][30]
	mon["mood"] = blocks[3].decode_s8(31)
	var abilities: Array = Gen4Mon.record(data, int(mon["species"]), int(mon["form"])).get("abilities", [0, 0])
	mon["ability_num"] = int(int(mon["personality"]) & 1 != 0 and int(abilities[1]) == int(mon["ability"]))
	if plain.size() >= PARTY_SIZE:
		_read_party(mon, plain, PARTY_SIZE)
		mon["mail"] = Gen4Mail.keep(data.id, plain.slice(MAIL_AT, MAIL_AT + Gen4Mail.SIZE))
		mon["seals"] = Array(plain.slice(SEALS_AT, PARTY_SIZE))
	else:
		Gen4Mon.calculate_stats(data, mon)
	return mon


static func _read(plain: PackedByteArray, blocks: Array[PackedByteArray]) -> Dictionary: ## What Generation 5 kept where it was.
	var mon: Dictionary = {"personality": plain.decode_u32(0), "status": 0, "hp": 0, "stats": [0, 0, 0, 0, 0, 0], "capsule": 0, "seals": [], "mail": ""}
	_read_a(mon, blocks[0])
	_read_b(mon, blocks[1])
	mon["met_game"] = _game_name(blocks[2][23])
	mon["ribbons"]["contest"] = blocks[2].decode_u64(24)
	_read_d(mon, blocks[3])
	return mon


static func _game_name(number: int) -> Variant:
	var name: Variant = GAMES.find_key(number)
	return String(name) if name != null else number


static func _read_a(mon: Dictionary, a: PackedByteArray) -> void:
	mon.merge({
		"species": a.decode_u16(0), "item": a.decode_u16(2), "ot_id": a.decode_u32(4), "exp": a.decode_u32(8), "friendship": a[12], "ability": a[13],
		"markings": a[14], "language": a[15], "evs": Array(a.slice(16, 22)), "contest": Array(a.slice(22, 28)),
		"ribbons": {"sinnoh": a.decode_u32(28)},
	})


static func _read_b(mon: Dictionary, b: PackedByteArray) -> void:
	var word: int = b.decode_u32(16)
	var moves: Array = []
	var pp: Array = []
	var ups: Array = []
	for slot: int in 4:
		if b.decode_u16(slot * 2) != 0:
			moves.append(b.decode_u16(slot * 2))
			pp.append(b[8 + slot])
			ups.append(b[12 + slot])
	mon.merge({
		"moves": moves, "pp": pp, "pp_ups": ups, "ivs": range(6).map(func(stat: int) -> int: return word >> stat * 5 & 31), "egg": word >> 30 & 1 != 0,
		"fateful": b[24] & 1 != 0, "gender": b[24] >> 1 & 3, "form": b[24] >> 3,
	})
	mon["ribbons"]["hoenn"] = b.decode_u32(20)


static func _read_d(mon: Dictionary, d: PackedByteArray) -> void:
	mon.merge({
		"egg_date": Array(d.slice(16, 19)), "met_date": Array(d.slice(19, 22)), "egg_location": d.decode_u16(22), "met_location": d.decode_u16(24),
		"pokerus": d[26], "ball": d[27], "met_level": d[28] & 0x7F, "ot_gender": d[28] >> 7, "met_terrain": d[29],
	})


static func _location(old: int, new: int) -> int:
	return new if old == FARAWAY and new != 0 else old


static func _read_party(mon: Dictionary, plain: PackedByteArray, size: int) -> void:
	crypt(plain, BOX_SIZE, size, int(mon["personality"]))
	mon["status"] = plain.decode_u32(136)
	mon["level"] = plain[140]
	mon["capsule"] = plain[141]
	mon["hp"] = plain.decode_u16(142)
	mon["stats"] = range(6).map(func(stat: int) -> int: return plain.decode_u16(144 + stat * 2))


static func encode(data: GameData, mon: Dictionary, boxed: bool = false) -> PackedByteArray: ## The bytes of [param mon], encrypted; 136 when [param boxed].
	if int(mon["ball"]) >= Gen4Mon.JOHTO_BALL_ITEMS: # As catches were first stored.
		Gen4Mon.put_in_ball(mon, int(mon["ball"]), true)
	var blocks: Array[PackedByteArray] = _written(data, mon)
	blocks[1][25] = int(mon.get("leaves", 0))
	_write_name(blocks[2], String(mon["nickname"]), NAME_LENGTH)
	_write_name(blocks[3], String(mon["ot_name"]), TRAINER_NAME_LENGTH)
	_write_location(blocks[3], 22, blocks[1], 28, int(mon.get("egg_location", 0)))
	_write_location(blocks[3], 24, blocks[1], 30, int(mon.get("met_location", 0)))
	blocks[3][30] = int(mon.get("ball_hgss", 0))
	blocks[3].encode_s8(31, int(mon.get("mood", 0)))
	return sealed(int(mon["personality"]), blocks, PackedByteArray() if boxed else _party_part(data.id, mon))


static func sealed(personality: int, blocks: Array[PackedByteArray], party: PackedByteArray) -> PackedByteArray: ## [method opened] undone; [param party] is what only one of the party has.
	var out := PackedByteArray()
	out.resize(BLOCKS_AT)
	var order: Array[int] = order_of(personality)
	for place: int in 4:
		out.append_array(blocks[order.find(place)])
	out.encode_u32(0, personality)
	out.encode_u16(6, checksum(out))
	crypt(out, BLOCKS_AT, BOX_SIZE, out.decode_u16(6))
	out.append_array(party)
	crypt(out, BOX_SIZE, out.size(), personality)
	return out


static func _written(data: GameData, mon: Dictionary) -> Array[PackedByteArray]: ## The blocks, with what Generation 5 kept where it was.
	var blocks: Array[PackedByteArray] = []
	for block: int in 4:
		var empty := PackedByteArray()
		empty.resize(BLOCK)
		blocks.append(empty)
	_write_a(data, mon, blocks[0])
	_write_b(data, mon, blocks[1])
	blocks[2][23] = int(GAMES.get(StringName(str(mon["met_game"])), mon["met_game"] if mon["met_game"] is int or mon["met_game"] is float else 12))
	blocks[2].encode_u64(24, int((mon.get("ribbons", {}) as Dictionary).get("contest", 0)))
	_write_d(mon, blocks[3])
	return blocks


static func _write_a(data: GameData, mon: Dictionary, a: PackedByteArray) -> void:
	a.encode_u16(0, int(mon["species"]))
	a.encode_u16(2, int(mon["item"]))
	a.encode_u32(4, int(mon["ot_id"]))
	a.encode_u32(8, int(mon["exp"]))
	a[12] = int(mon["friendship"])
	a[13] = Gen4Mon.ability(data, mon)
	a[14] = int(mon.get("markings", 0))
	a[15] = int(mon.get("language", 2))
	for stat: int in 6:
		a[16 + stat] = int(mon["evs"][stat])
		a[22 + stat] = int(mon.get("contest", [0, 0, 0, 0, 0, 0])[stat])
	a.encode_u32(28, int((mon.get("ribbons", {}) as Dictionary).get("sinnoh", 0)))


static func _write_b(data: GameData, mon: Dictionary, b: PackedByteArray) -> void:
	var word: int = int(bool(mon["egg"])) << 30 | int(Gen4Mon.has_nickname(data, mon)) << 31
	for slot: int in (mon["moves"] as Array).size():
		b.encode_u16(slot * 2, int(mon["moves"][slot]))
		b[8 + slot] = int(mon["pp"][slot])
		b[12 + slot] = int(mon["pp_ups"][slot])
	for stat: int in 6:
		word |= int(mon["ivs"][stat]) << stat * 5
	b.encode_u32(16, word)
	b.encode_u32(20, int((mon.get("ribbons", {}) as Dictionary).get("hoenn", 0)))
	b[24] = int(bool(mon.get("fateful", false))) | Gen4Mon.gender(data, mon) << 1 | int(mon.get("form", 0)) << 3


static func _write_d(mon: Dictionary, d: PackedByteArray) -> void:
	for part: int in 3:
		d[16 + part] = int(mon.get("egg_date", [0, 0, 0])[part])
		d[19 + part] = int(mon.get("met_date", [0, 0, 0])[part])
	d.encode_u16(22, int(mon.get("egg_location", 0)))
	d.encode_u16(24, int(mon.get("met_location", 0)))
	d[26] = int(mon.get("pokerus", 0))
	d[27] = int(mon["ball"])
	d[28] = int(mon["met_level"]) & 0x7F | int(mon.get("ot_gender", 0)) << 7
	d[29] = int(mon.get("met_terrain", 0))


static func _write_location(d: PackedByteArray, old_at: int, b: PackedByteArray, new_at: int, location: int) -> void:
	var known: bool = OLD_LOCATIONS.any(func(run: Array) -> bool: return location >= int(run[0]) and location <= int(run[1]))
	d.encode_u16(old_at, location if known else FARAWAY)
	b.encode_u16(new_at, location)


static func _write_name(into: PackedByteArray, name: String, length: int) -> void:
	var codes: PackedByteArray = Gen4Text.encode(name)
	for place: int in length:
		into.encode_u16(place * 2, codes.decode_u16(place * 2) if place * 2 < codes.size() and place < length - 1 else Gen4Text.EOS)


static func _party_start(mon: Dictionary, size: int, status: int, mail: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size - BOX_SIZE)
	out.encode_u32(0, status)
	out[4] = int(mon["level"])
	out[5] = int(mon.get("capsule", 0))
	out.encode_u16(6, int(mon["hp"]))
	for stat: int in 6:
		out.encode_u16(8 + stat * 2, int(mon["stats"][stat]))
	for at: int in mail.size():
		out[MAIL_AT - BOX_SIZE + at] = mail[at]
	return out


static func _party_part(game: StringName, mon: Dictionary) -> PackedByteArray:
	var out: PackedByteArray = _party_start(mon, PARTY_SIZE, int(mon["status"]), Gen4Mail.raw_of(game, String(mon.get("mail", ""))))
	var seals: Array = mon.get("seals", [])
	for at: int in mini(seals.size(), PARTY_SIZE - SEALS_AT):
		out[SEALS_AT - BOX_SIZE + at] = int(seals[at])
	return out
