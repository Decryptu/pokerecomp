class_name Gen5ScriptCity
extends Gen5ScriptCommands
## The commands of Black City and White Forest (`field_wfbc_data_local.c`), about whoever the player talks to.

enum Asks { TRAINER, TIRED, HAS_HOST, PEOPLE, COUNTER, GOAL, INHABITED, COUNTER_AGAIN, GOAL_AGAIN, PERSON, FIGHTS, BODY }

const FOREST: int = 51 ## The place a Pokémon was met in.

var _city: Gen5City


func city() -> Gen5City:
	if _city == null or _city.memory != state.extra.get(Gen5City.RECORD):
		_city = Gen5City.new(field.data, field.state)
	return _city


func _id() -> int:
	return host.target.id - Gen5City.FIRST_ID if host.target != null else -1


func do_city_mark_person(_values: PackedInt32Array) -> void:
	city().listen(_id())


func do_city_check_person(_values: PackedInt32Array) -> void:
	city().count_beaten(_id())


func do_city_set_person(values: PackedInt32Array) -> void: ## Who invited them: only ever a player.
	host.names[values[0]] = state.player_name if city().person(_id()).get("host", false) else ""


func do_city_add_points(_values: PackedInt32Array) -> void:
	city().raise_goal()


func cmd_city_talk(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool: ## Only for a guest from another game.
	return false


func get_city_get_message(values: PackedInt32Array) -> int:
	return city().words(_id(), values[1])


func get_city_get_value(values: PackedInt32Array) -> Variant:
	var one: Dictionary = city().person(_id())
	match values[0]:
		Asks.TRAINER:
			return city().record(_id()).decode_u32(24) if not one.is_empty() else null
		Asks.TIRED:
			return int(int(one.get("mood", 0)) <= Gen5City.LOW_MOOD)
		Asks.HAS_HOST:
			return int(one.get("host", false))
		Asks.PEOPLE:
			return city().people().size()
		Asks.COUNTER, Asks.COUNTER_AGAIN:
			return int(city().memory["counter"])
		Asks.GOAL, Asks.GOAL_AGAIN:
			return int(city().memory["goal"])
		Asks.INHABITED:
			return int(not city().people().is_empty())
		Asks.PERSON:
			return _id()
		Asks.FIGHTS:
			return int(city().fights(_id()))
		Asks.BODY:
			return host.target.id if host.target != null else null
	return null


func get_city_find_wanted(_values: PackedInt32Array) -> Array: ## Whether the party has one from the forest, caught today, and where.
	var today: Dictionary = field.clock.now.call()
	var out: Array = [0, 0, Gen5City.NOWHERE]
	for index: int in state.party.size():
		var mon: Dictionary = state.party[index]
		if int(mon.species) != int(city().memory["goal"]) or mon.egg or int(mon.get("met_location", 0)) != FOREST or mon.get("egg_date", [0, 0, 0]).max() > 0:
			continue
		out = [1, out[1], index if out[2] == Gen5City.NOWHERE else out[2]]
		if mon.get("met_date", []) == [int(today.year) - 2000, int(today.month), int(today.day)]:
			out = [1, 1, index]
	return out
