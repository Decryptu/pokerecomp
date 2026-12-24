class_name Gen3GameSpecials
extends RefCounted # What a script's `special` shows, and the variables its page leaves for the script to read.

const NOTHING_CHOSEN: int = 0xFF
const KANTO_NOTHING: int = 7 # `SLOT_CANCEL`, which FireRed's scripts read instead.
const NO_MOVE: int = 4
const VAR_ITEM: int = 0x800E
const FIRST_HOME: int = 1 # Of `HEAL_LOCATION_*`: the player's bedrooms, or Pallet Town.
const HALL_OF_FAME_TEAMS: int = 50
const STAT_HALL_OF_FAME: int = 10
const ROWS: Dictionary = {
	"ChoosePartyMon": &"_choose_mon", "ChooseMonForMoveRelearner": &"_choose_mon", "ChooseSendDaycareMon": &"_choose_mon",
	"ChooseMonForMoveTutor": &"_tutor", "TeachMoveRelearnerMove": &"_relearn", "DisplayMoveTutorMenu": &"_relearn",
	"SelectMoveDeleterMove": &"_choose_move", "SelectMove": &"_choose_move", "MoveDeleterChooseMoveToForget": &"_choose_move",
	"ChangePokemonNickname": &"_nickname", "ChangeBoxPokemonNickname": &"_nickname_boxed", "ShowDiploma": &"_diploma", "Special_ShowDiploma": &"_diploma",
	 "Bag_ChooseBerry": &"_choose_berry", "Berry_FadeAndGoToBerryBagMenu": &"_choose_berry",
	"ChooseStarter": &"_starter", "EggHatch": &"_hatch", "DoInGameTradeScene": &"_trade", "GameClear": &"_game_clear", "DoCredits": &"_credits",
	"AccessHallOfFamePC": &"_records", "HallOfFamePCBeginFade": &"_records", "ShowPokemonStorageSystemPC": &"_storage",
	"PlayerPC": &"_player_pc", "BedroomPC": &"_player_pc", "FieldShowRegionMap": &"_region_map", "ShowTownMap": &"_region_map",
	"StartWallClock": &"_set_clock", "Special_ViewWallClock": &"_view_clock", "SaveGame": &"_save", "ShowMapNamePopup": &"_map_name",
	"ChooseHalfPartyForBattle": &"_choose_half", "ShowEasyChatScreen": &"_easy_chat", "OpenPokenavForTutorial": &"_pokenav_lesson",
	"Script_DoRayquazaScene": &"_rayquaza", "ChooseBattleTowerPlayerParty": &"_choose_three", "ChoosePartyForBattleFrontier": &"_choose_for_frontier", "BattleTower_SoftReset": &"_reset",
	"ChooseItemsToTossFromPyramidBag": &"_toss_battle_items", "BattlePyramidChooseMonHeldItems": &"_free_hands",
	"DoBattleFactorySelectScreen": &"_rent", "DoBattleFactorySwapScreen": &"_swap_rentals", "ShowDomeTourneyTree": &"_tourney", "ShowDomeOpponentInfo": &"_tourney",
	"OpenPokeblockCaseOnFeeder": &"_fill_feeder", "DoBerryBlending": &"_blend", "DoWaldaNamingScreen": &"_ask_phrase", "PlayRoulette": &"_roulette",
	"ShowBattleRecords": &"_battle_records", "ShowTrainerHillRecords": &"_battle_records", "Script_FavorLadyOpenBagMenu": &"_offer_gift", "Script_QuizLadyOpenBagMenu": &"_set_prize",
	"ShowSecretBaseDecorationMenu": &"_decorate", "TraderShowDecorationMenu": &"_give_decoration", "PlayBardSong": &"_sing", "ApprenticeOpenBagMenu": &"_advise_item", "QuizLadyShowQuizQuestion": &"_quiz_question", "OpenPokeblockCaseForContestLady": &"_offer_block",
	"CableCar": &"_cable_car", "DoSeagallopFerryScene": &"_ferry",
}

var game: Gen3Game
var events: Gen3EventData
var _name: String


func _init(session: Gen3Game) -> void:
	game = session
	events = session.events


func run(row: Dictionary) -> void:
	_name = row["name"]
	if ROWS.has(_name):
		call(ROWS[_name], row)
		return
	game.problems.append(row)
	events.var_set(Gen3ScriptServices.VAR_RESULT, 0)
	game.field.host.resume()


