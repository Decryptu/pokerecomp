class_name Gen5FieldMenus
extends RefCounted
## The pages opened from the menu of the X button (`event_field_proclink.c`), till the player wants something of the field.

const RETIRE_SCRIPT: int = 0x2A01
const FLY: StringName = &"fly"
const ITEM_USES: Dictionary[int, StringName] = {450: &"bike", 78: &"rope", 447: &"rod", 94: &"sweet_scent", 471: &"dowse"}
const TOWN_MAP: int = 442
enum Block { CANNOT_USE, CANNOT_GET_OFF, NO_RIBBON, WITH_PARTNER } ## What the script [constant REFUSES] says.
const REFUSES: int = 0x7D6
const BAGS: Dictionary[Gen5Shortcuts.Kind, Gen5Bag.Pocket] = {
	Gen5Shortcuts.Kind.ITEMS: Gen5Bag.Pocket.ITEMS, Gen5Shortcuts.Kind.MEDICINE: Gen5Bag.Pocket.MEDICINE,
	Gen5Shortcuts.Kind.MACHINES: Gen5Bag.Pocket.MACHINES, Gen5Shortcuts.Kind.BERRIES: Gen5Bag.Pocket.BERRIES,
	Gen5Shortcuts.Kind.KEY_ITEMS: Gen5Bag.Pocket.KEY_ITEMS, Gen5Shortcuts.Kind.FREE_SPACE: Gen5Bag.Pocket.FREE_SPACE,
}
const DEXES: Dictionary[Gen5Shortcuts.Kind, Gen5PokedexPage.Start] = {
	Gen5Shortcuts.Kind.POKEDEX: Gen5PokedexPage.Start.LIST, Gen5Shortcuts.Kind.POKEDEX_SEARCH: Gen5PokedexPage.Start.SEARCH,
	Gen5Shortcuts.Kind.POKEDEX_ENTRY: Gen5PokedexPage.Start.INFO, Gen5Shortcuts.Kind.POKEDEX_AREA: Gen5PokedexPage.Start.AREA,
	Gen5Shortcuts.Kind.POKEDEX_VOICE: Gen5PokedexPage.Start.CRY, Gen5Shortcuts.Kind.POKEDEX_FORMS: Gen5PokedexPage.Start.FORMS,
	Gen5Shortcuts.Kind.POKEDEX_AWARDS: Gen5PokedexPage.Start.HABITATS, Gen5Shortcuts.Kind.HABITATS: Gen5PokedexPage.Start.HABITAT,
}
const CARDS: Dictionary[Gen5Shortcuts.Kind, Gen5TrainerCardPage.Start] = {
	Gen5Shortcuts.Kind.TRAINER_CARD: Gen5TrainerCardPage.Start.FRONT, Gen5Shortcuts.Kind.CARD_BACK: Gen5TrainerCardPage.Start.BACK,
	Gen5Shortcuts.Kind.BADGES: Gen5TrainerCardPage.Start.BADGES,
}
const ON_PARTY: Array[Gen5Shortcuts.Kind] = [
	Gen5Shortcuts.Kind.GRACIDEA, Gen5Shortcuts.Kind.FUSING_SPLICERS, Gen5Shortcuts.Kind.PARTING_SPLICERS, Gen5Shortcuts.Kind.REVEAL_GLASS,
]
const PC_SCRIPT: int = 0x276A
const LINK: Dictionary = {"action": &"link", "label": "UNOVA LINK"} ## Where the cartridges' first menu would offer it.
const REFUSED: Array[int] = [0, 1, 3, 4] ## By [enum Gen5FieldUses.Answer]: places in [constant Gen4PartyPage.REFUSALS],
const REFUSED_ITEMS: Array[int] = [0, 2, 1, 2] ## and what the bag says.

var _lower: WeakRef


