class_name Gen4FieldScreens
extends RefCounted

## What takes the field's place on the screen: the rows of [Gen4Field] that open a page, a shop or a
## battle, and the answer it waits for. Each is met by the method named after it, `screen` rows by
## the one named after their screen.

const FADE: int = 6
const NO_MON: int = -1

var _page_ref: WeakRef
var _mart: Gen4MartFlow
var _mailbox: Gen4MailboxFlow
var _flow: Gen4FieldFlow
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
	if _mailbox != null:
		_mailbox.step(pad)
		if _mailbox.done:
			_mailbox.close()
			_mailbox = null
			_page().answer()
	if _flow != null:
		_flow.step(pad)
		if _flow.done:
			_flow.close()
			_flow = null
			_page().answer()
	if _transition != null:
		_transition.step()


func busy() -> bool: ## Something here has the pad.
	return _mart != null or _mailbox != null or _flow != null


func close() -> void:
	if _mart != null:
		_mart.close()
	_mart = null
	if _mailbox != null:
		_mailbox.close()
	_mailbox = null
	if _flow != null:
		_flow.close()
	_flow = null


func _begin(flow: Gen4FieldFlow) -> void:
	_page().until(func() -> Variant: return null)
	_flow = flow


func _show_accessories(_row: Dictionary) -> void:
	_begin(Gen4FlowerShop.new(_page(), _page().state))


func _show_sayings(_row: Dictionary) -> void:
	_begin(Gen4TowerSayings.new(_page(), _page().state))


func _show_rankings(row: Dictionary) -> void:
	var page: Gen4FieldPage = _page()
	if page.field.is_heartgold():
		_show(Gen4HeartGoldRankingsPage.new(page.data, page.state, row["page"], row["mode"]))
	else:
		_begin(Gen4RankingsMachine.new(page, page.state, row["page"]))


func _show_mailbox(_row: Dictionary) -> void:
	_page().until(func() -> Variant: return null)
	_mailbox = Gen4MailboxFlow.open(_page(), _page().state, _page().menus.party_how())


func _show_words(row: Dictionary) -> void:
	_show(Gen4WordsPage.for_game(_page().data, _page().state, row), func(result: Dictionary) -> Variant: return result.get("sentence", result.get("words")))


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
	how["detaches"] = asked is String and asked == "trade"
	how["at"] = row.get("slot", 0)
	_show(Gen4PartyPage.for_game(_page().data, _page().state, _page().menus.party_how().merged(how, true)), func(result: Dictionary) -> int:
		return int(result.get("slot", NO_MON)) if result.get("action", &"") != &"none" else NO_MON)


func on_bag(row: Dictionary) -> void:
	var pocket: int = Gen4Bag.Pocket.BERRIES if row["berries"] else Gen4Bag.Pocket.ITEMS
	_show(Gen4BagPage.for_game(_page().data, _page().state, {"mode": Gen4BagRules.Mode.GARDEN, "pocket": pocket}), func(result: Dictionary) -> int: return int(result.get("item", 0)))


func on_naming(row: Dictionary) -> void:
	var state: Gen4State = _page().state
	var kind: int = Gen4NamingPage.Kind.MON
	var named: Dictionary = {}
	match String(row["what"]):
		"pokemon": named = {"mon": row["mon"]}
		"rival": kind = Gen4NamingPage.Kind.RIVAL
		"tablet": kind = Gen4NamingPage.Kind.THANKS
		"group": kind = Gen4NamingPage.Kind.GROUP
	_show(Gen4NamingPage.new(_page().data, state, kind as Gen4NamingPage.Kind, named), func(result: Dictionary) -> String: return String(result.get("name", "")))


func _show_summary(row: Dictionary) -> void:
	_show(Gen4SummaryPage.open_for(_page().data, _page().state, {"at": row["slot"]}), func(result: Dictionary) -> int: return int(result.get("at", row["slot"])))


func _show_choose_move(row: Dictionary) -> void:
	_show(Gen4SummaryPage.open_for(_page().data, _page().state, {"at": row["slot"], "locked": true, "move": row["learning"]}), func(result: Dictionary) -> int: return int(result.get("slot", NO_MON)))


func _show_starter(_row: Dictionary) -> void:
	_show(Gen4StarterPage.for_game(_page().data, _page().state), func(result: Dictionary) -> int: return int(result.get("species", 0)))


