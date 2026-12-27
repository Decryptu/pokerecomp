class_name Gen5ScriptTrainers
extends Gen5ScriptCommands
## The commands that lead to a battle and those that ask how it ended.

const FIRST_TRAINER: int = 3000 ## A script number that is a trainer, then the second half of a pair.
const SECOND_HALF: int = 5000
const WORDS: Array[Array] = [[0, 2, 24], [3, 5, 6], [7, 9, 10]] ## Before, beaten and after: alone, first of a pair, second of a pair.
const SEASON_MODELS: Array[int] = [15, 55, 23, 52, 53, 64, 303, 296]
const SEASON_TRAINERS: Array[int] = [47, 138, 803, 805, 10, 136, 804, 806]


static func trainer_of(script: int) -> int: ## `GetNPCTrainerIDFromSCRID`
	return script - (SECOND_HALF if script >= SECOND_HALF else FIRST_TRAINER)


static func second_of_pair(script: int) -> bool:
	return script >= SECOND_HALF


func _is_double(trainer: int) -> bool:
	return int(field.data.trainer(trainer).get("battle_type", 0)) == 1


func do_trainer_eye_event_init(values: PackedInt32Array) -> void:
	field.sight.prepare(values[0])


func cmd_trainer_eye_event_start(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool: ## They walk up to the player.
	field.sight.approach()
	return hold(func() -> bool: return not field.sight.busy())


func get_trainer_eye_get_battle_type(_values: PackedInt32Array) -> int:
	return field.sight.kind()


func get_trainer_eye_get_trainer_id(values: PackedInt32Array) -> int:
	return field.sight.trainer(values[0])


func get_trainer_get_actor_id(values: PackedInt32Array) -> int:
	var body: Variant = field.sight.body(values[0])
	return body.id if body != null else 0


func get_actor_get_trainer_id(_values: PackedInt32Array) -> int:
	return trainer_of(host.id)


func get_trainer_get_message_types(_values: PackedInt32Array) -> Array:
	if not _is_double(trainer_of(host.id)):
		return WORDS[0]
	return WORDS[2 if second_of_pair(host.id) else 1]


func get_trainer_get_battle_type(values: PackedInt32Array) -> int:
	return int(field.data.trainer(values[0]).get("battle_type", 0))


func cmd_call_trainer_battle(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	var second: int = values[0] if values[1] == 0 and _is_double(values[0]) else values[1]
	return fight(field.battles.trainers.bind({"one": values[0], "two": second, "flags": values[2]}))


func cmd_call_trainer_multi_battle(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return fight(field.battles.trainers.bind({"ally": values[0], "one": values[1], "two": values[2], "flags": values[3]}))


func cmd_call_traded_mon_battle(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## With the Pokémon the player gave them once.
	var second: int = values[0] if values[1] == 0 and _is_double(values[0]) else values[1]
	return fight(field.battles.trainers.bind({"one": values[0], "two": second, "flags": values[2], "traded": values[3]}))


func fight(start: Callable) -> bool:
	start.call()
	return hold(func() -> bool: return not field.battles.busy())


func cmd_call_wild_battle(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return fight(field.battles.wild.bind({"species": values[0], "level": values[1], "form": 0, "flags": values[2]}))


func cmd_call_wild_battle_ex(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return fight(field.battles.wild.bind({"species": values[0], "level": values[1], "form": values[2], "flags": values[3]}))


func cmd_call_capture_demo(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return fight(field.battles.show_catching)


func cmd_call_trainer_battle_end(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool: ## The map comes back.
	field.battles.come_back()
	return hold(func() -> bool: return not field.fading())


func cmd_call_wild_battle_end(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_call_trainer_battle_end(context, values)


func get_trainer_battle_is_victory(_values: PackedInt32Array) -> bool:
	return field.battles.won()


func get_wild_battle_is_victory(_values: PackedInt32Array) -> bool:
	return field.battles.won()


func get_wild_battle_get_result(_values: PackedInt32Array) -> int:
	return field.battles.wild_result()


func cmd_call_trainer_lose(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool: ## Back to where the party was healed last.
	host.finish_all()
	field.run_task(field.story.black_out)
	host.leave()
	return true


func cmd_call_wild_lose(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_call_trainer_lose(context, values)


func do_trainer_flag_set(values: PackedInt32Array) -> void:
	state.set_trainer_beaten(values[0], true)


func do_trainer_flag_reset(values: PackedInt32Array) -> void:
	state.set_trainer_beaten(values[0], false)


func get_trainer_flag_get(values: PackedInt32Array) -> bool:
	return state.trainer_beaten(values[0])


func do_trainer_bgm_play_push(values: PackedInt32Array) -> void:
	field.put({"kind": "push_music", "id": field.eye_song(int(field.data.trainer(values[0]).get("class", 0)))})


func do_trainer_class_bgm_play_push(values: PackedInt32Array) -> void:
	field.put({"kind": "push_music", "id": field.eye_song(values[0])})


func do_trainer_bgm_play(values: PackedInt32Array) -> void:
	field.put({"kind": "music", "id": field.eye_song(int(field.data.trainer(values[0]).get("class", 0)))})


func get_trainer_get_field_action(values: PackedInt32Array) -> int: ## Heals the party, or gives something.
	var row: Dictionary = field.data.trainer(values[0])
	return 1 if row.get("heals", false) else 2 if int(row.get("reward", 0)) != 0 else 0


func get_trainer_get_prize_item(values: PackedInt32Array) -> int:
	return int(field.data.trainer(values[0]).get("reward", 0))


func get_season_trainer_get_obj_code(values: PackedInt32Array) -> int:
	return SEASON_MODELS[values[0]]


func get_season_trainer_get_trainer_id(values: PackedInt32Array) -> int:
	return SEASON_TRAINERS[values[0]]


func get_phenomenon_get_item_id(_values: PackedInt32Array) -> int:
	return field.encounters.phenomenon_item()


func do_spawn_move_mon_if_inactive(values: PackedInt32Array) -> void:
	field.roamers.wake(values[0])


func get_read_save_byte(values: PackedInt32Array) -> int: ## Whether one that wanders is asleep, about, beaten or caught.
	return field.roamers.mood(values[0])


func get_repel_rearm(_values: PackedInt32Array) -> Variant: ## Another one of the kind that ran out.
	return field.encounters.use_repel_again()


func get_fishing_challenge_get_random_mon(_values: PackedInt32Array) -> int:
	return field.encounters.any_fished()
