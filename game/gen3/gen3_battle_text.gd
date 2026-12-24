class_name Gen3BattleText
extends Gen3BattleState # `battle_message.c`: the string table, its own placeholder codes and the text buffers' `B_BUFF_*` codes.

const TOKENS: Dictionary = { # What each `$FD xx` stands for, `B_TXT_*` in every engine's own order.
	&"ruby": ["buffer_1", "buffer_2", "mon_0", "mon_1", "mon_2", "mon_3", "mon_0", "mon_1", "mon_2", "mon_3", "attacker_left", "attacker_partner", "attacker", "target", "effect", "active",
		"script", "current_move", "chosen_move", "last_item", "last_ability", "attacker_ability", "target_ability", "script_ability", "effect_ability", "class_a", "name_a", "player", "player",
		"name_a", "name_b", "name_a", "player", "lose_a", "script_party", "pc_owner", "attacker_prefix_1", "target_prefix_1", "attacker_prefix_2", "target_prefix_2", "attacker_prefix_3",
		"target_prefix_3", "buffer_3"],
	&"firered": ["buffer_1", "buffer_2", "var_1", "var_2", "var_3", "mon_0", "mon_1", "mon_2", "mon_3", "mon_0", "mon_1", "mon_2", "mon_3", "attacker_left", "attacker_partner", "attacker", "target",
		"effect", "active", "script", "current_move", "chosen_move", "last_item", "last_ability", "attacker_ability", "target_ability", "script_ability", "effect_ability", "class_a", "name_a", "player",
		"player", "name_a", "name_b", "name_a", "player", "lose_a", "win_a", "script_party", "pc_owner", "attacker_prefix_1", "target_prefix_1", "attacker_prefix_2", "target_prefix_2",
		"attacker_prefix_3", "target_prefix_3", "lose_b", "win_b", "buffer_3"],
	&"emerald": ["buffer_1", "buffer_2", "var_1", "var_2", "var_3", "mon_0", "mon_1", "mon_2", "mon_3", "mon_0", "mon_1", "mon_2", "mon_3", "attacker_left", "attacker_partner", "attacker", "target",
		"effect", "active", "script", "current_move", "chosen_move", "last_item", "last_ability", "attacker_ability", "target_ability", "script_ability", "effect_ability", "class_a", "name_a", "player",
		"player", "name_a", "name_b", "name_a", "player", "lose_a", "win_a", "script_party", "pc_owner", "attacker_prefix_1", "target_prefix_1", "attacker_prefix_2", "target_prefix_2",
		"attacker_prefix_3", "target_prefix_3", "class_b", "name_b", "lose_b", "win_b", "partner_class", "partner_name", "buffer_3"],
}
const SPEECHES: Dictionary = {"lose_a": "defeat_text_a", "lose_b": "defeat_text_b", "win_a": "victory_text", "win_b": "victory_text_b"}
const RIVAL_CLASSES: Array[int] = [81, 89, 90] # FireRed's RIVAL_EARLY, RIVAL_LATE and CHAMPION, who go by the name the player gave.
const FIRST_STRING: int = 12 # `BATTLESTRINGS_TABLE_START`.
const PRESS: String = "<PAUSE_UNTIL_PRESS>"

var text_buffer_1: Array[int] = []
var text_buffer_2: Array[int] = []
var text_buffer_3: Array[int] = []
var string_vars: Array[String] = ["", "", ""]
var string_move_type: int = 0
var hp_scale: int = 0
var script_party_index: int = 0
var last_message: String = ""
var _voice: StringName = Gen3Font.NORMAL # The font of the speech being put in a message.

var _strings: Dictionary = {}


func _open(from: GameData, options: Dictionary) -> void:
	super(from, options)
	for buffer: Array[int] in [text_buffer_1, text_buffer_2, text_buffer_3]:
		buffer.resize(24)
		buffer.fill(Gen3Text.EOS)


func _fill_buffer(buffer: Array[int], codes: Array) -> void:
	buffer.fill(Gen3Text.EOS)
	buffer[0] = Gen3Text.PLACEHOLDER
	for at: int in mini(codes.size(), buffer.size() - 2):
		buffer[at + 1] = int(codes[at]) & 0xFF