func _show_hatch(row: Dictionary) -> void:
	_show(Gen4HatchPage.new(_page().data, _page().state, _page().state.party[row["slot"]]), func(result: Dictionary) -> String: return String(result.get("name", "")))


func town_map(mode: Gen4TownMapPage.Mode) -> Gen4Page:
	var field: Gen4Field = _page().field
	if not field.is_heartgold():
		return Gen4TownMapPage.new(field.data, field.state, mode, _whereabouts())
	return Gen4HeartGoldTownMapPage.new(field.data, field.state, mode, _whereabouts())


func pokegear() -> Gen4Page:
	var field: Gen4Field = _page().field
	return Gen4HeartGoldPokegearPage.new(field, _whereabouts().merged({"map": field.map, "signal": field.header["calls_out"]}))


func _show_phone(_row: Dictionary) -> void:
	_show(pokegear())


func _whereabouts() -> Dictionary:
	var field: Gen4Field = _page().field
	return field.places.whereabouts(field.header, field.player.body.tile)


func pokedex(left: Dictionary) -> Gen4Page: ## [param left] is what it last answered.
	var field: Gen4Field = _page().field
	var how: Dictionary = left.duplicate()
	if field.is_heartgold():
		var here: Dictionary = _whereabouts()
		how["block"] = here["inside"] if here["inside"] != Vector2i.ZERO else here["block"]
	return Gen4PokedexPage.for_game(field.data, field.state, how)


func over_bag(item: int) -> Gen4Page: ## What an item opens without leaving the bag for the map; null for most.
	match Gen4ItemUse.kind(_page().data, item):
		&"town_map":
			return town_map(Gen4TownMapPage.Mode.ITEM)
		&"journal":
			return Gen4JournalPage.new(_page().data, _page().state)
		&"poffin_case":
			return Gen4PoffinCasePage.new(_page().data, _page().state, _page().menus.party_how())
		&"read_mail":
			return Gen4MailPage.for_game(_page().data, _page().state, {"item": item})
	return null


func _show_town_map(row: Dictionary) -> void:
	_show(town_map(Gen4TownMapPage.Mode.WALL if row.get("wall", false) else Gen4TownMapPage.Mode.ITEM))


func _show_diploma(row: Dictionary) -> void:
	_show(Gen4DiplomaPage.new(_page().data, _page().state, row["which"]))


func _show_hall_of_fame(_row: Dictionary) -> void:
	_show(Gen4Ending.hall(_page().data, _page().state))


func _show_hall_of_fame_records(_row: Dictionary) -> void:
	_show(Gen4Ending.records(_page().data, _page().state))


func _show_ending_save(_row: Dictionary) -> void:
	var page: Gen4FieldPage = _page()
	_show(Gen4EndingSavePage.new(page.data, page.state, func() -> bool: return _store()))


func _show_credits(row: Dictionary) -> void:
	_show(Gen4Ending.credits(_page().data, _page().state, row))


func _show_trade(row: Dictionary) -> void:
	_show(Gen4TradePage.new(_page().data, _page().state, row))


func _show_storage(row: Dictionary) -> void:
	_show(Gen4StoragePage.for_game(_page().data, _page().state, {"mode": row["mode"]}), func(result: Dictionary) -> Variant:
		Gen4ChatotCry.forget(_page().state)
		if result.get("used", false):
			_page().field.journal.note(Gen4Journal.Place.USED_PC)
		return null)


func _show_learn_move(row: Dictionary) -> void:
	var state: Gen4State = _page().state
	_show(Gen4ReminderPage.for_game(_page().data, state, state.party[row["slot"]], row["moves"], row["reminds"]), func(result: Dictionary) -> bool: return bool(result.get("learned", false)))


func _show_apricorn_box(_row: Dictionary) -> void:
	_show(Gen4HeartGoldApricornPage.new(_page().data, _page().state, Gen4HeartGoldApricornPage.Mode.BLEND))


func _show_apricorns(_row: Dictionary) -> void: ## What Kurt is given: a colour and how many.
	_show(Gen4HeartGoldApricornPage.new(_page().data, _page().state, Gen4HeartGoldApricornPage.Mode.KURT), func(result: Dictionary) -> Array: return result["given"])


func _show_aprijuice(row: Dictionary) -> void:
	_show(Gen4HeartGoldApricornPage.new(_page().data, _page().state, Gen4HeartGoldApricornPage.Mode.STAND, row["juice"]), func(result: Dictionary) -> bool: return bool(result["drunk"]))


