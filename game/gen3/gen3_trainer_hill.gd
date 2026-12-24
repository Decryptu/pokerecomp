class_name Gen3TrainerHill
extends Gen3FrontierPyramid # trainer_hill.c: four floors of two trainers each, laid out by the challenge chosen, against the clock up to the owner on the roof.

const HILL_ROWS: Dictionary = {
	"CallTrainerHillFunction": [&"_ask", [&"_start_race", &"_meet_owner", &"_give_hill_prize", &"_check_time", &"_resume_clock", &"_set_lost", &"_tell_race", &"_show_time", &"_tell_floors",
		&"_tell_e_reader", &"_tell_racing", &"_after_words", &"_beat_all", &"_tell_saved", &"_set_saved", &"_clear_saved", &"_tell_unbeaten", &"_set_race"]],
	"ShowTrainerHillRecords": [&"_sort_out", "ShowTrainerHillRecords"],
}
const ENTRANCE_LAYOUT: int = 414 # The four floors and the roof follow it.
const STOREYS: int = 4
const PAIR: int = 2 # `HILL_TRAINERS_PER_FLOOR`.
const VAR_RACING: int = 0x40D6 # `VAR_TRAINER_HILL_IS_ACTIVE`.
const RACE_BYTES: int = 8 + STOREYS * STOREY_BYTES # `struct TrainerHillChallenge` and its floors.
const STOREY_BYTES: int = 4 + PAIR * HILL_TRAINER_BYTES + 0x124
const HILL_TRAINER_BYTES: int = 0x148
const FACILITY_CLASS_AT: int = 11 # Behind the name.
const SPEECH_AT: Dictionary = {"greet": 0x10, "win": 0x1C, "lose": 0x28, "after": 0x34}
const TEAM_AT: int = 0x40
const GROUND_AT: int = 4 + PAIR * HILL_TRAINER_BYTES # `struct TrainerHillFloorMap`: tiles, a row of walls each, then who stands where, which way and how far they see.
const WALLS_AT: int = GROUND_AT + SIDE * SIDE
const STANDS_AT: int = WALLS_AT + SIDE * 2
const SIDE: int = 16
const LANDING: int = 5 # The rows every floor has in common, above the race's own.
const LEVEL_GROUND: int = 3 << 12
const FIRST_TILE: int = 512
const FACES: int = 7 # `MOVEMENT_TYPE_FACE_UP`, then down, left and right.
const EXPERT: int = 3
const PRIZE_LISTS: int = 10
const PRIZES: int = 6
const PRIZE_MINUTES: Array[int] = [12, 13, 14, 16, 18]


func rows() -> Dictionary:
	return super().merged(HILL_ROWS, true)


func _race() -> PackedByteArray: # `sChallengeData`'s for the mode chosen.
	return data.gen3_assets(&"trainer_tower").bytes("hill").slice(int(events.trainer_tower.get("challenge", 0)) * RACE_BYTES).slice(8, RACE_BYTES)


func _storey(number: int = _layout() - ENTRANCE_LAYOUT - 1) -> PackedByteArray:
	return _race().slice(number * STOREY_BYTES, (number + 1) * STOREY_BYTES)


func _on_hill() -> bool: # `InTrainerHill`.
	return _layout() - ENTRANCE_LAYOUT in range(1, STOREYS + 1)


func _is_racing() -> bool: # `InTrainerHillChallenge`.
	return events.var_get(VAR_RACING) != 0 and not Gen3TimeAttack.record(events)["met_owner"] and _layout() - ENTRANCE_LAYOUT in range(STOREYS + 2)


func _trainer(number: int) -> PackedByteArray: # From 1, as `LocalIdToHillTrainerId` counts them.
	var at: int = 4 + (number - 1) * HILL_TRAINER_BYTES
	return _storey().slice(at, at + HILL_TRAINER_BYTES)


func hall() -> StringName:
	return &"hill" if _is_racing() else super()


func people(templates: Array) -> void: # `LoadTrainerHillObjectEventTemplates`.
	if not _on_hill():
		super(templates)
		return
	var stands: PackedByteArray = _storey().slice(STANDS_AT)
	templates.assign(range(PAIR).map(func(place: int) -> Dictionary: return Gen3ObjectEvents.EMPTY_TEMPLATE.merged({"local_id": place + 1,
		"graphics_id": _person(_trainer(place + 1)[FACILITY_CLASS_AT]), "x": stands[place] & 15, "y": (stands[place] >> 4) + LANDING, "elevation": LEVEL_GROUND >> 12, "movement_type": (stands[PAIR] >> place * 4 & 15) + FACES,
		"movement_range_x": 1, "movement_range_y": 1, "trainer_type": 1, "trainer_sight_or_berry_tree_id": stands[PAIR + 1] >> place * 4 & 15, "script_offset": data.world_native_script_offset("trainer_hill_trainer")}, true)))


func lay(grid: Gen3MapGrid) -> void: # `GenerateTrainerHillFloorLayout`.
	super(grid)
	if not _on_hill():
		return
	var storey: PackedByteArray = _storey()
	for cell: int in SIDE * SIDE:
		var at := Vector2i(cell % SIDE, cell / SIDE + LANDING) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
		var wall: int = storey.decode_u16(WALLS_AT + cell / SIDE * 2) >> SIDE - 1 - cell % SIDE & 1
		grid.blocks[at.y * grid.width + at.x] = wall << 10 | LEVEL_GROUND | storey[GROUND_AT + cell] + FIRST_TILE


