class_name Gen4FieldBattles
extends RefCounted
## The way into a battle and out of it again (`encounter.c`, `unk_020528D0.c`). The page plays the battle a row
## tells of, with the evolutions after it, and answers [member Gen4BattleState.results].

const GROUNDS: Array[int] = [0, 7, 9, 2, 4, 6, 9, 9, 9, 5, 5, 5, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22] ## The terrain of each background.
const CAVE_FLOOR: int = 0x08 ## `TILE_BEHAVIOR_CAVE_FLOOR`
const MARSH: int = 10
const WATER_BACKGROUND: int = 1
const MET_BEBE: int = 0x97E
const DISTORTED: int = 0x80 ## `BATTLE_STATUS_DISTORTION`
const FAINTED: Array[int] = [Gen4BattleIds.BATTLE_RESULT_LOSE, Gen4BattleIds.BATTLE_RESULT_DRAW]
const GIRATINA: int = 487
const HOME_SCRIPT: int = 2020
const CENTER_SCRIPT: int = 2021
const GOLD_SCRIPTS: Array[int] = [2012, 2013]
const NEWS: Dictionary[StringName, Array] = {&"diamond": [328, 4, 3], &"platinum": [373, 4, 3], &"heartgold": [203, 4, 3]} ## The bank, and the words for home and a Center.
const LAST_FADE: int = 20
const BALLS: Dictionary[StringName, String] = {&"safari": "safari_balls", &"bug_contest": "sport_balls", &"pal_park": "park_balls"} ## Where the field keeps how many are left.
const ON_TELEVISION: Array[StringName] = [&"wild", &"roamer", &"wild_with_partner"]
const LINK: int = Gen4BattleIds.BATTLE_TYPE_LINK | Gen4BattleIds.BATTLE_TYPE_TRAINER
const OTHER_PLAYERS: Dictionary = {&"platinum": {&"diamond": 103}, &"heartgold": {&"diamond": 125, &"platinum": 127}} ## The classes of another game's hero, for the one seen from behind.
const LINK_BACKGROUND: int = 6 ## `BACKGROUND_INDOORS_1`
const LINK_AI: int = 7
const LINK_RECORDS: Array[int] = [20, 21, 22, 23] ## Fought, won, lost and neither.
const LINK_OUTCOMES: Array[int] = [Gen4BattleIds.BATTLE_RESULT_WIN, Gen4BattleIds.BATTLE_RESULT_LOSE]

var results: Dictionary = {} ## Of the last battle.
var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func outcome() -> int:
	return int(results.get("outcome", Gen4BattleIds.BATTLE_RESULT_WIN))


func won() -> bool: ## `CheckPlayerWonEncounter`: anything but having to be carried away.
	return outcome() not in FAINTED


func own(more: Dictionary = {}) -> Dictionary: ## `FieldBattleDTO_Init`
	var state: Gen4State = _field.state
	var out: Dictionary = {
		"terrain": terrain(), "background": background(), "weather": _field.weather, "map_header": _field.map, "time": _field.clock.part(), "date": _field.clock.date(),
		"evolution_place": _field.features.evolution_place(), "met_bebe": state.flag(MET_BEBE), "status": DISTORTED if _field.features.distorted() else 0,
	}
	var mate: Gen4Object = _field.follower.body()
	if mate != null and not mate.hidden:
		out["afoot"] = {0: maxi(state.party.find(_field.follower.who_leads()), 0)}
	out.merge(more, true)
	return Gen4BattleSetup.player(_field.data, state, out)


func background() -> int:
	return WATER_BACKGROUND if _field.player.ride == Gen4FieldPlayer.Ride.SURF else int(_field.header.battle_bg)


