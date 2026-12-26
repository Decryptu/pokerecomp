class_name Gen4SummaryPage
extends Gen4Page

## Sinnoh's Pokémon summary (`applications/pokemon_summary_screen`): eight pages about one Pokémon of a
## list, the choice of a move to forget, and what a Poffin did.

const Page := Gen4SummaryRules.Page
const Mode := Gen4SummaryRules.Mode
enum Member { TILES = 0, COLOURS = 1, PAGES = 3, PANELS = 11, CHOICES = 12 } ## Of the pages' maps, the first; the two of a choice follow each other.
enum Layer { PANEL = 2, PAGE = 3 }
enum Entry { DETAILS = 129, CHOOSE = 155, CONTEST_DETAILS = 158, CONTEST_CHOOSE = 159, SWITCH = 152, EXIT = 161, FEED = 163, RIBBON = 180, RIBBON_CLOSE = 181, NOTHING = 177, FULL = 178 }
const RAISED: Array[int] = [172, 174, 175, 176, 173] ## By condition, the entry that says it rose.
const HEALTH_BAR: Array[int] = [24, 6, 6] ## Place and length in tiles.
const EXP_BAR: Array[int] = [23, 23, 7]
const HEALTH_TILES: Dictionary = {Gen4PartyPanels.Icon.YELLOW: 0xA0E0, Gen4PartyPanels.Icon.RED: 0xA100} ## With their palette; green ones for the rest.
const HEALTH_TILE: int = 0xA0C0
const EXP_TILE: int = 0xAC
const HEARTS := Vector2i(2, 47)
const HEART_TILES: Array[int] = [0x12E, 0x12C] ## Empty and full.
const PANEL_AWAY: int = 136 ## Where the panel of a move's details waits, beside the screen.
const PANEL_STEP: int = 64
const CONTEST_PANEL: int = 256
const RIBBON_PANEL := Vector2i(256, 56)
const RIBBON_STEP: int = 16

var state: Gen4State
var how: Dictionary = {} ## `list` in place of the party, `at`, `locked`, `move`, `feed`, `poffin` and `pages`: see [method open_for].
var list: Array
var at: int
var mode: Mode
var pages: Array[int]
var page: int
var cursor: int = 0 ## Among the moves.
var marks: Gen4SummaryMarks
var condition: Gen4SummaryCondition
var ribbons: Gen4SummaryRibbons
var buttons: Gen4SummaryButtons
var sheets: Gen4SummarySheets
var _now := Callable()
var _moved: int = 0 ## The move on its way to another place.
var _leaving: bool = false
var _raised: Array[int] = []
var _box: Gen4Window ## What a Poffin did.


## The summary of [param data]'s region. [param how] may hold:
## `list` records in place of the party, `at` the first shown, `locked` when moves keep their order,
## `move` one that wants a place (0 to choose any), `feed` to choose who eats a Poffin, `poffin` its six
## flavours to show what it does, and `pages` the only [enum Gen4SummaryRules.Page]s to show. Johto has
## no Poffins (`contests` shows their pages whether or not a hall was visited), and takes `box` when the list is one (any of more than six is) and the `day` of the month.
## The page answers `at`, with `slot` (-1 for none) when a move was asked for and `fed` when feeding.
static func open_for(game_data: GameData, game_state: Gen4State, options: Dictionary = {}) -> Gen4Page:
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4HeartGoldSummaryPage.new(game_data, game_state, options)
	return Gen4SummaryPage.new(game_data, game_state, options)


