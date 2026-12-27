class_name Gen3GameBattles
extends RefCounted # battle_setup.c around a battle: its song, the transition, the battle itself, then what its end does to the field.

const STAT_BATTLES: int = 7
const STAT_WILD: int = 8
const STAT_TRAINER: int = 9
const UNCOUNTED: Array[String] = ["old_man", "wally", Gen3BattleSpecials.STEVEN, Gen3BattleSpecials.TOWER] # In no statistic.
const Outcome = Gen3TrainerBattle.Outcome
const OFF_AIR: int = Gen3Battle.Type.SAFARI | Gen3Battle.Type.FIRST_BATTLE | Gen3Battle.Type.WALLY_TUTORIAL # No news comes of these, nor of a facility's.

var game: Gen3Game
var _setup: Dictionary = {}
var _request: Dictionary = {}


func _init(session: Gen3Game) -> void:
	game = session


func begin(request: Dictionary) -> void:
	_request = request
	var maker := Gen3BattleSetup.new(game.field)
	_setup = maker.build(request)
	_setup["safari_balls"] = game.field.host.input.safari_balls
	if (_setup["kind"] == "trainer" or request.has("scripted")) and String(request.get("style", "")) not in UNCOUNTED:
		game.events.increment_stat(STAT_BATTLES)
		game.events.increment_stat(STAT_TRAINER if _setup["kind"] == "trainer" else STAT_WILD)
	_stir_leaders()
	game.music.take({"kind": "battle_song", "id": _setup["music"]})
	var taken: Gen3TakeoverPage = Gen3TakeoverPage.of(game.data, _setup) if String(request.get("style", "")) not in UNCOUNTED else null
	if taken != null:
		game.push(taken, _over)
		return
	var camera: Gen3FieldCamera = game.field.host.objects.camera
	var shown: Image = game.glance()
	var ground: Image = shown if shown != null else game.field.vram.draw_screen(camera.grid, camera.screen_origin(), Gen3FieldScreen.SIZE)
	game.push(game.open(&"transition", {"picture": shown if shown != null else game.field.picture(), "ground": ground, "transition": _setup["transition"]}), _meet_partner if _setup.has("partner") else _fight)


func _stir_leaders() -> void: # `TryUpdateGymLeaderRematchFromWild` and its trainer twin.
	var trainer: bool = _setup["kind"] == "trainer"
	if int(game.events.stats.get(STAT_TRAINER if trainer else STAT_WILD, 0)) % (20 if trainer else 60) == 0:
		game.field.host.rematches.update_leaders()


func _meet_partner(_answer: Dictionary) -> void: # `CB2_PreInitIngamePlayerPartnerBattle`.
	game.push(game.open(&"party", {"mode": "showcase", "team": Gen3Battle.halves(_setup["player"], _setup["partner"]["party"])}), _fight)


func _fight(_answer: Dictionary) -> void:
	var battle: Gen3Screen = game.open(&"battle", _setup)
	if battle == null:
		game.problems.append({"kind": "missing_page", "page": &"battle"})
	Gen2ModHost.instance().set_battle_messages_open(battle != null)
	game.push(battle, _over)


func _over(answer: Dictionary) -> void:
	var outcome: int = int(answer.get("outcome", Outcome.WON))
	var results: Dictionary = answer.get("results", {})
	Gen2ModHost.instance().set_battle_messages_open(false)
	var ended: Dictionary = Gen3BattleMods.ended(_setup, outcome, StringName(_request.get("mod_tag", &"")))
	Gen2ModHost.publish(Gen2ModHost.CHANNEL_BATTLE, ended)
	game.mods.fought(_request, ended)
	game.field.vram.palette.faded.fill(0)
	_settle_roamer(outcome)
	_register(results)
	game.events.battle_results = results.merged({"flags": _setup["flags"]})
	if int(_setup["flags"]) & OFF_AIR == 0 and not _request.has("opponent"):
		Gen3Television.new(game.data, game.events).after_battle()
	if results.has("safari_balls"):
		game.field.host.input.safari_balls = int(results["safari_balls"])
	var grown: Array = results.get("evolutions", []) if outcome in [Outcome.WON, Outcome.CAUGHT] else []
	_evolve(grown, _return.bind(outcome))


func _register(results: Dictionary) -> void: # The Pokédex's news of the battle, and the statistics'.
	for stat: int in results.get("counted", []):
		game.events.increment_stat(stat)
	var seen: Dictionary = results.get("seen", {})
	for species: int in seen:
		game.events.set_seen(species, seen[species])
	var caught: Dictionary = results.get("caught", {})
	if not caught.is_empty():
		game.events.set_caught(int(caught["species"]), int(caught["personality"]))


func _settle_roamer(outcome: int) -> void:
	if _request.has("roamer"):
		Gen3Roamer.finish(game.data, game.events, _setup["enemy"][0], outcome in [Outcome.WON, Outcome.CAUGHT])


func _evolve(slots: Array, then: Callable) -> void: # `TryEvolvePokemon`, one after another.
	if slots.is_empty():
		then.call()
		return
	var slot: int = int(slots[0])
	var species: int = Gen3Mon.level_evolution(game.data, game.events.party[slot], Gen3Clock.is_day(game.events)) if slot < game.events.party.size() else 0
	Gen3GameMenus.new(game).evolve(slot, species, true, _evolve.bind(slots.slice(1), then))


func _return(outcome: int) -> void:
	var host: Gen3ScriptHost = game.field.host
	var trainer: bool = _request["kind"] == "trainer_battle"
	var rows: Array = host.finish_battle(outcome) if trainer and not _request.has("mod_tag") else host.finish_wild_battle(outcome)
	if not rows.is_empty():
		for row: Dictionary in rows:
			game.take(row)
		return
	if not trainer and _setup["flags"] & Gen3BattleSetup.SAFARI != 0 and host.input.safari_balls == 0 and _leave_safari(outcome):
		return
	game.field.come_back()
	game.music.play_map()


func _leave_safari(outcome: int) -> bool: # `CB2_EndSafariBattle` with no balls left.
	var host: Gen3ScriptHost = game.field.host
	if outcome == Outcome.CAUGHT:
		game.field.come_back(func() -> void: host.use_script("safari_out_of_balls", 0))
		game.music.play_map()
		return true
	if outcome != Outcome.NO_SAFARI_BALLS:
		return false
	host.run_native("safari_out_mid_battle")
	game.field.load_warp()
	game.field.warp.arrive()
	game.music.play_map()
	return true