class HomeQuestion extends Gen4Page:
	var _buttons: Gen5Buttons

	func _init(game_data: GameData) -> void:
		super(game_data)
		for screen: Gen4Surface in [top, bottom]:
			screen.colours.set_colour(0, Gen4ModsPage.BACKDROP)
		Gen5GearQuestion.open_box(bottom, data, 1, Rect2i(2, 4, 28, 5), Gen3GameMenus.LAUNCHER_ASK)
		_buttons = Gen5Buttons.new(bottom, data, 1, [["YES", 1], ["NO", 0]], Vector2i(10, 11), Gen5Buttons.WIDE, true)
		_buttons.point(1)
		fade(DARK, 0)

	func step(pad: Gen4Pad) -> void:
		if fading():
			return
		var chosen: int = _buttons.step(pad)
		if _buttons.heard != &"":
			sound(_buttons.heard)
		if chosen != Gen5Buttons.NOTHING:
			leave({"quit": chosen == 1})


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
		&"log", &"radar": _screen().come_back(false)
		&"powers": _powers()
		Gen5FieldMenu.MORE: _more({})
		Gen4StartMenu.LAUNCHER: _ask_to_leave(_back)
		_: _back({})


func pick(kind: Gen5Shortcuts.Kind) -> void: ## A shortcut of the Y button.
	var item: int = Gen5Shortcuts.item_of(kind)
	var field: Gen5Field = _screen().field
	if ITEM_USES.has(item):
		var refused: Gen5FieldUses.Answer = field.uses.can(ITEM_USES[item])
		_screen().settle({"use": ITEM_USES[item], "item": item} if refused == Gen5FieldUses.Answer.ALLOWED else _refusal(refused, item))
	elif kind == Gen5Shortcuts.Kind.RIBBONS and not field.state.party.any(_has_ribbon):
		_screen().settle({"refuses": Block.NO_RIBBON, "item": 0})
	else:
		_screen().open_dark(_open_shortcut.bind(kind, item))


func _refusal(refused: Gen5FieldUses.Answer, item: int) -> Dictionary:
	if refused == Gen5FieldUses.Answer.WITH_PARTNER:
		return {"refuses": Block.WITH_PARTNER, "item": item}
	var rides: bool = _screen().field.player.form() == Gen5FieldPlayer.Form.BIKE and item == Gen5Bag.BICYCLE
	return {"refuses": Block.CANNOT_GET_OFF if rides else Block.CANNOT_USE, "item": 0}


func _has_ribbon(mon: Dictionary) -> bool:
	return not Gen5SummaryRibbons.listed(_screen().page.files, mon).is_empty()


func _open_shortcut(kind: Gen5Shortcuts.Kind, item: int) -> void:
	var data: GameData = _screen().page.data
	var state: Gen4State = _screen().field.state
	if kind in Gen5SummaryPage.SHORTCUTS:
		_open(Gen5SummaryPage.new(data, state, {"page": Gen5SummaryPage.SHORTCUTS.find(kind), "menu": true}), _back)
	elif BAGS.has(kind):
		_bag({"pocket": Gen5Bag.pockets(data.id).find(BAGS[kind])})
	elif DEXES.has(kind):
		_pokedex(DEXES[kind])
	elif CARDS.has(kind):
		_open(Gen5TrainerCardPage.new(data, state, {"start": CARDS[kind]}), _back)
	elif kind in ON_PARTY:
		_party(Gen5Bag.party_how(data, item))
	else:
		_open_other(kind)


func _open_other(kind: Gen5Shortcuts.Kind) -> void:
	match kind:
		Gen5Shortcuts.Kind.TOWN_MAP: _town_map(-1, _back)
		Gen5Shortcuts.Kind.OPTIONS: open(&"options")
		Gen5Shortcuts.Kind.PARTY: _party({})
		Gen5Shortcuts.Kind.XTRANSCEIVER: _open(Gen5CallPage.new(_screen().field), _back)
		Gen5Shortcuts.Kind.MEDAL_BOX: _medal_box(_back)
		_: _back({})


func _gear_menu(menu: StringName) -> void:
	var lower: Gen5LowerScreen = _screen()
	lower.page.open(Gen5GearMenuPage.new(lower.page.data, lower.field.state, {"menu": menu, "keep": lower.keep, "taken": lower.taken}), _after_gear_menu)


