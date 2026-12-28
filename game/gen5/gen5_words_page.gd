class_name Gen5WordsPage
extends Gen5StoryPage
## Unova's easy chat: the words of a phrase, or one or two alone, are looked up by group or by their first letters (`easy_chat_input.c`).

enum Text { PHRASE = 22, WORDS, OF_GROUP, LETTERS, FOUND, GROUPS } ## What the upper screen says.
enum Member { ROWS = 3, TOP_ROWS, OBJECT_COLOURS = 7, BACK_TILES = 16, WORDS_TILES, TOP_TILES, CURSORS, BOX = 24, BACK = 28, WORDS_BACK, TOP_BACK }
enum Does { NOTHING, LOOK_UP, LEAVE, ANSWER, CHOOSE, ERASE, SWITCH }

const CURSOR_CELLS := Vector2i(36, 42)
const PICTURES := Vector3i(46, 34, 40)
const BACK_LAYER: int = 3
const BOX_LAYER: int = 2
const WORDS_TILES_AT: int = 0x60
const PICTURE_COLOURS: int = 1
const MESSAGE := Rect2i(3, 5, 26, 7)
const MESSAGE_AT := Vector2i(2, 4)
const MESSAGE_INKS := Vector3i(14, 15, 7)
const MESSAGE_ROW: int = 5 ## The last of the upper screen's, with inks of its own:
const TOP_ROW: int = 4 ## a copy of this one.
const INKS: Array[Color] = [Color8(90, 82, 82), Color8(165, 165, 173)]
const FADE: int = 3
const BUTTONS_AREA := Rect2i(184, 144, 71, 24) ## OK, and QUIT below it.
const ARROW_AREAS: Array[Rect2i] = [Rect2i(0, 168, 24, 24), Rect2i(144, 168, 24, 24), Rect2i(0, 8, 19, 31), Rect2i(236, 8, 19, 31)]
const SWITCH_AREA := Rect2i(0, 168, 40, 24)
const SEARCH_AREA := Rect2i(40, 168, 72, 24) ## The first of three beside each other.
const TYPED_MOST: int = 13
const OK: int = 0
const QUIT: int = 1
const SUBMIT: int = 0
const ERASE: int = 1
const SEARCHES: Dictionary[int, Does] = {
	Gen5WordsGroups.Spot.SUBMIT: Does.CHOOSE, Gen5WordsGroups.Spot.ERASE: Does.ERASE, Gen5WordsGroups.Spot.BACK: Does.LEAVE,
}

var state: Gen4State
var by_pen: bool ## Not the buttons.
var _entry: Gen5WordsEntry
var _groups: Gen5WordsGroups
var _found: Gen5WordsFound
var _list: Gen5WordsList
var _buttons: Gen5WordsButtons
var _known: Gen5WordLists
var _message: Gen4Window
var _texts: PackedStringArray
var _fixed: bool ## The phrase itself cannot be another.
var _on: int = -1 ## Button under the cursor.
var _typed: String = ""
var _show_cursor: Callable


## [param how] has `many` words or a `sentence`, which is `fixed` or not, those there are in `words`, and whether `pictures` can be chosen. The
## answer has the `sentence` or the `words`, or nothing.
func _init(game_data: GameData, game_state: Gen4State, how: Dictionary) -> void:
	super(game_data)
	state = game_state
	_texts = data.gen4_text(Gen5WordsButtons.TEXTS[Gen5Layout.family(data.id)])
	_fixed = bool(how.get("fixed", false))
	by_pen = bool(how.get("by_pen", false))
	_known = Gen5WordLists.new(data, state, bool(how.get("pictures", false)))
	_paint()
	var cells: Gen4Cells = Gen4Cells.open(files, Gen5Sentence.ARCHIVE, Member.CURSORS, CURSOR_CELLS.x, CURSOR_CELLS.y)
	var pictures: Gen4Cells = Gen4Cells.open(files, Gen5Sentence.ARCHIVE, PICTURES.x, PICTURES.y, PICTURES.z)
	_entry = Gen5WordsEntry.new(data, [bottom, top], cells, pictures, how)
	_groups = Gen5WordsGroups.new(data, bottom, cells, _known)
	_list = Gen5WordsList.new(data, bottom, cells, pictures)
	_found = Gen5WordsFound.new(data, top)
	_buttons = Gen5WordsButtons.new(data, bottom)
	_to_edit()
	_say_edit()
	_cursor_to(_point_edit)


