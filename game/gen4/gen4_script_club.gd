class_name Gen4ScriptClub
extends Gen4ScriptCommands
## The Colosseum's desk (`communication_club.c`, `battle_regulation_menu.c`): which rules, and who comes along. The player's
## other saves wait there with a group of their own, or join the player's.

enum Mode { SINGLE = 1, DOUBLE, MIX, MULTI, FLAT = 37, FLAT_DOUBLE }
enum Ruled { CUP = 1, LEFT, FREE }
const MATES: Dictionary[int, int] = {Mode.SINGLE: 1, Mode.DOUBLE: 1, Mode.MIX: 1, Mode.MULTI: 3, Mode.FLAT: 1, Mode.FLAT_DOUBLE: 1}
const LEAST: Dictionary[int, int] = {Mode.SINGLE: 1, Mode.DOUBLE: 2, Mode.MIX: 3, Mode.MULTI: 3, Mode.FLAT: 1, Mode.FLAT_DOUBLE: 2} ## Pokémon of each player.
const GATHERED: int = 0
const CANCELLED: int = 1
const TEXTS: Dictionary[StringName, Dictionary] = { ## `leads`, `asks` and `joins` are by mode; what follows a name counts from the rows.
	&"diamond": {"bank": 314, "leads": {1: 8, 2: 9, 3: 11, 4: 10}, "asks": {1: 17, 2: 18, 3: 19, 4: 20}, "joins": {1: 32, 2: 33, 3: 35, 4: 34}, "group": 23, "rest": 44, "rows": 49, "rules": 56},
	&"platinum": {"bank": 353, "leads": {1: 8, 2: 9, 3: 11, 4: 10}, "asks": {1: 22, 2: 23, 3: 24, 4: 25}, "joins": {1: 41, 2: 42, 3: 44, 4: 43}, "group": 32, "rest": 58, "rows": 63, "rules": 70},
	&"heartgold": {"bank": 182, "leads": {1: 8, 2: 9, 3: 11, 4: 10, 37: 12, 38: 12}, "asks": {1: 25, 2: 26, 3: 27, 4: 30, 37: 28, 38: 28}, "joins": {1: 49, 2: 50, 3: 52, 4: 51, 37: 53, 38: 53}, "group": 38, "rest": 70, "rows": 76, "rules": 83},
}
const RESPONSE: int = 1
const AGREED: int = 4
const NUMBERS: int = 2 ## From a row with a name to its ID No.
const MOST_ROWS: int = 5
const WHICH: int = 106 ## Of the desk's own bank, as what follows.
const TOO_FEW: int = 107
const CUP: int = 113
const CANCEL: int = 114
const CONFIRM: int = 115
const RULES: int = 116
const TOO_HIGH: int = 121
const NO_RULES: int = 123
const LABELS: int = 5 ## The rules' names, from the cups'.
const GOLD_CUPS: Array[int] = [0, 1, 2, 3, 4, 0, 0, 5, 6, 7, 8, 9] ## `sRulesetIndexes`: where each cup's name is; Sinnoh's are the first.
const GOLD_MORE_CUPS: int = 5
const SPECIAL_LIMIT: int = 22
const PERMITTED: Array[int] = [16, 17] ## Yes and no, from the rules' names; items have a pair of their own.
const ANY: int = 21
const TITLE: int = 20
const VALUES: Array[int] = [9, 10, 11, 12, 14] ## A number, two highest levels, then the most and the least there may be.
const WINDOW := Rect2i(4, 2, 24, 19)
const LINE: int = 15
const RIGHT: int = 191
const TITLE_AT := Vector2i(57, 0)
const READ: int = 60
const FOUND: int = 90 ## Steps before somebody answers.

var _cup: int = Gen4LinkRules.FREE
var _bank: int = 0 ## The desk's.


func _texts() -> Dictionary:
	return TEXTS[field.family]


func _line(number: int, words: Dictionary = {}) -> String:
	return Gen4Text.filled(field.line(int(_texts().bank), number), words)


func _desk(number: int, words: Dictionary = {}) -> String:
	return Gen4Text.filled(field.line(_bank, number), words)


