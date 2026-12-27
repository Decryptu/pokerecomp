class_name Gen4FieldMenus
extends RefCounted

## The START menu over [Gen4FieldPage] and the pages it opens (`start_menu.c`), Sinnoh's here and
## HeartGold's in [Gen4HeartGoldStartMenuFlow]. What the player wants of the field in the end is the
## answer the field waits for: `{script}`, `{item}`, `{move, slot}` or null.

const SAVE_SCRIPT: int = 2005 ## Of the common scripts; the other when the slot already holds a game that is not this one.
const PC_SCRIPT: int = 2018 ## `CommonScript_PC`
const AMITY_SQUARE: int = 253 ## A map, where one walks with a single Pokémon.
const RETIRE_SCRIPTS: Dictionary = {true: 8821, false: 4} ## In the Safari Zone, and in Pal Park.
const SETTLE: int = 2 ## Steps the field takes to start a script it was answered with.

var _page_ref: WeakRef
var _menu: Gen4StartMenu
var _from: StringName = &"" ## Where the cursor stood.
var _asking := Callable() ## Given whether YES was chosen.
var _asked: bool = false ## The question is said, and YES and NO are up.
var _saving: int = -1
var _dex: Dictionary = {} ## Where the Pokédex was left.


static func for_game(page: Gen4FieldPage) -> Gen4FieldMenus:
	return Gen4HeartGoldStartMenuFlow.new(page) if page.field.is_heartgold() else Gen4FieldMenus.new(page)


func _init(page: Gen4FieldPage) -> void:
	_page_ref = weakref(page)


func _page() -> Gen4FieldPage:
	return _page_ref.get_ref()


func open() -> bool:
	return _menu != null or _asking.is_valid()


func show() -> void:
	var page: Gen4FieldPage = _page()
	_menu = Gen4SinnohStartMenu.new(page, page.state, _actions(), _from, _more())
	var safari: bool = page.state.flag(Gen4FieldFlags.SAFARI)
	if safari or page.state.flag(Gen4FieldFlags.PAL_PARK):
		_menu.note(page, not safari, int(page.field.memory.get("safari_balls" if safari else "park_balls", 0)))


func _actions() -> Array[StringName]: ## `StartMenu_GetNormalHiddenOptions` and its like.
	var page: Gen4FieldPage = _page()
	var out: Array[StringName] = []
	var safari: bool = page.state.flag(Gen4FieldFlags.SAFARI)
	var park: bool = page.state.flag(Gen4FieldFlags.PAL_PARK)
	var square: bool = page.field.map == AMITY_SQUARE
	var club: bool = page.field.features.is_in(&"club")
	if Gen4PokedexRecords.is_obtained(page.state) and not club:
		out.append(&"pokedex")
	if not page.state.party.is_empty() and not square:
		out.append(&"pokemon")
	if page.state.flag(Gen4FieldFlags.BAG) and not park and not square:
		out.append(&"bag")
	out.append(&"trainer")
	if safari or park:
		out.append(&"retire")
	elif not club and not page.field.features.is_in(&"union"):
		out.append(&"save")
	out.append_array([&"options", &"exit"] as Array[StringName])
	return out


func _more() -> Array:
	return Gen4Mods.start_rows(_page().field) + [{"action": Gen4StartMenu.LAUNCHER, "label": Gen4StartMenu.LAUNCHER_LABEL}]


func step(pad: Gen4Pad) -> void:
	if _asking.is_valid():
		_hear_answer()
		return
	var wish: StringName = _menu.step(pad)
	if _menu.heard != null:
		_page().sound(_menu.heard)
	if wish == &"":
		return
	_from = _menu.action()
	_act(wish)


func _act(wish: StringName) -> void:
	match wish:
		Gen4StartMenu.CLOSE: _end()
		Gen4StartMenu.LAUNCHER: ask(Gen3GameMenus.LAUNCHER_ASK, _quit)
		&"save": _save()
		&"retire": _end({"script": _script(&"retire")})
		_:
			if not _mod_acts(wish):
				_page().fade(0, Gen4Page.DARK, 6, 1, _open.bind(wish))