func _paint() -> void:
	var archive: StringName = Gen5Sentence.ARCHIVE
	bottom.colours.load(files, archive, Member.ROWS, 0, Gen4WordsSheet.ROWS)
	top.colours.load(files, archive, Member.TOP_ROWS, 0, MESSAGE_ROW)
	for screen: Gen4Surface in [top, bottom]:
		screen.sprite_colours.load(files, archive, Member.OBJECT_COLOURS)
		screen.sprite_colours.load(files, archive, PICTURE_COLOURS, Gen5WordsEntry.PICTURE_ROW, Gen5Sentence.ROWS)
	paint(top, BACK_LAYER, archive, Member.TOP_TILES, Member.TOP_BACK)
	paint(top, BOX_LAYER, archive, Member.TOP_TILES, Member.BOX)
	paint(bottom, BACK_LAYER, archive, Member.BACK_TILES, Member.BACK).load_tiles(files, archive, Member.WORDS_TILES, WORDS_TILES_AT)
	_message = Gen5WordsPage.message(top, data, BOX_LAYER, MESSAGE_ROW)


static func message(screen: Gen4Surface, from: GameData, number: int, row: int) -> Gen4Window: ## The one on the upper screen, for [method tell].
	screen.colours.load(from.gen4_files(), Gen5Sentence.ARCHIVE, Member.TOP_ROWS, row, 1, TOP_ROW)
	for index: int in INKS.size():
		screen.colours.set_colour(row * Gen4Palette.ROW + MESSAGE_INKS[index], INKS[index])
	var out: Gen4Window = screen.window(number, MESSAGE, row)
	out.colours(MESSAGE_INKS.x, MESSAGE_INKS.y, MESSAGE_INKS.z)
	return out


static func tell(window: Gen4Window, from: GameData, text: String) -> void:
	window.fill(MESSAGE_INKS.z)
	window.write(Gen5Font.of(from), text, MESSAGE_AT.x, MESSAGE_AT.y)


func _say(text: Text) -> void:
	Gen5WordsPage.tell(_message, data, _texts[text])


func _say_edit() -> void:
	_say(Text.WORDS if _entry.phrase == null or _fixed else Text.PHRASE)


func _to_edit() -> void:
	_buttons.show_edit(_entry.phrase != null and not _fixed)
	_refresh_edit()


func _refresh_edit() -> void:
	_buttons.enable(OK, _entry.complete())
	if _entry.phrase != null:
		_buttons.choose_list(_entry.phrase.kind)


func _cursor_to(show_it: Callable) -> void:
	_show_cursor = show_it
	show_it.call()


func _tell() -> void:
	fade(DARK, 0, FADE)
	await shaded()
	var does: Does = await _edit()
	while does == Does.LOOK_UP:
		await _look_up()
		does = await _edit()
	fade(0, DARK, FADE)
	await shaded()
	if does == Does.LEAVE:
		finish({})
	else:
		finish({"words": _entry.words} if _entry.phrase == null else {"sentence": _entry.finished()})


func _heard(leaves: bool = false) -> bool: ## A step has come that counts: the first key after the pen only brings the cursor back, unless it [param leaves].
	await stepped
	_buttons.step()
	var is_down: bool = pad.touch != Gen4Pad.NO_TOUCH
	if by_pen and not is_down and not pad.held.is_empty():
		by_pen = false
		_show_cursor.call()
		if leaves and pad.hit(PokeButton.B):
			return true
		sound(&"SEQ_SE_SELECT1")
		return false
	if not by_pen and is_down and pad.held.is_empty():
		by_pen = true
		_show_cursor.call()
	return true


func _move(parts: Array[Array]) -> void: ## Each a function of the vertical blanks gone by, and how many it takes.
	var last: int = parts.map(func(part: Array) -> int: return part[1]).max()
	for blank: int in range(2, last + 2, 2):
		await stepped
		_buttons.step()
		for part: Array in parts:
			part[0].call(mini(blank, part[1]))


func _until(over: Callable) -> void:
	await stepped
	_buttons.step()
	while not over.call():
		await stepped
		_buttons.step()


# The words in place.


