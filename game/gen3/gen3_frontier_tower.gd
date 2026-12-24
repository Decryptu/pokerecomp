class_name Gen3FrontierTower
extends Gen3Frontier # battle_tower.c in Emerald: who fights in the Battle Tower, beside whom, and the challenge from one battle to the next.

const TOWER_ROWS: Dictionary = {
	"CallBattleTowerFunc": [&"_ask", [&"_begin_challenge", &"_tell_tower", &"_set_tower", &"_send_opponent", &"_battle_won", &"_award_ribbons", &"_save_challenge", &"_greet",
		&"_nothing", &"_nothing", &"_gather_partners", &"_partner_speaks", &"_unlinked", &"_nothing", &"_show_partner", &"_note_battle"]],
	"BufferBattleTowerElevatorFloors": [&"_elevator_floors"],
}
enum Line { INTRO, FIRST_MON, SECOND_MON, ACCEPT, REJECT } # `PARTNER_MSGID_*`.

const TOWER_STREAK: int = 1 # `TOWER_DATA_*`.
const TOWER_LIVE: int = 2
const FLAG_PARTNER_CHOSEN: int = 0x152
const VAR_PARTNER: int = 0x401E # `VAR_OBJ_GFX_ID_E`.
const HIGH_TIER: int = 849 # The last of `mons` a level 50 battle may draw.
const CLASS_IVS: Array = [[100, 3], [120, 6], [140, 9], [160, 12], [180, 15], [200, 18], [220, 21], [300, 31]] # Trainers up to, their Pokémon's.
const TENT_BATTLES: int = 3 # `TENT_STAGES_PER_CHALLENGE`.
const FLAGS: Dictionary = { # By facility; the Pike's battles are the Tower's.
	Site.DOME: Gen3BattleState.Type.DOME, Site.PALACE: Gen3BattleState.Type.PALACE, Site.ARENA: Gen3BattleState.Type.ARENA, Site.FACTORY: Gen3BattleState.Type.FACTORY,
	Site.PYRAMID: Gen3BattleState.Type.PYRAMID,
}
const FLOORS: Array[int] = [7, 14, 21, 28, 35, 49, 63, 77, 91]
const GROUND_FLOOR: int = 4
const PARTNER_FLOOR: int = 5
const TOP_FLOOR: int = 12
const CANDIDATES: int = 6
const CANDIDATE_MONS: int = 8 # Where `trainerIds` keeps the candidates' Pokémon, two each.
const PARTNER_PLACE: int = 17 # And the one chosen, then their two.
const TRAINER_PLACES: int = 20
const NOBODY: int = 0xFFFF
const SPEECH_WIDTH: int = 204
const LINK_DONE: int = 6
const SPEECHES: Dictionary = {"greet": 12, "win": 24, "lose": 36} # Where each speech's six words lie in a trainer's row.


func rows() -> Dictionary:
	return ROWS.merged(TOWER_ROWS)


func _begin_challenge() -> void: # `InitTowerChallenge` and its like, all of whose scripts then set the status.
	if not of(events)["streaks_live"].has(_here()):
		of(events)["streaks_won"][_here()] = 0
	_begin_visit()


func _begin_visit() -> void:
	var camera: Gen3FieldCamera = avatar.objects.camera
	of(events).merge({"status": Status.SAVING, "battle": 0, "paused": 0}, true)
	_forget_trainers()
	var at: Vector2i = avatar.object().current - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
	warps.dynamic = Gen3Warp.record(camera.group, camera.number, -1, at.x, at.y)
	battle.opponent_a = 0


func _unlinked() -> void: # `LoadLinkMultiOpponentsData` is through at once without a link.
	result(LINK_DONE)


func _forget_trainers() -> void:
	var trainers: Array = []
	trainers.resize(TRAINER_PLACES)
	trainers.fill(NOBODY)
	of(events)["trainers"] = trainers


func _trainers() -> Array:
	if (of(events)["trainers"] as Array).size() < TRAINER_PLACES:
		_forget_trainers()
	return of(events)["trainers"]