func _init(game_data: GameData, game_state: Gen4State, options: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	how = options
	list = how.get("list", state.party)
	at = clampi(int(how.get("at", 0)), 0, maxi(list.size() - 1, 0))
	mode = Gen4SummaryRules.mode_of(how)
	pages = Gen4SummaryRules.pages(how, bool(how.get("contests", state.flag(Gen4SummaryRules.CONTEST_HALL))))
	page = Gen4SummaryRules.first_page(mode, bool(mon()["egg"]))
	_open_screens()
	_show_mon()
	_show_page(true)
	if mode == Mode.SELECT:
		_open_choice()
	fade(DARK, 0, 6, 1, _started)


func mon() -> Dictionary:
	return list[at]


func step(pad: Gen4Pad) -> void:
	if not fading() and _now.is_valid():
		_now.call(pad)
	for screen: Gen4Surface in [top, bottom]:
		screen.step_sprites()
	condition.step()
	marks.step()


func _started() -> void:
	_cry()
	_now = {Mode.SELECT: _choose, Mode.CHANGE: _wait_to_feed}.get(mode, _browse)


func _answer(more: Dictionary = {}) -> void:
	_now = Callable()
	var answer: Dictionary = {"at": at}
	if mode == Mode.FEED:
		answer["fed"] = false
	answer.merge(more, true)
	leave(answer)


# --- Drawing --------------------------------------------------------------------------------------------------

func _open_screens() -> void:
	top.colours.load(files, Gen4SummaryMarks.ARCHIVE, Member.COLOURS)
	var back: Gen4Layer = top.layer(Layer.PAGE)
	back.load_tiles(files, Gen4SummaryMarks.ARCHIVE, Member.TILES)
	var panel: Gen4Layer = top.layer(Layer.PANEL)
	panel.resize(64, 64)
	panel.load_tiles(files, Gen4SummaryMarks.ARCHIVE, Member.TILES)
	panel.load_map(files, Gen4SummaryMarks.ARCHIVE, Member.PANELS)
	panel.scroll = Vector2i(PANEL_AWAY, 0)
	top.set_priority(Layer.PANEL, 1)
	marks = Gen4SummaryMarks.new(data, top)
	condition = Gen4SummaryCondition.new(marks)
	ribbons = Gen4SummaryRibbons.new(marks)
	sheets = Gen4SummarySheets.new(data, state, top)
	top.set_priority(Gen4SummarySheets.LAYER, 0)
	buttons = Gen4SummaryButtons.new(data, bottom, pages, mode in [Mode.NORMAL, Mode.LOCKED])


func _show_mon() -> void:
	marks.show_mon(mon())
	ribbons.owned = Gen4SummaryRules.ribbons(files, mon())
	sheets.show_name(mon())
	sheets.show_level(mon())
	sheets.show_item(mon())


func _show_page(afresh: bool) -> void: ## [param afresh] unless it is the same page for another Pokémon.
	marks.show_tabs(Gen4SummaryRules.shown(pages, bool(mon()["egg"])), page, pages.size() > 1)
	marks.hide_button()
	marks.hide_moves()
	ribbons.hide()
	sheets.show_page(page, mon())
	if afresh:
		var first: int = Member.PAGES + page
		if mode == Mode.SELECT and _wanted() != 0:
			first = Member.CHOICES + int(page == Page.CONTEST)
		top.layer(Layer.PAGE).load_map(files, Gen4SummaryMarks.ARCHIVE, first)
	_show_kind_of_page(afresh)
	var prompt: int = _prompt()
	if prompt != 0:
		sheets.prompt(prompt)
		marks.show_button(Gen4SummarySheets.PROMPT)


func _show_kind_of_page(afresh: bool) -> void:
	if mode in [Mode.FEED, Mode.CHANGE]:
		sheets.show_food(mon())
	if page != Page.CONDITION:
		condition.hide()
	match page:
		Page.INFO:
			marks.show_types(Gen4Mon.types(data, mon()), false)
			_show_exp()
		Page.SKILLS:
			_show_health()
		Page.CONDITION:
			condition.show_mon(mon()["contest"], afresh)
		Page.BATTLE, Page.CONTEST:
			marks.show_moves(_moves(), page == Page.CONTEST)
		Page.RIBBONS:
			ribbons.show_page()


func _prompt() -> int: ## The entry beside the A button, 0 where it does nothing.
	var choosing: bool = mode == Mode.SELECT
	match page:
		Page.BATTLE:
			return Entry.CHOOSE if choosing else Entry.DETAILS
		Page.CONTEST:
			return Entry.CONTEST_CHOOSE if choosing else Entry.CONTEST_DETAILS
		Page.CONDITION:
			return Entry.FEED if mode == Mode.FEED else 0
		Page.RIBBONS:
			return Entry.RIBBON if not ribbons.owned.is_empty() else 0
		Page.EXIT:
			return Entry.EXIT
	return 0


func _show_health() -> void:
	var now: int = int(mon()["hp"])
	var most: int = Gen4Mon.max_hp(mon())
	var wide: int = HEALTH_BAR[2] * Nds2d.TILE
	_show_bar(HEALTH_BAR, HEALTH_TILES.get(Gen4PartyPanels.health(now, most, wide), HEALTH_TILE), Gen4PartyPanels.filled(now, most, wide))


func _show_exp() -> void:
	_show_bar(EXP_BAR, EXP_TILE, Gen4SummaryRules.exp_filled(data, mon(), EXP_BAR[2] * Nds2d.TILE))


func _show_bar(bar: Array[int], tile: int, pixels: int) -> void:
	for index: int in bar[2]:
		top.layer(Layer.PAGE).put_entry(bar[0] + index, bar[1], tile + clampi(pixels - index * Nds2d.TILE, 0, Nds2d.TILE))


# --- Turning pages --------------------------------------------------------------------------------------------

func _browse(pad: Gen4Pad) -> void: ## `HandleInput_Main`
	if _leaving:
		_answer()
	elif pad.again(PokeButton.LEFT) or pad.again(PokeButton.RIGHT):
		_turn(-1 if pad.again(PokeButton.LEFT) else 1)
	elif pad.again(PokeButton.UP) or pad.again(PokeButton.DOWN):
		_change_mon(-1 if pad.again(PokeButton.UP) else 1)
	elif pad.hit(PokeButton.B):
		sound(&"SEQ_SE_DP_DECIDE")
		_answer()
	elif pad.hit(PokeButton.A):
		_press()
	elif buttons.press(pad):
		_now = _start_button


func _turn(by: int) -> void:
	var to: int = Gen4SummaryRules.turned(pages, bool(mon()["egg"]), page, by)
	if mode in [Mode.NORMAL, Mode.LOCKED] and signi(to - page) != by and Gen4SummaryExtra.between(self, mon(), by, _go.bind(to)):
		return
	if to != page:
		sound(&"SEQ_SE_DP_SELECT5")
		buttons.reset()
		_go(to)


func _go(to: int) -> void: ## `SetupPageFromSubscreenButton`
	if to == page:
		return
	if mode == Mode.SELECT:
		sheets.hide_details(page)
	page = to
	_show_page(true)
	if mode == Mode.SELECT:
		_show_choice()


func _change_mon(by: int) -> void:
	var to: int = Gen4SummaryRules.next_mon(list, at, by, mode != Mode.FEED and page in Gen4SummaryRules.EGG_PAGES)
	if to >= 0:
		at = to
		_show_mon()
		_show_page(false)
		_cry()


func _cry() -> void:
	var delay: int = marks.move_picture(mon())
	if not bool(mon()["egg"]):
		sounds.append({"kind": "cry", "species": int(mon()["species"]), "form": int(mon()["form"]), "delay": delay})


func _press() -> void:
	match page:
		Page.CONDITION:
			if mode == Mode.FEED:
				sound(&"SEQ_SE_DP_DECIDE")
				_feed()
		Page.BATTLE, Page.CONTEST:
			sound(&"SEQ_SE_DP_SYU01")
			_now = _open_details
		Page.RIBBONS:
			if not ribbons.owned.is_empty():
				sound(&"SEQ_SE_DP_DECIDE")
				_now = _open_ribbons
		Page.EXIT:
			sound(&"SEQ_SE_DP_DECIDE")
			_answer()


func _start_button(_pad: Gen4Pad) -> void:
	sound(&"SEQ_SE_DP_BUTTON9")
	buttons.start()
	var to: int = buttons.pressed
	_leaving = to == Page.EXIT
	if to in Gen4SummaryRules.shown(pages, bool(mon()["egg"])):
		_go(to)
	_now = _wait_for_button


func _wait_for_button(pad: Gen4Pad) -> void:
	if buttons.step(pad, bool(mon()["egg"]) and buttons.pressed not in Gen4SummaryRules.EGG_PAGES):
		_now = _browse


# --- Moves ----------------------------------------------------------------------------------------------------

func _wanted() -> int:
	return int(how.get("move", 0))


func _moves() -> Array: ## By place, the new one in the fifth.
	return Gen4SummaryRules.moves_by_place(mon(), _wanted())


func _open_details(_pad: Gen4Pad) -> void: ## `SetupBattleMoveInfo` and `SetupContestMoveInfo`
	top.layer(Layer.PANEL).scroll = Vector2i(PANEL_AWAY, CONTEST_PANEL if page == Page.CONTEST else 0)
	_show_hearts(0)
	marks.show_arrows(false)
	marks.hide_button()
	sheets.hide([Gen4SummarySheets.LEVEL, Gen4SummarySheets.ITEM, Gen4SummarySheets.ITEM_NAME, Gen4SummarySheets.PROMPT])
	cursor = 0
	_now = _slide_in


func _slide_in(_pad: Gen4Pad) -> void:
	var panel: Gen4Layer = top.layer(Layer.PANEL)
	if panel.scroll.x == 0:
		if mode != Mode.LOCKED:
			sheets.prompt(Entry.SWITCH)
			marks.show_button(Gen4SummarySheets.PROMPT)
		_show_choice()
		_now = _look
	else:
		panel.scroll.x = 0 if panel.scroll.x <= PANEL_STEP else panel.scroll.x - PANEL_STEP


func _close_details(_pad: Gen4Pad) -> void:
	marks.hide_moves()
	marks.show_moves(_moves(), page == Page.CONTEST)
	marks.hide_cursor()
	marks.hide_button()
	_show_hearts(0)
	sheets.hide([Gen4SummarySheets.PROMPT, Gen4SummarySheets.CANCEL])
	sheets.hide_details(page)
	_now = _slide_out


func _slide_out(_pad: Gen4Pad) -> void:
	var panel: Gen4Layer = top.layer(Layer.PANEL)
	if panel.scroll.x == PANEL_AWAY:
		sheets.show_level(mon())
		sheets.show_item(mon())
		_show_prompt_again()
		_now = _browse
	else:
		panel.scroll.x = PANEL_AWAY if panel.scroll.x >= PANEL_STEP * 2 else panel.scroll.x + PANEL_STEP


func _show_prompt_again() -> void:
	sheets.prompt(_prompt())
	marks.show_button(Gen4SummarySheets.PROMPT)
	marks.show_arrows(pages.size() > 1)


func _open_choice() -> void: ## `SetupMoveInfoNoTransition`
	sheets.hide([Gen4SummarySheets.LEVEL, Gen4SummarySheets.ITEM, Gen4SummarySheets.ITEM_NAME])
	top.layer(Layer.PANEL).scroll = Vector2i.ZERO
	_show_choice()


func _show_choice() -> void: ## All that is round the moves while one is looked at.
	top.layer(Layer.PANEL).scroll.y = CONTEST_PANEL if page == Page.CONTEST else 0
	sheets.show_last(mon(), _wanted())
	marks.show_icon(page)
	if page == Page.CONTEST:
		marks.show_dots(mon()["contest"])
	else:
		marks.show_types(Gen4Mon.types(data, mon()), true)
	_show_move()


func _show_move() -> void: ## `UpdateMoveAttributes`
	var move: int = _moves()[cursor]
	marks.show_cursor(cursor)
	sheets.show_details(page, move)
	if page == Page.CONTEST:
		_show_hearts(Gen4SummaryRules.hearts(files, int(data.move(move)["contest_effect"])) if move != 0 else 0)
	else:
		marks.show_class(move)


func _show_hearts(full: int) -> void:
	for index: int in Gen4SummaryRules.MOST_HEARTS:
		var tile: int = HEART_TILES[int(index < full)]
		for part: int in 4:
			var spot := HEARTS + Vector2i(index * 2 + part % 2, part / 2)
			var panel: Gen4Layer = top.layer(Layer.PANEL)
			panel.put_entry(spot.x, spot.y, panel.entries[spot.y * panel.size.x + spot.x] & ~0x3FF | tile + part % 2 + part / 2 * 32)


func _move_cursor(pad: Gen4Pad) -> bool: ## Whether an arrow was for that.
	if not pad.hit(PokeButton.UP) and not pad.hit(PokeButton.DOWN):
		return false
	var to: int = Gen4SummaryRules.next_move(_moves(), cursor, -1 if pad.hit(PokeButton.UP) else 1)
	if to != cursor:
		cursor = to
		sound(&"SEQ_SE_DP_SELECT")
		_show_move()
	return true


func _look(pad: Gen4Pad) -> void: ## `HandleInput_MoveDetails`
	if _move_cursor(pad):
		return
	if pad.hit(PokeButton.B) or pad.hit(PokeButton.A) and cursor == Gen4SummaryRules.LAST_MOVE:
		sound(&"SEQ_SE_DP_SYU01")
		_now = _close_details
	elif pad.hit(PokeButton.A) and mode != Mode.LOCKED:
		sound(&"SEQ_SE_DP_DECIDE")
		marks.mark_moved(true)
		_moved = cursor
		_now = _swap


func _swap(pad: Gen4Pad) -> void: ## `HandleInput_MoveSwap`
	if _move_cursor(pad) or not pad.hit(PokeButton.A) and not pad.hit(PokeButton.B):
		return
	sound(&"SEQ_SE_DP_DECIDE")
	marks.mark_moved(false)
	if pad.hit(PokeButton.A) and cursor != Gen4SummaryRules.LAST_MOVE and cursor != _moved:
		Gen4Mon.swap_moves(mon(), cursor, _moved)
		marks.show_moves(_moves(), page == Page.CONTEST)
		sheets.show_move(cursor, mon())
		sheets.show_move(_moved, mon())
		_show_move()
	_now = _look


func _choose(pad: Gen4Pad) -> void: ## `HandleInput_SelectMove`
	if pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT):
		_turn(-1 if pad.hit(PokeButton.LEFT) else 1)
	elif _move_cursor(pad):
		return
	elif pad.hit(PokeButton.A):
		sound(&"SEQ_SE_DP_DECIDE")
		if cursor != Gen4SummaryRules.LAST_MOVE and not Gen4SummaryRules.can_forget(data, _moves()[cursor], _wanted()):
			marks.show_class(0)
			_show_hearts(0)
			sheets.refuse(page)
			_now = _refused
		else:
			_answer({"slot": cursor if cursor != Gen4SummaryRules.LAST_MOVE else -1})
	elif pad.hit(PokeButton.B):
		sound(&"SEQ_SE_DP_DECIDE")
		_answer({"slot": -1})


