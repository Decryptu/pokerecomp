class_name Gen4HeartGoldSummaryPage
extends Gen4Page

## Johto's Pokémon summary (`unk_02088288.s`): three sheets that fill both screens, the moves' details
## and the ribbons sliding in on the lower one, and buttons to touch for everything. Its options and
## its answers are those of [method Gen4SummaryPage.open_for], which chooses it.

const Sheet := Gen4HeartGoldSummarySheets.Sheet
const Mode := Gen4SummaryRules.Mode
const OWN: StringName = Gen4HeartGoldSummaryMarks.OWN
enum Member {
	COLOURS = 0, TILES_BELOW = 1, TILES = 2, UNATHLETIC = 11, PANEL_TILES = 20, PANELS = 21, FORGET = 69, NEW_MOVE = 70, SWITCH = 71, NO_SWITCH = 72, BOXED = 73, UP = 74, DOWN = 75,
	WITHOUT_RIBBONS = 77,
}
enum Below { TEXT, PANEL, PAGE } ## The lower screen's layers.
const PAGE_ABOVE: int = 3 ## The upper's.
const MAPS: Array = [[13, 12, 14], [19, 17, 18], [10, 9, 9]] ## By sheet: above, below, and below with no other to turn to.
const PAGES: Array = [ ## Those of Sinnoh that each sheet stands for.
	[Gen4SummaryRules.Page.INFO, Gen4SummaryRules.Page.MEMO], [Gen4SummaryRules.Page.SKILLS, Gen4SummaryRules.Page.BATTLE], [Gen4SummaryRules.Page.RIBBONS],
]
const ATHLETIC: int = 0x982 ## The flag of having been to the Pokéathlon Dome.
const SHUTTER: int = 8 ## `FADE_TYPE_CAMERA_SHUTTER_CLOSE`
const HEALTH_BAR: Array[int] = [10, 5, 6] ## Place and length in tiles.
const HEALTH_TILES: Dictionary = {Gen4PartyPanels.Icon.YELLOW: 0xF0B7, Gen4PartyPanels.Icon.RED: 0xF0D7} ## With their palette; green ones for the rest.
const HEALTH_TILE: int = 0xF097
const EXP_BAR: Array[int] = [9, 19, 7]
const EXP_TILE: int = 0xE037
const DETAILS: int = 0x80 ## How far the panel of a move's details is moved to show it.
const DETAILS_STEP: int = 0x40
const RIBBONS: int = 0x48
const RIBBONS_STEP: int = 0x24
const FORGET_CORNER := Vector2i(0, 18)
const SWITCH_CORNER := Vector2i(1, 16)
const BOX_CORNER := Vector2i(20, 4)
const ARROW_CORNERS: Array[Vector2i] = [Vector2i(24, 5), Vector2i(24, 13)]
const ARROW_SIZE := Vector2i(6, 3)
const BLANK: int = 0x3006 ## The tile of nothing where a fifth move would be.
const NEW_MOVE_AREA := Rect2i(0, 18, 17, 6)
const CANCEL_BUTTON := Rect2i(23, 20, 9, 4)
const FORGET_BUTTON := Rect2i(1, 19, 15, 4)
const SWITCH_BUTTON := Rect2i(1, 17, 10, 2)
const CLOSE_BUTTON := Rect2i(26, 29, 6, 4) ## Of the panel of ribbons.
const PRESSED_ROW: int = 1 ## The palette of a button that is down, and of one that is up again.
const RELEASED_ROW: int = 0
const RELEASED: int = 5 ## The step a button comes up on, and the one it does something on.
const DONE: int = 7
const TOUCH_TABS: Array[Rect2i] = [Rect2i(2, 165, 43, 26), Rect2i(48, 165, 48, 26), Rect2i(99, 165, 41, 26)]
const TOUCH_CANCEL := Rect2i(189, 165, 61, 26)
const TOUCH_PARTY: Array[Rect2i] = [
	Rect2i(165, 38, 38, 28), Rect2i(205, 46, 38, 28), Rect2i(165, 70, 38, 28), Rect2i(205, 78, 38, 28), Rect2i(165, 102, 38, 28), Rect2i(205, 110, 38, 28),
]
const TOUCH_ARROWS: Array[Rect2i] = [Rect2i(192, 40, 47, 23), Rect2i(192, 104, 47, 23)]
const TOUCH_MOVES: Array[Rect2i] = [Rect2i(8, 8, 119, 31), Rect2i(8, 40, 119, 31), Rect2i(8, 72, 119, 31), Rect2i(8, 104, 119, 31)]
const TOUCH_BACK := Rect2i(190, 165, 59, 23)
const TOUCH_SWITCH := Rect2i(8, 136, 79, 15)
const TOUCH_FIFTH := Rect2i(8, 152, 119, 31) ## The new move, then the button that forgets one for it.
const TOUCH_RIBBONS: Array[Rect2i] = [
	Rect2i(16, 8, 31, 31), Rect2i(48, 8, 31, 31), Rect2i(80, 8, 32, 31), Rect2i(16, 48, 31, 31), Rect2i(48, 48, 31, 31), Rect2i(80, 48, 32, 31),
	Rect2i(16, 88, 31, 31), Rect2i(48, 88, 31, 31), Rect2i(80, 88, 32, 31),
]
const TOUCH_SCROLL: Array[Rect2i] = [Rect2i(116, 12, 23, 39), Rect2i(116, 76, 23, 39)]
const TOUCH_CLOSE := Rect2i(208, 176, 47, 15)