func _tell_tower() -> void:
	match events.var_get(0x8005):
		TOWER_STREAK: result(mini(_streak(), MOST_WINS))
		TOWER_LIVE: result(int(of(events)["streaks_live"].has(_here())))


func _set_tower() -> void:
	match events.var_get(0x8005):
		TOWER_STREAK: of(events)["streaks_won"][_here()] = events.var_get(0x8006)
		TOWER_LIVE: _set_live()


func _set_live() -> void:
	if events.var_get(0x8006) != 0:
		of(events)["streaks_live"][_here()] = 1
	else:
		of(events)["streaks_live"].erase(_here())


func _challenge() -> int:
	return _streak() / BATTLES


func _random_trainer(battle_number: int, later: int = 0) -> int: # `GetRandomScaledFrontierTrainerId`: a challenge's last battle draws from later ones.
	var challenge: int = _challenge() + later
	var at: int = (mini(challenge, BATTLES) + (BATTLES + 1 if battle_number == BATTLES - 1 and challenge <= BATTLES else 0)) * 4
	var table: PackedByteArray = _assets.bytes("ranges")
	return table.decode_u16(at) + events.random.next() % (table.decode_u16(at + 2) - table.decode_u16(at) + 1)


func _send_opponent() -> void: # `SetNextFacilityOpponent`.
	var number: int = int(of(events)["battle"])
	var trainers: Array = _trainers()
	if _mode() == Mode.MULTIS:
		battle.opponent_a = int(trainers[number * 2])
		battle.opponent_b = int(trainers[number * 2 + 1])
		events.var_set(VAR_PERSON + 1, _person(_class_of(battle.opponent_b)))
	else:
		_next_opponent(number)
	events.var_set(VAR_PERSON, _person(_class_of(battle.opponent_a)))


func _next_opponent(number: int) -> void: # Nobody twice in a challenge.
	var trainers: Array = _trainers()
	battle.opponent_a = _unmet(number, _random_trainer.bind(number) if _tent() == "" else func() -> int: return events.random.next() % Gen3BattleTowerAssets.TENT_TRAINERS)
	if number + 1 < (BATTLES if _tent() == "" else TENT_BATTLES):
		trainers[number] = battle.opponent_a


func _unmet(count: int, draw: Callable) -> int: # Somebody who is not among the first [param count] of `trainerIds`.
	var next: int = draw.call()
	while next in _trainers().slice(0, count):
		next = draw.call()
	return next


func _class_of(number: int) -> int:
	return _trainer_bytes(number)[0]


func _speech(number: int, name: String) -> String: # `FrontierSpeechToString`: two lines, or three where those are too long.
	return _spoken(_trainer_bytes(number), int(SPEECHES[name]))


func _spoken(bytes: PackedByteArray, at: int) -> String:
	var words: Array = range(6).map(func(word: int) -> int: return bytes.decode_u16(at + word * 2))
	var chat := Gen3EasyChat.new(data, events)
	var out: String = "\n".join(chat.lines(words, 3, 2))
	return out if Gen3Font.new(data.gen3_assets(&"ui"), engine).width(out) <= SPEECH_WIDTH else _scrolled(chat.lines(words, 2, 3))


func _greet() -> void:
	services.field_text = _speech(battle.opponent_a if events.var_get(0x8005) == 0 else battle.opponent_b, "greet")


func _battle_won() -> void:
	of(events)["battle"] = int(of(events)["battle"]) + 1
	result(int(of(events)["battle"]))


func _note_battle() -> void:
	if _mode() == Mode.SINGLES:
		_note_interview(_name_of(battle.opponent_a))


func interview() -> Dictionary:
	return {"fights": _streak(), "level": "LV. 50" if int(of(events)["level_mode"]) == 0 else "OPEN LEVEL"}


func _award_ribbons() -> void:
	_award(int(of(events)["level_mode"]), (of(events)["chosen"] as Array).slice(0, _party_size()) if _streak() > RIBBON_STREAK else [], events.saved_party)