func _script(what: StringName) -> int: ## Of the common ones.
	match what:
		&"save": return SAVE_SCRIPT
		&"pc": return PC_SCRIPT
	return RETIRE_SCRIPTS[_page().state.flag(Gen4FieldFlags.SAFARI)]


func _mod_acts(wish: StringName) -> bool: ## A mod's own row that opens no page.
	var entry: Dictionary = _mod_entry(wish)
	if entry.is_empty() or entry.get("action", &"") in [Gen2ModHost.START_ACTION_OPEN_BILLS_PC, Gen2ModHost.START_ACTION_OPEN_MOD_PAGE]:
		return false
	if entry.get("action", &"") == Gen2ModHost.START_ACTION_OPEN_PC:
		_end({"script": _script(&"pc")})
	else:
		_end()
		(entry["handler"] as Callable).call()
	return true


func _mod_entry(action: StringName) -> Dictionary:
	for row: Dictionary in Gen4Mods.start_rows(_page().field):
		if row["action"] == action:
			return row.get("entry", {})
	return {}


func _end(wish: Variant = null) -> void:
	_drop()
	_page().answer(wish)


func _drop() -> void:
	if _menu != null:
		_menu.close()
	_menu = null


func close() -> void:
	_drop()
	_asking = Callable()


## Asks over the field as it stands, whose player waits; [param told] is given whether the answer was YES.
func ask(question: String, told: Callable) -> void:
	_drop()
	_page().talk.say(question)
	_asked = false
	_asking = told


func questions() -> bool: ## A question of the menu's own is up, and its window hears the buttons.
	return _asking.is_valid()


func _hear_answer() -> void:
	var talk: Gen4Talk = _page().talk
	if talk.printing():
		return
	if not _asked:
		_asked = true
		talk.yes_no()
	if talk.answer == Gen4List.NOTHING:
		return
	var told: Callable = _asking
	_asking = Callable()
	var yes: bool = talk.answer == 1
	talk.close_box()
	told.call(yes)


func _quit(yes: bool) -> void:
	if yes:
		_page().session().left = true
	else:
		show()


func _save() -> void: ## `StartMenu_Save`: the scripts ask, and the menu is back when nothing was saved.
	_saving = SETTLE
	_page().saved = false
	_end({"script": _script(&"save")})


func after_field() -> void: ## Once the field has taken its step.
	if _saving > 0:
		_saving -= 1
	elif _saving == 0 and _page().field.idle():
		_saving = -1
		if not _page().saved:
			_page().field.open_menu()


func _open(action: StringName) -> void: ## Behind the dark.
	var page: Gen4FieldPage = _page()
	_drop()
	match action:
		&"pokedex": page.open(page.screens.pokedex(_dex), func(left: Dictionary) -> void:
			_dex = left
			_back({}))
		&"pokemon": _party({})
		&"bag": _bag({})
		&"trainer": page.open(Gen4TrainerCasePage.for_game(page.data, page.state), _back)
		&"pokegear": page.open(page.screens.pokegear(), _back)
		&"options": page.open(Gen4OptionsPage.for_game(page.data, page.state.options), _options)
		&"mods": page.open(Gen4ModsPage.new(page.data), _back)
		&"moves": page.open(Gen4ModsPage.new(page.data, &"", page.field.moves.offers()), _after_moves)
		_:
			var entry: Dictionary = _mod_entry(action)
			page.open(Gen4ModsPage.new(page.data, StringName(entry["page"])) if entry.has("page") else null, _back)


func _back(_answer: Dictionary) -> void:
	_page().field.loader.come_back()
	show()
	_page().fade(Gen4Page.DARK, 0)


func _options(answer: Dictionary) -> void:
	_page().state.options.merge(answer, true)
	_page().options_changed()
	_back({})


func _to_field(wish: Dictionary) -> void: ## The map first, then what was asked of it.
	_page().field.loader.come_back()
	_page().fade(Gen4Page.DARK, 0, 6, 1, _page().answer.bind(wish))