func _show_berry_pots(_row: Dictionary) -> void:
	_show(Gen4HeartGoldBerryPotsPage.new(_page().data, _page().state, _page().field.clock.now))


func _show_unown_report(_row: Dictionary) -> void:
	_show(Gen4HeartGoldUnownReportPage.new(_page().data, _page().state))


func _show_safari_areas(_row: Dictionary) -> void:
	_show(Gen4HeartGoldSafariAreasPage.new(_page().data, _page().state), func(result: Dictionary) -> bool: return bool(result["changed"]))


func _show_safari_objects(row: Dictionary) -> void:
	_show(Gen4HeartGoldSafariObjectsPage.new(_page().data, _page().state, row["refused"], row["left"], row["at"]), func(result: Dictionary) -> Dictionary: return result)


func _show_signature(_row: Dictionary) -> void:
	_show(Gen4SignaturePage.new(_page().data, _page().state))


func _show_geonet(_row: Dictionary) -> void:
	_show(Gen4GeonetPage.new(_page().data, _page().state))


func _show_alph_puzzle(row: Dictionary) -> void:
	_show(Gen4AlphPuzzlePage.new(_page().data, _page().state, row["picture"]))


func _show_voltorb_flip(_row: Dictionary) -> void:
	_show(Gen4VoltorbFlipPage.new(_page().data, _page().state))


func _show_athletics(row: Dictionary) -> void:
	var screens: Array[GDScript] = [Gen4AthleticsCoursesPage, Gen4AthleticsMedalsPage, Gen4AthleticsEventsPage, Gen4AthleticsTrophiesPage]
	_show(screens[row["room"]].new(_page().data, _page().state))


func _show_pokeathlon(row: Dictionary) -> void:
	_show(Gen4AthleticsCoursePage.new(_page().state, _page().data, row["course"], row["advanced"]), func(result: Dictionary) -> Dictionary: return result)


func _show_dowsing_machine(_row: Dictionary) -> void:
	_page().lower.dowse()


func on_cinematic(row: Dictionary) -> void:
	var page: Gen4FieldPage = _page()
	if row["what"] == "spear_pillar_cutscene":
		_show(Gen4SpearPillarPage.new(page.data, page.state))
	elif row["what"] == "abyss_warp":
		_show(Gen4AbyssWarpPage.new(page.data))
	elif row["what"] == "cinematic" and row["part"] in [Gen4HeartGoldLegendPage.HO_OH, Gen4HeartGoldLegendPage.LUGIA]:
		_show(Gen4HeartGoldLegendPage.new(page.data, page.state, row["part"], page.view.light, page.view.seconds()))
	elif row["what"] == "cinematic":
		_show(Gen4HeartGoldCreationPage.new(page.data, page.state))
	else:
		page.lacks("cinematic:%s" % row["what"])


func on_mart(row: Dictionary) -> void:
	var page: Gen4FieldPage = _page()
	page.until(func() -> Variant: return null)
	var stock: Array[int] = []
	stock.assign(row["stock"])
	_mart = Gen4MartFlow.open(page, page.talk, page.state, String(row["what"]), stock, {"pan": page.pan, "west": page.field.player.body.facing == Gen4Object.Way.WEST})


func _leave_mart() -> void:
	_page().field.journal.shopped(_mart.goods.kind, _mart.goods.bought, _mart.sold)
	var turns: int = int(_mart.goods.turns) ## What the scripts count a shop's visits with.
	_mart.close()
	_mart = null
	_page().pan(0.0)
	_page().answer(turns)


func on_save(_row: Dictionary) -> void:
	_store()
	_page().until(func() -> Variant: return _page().saved)


func _store() -> bool:
	var page: Gen4FieldPage = _page()
	page.field.store()
	page.saved = page.session().store()
	page.field.saved = page.field.saved or page.saved
	return page.saved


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
	page.mods.battle_begins()
	var fight: Gen4Page = Gen4TakeoverPage.of(page.data, setup)
	page.open(fight if fight != null else Gen4BattlePage.new(page.data, page.state, setup), func(result: Dictionary) -> void:
		page.mods.battle_ended(setup, result)
		page.top.brightness = Gen4Page.DARK
		page.bottom.brightness = Gen4Page.DARK
		Gen4EvolutionPage.after_battle(page, page.state, result.get("evolutions", []), page.answer.bind(result)))