func _buff_string(buffer: Array[int], first: int, second: int = -1) -> void: # `PREPARE_STRING_BUFFER`, twice where two words follow each other.
	_fill_buffer(buffer, [0, first, first >> 8] if second < 0 else [0, first, first >> 8, 0, second, second >> 8])


func _buff_number(buffer: Array[int], digits: int, value: int, size: int = 2) -> void:
	_fill_buffer(buffer, [1, size, digits, value, value >> 8] if size < 4 else [1, size, digits, value, value >> 8, value >> 16, value >> 24])


func _buff_move(buffer: Array[int], move: int) -> void:
	_fill_buffer(buffer, [2, move, move >> 8])


func _buff_type(buffer: Array[int], type: int) -> void:
	_fill_buffer(buffer, [3, type])


func _buff_nick(buffer: Array[int], battler: int, party_index: int, prefixed: bool = false) -> void:
	_fill_buffer(buffer, [4 if prefixed else 7, battler, party_index])


func _buff_stat(buffer: Array[int], stat: int) -> void:
	_fill_buffer(buffer, [5, stat])


func _buff_species(buffer: Array[int], species: int) -> void:
	_fill_buffer(buffer, [6, species, species >> 8])


func _buff_flavor(buffer: Array[int], flavor: int) -> void:
	_fill_buffer(buffer, [8, flavor])


func _buff_ability(buffer: Array[int], ability: int) -> void:
	_fill_buffer(buffer, [9, ability])


func _buff_item(buffer: Array[int], item: int) -> void:
	_fill_buffer(buffer, [0xA, item, item >> 8])


func _buff_text(buffer: Array[int], name: String) -> void: # `StringCopy` of one of the status words.
	var text: PackedByteArray = _assets.bytes("text_" + name)
	buffer.fill(Gen3Text.EOS)
	for at: int in mini(text.size(), buffer.size()):
		buffer[at] = text[at]


func _buff_words(buffer: Array[int], words: String) -> void:
	var text: PackedByteArray = Gen3Text.encode(words)
	buffer.fill(Gen3Text.EOS)
	for at: int in mini(text.size(), buffer.size()):
		buffer[at] = text[at]


func _text(name: String) -> String:
	return _expand(_assets.bytes("text_" + name)) if _assets.has("text_" + name) else ""


func _entry(table: String, index: int) -> PackedByteArray: # One of a packed table's texts.
	if not _strings.has(table):
		var rows: Array[PackedByteArray] = []
		var packed: PackedByteArray = _assets.bytes("text_" + table) if _assets.has("text_" + table) else _assets.bytes(table)
		var start: int = 0
		while start < packed.size():
			var end: int = start
			while end < packed.size() and packed[end] != Gen3Text.EOS:
				end += maxi(1, Gen3Text.unit_width(game, packed, end))
			rows.append(packed.slice(start, end))
			start = end + 1
		_strings[table] = rows
	var texts: Array = _strings[table]
	return texts[index] if index >= 0 and index < texts.size() else PackedByteArray()


func _string(id: int) -> String: # A `gBattleStringsTable` entry, expanded.
	return _expand(_entry("strings", id - FIRST_STRING))


func _expand(text: PackedByteArray) -> String: # `BattleStringExpandPlaceholders`.
	var out: String = ""
	var start: int = 0
	var at: int = 0
	while at < text.size() and text[at] != Gen3Text.EOS:
		if text[at] != Gen3Text.PLACEHOLDER:
			at += maxi(1, Gen3Text.unit_width(game, text, at))
			continue
		out += Gen3Text.decode_fixed(game, text, start, at - start)
		out += _word(text[at + 1])
		at += 2
		start = at
	return out + Gen3Text.decode_fixed(game, text, start, at - start)


