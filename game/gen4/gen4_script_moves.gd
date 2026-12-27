class_name Gen4ScriptMoves
extends Gen4ScriptCommands
## The script commands about moves, trades and what strangers think of a Pokémon: the move deleter, reminder and
## tutors (`scrcmd_move_tutor.c`), `npc_trade.c` and `size_contest.c`.

const LAST_FORMLESS: int = 493
const FORM_ROWS: int = 496 ## Where [method Gen4Mon.form_member] puts the first form with stats of its own.
const MASKS: Dictionary[StringName, int] = {&"platinum": 5, &"heartgold": 8} ## Bytes of a species in the tutors' list.
const SHARDS: Array[int] = [72, 73, 74, 75]
const HEADBUTT_TUTOR: int = 3 ## `MOVE_TUTOR_NPC_HEADBUTT`
const A_PAGE: int = 6
const NEXT_PAGE: int = 0xFFFD
const NOT_CHOSEN: int = 0xFF ## `MOVE_NOT_SELECTED`
const TRADES: Dictionary[StringName, StringName] = {&"heartgold": &"a/1/1/2"}
const TRADE_NAMES: Dictionary[StringName, int] = {&"diamond": 326, &"platinum": 370, &"heartgold": 200}
const TRADED_BALL: int = 4
const BEST: Array[int] = [122, 123, 124, 127, 125, 126] ## `sHighestIVMessageIndices`, by stat.
const FIRST_SIZE: int = 33280
const VAR_SIZE: int = 0x4035
## `sUniformToNormalIntervals`: the size in tenths of percent, what it is divided by and where it begins.
const SIZES: Array[Vector3i] = [
	Vector3i(290, 1, 0), Vector3i(300, 1, 10), Vector3i(400, 2, 110), Vector3i(500, 4, 310), Vector3i(600, 20, 710), Vector3i(700, 50, 2710),
	Vector3i(800, 100, 7710), Vector3i(900, 150, 17710), Vector3i(1000, 150, 32710), Vector3i(1100, 100, 47710), Vector3i(1200, 50, 57710),
	Vector3i(1300, 20, 62710), Vector3i(1400, 5, 64710), Vector3i(1500, 2, 65210), Vector3i(1600, 1, 65410), Vector3i(1700, 1, 65510),
]

enum Size { SMALLER, SAME, LARGER } ## `SIZE_CONTEST_*`

var _trade := PackedByteArray()
var _trade_number: int = 0
var _learned: bool = false


func mon(slot: int) -> Dictionary:
	return state.party[slot] if slot >= 0 and slot < state.party.size() else {}


func cmd_check_party_mon_has_move(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], not mon(values[2]).is_empty() and not mon(values[2]).egg and values[1] in mon(values[2]).moves)
	return false


