class_name Gen3GameMenus
extends RefCounted # start_menu.c's callbacks: the page each choice opens and what its answer does to the field.

const STAT_POKEDEX: int = 41
const STAT_EVOLVED: int = 14
const SHEDINJA: int = 292
const LAUNCHER_ASK: String = "Would you like to\nquit this game?"
const RESET_ASK: String = "You pressed the RESET buttons.\nReset the game?"
const ITEM_PAGES: Dictionary = {&"town_map": &"region_map", &"mail": &"mail", &"pokeblock_case": &"pokeblock_case"} # Of the items that do nothing else.

var game: Gen3Game


func _init(session: Gen3Game) -> void:
	game = session


func start_menu(action: String) -> void:
	match action:
		"exit": game.field.host.unfreeze_field()
		"retire": game.field.host.use_script("safari_retire", 0)
		"save": save(func(_saved: bool) -> void: game.field.return_to_start_menu(false), func() -> void: game.field.host.unfreeze_field())
		"pokemon": party()
		"bag", "pyramid_bag": bag()
		"rest": save(func(_saved: bool) -> void: game.field.return_to_start_menu(false), _reset, {"ask": _pyramid_text(0), "before": game.field.host.battle_specials.tower.pause})
		"retire_frontier": game.push(game.open(&"save", {"backdrop": game.field.picture(), "question": _pyramid_text(1)}), _retire)
		Gen3FieldStartMenu.LAUNCHER: ask(LAUNCHER_ASK, func() -> void: game.left = true, game.field.return_to_start_menu.bind(false))
		"option": game.push(game.open(&"option"), _options_set)
		"pokedex":
			game.events.increment_stat(STAT_POKEDEX)
			game.push(game.open(&"pokedex"), _back)
		"player": game.push(game.open(&"trainer_card"), _back)
		"pokenav": game.push(game.open(&"pokenav", game.map_place()), _back)
		"mods": game.push(game.open(&"mods"), _back)
		"moves": game.push(game.open(&"mods", {"mode": &"moves"}), _item_move)
		_: _mod_row(StringName(action.trim_prefix(Gen3Mods.MOD_ROW)))


func ask(question: String, yes: Callable, no: Callable = Callable()) -> void: # YES or NO over the field as it stands.
	game.push(game.open(&"save", {"backdrop": game.field.picture(), "question": question}), func(answer: Dictionary) -> void:
		if answer.get("yes", false):
			yes.call()
		elif no.is_valid():
			no.call())


func _mod_row(kind: StringName) -> void: # `Gen2ModHost.MENU_START`'s entries, by what each opens.
	for entry: Dictionary in Gen2ModHost.instance().menu_entries(Gen2ModHost.MENU_START):
		if entry["kind"] != kind:
			continue
		match StringName(entry.get("action", &"")):
			Gen2ModHost.START_ACTION_OPEN_BILLS_PC: game.push(game.open(&"storage"), _back)
			Gen2ModHost.START_ACTION_OPEN_MOD_PAGE: game.push(game.open(&"mods", {"mode": &"page", "page": entry["page"]}), _back)
			Gen2ModHost.START_ACTION_OPEN_PC:
				game.field.host.unfreeze_field()
				game.field.host.use_script("pc")
			_:
				game.field.host.unfreeze_field()
				(entry["handler"] as Callable).call()
		return
	_back({})


func _item_move(answer: Dictionary) -> void: # The MOVES row: a field move an item stands for.
	var move: int = int(answer.get("move", 0))
	var refusal: String = game.actions.item_move_refusal(move) if move != 0 else ""
	var slot: int = Gen3FieldMoves.doer(game.data, game.events, move)
	if move == 0:
		_back({})
	elif refusal != "":
		game.field.come_back(game.actions.say.bind(refusal))
	elif move == Gen3FieldActions.FLY:
		_choose_flight(slot, _back.bind({}))
	else:
		game.field.come_back(game.actions.use_move.bind(slot, move))


func _pyramid_text(index: int) -> String:
	return Gen3FieldAssets.texts(game.data, "pyramid_asks")[index]


func _reset() -> void: # `SoftResetInBattlePyramid`.
	game.ended = true


func _retire(answer: Dictionary) -> void: # `BattlePyramidRetireCallback`.
	if answer.get("yes", false):
		game.field.host.unfreeze_field()
		game.field.host.use_script("pyramid_retire")
	else:
		game.field.return_to_start_menu(false)


func _back(_answer: Dictionary) -> void:
	game.field.return_to_start_menu()


func _options_set(answer: Dictionary) -> void:
	for key: String in answer:
		if game.events.options.has(key):
			game.events.options[key] = answer[key]
	game.apply_options()
	_back({})


func save(declined: Callable, done: Callable, more: Dictionary = {}) -> void: # The prompt over the field; [param declined] is given whether anything was saved.
	var events: Gen3EventData = game.events
	var badges: int = 0
	for index: int in 8:
		badges += int(events.flag_get(Gen3MapSpecials.FIRST_BADGE[game.field.host.input.engine] + index))
	var header: Dictionary = {"group": game.map()[0], "number": game.map()[1]}
	var info: Dictionary = {"player_name": events.player_name, "gender": events.gender, "location": game.map_name(header), "badges": badges,
		"dex_count": dex_count(), "play_time": events.play_time}
	game.push(game.open(&"save", {"backdrop": game.field.picture(), "save_info": info, "has_save": game.has_save}.merged(more)), func(answer: Dictionary) -> void:
		if bool(answer.get("saved", false)):
			done.call()
		else:
			declined.call(false))