func _edit() -> Does:
	while true:
		if not await _heard():
			continue
		var does: Does = _edit_by_pen() if by_pen else _edit_by_buttons() if _on >= 0 else _edit_by_keys()
		if does == Does.ANSWER and not _entry.complete():
			sound(&"SEQ_SE_BEEP")
		elif does == Does.LOOK_UP:
			sound(&"SEQ_SE_DECIDE1")
			return does
		elif does != Does.NOTHING:
			sound(&"SEQ_SE_CANCEL1" if does == Does.LEAVE else &"SEQ_SE_DECIDE1")
			_on = QUIT if does == Does.LEAVE else OK
			_buttons.flash(_on)
			await _until(_buttons.flashed)
			return does
	return Does.LEAVE


func _point_edit() -> void:
	_entry.show_cursor(_on < 0 and not by_pen)
	_entry.point(_entry.slot)
	_buttons.light(-1 if by_pen else _on)


func _go(button: int, slot: int = _entry.slot) -> Does:
	sound(&"SEQ_SE_SELECT1")
	_on = button
	_entry.slot = slot
	_point_edit()
	return Does.NOTHING


func _turn(way: int) -> Does: ## To another phrase.
	sound(&"SEQ_SE_SYS_37")
	_entry.turn(way)
	_refresh_edit()
	_point_edit()
	_buttons.push(Gen5WordsButtons.Type.BEFORE if way < 0 else Gen5WordsButtons.Type.AFTER)
	return Does.NOTHING


func _edit_by_keys() -> Does:
	var last: int = _entry.places.size() - 1
	var is_phrase: bool = _entry.phrase != null
	var way: int = int(pad.again(PokeButton.RIGHT)) - int(pad.again(PokeButton.LEFT))
	if pad.hit(PokeButton.UP):
		return _go(-1, _entry.slot - 1) if is_phrase and _entry.slot > 0 else _go(QUIT)
	if pad.hit(PokeButton.DOWN):
		return _go(-1, _entry.slot + 1) if is_phrase and _entry.slot < last else _go(OK)
	if pad.hit(PokeButton.START) or (pad.hit(PokeButton.A) and last < 0):
		return _go(OK)
	if way != 0 and is_phrase and not _fixed:
		return _turn(way)
	if way != 0 and not is_phrase and _entry.slot + way == clampi(_entry.slot + way, 0, last):
		return _go(-1, _entry.slot + way)
	if pad.hit(PokeButton.B):
		return Does.LEAVE
	return Does.LOOK_UP if pad.hit(PokeButton.A) else Does.NOTHING


func _edit_by_buttons() -> Does:
	var is_phrase: bool = _entry.phrase != null
	if pad.hit(PokeButton.UP):
		return _go(OK) if _on == QUIT else _go(-1, maxi(_entry.places.size() - 1, 0) if is_phrase else _entry.slot)
	if pad.hit(PokeButton.DOWN):
		return _go(QUIT) if _on == OK else _go(-1, 0 if is_phrase else _entry.slot)
	if pad.hit(PokeButton.START):
		return _go(OK)
	if pad.hit(PokeButton.B):
		return Does.LEAVE
	return Does.NOTHING if not pad.hit(PokeButton.A) else Does.ANSWER if _on == OK else Does.LEAVE


func _edit_by_pen() -> Does:
	if not pad.touched:
		return Does.NOTHING
	for button: int in [OK, QUIT]:
		if Rect2i(BUTTONS_AREA.position + Vector2i(0, button * BUTTONS_AREA.size.y), BUTTONS_AREA.size).has_point(pad.touch):
			return Does.ANSWER if button == OK else Does.LEAVE
	if _entry.phrase != null and not _fixed:
		var arrow: int = ARROW_AREAS.find_custom(func(area: Rect2i) -> bool: return area.has_point(pad.touch))
		if arrow >= 0:
			return _turn(arrow % 2 * 2 - 1)
		var list: int = pad.touch.x / Gen5WordsButtons.TYPE - 1
		if pad.touch.y > Gen5WordsButtons.TYPES_Y and list >= 0 and list < Gen5Sentence.List.LETTER:
			sound(&"SEQ_SE_SELECT1")
			_entry.set_phrase(list, 0)
			_refresh_edit()
			return Does.NOTHING
	var slot: int = _entry.under(pad.touch)
	if slot < 0:
		return Does.NOTHING
	_entry.point(slot)
	return Does.LOOK_UP


# The groups and the letters.


