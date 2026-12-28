class_name Gen5FieldMenus
extends RefCounted

## The pages opened from the menu of the X button, one after another (`event_field_proclink.c`), until the
## player is back at the menu, closes it all with X, or wants something of the field.

const RETIRE_SCRIPT: int = 0x2A01
const FLY: StringName = &"fly"
const ITEM_USES: Dictionary[int, StringName] = {450: &"bike", 78: &"rope", 447: &"rod", 94: &"sweet_scent", 471: &"dowse"}
const TOWN_MAP: int = 442
const REFUSED: Array[int] = [0, 1, 3, 4] ## By [enum Gen5FieldUses.Answer]: places in [constant Gen4PartyPage.REFUSALS],
const REFUSED_ITEMS: Array[int] = [0, 2, 1, 2] ## and what the bag says.

var _lower: WeakRef


func _init(lower: Gen5LowerScreen) -> void:
	_lower = weakref(lower)


func _screen() -> Gen5LowerScreen:
	return _lower.get_ref()


func open(action: StringName) -> void: ## In the dark.
	match action:
		&"pokemon": _party({})
		&"bag": _bag({})
		&"pokedex": _pokedex(Gen5PokedexPage.Start.COVER)
		&"card": _open(Gen5TrainerCardPage.new(_screen().page.data, _screen().field.state), _back)
		&"options": _open(Gen5OptionsPage.new(_screen().page.data, _screen().field.state, {"by_pen": _screen().by_pen, "taken": _screen().taken}), _back)
		&"help": _from_gear(Gen5GearHelpPage.new(_screen().page.data, _screen().field.state))
		&"infrared", &"online", &"wireless": _gear_menu(action)
		_: _back({})


func _gear_menu(menu: StringName) -> void:
	var lower: Gen5LowerScreen = _screen()
	lower.page.open(Gen5GearMenuPage.new(lower.page.data, lower.field.state, {"menu": menu, "keep": lower.keep, "taken": lower.taken}), _after_gear_menu)


func _after_gear_menu(result: Dictionary) -> void:
	match result["action"]:
		&"entralink": _to_field({"warp": true})
		&"xtransceiver": _from_gear(Gen5CallSearchPage.new(_screen().field))
		_: _screen().come_back(false)


func _from_gear(page: Gen4Page) -> void:
	_screen().page.open(page, func(_result: Dictionary) -> void: _screen().come_back(false))


func _open(page: Gen4Page, then: Callable) -> void:
	_screen().page.open(page, func(result: Dictionary) -> void:
		if result.get("action", &"") == &"closed":
			_screen().come_back(false)
		else:
			then.call(result))


func _back(_result: Dictionary) -> void:
	_screen().come_back(true)


func _to_field(wish: Dictionary) -> void:
	_screen().asked = wish
	_screen().come_back(false)


func party_how() -> Dictionary: ## What a party page has to know of the field.
	var field: Gen5Field = _screen().field
	return {
		"field_move": func(move: int) -> int: return REFUSED[field.uses.can(Gen5FieldUses.MOVES[move])] if Gen5FieldUses.MOVES.has(move) else 1,
		"location": int(field.header.get("label", 0)), "day": not field.clock.night(), "hour": int(field.clock.now.call()["hour"]), "season": field.season(),
		"evolution_place": Gen5Mon.evolution_place(field.data, field.zone),
	}


func _party(more: Dictionary) -> void:
	_open(Gen5PartyPage.new(_screen().page.data, _screen().field.state, party_how().merged(more)), _after_party)


func _evolve(result: Dictionary, then: Callable) -> void: ## By an item, or by the level that a Rare Candy gave, which alone can be stopped.
	var how: Dictionary = {"reason": &"item", "can_stop": result.has("method")}
	var page: Gen4Page = _screen().page
	var state: Gen4State = _screen().field.state
	var scene := Gen5EvolutionPage.new(page.data, state, state.party[int(result["slot"])], int(result["species"]), how)
	page.open(scene, func(_answer: Dictionary) -> void: then.call({}))


func _after_party(result: Dictionary) -> void:
	if result.get("action", &"") == &"evolve":
		_evolve(result, _party)
	elif result.get("action", &"") == &"move" and Gen5FieldUses.MOVES[int(result["move"])] == FLY:
		_town_map(int(result["slot"]))
	elif result.get("action", &"") == &"move":
		_to_field({"use": Gen5FieldUses.MOVES[int(result["move"])], "slot": int(result["slot"])})
	else:
		_back({})


func _pokedex(start: Gen5PokedexPage.Start) -> void:
	var field: Gen5Field = _screen().field
	field.store()
	_open(Gen5PokedexPage.new(_screen().page.data, field.state, {"start": start, "season": field.season()}), _back)


func _town_map(flier: int = -1) -> void: ## To look at, from the bag, or for the Pokémon in that place of the party to fly with.
	var field: Gen5Field = _screen().field
	field.store()
	_open(Gen5TownMapPage.new(_screen().page.data, field.state, {"fly": flier >= 0}), func(result: Dictionary) -> void:
		if result["action"] == &"fly":
			_to_field({"use": FLY, "slot": flier, "zone": int(result["zone"])})
		elif flier >= 0:
			_party({"slot": flier})
		else:
			_bag({}))


func _bag(more: Dictionary) -> void:
	var field: Gen5Field = _screen().field
	var how: Dictionary = {
		"party": party_how(), "cycling": field.player.form() == Gen5FieldPlayer.Form.BIKE,
		"use": func(item: int) -> int: return REFUSED_ITEMS[field.uses.can(ITEM_USES[item])] if ITEM_USES.has(item) else 0,
	}
	_open(Gen5BagPage.new(_screen().page.data, field.state, how.merged(more)), _after_bag)


func _after_bag(result: Dictionary) -> void:
	var item: int = int(result.get("item", 0))
	if result.get("action", &"") == &"evolve":
		_evolve(result, _bag)
	elif result.get("action", &"") == &"use" and ITEM_USES.has(item):
		_to_field({"use": ITEM_USES[item], "item": item})
	elif result.get("action", &"") == &"use" and item == TOWN_MAP:
		_town_map()
	elif result.get("action", &"") == &"use" and _calls(item):
		_open(Gen5CallPage.new(_screen().field), func(_answer: Dictionary) -> void: _bag({}))
	else:
		_back({})


func _calls(item: int) -> bool: ## In Black and White the Xtransceiver only reaches other consoles.
	return Gen5Shortcuts.of_item(item) == Gen5Shortcuts.Kind.XTRANSCEIVER and Gen5Layout.family(_screen().page.data.id) == Gen5Layout.SECOND