func terrain() -> int: ## `FieldBattleDTO_SetTerrain...`: the square decides before the map does.
	var tile: int = _field.player.body.under
	if tile == Gen4FieldTiles.ICE:
		return 8
	if tile == Gen4FieldTiles.TALL_GRASS or tile == Gen4FieldTiles.VERY_TALL_GRASS:
		return 2
	if Gen4FieldTiles.sand(tile):
		return 1
	if Gen4FieldTiles.snow(tile):
		return 6
	if Gen4FieldTiles.mud(tile) or Gen4FieldTiles.grassy_mud(tile):
		return MARSH
	if tile == CAVE_FLOOR:
		return Gen4FieldChallenge.CAVE
	if _field.ground.tiles.surfable(tile):
		return Gen4FieldChallenge.WATER
	var behind: int = background()
	return GROUNDS[behind] if behind < GROUNDS.size() else GROUNDS[0]


## The battle itself. The map stays dark after a defeat, unless [param always_back]; [param between] is awaited before it is back.
func fight(setup: Dictionary, always_back: bool = false, between: Callable = Callable()) -> void:
	_field.crowd.set_paused(true)
	var shown: Vector2i = Gen4FieldChallenge.of(_field, setup)
	_field.put({"kind": "scene", "scene": Gen4AudioEngine.Scene.BATTLE, "id": shown.y})
	_field.music.playing = Gen4FieldMusic.NONE
	_field.ambience.forget()
	Gen4FieldDeeds.begun(_field.state, _field.family, setup)
	var heard: Variant = await _field.ask({"kind": "battle", "setup": setup, "effect": shown.x})
	results = heard if heard is Dictionary else {}
	_take_in(setup)
	if won() or always_back:
		if between.is_valid():
			await between.call()
		_field.loader.come_back()
		await _field.warps.fade(false)
	_field.crowd.set_paused(false)


func _take_in(setup: Dictionary) -> void: ## What the battle changed besides the party itself.
	var state: Gen4State = _field.state
	var had: int = state.money
	state.money = clampi(state.money + int(results.get("money", 0)) - int(results.get("money_lost", 0)), 0, Gen4State.MAX_MONEY)
	if _field.is_heartgold():
		_field.rings.save_up(state.money - had)
	for mon: Dictionary in results.get("seen", []):
		Gen4PokedexRecords.meet(_field.data, state, mon)
	var caught: Dictionary = results.get("caught", {})
	if not caught.is_empty() and int(setup.type) & Gen4BattleSetup.TYPE.pal_park == 0:
		caught.met_location = int(_field.header.label)
		_field.own(caught)
		if results.get("to_box", false):
			state.extra.get_or_add("storage", {})["current"] = int(state.keep(caught).get("box", state.open_box())) # `PCStorage_SetActiveBox`
		_field.rings.caught()
	for kind: StringName in BALLS:
		if int(setup.type) & Gen4BattleSetup.TYPE[kind] != 0:
			_field.memory[BALLS[kind]] = int(results.get("safari_balls", 0))
	if setup.has("partner"):
		for mon: Dictionary in state.party:
			Gen4Mon.heal(_field.data, mon)
	_field.journal.fought(setup, results)
	Gen4FieldDeeds.ended(_field.files, state, _field.family, setup, results)
	_tell(setup)


func _tell(setup: Dictionary) -> void: ## Of television, which hears of battles in the wild.
	var foe: Dictionary = setup["enemy"][0]
	if ON_TELEVISION.any(func(kind: StringName) -> bool: return int(setup.type) == Gen4BattleSetup.TYPE[kind]):
		Gen4TelevisionNews.fought(_field.state, _field.data, results, foe)
	elif int(setup.type) & Gen4BattleSetup.TYPE.safari != 0 and not results.get("caught", {}).is_empty():
		Gen4TelevisionNews.safari_caught(_field.state, _field.data, results["caught"])


func meet(mon: Dictionary, kind: StringName = &"wild", more: Dictionary = {}) -> void: ## Somebody out of the grass; whoever loses is carried off.
	var wild: Gen4FieldWild = _field.encounters.wild
	var setup: Dictionary = Gen4BattleSetup.wild(own(more.merged({"method": wild.method, "mod_tag": wild.tag} if kind == &"wild" else {"method": kind})), mon, kind)
	await fight(setup)
	await _after_wild(mon)


