class_name Gen5MoveScripts
extends ModMoveScripts
## Move effects of mods. Generation 5 has no script for one: a move's rules answer the moments of a battle, so that a step is `[moment, command]`, by the names of
## [Gen5BattleIds]' `ON_*`, and `effect:n` stands for the rules of the cartridge's first move with that effect, for one moment or, alone, for all of them.

const EFFECTS: int = 0x400
const MOST: int = 0x100 ## Steps of one effect.
const MOMENT: String = "ON_"


## [param handler] takes what every rule does: the [Gen5Battle], the [Gen5BattleEvent], the number of the Pokémon whose move it is and its [Gen5BattleHook].
static func register_command(id: StringName, command: StringName, handler: Callable) -> Dictionary:
	return _add_command(id, command, handler, String(command).begins_with(OTHER_EFFECT))


static func register_effect(id: StringName, effect: int, steps: Array, _game: StringName) -> Dictionary:
	var refusal: Dictionary = _refusal(effect, steps, EFFECTS, MOST)
	if not refusal.is_empty():
		return refusal
	var rows: Array = _parsed(steps)["rows"]
	return _keep(id, effect, rows, rows.filter(func(row: Array) -> bool: return not _is_known(row)))


static func _is_known(row: Array) -> bool:
	var command := String(row[-1])
	if command.begins_with(OTHER_EFFECT):
		return command.trim_prefix(OTHER_EFFECT).is_valid_int() and (row.size() == 1 or _moment(row) >= 0)
	return _commands.has(StringName(command)) and _moment(row) >= 0


static func _moment(row: Array) -> int:
	var moment := String(row[0])
	return int((Gen5BattleIds as Script).get_script_constant_map().get(moment, -1)) if row.size() == 2 and moment.begins_with(MOMENT) else -1


static func rules(data: GameData, move: int) -> Dictionary: ## What [param move] answers to: a mod's list for its effect, or the cartridge's rules, which a mod's own move has by its effect.
	var effect: int = int(data.move(move).get("effect", 0))
	if _lists.has(effect):
		return _answers(data, _lists[effect])
	return Gen5MoveRules.of(move) if move <= Gen5BattleIds.Move.FUSION_BOLT else _of_effect(data, effect)


static func _answers(data: GameData, rows: Array) -> Dictionary:
	var out: Dictionary = {}
	for row: Array in rows:
		var command := String(row[-1])
		var found: Dictionary = _of_effect(data, int(command.trim_prefix(OTHER_EFFECT))) if command.begins_with(OTHER_EFFECT) else {_moment(row): _handlers[_commands.find(StringName(command))]}
		for moment: int in found if row.size() == 1 else [_moment(row)]:
			if found.has(moment):
				out[moment] = _after(out[moment], found[moment]) if out.has(moment) else found[moment]
	return out


static func _after(first: Callable, then: Callable) -> Callable:
	return func(battle: Gen5Battle, event: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
		first.call(battle, event, mon, hook)
		then.call(battle, event, mon, hook)


static func _of_effect(data: GameData, effect: int) -> Dictionary:
	for move: int in range(1, Gen5BattleIds.Move.FUSION_BOLT + 1):
		if int(data.move(move).get("effect", 0)) == effect:
			return Gen5MoveRules.of(move)
	return {}