func _cover(page: StringName, options: Dictionary, then: Callable = Callable()) -> void: # [param then] reads the answer before the script goes on.
	game.cover(page, options, func(answer: Dictionary) -> void:
		if then.is_valid():
			then.call(answer)
		game.back_to_script())


func _travel(page: StringName, options: Dictionary) -> void: # `WarpIntoMap` at the end of a ride, with nothing seen of the map left behind.
	game.cover(page, options, func(_answer: Dictionary) -> void:
		game.field.enter(game.field.host.warps.destination)
		game.field.warp.arrive()
		game.music.play_map())


func _over(page: StringName, options: Dictionary, then: Callable = Callable()) -> void: # A page drawn over the lit field, whose message box it takes; [param then] takes the place of the script's going on.
	game.field.message.hide()
	var shown: Gen3Screen = game.open(page, options.merged({"backdrop": game.field.picture()}))
	if shown == null:
		game.problems.append({"kind": "missing_page", "page": page})
	game.push(shown, then if then.is_valid() else func(_answer: Dictionary) -> void: game.field.host.resume())


func _choose_mon(_row: Dictionary) -> void:
	_cover(&"party", {"mode": "choose"}, func(answer: Dictionary) -> void:
		var nothing: int = KANTO_NOTHING if game.field.host.avatar.frlg else NOTHING_CHOSEN
		var slot: int = int(answer["party"]) if answer.get("action", "") == "chosen" else nothing
		events.var_set(Gen3ScriptHost.VAR_0X8004, slot)
		if _name == "ChooseMonForMoveRelearner" and slot < events.party.size():
			events.var_set(Gen3ScriptHost.VAR_0X8005, Gen3Mon.relearner_moves(game.data, events.party[slot]).size()))


func _choose_half(_row: Dictionary) -> void: # One to three that can fight, twins and all.
	_cover(&"party", {"mode": "choose_many", "unique": false, "filter": func(mon: Dictionary) -> bool: return int(mon["hp"]) != 0}, func(answer: Dictionary) -> void:
		events.chosen_party.assign(answer.get("party", []) if answer.get("action", "") == "chosen_many" else [])
		events.var_set(Gen3ScriptServices.VAR_RESULT, int(not events.chosen_party.is_empty())))


func _choose_three(_row: Dictionary) -> void: # `SetBattleTowerPlayerParty`: the three left are the party the script goes on with.
	var level: int = int(Gen3BattleTower.of(events)["level"])
	_cover(&"party", {"mode": "choose_many", "min": Gen3BattleTower.PARTY, "filter": Gen3BattleTower.admits.bind(game.data, level)}, func(answer: Dictionary) -> void:
		events.chosen_party.assign(answer.get("party", []) if answer.get("action", "") == "chosen_many" else [])
		events.party.assign(events.saved_party.duplicate(true) if events.chosen_party.is_empty() else events.chosen_party.map(func(index: int) -> Dictionary: return events.party[index]))
		events.var_set(Gen3ScriptServices.VAR_RESULT, int(not events.chosen_party.is_empty())))


func _choose_for_frontier(_row: Dictionary) -> void: # As many as the script says, who only later become the party.
	var count: int = events.var_get(Gen3ScriptHost.VAR_0X8005)
	_cover(&"party", {"mode": "choose_many", "min": count, "max": count, "filter": Gen3Facility.admits.bind(game.data, events.var_get(Gen3ScriptHost.VAR_0X8004))}, func(answer: Dictionary) -> void:
		events.chosen_party.assign(answer.get("party", []) if answer.get("action", "") == "chosen_many" else [])
		events.var_set(Gen3ScriptServices.VAR_RESULT, int(not events.chosen_party.is_empty())))


func _toss_battle_items(_row: Dictionary) -> void:
	_cover(&"bag", {"mode": "toss"}, _drop_line)


func _free_hands(_row: Dictionary) -> void:
	_cover(&"party", {"mode": "held_items"}, _drop_line)


func _drop_line(_answer: Dictionary) -> void:
	game.field.message.hide()
	game.field.host.finish_message()


func _rent(row: Dictionary) -> void:
	var factory: Gen3FrontierFactory = game.field.host.battle_specials.tower
	_cover(&"rental_select", {"mons": row["mons"]}, func(answer: Dictionary) -> void: factory.rent(row["mons"], answer["chosen"]))