func _after_gear_menu(result: Dictionary) -> void:
	match result["action"]:
		&"entralink": _to_field({"warp": true})
		&"xtransceiver": _from_gear(Gen5CallSearchPage.new(_screen().field))
		_: _screen().come_back(false)


func _powers() -> void:
	var field: Gen5Field = _screen().field
	_open(Gen5PassPowerPage.new(field.data, field.state, field.powers, field.funfest.running()), _after_powers)


func _after_powers(result: Dictionary) -> void:
	match result["action"]:
		&"power": _to_field({"power": int(result["number"])})
		&"entralink": _to_field({"warp": true})
		_: _screen().come_back(false)


func _from_gear(page: Gen4Page) -> void:
	_screen().page.open(page, func(_result: Dictionary) -> void: _screen().come_back(false))


func _more(_result: Dictionary) -> void: ## What stands in the other generations' START menu besides the cartridge's own.
	var rows: Array = Gen5Mods.start_rows(_screen().field) + [{"action": Gen4StartMenu.LAUNCHER, "label": Gen4StartMenu.LAUNCHER_LABEL}]
	if Gen5Layout.family(_screen().page.data.id) == Gen5Layout.SECOND:
		rows.push_front(LINK)
	_open(_mods_page(rows, "MORE"), _after_more)


func _mods_page(rows: Array, heading: String = "MOVES") -> Gen5ModsPage:
	return Gen5ModsPage.new(_screen().page.data, &"", rows, heading)


func _after_more(result: Dictionary) -> void:
	var entry: Dictionary = result.get("entry", {})
	match StringName(entry.get("action", result.get("action", &""))):
		&"" when entry.is_empty(): _back({})
		LINK.action: _link()
		&"mods": _open(Gen5ModsPage.new(_screen().page.data), _more)
		&"moves": _open(_mods_page(_screen().field.uses.offers()), _after_moves)
		Gen4StartMenu.LAUNCHER: _ask_to_leave(_more)
		Gen2ModHost.START_ACTION_OPEN_PC, Gen2ModHost.START_ACTION_OPEN_BILLS_PC: _to_field({"script": PC_SCRIPT})
		Gen2ModHost.START_ACTION_OPEN_MOD_PAGE: _open(Gen5ModsPage.new(_screen().page.data, StringName(entry["page"])), _more)
		_: _hand_to(entry)


func _link() -> void:
	var field: Gen5Field = _screen().field
	var page := Gen5UnovaLinkPage.new(field.data, field.state, field.zone, int(field.header["parent"]))
	page.around = _screen().page.session().peers
	_open(page, _more)


func _hand_to(entry: Dictionary) -> void: ## A mod's own row that opens no page.
	_screen().come_back(false)
	(entry["handler"] as Callable).call()


func _ask_to_leave(cancel: Callable) -> void:
	_open(HomeQuestion.new(_screen().page.data), func(result: Dictionary) -> void:
		if result["quit"]:
			_screen().page.session().left = true
		else:
			cancel.call({}))


func _after_moves(result: Dictionary) -> void:
	_after_party(result.merged({"slot": _screen().field.uses.doer(int(result["move"]))}) if result.has("move") else {})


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
		"evolution_place": Gen5Mon.evolution_place(field.data, field.zone), "friendship_power": field.powers.friendship(),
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
		_town_map(int(result["slot"]), func(_answer: Dictionary) -> void: _party({"at": int(result["slot"])}))
	elif result.get("action", &"") == &"move":
		_to_field({"use": Gen5FieldUses.MOVES[int(result["move"])], "slot": int(result["slot"])})
	elif result.get("action", &"") == &"read_mail":
		var slot: int = result["slot"]
		_letter({"letter": _screen().field.state.party[slot]["mail"]}, func(_answer: Dictionary) -> void: _party({"at": slot}))
	elif result.get("action", &"") == &"write_mail":
		_write(result, _party)
	else:
		_back({})


