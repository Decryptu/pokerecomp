class_name Gen4ScriptUnion
extends Gen4ScriptCommands
## The script commands of the Union Room (`scrcmd.c`, `union_room.c`), with a save of the player's for the other console: it
## is always the one that was called, and agrees.

enum Talk { FREE = 1, BUSY = 5 } ## `UR_INTERACTION_*`
enum Do { CARD = 1, BATTLE, TRADE, DRAW, RECORDS, SPIN, DECLINE }
const CALLED: int = 1 ## `UR_CONNECT_STATE_CONNECTED`
const CANCELLED: int = 1
const BUSY_TEXT: int = 40
const COMING: int = 166
const BORING: int = 167
const CASE_TEXT: int = 15
const GREETING: int = 217
const LANGUAGES: Array[int] = [211, 212, 213, 214, 215, 217, 216] ## By language from 1.
const STARTS: int = 1 ## `UR_MSG_LETS_START`
const WAITS: int = 9
const START_TEXTS: Array[int] = [0, 15, 58, 66, 47, 73, 84, 84]
const WAIT_TEXTS: Array[int] = [0, 42, 57, 65, 46, 72, 83, 83]
const TEXTS: Array[int] = [40, 0, 37, 43, 48, 59, 67, 85, 74, 0, 49, 75, 87, 51, 77, 89, 50, 76, 88, 60, 70, 86, 39, 71, 38, 218, 92] ## Of a boy, by `UR_MSG_*`; a girl's are [constant GIRLS] further.
const GIRLS: int = 60
const NO_GENDER: int = 218
const NEW_TEXTS: Array[int] = [92, 152] ## Diamond and Pearl have no line for a bad egg.
const ENGLISH: int = 2
const LIMIT: int = 30 ## The highest level of a Union battle.
const PAIR: int = 2
const RESULTS: Array[int] = [0, 1, 2] ## The journal's, by [method Gen4FieldBattles.linked].

var _proposed: int = 0
var _entered: Array = []


func _room() -> Gen4FieldPuzzleUnion:
	return field.features.puzzle as Gen4FieldPuzzleUnion


func _peer() -> Gen4Peer:
	return _room().peer_of(host.target) if _room() != null else null


func _line(number: int) -> int: ## Platinum's number in the player's own game.
	return number - int(number > NEW_TEXTS[0]) - int(number > NEW_TEXTS[1]) if field.family == &"diamond" else number


func cmd_cmd_153(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.places.remember("special", field.here())
	field.run_task(field.warps.jump.bind(Gen4FieldPuzzleUnion.door(field.family)))
	return true


func cmd_cmd_140(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], Talk.BUSY if _peer() == null else Talk.FREE)
	return false


func cmd_cmd_146(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], Talk.BUSY if _peer() == null else Talk.FREE)
	return false


func cmd_cmd_141(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], CALLED)
	return true


func cmd_cmd_143(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] == 0:
		_proposed = values[1]
	return false


func cmd_cmd_144(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _proposed if _can(_proposed) else Do.DECLINE)
	return true


func _can(what: int) -> bool: ## Whether the other side has the Pokémon it takes.
	var party: Array = _peer().state.party if _peer() != null else []
	match what:
		Do.BATTLE: return party.filter(fits).size() >= PAIR
		Do.TRADE: return party.filter(func(mon: Dictionary) -> bool: return not mon.get("egg", false)).size() >= PAIR
		Do.SPIN: return party.any(func(mon: Dictionary) -> bool: return mon.get("egg", false))
	return _peer() != null


func cmd_cmd_13e(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if _room() != null:
		_room().leave_all()
	return true


func cmd_do_union_room_greeting(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var peer: Gen4Peer = _peer()
	if peer == null:
		return false
	var names: Gen4ScriptNames = host.helper(Gen4ScriptNames)
	names.write(0, peer.state.player_name)
	names.write(1, state.player_name)
	var language: int = int(peer.state.extra.get("language", ENGLISH))
	var greeting: int = LANGUAGES[language - 1] if language > 0 and language <= LANGUAGES.size() else GREETING
	names.write(2, field.line(int(field.header.messages), _line(greeting)))
	Gen4Words.teach_greeting(state, language)
	return false


func cmd_get_union_room_message(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var peer: Gen4Peer = _peer()
	var kind: int = values[0]
	var text: int = START_TEXTS[_proposed] if kind == STARTS else WAIT_TEXTS[_proposed] if kind == WAITS else TEXTS[kind]
	if peer != null and peer.state.gender != 0 and text != CASE_TEXT and text != NO_GENDER and text != 0:
		text += GIRLS
	set_result(values[1], _line(text if peer != null else BUSY_TEXT))
	return false


func cmd_get_trainer_case_player_message(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _line(CASE_TEXT))
	return false


func cmd_get_union_room_teala_message(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _line(BORING if _room() == null or _room().peers.is_empty() else COMING))
	return false


func cmd_is_comm_game_code_platinum(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Diamond and Pearl have no spin trade.
	set_result(values[0], _peer() != null and Gen4Layout.family(_peer().data.id) != &"diamond")
	return false


# --- What both have agreed on ----------------------------------------------------------------------------------

func _open(context: Gen4ScriptContext, what: String) -> bool:
	return _peer() == null or ask(context, {"kind": "screen", "screen": what, "peer": _peer()})


func cmd_open_union_room_trainer_case(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if _peer() != null:
		Gen4Journal.join(state, Gen4Journal.Meeting.GREETED, [_peer().state.player_name] as Array[String])
	return _open(context, "peer_card")


func cmd_start_wireless_trade(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _open(context, "trade_room")


func cmd_cmd_0af(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _open(context, "record_mix")


func cmd_cmd_0ac(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _open(context, "union_draw")


func cmd_hg_0a0(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_cmd_0ac(context, values)


func cmd_open_frontier_wifi(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `ScrCmd_2C6`
	return _open(context, "spin_trade")


func cmd_open_party_menu_for_union_room_battle(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.put({"kind": "screen", "screen": "entry", "count": PAIR, "allowed": fits, "check": func(_mons: Array) -> int: return 0})
	field.asking = true
	return context.wait(func() -> bool:
		if field.asking:
			return false
		_entered = field.answered if field.answered is Array else []
		return true)


static func fits(mon: Dictionary) -> bool:
	return not bool(mon.get("egg", false)) and int(mon["level"]) <= LIMIT


func cmd_cmd_2ba(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], CANCELLED if _entered.size() != PAIR else 0)
	return false


func cmd_start_link_battle(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if _peer() != null:
		field.run_task(_battle)
	return true


func cmd_hg_0e6(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_start_link_battle(context, values)


func _battle() -> void:
	var peer: Gen4Peer = _peer()
	await field.battles.link([peer], _entered.map(func(slot: int) -> Dictionary: return state.party[slot]), [peer.state.party.filter(fits).slice(0, PAIR)])
	Gen4Journal.join(state, Gen4Journal.Meeting.UNION, [peer.state.player_name] as Array[String], RESULTS[field.battles.linked()] << 2)
