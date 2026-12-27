class_name Gen5MonCodec
extends Gen4MonCodec

## A Pokémon as Generation 5 stores it: [Gen4MonCodec]'s 136 bytes in a box, whose spare ones now hold the
## nature and the hidden ability, and 220 in the party, whose status is a number instead of flags.

const PARTY_SIZE_5: int = 220
const STATUSES: Array[int] = [0, MonRecord.PARALYSIS, 1, MonRecord.FREEZE, MonRecord.BURN, MonRecord.POISON] ## A sleep's length is drawn again in battle.


static func decode(data: GameData, bytes: PackedByteArray) -> Dictionary:
	var plain: PackedByteArray = bytes.duplicate()
	var blocks: Array[PackedByteArray] = opened(plain)
	if blocks.is_empty():
		return {}
	var mon: Dictionary = _read(plain, blocks)
	mon.merge({"nature": blocks[1][25], "hidden_ability": blocks[1][26] & 1 != 0, "of_n": blocks[1][26] & 2 != 0, "fame": blocks[3][31],
		"nickname": Gen5Text.name_from(blocks[2].slice(0, NAME_LENGTH * 2)), "ot_name": Gen5Text.name_from(blocks[3].slice(0, TRAINER_NAME_LENGTH * 2)),
		"leaves": 0, "mood": 0, "ball_hgss": 0})
	mon["ability_num"] = _slot(mon, Gen5Mon.record(data, int(mon["species"]), int(mon["form"])).get("abilities", [0, 0]))
	if plain.size() < PARTY_SIZE_5:
		Gen5Mon.calculate_stats(data, mon)
		mon["hp"] = Gen5Mon.max_hp(mon)
		return mon
	_read_party(mon, plain, PARTY_SIZE_5)
	var status: int = int(mon["status"]) & 0xFF
	mon["status"] = STATUSES[status] if status < STATUSES.size() else 0
	mon["mail"] = Gen4Mail.keep(data.id, plain.slice(MAIL_AT, MAIL_AT + Gen4Mail.SIZE))
	return mon


static func _slot(mon: Dictionary, abilities: Array) -> int: # The personality tells when the ability cannot.
	if int(abilities[1]) == 0:
		return 0
	if bool(mon["hidden_ability"]) or int(abilities[0]) == int(abilities[1]):
		return int(mon["personality"]) >> Gen5Mon.GEN5_ABILITY_BIT & 1
	return int(int(abilities[1]) == int(mon["ability"]))


static func encode(data: GameData, mon: Dictionary, boxed: bool = false) -> PackedByteArray:
	var blocks: Array[PackedByteArray] = _written(data, mon)
	blocks[1][25] = Gen5Mon.nature(mon)
	blocks[1][26] = int(bool(mon.get("hidden_ability", false))) | int(bool(mon.get("of_n", false))) << 1
	_put(blocks[2], Gen5Text.name_bytes(String(mon["nickname"]), NAME_LENGTH))
	_put(blocks[3], Gen5Text.name_bytes(String(mon["ot_name"]), TRAINER_NAME_LENGTH))
	blocks[3][31] = int(mon.get("fame", 0))
	var party := PackedByteArray()
	if not boxed:
		party = _party_start(mon, PARTY_SIZE_5, status_number(int(mon["status"])), Gen4Mail.raw_of(data.id, String(mon.get("mail", ""))))
	return sealed(int(mon["personality"]), blocks, party)


static func status_number(flags: int) -> int: ## Its number among the cartridge's conditions.
	for number: int in range(1, STATUSES.size()):
		if flags & (MonRecord.SLEEP_MASK if number == 2 else STATUSES[number]) != 0:
			return number
	return 5 if flags & MonRecord.TOXIC != 0 else 0


static func _put(block: PackedByteArray, bytes: PackedByteArray) -> void:
	for at: int in bytes.size():
		block[at] = bytes[at]