func party_how() -> Dictionary: ## What a party page has to know of the field.
	var field: Gen4Field = _page().field
	return {
		"field_move": field.moves.refusal, "location": int(field.header["label"]), "day": not field.clock.night(), "hour": field.clock.hour(),
		"evolution_place": field.features.evolution_place(), "distortion_world": field.features.distorted(),
	}


func _party(more: Dictionary) -> void:
	_page().open(Gen4PartyPage.for_game(_page().data, _page().state, party_how().merged(more)), _after_party)


func _after_party(answer: Dictionary) -> void:
	match StringName(answer.get("action", &"none")):
		&"move" when answer["move"] == Gen4FieldMoves.Id.FLY: _fly(answer["slot"])
		&"move": _to_field({"move": answer["move"], "slot": answer["slot"]})
		&"read_mail": _page().open(Gen4MailPage.for_game(_page().data, _page().state, {"letter": _page().state.party[answer["slot"]]["mail"]}), func(_result: Dictionary) -> void: _party({"at": answer["slot"]}))
		&"write_mail": _write(answer, _party)
		_: _back({})


func _write(answer: Dictionary, then: Callable) -> void: ## On the paper that was given; [param then] is told what the party page is to do with the letter.
	var written: Dictionary = {"at": answer["slot"], "item": answer["item"]}
	_page().open(Gen4MailPage.for_game(_page().data, _page().state, {"item": answer["item"], "slot": answer["slot"]}), func(result: Dictionary) -> void:
		then.call(written.merged(result) if result.has("letter") else {"at": answer["slot"]}))


func _give_letter(written: Dictionary) -> void:
	if written.has("letter"):
		_page().open(Gen4PartyPage.for_game(_page().data, _page().state, party_how().merged({"mode": Gen4PartyPage.Mode.GIVE}).merged(written)), func(_given: Dictionary) -> void: _bag({}))
	else:
		_bag({})


func _after_moves(answer: Dictionary) -> void:
	_after_party(answer.merged({"slot": _page().field.moves.doer(answer["move"])}) if answer.has("move") else {})


func _fly(slot: int) -> void: ## `StartMenu_FlyDestinationSelected`
	_page().open(_page().screens.town_map(Gen4TownMapPage.Mode.FLY), func(to: Dictionary) -> void:
		if to.is_empty():
			_party({"at": slot})
		else:
			_to_field({"slot": slot, "fly": _page().field.places.flown_to(to["map"], to["block"])}))


func _bag(more: Dictionary) -> void:
	_page().open(Gen4BagPage.for_game(_page().data, _page().state, {"party": party_how(), "use": _page().field.items.usable, "place": _page().field.items.place()}.merged(more)), _after_bag)


func _evolve(answer: Dictionary) -> void: ## `StartMenu_EvolveInit`: by an item, and back to the bag. Only a level's can be stopped.
	var how: Dictionary = {"reason": &"item", "can_stop": answer.has("method")}
	var mon: Dictionary = _page().state.party[answer["slot"]]
	_page().open(Gen4EvolutionPage.new(_page().data, _page().state, mon, answer["species"], how), func(_result: Dictionary) -> void:
		_page().field.play_music()
		_bag({"slot": answer["slot"]}))


func _after_bag(answer: Dictionary) -> void:
	if answer.get("action", &"") == &"evolve":
		_evolve(answer)
		return
	if answer.get("action", &"") == &"write_mail":
		_write(answer, _give_letter)
		return
	var shown: Gen4Page = null
	match answer.get("action", &""):
		&"use":
			shown = _page().screens.over_bag(answer["item"])
		&"tag":
			shown = Gen4BerryTagPage.new(_page().data, _page().state, answer["item"])
	if shown != null:
		_page().open(shown, func(_result: Dictionary) -> void: _bag({}))
	elif answer.get("action", &"") == &"use":
		_to_field({"item": answer["item"]})
	else:
		_back({})