func _swap_rentals(row: Dictionary) -> void: # The result is whether the player kept their own three.
	var factory: Gen3FrontierFactory = game.field.host.battle_specials.tower
	_cover(&"rental_swap", {"party": row["party"], "foes": row["foes"]}, func(answer: Dictionary) -> void:
		if not answer.is_empty():
			factory.swap(int(answer["given"]), int(answer["taken"]))
		events.var_set(Gen3ScriptServices.VAR_RESULT, int(answer.is_empty())))


func _tourney(row: Dictionary) -> void:
	_cover(&"dome_card" if row.has("rank") else &"dome_tree", row)


func _reset(_row: Dictionary) -> void: # `DoSoftReset`: the title screen, from where CONTINUE takes up what was saved.
	game.ended = true


func _tutor(_row: Dictionary) -> void:
	var tutor: int = events.var_get(Gen3ScriptHost.VAR_0X8005)
	var options: Dictionary = {"mode": "use_item", "tutor": tutor}
	if tutor >= Gen3Mon.STARTER_TUTORS[0][2] and game.field.host.avatar.frlg:
		options["index"] = events.var_get(0x8007)
	_cover(&"party", options, func(answer: Dictionary) -> void: events.var_set(Gen3ScriptServices.VAR_RESULT, int(answer.get("action", "") == "used")))


func _relearn(_row: Dictionary) -> void:
	_cover(&"relearner", {"party": events.var_get(Gen3ScriptHost.VAR_0X8004)}, func(answer: Dictionary) -> void:
		events.var_set(Gen3ScriptHost.VAR_0X8004, int(bool(answer.get("learned", false)))))


func _choose_move(_row: Dictionary) -> void:
	_cover(&"summary", {"mode": "select_move", "index": events.var_get(Gen3ScriptHost.VAR_0X8004)}, func(answer: Dictionary) -> void:
		events.var_set(Gen3ScriptHost.VAR_0X8005, int(answer["index"]) if answer.get("action", "") == "move" else NO_MOVE))


func _diploma(_row: Dictionary) -> void:
	_cover(&"diploma", {})


func _nickname_boxed(_row: Dictionary) -> void: # The one a gift just sent to the PC, by `gSpecialVar_MonBoxId` and `_MonBoxPos`.
	var place: Dictionary = events.storage.sent if events.storage != null else {}
	if place.is_empty() or events.storage.at(place["box"], place["slot"]).is_empty():
		game.field.host.resume()
		return
	_name_mon(events.storage.at(place["box"], place["slot"]))


func _nickname(_row: Dictionary) -> void:
	_name_mon(events.party[clampi(events.var_get(Gen3ScriptHost.VAR_0X8004), 0, events.party.size() - 1)])


func _name_mon(mon: Dictionary) -> void:
	var strings: Array = game.field.host.services.strings
	strings[1] = mon["nickname"]
	strings[2] = mon["nickname"]
	_cover(&"naming", {"kind": "pokemon", "mon": mon}, func(answer: Dictionary) -> void:
		if not String(answer.get("name", "")).is_empty():
			mon["nickname"] = answer["name"]
		strings[1] = mon["nickname"])


func _ask_phrase(_row: Dictionary) -> void:
	_cover(&"naming", {"kind": "walda", "initial": Gen3Walda.of(events)["phrase"]}, func(answer: Dictionary) -> void:
		var silence: PackedByteArray = game.data.gen3_assets(&"naming").bytes("walda_silence")
		events.var_set(Gen3ScriptHost.VAR_0X8004, Gen3Walda.hear(events, answer["name"], Gen3Text.decode_fixed(events.game, silence, 0, silence.size())))
		game.field.host.services.strings[0] = Gen3Walda.of(events)["phrase"])


func _choose_berry(_row: Dictionary) -> void:
	_cover(&"bag", {"mode": "berry_tree"}, func(answer: Dictionary) -> void:
		events.var_set(VAR_ITEM, int(answer["item"]) if answer.get("action", "") == "chosen" else 0))