func keeps_trainers() -> bool:
	return _on_hill() or super()


func trainer_of(local_id: int) -> int:
	return (local_id if local_id in range(1, PAIR + 1) else -1) if _on_hill() else super(local_id)


func _place_of(local_id: int) -> int: # Which of `frontier.trainerFlags`.
	return (_layout() - ENTRANCE_LAYOUT - 1) * PAIR + local_id - 1


func has_fought(local_id: int) -> bool:
	return int(events.trainer_tower.get("fought", 0)) >> _place_of(local_id) & 1 != 0 if _on_hill() else super(local_id)


func beaten(number: int, person: Gen3ObjectEvents.ObjectEvent) -> void: # `SetHillTrainerFlag`.
	if not _on_hill():
		super(number, person)
		return
	events.trainer_tower["fought"] = int(events.trainer_tower.get("fought", 0)) | 1 << _place_of(number)


func greeting(local_id: int) -> String:
	return _spoken(_trainer(local_id), SPEECH_AT["greet"]) if _on_hill() else super(local_id)


func song_of(number: int) -> int:
	return _entrance_song(_trainer(number)[FACILITY_CLASS_AT]) if _on_hill() else super(number)


func fight(pair: bool) -> Dictionary: # `FillHillTrainerParty`: three of the player's best level each.
	if not _on_hill():
		return super(pair)
	var first: Dictionary = _racer(battle.opponent_a).merged({"flags": Gen3BattleState.Type.TRAINER_TOWER})
	if pair:
		first["second"] = _racer(battle.opponent_b)
	return first


func _racer(number: int) -> Dictionary:
	var trainer: PackedByteArray = _trainer(number)
	var level: int = Gen3TimeAttack.top_level(events.party)
	var team: Array[Dictionary] = []
	for slot: int in TEAM:
		team.append(Gen3TimeAttack.mon(data, events.random, trainer.slice(TEAM_AT + ((number - 1) * TEAM + slot) * Gen3TimeAttack.MON_BYTES), level))
	return _shown(Gen3Text.decode_fixed(data.id, trainer, 0, FACILITY_CLASS_AT), trainer[FACILITY_CLASS_AT], team).merged({"win": _spoken(trainer, SPEECH_AT["win"]), "lose": _spoken(trainer, SPEECH_AT["lose"])})


func _set_race() -> void: # `TrainerHillSetMode`.
	events.trainer_tower["challenge"] = events.var_get(0x8005)


func _start_race() -> void:
	Gen3TimeAttack.start(events)
	Gen3TimeAttack.record(events)["prize"] = false
	events.trainer_tower["fought"] = 0
	events.battle_outcome = Gen3TrainerBattle.Outcome.NONE


func _meet_owner() -> void:
	result(Gen3TimeAttack.meet_owner(events))
	events.hall = hall()


func _give_hill_prize() -> void:
	var item: int = _prize_won()
	if Gen3TimeAttack.record(events)["prize"]:
		result(2)
	elif events.bag.add(item, 1):
		services.strings[1] = String(data.item(item).get("name", ""))
		Gen3TimeAttack.record(events)["prize"] = true
		result(0)
	else:
		result(1)


func _prize_won() -> int: # `GetPrizeItemId`: a list by the numbers of the race's trainers, and which of it by the time.
	var numbers: Array = range(STOREYS * 2).map(func(index: int) -> int: return _storey(index / 2)[index % 2])
	var list: int = numbers.reduce(func(out: int, number: int) -> int: return out ^ number & 0x1F, 0) % PRIZE_LISTS
	if int(events.trainer_tower.get("challenge", 0)) == EXPERT:
		list = (list + 1) % PRIZE_LISTS
	var set_of: int = numbers.reduce(func(sum: int, number: int) -> int: return sum + number, 0) / 256 % 2
	var minutes: int = int(Gen3TimeAttack.record(events)["timer"]) / 3600
	var slower: int = PRIZE_MINUTES.filter(func(limit: int) -> bool: return minutes >= limit).size()
	return data.gen3_assets(&"trainer_tower").bytes("hill_prizes").decode_u16(((set_of * PRIZE_LISTS + list) * PRIZES + slower) * 2)


func _check_time() -> void:
	result(Gen3TimeAttack.check_time(events))


func _resume_clock() -> void:
	Gen3TimeAttack.resume_clock(events)


func _set_lost() -> void:
	Gen3TimeAttack.record(events)["lost"] = true


func _tell_race() -> void:
	result(Gen3TimeAttack.status(events))


func _show_time() -> void:
	Gen3TimeAttack.show_time(events, services.strings)


func _tell_floors() -> void: # Only the Japanese races leave some of them empty,
	result(1)


func _tell_e_reader() -> void: # and only there do cards bring others.
	result(0)


func _tell_racing() -> void:
	result(int(_is_racing()))


func _after_words() -> void:
	say(_spoken(_trainer(events.var_get(Gen3ScriptHost.VAR_LAST_TALKED)), SPEECH_AT["after"]))


func _beat_all() -> void:
	events.trainer_tower["fought"] = 0xFF


func _tell_saved() -> void: # `frontier.savedGame`: the first visit asks for a save.
	result(int(events.trainer_tower.get("saved", 0)))


func _set_saved() -> void:
	events.trainer_tower["saved"] = 1


func _clear_saved() -> void:
	events.trainer_tower["saved"] = 0


func _tell_unbeaten() -> void:
	result(int(not Gen3TimeAttack.record(events)["lost"]))
