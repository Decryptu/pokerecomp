class_name Gen4HeartGoldWordsPage
extends Gen4WordsPage
## HeartGold's easy chat (`ov102_021E7A58` and what follows it): on the bottom screen, for the pen and the pad, with
## what is being said going up to the top one while a word is looked up.

enum TopMember { MAP = 11, TILES = 12, COLOURS = 13 }

const TOP_ROWS: int = 3
const LETTING: Array[Rect2i] = [Rect2i(192, 112, 64, 16), Rect2i(192, 136, 64, 16)] ## By [enum Gen4WordsPage.Choice].
const TURNS: Array[Rect2i] = [Rect2i(8, 52, 32, 24), Rect2i(216, 52, 32, 24)]
const CANCELS := Rect2i(196, 164, 56, 22)
const TABS: Array[Rect2i] = [Rect2i(16, 0, 88, 42), Rect2i(152, 0, 88, 42)]
const PAGES: Array[Rect2i] = [Rect2i(228, 48, 24, 56), Rect2i(228, 104, 24, 56)]
const SLIDES_IN := Rect2i(18, 40, 219, 49) ## Where the pen keeps hold of the slider.
const PROMPT := Vector2i(25, 12)
const PROMPT_ROW: int = 3

var _pen: bool = false ## The last of the two that was used.
var _slides_from: int = -1 ## Where the pen that holds the slider last moved it.
var _prompt: Gen4YesNoPrompt
var _prompt_tile: int


func _build(how: Dictionary) -> void:
	stage = bottom
	var cells: Gen4Cells = _cells()
	var archive: StringName = ARCHIVES[&"heartgold"]
	top.colours.load(files, archive, TopMember.COLOURS, 0, TOP_ROWS)
	top.sprite_colours.load(files, archive, Member.SPRITE_COLOURS)
	top.layer(1).load_tiles(files, archive, TopMember.TILES)
	top.layer(1).load_map(files, archive, TopMember.MAP)
	entry = Gen4HeartGoldWordsEntry.new(data, stage, cells, how, int(state.options.get("frame", 0)), top)
	buttons = Gen4HeartGoldWordsButtons.new(data, stage, cells)
	_buttons().name_tabs(entry.texts.slice(Gen4WordsEntry.Text.MODES))
	groups = Gen4HeartGoldWordsGroups.new(data, stage, cells, Gen4Words.new(data, state))
	list = Gen4HeartGoldWordsList.new(data, stage, cells)
	_prompt_tile = stage.layer(0).tiles.size() / Nds2d.TILE_PIXELS


func _entry() -> Gen4HeartGoldWordsEntry:
	return entry as Gen4HeartGoldWordsEntry


func _buttons() -> Gen4HeartGoldWordsButtons:
	return buttons as Gen4HeartGoldWordsButtons


func _feel(_pad: Gen4Pad) -> void:
	pass


func _hear(pad: Gen4Pad) -> void:
	if _pen and pad.touch == Gen4Pad.NO_TOUCH and not pad.pressed.is_empty():
		_pen = false
	elif not _pen and pad.touch != Gen4Pad.NO_TOUCH and pad.pressed.is_empty():
		_pen = true
	if not _pen:
		super(pad)
	elif _slides_from >= 0:
		_slide(pad.touch)
	elif pad.touched:
		_press(pad.touch)


# What is said, and the two buttons under it.


func _hear_entry(pad: Gen4Pad) -> void:
	_hear_rows(pad, 0)


func _hear_buttons(pad: Gen4Pad) -> void:
	_hear_rows(pad, 1 + buttons.at)


func _hear_rows(pad: Gen4Pad, row: int) -> void:
	if pad.hit(PokeButton.B):
		_go_to_row(1 + Choice.CANCEL)
		_choose_row(1 + Choice.CANCEL)
	elif pad.hit(PokeButton.A):
		_choose_row(row)
	elif entry.sentence == null and pad.hit(PokeButton.START):
		sound(MOVED)
		_go_to_row(1 + Choice.CONFIRM)
	elif pad.hit(PokeButton.UP) or pad.hit(PokeButton.DOWN):
		_go_along(row, 1 if pad.hit(PokeButton.DOWN) else -1)
	elif entry.sentence != null and (pad.again(PokeButton.LEFT) or pad.again(PokeButton.RIGHT)):
		_turn(row, -1 if pad.again(PokeButton.LEFT) else 1)
	elif entry.sentence == null and entry.places.size() > 1 and (pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT)):
		sound(MOVED)
		entry.slot = 1 - entry.slot
		_go_to_row(row)


func _go_along(row: int, by: int) -> void: ## The words of a sentence are over one another.
	if entry.sentence != null and row == 0 and entry.slot + by >= 0 and entry.slot + by < entry.places.size():
		_go_to_slot(entry.slot + by)
	elif row + by >= 0 and row + by <= Choice.size():
		sound(MOVED)
		_go_to_row(row + by)


func _go_to_row(row: int) -> void:
	entry.show_cursor(row == 0)
	if row == 0:
		part = Part.ENTRY
		buttons.leave()
		entry.set_slot(entry.slot)
	else:
		part = Part.BUTTONS
		buttons.point(row - 1)


func _turn(row: int, by: int) -> void:
	sound(MOVED)
	entry.turn(by)
	_go_to_row(row)