func _word(code: int) -> String:
	var tokens: Array = TOKENS[engine]
	if code >= tokens.size():
		return ""
	var token: String = tokens[code]
	if SPEECHES.has(token):
		_voice = (setup.get("speech_fonts", [Gen3Font.NORMAL, Gen3Font.NORMAL]) as Array)[int(token.ends_with("_b"))]
		return String(setup.get(SPEECHES[token], "")) + PRESS
	if token.begins_with("mon_"):
		return _nickname(int(token.trim_prefix("mon_")))
	if token.contains("_prefix_"):
		var battler: int = attacker if token.begins_with("attacker") else target
		return _text(("ally_" if _side(battler) == PLAYER else "foe_") + token.right(1))
	if token.ends_with("_ability"):
		return _ability_name(last_ability if token == "last_ability" else mons[_token_battler(token.trim_suffix("_ability"))].ability)
	match token:
		"buffer_1":
			return _buffer_text(text_buffer_1)
		"buffer_2":
			return _buffer_text(text_buffer_2)
		"buffer_3":
			return _buffer_text(text_buffer_3)
		"var_1", "var_2", "var_3":
			return string_vars[int(token.right(1)) - 1]
		"attacker_left":
			return _prefixed(attacker, mons[_side(attacker)].party_index)
		"attacker_partner":
			return _nickname(_side(attacker) + 2)
		"script_party":
			return _prefixed(script_battler, script_party_index)
		"last_item":
			return String(data.item(last_item).get("name", ""))
		"current_move", "chosen_move":
			return _move_name(current_move if token == "current_move" else chosen_move)
		"attacker", "target", "effect", "active", "script":
			return _prefixed(_token_battler(token), -1)
	return _person(token)


func _token_battler(token: String) -> int:
	return {"attacker": attacker, "target": target, "effect": effect_battler, "active": active, "script": script_battler}[token]


func _person(token: String) -> String:
	match token:
		"player":
			return String(setup.get("player_name", ""))
		"class_a", "class_b", "partner_class":
			return String(_trainer_row(token).get("class_name", ""))
		"name_a", "name_b", "partner_name":
			var row: Dictionary = _trainer_row(token)
			if engine == &"firered" and int(row.get("class", 0)) in RIVAL_CLASSES and setup.has("rival_name") and not setup.has("opponent"):
				return String(setup["rival_name"])
			return String(row.get("name", ""))
		"pc_owner":
			return _text("owners_pc" if bool(setup.get("pc_owner_known", false)) else "someones_pc")
	return ""


func _trainer_row(token: String) -> Dictionary:
	if token.begins_with("partner"):
		return data.trainer_party(partner_trainer) if partner_trainer != 0 else (setup.get("partner", {}) as Dictionary)
	if setup.has("opponent"):
		var first: Dictionary = setup["opponent"]
		return first.get("second", first) if token.ends_with("_b") else first
	return data.trainer_party(trainer_b if token.ends_with("_b") else trainer_a)


func _nickname(battler: int, party_index: int = -1) -> String:
	var party: Array = _party(battler)
	var at: int = mons[battler].party_index if party_index < 0 else party_index
	return String((party[at] as Dictionary).get("nickname", "")) if at < party.size() else ""


func _prefixed(battler: int, party_index: int) -> String: # `HANDLE_NICKNAME_STRING_CASE`.
	var prefix: String = ""
	if _side(battler) == OPPONENT:
		prefix = _text("foe" if _is(Type.TRAINER) else "wild_prefix")
	return prefix + _nickname(battler, party_index)


func _move_name(move: int) -> String: # An `sATypeMove_Table` entry when the number is no move's.
	if move >= MOVES_COUNT:
		return Gen3Text.decode_fixed(game, _entry("type_moves", string_move_type), 0, 32)
	return String(data.move(move).get("name", ""))


func _ability_name(ability: int) -> String:
	return String(data.ability(ability).get("name", ""))


