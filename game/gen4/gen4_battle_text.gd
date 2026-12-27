class_name Gen4BattleText
extends Gen4BattleEntry

## `BattleMessage_*` of `battle_system.c`: which entry of the battle's text bank a message is, once it is
## known whose side it speaks of, and what fills its gaps.

## What each `TAG_*` puts in the gaps: n a nickname, m a move, s a stat, i an item, # a number, t a trainer,
## k a trainer class, a an ability, y a type, p a species, b a PC box, f a flavor, c a condition.
const TAG_FORMATS: Array[String] = ["", "", "n", "m", "s", "i", "#", "#", "t", "nn", "nm", "na", "ns", "ny", "np", "ni", "n", "n#", "nt", "nb", "m", "mn", "mm", "an",
	"im", "##", "tt", "tn", "ti", "t#", "kt", "nnm", "nna", "nni", "nmm", "nm#", "nan", "nam", "nai", "nas", "nay", "nac", "na#", "nin", "nim", "nis", "nic", "nbb",
	"inf", "tnn", "ktn", "kti", "nanm", "nana", "nans", "nini", "tntn", "ktnn", "ktnt", "ktkt", "ktnktn"]
const TRMSG_WIN: int = 100
const OWN_LINES: Dictionary[int, String] = {TRMSG_WIN: "won", 1: "lost", 4: "lost"} ## `TRMSG_DEFEAT` and `TRMSG_DOUBLE_BATTLE_DEFEAT_1`
const TRAINER_ROW: int = 4 ## `trtbl`: a trainer and a kind of message, in the order of the text bank.

var _gaps: Dictionary = {} ## `strFormatter`, which nothing empties: "blacked out!" names nobody and shows the name of the line before.


func _side_shift(tags: int, params: Array, battler: int) -> int: ## `BattleMessage_CheckSide`: the player's Pokémon, a wild one and a trainer's have an entry each.
	if tags & TAG_GLOBAL_MESSAGE != 0:
		return 0
	if tags & TAG_SIDE_LOCAL_MESSAGE != 0:
		return _side(battler)
	var tag: int = tags & BATTLE_MESSAGE_TAGS
	if tag == TAG_NONE_SIDE_CONSCIOUS:
		return _side(int(params[0]) & 0xFF)
	if tag == TAG_MOVE_SIDE:
		return _side(int(params[1]) & 0xFF)
	var format: String = TAG_FORMATS[tag]
	var first: int = format.find("n")
	if first < 0 or format[0] == "t" or format[0] == "k":
		return 0
	var foe: int = _side(int(params[first]) & 0xFF)
	var owned: int = int(battle_type & BATTLE_TYPE_TRAINER != 0)
	var second: int = format.find("n", first + 1)
	if second < 0:
		return foe * (1 + owned)
	var other: int = _side(int(params[second]) & 0xFF)
	return 3 + owned * 2 + other if foe != 0 else other * (1 + owned)


func _message(id: int, tags: int, params: Array = [], battler: int = 0, digits: int = 0) -> void:
	var entry: int = id + _side_shift(tags, params, battler)
	_emit("message", {"text": _battle_text(entry, tags, params, digits), "bank": Gen4Records.bank_number(data.id, &"battle_strings"), "entry": entry})


func _battle_text(entry: int, tags: int, params: Array = [], digits: int = 0) -> String:
	var texts: PackedStringArray = data.gen4_names(&"battle_strings")
	var format: String = TAG_FORMATS[tags & BATTLE_MESSAGE_TAGS]
	for slot: int in mini(format.length(), params.size()):
		_gaps[slot] = _gap(format[slot], int(params[slot]), 0 if tags & BATTLE_MESSAGE_TAGS != TAG_NUMBERS else (digits if digits != 0 else 5))
	return Gen4Text.filled(texts[entry], _gaps) if entry < texts.size() else ""


func _gap(kind: String, value: int, digits: int = 0) -> String:
	match kind:
		"n": return _nickname(value)
		"m": return Gen4Records.move_name(data, value) if value >= 0 else ""
		"s": return _name_in(&"stat_names", value)
		"i": return String(data.item(value).get("name", ""))
		"#": return Gen4SummaryText.padded(value, digits)
		"t": return String(trainers[_seat(value & 3)].get("name", ""))
		"k": return String(trainers[_seat(value & 3)].get("class_name", ""))
		"a": return _name_in(&"ability_names", value)
		"y": return Gen4Records.type_name(data, value) if value >= 0 else ""
		"p": return String(data.species(int(_party_mon(value & 0xFF, value >> 8 & 0xFF).get("species", 0))).get("name", ""))
		"b": return String((setup.get("box_names", []) as Array)[value]) if value < (setup.get("box_names", []) as Array).size() else ""
		"f": return _name_in(&"flavor_names", value)
		"c": return _name_in(&"condition_names", value)
	return ""