func _letter(how: Dictionary, then: Callable) -> void:
	_open(Gen5MailPage.new(_screen().page.data, _screen().field.state, how), then)


func _write(result: Dictionary, then: Callable) -> void: ## [param then] is told what a party page has to do.
	var given: Dictionary = {"item": result["item"], "slot": result["slot"]}
	_letter(given, func(answer: Dictionary) -> void:
		then.call({"at": given["slot"]} if answer.is_empty() else {"at": given["slot"], "item": given["item"]}.merged(answer)))


func _hold(letter: Dictionary) -> void: ## What a Pokémon was given from the bag.
	if letter.has("letter"):
		var how: Dictionary = party_how().merged({"mode": Gen4PartyPage.Mode.GIVE}).merged(letter)
		_open(Gen5PartyPage.new(_screen().page.data, _screen().field.state, how), func(_answer: Dictionary) -> void: _bag({}))
	else:
		_bag({})


func _pokedex(start: Gen5PokedexPage.Start) -> void:
	var field: Gen5Field = _screen().field
	field.store()
	_open(Gen5PokedexPage.new(_screen().page.data, field.state, {"start": start, "season": field.season()}), _back)


func _town_map(flier: int, then: Callable) -> void: ## To look at, or for the Pokémon in that place of the party to fly with.
	var field: Gen5Field = _screen().field
	field.store()
	_open(Gen5TownMapPage.new(_screen().page.data, field.state, {"fly": flier >= 0}), func(result: Dictionary) -> void:
		if result["action"] == &"fly":
			_to_field({"use": FLY, "slot": flier, "zone": int(result["zone"])})
		else:
			then.call({}))


func _bag(more: Dictionary) -> void:
	var field: Gen5Field = _screen().field
	var how: Dictionary = {
		"party": party_how(), "cycling": field.player.form() == Gen5FieldPlayer.Form.BIKE, "dowsing": field.dowses,
		"use": func(item: int) -> int: return REFUSED_ITEMS[field.uses.can(ITEM_USES[item])] if ITEM_USES.has(item) else 0,
	}
	_open(Gen5BagPage.new(_screen().page.data, field.state, how.merged(more)), _after_bag)


func _after_bag(result: Dictionary) -> void:
	var item: int = int(result.get("item", 0))
	if result.get("action", &"") == &"evolve":
		_evolve(result, _bag)
	elif result.get("action", &"") == &"use" and ITEM_USES.has(item):
		_to_field({"use": ITEM_USES[item], "item": item})
	elif result.get("action", &"") == &"check":
		_letter({"item": item}, func(_answer: Dictionary) -> void: _bag({}))
	elif result.get("action", &"") == &"write_mail":
		_write(result, _hold)
	elif result.get("action", &"") == &"use" and item == TOWN_MAP:
		_town_map(-1, func(_answer: Dictionary) -> void: _bag({}))
	elif result.get("action", &"") == &"use" and Gen5Shortcuts.of_item(item) == Gen5Shortcuts.Kind.MEDAL_BOX:
		_medal_box(func(_answer: Dictionary) -> void: _bag({}))
	elif result.get("action", &"") == &"use" and _calls(item):
		_open(Gen5CallPage.new(_screen().field), func(_answer: Dictionary) -> void: _bag({}))
	else:
		_back({})


func _medal_box(then: Callable) -> void: ## An empty one does not open.
	var lower: Gen5LowerScreen = _screen()
	if Gen5MedalCase.new(lower.page.data, lower.field.state).total() == 0:
		then.call({})
	else:
		_open(Gen5MedalBoxPage.new(lower.page.data, lower.field.state, lower.by_pen), then)


func _calls(item: int) -> bool: ## In Black and White the Xtransceiver only reaches other consoles.
	return Gen5Shortcuts.of_item(item) == Gen5Shortcuts.Kind.XTRANSCEIVER and Gen5Layout.family(_screen().page.data.id) == Gen5Layout.SECOND