func _save_challenge() -> void: # `SaveTowerChallenge`; CONTINUE then starts in the lobby, with the whole party.
	of(events)["status"] = events.var_get(0x8005)
	of(events)["paused"] = 1
	events.var_set(VAR_TEMP_0, 0)
	requests.append({"kind": "save_progress", "from": warps.dynamic.duplicate()})


func _elevator_floors() -> void:
	var above: Array = FLOORS.filter(func(wins: int) -> bool: return wins > _streak())
	var searching: bool = _mode() == Mode.MULTIS and not events.flag_get(FLAG_PARTNER_CHOSEN)
	events.var_set(0x8005, PARTNER_FLOOR if searching else GROUND_FLOOR)
	events.var_set(0x8006, GROUND_FLOOR if searching else TOP_FLOOR if above.is_empty() else PARTNER_FLOOR + FLOORS.size() - above.size())


func _drawn(number: int) -> int: # One of a trainer's own Pokémon, as a row of `mons`.
	var own: Array[int] = Gen3BattleTowerAssets.mon_set(_assets, number, _tent())
	var row: int = own[events.random.next() % own.size()]
	while _level() == LEVEL_LIMIT and row > HIGH_TIER:
		row = own[events.random.next() % own.size()]
	return row


func _species_of(row: int) -> int:
	return data.gen3_species_number(_assets.bytes(_tent() + "mons").decode_u16(row * Gen3BattleTowerAssets.MON_BYTES))


func _item_of(row: int) -> int:
	return _assets.bytes("items").decode_u16(_assets.bytes(_tent() + "mons")[row * Gen3BattleTowerAssets.MON_BYTES + 10] * 2)


func _moves_of(row: int) -> Array:
	return range(4).map(func(slot: int) -> int: return _assets.bytes(_tent() + "mons").decode_u16(row * Gen3BattleTowerAssets.MON_BYTES + 2 + slot * 2))


func _ivs_of(trainer: int) -> int:
	return CLASS_IVS.filter(func(tier: Array) -> bool: return trainer < int(tier[0]))[0][1]


func _mon(row: int, trainer: int, ot_id: int, rank: int = trainer) -> Dictionary: # `CreateMonWithEVSpreadNatureOTID` and what follows it; [param rank] is the number the IVs go by.
	var table: PackedByteArray = _assets.bytes(_tent() + "mons")
	var at: int = row * Gen3BattleTowerAssets.MON_BYTES
	var iv: int = _ivs_of(rank) if _tent() == "" else 0
	var mon: Dictionary = Gen3Mon.create(data, _species_of(row), _level(), events.random, {"iv": iv, "personality": _personality(table[at + 12]), "ot_id": ot_id,
		"ot_name": _name_of(trainer), "ot_gender": int(_class_of(trainer) in _assets.bytes("female_classes")), "item": _item_of(row), "moves": _moves_of(row)})
	return _train(mon, _spread(table[at + 11]), 0 if FRUSTRATION in _moves_of(row) else 255)


func _team(number: int, count: int, beside: Array[Dictionary]) -> Array[Dictionary]: # `FillTrainerParty`, where a second opponent too picks from the first one's Pokémon.
	var ot_id: int = Gen3Mon.random_long(events.random)
	var out: Array[Dictionary] = []
	while out.size() < count:
		var row: int = _drawn(battle.opponent_a)
		if not _twins({"species": _species_of(row), "item": _item_of(row)}, beside + out):
			out.append(_mon(row, number, ot_id))
	return out


func _foe(number: int, count: int, beside: Array[Dictionary] = []) -> Dictionary:
	return _shown(_name_of(number), _class_of(number), _team(number, count, beside)).merged({"win": _speech(number, "win"), "lose": _speech(number, "lose")})