var state: Gen4State
var how: Dictionary = {}
var list: Array
var at: int
var boxed: bool ## Out of a box: arrows in place of the party.
var mode: Mode
var sheets: Array[int] = [] ## Those the caller lets see.
var sheet: Sheet
var cursor: int = 0 ## Among the moves.
var marks: Gen4HeartGoldSummaryMarks
var ribbons: Gen4HeartGoldSummaryRibbons
var words: Gen4HeartGoldSummarySheets
var _now := Callable()
var _after := Callable() ## What a button does once it has come up.
var _button: Rect2i
var _button_layer: Gen4Layer
var _button_steps: int = 0
var _moved: int = 0 ## The move on its way to another place.
var _closing: bool = false


func _init(game_data: GameData, game_state: Gen4State, options: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	how = options
	list = how.get("list", state.party)
	at = clampi(int(how.get("at", 0)), 0, maxi(list.size() - 1, 0))
	boxed = bool(how.get("box", list.size() > Gen4SummaryRules.PARTY))
	mode = Mode.SELECT if how.has("move") else Mode.LOCKED if bool(how.get("locked", false)) else Mode.NORMAL
	sheets.assign(shown_sheets(how))
	sheet = Sheet.MOVES if mode == Mode.SELECT else Sheet.NOTES
	_open_screens()
	marks.show_party(list, at, boxed)
	_show_mon()
	_show_sheet()
	if mode == Mode.SELECT:
		_show_choice()
	else:
		marks.frame_party(at, boxed)
	fade(DARK, 0, 6, 1, _started)


static func shown_sheets(options: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var wanted: Array = options.get("pages", Gen4SummaryRules.Page.values())
	for index: int in PAGES.size():
		if options.has("move"):
			if index == Sheet.MOVES:
				out.append(index)
		elif PAGES[index].any(func(page: int) -> bool: return page in wanted):
			out.append(index)
	return out


func mon() -> Dictionary:
	return list[at]


func step(pad: Gen4Pad) -> void:
	if not fading() and _now.is_valid():
		_now.call(pad)
	if _closing:
		bottom.brightness = Gen4Wipe.brightness(0, DARK, mini(_fade_step + 1, _fade_steps), _fade_steps)
	for screen: Gen4Surface in [top, bottom]:
		screen.step_sprites()
	marks.step()


func _started() -> void:
	_cry()
	_now = _choose if mode == Mode.SELECT else _browse


func _answer(more: Dictionary = {}) -> void: ## `App_StartScreenFade`: a shutter above while it gets dark below.
	_now = Callable()
	_closing = true
	var answer: Dictionary = {"at": at}
	answer.merge(more, true)
	wipe(true, SHUTTER, 6, 1, false, finish.bind(answer), [top] as Array[Gen4Surface])


# --- Drawing --------------------------------------------------------------------------------------------------

func _open_screens() -> void:
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.load(files, OWN, Member.COLOURS)
	top.layer(PAGE_ABOVE).load_tiles(files, OWN, Member.TILES)
	bottom.layer(Below.PAGE).load_tiles(files, OWN, Member.TILES_BELOW)
	bottom.set_priority(Below.PAGE, 3)
	var panel: Gen4Layer = bottom.layer(Below.PANEL)
	panel.resize(64, 64)
	panel.load_tiles(files, OWN, Member.PANEL_TILES)
	panel.load_map(files, OWN, Member.PANELS)
	bottom.set_priority(Below.PANEL, 2)
	marks = Gen4HeartGoldSummaryMarks.new(data, top, bottom)
	ribbons = Gen4HeartGoldSummaryRibbons.new(marks)
	words = Gen4HeartGoldSummarySheets.new(data, state, top, bottom)
	top.set_priority(Gen4HeartGoldSummarySheets.LAYER, 0)


func _show_mon() -> void:
	marks.show_mon(mon())
	ribbons.owned = Gen4SummaryRules.ribbons(files, mon())
	words.show_mon(mon())


func _athletic() -> bool:
	return state.flag(ATHLETIC)


func _show_sheet() -> void: ## `sub_02089D68`
	var egg: bool = bool(mon()["egg"])
	var alone: bool = egg or mode == Mode.SELECT
	var below: int = MAPS[sheet][2 if alone else 1]
	if not alone and Sheet.RIBBONS not in sheets:
		below = Member.WITHOUT_RIBBONS + sheet
	top.layer(PAGE_ABOVE).load_map(files, OWN, Member.UNATHLETIC if sheet == Sheet.RIBBONS and not _athletic() else MAPS[sheet][0])
	bottom.layer(Below.PAGE).load_map(files, OWN, below)
	if boxed:
		_put_piece(Member.BOXED, BOX_CORNER)
		_show_arrows()
	marks.hide_moves()
	marks.hide_stars()
	ribbons.hide()
	marks.show_leaves(int(mon().get("leaves", 0)) if sheet == Sheet.NOTES else 0)
	words.show_page(sheet, mon(), _athletic(), mode == Mode.SELECT)
	match sheet:
		Sheet.NOTES:
			if not egg:
				marks.show_types(Gen4Mon.types(data, mon()), false)
				_show_exp()
		Sheet.MOVES:
			marks.show_moves(_moves())
			_show_health()
		Sheet.RIBBONS:
			ribbons.show_page()
			if _athletic():
				var juice: Array = [] if boxed else mon().get("aprijuice", [])
				marks.show_stars(Gen4Performance.stars(data, mon(), int(how.get("day", Time.get_date_dict_from_system()["day"])), juice), juice)


func _put_piece(member: int, corner: Vector2i) -> void: ## `sub_020196E8`
	var piece: Dictionary = Nds2d.screen(files.unpacked(OWN, member))
	bottom.layer(Below.PAGE).copy_map(piece["entries"], piece["width"], Rect2i(0, 0, piece["width"], piece["height"]), corner)


func _show_arrows() -> void: ## `sub_0208B118`: those that lead to another Pokémon.
	for which: int in ARROW_CORNERS.size():
		if _next(which * 2 - 1) >= 0:
			_put_piece(Member.UP + which, ARROW_CORNERS[which])
		else:
			var layer: Gen4Layer = bottom.layer(Below.PAGE)
			for y: int in ARROW_SIZE.y:
				for x: int in ARROW_SIZE.x:
					var spot: Vector2i = ARROW_CORNERS[which] + Vector2i(x, y)
					layer.put_entry(spot.x, spot.y, layer.entries[spot.y * layer.size.x + spot.x] & ~0x3FF | 1)


func _show_health() -> void:
	var now: int = int(mon()["hp"])
	var most: int = Gen4Mon.max_hp(mon())
	var wide: int = HEALTH_BAR[2] * Nds2d.TILE
	_show_bar(top.layer(PAGE_ABOVE), HEALTH_BAR, HEALTH_TILES.get(Gen4PartyPanels.health(now, most, wide), HEALTH_TILE), Gen4PartyPanels.filled(now, most, wide))


func _show_exp() -> void:
	_show_bar(bottom.layer(Below.PAGE), EXP_BAR, EXP_TILE, Gen4SummaryRules.exp_filled(data, mon(), EXP_BAR[2] * Nds2d.TILE))


func _show_bar(layer: Gen4Layer, bar: Array[int], tile: int, pixels: int) -> void:
	for index: int in bar[2]:
		layer.put_entry(bar[0] + index, bar[1], tile + clampi(pixels - index * Nds2d.TILE, 0, Nds2d.TILE))


# --- Buttons --------------------------------------------------------------------------------------------------

func _touched(pad: Gen4Pad, areas: Array[Rect2i]) -> int: ## Which of [param areas] the pen came down in, -1 for none.
	for index: int in areas.size():
		if pad.touched_in(areas[index]):
			return index
	return -1


func _press(area: Rect2i, then: Callable, layer: int = Below.PAGE) -> void: ## `sub_0208AFE8`: a button goes down and up, then does what it is for.
	_button = area
	_button_layer = bottom.layer(layer)
	_button_steps = 0
	_after = then
	_now = _wait_for_button


func _wait_for_button(_pad: Gen4Pad) -> void:
	_button_steps += 1
	match _button_steps:
		1:
			_button_layer.repaint(_button, PRESSED_ROW)
		RELEASED:
			_button_layer.repaint(_button, RELEASED_ROW)
		DONE:
			_now = _after


func _leave(_pad: Gen4Pad) -> void:
	_answer({"slot": -1} if mode == Mode.SELECT else {})


# --- Turning pages --------------------------------------------------------------------------------------------

func _browse(pad: Gen4Pad) -> void: ## `sub_02088B40`
	if pad.again(PokeButton.LEFT) or pad.again(PokeButton.RIGHT):
		_turn(-1 if pad.again(PokeButton.LEFT) else 1)
	elif pad.again(PokeButton.UP) or pad.again(PokeButton.DOWN):
		_change_mon(_next(-1 if pad.again(PokeButton.UP) else 1))
	elif pad.hit(PokeButton.B):
		_cancel()
	elif pad.hit(PokeButton.A) and sheet == Sheet.MOVES:
		_ask_details(0)
	elif pad.hit(PokeButton.A) and sheet == Sheet.RIBBONS and not ribbons.owned.is_empty():
		_ask_ribbons(0)
	elif pad.touched:
		_touch(pad)


func _cancel() -> void:
	sound(&"SEQ_SE_GS_GEARCANCEL")
	_press(CANCEL_BUTTON, _leave)


func _touch(pad: Gen4Pad) -> void:
	var move: int = _touched(pad, TOUCH_MOVES) if sheet == Sheet.MOVES else -1
	var ribbon: int = _touched(pad, TOUCH_RIBBONS) if sheet == Sheet.RIBBONS else -1
	var arrow: int = _touched(pad, TOUCH_ARROWS) if boxed else -1
	if move >= 0 and _moves()[move] != 0:
		_ask_details(move)
	elif ribbon >= 0 and ribbon < ribbons.owned.size():
		_ask_ribbons(ribbon)
	elif arrow >= 0:
		if _next(arrow * 2 - 1) >= 0:
			sound(&"SEQ_SE_DP_DECIDE")
			_press(Rect2i(ARROW_CORNERS[arrow], ARROW_SIZE), _follow_arrow.bind(arrow * 2 - 1))
	else:
		_touch_buttons(pad)


func _touch_buttons(pad: Gen4Pad) -> void: ## `sub_02089E98`
	var tab: int = _touched(pad, TOUCH_TABS)
	var place: int = _touched(pad, TOUCH_PARTY) if not boxed else -1
	if tab in sheets and (tab == Sheet.NOTES or not bool(mon()["egg"])):
		_show_other(tab as Sheet)
	elif pad.touched_in(TOUCH_CANCEL):
		_cancel()
	elif place >= 0 and place < list.size() and place != at and (sheet == Sheet.NOTES or not bool(list[place]["egg"])):
		_change_mon(place)


func _turn(by: int) -> void:
	if by > 0 and sheet == sheets.back() and Gen4SummaryExtra.count(mon()) > 0:
		sound(&"SEQ_SE_DP_SELECT5")
		fade(0, DARK, 6, 1, open.bind(Gen4SummaryExtra.new(data, mon()), func(_answer: Dictionary) -> void:
			_show_other(sheets[0] as Sheet)
			fade(DARK, 0)))
		return
	if not bool(mon()["egg"]) and sheets.size() > 1:
		_show_other(sheets[posmod(sheets.find(sheet) + by, sheets.size())] as Sheet)


func _show_other(to: Sheet) -> void:
	sound(&"SEQ_SE_DP_SELECT5")
	if to != sheet:
		sheet = to
		_show_sheet()


func _next(by: int) -> int:
	return Gen4SummaryRules.next_mon(list, at, by, sheet == Sheet.NOTES)


func _change_mon(to: int) -> void: ## `sub_0208A234`; there is no picture for as long as it takes to load.
	_now = _show_picture
	if to >= 0:
		at = to
		_cry_after_change()


func _cry_after_change() -> void:
	_show_mon()
	_show_sheet()
	_cry()
	marks.show_picture(false)
	marks.frame_party(at, boxed)
	if boxed:
		marks.show_party(list, at, true)


func _show_picture(_pad: Gen4Pad) -> void:
	marks.show_picture(true)
	_now = _browse


func _follow_arrow(_pad: Gen4Pad, by: int) -> void:
	_change_mon(_next(by))


func _cry() -> void:
	var delay: int = marks.move_picture(mon())
	if not bool(mon()["egg"]):
		sounds.append({"kind": "cry", "species": int(mon()["species"]), "form": int(mon()["form"]), "delay": delay})


# --- Moves ----------------------------------------------------------------------------------------------------

func _wanted() -> int:
	return int(how.get("move", 0))


func _moves() -> Array: ## By place, the new one in the fifth.
	return Gen4SummaryRules.moves_by_place(mon(), _wanted())


func _ask_details(move: int) -> void:
	sound(&"SEQ_SE_DP_SYU01")
	cursor = move
	_now = _open_details


func _open_details(_pad: Gen4Pad) -> void: ## `sub_0208A564`
	marks.hide_cursor()
	words.show_title(sheet, false)
	bottom.layer(Below.PANEL).scroll = Vector2i.ZERO
	_now = _slide_in


func _slide_in(_pad: Gen4Pad) -> void:
	var panel: Gen4Layer = bottom.layer(Below.PANEL)
	if panel.scroll.x >= DETAILS:
		_now = _show_details
	else:
		panel.scroll.x += DETAILS_STEP


func _show_details(_pad: Gen4Pad) -> void:
	_show_move()
	marks.show_types(Gen4Mon.types(data, mon()), true)
	marks.show_icon()
	_show_switch(true)
	_now = _look


func _show_switch(on: bool) -> void: ## `sub_0208AFA0`
	if mode != Mode.LOCKED:
		_put_piece(Member.SWITCH if on else Member.NO_SWITCH, SWITCH_CORNER)
		words.show_switch(on)


func _close_details(_pad: Gen4Pad) -> void: ## `sub_0208A63C`
	marks.hide_moves()
	marks.show_moves(_moves())
	marks.hide_cursor()
	words.hide_details()
	_now = _slide_out


func _slide_out(_pad: Gen4Pad) -> void: ## All at once: the source moves it by steps only from further than it is.
	bottom.layer(Below.PANEL).scroll = Vector2i.ZERO
	_now = _show_party_again


func _show_party_again(_pad: Gen4Pad) -> void:
	words.show_title(sheet, true)
	marks.frame_party(at, boxed)
	_now = _browse


func _show_choice() -> void: ## `sub_0208A8F4`
	bottom.layer(Below.PANEL).scroll = Vector2i(DETAILS, 0)
	if _wanted() == 0:
		bottom.layer(Below.PAGE).fill(NEW_MOVE_AREA, BLANK)
	else:
		words.show_move(Gen4SummaryRules.LAST_MOVE, mon(), _wanted())
	marks.show_types(Gen4Mon.types(data, mon()), true)
	marks.show_icon()
	_show_move()


func _show_move() -> void: ## `sub_0208A79C`
	marks.show_cursor(cursor)
	marks.show_class(_moves()[cursor])
	words.show_details(_moves()[cursor])


func _move_cursor(pad: Gen4Pad) -> bool: ## Whether an arrow was for that.
	if not pad.hit(PokeButton.UP) and not pad.hit(PokeButton.DOWN):
		return false
	var last: int = Gen4SummaryRules.LAST_MOVE if _wanted() != 0 else Gen4SummaryRules.LAST_MOVE - 1
	var to: int = Gen4SummaryRules.next_move(_moves(), cursor, -1 if pad.hit(PokeButton.UP) else 1, last)
	if to != cursor:
		_point_at(to)
	return true


func _point_at(move: int, id: StringName = &"SEQ_SE_DP_SELECT") -> void:
	cursor = move
	sound(id)
	_show_move()


func _touched_move(pad: Gen4Pad) -> int:
	var move: int = _touched(pad, TOUCH_MOVES)
	return move if move >= 0 and _moves()[move] != 0 else -1


func _look(pad: Gen4Pad) -> void: ## `sub_02088D48`
	if _move_cursor(pad):
		return
	if mode != Mode.LOCKED and (pad.hit(PokeButton.A) or pad.touched_in(TOUCH_SWITCH)):
		sound(&"SEQ_SE_DP_DECIDE")
		_press(SWITCH_BUTTON, _begin_swap)
	elif pad.hit(PokeButton.B) or pad.touched_in(TOUCH_BACK):
		sound(&"SEQ_SE_GS_GEARCANCEL")
		_show_switch(false)
		_press(CANCEL_BUTTON, _close_details)
	elif _touched_move(pad) >= 0:
		_point_at(_touched_move(pad))


func _begin_swap(_pad: Gen4Pad) -> void:
	_show_switch(false)
	marks.mark_moved(true)
	_moved = cursor
	_now = _swap


func _swap(pad: Gen4Pad) -> void: ## `sub_02088E98`
	if _move_cursor(pad):
		return
	if pad.hit(PokeButton.A):
		_swap_with(cursor)
	elif pad.hit(PokeButton.B) or pad.touched_in(TOUCH_BACK):
		sound(&"SEQ_SE_GS_GEARCANCEL")
		_show_switch(true)
		marks.mark_moved(false)
		_press(CANCEL_BUTTON, _look_again)
	elif _touched_move(pad) >= 0:
		_swap_with(_touched_move(pad))


func _look_again(pad: Gen4Pad) -> void:
	_now = _look
	_look(pad)


func _swap_with(move: int) -> void:
	_show_switch(true)
	marks.mark_moved(false)
	_now = _look
	if move == _moved:
		sound(&"SEQ_SE_DP_SELECT")
		return
	Gen4Mon.swap_moves(mon(), move, _moved)
	marks.show_moves(_moves())
	words.show_move(move, mon())
	words.show_move(_moved, mon())
	_point_at(move, &"SEQ_SE_DP_DECIDE")


# --- Choosing a move ------------------------------------------------------------------------------------------

func _choose(pad: Gen4Pad) -> void: ## `sub_02089028`
	if _move_cursor(pad):
		return
	if pad.hit(PokeButton.A):
		sound(&"SEQ_SE_DP_DECIDE")
		if cursor == Gen4SummaryRules.LAST_MOVE:
			_answer({"slot": -1})
		else:
			_ask_to_forget()
	elif pad.hit(PokeButton.B) or pad.touched_in(TOUCH_BACK):
		_cancel()
	elif pad.touched_in(TOUCH_FIFTH) and _wanted() != 0:
		_point_at(Gen4SummaryRules.LAST_MOVE, &"SEQ_SE_DP_DECIDE")
	elif _touched_move(pad) >= 0:
		_point_at(_touched_move(pad), &"SEQ_SE_DP_DECIDE")
		_ask_to_forget()


func _ask_to_forget() -> void:
	if Gen4SummaryRules.can_forget(data, _moves()[cursor], _wanted()):
		_show_forget(true)
		_now = _confirm
	else:
		marks.show_class(0)
		words.refuse()


func _show_forget(on: bool) -> void: ## `sub_0208AF08`
	marks.ask_to_forget(on, _wanted() != 0)
	if on or _wanted() != 0:
		_put_piece(Member.FORGET if on else Member.NEW_MOVE, FORGET_CORNER)
	else:
		bottom.layer(Below.PAGE).fill(NEW_MOVE_AREA, BLANK)
	words.show_forget(on, mon(), _wanted())


func _confirm(pad: Gen4Pad) -> void: ## `sub_02089208`
	if pad.hit(PokeButton.A) or pad.touched_in(TOUCH_FIFTH):
		sound(&"SEQ_SE_DP_DECIDE")
		_press(FORGET_BUTTON, _forget)
	elif pad.hit(PokeButton.B) or pad.touched_in(TOUCH_BACK):
		sound(&"SEQ_SE_GS_GEARCANCEL")
		_show_forget(false)
		_press(CANCEL_BUTTON, _choose_again)


func _forget(_pad: Gen4Pad) -> void:
	_answer({"slot": cursor})


func _choose_again(pad: Gen4Pad) -> void:
	_now = _choose
	_choose(pad)


# --- Ribbons --------------------------------------------------------------------------------------------------

func _ask_ribbons(ribbon: int) -> void:
	sound(&"SEQ_SE_DP_DECIDE")
	ribbons.at.x = ribbon
	_now = _open_ribbons


func _open_ribbons(_pad: Gen4Pad) -> void: ## `sub_0208A9C4`
	marks.dim_frame(true)
	words.show_ribbon_count(mon(), false)
	words.show_cancel(false)
	bottom.layer(Below.PANEL).scroll = Vector2i.ZERO
	_now = _ribbons_in


func _ribbons_in(_pad: Gen4Pad) -> void:
	var panel: Gen4Layer = bottom.layer(Below.PANEL)
	if panel.scroll.y >= RIBBONS:
		_now = _show_ribbons
	else:
		panel.scroll.y += RIBBONS_STEP


func _show_ribbons(_pad: Gen4Pad) -> void:
	ribbons.look()
	_show_ribbon()
	_now = _look_at_ribbons


func _show_ribbon() -> void:
	words.show_ribbon(ribbons.owned[ribbons.index()] if ribbons.index() < ribbons.owned.size() else -1)


func _go_to_ribbon(to: Vector2i, heard: bool) -> void:
	if heard and to != ribbons.at:
		sound(&"SEQ_SE_DP_SELECT")
	ribbons.go(to)
	_show_ribbon()


func _look_at_ribbons(pad: Gen4Pad) -> void: ## `sub_0208931C`
	for row: Array in [[PokeButton.LEFT, Vector2i.LEFT], [PokeButton.RIGHT, Vector2i.RIGHT], [PokeButton.UP, Vector2i.UP], [PokeButton.DOWN, Vector2i.DOWN]]:
		if pad.again(row[0]):
			_go_to_ribbon(Gen4HeartGoldSummaryRibbons.moved(ribbons.at, row[1], ribbons.owned.size()), true)
			return
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched_in(TOUCH_CLOSE):
		sound(&"SEQ_SE_GS_GEARCANCEL")
		_press(CLOSE_BUTTON, _close_ribbons, Below.PANEL)
		return
	var ribbon: int = _touched(pad, TOUCH_RIBBONS)
	var arrow: int = _touched(pad, TOUCH_SCROLL)
	if ribbon >= 0:
		_go_to_ribbon(Vector2i(ribbon, ribbons.at.y), true)
	elif arrow >= 0 and ribbons.arrow(arrow == 1) != null:
		sound(&"SEQ_SE_DP_SELECT")
		ribbons.press_arrow(arrow == 1)
		_now = _scroll_ribbons.bind(arrow == 1)


func _scroll_ribbons(_pad: Gen4Pad, down: bool) -> void: ## Once the arrow has come up again.
	if ribbons.arrow(down).finished():
		_now = _look_at_ribbons
		_go_to_ribbon(Gen4HeartGoldSummaryRibbons.moved(ribbons.at, Vector2i(0, Gen4HeartGoldSummaryRibbons.ACROSS * (1 if down else -1)), ribbons.owned.size()), false)


func _close_ribbons(_pad: Gen4Pad) -> void: ## `sub_0208AA9C`
	words.show_ribbon(-1)
	ribbons.show_page()
	_now = _ribbons_out


func _ribbons_out(_pad: Gen4Pad) -> void:
	var panel: Gen4Layer = bottom.layer(Below.PANEL)
	if panel.scroll.y <= 0:
		_now = _show_ribbon_page_again
	else:
		panel.scroll.y -= RIBBONS_STEP


func _show_ribbon_page_again(_pad: Gen4Pad) -> void:
	words.show_ribbon_count(mon(), true)
	words.show_cancel(true)
	marks.dim_frame(false)
	_now = _browse
