class_name Gen3FrontierPike
extends Gen3FrontierFactory # battle_pike.c: three doors to choose from, fourteen rooms to a challenge, and what waits in each.

enum Room { SINGLE, FULL_HEAL, NPC, STATUS, PART_HEAL, WILD, HARD, DOUBLE, BRAIN } # `PIKE_ROOM_*`.

const PIKE_ROWS: Dictionary = {
	"CallBattlePikeFunction": [&"_ask_at", "pike", [&"_set_room", &"_tell_pike", &"_set_pike", &"_tell_final", &"_people_room", &"_tell_room", &"_nothing", &"_nothing", &"_save_pike",
		&"_nothing", &"_nothing", &"_tell_ailment", &"_tell_culprit", &"_heal_some", &"_let_npc_speak", &"_flash", &"_tell_inside", &"_hint_room", &"_tell_hinted_door", &"_tell_hint",
		&"_forget_trainers", &"_greet", &"_tell_queen", &"_heal_before_queen", &"_set_healing", &"_tell_health", &"_note_items", &"_return_items", &"_begin_pike"]],
	"CloseBattlePikeCurtain": [&"_close_curtain"],
}
const WILD_FLOOR: int = 358
const COUNTS: Dictionary = {1: "streaks_won", 2: "streaks_best", 3: "cleared"} # `PIKE_DATA_*`; 0 is a prize nobody gives.
const RECORD: int = 2
const PIKE_LIVE: int = 4
const RECEPTIONIST: int = 28 # `OBJ_EVENT_GFX_*`.
const GENTLEMAN: int = 48
const KIRLIA: int = 225
const DUSCLOPS: int = 226
const EASY: int = 1 # The battle of a challenge its opponents are drawn as for; the last one's are harder.
const PIKE_DOUBLE: int = 9 # `SPECIAL_BATTLE_PIKE_DOUBLE`.
const UNHEALED_HINTS: Array[int] = [Room.SINGLE, Room.NPC, Room.STATUS, Room.WILD, Room.SINGLE, Room.SINGLE] # Six are drawn from where only four are left, over an empty tail.
const DOORS: int = 3
const DOOR_ORDERS: int = 6
const SWAPS: int = 10
const AILMENTS: Array = [ # A roll up to, the status, its place in `PIKE_STATUS_*`, the types and the abilities it spares.
	[35, Gen3BattleIds.STATUS1_TOXIC_POISON, 2, [Gen3BattleIds.TYPE_STEEL, Gen3BattleIds.TYPE_POISON], [Gen3BattleIds.ABILITY_IMMUNITY]],
	[60, Gen3BattleIds.STATUS1_FREEZE, 0, [Gen3BattleIds.TYPE_ICE], [Gen3BattleIds.ABILITY_MAGMA_ARMOR]],
	[80, Gen3BattleIds.STATUS1_PARALYSIS, 3, [Gen3BattleIds.TYPE_GROUND, Gen3BattleIds.TYPE_ELECTRIC], [Gen3BattleIds.ABILITY_LIMBER]],
	[90, Gen3BattleIds.STATUS1_SLEEP, 4, [], [Gen3BattleIds.ABILITY_INSOMNIA, Gen3BattleIds.ABILITY_VITAL_SPIRIT]],
	[100, Gen3BattleIds.STATUS1_BURN, 1, [Gen3BattleIds.TYPE_FIRE], [Gen3BattleIds.ABILITY_WATER_VEIL]],
]
const PERSON_BYTES: int = 8
const SPEECH_BYTES: int = 12
const WILD_BYTES: int = 0x38
const WILD_ROW: int = 12
const WILD_KINDS: int = 3
const WILD_LEVELS: int = 0xA0 # From one level mode's rows to the other's.
const WILD_STREAKS: Array[int] = [20 * ROOMS, 40 * ROOMS, 60 * ROOMS]
const FLASHES: int = 3
const FLASH_STEP: int = 2
const FLASH_COLOR: int = 11 | 11 << 5 | 11 << 10
const COLORS: int = 512
const CURTAIN_TILE: int = 0x201 # `METATILE_BattlePike_CurtainFrames_Start`: rows of eight, four to each stage.
const CURTAIN := Rect2i(-1, -3, 3, 4) # From the player.
const CURTAIN_STAGES: int = 3
const CURTAIN_FRAMES: int = 4

var _left_running: StringName = &""
var _clock: int = 0


func rows() -> Dictionary:
	return super().merged(PIKE_ROWS)


func _challenge() -> int:
	return _streak() / ROOMS if _site() == Site.PIKE else super()


func _room() -> int: # `curChallengeBattleNum`, which counts from the first room on.
	return int(of(events)["battle"])


