class_name Gen5ScriptScreens
extends Gen5ScriptCommands
## The commands that leave the field for another page, by the names the pages go by in the row's `screen`.

enum Named { LEFT, RIGHT, WRONG } ## A Pokémon whose name one is asked for.
enum Asked { INTRODUCTION, AT_BEST, AT_WORST, WHEN_FIRST, WORD, TWO_WORDS }
enum Diploma { REGIONAL, NATIONAL, SUBWAY_MAP, TUBE_BOARD }

const DIPLOMAS: Array[String] = ["diploma", "national_diploma", "subway_map", "tube_board"]
const BAG_MODES: Array[Gen4BagRules.Mode] = [Gen4BagRules.Mode.SELL, Gen4BagRules.Mode.GIVE]
const GREETINGS: Dictionary[StringName, String] = {
	&"call_greeting_phrase_input": "greeting", &"call_happy_phrase_input": "happy_phrase", &"call_thanks_phrase_input": "thanks_phrase",
}
const PASSWORDS: Array[Array] = [[], [Vector2i(5, 34), Vector2i(8, 32)], [Vector2i(8, 9), Vector2i(10, 13)]] ## A bank and a line of [Gen5Words] each.
const GEAR_PHRASES: String = "gear_phrases"
const WORD_BITS: int = 0x7FF
const PHRASES: String = "phrases" ## In [member Gen4State.extra].


func more() -> Dictionary:
	var out: Dictionary = {}
	for name: StringName in GREETINGS:
		out[name] = func(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
			return _write(GREETINGS[name], values[0])
	return out


func _write(which: String, into: int) -> bool:
	field.ask({"kind": "screen", "screen": "naming", "what": which, "text": phrase(state, which)}, func(answer: Variant) -> void:
		host.set_variable(into, int(answer != null))
		if answer != null:
			(state.extra.get_or_add(PHRASES, {}) as Dictionary)[which] = str(answer))
	return hold(func() -> bool: return not field.asking)


static func phrase(of: Gen4State, which: String) -> String: ## What the player wrote for others to read, or nothing.
	return of.extra.get(PHRASES, {}).get(which, "")


func show(screen: String, with: Dictionary = {}, into: Array[int] = []) -> bool:
	return ask({"kind": "screen", "screen": screen}.merged(with), into)


func cmd_call_mon_select(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## Whether one was picked, and which.
	return show("party", {"mode": "select" if values[0] == 0 else "select_any"}, [values[1], values[2]])


func cmd_call_mon_select_first(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("party", {"mode": "select"}, [values[0], values[1]])


func cmd_call_mon_move_replace(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## Without a move to learn, hidden ones go too.
	return show("forget", {"slot": values[2], "move": values[3]}, [values[0], values[1]])


func cmd_call_mon_preview(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return ask({"kind": "mon_preview", "species": values[0], "form": values[1], "gender": values[2], "shiny": values[3] != 0})


func cmd_call_mon_name_input(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.ask({"kind": "screen", "screen": "naming", "what": "mon", "slot": values[1]}, func(answer: Variant) -> void:
		host.set_variable(values[0], int(answer) if answer != null else 0)
		if answer != null and int(answer) != 0:
			Gen5Counts.tally(field, Gen5Counts.Id.NAMED))
	return hold(func() -> bool: return not field.asking)


func cmd_call_rival_name_input(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("naming", {"what": "rival"}, [values[0]])


## What the player says of oneself on the C-Gear, which is kept, or one or two words for whoever asked.
func cmd_call_phrase_select(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	host.set_variable(values[3], 0)
	var gear: Dictionary = state.extra.get_or_add(GEAR_PHRASES, {})
	var many: int = maxi(values[0] - Asked.WORD + 1, 0)
	var row: Dictionary = {"kind": "screen", "screen": "words", "many": many}
	if many == 0:
		row.merge({"about": values[0], "sentence": gear.get(str(values[0]), {})})
	field.ask(row, func(answer: Variant) -> void:
		if answer == null:
			return
		if many == 0:
			gear[str(values[0])] = answer
		var words: Array = answer.words if many == 0 else answer
		for index: int in 2:
			host.set_variable(values[1 + index], int(words[index]) if index < words.size() else 0)
		host.set_variable(values[3], 1))
	return hold(func() -> bool: return not field.asking)


func get_check_easy_chat_word_pair(values: PackedInt32Array) -> bool:
	var wanted: Array = PASSWORDS[values[0]] if values[0] < PASSWORDS.size() else []
	return not wanted.is_empty() and range(wanted.size()).all(func(index: int) -> bool:
		return Gen5Words.word(field.data, values[1 + index] & WORD_BITS) == Gen5Words.word(field.data, Gen5Words.number(field.data, wanted[index].x, wanted[index].y)))


func cmd_call_word_mon_name_input(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.ask({"kind": "screen", "screen": "naming", "what": "word", "species": values[0], "form": 0}, func(answer: Variant) -> void:
		var right: bool = answer != null and str(answer) == host.word(&"species_names", values[0])
		host.set_variable(values[2], Named.LEFT if answer == null else Named.RIGHT if right else Named.WRONG)
		if answer != null:
			host.names[values[1]] = str(answer))
	return hold(func() -> bool: return not field.asking)


func cmd_call_bag(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("bag", {"mode": BAG_MODES[values[0]] if values[0] < BAG_MODES.size() else Gen4BagRules.Mode.FIELD}, [values[1], values[2]])


func cmd_call_pc(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("box", {"mode": values[1]}, [values[0]])


func cmd_call_mailbox(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("mailbox", {}, [values[0]])


func cmd_call_place_select(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("town_map", {"mode": "fly"}, [values[0], values[1]])


func cmd_call_friendly_shop_buy(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return ask({"kind": "shop", "goods": Gen5MartGoods.new(field.data, field.state, values[0], field.powers)}, [values[1]])


func cmd_call_starter_choice(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("starters", {}, [values[0]])


func cmd_call_pokedex_diploma(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show(DIPLOMAS[values[0]], {"value": values[1]}) if values[0] < DIPLOMAS.size() else false


func cmd_call_xtransceiver(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("xtransceiver", {"call": values[0], "other_colors": values[1] != 0})


func cmd_call_xtransceiver_secret(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("xtransceiver", {"call": -1, "other_colors": values[0] != 0})


func cmd_call_record_system(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("records", {"mode": values[0]}, [values[1]])


func cmd_call_3d_demo(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("demo", {"demo": values[0], "value": values[1]})


func cmd_call_game_manual(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return show("manual", {}, [values[0]])


func cmd_call_geonet(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return show("geonet")


func cmd_field_close(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool: ## The land goes away for what comes next.
	return ask({"kind": "field_away", "on": true})


func cmd_field_open(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return ask({"kind": "field_away", "on": false})


func cmd_call_game_clear(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## The credits, or the League's end: the script is over.
	field.run_task(field.story.finish.bind(values[0] != 0))
	host.leave()
	return true
