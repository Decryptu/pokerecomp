class_name Gen4ScriptBattleHall
extends Gen4ScriptCommands
## The Battle Hall as its lobby asks for it (`scrcmd_battle_hall.c`); [Gen4FrontierBattleHall] has the rules.

const Lobby = Gen4FrontierBattleHall.Lobby
const EXIT: int = 12 ## `MenuEntries_Text_ListMenu_Exit`
const MILESTONE: int = 8 ## Bytes: how many wins, and what they pay.
const LETTERS: int = 18 ## Of `zukan_data`, the first of the species by how their names begin.

enum Heard { NOTHING, REACHED, NOT_YET, ALL }

var _rules: Gen4FrontierBattleHall
var _entered: Array = []


func _hall() -> Gen4FrontierBattleHall:
	if _rules == null:
		_rules = Gen4FrontierBattleHall.new(field.data, state)
	return _rules


func cmd_call_battle_hall_lobby_function(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	match values[0]:
		Lobby.ENOUGH:
			set_result(values[2], int(Gen4FrontierBattleHall.eligible(state, values[1])))
		Lobby.RUNNING:
			set_result(values[2], int(_hall().active(values[1])))
		Lobby.SPECIES:
			set_result(values[2], _hall().stat(Gen4FrontierBattleHall.place(values[1], Gen4FrontierBattleHall.Stat.SPECIES)))
		Lobby.FORGET:
			_hall().forget(values[1])
		Lobby.SELECT:
			return _choose(context, 2 if values[1] == Gen4FrontierBattleHall.Mode.DOUBLE else 1)
	return false


func _choose(context: Gen4ScriptContext, count: int) -> bool:
	field.put({"kind": "screen", "screen": "entry", "count": count, "allowed": Gen4FrontierBattleHall.may_enter, "check": func(mons: Array) -> int:
		return Gen4PartyPage.Entry.SAME_KIND if mons.any(func(mon: Dictionary) -> bool: return mon["species"] != mons[0]["species"]) else 0})
	field.asking = true
	return context.wait(func() -> bool:
		if field.asking:
			return false
		_entered = field.answered if field.answered is Array else []
		return true)


func cmd_get_battle_hall_selected_slots(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], int(_entered[0]) if not _entered.is_empty() else Gen4ScriptAway.NOBODY)
	set_result(values[1], int(_entered[1]) if _entered.size() > 1 else 0)
	return false


func cmd_delete_active_battle_hall_streak(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_hall().forget(values[0])
	return false


func cmd_get_num_species_with_battle_hall_records(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _hall().species_on_record())
	return false


func cmd_get_battle_hall_total_singles_record(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], mini(_hall().total(), 10000))
	return false


func cmd_check_if_battle_hall_streak_is50(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], int(_hall().stat(Gen4FrontierBattleHall.place(Gen4FrontierBattleHall.Mode.SINGLE, Gen4FrontierBattleHall.Stat.LATEST)) == Gen4FrontierBattleHall.HEAD.keys()[0]))
	return false


func cmd_get_battle_hall_record_keeper_stats(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Pays what the streaks of all species together have reached since the last talk.
	var stones: PackedByteArray = Gen4Tables.of(field.data.gen4_files(), &"hall_milestones")
	var count: int = stones.size() / MILESTONE
	var first: int = host.variable(values[4])
	var next: int = first
	var points: int = 0
	while next < count and stones.decode_u32(next * MILESTONE) <= _hall().total():
		points += stones.decode_u32(next * MILESTONE + 4)
		next += 1
	_hall().pay(points)
	set_result(values[4], next)
	set_result(values[5], Heard.NOTHING if _hall().total() == 0 else Heard.ALL if first >= count else Heard.REACHED if next > first else Heard.NOT_YET)
	var names: Gen4ScriptNames = host.helper(Gen4ScriptNames)
	names.write(values[0], str(_hall().total()))
	names.write(values[1], str(stones.decode_u32((next - 1 if next > first else 0) * MILESTONE)))
	names.write(values[2], str(stones.decode_u32(mini(next, count - 1) * MILESTONE)))
	names.write(values[3], str(points))
	return false


func cmd_show_battle_hall_record_mon_selection_menu(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var talk: Gen4ScriptTalk = host.helper(Gen4ScriptTalk)
	talk.start_menu(Gen4ScriptTalk.MENU_TEXTS[field.family], PackedInt32Array([20, 1, 0, 1, values[2]]))
	var names: PackedStringArray = field.data.gen4_names(&"species_names")
	for species: int in Gen4PokedexOrder.members(field.data.gen4_files(), LETTERS + values[1]):
		if _hall().record(values[0], species) > 0:
			talk.add_row(names[species], species)
	talk.add_row(host.text(Gen4ScriptTalk.MENU_TEXTS[field.family], EXIT), Gen4ScriptTalk.CANCELLED)
	return talk.show(context, {"list": true, "place": true, "top": host.variable(values[3]), "at": host.variable(values[4])}, PackedInt32Array([values[3], values[4]]))