func _refused(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		_show_move()
		_now = _choose


# --- Ribbons --------------------------------------------------------------------------------------------------

func _open_ribbons(_pad: Gen4Pad) -> void: ## `SetupRibbonInfo`
	top.layer(Layer.PANEL).scroll = Vector2i(RIBBON_PANEL.x, 0)
	marks.show_arrows(false)
	marks.hide_button()
	sheets.hide([
		Gen4SummarySheets.ITEM, Gen4SummarySheets.ITEM_NAME, Gen4SummarySheets.RIBBON_LABEL, Gen4SummarySheets.RIBBON_COUNT, Gen4SummarySheets.PROMPT,
	])
	_now = _ribbons_in


func _ribbons_in(_pad: Gen4Pad) -> void:
	var panel: Gen4Layer = top.layer(Layer.PANEL)
	if panel.scroll.y == RIBBON_PANEL.y:
		sheets.prompt(Entry.RIBBON_CLOSE)
		marks.show_button(Gen4SummarySheets.PROMPT)
		ribbons.look()
		_show_ribbon()
		_now = _look_at_ribbons
	else:
		panel.scroll.y = RIBBON_PANEL.y if panel.scroll.y >= RIBBON_STEP * 3 else panel.scroll.y + RIBBON_STEP


func _show_ribbon() -> void:
	sheets.show_ribbon(ribbons.owned[ribbons.index()], ribbons.index(), ribbons.owned.size())


func _look_at_ribbons(pad: Gen4Pad) -> void:
	for row: Array in [[PokeButton.LEFT, Vector2i.LEFT], [PokeButton.RIGHT, Vector2i.RIGHT], [PokeButton.UP, Vector2i.UP], [PokeButton.DOWN, Vector2i.DOWN]]:
		if pad.again(row[0]):
			if ribbons.move(row[1]):
				sound(&"SEQ_SE_DP_SELECT")
				_show_ribbon()
			return
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		sound(&"SEQ_SE_DP_DECIDE")
		_now = _close_ribbons


func _close_ribbons(_pad: Gen4Pad) -> void:
	sheets.hide([Gen4SummarySheets.RIBBON_INDEX, Gen4SummarySheets.RIBBON_NAME, Gen4SummarySheets.RIBBON_TEXT, Gen4SummarySheets.PROMPT])
	marks.hide_button()
	ribbons.show_page()
	_now = _ribbons_out


func _ribbons_out(_pad: Gen4Pad) -> void:
	var panel: Gen4Layer = top.layer(Layer.PANEL)
	if panel.scroll.y == 0:
		sheets.show_item(mon())
		sheets.show_ribbon_count(mon())
		_show_prompt_again()
		_now = _browse
	else:
		panel.scroll.y = 0 if panel.scroll.y <= RIBBON_STEP / 2 else panel.scroll.y - RIBBON_STEP


# --- Poffins --------------------------------------------------------------------------------------------------

func _say(entry: int) -> void: ## `PokemonSummaryScreen_PrintPoffinFeedMsg`
	if _box == null:
		_box = top.window(Gen4SummarySheets.LAYER, Gen4SummarySheets.MESSAGE)
		_box.palette.put(Gen4Font.battle_colours(data))
		_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_box.fill(Gen4Font.PAPER)
	_box.write(Gen4Font.of(data, Gen4Font.MESSAGE), sheets.text.entries[entry])


func _feed() -> void: ## `TryFeedPoffin`
	if int(mon()["contest"][Gen4SummaryRules.FLAVORS]) == Gen4SummaryRules.MOST:
		_say(Entry.FULL)
		_now = _wait_to_leave
	else:
		_answer({"fed": true})


func _wait_to_leave(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		_answer()


func _wait_to_feed(pad: Gen4Pad) -> void: ## `SetupPoffinFeedConditionPage`
	if not pad.hit(PokeButton.A) and not pad.hit(PokeButton.B):
		return
	_raised = Gen4SummaryRules.feed(mon(), how["poffin"])
	if _raised.is_empty():
		_say(Entry.NOTHING)
		_now = _wait_to_leave
	else:
		condition.show_mon(mon()["contest"], false)
		condition.show_raised(_raised)
		_now = _tell_raised


func _tell_raised(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		_say(RAISED[_raised.pop_front()])
		if _raised.is_empty():
			_now = _wait_to_leave
