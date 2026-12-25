class_name Gen4FieldScreens
extends RefCounted

## What takes the field's place on the screen: the rows of [Gen4Field] that open a page, a shop or a
## battle, and the answer it waits for. Each is met by the method named after it, `screen` rows by
## the one named after their screen.

const FADE: int = 6
const NO_MON: int = -1

var _page_ref: WeakRef
var _mart: Gen4MartFlow
var _transition: Gen4BattleTransition


func _init(page: Gen4FieldPage) -> void:
	_page_ref = weakref(page)


func _page() -> Gen4FieldPage:
	return _page_ref.get_ref()


func step(pad: Gen4Pad) -> void:
	if _mart != null:
		_mart.step(pad)
		if _mart != null and _mart.done:
			_leave_mart()
	if _transition != null:
		_transition.step()


func busy() -> bool: ## Something here has the pad.
	return _mart != null


func close() -> void:
	if _mart != null:
		_mart.close()
	_mart = null


func _show(shown: Gen4Page, told: Callable = Callable()) -> void: ## [param told] turns the page's result into the answer.
	var page: Gen4FieldPage = _page()
	page.until(func() -> Variant: return null)
	page.open(shown, func(result: Dictionary) -> void:
		page.answer(told.call(result) if told.is_valid() else null))


func on_screen(row: Dictionary) -> void:
	var name: String = "_show_" + String(row["screen"])
	if has_method(name):
		call(name, row)
	else:
		_page().lacks("screen:%s" % row["screen"])


func on_party(row: Dictionary) -> void:
	var asked: Variant = row["how"]
	var how: Dictionary = asked if asked is Dictionary else {"mode": Gen4PartyPage.Mode.CHOOSE}
	if asked is String and asked == "daycare":
		how["mode"] = Gen4PartyPage.Mode.STORE
	how["at"] = row.get("slot", 0)
	_show(Gen4PartyPage.for_game(_page().data, _page().state, _page().menus.party_how().merged(how, true)), func(result: Dictionary) -> int:
		return int(result.get("slot", NO_MON)) if result.get("action", &"") != &"none" else NO_MON)


func on_bag(row: Dictionary) -> void:
	var mode: int = Gen4BagRules.Mode.BERRY if row["berries"] else Gen4BagRules.Mode.GIVE
	_show(Gen4BagPage.for_game(_page().data, _page().state, {"mode": mode}), func(result: Dictionary) -> int: return int(result.get("item", 0)))


func on_naming(row: Dictionary) -> void:
	var state: Gen4State = _page().state
	var kind: int = Gen4NamingPage.Kind.MON
	var named: Dictionary = {}
	match String(row["what"]):
		"pokemon": named = {"mon": row["mon"]}
		"rival": kind = Gen4NamingPage.Kind.RIVAL
		"tablet": kind = Gen4NamingPage.Kind.THANKS
	_show(Gen4NamingPage.new(_page().data, state, kind as Gen4NamingPage.Kind, named), func(result: Dictionary) -> String: return String(result.get("name", "")))


func _show_summary(row: Dictionary) -> void:
	_show(Gen4SummaryPage.open_for(_page().data, _page().state, {"at": row["slot"]}), func(result: Dictionary) -> int: return int(result.get("at", row["slot"])))


func _show_choose_move(row: Dictionary) -> void:
	_show(Gen4SummaryPage.open_for(_page().data, _page().state, {"at": row["slot"], "locked": true, "move": row["learning"]}), func(result: Dictionary) -> int: return int(result.get("slot", NO_MON)))


func _show_starter(_row: Dictionary) -> void:
	_show(Gen4StarterPage.for_game(_page().data, _page().state), func(result: Dictionary) -> int: return int(result.get("species", 0)))


func _show_hatch(row: Dictionary) -> void:
	_show(Gen4HatchPage.new(_page().data, _page().state, _page().state.party[row["slot"]]), func(result: Dictionary) -> String: return String(result.get("name", "")))


func town_map(mode: Gen4TownMapPage.Mode) -> Gen4TownMapPage:
	var field: Gen4Field = _page().field
	return Gen4TownMapPage.new(field.data, field.state, mode, field.places.whereabouts(field.header.matrix == 0, field.player.body.tile))


func over_bag(item: int) -> Gen4Page: ## What an item opens without leaving the bag for the map; null for most.
	match Gen4ItemUse.kind(_page().data, item):
		&"town_map":
			return town_map(Gen4TownMapPage.Mode.ITEM)
	return null


func _show_town_map(row: Dictionary) -> void:
	_show(town_map(Gen4TownMapPage.Mode.WALL if row.get("wall", false) else Gen4TownMapPage.Mode.ITEM))


func _show_diploma(row: Dictionary) -> void:
	_show(Gen4DiplomaPage.new(_page().data, _page().state, row["which"]))


func _show_trade(row: Dictionary) -> void:
	_show(Gen4TradePage.new(_page().data, _page().state, row))


func _show_storage(row: Dictionary) -> void:
	_show(Gen4StoragePage.for_game(_page().data, _page().state, {"mode": row["mode"]}))


func _show_learn_move(row: Dictionary) -> void:
	var state: Gen4State = _page().state
	_show(Gen4ReminderPage.new(_page().data, state, state.party[row["slot"]], row["moves"], row["reminds"]), func(result: Dictionary) -> bool: return bool(result.get("learned", false)))


func on_mart(row: Dictionary) -> void:
	var page: Gen4FieldPage = _page()
	page.until(func() -> Variant: return null)
	var stock: Array[int] = []
	stock.assign(row["stock"])
	_mart = Gen4MartFlow.open(page, page.talk, page.state, String(row["what"]), stock, {"pan": page.pan, "west": page.field.player.body.facing == Gen4Object.Way.WEST})


func _leave_mart() -> void:
	var turns: int = int(_mart.goods.turns) ## What the scripts count a shop's visits with.
	_mart.close()
	_mart = null
	_page().pan(0.0)
	_page().answer(turns)


func on_save(_row: Dictionary) -> void:
	var page: Gen4FieldPage = _page()
	page.field.store()
	page.saved = page.session().store()
	page.until(func() -> Variant: return page.saved)


func on_title(_row: Dictionary) -> void:
	_page().session().ended = true


func on_battle(row: Dictionary) -> void:
	var page: Gen4FieldPage = _page()
	page.banner.hide()
	_transition = Gen4BattleTransition.new(page, row["effect"], row["setup"])
	page.until(func() -> Variant:
		if _transition != null and _transition.done:
			_transition = null
			_fight(row["setup"])
		return null)


func _fight(setup: Dictionary) -> void:
	var page: Gen4FieldPage = _page()
	page.open(Gen4BattlePage.new(page.data, page.state, setup), func(result: Dictionary) -> void:
		page.top.brightness = Gen4Page.DARK
		page.bottom.brightness = Gen4Page.DARK
		Gen4EvolutionPage.after_battle(page, page.state, result.get("evolutions", []), page.answer.bind(result)))