func _show_frontier(row: Dictionary) -> void:
	var page: Gen4FieldPage = _page()
	_show(Gen4FrontierPage.new(page.data, page.state, row["room"], {"mods": page.mods, "store": _store}), func(result: Dictionary) -> int:
		if result.get("reset", false):
			page.session().ended = true
		return 0)


func _show_frontier_records(row: Dictionary) -> void:
	var page: Gen4FieldPage = _page()
	_show(Gen4FrontierRecordsPage.open_for(page.data, page.state, int(row["mode"]), int(row["hall"]), int(row["species"])))


func _show_tower_records(row: Dictionary) -> void:
	_show(Gen4TowerRecordsPage.open_kind(_page().data, _page().state, int(row["of"])))


func _show_entry(row: Dictionary) -> void:
	var party: Array = _page().state.party
	var how: Dictionary = {"mode": Gen4PartyPage.Mode.ENTER, "least": row["count"], "most": row["count"], "allowed": row["allowed"], "limit": row.get("limit", 0),
		"check": func(slots: Array) -> int: return row["check"].call(slots.map(func(slot: int) -> Dictionary: return party[slot]))}
	_show(Gen4PartyPage.for_game(_page().data, _page().state, how), func(result: Dictionary) -> Array: return result.get("slots", []))


func _show_super_contest(row: Dictionary) -> void:
	_show(Gen4SuperContestPage.new(row["contest"]))


func _show_dress_up(row: Dictionary) -> void:
	_show(Gen4DressUpPage.new(_page().data, _page().state, row["slot"], row["first"]), func(result: Dictionary) -> int: return int(result["kept"]))


func _show_library_tv(_row: Dictionary) -> void:
	_show(Gen4LibraryTv.new(_page().data))


func _show_slots(row: Dictionary) -> void:
	_show(Gen4SlotsPage.new(_page().data, _page().state, row["machine"]))


func _show_journal(_row: Dictionary) -> void:
	_show(Gen4JournalPage.new(_page().data, _page().state))


func _show_poffin_case(_row: Dictionary) -> void:
	_show(Gen4PoffinCasePage.new(_page().data, _page().state, _page().menus.party_how()))


func _show_seals(_row: Dictionary) -> void:
	_show(Gen4SealsPage.for_game(_page().data, _page().state, _page().menus.party_how()))


func _show_scratch_cards(_row: Dictionary) -> void:
	_show(Gen4ScratchCardsPage.new(_page().data, _page().state), func(result: Dictionary) -> Array: return result.get("prizes", []))


func _show_poffins(_row: Dictionary) -> void: ## Alone: a group needs other games.
	_show(Gen4PoffinHousePage.new(_page().data, _page().state))


func _show_photo(row: Dictionary) -> void:
	_show(Gen4PortraitPage.new(_page().data, row["photo"], Gen4PortraitPage.Kind.CONTEST if row["contest"] else Gen4PortraitPage.Kind.DRESS_UP, row["slot"]))


func _show_shoot(row: Dictionary) -> void:
	_show(Gen4HeartGoldShootPage.new(_page().data, _page().state, row["photo"], _page().field.clock.now))


func _show_album(_row: Dictionary) -> void:
	_show(Gen4HeartGoldAlbumPage.new(_page().data, _page().state))


func _show_pal_pad(_row: Dictionary) -> void:
	_show(Gen4PalPadPage.for_game(_page().data, _page().state))


func _show_peer_card(row: Dictionary) -> void:
	var card: Gen4TrainerCasePage = Gen4TrainerCasePage.for_game((row["peer"] as Gen4Peer).data, (row["peer"] as Gen4Peer).state)
	card.mine = false
	_show(card)


func _show_trade_room(row: Dictionary) -> void:
	_show(Gen4TradeRoomPage.for_game(_page().data, _page().state, row["peer"], _store))


func _show_record_mix(row: Dictionary) -> void:
	_show(Gen4RecordMixPage.new(_page().data, _page().state, row["peer"], _store))


func _show_spin_trade(row: Dictionary) -> void:
	_show(Gen4SpinTradePage.new(_page().data, _page().state, row["peer"], _store))


func _show_union_draw(row: Dictionary) -> void:
	_show(Gen4UnionDrawPage.new(_page().data, _page().state, row["peer"]))


func _show_vs_recorder(_row: Dictionary) -> void:
	_show(Gen4RecorderPage.new(_page().data, _page().state, _page().field.music.playing))