func _fill_feeder(_row: Dictionary) -> void: # `PokeblockAction_UseOnPokeblockFeeder`.
	_cover(&"pokeblock_case", {"mode": "feeder"}, func(answer: Dictionary) -> void:
		if answer.has("block"):
			var player: Gen3ObjectEvents.ObjectEvent = game.field.host.avatar.object()
			events.feeders.activate(game.map()[1], player.current + Gen3FieldCamera.DIRECTIONS[player.facing], answer["block"])
			game.field.host.services.strings[0] = answer["name"]
		events.var_set(Gen3ScriptServices.VAR_RESULT, int(answer.get("slot", 0xFFFF))))


func _offer_block(_row: Dictionary) -> void: # `PokeblockAction_GiveToContestLady`.
	_cover(&"pokeblock_case", {"mode": "lady"}, func(answer: Dictionary) -> void:
		if answer.has("block"):
			events.var_set(Gen3ScriptHost.VAR_0X8004, int(game.field.host.lilycove_lady.take_block(answer["block"])))
		events.var_set(Gen3ScriptServices.VAR_RESULT, int(answer.get("slot", 0xFFFF))))


func _pick_in_bag(mode: String, then: Callable) -> void:
	_cover(&"bag", {"mode": mode}, func(answer: Dictionary) -> void:
		var chosen: bool = answer.get("action", "") == "chosen"
		events.var_set(Gen3ScriptServices.VAR_RESULT, int(chosen))
		if chosen:
			events.var_set(VAR_ITEM, int(answer["item"]))
			then.call(int(answer["item"])))


func _offer_gift(_row: Dictionary) -> void:
	_pick_in_bag("favor", func(item: int) -> void: events.bag.remove(item, 1))


func _advise_item(_row: Dictionary) -> void: # `ApprenticeOpenBagMenu`.
	events.var_set(0x8005, 0)
	_pick_in_bag("apprentice", func(item: int) -> void: events.var_set(0x8005, item))


func _set_prize(_row: Dictionary) -> void: # Which stays in the bag until the quiz is written.
	_pick_in_bag("quiz", func(_item: int) -> void: pass)


func _quiz_question(row: Dictionary) -> void:
	events.lilycove_lady["reply"] = Gen3EasyChat.NO_WORD
	_open_phrase(row, Gen3EasyChatScreen.Kind.QUIZ_QUESTION)


func _sing(row: Dictionary) -> void:
	var song := Gen3BardSong.new(game.field, row["words"], Gen3EasyChat.new(game.data, events))
	game.field.scene = func(requests: Array) -> bool: return song.step(requests)


func _blend(_row: Dictionary) -> void:
	_cover(&"berry_blender", {"opponents": events.var_get(Gen3ScriptHost.VAR_0X8004)})


func _starter(_row: Dictionary) -> void: # `CB2_ChooseStarter`, and the battle with no field between.
	game.cover(&"starter", {}, func(answer: Dictionary) -> void:
		game.take(game.field.host.choose_starter(int(answer.get("index", 0)))))


func _hatch(row: Dictionary) -> void:
	_cover(&"egg_hatch", {"mon": row["mon"]})


func _trade(row: Dictionary) -> void:
	_cover(&"trade", {"sent": row["sent"], "received": row["received"]})


func _game_clear(row: Dictionary) -> void: # `CB2_DoHallOfFameScreen`, the credits, then the title.
	var home: int = FIRST_HOME + (0 if game.field.host.avatar.frlg else events.gender)
	events.continue_warp = Gen3Warp.heal_location(events.game, home)
	events.increment_stat(STAT_HALL_OF_FAME)
	if bool(row["first"]):
		events.hall_of_fame.clear()
	events.hall_of_fame.append(Gen3HallOfFameScreen.record(events.party))
	if events.hall_of_fame.size() > HALL_OF_FAME_TEAMS:
		events.hall_of_fame.pop_front()
	game.cover(&"hall_of_fame", {"party": events.party, "player_name": events.player_name, "trainer_id": events.trainer_id, "play_time": events.play_time},
		func(_answer: Dictionary) -> void: _credits({}))


func _credits(_row: Dictionary) -> void:
	var known: Dictionary = {"caught": events.dex_caught.keys(), "starter": game.field.host.party_specials.starter_species(), "seen": int(events.stats.get(STAT_HALL_OF_FAME, 0)) > 1,
		"backdrop": game.field.picture()}
	game.push(game.open(&"credits", known), func(_answer: Dictionary) -> void: game.ended = true)


func _records(_row: Dictionary) -> void:
	_cover(&"hall_of_fame_records", {"teams": events.hall_of_fame, "entries": int(events.stats.get(STAT_HALL_OF_FAME, 0))})