func cmd_find_party_slot_with_move(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var slot: int = field.moves.doer(values[1])
	set_result(values[0], slot if slot >= 0 else Gen4ScriptParty.NO_KNOWER)
	return false


func cmd_get_party_mon_move_count(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var who: Dictionary = mon(values[1])
	set_result(values[0], who.moves.filter(func(move: Variant) -> bool: return int(move) != 0).size() if not who.is_empty() and not who.egg else 0)
	return false


func cmd_get_party_mon_move(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var moves: Array = mon(values[1]).get("moves", [])
	set_result(values[0], moves[values[2]] if values[2] < moves.size() else 0)
	return false


func cmd_clear_party_mon_move_slot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if not mon(values[0]).is_empty():
		Gen4Mon.forget_move(mon(values[0]), values[1])
	return false


func cmd_reset_move_slot(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## HeartGold names the slot before the move.
	var slot: int = values[1] if field.is_heartgold() else values[2]
	if not mon(values[0]).is_empty():
		Gen4Mon.replace_move(field.data, mon(values[0]), slot, values[2] if field.is_heartgold() else values[1])
	return false


# --- The reminder and the tutors -------------------------------------------------------------------------------

func cmd_check_has_learnable_reminder_moves(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], not mon(values[1]).is_empty() and not Gen4Mon.relearner_moves(field.data, mon(values[1])).is_empty())
	return false


func cmd_open_move_reminder_menu(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(_teach.bind(values[0], Gen4Mon.relearner_moves(field.data, mon(values[0])), true))
	return true


func cmd_open_move_tutor_menu(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(_teach.bind(values[0], [values[1]], false))
	return true


func _teach(slot: int, moves: Array, reminds: bool) -> void: ## The page answers whether a move was learned, having changed the Pokémon.
	_learned = await field.ask({"kind": "screen", "screen": "learn_move", "slot": slot, "moves": moves, "reminds": reminds}) == true


func cmd_check_learned_reminder_move(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], 0 if _learned else NOT_CHOSEN)
	return false


func cmd_check_learned_tutor_move(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_check_learned_reminder_move(context, values)


func tutored(slot: int, tutor: int) -> Array[int]: ## What a tutor can teach: everything they know when nobody is asked about.
	var table: PackedByteArray = field.files.member(&"table/tutor_moves")
	var row: int = 4 if field.is_heartgold() else 12
	var known: Array = mon(slot).get("moves", [])
	var out: Array[int] = []
	for index: int in table.size() / row:
		var whose: int = table[index * row + 3] if field.is_heartgold() else table.decode_u32(index * row + 8)
		if whose == tutor and table.decode_u16(index * row) not in known and (mon(slot).is_empty() or _can_learn(mon(slot), index)):
			out.append(table.decode_u16(index * row))
	return out


func _can_learn(who: Dictionary, index: int) -> bool: ## `Pokemon_ReadMovesetMaskByte`
	var masks: PackedByteArray = field.files.member(&"waza_oshie.bin" if field.is_heartgold() else &"table/tutor_learnsets")
	var at: int = mask_row(Gen4Mon.form_member(int(who.species), int(who.form))) * int(MASKS.get(field.family, 1)) + index / 8
	return at < masks.size() and masks[at] >> index % 8 & 1 != 0


static func mask_row(member: int) -> int:
	return member - 1 if member <= LAST_FORMLESS else member - FORM_ROWS + LAST_FORMLESS


func _costs(move: int) -> PackedInt32Array: ## Red, blue, yellow and green shards, or Battle Points.
	var table: PackedByteArray = field.files.member(&"table/tutor_moves")
	var row: int = 4 if field.is_heartgold() else 12
	for at: int in range(0, table.size() - row + 1, row):
		if table.decode_u16(at) == move:
			return PackedInt32Array([table[at + 2]] if field.is_heartgold() else Array(table.slice(at + 2, at + 6)))
	return PackedInt32Array([0, 0, 0, 0])


func cmd_check_has_learnable_tutor_moves(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## HeartGold counts the pages.
	var many: int = tutored(values[0], values[1]).size()
	set_result(values[2], many / A_PAGE + 1 if field.is_heartgold() and many > A_PAGE + 1 else mini(many, 1))
	return false


func cmd_show_move_tutor_move_selection_menu(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var moves: Array[int] = tutored(values[0], values[1])
	var rows: Array = []
	if field.is_heartgold():
		return _show_page(context, moves, values)
	for move: int in moves:
		rows.append([Gen4Records.move_name(field.data, move), move])
	rows.append([host.text(Gen4ScriptTalk.MENU_TEXTS[field.family], 12), Gen4List.CANCEL])
	return _choose(context, {"rows": rows, "x": 20, "y": 1, "list": true}, values[2])


func _show_page(context: Gen4ScriptContext, moves: Array[int], values: PackedInt32Array) -> bool:
	var paged: bool = moves.size() > A_PAGE + 1
	var from: int = values[2] * A_PAGE if paged and moves.size() > values[2] * A_PAGE else 0
	var shown: Array[int] = moves.slice(from, from + A_PAGE) if paged else moves
	var line: int = 1 if shown.size() + int(paged) >= 4 else 0
	var rows: Array = []
	for move: int in shown:
		host.names[0] = Gen4Records.move_name(field.data, move)
		host.names[1] = Gen4SummaryText.padded(_costs(move)[0], 2)
		rows.append([host.text(context.bank, line), move])
	if paged:
		rows.append([host.text(context.bank, 2), NEXT_PAGE])
	rows.append([host.text(context.bank, 3), Gen4List.CANCEL])
	return _choose(context, {"rows": rows, "x": 1, "y": 1, "across": 1 + line, "touch": true}, values[3])


func _choose(context: Gen4ScriptContext, row: Dictionary, into: int) -> bool:
	put({"kind": "choose", "at": 0, "cancel": true}.merged(row, true))
	field.asking = true
	return context.wait(func() -> bool:
		if not field.asking:
			host.set_variable(into, Gen4ScriptTalk.CANCELLED if not field.answered is int or field.answered == Gen4List.CANCEL else int(field.answered))
		return not field.asking)


func cmd_check_can_afford_move(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## In HeartGold, whether the Headbutt tutor can teach a Pokémon.
	if field.is_heartgold():
		set_result(values[1], not tutored(values[0], HEADBUTT_TUTOR).is_empty())
		return false
	var costs: PackedInt32Array = _costs(values[0])
	set_result(values[1], range(SHARDS.size()).all(func(color: int) -> bool: return Gen4Bag.count(field.data, state, SHARDS[color]) >= costs[color]))
	return false


func cmd_pay_shard_cost(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var costs: PackedInt32Array = _costs(values[0])
	for color: int in SHARDS.size():
		if costs[color] > 0:
			Gen4Bag.remove(field.data, state, SHARDS[color], costs[color])
	return false


func cmd_tutor_move_get_price(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], _costs(values[0])[0])
	return false


func cmd_show_shard_cost(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "shards", "x": values[0], "y": values[1], "costs": _costs(values[2])})
	return false


func cmd_close_shard_cost_window(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "close_shards"})
	return false


# --- Trades ----------------------------------------------------------------------------------------------------

func cmd_init_npc_trade(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_trade_number = values[0]
	_trade = Gen4WorldCatalog.traded(field.data.gen4_site(Gen2WorldCatalog.KIND_TRADE, _trade_number), field.files.member(TRADES.get(field.family, &"fld_trade"), _trade_number))
	return false


func cmd_get_npc_trade_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _trade.decode_u32(0))
	return false


func cmd_get_npc_trade_requested_species(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _trade.decode_u32(76))
	return false


func cmd_start_npc_trade(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(_swap.bind(values[0]))
	return true


func _swap(slot: int) -> void: ## `FieldTask_ProcessNPCTrade`
	var given: Dictionary = mon(slot)
	var got: Dictionary = _traded(int(given.level))
	await field.warps.fade(true)
	await field.ask({"kind": "screen", "screen": "trade", "given": given, "got": got, "with": String(got.ot_name), "part": field.clock.part()})
	state.party[slot] = got
	field.own(got)
	await field.warps.fade(false)


func _traded(level: int) -> Dictionary:
	var names: int = TRADE_NAMES[field.family]
	var ivs: Array[int] = []
	for stat: int in 6:
		ivs.append(_trade.decode_u32(4 + stat * 4))
	var got: Dictionary = Gen4Mon.create(field.data, _trade.decode_u32(0), level, state.random, {"personality": _trade.decode_u32(56), "ot_id": _trade.decode_u32(32), "ivs": ivs})
	for index: int in 5:
		got.contest[index] = _trade.decode_u32(36 + index * 4)
	got.nickname = field.line(names, _trade_number)
	got.ot_name = field.line(names, field.data.gen4_text(names).size() / 2 + _trade_number)
	got.ot_gender = _trade.decode_u32(64)
	got.item = _trade.decode_u32(60)
	got.language = _trade.decode_u32(72)
	got.ball = TRADED_BALL
	got.met_location = int(field.header.label)
	got.met_level = level
	got.met_date = field.clock.date()
	Gen4Mon.calculate_stats(field.data, got)
	return got


func lent(number: int, level: int) -> Dictionary: ## One of HeartGold's to look after for somebody.
	cmd_init_npc_trade(null, PackedInt32Array([number]))
	return _traded(level)


func is_lent(who: Dictionary, number: int) -> bool: ## `MonIsInGameTradePoke`
	var row: PackedByteArray = field.files.member(TRADES.get(field.family, &"fld_trade"), number)
	return not who.is_empty() and int(who.ot_id) == row.decode_u32(32) and int(who.personality) == row.decode_u32(56)


func cmd_finish_npc_trade(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	_trade = PackedByteArray()
	return false


# --- Judges ----------------------------------------------------------------------------------------------------

func cmd_judge_stats(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Of equal ones, chance names another.
	var ivs: Array = mon(values[0]).get("ivs", [0, 0, 0, 0, 0, 0])
	var best: int = 0
	var total: int = int(ivs[0])
	for stat: int in range(1, 6):
		total += int(ivs[stat])
		if int(ivs[stat]) > int(ivs[best]) or int(ivs[stat]) == int(ivs[best]) and state.random.next() % 2 == 0:
			best = stat
	set_result(values[1], total)
	set_result(values[2], best if field.is_heartgold() else BEST[best])
	set_result(values[3], ivs[best])
	return false


func _size_factor(who: Dictionary) -> int: ## `CalcSizeFactor`
	var ivs: Array = who.ivs.map(func(iv: Variant) -> int: return int(iv) & 0xF)
	var high: int = (ivs[1] ^ ivs[2]) * ivs[0] ^ int(who.personality) & 0xFF
	var low: int = (ivs[4] ^ ivs[5]) * ivs[3] ^ int(who.personality) >> 8 & 0xFF
	return high * 256 + low & 0xFFFF


func _size(species: int, factor: int) -> int: ## In tenths of an inch.
	return (_millimetres(species, factor) * 1000 / 254 + 5) / 10


func _millimetres(species: int, factor: int) -> int: ## `CalcMillimeterSize`
	var heights: PackedByteArray = field.files.member(&"zukan_data", 0)
	var row: Vector3i = SIZES[0]
	for next: Vector3i in SIZES:
		if factor >= next.z:
			row = next
	return (heights.decode_u32(species * 4) if species * 4 + 3 < heights.size() else 0) * (row.x + (factor - row.z) / row.y) / 10


func cmd_calc_size_contest_result(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var who: Dictionary = mon(values[1])
	var own: int = _size(int(who.species), _size_factor(who))
	var record: int = _size(int(who.species), state.variable(VAR_SIZE))
	set_result(values[0], Size.SAME if own == record else (Size.LARGER if own > record else Size.SMALLER))
	if own > record:
		Gen4TelevisionNews.measured(state, field.data, who, _millimetres(int(who.species), _size_factor(who)))
	return false


func cmd_update_size_contest_record(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.set_variable(VAR_SIZE, _size_factor(mon(values[0])))
	return false


func cmd_buffer_party_pokemon_size(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _name_size(values, _size(int(mon(values[2]).species), _size_factor(mon(values[2]))))


func cmd_buffer_size_contest_record(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _name_size(values, _size(values[2], state.variable(VAR_SIZE)))


func _name_size(values: PackedInt32Array, size: int) -> bool:
	host.names[values[0]] = str(size / 10)
	host.names[values[1]] = str(size % 10)
	return false


func cmd_init_size_contest_record(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	state.set_variable(VAR_SIZE, FIRST_SIZE)
	return false
