class_name Gen5FieldScreens
extends RefCounted
## What takes the overworld's place on both screens: the rows of [Gen5Field] that open a page or a battle, and the answer
## each waits for. `screen` rows go to the method named after their screen. Where the scripts have not darkened the
## screens themselves, they go dark here before the page and light up after it.

const NO_MON: int = -1
const CRUISE: int = 1
const CATCH_ENDS: int = 30 ## Frames that its tune takes to go when somebody evolves next.
const WRITTEN: Dictionary[String, Gen5NamingPage.Kind] = {
	"rival": Gen5NamingPage.Kind.RIVAL, "password": Gen5NamingPage.Kind.PASSWORD, "greeting": Gen5NamingPage.Kind.GREETING,
	"thanks_phrase": Gen5NamingPage.Kind.THANKS, "happy_phrase": Gen5NamingPage.Kind.HAPPY_MESSAGE, "avenue_name": Gen5NamingPage.Kind.AVENUE,
	"avenue_title": Gen5NamingPage.Kind.AVENUE_TITLE, "avenue_message1": Gen5NamingPage.Kind.PHRASE, "avenue_message2": Gen5NamingPage.Kind.IMPRESSED,
}

const BOARD := Rect2i(1, 1, 30, 20) ## What a mission is told of on.
const BOARD_LINES: Array[Vector2i] = [Vector2i(8, 8), Vector2i(8, 40), Vector2i(16, 120), Vector2i(16, 136)]

var _page_ref: WeakRef
var _opening: Array = [] ## `[page, told]`, once the screens are dark.
var _card: Gen5SeasonCard
var _transition: Gen4BattleTransition ## Into a battle,
var _battle: Dictionary = {} ## which is made from this.
var _counter: Gen5Counter ## Join Avenue's, over the land.
var _lights: bool = false ## They light up again after it.


func _init(page: Gen5FieldPage) -> void:
	_page_ref = weakref(page)


func _page() -> Gen5FieldPage:
	return _page_ref.get_ref()


func busy() -> bool:
	return not _opening.is_empty() or _counter != null or has_screens()


func has_screens() -> bool: ## The brightness of both is its own.
	return _card != null or _transition != null


func close() -> void:
	_opening = []
	_card = null
	_transition = null
	_counter = null


func step(pad: Gen4Pad) -> void:
	if _card != null:
		_card.step(pad)
		_page().top.brightness = 0
	if _transition != null:
		_step_transition()
	if _counter != null:
		_step_counter(pad)
	if _opening.is_empty() or _page().field.fades.running():
		return
	var row: Array = _opening
	_opening = []
	_push(row[0].call(), row[1])


func _show(made: Callable, told: Callable = Callable()) -> void: ## [param made] makes the page in the dark; [param told] turns its result into the answer.
	var page: Gen5FieldPage = _page()
	page.until(func() -> Variant: return null)
	var fades: Gen5FieldFade = page.field.fades
	_lights = fades.main == 0 and fades.sub == 0
	if _lights:
		page.field.fade(true)
	_opening = [made, told]


func _push(shown: Gen4Page, told: Callable) -> void:
	var page: Gen5FieldPage = _page()
	page.open(shown, func(result: Dictionary) -> void:
		var answer: Variant = told.call(result) if told.is_valid() else null
		if answer is Gen4Page: ## Another follows.
			_push(answer, told)
			return
		if _lights:
			page.field.fade(false)
		page.answer(answer))


func on_screen(row: Dictionary) -> void:
	var name: String = "_show_" + String(row["screen"])
	if has_method(name):
		call(name, row)
	else:
		_page().lacks("screen:%s" % row["screen"])


