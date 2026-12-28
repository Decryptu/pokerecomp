class_name Gen5SramMons
extends Gen4SramMons
## The Pokémon of a Generation 5 save: the party, the PC, the Battle Box and the Day Care's guests.

const NAMES_AT: int = 4
const PAPERS_AT: int = 0x3C4
const UNLOCKED_AT: int = 0x3DC
const OPEN_AT: int = 0x3DD
const FRONTS_AT: int = 0x530 ## Whom the summary shows from the front, a bit for each of the party.
const JOINED_AT: int = 4
const GUESTS: int = 2
const GUEST: int = 0xE4 ## Whether somebody is there, the Pokémon and its steps.
const EGG_AT: int = 0x1C8
const SEED_AT: int = 0x1CC


func _party_size() -> int:
	return Gen5MonCodec.PARTY_SIZE_5


func _decoded(bytes: PackedByteArray) -> Dictionary:
	return Gen5MonCodec.decode(_data, bytes)


func _encoded(mon: Dictionary, boxed_up: bool) -> PackedByteArray:
	return Gen5MonCodec.encode(_data, mon, boxed_up)


func run(parts: Gen5SramParts, row: Dictionary) -> String:
	var extra: Dictionary = row.get_or_add("extra", {})
	var refusal: String = party(parts.block("party"), 0, row)
	if refusal == "":
		_backs(parts.block("party"), extra, (row["party"] as Array).size())
		_store(parts.block("storage"), extra)
	for number: int in Gen5State.PC_BOXES:
		refusal = refusal if refusal != "" else box(parts.numbered("boxes", number), 0, row, number)
	refusal = refusal if refusal != "" else _battle_box(parts.block("battle_box"), extra)
	refusal = refusal if refusal != "" else _daycare(parts, extra)
	return refusal if refusal != "" or not parts.later else _joined(parts.block("city"), extra)


func _joined(block: Gen5SramBlock, extra: Dictionary) -> String: ## The one that Kyurem took in.
	if _writing:
		put_boxed(block, JOINED_AT, extra.get(Gen5PartyItems.PARTNER, {}), _party_size())
		return ""
	var mon: Variant = boxed(block, JOINED_AT, _party_size())
	if mon == null:
		return DAMAGED
	if not (mon as Dictionary).is_empty():
		extra[Gen5PartyItems.PARTNER] = mon
	return ""


func _backs(block: Gen5SramBlock, extra: Dictionary, count: int) -> void:
	var backs: Dictionary = extra.get_or_add("summary_backs", {})
	for slot: int in count:
		var mask: int = 1 << slot
		if not _writing:
			backs[str(slot)] = block.bytes[FRONTS_AT] & mask == 0
		else:
			block.bytes[FRONTS_AT] = block.bytes[FRONTS_AT] & ~mask | (0 if backs.get(str(slot), false) else mask)


func _store(block: Gen5SramBlock, extra: Dictionary) -> void:
	var storage: Dictionary = extra.get_or_add("storage", {})
	block.fields(storage, {"current": [0, 4], "unlocked": [UNLOCKED_AT, 1], "open": [OPEN_AT, 1]}, 0)
	block.numbers(storage, "wallpapers", PAPERS_AT, Gen5State.PC_BOXES)
	var names: Array = storage.get_or_add("names", [])
	for number: int in Gen5State.PC_BOXES:
		var one: Dictionary = {"name": names[number]} if number < names.size() else {}
		block.text(one, "name", NAMES_AT + number * NAME_BYTES, NAME_LENGTH)
		if not _writing:
			names.append(one["name"])


func _battle_box(block: Gen5SramBlock, extra: Dictionary) -> String:
	var mons: Array = extra.get_or_add("battle_box", [])
	for slot: int in Gen4State.MOST_PARTY:
		var at: int = slot * Gen4MonCodec.BOX_SIZE
		if _writing:
			put_boxed(block, at, mons[slot] if slot < mons.size() else {})
			continue
		var mon: Variant = boxed(block, at)
		if mon == null:
			return DAMAGED
		if not (mon as Dictionary).is_empty():
			mons.append(mon)
	return ""


func _daycare(parts: Gen5SramParts, extra: Dictionary) -> String:
	var block: Gen5SramBlock = parts.block("daycare")
	var kept: Dictionary = (extra.get_or_add("field", {}) as Dictionary).get_or_add("daycare", {"mons": [], "egg": false, "seed": "0", "steps": 0})
	var mons: Array = kept["mons"]
	for slot: int in GUESTS:
		var at: int = slot * GUEST
		if _writing:
			block.put(at, 4, int(slot < mons.size()))
			put_boxed(block, at + 4, mons[slot]["mon"] if slot < mons.size() else {}, _party_size())
			block.put(at + GUEST - 4, 4, int(mons[slot]["steps"]) if slot < mons.size() else 0)
		elif block.peek(at, 4) != 0:
			var mon: Variant = boxed(block, at + 4, _party_size())
			if mon == null or (mon as Dictionary).is_empty():
				return DAMAGED
			mons.append({"mon": mon, "steps": block.peek(at + GUEST - 4, 4)})
	block.switch(kept, "egg", EGG_AT)
	if parts.later and _writing:
		block.bytes.encode_s64(SEED_AT, str(kept["seed"]).to_int())
	elif parts.later:
		kept["seed"] = str(block.large(SEED_AT))
	return ""