func _begin_pike() -> void:
	of(events).merge({"status": Status.NONE, "battle": 0, "paused": 0}, true)
	if not of(events)["streaks_live"].has(_here()):
		of(events)["streaks_won"][_here()] = 0
	battle.opponent_a = 0
	events.battle_outcome = 0


func _save_pike() -> void: # `SavePikeChallenge`, where the player stands: CONTINUE starts in the room of three doors.
	of(events)["status"] = events.var_get(0x8005)
	of(events)["paused"] = 1
	events.var_set(VAR_TEMP_0, 0)
	requests.append({"kind": "save_progress", "here": true})


func _tell_pike() -> void:
	var field: int = events.var_get(0x8005)
	if COUNTS.has(field):
		result(int(of(events)[COUNTS[field]].get(_here(), 0)))
	elif field == PIKE_LIVE:
		result(int(of(events)["streaks_live"].has(_here())))
	else:
		_tell_prize()


func _set_pike() -> void:
	var field: int = events.var_get(0x8005)
	var value: int = events.var_get(0x8006)
	if field == PIKE_LIVE:
		_set_live()
	elif not COUNTS.has(field):
		_set_prize()
	elif value <= MOST_WINS:
		var counts: Dictionary = of(events)[COUNTS[field]]
		counts[_here()] = maxi(value, int(counts.get(_here(), 0))) if field == RECORD else value


func _tell_final() -> void:
	result(int(_room() > ROOMS))


func _tell_inside() -> void:
	result(int(events.hall == &"pike"))


func _tell_room() -> void:
	result(int(events.pike_room.get("kind", Room.SINGLE)))


func _team_of_three() -> Array:
	return events.party.slice(0, TEAM)


static func _is_well(mon: Dictionary) -> bool: # Standing, and without an ailment.
	return int(mon["status"]) & Gen3BattleIds.STATUS1_ANY == 0 and int(mon["hp"]) != 0


func _is_worn(mon: Dictionary) -> bool:
	var tired: Callable = func(slot: int) -> bool: return int(mon["pp"][slot]) < Gen3Mon.slot_max_pp(data, mon, slot)
	return int(mon["hp"]) < Gen3Mon.max_hp(mon) or int(mon["status"]) & Gen3BattleIds.STATUS1_ANY != 0 or range((mon["moves"] as Array).size()).any(tired)


func _suits(room: int) -> bool: # Whether a room would do anything to this party, and may be drawn.
	match room:
		Room.DOUBLE: return _team_of_three().filter(func(mon: Dictionary) -> bool: return int(mon["hp"]) != 0).size() > 1
		Room.STATUS: return _team_of_three().any(_is_well)
		Room.FULL_HEAL, Room.PART_HEAL: return int(of(events)["no_healing"]) == 0
	return true


func _set_healing() -> void: # `SetHealingroomTypesDisabled`.
	of(events)["no_healing"] = events.var_get(0x8005)


func _hint_room() -> void: # `SetHintedRoom`: a door, and what is behind it. Where the Queen is due every door leads to her, and the place is a row of `pike_healed`.
	var due: bool = _brain_status(1) != 0
	result(int(due))
	var door: int = events.random.next() % (DOOR_ORDERS if due else DOORS)
	of(events)["hinted"] = [door, Room.BRAIN if due else _hinted_kind()]


func _hinted_kind() -> int:
	var kinds: Array = range(Room.BRAIN) if int(of(events)["no_healing"]) == 0 else UNHEALED_HINTS
	var kind: int = kinds[events.random.next() % kinds.size()]
	return kind if kind not in [Room.STATUS, Room.DOUBLE] or _suits(kind) else Room.NPC


func _tell_hinted_door() -> void:
	result(int(of(events)["hinted"][0]))


func _tell_hint() -> void:
	result(_assets.bytes("pike_hints")[int(of(events)["hinted"][1])])


func _next_room() -> int: # `GetNextRoomType` for the door in 0x8007: the two the lady said nothing of lead to rooms of another nature.
	var kind: int = int(of(events)["hinted"][1])
	if kind == Room.BRAIN or events.var_get(0x8007) == int(of(events)["hinted"][0]):
		return kind
	var hints: PackedByteArray = _assets.bytes("pike_hints")
	var left: Array = range(Room.BRAIN).filter(func(room: int) -> bool: return hints[room] != hints[kind] and _suits(room))
	return left[events.random.next() % left.size()]


func _set_room() -> void:
	events.pike_room["kind"] = _next_room()
	if events.pike_room["kind"] == Room.STATUS:
		_afflict()