func _choose_row(row: int) -> void:
	if row == 0 and entry.places.is_empty():
		return
	sound(MOVED)
	if row == 0:
		_open_kinds()
	elif row == 1 + Choice.CONFIRM:
		_confirm()
	else:
		_ask_quit()


# The pen.


func _press(pen: Vector2i) -> void:
	match part:
		Part.KINDS:
			_press_kinds(pen)
		Part.WORDS:
			_press_words(pen)
		_:
			_press_entry(pen)


func _press_entry(pen: Vector2i) -> void:
	if _entry().grabbed(pen):
		sound(MOVED)
		_slides_from = pen.x
		_go_to_row(0)
		return
	for choice: int in LETTING.size():
		if LETTING[choice].has_point(pen):
			_go_to_row(1 + choice)
			_choose_row(1 + choice)
			return
	for way: int in TURNS.size():
		if entry.sentence != null and TURNS[way].has_point(pen):
			_turn(0, way * 2 - 1)
			return
	var place: int = _entry().under(pen)
	if place >= 0:
		entry.slot = place
		_go_to_row(0)
		_choose_row(0)


func _slide(pen: Vector2i) -> void:
	if not SLIDES_IN.has_point(pen):
		_slides_from = -1
		return
	var across: int = clampi(pen.x, Gen4HeartGoldWordsEntry.THUMB_FROM, Gen4HeartGoldWordsEntry.THUMB_TO)
	if absi(across - _slides_from) >= Gen4HeartGoldWordsEntry.THUMB_APART:
		_slides_from = across
		sound(MOVED)
		entry.set_number((across - Gen4HeartGoldWordsEntry.THUMB_FROM) / Gen4HeartGoldWordsEntry.THUMB_APART)


func _press_kinds(pen: Vector2i) -> void:
	if CANCELS.has_point(pen):
		_close_kinds()
	elif TABS[1 - groups.mode].has_point(pen):
		_turn_over()
	else:
		var before: int = groups.at
		groups.at = (groups as Gen4HeartGoldWordsGroups).under(pen)
		if groups.at != Gen4WordsGroups.CANCEL:
			_choose_kind()
		if part == Part.KINDS:
			groups.at = before


func _press_words(pen: Vector2i) -> void:
	if CANCELS.has_point(pen):
		sound(MOVED)
		_close_words(_wait)
	elif TABS[1 - groups.mode].has_point(pen):
		_turn_over()
	elif (list as Gen4HeartGoldWordsList).choose(pen):
		_choose_word()
	else:
		for way: int in PAGES.size():
			if PAGES[way].has_point(pen) and list.turn_page(way * 2 - 1) == Gen4WordsList.Step.SCROLLED:
				_scroll_words()


# The questions.


func _goes_on(pad: Gen4Pad) -> bool:
	return pad.touched or super(pad)


func _open_question(first_yes: bool) -> void:
	_buttons().show_both(false)
	buttons.leave()
	_prompt = Gen4YesNoPrompt.new(stage, data, 0, PROMPT, _prompt_tile, PROMPT_ROW, false, not first_yes)


func _hear_answer(pad: Gen4Pad) -> void:
	var answer: int = _prompt.step(pad)
	if _prompt.heard != &"":
		sound(_prompt.heard)
	if answer != Gen4List.NOTHING:
		_prompt.close()
		_answer(answer == Gen4YesNoPrompt.YES)


func _close_question() -> void:
	_buttons().show_both(true)
	if part == Part.BUTTONS:
		buttons.point(buttons.at)


# The kinds of words and those of one.


func _turns(pad: Gen4Pad) -> bool:
	return part in [Part.KINDS, Part.WORDS] and pad.hit(PokeButton.SELECT)


func _show_mode() -> void:
	_buttons().show_mode(groups.mode)


func _open_kinds() -> void:
	entry.stir(false)
	entry.show_arrows(false)
	_entry().widen(false)
	buttons.make_way(true)
	groups.at = 0
	part = Part.KINDS
	_play([[16, func(tick: int) -> void:
		groups.light_up(tick)
		_raise(tick)], [6, _wait]], groups.point)


func _raise(tick: int) -> void: ## In 12 ticks; the panel moves by a row of tiles each step.
	_entry().raise(mini(tick / TICKS, Gen4HeartGoldWordsEntry.PANEL_ROWS))


func _lower(tick: int) -> void:
	_entry().raise(maxi(Gen4HeartGoldWordsEntry.PANEL_ROWS - tick / TICKS, 0))


func _make_room() -> void: ## For the panel to come back to.
	_entry().widen(true)
	buttons.make_way(false)


func _close_kinds() -> void:
	sound(MOVED)
	groups.leave()
	_make_room()
	_play([[22, func(tick: int) -> void:
		_lower(tick)
		groups.darken(maxi(tick - 6, 0))]], _back_to_entry)


func _page_turned() -> int:
	return 0


func _hear_words(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.A) and (list as Gen4HeartGoldWordsList).on_cancel:
		sound(MOVED)
		_close_words(_wait)
	else:
		super(pad)


func _point_at_words() -> void:
	list.point()


func _leave_words() -> void:
	list.leave()


func _choose_word() -> void:
	sound(MOVED)
	entry.put(list.word())
	_leave_words()
	_make_room()
	_play([[12, func(tick: int) -> void:
		list.fade_out(tick)
		_lower(tick)], [12, groups.fade_in], [16, groups.darken]], func() -> void:
		entry.draw()
		_back_to_entry())