func dex_count() -> int: # -1 before the Pokédex.
	if not game.events.flag_get(int(game.field.host.input.flags["pokedex"])):
		return -1
	return game.events.caught_count({} if game.national_dex() else Gen3Dex.regional(game.data))


func party() -> void:
	var host: Gen3ScriptHost = game.field.host
	game.push(game.open(&"party", {"field_move": game.actions.move_refusal, "heal_map": game.map_name(game.events.last_heal_location), "escape_map": game.map_name(host.warps.escape),
		"mailbox": func(mon: Dictionary) -> bool: return Gen3Mailbox.send(game.events, mon)}), _after_party)


func _after_party(answer: Dictionary) -> void:
	match String(answer.get("action", "")):
		"field_move":
			var slot: int = int(answer["party"])
			var move: int = int(answer["move"])
			if move == Gen3FieldActions.FLY:
				_choose_flight(slot)
			else:
				game.field.come_back(game.actions.use_move.bind(slot, move))
		"read_mail": game.push(game.open(&"mail", {"mon": game.events.party[int(answer["party"])]}), func(_read: Dictionary) -> void: party())
		_: _back({})


func _choose_flight(slot: int, otherwise: Callable = party) -> void:
	game.push(game.open(&"region_map", {"mode": &"fly"}.merged(game.map_place())), func(answer: Dictionary) -> void:
		if answer.get("action", "") != "fly":
			otherwise.call()
			return
		var target: Dictionary = Gen3Warp.heal_location(game.events.game, int(answer["heal_location"]))
		if target.is_empty():
			target = Gen3Warp.record(int(answer["map"][0]), int(answer["map"][1]), -1)
		game.field.come_back(game.actions.fly.bind(slot, target)))


func bag() -> void:
	var riding: bool = game.field.host.avatar.flags & Gen3FieldActions.RIDING != 0
	game.push(game.open(&"bag", {"item_check": game.actions.item_refusal, "biking": riding}), _after_bag)


func _after_bag(answer: Dictionary) -> void:
	var item: int = int(answer.get("item", 0))
	match String(answer.get("action", "")):
		"used": evolve(int(answer["party"]), int(answer["evolve"]), false, bag)
		"check_tag": game.push(game.open(&"berry_tag", {"item": item}), func(_seen: Dictionary) -> void: bag())
		"use_field": _use_from_bag(item)
		_: _back({})


func _use_from_bag(item: int) -> void: # What only shows a page comes back to the bag.
	var kind: StringName = Gen3ItemUse.kind(game.data, item)
	if kind == &"teachy_tv":
		Gen3GameLessons.new(game, false, bag).watch()
	elif ITEM_PAGES.has(kind):
		game.push(game.open(ITEM_PAGES[kind], {"item": item}.merged(game.map_place())), func(_seen: Dictionary) -> void: bag())
	else:
		game.field.come_back(func() -> void: _use(item))


func _use(item: int) -> void:
	if not game.actions.use_item(item):
		game.actions.say("dads_advice")


func registered(item: int) -> void: # `UseRegisteredKeyItemOnField`.
	var refusal: String = game.actions.item_refusal(item)
	var kind: StringName = Gen3ItemUse.kind(game.data, item)
	var back: Callable = game.field.come_back.bind(game.field.host.unfreeze_field)
	if not refusal.is_empty():
		game.actions.say(refusal)
	elif kind == &"teachy_tv":
		var lessons := Gen3GameLessons.new(game, true, back)
		game.field.fade_out(func() -> void: lessons.watch())
	elif ITEM_PAGES.has(kind):
		game.cover(ITEM_PAGES[kind], game.map_place(), func(_seen: Dictionary) -> void: back.call())
	else:
		_use(item)


func evolve(slot: int, species: int, can_stop: bool, then: Callable) -> void: # `BeginEvolutionScene` over a black picture.
	var party_now: Array[Dictionary] = game.events.party
	if species == 0 or slot >= party_now.size():
		then.call()
		return
	var mon: Dictionary = party_now[slot]
	var waiting: Callable = Gen3Game.kept(then)
	game.push(game.open(&"evolution", {"mon": mon, "species": species, "can_stop": can_stop, "party": party_now, "index": slot}), func(answer: Dictionary) -> void:
		if bool(answer.get("evolved", false)):
			game.events.increment_stat(STAT_EVOLVED)
			game.field.host.services.register(mon)
			if bool(answer.get("shedinja", false)):
				_leave_shell(mon)
		waiting.call())


func _leave_shell(mon: Dictionary) -> void: # `CreateShedinja`.
	if game.events.party.size() >= Gen3ScriptServices.PARTY_SIZE:
		return
	var shell: Dictionary = mon.duplicate(true)
	shell.merge({"species": SHEDINJA, "nickname": String(game.data.species(SHEDINJA).get("name", "")), "item": 0, "ribbons": {}, "status": 0, "mail": {}}, true)
	Gen3Mon.calculate_stats(game.data, shell)
	shell["hp"] = Gen3Mon.max_hp(shell)
	game.events.party.append(shell)
	game.field.host.services.register(shell)