func _shuffled() -> Array: # Ten swaps of the three.
	var order: Array = _team_of_three()
	for swap: int in SWAPS:
		var first: int = events.random.next() % TEAM
		var second: int = events.random.next() % TEAM
		if maxi(first, second) < order.size():
			var held: Dictionary = order[first]
			order[first] = order[second]
			order[second] = held
	return order


func _spared(mon: Dictionary, ailment: Array) -> bool: # `DoesTypePreventStatus`.
	return (data.species(int(mon["species"]))["types"] as Array).any(func(type: Variant) -> bool: return int(type) in ailment[3])


func _afflict() -> void: # `TryInflictRandomStatus`: one of the well, then two, then all; the drawn ailment must take on somebody by type, but an ability still wards it off.
	var struck: Array = _shuffled().filter(_is_well).slice(0, 1 if _room() <= 4 else 2 if _room() <= 9 else TEAM)
	if struck.is_empty():
		return
	var ailment: Array = []
	while ailment.is_empty() or struck.all(_spared.bind(ailment)):
		var roll: int = events.random.next() % 100
		ailment = AILMENTS.filter(func(row: Array) -> bool: return roll < int(row[0]))[0]
	events.pike_room["status"] = ailment[2]
	match int(ailment[1]):
		Gen3BattleIds.STATUS1_FREEZE: events.pike_room["by"] = 1
		Gen3BattleIds.STATUS1_BURN: events.pike_room["by"] = events.random.next() % 2
		_: events.pike_room["by"] = 0
	for mon: Dictionary in struck:
		if not _spared(mon, ailment) and Gen3Mon.ability(data, mon) not in ailment[4]:
			mon["status"] = ailment[1]


func _tell_ailment() -> void:
	result(int(events.pike_room.get("status", 0)))


func _tell_culprit() -> void: # 0 for a Kirlia, 1 for a Dusclops.
	result(int(events.pike_room.get("by", 0)))


func _people_room() -> void: # `SetupRoomObjectEvents`.
	var people: Array = [RECEPTIONIST, DUSCLOPS]
	match int(events.pike_room.get("kind", Room.SINGLE)):
		Room.SINGLE: people[0] = _send_guard(EASY)
		Room.NPC: people[0] = _draw_npc()
		Room.STATUS: people = [GENTLEMAN, DUSCLOPS if int(events.pike_room.get("by", 0)) == 1 else KIRLIA]
		Room.PART_HEAL: people[0] = GENTLEMAN
		Room.HARD: people = [_send_guard(BATTLES - 1), RECEPTIONIST]
		Room.DOUBLE: people = [_send_guard(EASY), _send_second()]
		Room.BRAIN:
			_send_brain()
			people = [events.var_get(VAR_PERSON), RECEPTIONIST]
	events.var_set(VAR_PERSON, people[0])
	events.var_set(VAR_PERSON + 1, people[1])


func _send_guard(as_for: int) -> int: # `PrepareOneTrainer`: nobody met in this challenge.
	battle.opponent_a = _unmet(_room() - 1, _random_trainer.bind(as_for))
	if _room() in range(1, ROOMS):
		_trainers()[_room() - 1] = battle.opponent_a
	return _person(_class_of(battle.opponent_a))


func _send_second() -> int: # `PrepareTwoTrainers`, which notes the second in the place of the room before.
	battle.opponent_b = battle.opponent_a
	while battle.opponent_b == battle.opponent_a:
		battle.opponent_b = _unmet(_room() - 1, _random_trainer.bind(EASY))
	if _room() in range(2, ROOMS):
		_trainers()[_room() - 2] = battle.opponent_b
	return _person(_class_of(battle.opponent_b))


func _draw_npc() -> int:
	var people: PackedByteArray = _assets.bytes("pike_people")
	events.pike_room["npc"] = events.random.next() % (people.size() / PERSON_BYTES)
	return people[int(events.pike_room["npc"]) * PERSON_BYTES]


func _let_npc_speak() -> void: # `BufferNPCMessage`: early, midway and late in a challenge.
	var said: int = _assets.bytes("pike_people")[int(events.pike_room.get("npc", 0)) * PERSON_BYTES + (2 if _room() <= 4 else 3 if _room() <= 10 else 4)]
	services.field_text = _spoken(_assets.bytes("pike_speeches"), said * SPEECH_BYTES)


func opponent() -> Dictionary: # Two at once send one Pokémon each.
	if _site() != Site.PIKE or events.var_get(0x8004) != PIKE_DOUBLE:
		return super()
	var first: Dictionary = _foe(battle.opponent_a, 1)
	first["second"] = _foe(battle.opponent_b, 1, first["party"])
	return first


func _tell_queen() -> void:
	result(_brain_status())