func _battle_records(_row: Dictionary) -> void:
	_cover(&"battle_records", {"tower": events.var_get(Gen3ScriptHost.VAR_0X8004) != 0})


func _storage(_row: Dictionary) -> void:
	_over(&"storage", {})


func _player_pc(_row: Dictionary) -> void:
	_over(&"player_pc", {"bedroom": _name == "BedroomPC"})


func _decorate(_row: Dictionary) -> void: # The base's PC, which asks again afterwards.
	_over(&"decoration", {}, func(_answer: Dictionary) -> void:
		game.field.host.start(game.data.world_native_script_offset("secret_base_pc_again")))


func _give_decoration(_row: Dictionary) -> void: # One for the trader, 0 for none, or 0xFFFF for one that is out.
	_over(&"decoration", {"trade": true}, func(answer: Dictionary) -> void:
		var id: int = int(answer["decoration"])
		events.var_set(Gen3MauvilleMan.VAR_GIVEN, id)
		for row: Array in [[1, id], [2, events.var_get(Gen3MauvilleMan.VAR_WANTED)]]:
			game.field.host.services.strings[row[0]] = String(Gen3FieldAssets.decoration(game.data, row[1]).get("name", ""))
		game.field.host.resume())


func _roulette(_row: Dictionary) -> void: # `PlayRoulette`.
	var windows: Gen3FieldWindows = game.field.windows
	var corner: int = int(game.field.host.input.engine == &"emerald")
	windows.command({"kind": "showcoinsbox", "operands": [corner, corner]})
	_over(&"roulette_offer", {}, func(answer: Dictionary) -> void:
		windows.command({"kind": "hidecoinsbox"})
		if bool(answer.get("plays", false)):
			_cover(&"roulette", {})
		else:
			game.field.host.resume())


func _region_map(_row: Dictionary) -> void:
	_cover(&"region_map", game.map_place())


func _set_clock(_row: Dictionary) -> void:
	_cover(&"clock", {"mode": "set"}, func(answer: Dictionary) -> void: Gen3Clock.set_local(events, int(answer.get("hours", 10)), int(answer.get("minutes", 0))))


func _view_clock(_row: Dictionary) -> void:
	_cover(&"clock", {"mode": "view", "time": func() -> Dictionary: return Gen3Clock.local(events)})


func _save(_row: Dictionary) -> void:
	var answer := func(saved: bool) -> void:
		events.var_set(Gen3ScriptServices.VAR_RESULT, int(saved))
		game.field.host.resume()
	Gen3GameMenus.new(game).save(answer, answer.bind(true))


func _pokenav_lesson(_row: Dictionary) -> void:
	_cover(&"pokenav", game.map_place().merged({"lesson": {"called": false}}))


func _rayquaza(_row: Dictionary) -> void:
	_cover(&"rayquaza_scene", {"full": events.var_get(Gen3ScriptHost.VAR_0X8004) != 0})


func _cable_car(_row: Dictionary) -> void:
	_travel(&"cable_car", {"down": events.var_get(Gen3ScriptHost.VAR_0X8004) != 0})


func _ferry(_row: Dictionary) -> void:
	var harbour: int = events.var_get(0x8006)
	game.field.host.warps.destination = Gen3SeagallopScreen.destination(harbour)
	_travel(&"seagallop", {"from": events.var_get(Gen3ScriptHost.VAR_0X8004), "to": harbour, "music_playing": game.field.hears.bind(&"map_music")})


func _map_name(_row: Dictionary) -> void:
	game.popup.show(game.map(), game.field.host.battle_specials.tower.map_name())
	game.field.host.resume()


func _easy_chat(row: Dictionary) -> void:
	_open_phrase(row, events.var_get(Gen3ScriptHost.VAR_0X8004))


func _open_phrase(row: Dictionary, kind: int) -> void:
	var phrases := Gen3EasyChatPhrases.new(game.data, events, game.field.host.lilycove_lady)
	if phrases.opens(kind):
		_cover(&"easy_chat", phrases.options(kind), func(answer: Dictionary) -> void: phrases.keep(kind, answer, game.field.host.services.strings))
		return
	game.problems.append(row)
	events.var_set(Gen3ScriptServices.VAR_RESULT, 0)
	game.field.host.resume()
