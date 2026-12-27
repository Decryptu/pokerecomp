class_name Gen5ScriptScenes
extends Gen5ScriptCommands
## The commands of the cutscenes: somebody who walks along with the player, people carried along a path, close-ups, and what they change on the
## lower screen. The page plays the rows `drama` and `lower_screen`.

const WALKS_BEHIND: int = 48 ## `MOVE_CODE_FOLLOW_PLAYER`
const KEEPS_SHADOW: Array[int] = [0, 5] ## Paths after which it shows again.
const NO_POWER: int = 0x30
const QUARTER: float = 90.0
const FX: float = 4096.0
const PICKED: Array[int] = [20, 21, 22] ## The Battle Subway's, which take a few of the party.
const NOBODY: int = 3 ## May enter.

var _carried: Gen5Actor = null
var _from := Vector3.ZERO
var _path: NdsCurve = null


# Somebody at the player's side.


func do_actor_pair_set(values: PackedInt32Array) -> void: ## Who, their number among such, whether they stay on other maps, the trainer they fight as, their script.
	var who: Gen5Actor = field.actor(values[0])
	if who == null:
		return
	field.memory["pair"] = {"uid": values[0], "index": values[1], "stays": values[2] == 1, "trainer": values[3], "gfx": who.gfx, "moves": who.movement}
	who.script_id = values[4] if values[4] != 0 else who.script_id
	field.crowd.set_movement(who, WALKS_BEHIND)
	who.id = Gen5Actors.FOLLOWER
	who.persistent = values[2] == 1


func do_actor_pair_end(values: PackedInt32Array) -> void: ## Their script and how they move from now on.
	var who: Gen5Actor = field.actor(Gen5Actors.FOLLOWER)
	var pair: Dictionary = field.memory.get("pair", {})
	field.memory.erase("pair")
	if who == null or pair.is_empty():
		return
	who.script_id = values[0]
	field.crowd.set_movement(who, values[1])
	who.persistent = false
	if not pair.stays:
		who.id = int(pair.uid)


func get_actor_pair_get_trainer_id(_values: PackedInt32Array) -> int:
	return int((field.memory.get("pair", {}) as Dictionary).get("trainer", 0))


func do_actor_pair_set_move_enable(values: PackedInt32Array) -> void:
	var who: Gen5Actor = field.actor(Gen5Actors.FOLLOWER)
	if who != null:
		who.paused = values[0] == 0


# Paths.


func do_actor_animation_init(values: PackedInt32Array) -> void:
	_carried = field.actor(values[0])
	_from = _units(field.player.body.position)


func cmd_actor_animation_play(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	if _carried == null:
		return false
	_path = NdsCurve.new(field.files.member(&"field_actor_animation", values[0]))
	_carried.no_shadow = true
	_carry(_carried, _path, values[0])
	return false


func _carry(who: Gen5Actor, path: NdsCurve, number: int) -> void:
	while not path.over():
		who.stand_at(Vector3i((_from + path.place()) * FX), false)
		who.face(_way(path.turn().y))
		await field.passed
		path.frame += 1
	who.no_shadow = number not in KEEPS_SHADOW


static func _units(place: Vector3i) -> Vector3:
	return Vector3(place) / FX


static func _way(degrees: float) -> int:
	return [Gen4Object.Way.SOUTH, Gen4Object.Way.EAST, Gen4Object.Way.NORTH, Gen4Object.Way.WEST][posmod(roundi(degrees / QUARTER), 4)]


func cmd_actor_animation_wait(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return hold(func() -> bool: return _path == null or _path.over())


func do_actor_animation_free(_values: PackedInt32Array) -> void:
	_carried = null
	_path = null


# Close-ups and the lower screen.


func cmd_drama_start(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return ask({"kind": "drama", "do": "start", "scene": values[0], "black": values[2] != 0})


func do_drama_ready_talk_motion(_values: PackedInt32Array) -> void:
	field.put({"kind": "drama", "do": "talk"})


func cmd_drama_end(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return ask({"kind": "drama", "do": "end"})


func cmd_play_alder_fly_effect(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return ask({"kind": "drama", "do": "fly_away", "who": values[0]})


func cmd_field_subscreen_change(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return ask({"kind": "lower_screen", "shows": "report"})


func cmd_field_subscreen_return(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return ask({"kind": "lower_screen", "shows": ""})


func get_field_subscreen_is_enabled(_values: PackedInt32Array) -> bool:
	return bool(state.extra.get("c_gear", false))


func do_c_gear_control_warning(values: PackedInt32Array) -> void:
	field.put({"kind": "c_gear_warning", "shown": values[0] != 0})


# Pass Powers.


func cmd_call_pass_power_flash(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return ask({"kind": "drama", "do": "power"})


func get_has_pass_power(_values: PackedInt32Array) -> bool:
	return not (state.extra.get("powers", []) as Array).is_empty()


func get_pass_power_pop_depleted_id(_values: PackedInt32Array) -> Array: ## And whether another is over too.
	var spent: int = field.powers.take_spent()
	return [spent if spent >= 0 else NO_POWER, field.powers.active.values().any(func(power: Dictionary) -> bool: return power.left == 0)]


# Who may take part.


func cmd_check_party_regulation(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return choose_team(Gen5Regulation.new(field.files, values[0]), values[0] in PICKED, values[1])


## Whether the party or the Battle Box enters, when both may: 0 the party, 1 the Battle Box, 2 neither wanted, 3 none may.
func choose_team(rules: Gen5Regulation, picks: bool, into: int) -> bool:
	var teams: Array = [state.party, state.extra.get("battle_box", [])]
	var able: Array = teams.map(func(team: Array) -> bool:
		return not team.is_empty() and (rules.can_pick(team) if picks else rules.party_fault(team) == Gen5Regulation.Fault.NONE))
	if teams[1].is_empty() or able == [false, false]:
		host.set_variable(into, 0 if able[0] else NOBODY)
		return false
	return ask({"kind": "team_select", "able": able}, [into])


func get_register_allowed_species(values: PackedInt32Array) -> int:
	var species: Array[int] = Gen5Regulation.new(field.files, values[0]).listed(field.dex)
	for index: int in species.size():
		host.names[index] = host.word(&"species_names", species[index])
	return species.size()