func _heal(count: int) -> void: # `TryHealMons`: that many of those who need it.
	for mon: Dictionary in _shuffled().filter(_is_worn).slice(0, count):
		Gen3Mon.heal(data, mon)
	result(count)


func _heal_some() -> void:
	_heal(events.random.next() % 2 + 1)


func _heal_before_queen() -> void:
	_heal(_assets.bytes("pike_healed")[int(of(events)["hinted"][0]) * DOORS + events.var_get(0x8007)])


func _tell_health() -> void:
	result(int(not _team_of_three().any(_is_worn)))


func _note_items() -> void: # `SaveMonHeldItems`, from the party as it was saved.
	of(events)["held"] = (of(events)["chosen"] as Array).slice(0, TEAM).map(func(index: Variant) -> int: return int(events.saved_party[int(index)]["item"]))


func _return_items() -> void:
	var held: Array = of(events)["held"]
	for place: int in held.size():
		events.party[int(of(events)["chosen"][place])]["item"] = int(held[place])


func wild_floor() -> Dictionary: # `gBattlePikeWildMonHeaders`, by the streak.
	if _layout() != WILD_FLOOR:
		return {}
	var header: int = _wild_header()
	var bytes: PackedByteArray = _assets.bytes("pike_wild_slots").slice(header * WILD_BYTES, (header + 1) * WILD_BYTES)
	return {"rate": bytes[48], "slots": _slots(bytes), "tune": _tune_pike_mon}


func _slots(bytes: PackedByteArray) -> Array: # Twelve as a map's grass has them.
	var chances: Array = Gen3World.SLOT_CHANCES[0]
	return range(chances.size()).map(func(slot: int) -> Dictionary:
		return {"min_level": bytes[slot * 4], "max_level": bytes[slot * 4 + 1], "species": data.gen3_species_number(bytes.decode_u16(slot * 4 + 2)), "chance": chances[slot]})


func _wild_header() -> int:
	return WILD_STREAKS.filter(func(most: int) -> bool: return _streak() > most).size()


func _tune_pike_mon(species: int) -> Dictionary: # `TryGenerateBattlePikeWildMon`: a level a little under the challenge's, and moves of its own.
	var bytes: PackedByteArray = _assets.bytes("pike_wild_mons")
	var first: int = int(int(of(events)["level_mode"]) != 0) * WILD_LEVELS + _wild_header() * WILD_KINDS * WILD_ROW
	var kinds: Array = range(WILD_KINDS).filter(func(row: int) -> bool: return data.gen3_species_number(bytes.decode_u16(first + row * WILD_ROW)) == species)
	var at: int = first + (WILD_KINDS - 1 if kinds.is_empty() else int(kinds[0])) * WILD_ROW
	var level: int = _level() - bytes[at + 2]
	return {"level": level if _level() == LEVEL_LIMIT else maxi(level, LEAST_OPEN), "flags": Gen3BattleState.Type.PIKE, "ability_num": events.random.next() % 2,
		"moves": range(4).map(func(slot: int) -> int: return bytes.decode_u16(at + 4 + slot * 2))}


func rules() -> Dictionary: # Pickup finds nothing.
	return {"finds": []} if events.hall == &"pike" else {}


func _flash() -> void: # `DoStatusInflictionScreenFlash`.
	_leave_running(&"_step_flash")


func _close_curtain() -> void:
	_leave_running(&"_step_curtain")


func _leave_running(method: StringName) -> void:
	_left_running = method
	_clock = 0
	waits = true


func step() -> Array[Dictionary]:
	requests = []
	if _left_running != &"":
		_clock += 1
		if call(_left_running):
			_left_running = &""
			requests.append({"kind": "script_enable"})
	return requests


func _step_flash() -> bool: # Dimmed and lit again three times.
	var way: int = 16 / FLASH_STEP
	var at: int = _clock % (way * 2)
	avatar.objects.sprites.palette.blend(0, COLORS, (at if at <= way else way * 2 - at) * FLASH_STEP, FLASH_COLOR)
	return _clock == FLASHES * way * 2


func _step_curtain() -> bool:
	if _clock % CURTAIN_FRAMES != 0:
		return false
	var stage: int = _clock / CURTAIN_FRAMES - 1
	var corner: Vector2i = avatar.object().current + CURTAIN.position
	for y: int in CURTAIN.size.y:
		for x: int in CURTAIN.size.x:
			avatar.objects.camera.grid.set_metatile_id(corner.x + x, corner.y + y, CURTAIN_TILE + x + (y + stage * CURTAIN.size.y) * 8)
	requests.append({"kind": "redraw_map"})
	return stage == CURTAIN_STAGES - 1