func _buffer_text(buffer: Array[int]) -> String: # `ExpandBattleTextBuffPlaceholders`, or the plain text a buffer holds.
	if buffer[0] != Gen3Text.PLACEHOLDER:
		return Gen3Text.decode_fixed(game, PackedByteArray(buffer), 0, buffer.size())
	var out: String = ""
	var at: int = 1
	while at < buffer.size() and buffer[at] != Gen3Text.EOS:
		var word: int = buffer[at + 1] | (buffer[at + 2] << 8 if at + 2 < buffer.size() else 0)
		match buffer[at]:
			0:
				out += _string(word)
				at += 3
			1:
				out += _buffer_number(buffer, at)
				at += buffer[at + 1] + 3
			2, 6, 0xA:
				out += _buffer_name(buffer[at], word)
				at += 3
			4, 7:
				out += _prefixed(buffer[at + 1], buffer[at + 2]) if buffer[at] == 4 else _nickname(buffer[at + 1], buffer[at + 2])
				at += 3
			_:
				out += _buffer_name(buffer[at], buffer[at + 1])
				at += 2
	return out


func _buffer_number(buffer: Array[int], at: int) -> String:
	var value: int = 0
	for index: int in buffer[at + 1]:
		value |= buffer[at + 3 + index] << index * 8
	return str(value).right(buffer[at + 2])


func _buffer_name(code: int, value: int) -> String:
	match code:
		2:
			return _move_name(value)
		3:
			return data.type_name(value)
		5:
			return Gen3Text.decode_fixed(game, _entry("stat_names", value), 0, 32)
		6:
			return String(data.species(value).get("name", ""))
		8:
			return Gen3Text.decode_fixed(game, _entry("flavor_words", value), 0, 32)
		9:
			return _ability_name(value)
		0xA:
			return String(data.item(value).get("name", ""))
	return ""


func _message(id: int, battler: int) -> void: # `PrepareStringBattle`.
	active = battler
	if arena != null:
		arena.count_words(battler, id)
	_say(_battle_string(id))


func _say(text: String) -> void:
	last_message = text
	_emit("message", {"text": text} if _voice == Gen3Font.NORMAL else {"text": text, "font": _voice})
	_voice = Gen3Font.NORMAL


func _battle_string(id: int) -> String: # `BufferStringBattle`.
	match id:
		STRINGID_INTROMSG:
			return _text(_intro_text())
		STRINGID_INTROSENDOUT:
			return _text(_send_out_text())
		STRINGID_RETURNMON:
			return _text(_return_text())
		STRINGID_SWITCHINMON:
			return _text(_switch_in_text())
		STRINGID_USEDMOVE:
			_buff_words(text_buffer_2, _move_name(current_move) + _text("mark"))
			return _text("used")
	return _string(id)


func _intro_text() -> String:
	if _is(Type.TRAINER):
		return "two_trainers_want" if _is(Type.TWO_OPPONENTS) and _assets.has("text_two_trainers_want") else "trainer_wants"
	if _is(Type.GHOST):
		return "ghost" if _is(Type.GHOST_UNVEILED) else "ghost_unknown"
	if _is(Type.LEGENDARY) and engine != &"firered":
		return "legendary"
	if _is_double():
		return "two_wild"
	return "wild_tutorial" if _is(Type.WALLY_TUTORIAL) else "wild"


func _send_out_text() -> String:
	if _side(active) == PLAYER:
		if not _is_double():
			return "go_first"
		return "partner_go" if _is(Type.INGAME_PARTNER) else "go_two"
	if not _is_double():
		return "trainer_sent_first"
	return "two_trainers_sent" if _is(Type.TWO_OPPONENTS) else "trainer_sent_two"


func _return_text() -> String:
	if _side(active) == OPPONENT:
		return "trainer_withdrew"
	if hp_scale == 0:
		return "back_enough"
	if hp_scale == 1 or _is_double():
		return "back"
	return "back_ok" if hp_scale == 2 else "back_good"


func _switch_in_text() -> String:
	if _side(script_battler) == OPPONENT:
		return "trainer_b_sent" if _is(Type.TWO_OPPONENTS) and script_battler == 3 else "trainer_sent"
	if hp_scale == 0 or _is_double():
		return "go"
	return "go_do_it" if hp_scale == 1 else ("go_for_it" if hp_scale == 2 else "go_weak")