func opponent() -> Dictionary: # `DoSpecialTrainerBattle` for the Frontier.
	var rules: Dictionary = {"flags": FLAGS.get(_site(), Gen3BattleState.Type.BATTLE_TOWER), "double": _mode() == Mode.DOUBLES}
	if battle.opponent_a == BRAIN:
		return _brain().merged(rules)
	if _mode() != Mode.MULTIS:
		return _foe(battle.opponent_a, _party_size()).merged(rules)
	var first: Dictionary = _foe(battle.opponent_a, _party_size())
	var partner: int = int(_trainers()[PARTNER_PLACE])
	var ot_id: int = Gen3Mon.random_long(events.random)
	var team: Array[Dictionary] = []
	first["second"] = _foe(battle.opponent_b, _party_size(), first["party"])
	for place: int in _party_size():
		team.append(_mon(int(_trainers()[PARTNER_PLACE + 1 + place]), partner, ot_id))
	first["partner"] = _shown(_name_of(partner), _class_of(partner), team)
	return first


func _gather_partners() -> void: # `LoadMultiPartnerCandidatesData`, before the room's people appear.
	var trainers: Array = _trainers()
	var templates: Array = avatar.objects.templates
	var own: Array = events.party.slice(0, 2).map(func(mon: Dictionary) -> int: return int(mon["species"]))
	for place: int in CANDIDATES:
		var number: int = _random_trainer(0)
		while trainers.slice(0, place).any(func(other: int) -> bool: return other == number or _class_of(other) == _class_of(number)):
			number = _random_trainer(0)
		trainers[place] = number
	for place: int in CANDIDATES:
		templates[place + 1]["graphics_id"] = _person(_class_of(trainers[place]))
		for mon: int in 2:
			trainers[CANDIDATE_MONS + place * 2 + mon] = _candidate_mon(trainers, place, mon, own)


func _candidate_mon(trainers: Array, place: int, mon: int, own: Array) -> int:
	var at: int = CANDIDATE_MONS + place * 2 + mon
	var taken: Array = trainers.slice(CANDIDATE_MONS, at).map(func(row: int) -> int: return _species_of(row))
	while true:
		var row: int = _drawn(trainers[place])
		var twin: bool = _species_of(row) in taken or not taken.is_empty() and _species_of(row) in own
		if not twin and (mon == 0 or _item_of(row) != _item_of(trainers[at - 1])):
			return row
	return 0


func _partner_speaks() -> void: # `ShowPartnerCandidateMessage`.
	var trainers: Array = _trainers()
	var place: int = events.var_get(Gen3ScriptHost.VAR_LAST_TALKED) - 2
	var line: int = events.var_get(0x8005)
	var number: int = int(trainers[place])
	match line:
		Line.INTRO: services.strings[0] = _name_of(number)
		Line.FIRST_MON, Line.SECOND_MON:
			var row: int = int(trainers[CANDIDATE_MONS + place * 2 + line - Line.FIRST_MON])
			services.strings[0] = String(data.move(_moves_of(row)[0]).get("name", ""))
			services.strings[1] = species_name(_species_of(row))
		Line.ACCEPT: _take_partner(trainers, place)
	var spoken: int = maxi(_assets.bytes("partner_classes").find(_class_of(number)), 0)
	say(_partner_lines()[spoken * Gen3BattleTowerAssets.PARTNER_TEXTS[2] + line])


func _partner_lines() -> Array[String]:
	var bytes: PackedByteArray = _assets.bytes("partner_texts")
	var out: Array[String] = []
	var at: int = 0
	while at < bytes.size():
		var end: int = bytes.find(Gen3Text.EOS, at) + 1
		out.append(Gen3Text.decode_fixed(data.id, bytes, at, end - at))
		at = end
	return out


func _take_partner(trainers: Array, place: int) -> void: # The seven pairs to come are drawn at once, none of them the partner.
	var partner: int = int(trainers[place])
	var team: Array = trainers.slice(CANDIDATE_MONS + place * 2, CANDIDATE_MONS + place * 2 + 2)
	for index: int in BATTLES * 2:
		var number: int = _random_trainer(index / 2)
		while number == partner or number in trainers.slice(0, index):
			number = _random_trainer(index / 2)
		trainers[index] = number
	for index: int in 3:
		trainers[PARTNER_PLACE + index] = ([partner] + team)[index]


func _show_partner() -> void:
	events.var_set(VAR_PARTNER, _person(_class_of(int(_trainers()[PARTNER_PLACE]))))