func meet_two(mons: Array, partner: int) -> void:
	await fight(Gen4BattleSetup.wild_with_partner(_field.data, own(), mons, partner))
	await _after_wild(mons[0])


func _after_wild(mon: Dictionary) -> void:
	if not won():
		await black_out()
		return
	var caught: bool = not results.get("caught", {}).is_empty()
	_field.roamers.after_battle(mon, outcome() == Gen4BattleIds.BATTLE_RESULT_WIN, caught)


## `Encounter_NewVsLink`: copies fight, so that nothing they go through is kept. [param type] adds to a linked battle's.
func link(foes: Array, mine: Array, teams: Array, type: int = 0, mate: Gen4Peer = null, beside: Array = []) -> void: ## Against one save or two of the player's, [param mate] at their side.
	var setup: Dictionary = own({"background": LINK_BACKGROUND, "terrain": GROUNDS[LINK_BACKGROUND]}).merged({"type": LINK | type, "player": mine.duplicate(true),
		"enemy": _healed(teams[0]), "trainer_a": 0, "trainers": {1: _as_trainer(foes[0]), 3: _as_trainer(foes[-1])}}, true)
	if mate != null:
		setup.trainers[2] = _as_trainer(mate).merged({"female": mate.state.gender != 0, "class": mate.state.gender + int((OTHER_PLAYERS.get(_field.family, {}) as Dictionary).get(Gen4Layout.family(mate.data.id), 0))}, true)
		setup.merge({"enemy_b": _healed(teams[1]), "partner": {"trainer": 0, "party": _healed(beside)}}, true)
	setup.erase("afoot")
	Gen4FieldRecords.add(_field.state, LINK_RECORDS[0])
	await fight(setup, true)
	Gen4FieldRecords.add(_field.state, LINK_RECORDS[linked() + 1])


func _healed(party: Array) -> Array: ## As the attendant sends everybody in.
	var out: Array = party.duplicate(true)
	for mon: Dictionary in out:
		Gen4Mon.heal(_field.data, mon)
	return out


func _as_trainer(peer: Gen4Peer) -> Dictionary:
	var look: int = Gen4ScriptNames.LOOK_CLASSES[Gen4ScriptNames.chosen_look(peer.state)]
	return {"class": look, "class_name": Gen4Records.texts(_field.data.id, _field.files, &"trainer_classes")[look], "name": peer.state.player_name, "ai_flags": LINK_AI, "items": []}


func linked() -> int: ## How a linked battle ended: 0 won, 1 lost, 2 neither.
	return LINK_OUTCOMES.find(outcome()) if outcome() in LINK_OUTCOMES else 2


func black_out() -> void: ## `FieldTask_BlackOutFromBattle`
	var places: Gen4FieldPlaces = _field.places
	var home: bool = int(places.memory.get("blackout", 1)) == 1
	for mon: Dictionary in _field.state.party:
		if int(mon.species) == GIRATINA:
			Gen4Mon.set_form(_field.data, mon, 0)
	places.remember("exit", places.blackout_outside())
	_field.state.set_flag(Gen4FieldFlags.PARTNER, false)
	_field.put({"kind": "fade_out_music", "frames": LAST_FADE, "volume": 0})
	await _field.wait(LAST_FADE)
	var news: Array = NEWS[_field.family]
	var text: String = Gen4Text.filled(_field.line(news[0], news[1] if home else news[2]), {0: _field.state.player_name})
	await _field.ask({"kind": "black_out", "text": text})
	_field.player.change(Gen4FieldPlayer.Ride.WALK)
	await _field.change_map(places.blackout())
	_field.crowd.set_paused(false)
	if _field.is_heartgold():
		_field.run_script(GOLD_SCRIPTS[0 if home else 1])
	else:
		_field.run_script(HOME_SCRIPT if home else CENTER_SCRIPT)