func _look_up() -> void:
	_on = -1
	_typed = ""
	_groups.begin()
	_show_groups()
	_say_groups()
	_entry.show_cursor(true)
	_entry.stir(false)
	await _move([[_groups.light_up, 16], [_lift, 6]])
	_cursor_to(_point_groups)
	while true:
		if not await _heard(_groups.mode == Gen5WordsGroups.Mode.GROUPS):
			continue
		match _groups_by_pen() if by_pen else _groups_by_keys():
			Does.CHOOSE:
				if await _choose():
					return
			Does.ERASE:
				await _erase()
			Does.SWITCH:
				await _switch()
			Does.LEAVE:
				await _back_to_edit()
				return


func _has_letters() -> bool:
	return _groups.mode == Gen5WordsGroups.Mode.LETTERS


func _words() -> PackedInt32Array: ## That a list would show now.
	return _known.found(_typed) if _has_letters() else _known.groups[_groups.at]


func _show_groups() -> void:
	_buttons.show_groups(_groups.mode)
	if _has_letters():
		_show_typed()


func _show_typed() -> void:
	_groups.type(_typed)
	_buttons.enable(SUBMIT, not _words().is_empty())
	_buttons.enable(ERASE, not _typed.is_empty())


func _say_groups() -> void:
	_say(Text.LETTERS if _has_letters() else Text.GROUPS)


func _lift(tick: int) -> void:
	_entry.raise(Gen5WordsEntry.PACE * tick)


func _lower(tick: int) -> void:
	_entry.raise(Gen5WordsEntry.HIGH - Gen5WordsEntry.PACE * tick)


func _point_groups() -> void:
	_groups.point(not by_pen)
	_buttons.light(-1 if by_pen else _groups.at - Gen5WordsGroups.Spot.SUBMIT)


func _groups_by_keys() -> Does:
	if pad.hit(PokeButton.START) and _has_letters():
		_groups.at = Gen5WordsGroups.Spot.SUBMIT
		_point_groups()
		return Does.CHOOSE
	if pad.hit(PokeButton.SELECT):
		return Does.SWITCH
	if pad.hit(PokeButton.B):
		return Does.ERASE if not _typed.is_empty() else Does.LEAVE
	if pad.hit(PokeButton.A):
		return SEARCHES.get(_groups.at, Does.CHOOSE)
	if _groups.move(pad):
		sound(&"SEQ_SE_SELECT1")
		_point_groups()
	return Does.NOTHING


func _groups_by_pen() -> Does:
	if not pad.touched:
		return Does.NOTHING
	if SWITCH_AREA.has_point(pad.touch):
		return Does.SWITCH
	if _buttons.touched_return(pad.touch):
		return Does.LEAVE
	for spot: int in SEARCHES if _has_letters() else {}:
		if Rect2i(SEARCH_AREA.position + Vector2i((spot - Gen5WordsGroups.Spot.SUBMIT) * SEARCH_AREA.size.x, 0), SEARCH_AREA.size).has_point(pad.touch):
			_groups.at = spot
			return SEARCHES[spot]
	var index: int = _groups.under(pad.touch)
	if index < 0:
		return Does.NOTHING
	_groups.at = index
	return Does.CHOOSE


func _choose() -> bool: ## A group, a letter or the search, down to whether a word was taken.
	var is_spot: bool = _groups.at >= Gen5WordsGroups.Spot.SUBMIT
	var is_letter: bool = _has_letters() and not is_spot
	if is_letter:
		_typed = _typed.left(TYPED_MOST - 1) + Gen5WordsGroups.letter_of(_groups.at)
	var words: PackedInt32Array = _words()
	sound(&"SEQ_SE_BEEP" if words.is_empty() and not is_letter else &"SEQ_SE_DECIDE1")
	if not is_spot:
		_groups.decide()
	if is_letter:
		await _search()
	if not is_spot:
		await _until(_groups.decided)
	if not is_letter and not words.is_empty():
		return await _read(words)
	_point_groups()
	return false


func _search() -> void:
	_show_typed()
	_found.show_words(_words())
	await _move([[_found.slide, Gen5WordsFound.SLIDE]])