func cmd_open_battle_regulation_menu(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_bank = context.bank
	field.run_task(_choose_rules.bind(values[0]))
	return true


func _choose_rules(into: int) -> void:
	_cup = Gen4LinkRules.FREE
	var at: int = 0
	while true:
		await field.ask({"kind": "say", "text": _desk(WHICH)})
		var rows: Array = [[_desk(NO_RULES), Gen4LinkRules.SINNOH]]
		for cup: int in Gen4LinkRules.SINNOH:
			rows.append([_desk(CUP, {0: _name(cup)}), cup])
		rows.append([_desk(CANCEL), Gen4List.CANCEL])
		var wish: Variant = await field.ask({"kind": "choose", "rows": rows, "x": 1, "y": 1, "at": at, "cancel": true, "list": true})
		if not wish is int or wish == Gen4List.CANCEL or wish == Gen4LinkRules.SINNOH:
			field.put({"kind": "close_box"})
			set_result(into, Ruled.FREE if wish is int and wish == Gen4LinkRules.SINNOH else Ruled.LEFT)
			return
		at = int(wish) + 1
		if await _agrees_to(wish):
			_cup = wish
			field.put({"kind": "close_box"})
			set_result(into, Ruled.CUP)
			return


func _name(cup: int) -> String:
	return _line(int(_texts().rules) + (GOLD_CUPS[cup] if cup < GOLD_CUPS.size() else 0))


func _agrees_to(cup: int) -> bool:
	while true:
		var wish: Variant = await field.ask({"kind": "choose", "rows": [[_desk(CONFIRM), 1], [_desk(RULES), 2], [_desk(CANCEL), Gen4List.CANCEL]], "x": 22, "y": 10, "at": 0, "cancel": true, "list": true})
		if not wish is int or wish == Gen4List.CANCEL:
			return false
		var rules := Gen4LinkRules.new(field.data, cup)
		if wish == 2:
			field.put({"kind": "close_box"})
			_show(rules)
			await field.ask({"kind": "wait_press"})
			field.put({"kind": "close_purse", "what": "cup"})
			await field.ask({"kind": "say", "text": _desk(WHICH)})
			continue
		var fault: Gen4LinkRules.Fault = rules.why_not(state.party)
		if fault == Gen4LinkRules.Fault.NONE:
			return true
		field.sound(&"SEQ_SE_DP_BOX03")
		await field.ask({"kind": "say", "text": _desk(TOO_FEW if fault == Gen4LinkRules.Fault.TOO_FEW else TOO_HIGH, _lacking(rules, fault))})
		await field.ask({"kind": "wait_press"})
		return false
	return false


func _lacking(rules: Gen4LinkRules, fault: Gen4LinkRules.Fault) -> Dictionary: ## The words that say so.
	return {0: _name(rules.cup), 1: str(rules.size if fault == Gen4LinkRules.Fault.TOO_FEW else rules.value(Gen4LinkRules.Rule.TOTAL))}


func cmd_buffer_ruleset_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## HeartGold's desk makes its own menus.
	host.names[0] = _name(values[0])
	return false


func cmd_hg_31f(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	host.names[0] = _name(state.variable(values[0]))
	return false


func cmd_hg_320(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_cup = Gen4LinkRules.new(field.data, state.variable(values[0])).cup
	return false


func cmd_show_ruleset(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_show(Gen4LinkRules.new(field.data, state.variable(values[0])))
	return false


func cmd_hide_ruleset(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.put({"kind": "close_purse", "what": "cup"})
	return false


func cmd_hg_323(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var rules := Gen4LinkRules.new(field.data, state.variable(values[0]))
	var fault: Gen4LinkRules.Fault = rules.why_not(state.party) if rules.cup != Gen4LinkRules.FREE else (Gen4LinkRules.Fault.NONE if state.party.size() >= LEAST[Mode.DOUBLE] else Gen4LinkRules.Fault.TOO_FEW)
	if fault != Gen4LinkRules.Fault.NONE and rules.cup != Gen4LinkRules.FREE:
		host.names.merge(_lacking(rules, fault), true)
	set_result(values[1], fault)
	return false


func _show(rules: Gen4LinkRules) -> void:
	field.put({"kind": "cup", "area": WINDOW, "lines": _read_out(rules)})


func _read_out(rules: Gen4LinkRules) -> Array: ## `ShowBattleRegulationRules`
	var labels: int = int(_texts().rules) + LABELS + (GOLD_MORE_CUPS if field.is_heartgold() else 0)
	var out: Array = [[_line(labels + TITLE, {0: _name(rules.cup)}), TITLE_AT]]
	var font: Gen4Font = Gen4Font.of(field.data)
	for rule: int in Gen4LinkRules.Rule.values():
		var text: String = _said(rules, rule, labels)
		var y: int = 16 + LINE * rule
		out.append([_line(labels + rule), Vector2i(2, y)])
		out.append([text, Vector2i(RIGHT - font.text_width(text), y)])
	return out


func _said(rules: Gen4LinkRules, rule: Gen4LinkRules.Rule, labels: int) -> String:
	var value: int = rules.value(rule)
	if rule == Gen4LinkRules.Rule.SPECIAL and value == Gen4LinkRules.LEGENDS:
		return _line(labels + SPECIAL_LIMIT)
	if rule >= Gen4LinkRules.Rule.EVOLVED:
		return _line(labels + PERMITTED[int(value == 0)] + (2 if rule == Gen4LinkRules.Rule.SAME_ITEMS else 0))
	if value == 0:
		return _line(labels + ANY)
	var entry: int = labels + VALUES[rule] + int(value > 0 and rule >= Gen4LinkRules.Rule.HEIGHT)
	match rule:
		Gen4LinkRules.Rule.HEIGHT:
			var inches: int = (absi(value) * 10000 / 254 + 5) / 10
			return _line(entry, {0: str(inches / 12), 1: "%02d" % (inches % 12)})
		Gen4LinkRules.Rule.WEIGHT:
			return _line(entry, {0: str((absi(value) * 220462 + 50000) / 100000)})
	return _line(entry, {0: str(value)})


func cmd_start_battle_client(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _gather(_join, values)


func cmd_start_battle_server(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _gather(_lead, values)


func cmd_hg_0e2(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_start_battle_client(context, values)


func cmd_hg_0e3(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_start_battle_server(context, values)


func _gather(how: Callable, values: PackedInt32Array) -> bool:
	set_result(values[3], CANCELLED)
	if not MATES.has(values[0]):
		return false
	field.run_task(func() -> void:
		var mates: Array[Gen4Peer] = await how.call(values[0])
		field.put({"kind": "close_box"})
		if mates.size() == MATES[values[0]]:
			field.club = {"mode": values[0], "cup": _cup, "peers": mates, "seat": int(how == _join)}
			set_result(values[3], GATHERED))
	return true


func _around(mode: int) -> Array[Gen4Peer]: ## Those with a team for it.
	var out: Array[Gen4Peer] = []
	for peer: Gen4Peer in field.others():
		if Gen4LinkRules.new(peer.data, _cup if mode not in [Mode.MIX, Mode.MULTI] else Gen4LinkRules.FREE, LEAST[mode]).team_of(peer.state.party).size() >= LEAST[mode]:
			out.append(peer)
	return out


func _say(number: int, name: String = "", frames: int = READ) -> void:
	await field.ask({"kind": "say", "text": _line(number, {0: name, 1: name})})
	await field.wait(frames)


func _yes() -> bool:
	return int(await field.ask({"kind": "yes_no"})) == 1


func _join(mode: int) -> Array[Gen4Peer]:
	var around: Array[Gen4Peer] = _around(mode)
	var rows: Array = []
	for at: int in MOST_ROWS:
		var number: String = "%2d" % (at + 1)
		if at < around.size():
			rows.append([_line(int(_texts().rows), {0: number, 1: around[at].state.player_name}) + "  " + _line(int(_texts().rows) + NUMBERS, {2: "%05d" % (around[at].state.trainer_id & 0xFFFF)}), at])
		else:
			rows.append([_line(int(_texts().rows) + 1, {0: number}), at])
	while true:
		await field.ask({"kind": "say", "text": _line(int(_texts().joins[mode]))})
		var wish: Variant = await field.ask({"kind": "choose", "rows": rows, "x": 1, "y": 1, "at": 0, "cancel": true, "list": true, "wide": 20})
		if not wish is int or wish == Gen4List.CANCEL:
			return [] as Array[Gen4Peer]
		if wish >= around.size():
			continue
		var leader: Gen4Peer = around[wish]
		await _say(RESPONSE, leader.state.player_name)
		await _say(AGREED, leader.state.player_name)
		var out: Array[Gen4Peer] = [leader]
		around.erase(leader)
		if mode == Mode.MULTI:
			await _say(int(_texts().rest))
			while out.size() < MATES[mode]:
				if around.is_empty():
					await _until_b()
					return [] as Array[Gen4Peer]
				out.append(around.pop_front())
				await field.wait(FOUND)
		return out
	return [] as Array[Gen4Peer]


func _until_b() -> void:
	while not field.pad.hit(PokeButton.B):
		await field.ticked


func _lead(mode: int) -> Array[Gen4Peer]:
	var out: Array[Gen4Peer] = []
	for peer: Gen4Peer in _around(mode):
		if out.size() == MATES[mode]:
			break
		await field.ask({"kind": "say", "text": _line(int(_texts().leads[mode]))})
		for left: int in FOUND:
			await field.ticked
			if field.pad.hit(PokeButton.B):
				return [] as Array[Gen4Peer]
		await _say(int(_texts().asks[mode]), peer.state.player_name, 0)
		if await _yes():
			out.append(peer)
	if out.size() < MATES[mode]:
		await field.ask({"kind": "say", "text": _line(int(_texts().leads[mode]))})
		await _until_b()
	elif mode == Mode.MULTI:
		await _say(int(_texts().group), "", 0)
		if not await _yes():
			out.clear()
	return out


func cmd_get_cur_net_id(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], int(field.club.get("seat", 0)))
	return false


func cmd_warp_to_colosseum(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.places.remember("special", field.here())
	field.club["map"] = values[0]
	field.run_task(field.warps.jump.bind(Gen4FieldPlaces.place(values[0], Gen4FieldPlaces.NO_WARP, values[2], values[3], values[4])))
	return true


func cmd_leave_colosseum(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.club = {}
	field.run_task(field.warps.jump.bind(field.places.recall("special")))
	return true