func _nickname(tag: int) -> String:
	return String(_party_mon(tag & 0xFF, tag >> 8 & 0xFF).get("nickname", ""))


func _name_in(bank: StringName, entry: int) -> String:
	var names: PackedStringArray = data.gen4_names(bank)
	return names[entry] if entry >= 0 and entry < names.size() else ""


func _clear_message_box() -> void:
	_emit("clear_message")


func say(text: String) -> void: ## A mod's own line.
	_emit("message", {"text": text, "bank": -1, "entry": -1})


func _print_buffer() -> void: ## Shows what a check left in [member msg_buffer].
	_message(int(msg_buffer["id"]), int(msg_buffer["tags"]), msg_buffer["params"])


func _own_line(battler: int, kind: int) -> String: ## What a mod has the trainer say.
	return String(trainers[_seat(battler)].get(OWN_LINES.get(kind, ""), ""))


func _trainer_line(battler: int, kind: int) -> int: ## Where a trainer's message of `TRMSG_*` [param kind] stands in the bank, or -1.
	if not _own_line(battler, kind).is_empty():
		return 0
	var trainer: int = trainer_ids[_seat(battler)]
	var starts: PackedByteArray = files.member(&"trtblofs")
	var rows: PackedByteArray = files.member(&"trtbl")
	if trainer * 2 + 2 > starts.size():
		return -1
	for at: int in range(starts.decode_u16(trainer * 2), rows.size() - TRAINER_ROW + 1, TRAINER_ROW):
		if rows.decode_u16(at) != trainer:
			break
		if rows.decode_u16(at + 2) == kind:
			return at / TRAINER_ROW
	return -1


func _print_trainer_line(battler: int, kind: int) -> void: ## `BattleMessage_PrintTrainerMessage`; a facility's trainers bring their own words in the setup.
	var own: String = String(trainers[_seat(battler)]["won" if kind == TRMSG_WIN else "lost"]) if battle_type & BATTLE_TYPE_FRONTIER != 0 else _own_line(battler, kind)
	if battle_type & BATTLE_TYPE_FRONTIER != 0 or not own.is_empty():
		_emit("message", {"text": own, "bank": -1, "entry": -1, "trainer": battler})
		return
	var line: int = _trainer_line(battler, kind)
	var texts: PackedStringArray = data.gen4_names(&"trainer_messages")
	if line >= 0 and line < texts.size():
		_emit("message", {"text": texts[line], "bank": Gen4Records.bank_number(data.id, &"trainer_messages"), "entry": line, "trainer": battler})


func _trainer_message_due() -> bool: ## `BattleSystem_CheckTrainerMessage`: what the foe has to say, left in [member msg_temp].
	if battle_type & BATTLE_TYPE_FRONTIER_LINK != 0 or battle_type & BATTLE_TYPE_TRAINER == 0 or battle_type & BATTLE_TYPE_DOUBLES != 0:
		return false
	var foe: Gen4Battler = mons[1]
	var half: bool = foe.hp <= foe.max_hp() / 2
	var last: bool = _party(1).filter(func(mon: Dictionary) -> bool: return int(mon["hp"]) != 0).size() == 1
	if foe.times_damaged == 1 and status_mask_2 & SYSCTL_FIRST_DAMAGE_MSG_SHOWN == 0 and _trainer_line(1, TRMSG_FIRST_DAMAGE) >= 0:
		status_mask_2 |= SYSCTL_FIRST_DAMAGE_MSG_SHOWN
		msg_temp = TRMSG_FIRST_DAMAGE
		return true
	for row: Array in [[2, half, TRMSG_ACTIVE_BATTLER_HALF_HP], [4, last, TRMSG_LAST_BATTLER], [8, last and half, TRMSG_LAST_BATTLER_HALF_HP]]:
		if foe.message_flags & int(row[0]) == 0 and bool(row[1]) and _trainer_line(1, int(row[2])) >= 0:
			foe.message_flags |= int(row[0])
			msg_temp = int(row[2])
			return true
	return false