func on_battle(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	page.until(func() -> Variant: return null)
	_battle = Gen5BattleSetup.of_field(page.field, row)
	_transition = Gen4BattleTransition.new(page, _battle["entry"]["look"], _battle)


func _step_transition() -> void:
	_transition.step()
	if not _transition.done:
		return
	_transition = null
	var page: Gen5FieldPage = _page()
	page.field.fades.hold(Gen4Page.DARK)
	page.mods.battle_begins()
	var fight: Gen4Page = Gen5TakeoverPage.of(page.data, _battle)
	page.open(fight if fight != null else Gen5BattlePage.new(page.data, page.state, _battle.merged({"white": page.top.brightness > 0})), _after_battle)


func _after_battle(result: Dictionary) -> void: ## With its screens dark still.
	var page: Gen5FieldPage = _page()
	page.mods.battle_ended(_battle, result)
	var caught: Dictionary = result.get("caught", {})
	var is_new: bool = not caught.is_empty() and not page.field.dex.has(int(caught["species"]), true)
	var box: int = page.state.free_box() if page.state.party.size() >= Gen4Mon.PARTY_SIZE else -1
	page.field.battles.take_in(result)
	var rows: Array = result.get("evolutions", [])
	Gen5CatchPage.after_battle(page, page.state, caught, is_new, box, func() -> void:
		if not caught.is_empty() and not rows.is_empty():
			page.sounds.append({"kind": "fade_out_music", "frames": CATCH_ENDS})
		Gen5EvolutionPage.after_battle(page, page.state, rows, func() -> void:
			page.sounds.append({"kind": "pop_music", "out": 6, "in": 6})
			page.answer(result)))


func _show_season(row: Dictionary) -> void: ## Over the land, which is there already.
	var page: Gen5FieldPage = _page()
	_card = Gen5SeasonCard.new(page, posmod(int(row["from"]), Gen5SeasonCard.SEASONS), int(row["to"]))
	page.until(func() -> Variant:
		if not _card.done:
			return null
		_card = null
		return true)


func _show_naming(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	var what: String = row["what"]
	var kind: Gen5NamingPage.Kind = WRITTEN.get(what, Gen5NamingPage.Kind.MON)
	var named: Dictionary = {}
	var mon: Dictionary = {}
	match what:
		"mon":
			mon = page.state.party[int(row["slot"])]
			named["mon"] = mon
		"word":
			named["mon"] = {"species": row["species"], "form": row["form"], "nickname": "", "gender": 2}
		"rival":
			named["text"] = page.state.rival_name
		_:
			named["text"] = row.get("text", "")
			if row.has("most"):
				named["length"] = row["most"]
	_show(func() -> Gen4Page: return Gen5NamingPage.new(page.data, page.state, kind, named), func(result: Dictionary) -> Variant:
		var name: String = String(result.get("name", ""))
		match what:
			"mon":
				if result.get("changed", false):
					mon["nickname"] = name
			"rival":
				page.state.rival_name = name
			_:
				return name if name != "" else null
		return int(bool(result.get("changed", false))))


func _show_hatch(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5HatchPage.new(page.data, page.state, row["egg"], row["mon"]))


func _show_trade(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5TradePage.new(page.data, row["given"], row["got"], String(row["trainer"])))


func _show_unova_link(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5KeyPage.new(page.data, page.state, int(row["key"]) as Gen5Keys.Kind))


func _show_monolith(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5EntreePage.new(page.data, page.state, page.field.powers, row),
			func(result: Dictionary) -> Variant: return null if result.is_empty() else result)


func _show_mission(row: Dictionary) -> void: ## What a mission asks for, over the land for as long as its fanfare.
	var page: Gen5FieldPage = _page()
	var talk: Gen5Talk = page.words.talk
	var board: Gen5Window = talk.panel(&"mission", BOARD, "", true)
	board.dress_up(page.data, Gen5Window.Edge.LIST)
	board.glow()
	for index: int in BOARD_LINES.size():
		Gen5Printer.new(board, Gen5Font.of(page.data), row["lines"][index], BOARD_LINES[index]).finish()
	page.until(func() -> Variant:
		if page.playing(&"fanfare"):
			return null
		talk.close_window(&"mission")
		return true)


func _show_mission_results(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5MissionResultsPage.new(page.data, page.state, row))


func _show_remember(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	var mon: Dictionary = page.state.party[int(row["slot"])]
	_show(func() -> Gen4Page: return Gen5ReminderPage.new(page.data, page.state, mon, Gen5Mon.relearner_moves(page.data, mon)),
			func(result: Dictionary) -> int: return int(not result["learned"]))


func _show_forget(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	var how: Dictionary = {"at": row["slot"], "page": 1, "locked": true, "move": row["move"]}
	_show(func() -> Gen4Page: return Gen5SummaryPage.new(page.data, page.state, how), func(result: Dictionary) -> Array:
		var slot: int = int(result.get("slot", -1))
		return [1, slot] if slot >= 0 else [0, 0])


func _show_party(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	if row["mode"] == "enter":
		_show_entry(row)
		return
	var mode: Gen4PartyPage.Mode = Gen4PartyPage.Mode.CHOOSE_NO_EGG if row["mode"] == "select" else Gen4PartyPage.Mode.CHOOSE
	var how: Dictionary = {"mode": mode}
	if row.has("moves"):
		how["lessons"] = row["moves"]
	_show(func() -> Gen4Page: return Gen5PartyPage.new(page.data, page.state, how), func(result: Dictionary) -> Array:
		var slot: int = int(result.get("slot", NO_MON)) if result.get("action", &"") not in [&"none", &"closed"] else NO_MON
		return [int(slot != NO_MON), maxi(slot, 0)])


func _show_daycare(_row: Dictionary) -> void: ## Whom to leave there.
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5PartyPage.new(page.data, page.state, {"mode": Gen4PartyPage.Mode.STORE}), func(result: Dictionary) -> Array:
		return [int(result["slot"]) if int(result.get("slot", NO_MON)) >= 0 else Gen4PartyPage.CANCEL])


func _show_entry(row: Dictionary) -> void: ## `rules` is the sheet, `list` who may be picked, `count` how many must be when the sheet does not say.
	var page: Gen5FieldPage = _page()
	var rules := Gen5Regulation.new(page.files, int(row["rules"]))
	var team: Array = page.state.extra.get("battle_box", []) if row.get("box", false) else page.state.party
	var barred: Array = row.get("barred_moves", [])
	var type: int = int(row.get("type", Gen5Tournament.ANY_TYPE))
	var how: Dictionary = {"mode": Gen4PartyPage.Mode.ENTER, "regulation": rules, "list": row.get("list", team), "limit": rules.level_total,
			"least": row.get("count", rules.fewest), "most": row.get("count", rules.most), "allowed": func(mon: Dictionary) -> bool:
				return rules.bar(mon) == Gen5Regulation.Bar.NONE and (type == Gen5Tournament.ANY_TYPE or type in Gen5Mon.types(page.data, mon)) \
						and not (mon["moves"] as Array).any(func(move: Variant) -> bool: return int(move) in barred)}
	_show(func() -> Gen4Page: return Gen5PartyPage.new(page.data, page.state, how), func(result: Dictionary) -> Variant: return result.get("slots"))


func _show_bag(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5BagPage.new(page.data, page.state, {"mode": row["mode"]}), func(result: Dictionary) -> Array:
		var item: int = int(result.get("item", 0))
		return [int(item != 0), item])


func _show_town_map(_row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	page.field.store()
	_show(func() -> Gen4Page: return Gen5TownMapPage.new(page.data, page.state, {"fly": true}), func(result: Dictionary) -> Array:
		return [int(result["action"] == &"fly"), int(result.get("zone", 0))])


func _show_box(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5BoxPage.new(page.data, page.state, {"mode": int(row["mode"])}), func(_result: Dictionary) -> int:
		Gen4ChatotCry.forget(page.state)
		return 1)


func _show_xtransceiver(row: Dictionary) -> void:
	var field: Gen5Field = _page().field
	var call: int = int(row["call"])
	var other: bool = bool(row["other_colors"])
	_show(func() -> Gen4Page: return Gen5CallPage.new(field, true, other) if call < 0 else Gen5XtransceiverPage.new(field, call, other))


func _show_words(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	var how: Dictionary = {"many": row["many"]}
	if how["many"] == 0:
		how["sentence"] = Gen5Sentence.kept(page.data, page.state, str(row["about"]))
	_show(func() -> Gen4Page: return Gen5WordsPage.new(page.data, page.state, how), func(result: Dictionary) -> Variant:
		return (result["sentence"] as Gen5Sentence).row() if result.has("sentence") else result.get("words"))


func _show_diploma(row: Dictionary, is_national: bool = false) -> void: ## With a value it was given before.
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5DiplomaPage.new(page.data, page.state, is_national, int(row["value"]) == 0))


func _show_national_diploma(row: Dictionary) -> void:
	_show_diploma(row, true)


func _show_subway_map(_row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5PlacardPage.new(page.data, page.state))


func _show_tube_board(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5PlacardPage.new(page.data, page.state, int(row["value"])))


func _show_trial_house(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5TestResultPage.new(page.data, page.state, row))


func _show_tournament_tree(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5BracketPage.new(page.data, page.state, row))


func _show_tournament_wins(_row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5WinsPage.new(page.data, page.state), func(result: Dictionary) -> int: return int(result["choice"]))


func _show_mailbox(_row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5MailboxPage.new(page.data, page.state), func(result: Dictionary) -> int: return int(result.has("closed")))


func _show_hall_of_fame(_row: Dictionary) -> void: ## The League's own.
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5ChampionPage.new(page.data, page.state))


func _show_records(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5HallOfFameRecordsPage.new(page.data, page.state, clampi(int(row["mode"]), 0, 1)),
		func(result: Dictionary) -> int: return int(result.has("closed")))


func _show_subway_records(_row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5SubwayRecordsPage.new(page.data))


func _show_studio_films(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(
		func() -> Gen4Page: return Gen5FilmBookPage.new(page.data, page.state, row["films"], row["shot"]),
		func(result: Dictionary) -> Variant: return result.get("film"))


func _show_studio_records(_row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(
		func() -> Gen4Page: return Gen5FilmRecordsPage.new(page.data, page.state),
		func(result: Dictionary) -> Variant: return result.get("films"))


func _show_studio_theater(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(
		func() -> Gen4Page: return Gen5FilmTheaterPage.new(page.data, page.state, row["shown"], row["replace"]),
		func(result: Dictionary) -> Variant: return result.get("slot"))


func _show_film(row: Dictionary) -> void:
	var film := Gen5FilmShow.new(_page().field, row)
	_show(func() -> Gen4Page: return film.title(), func(result: Dictionary) -> Variant: return film.next(result))


func _show_dress_up(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	var record: Dictionary = page.state.extra.get(Gen5Musical.RECORD, {})
	var first_visit: bool = not record.get("visited", false)
	record["visited"] = true
	_show(func() -> Gen4Page: return Gen5DressingRoomPage.new(page.data, page.state.party[int(row["slot"])], row, first_visit),
			func(result: Dictionary) -> Array: return result["worn"])


func _show_musical_stage(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5MusicalPage.new(page.data, row), func(result: Dictionary) -> Array: return result["liked"])


func _show_musical_photo(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(
		func() -> Gen4Page: return Gen5MusicalPhotoPage.new(page.data, row, int(page.state.options["text_speed"])),
		func(result: Dictionary) -> bool: return result.get("keep", false))


func _show_avenue_shop(row: Dictionary) -> void:
	_open_counter(Gen5AvenueTill.new(_page(), _page().field, row))


func _show_avenue_people(row: Dictionary) -> void:
	_open_counter(Gen5AvenueCounter.new(_page(), _page().field, row))


func _show_avenue_order(row: Dictionary) -> void:
	_open_counter(Gen5AvenueOrder.new(_page(), _page().field, row))


func _show_avenue_records(row: Dictionary) -> void:
	_open_counter(Gen5AvenueRecords.new(_page(), _page().words.talk, row))


func _open_counter(counter: Gen5Counter) -> void:
	_page().until(func() -> Variant: return null)
	_counter = counter


func _step_counter(pad: Gen4Pad) -> void:
	_counter.step(pad)
	if _counter.done:
		var answer: Variant = _counter.answer
		_counter = null
		_page().answer(answer)


func _show_manual(_row: Dictionary) -> void:
	_show(
		func() -> Gen4Page: return Gen5ManualPage.new(_page().data, _page().state),
		func(result: Dictionary) -> Variant: return 0 if result.get("closed", false) else 1)


func _show_starters(_row: Dictionary) -> void: ## The scripts light the screens again.
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5StarterPage.new(page.data), func(result: Dictionary) -> int: return int(result["choice"]))


func _show_demo(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5DemoPage.new(page.data, page.state, int(row["demo"]), int(row.get("value", 0)), page.field.clock))


func _show_royal_unova(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5DemoPage.new(page.data, page.state, CRUISE, 0, page.field.clock, int(row["from"])), func(result: Dictionary) -> int:
		return int(result["frame"]))


func _show_credits(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page: return Gen5CreditsPage.new(page.data, page.state, row["skippable"]))


func _show_the_end(_row: Dictionary) -> void:
	_show_ending(Gen5EndingPage.Kind.THE_END)


func _show_defeat(_row: Dictionary) -> void:
	_show_ending(Gen5EndingPage.Kind.DEFEAT)


func _show_save_after(row: Dictionary) -> void:
	var page: Gen5FieldPage = _page()
	var now: Dictionary = page.field.clock.now.call()
	page.field.roamers.return_beaten()
	page.field.memory[Gen5FieldStory.CROWNED] = page.field.clock.seconds()
	Gen5EndingPage.crown(page.state, page.field.family, [now.year, now.month, now.day, now.hour, now.minute], row["league"])
	_show_ending(Gen5EndingPage.Kind.SAVE)


func _show_ending(kind: Gen5EndingPage.Kind) -> void:
	var page: Gen5FieldPage = _page()
	_show(func() -> Gen4Page:
		var shown := Gen5EndingPage.new(page.data, page.state, kind)
		shown.keep = page.store
		shown.home = page.field.story.refuge() == Gen5Refuges.HOME
		return shown)