func _erase() -> void: ## The last letter.
	if _typed.is_empty():
		sound(&"SEQ_SE_BEEP")
		return
	sound(&"SEQ_SE_CANCEL3")
	var left: int = _groups.at
	_groups.at = Gen5WordsGroups.Spot.ERASE
	_point_groups()
	_typed = _typed.left(-1)
	_buttons.flash(ERASE)
	await _search()
	await _until(_buttons.flashed)
	_groups.at = left
	_point_groups()


func _switch() -> void: ## From the groups to the letters, and back.
	sound(&"SEQ_SE_SELECT4")
	_buttons.push(Gen5WordsButtons.Type.SWITCH)
	_found.show_words([])
	await _move([[_found.slide, Gen5WordsFound.SLIDE]])
	await _until(_buttons.pushed.bind(Gen5WordsButtons.Type.SWITCH))
	_typed = ""
	_groups.show_mode(Gen5WordsGroups.Mode.GROUPS if _has_letters() else Gen5WordsGroups.Mode.LETTERS)
	_show_groups()
	_say_groups()
	_point_groups()


func _back_to_edit() -> void:
	sound(&"SEQ_SE_CANCEL1")
	if _has_letters():
		_groups.at = Gen5WordsGroups.Spot.BACK
		_point_groups()
	_buttons.go_back()
	_found.show_words([])
	await _move([[_found.slide, Gen5WordsFound.SLIDE]])
	await _until(_buttons.gone_back)
	_groups.leave()
	_to_edit()
	_say_edit()
	await _move([[_lower, 6]])
	await _move([[_groups.darken, 16]])
	_cursor_to(_point_edit)


# The words to choose from.


func _read(words: PackedInt32Array) -> bool:
	_groups.leave()
	if _has_letters():
		_buttons.flash(SUBMIT)
		await _until(_buttons.flashed)
	_found.show_words([])
	await _move([[_groups.fade_out, 12], [_found.slide, Gen5WordsFound.SLIDE]])
	_buttons.clear()
	_buttons.show_return()
	_list.open(words)
	bottom.layer(BACK_LAYER).load_map(files, Gen5Sentence.ARCHIVE, Member.WORDS_BACK, WORDS_TILES_AT)
	_say(Text.FOUND if _has_letters() else Text.OF_GROUP)
	await _move([[_list.fade_in, 12]])
	_cursor_to(_point_list)
	var taken: bool = await _choose_word()
	if taken:
		await _take()
	else:
		await _back_to_groups()
	return taken


func _point_list() -> void:
	_list.by_pen = by_pen
	_list.point()


func _choose_word() -> bool:
	while true:
		if not await _heard(true):
			continue
		if by_pen:
			if _list.held(pad):
				sound(&"SEQ_SE_SELECT1")
			elif pad.touched and _buttons.touched_return(pad.touch):
				return false
			elif pad.touched and _list.choose(pad.touch):
				return true
		elif pad.hit(PokeButton.B):
			return false
		elif pad.hit(PokeButton.A):
			return true
		else:
			await _walk()
	return false


func _walk() -> void:
	var made: Gen4WordsList.Step = _list.move(pad)
	if made < Gen4WordsList.Step.MOVED:
		return
	sound(&"SEQ_SE_SELECT1")
	if made == Gen4WordsList.Step.SCROLLED:
		await _move([[_list.slide, _list.slide_ticks()]])
	_list.point()


func _take() -> void:
	sound(&"SEQ_SE_DECIDE1")
	_entry.put(_list.word())
	_list.decide()
	await _until(_list.decided)
	_to_edit()
	_list.leave()
	await _move([[_list.fade_out, 12], [_lower, 6]])
	bottom.layer(BACK_LAYER).load_map(files, Gen5Sentence.ARCHIVE, Member.BACK)
	_say_edit()
	await _move([[_groups.fade_in, 12]])
	await _move([[_groups.darken, 16]])
	_entry.draw()
	_cursor_to(_point_edit)


func _back_to_groups() -> void:
	sound(&"SEQ_SE_CANCEL1")
	_buttons.go_back()
	await _until(_buttons.gone_back)
	_show_groups()
	_list.leave()
	await _move([[_list.fade_out, 12]])
	bottom.layer(BACK_LAYER).load_map(files, Gen5Sentence.ARCHIVE, Member.BACK)
	_say_groups()
	_found.show_words(_words() if _has_letters() else PackedInt32Array())
	await _move([[_groups.fade_in, 12], [_found.slide, Gen5WordsFound.SLIDE]])
	_cursor_to(_point_groups)
