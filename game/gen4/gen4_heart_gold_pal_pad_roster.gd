class_name Gen4HeartGoldPalPadRoster
extends Gen4PalPadRoster

## The FRIEND ROSTER of HeartGold and SoulSilver (`ov43_0222B5D0`): the pages have numbered buttons, and the pen goes
## everywhere the pad does.

const PARTS: int = 17 ## The archive's map of loose parts.
const SHEET_MAP: int = 16
const LEFTMOST: Array[int] = [2, 16]
const CURSOR_FROM := Vector2i(56, 16) ## From a plate's corner.
const CURSOR_LOOK: int = 1
const CURSOR_ORDER: int = 16 ## Behind who stands there.
const PRESSED_CANCEL: int = 9
const PLAIN_CANCEL: int = 1
const BUTTON_FROM := Vector2i(3, 0) ## The one that goes back, among the parts, and nothing in its place.
const BUTTON_GONE := Vector2i(17, 0)
const NUMBERS := Rect2i(16, 0, 16, 4)
const NUMBERS_FROM := Vector2i(0, 4)
const NUMBERS_GONE := Vector2i(16, 4)
const NUMBER := Vector2i(4, 4)
const NUMBER_NOW := Vector2i(0, 8) ## The first of the four buttons of a page that is shown, and of one that no longer is.
const NUMBER_BEFORE := Vector2i(16, 8)
const TURN_STEPS: int = 8
const LIST_WAIT: int = 4
const LIST_AT := Vector2i(13, 5)
const LIST_WIDE: int = 17
const LIST_ROW: int = 13
const NO_CODE: int = 66 ## What is said of a friend whose code is not kept.
const TOUCH_PLATE := Vector2i(112, 32)
const TOUCH_COLUMNS: Array[int] = [16, 128]
const TOUCH_ARROWS: Array[Rect2i] = [Rect2i(0, 88, 16, 16), Rect2i(240, 88, 16, 16)]
const RUBBER: int = 4

var _wanted: int = -1 ## The page whose number was touched.


func _init(shown_on: Gen4PalPadPage) -> void:
	super(shown_on)
	_page_map = SHEET_MAP
	_steps = TURN_STEPS
	_rubber = RUBBER


func _pieces_map() -> int:
	return PARTS


func _book() -> Gen4HeartGoldPalPadPage:
	return page as Gen4HeartGoldPalPadPage


func _open() -> void:
	places = page.friends.known()
	page.title(5)
	_put(BUTTON_FROM, Gen4HeartGoldPalPadPage.RETURN_PLATE)
	_cancel = _book().add_return(page.shape["front"])
	_point()
	_show()


func _close() -> void:
	page.wipe_page()
	_book().drop(_cancel)
	_dismiss()
	page.show_arrows(false)
	_put(BUTTON_GONE, Gen4HeartGoldPalPadPage.RETURN_PLATE)
	_put(NUMBERS_GONE, NUMBERS)


func _point() -> void: ## Nothing is pressed any more.
	page.show_arrows(true)
	_press(-1)


func _corner(place: int) -> Vector2i:
	return Vector2i(Gen4HeartGoldPalPadPage.RETURN_PLATE.position if place == CANCEL else Vector2i(LEFTMOST[place / HALF], FIRST_ROW + place % HALF * PLATE.y))


func _mark_page() -> void:
	_put(NUMBERS_FROM, NUMBERS)
	_put(NUMBER_NOW + Vector2i(number * NUMBER.x, 0), Rect2i(NUMBERS.position + Vector2i(number * NUMBER.x, 0), NUMBER))


func _mark_turn(step: int, before: int) -> void:
	if step == 1:
		_put(NUMBER_BEFORE + Vector2i(before * NUMBER.x, 0), Rect2i(NUMBERS.position + Vector2i(before * NUMBER.x, 0), NUMBER))
	elif step == 5:
		_mark_page()


func _light(place: int) -> void: ## The frame goes round it; the pages turn without.
	_book().cursor.visible = place >= 0
	if place >= 0:
		_book().point(CURSOR_LOOK, _corner(place) * Nds2d.TILE + CURSOR_FROM, 1, CURSOR_ORDER)


func _press(which: int) -> void:
	for place: int in PLACES:
		page.sheet.layer(page.shape["plates"]).repaint(Rect2i(_corner(place), PLATE), Gen4HeartGoldPalPadPage.PRESSED_ROW if place == which else Gen4HeartGoldPalPadPage.PLAIN_ROW)
	page.sheet.layer(page.shape["back"]).repaint(Gen4HeartGoldPalPadPage.RETURN_PLATE, PRESSED_CANCEL if which == CANCEL else PLAIN_CANCEL)


func _hear() -> Act:
	var pad: Gen4Pad = page.pad
	var act: Act = _touch(pad)
	if act != Act.NONE:
		return act
	if pad.hit(PokeButton.A):
		return _take()
	if pad.hit(PokeButton.B):
		_move_to(CANCEL)
		return _take()
	return _steer(pad)


func _take() -> Act:
	if at != CANCEL and _friend() < 0:
		return Act.NONE
	page.sound(page.shape["decide"])
	_press(at)
	return Act.LEAVE if at == CANCEL else Act.CHOOSE


func _move_to(place: int) -> void:
	at = place
	_light(at)


func _steer(pad: Gen4Pad) -> Act:
	var was: int = at
	if pad.again(PokeButton.UP):
		at = _before if at == CANCEL else at - int(at % HALF > 0)
	elif pad.again(PokeButton.DOWN):
		at = CANCEL if at % HALF == HALF - 1 or at == CANCEL else at + 1
	elif pad.again(PokeButton.LEFT) or pad.again(PokeButton.RIGHT):
		if at == CANCEL:
			return Act.NONE
		var left: bool = pad.again(PokeButton.LEFT)
		at = (at + HALF) % PLACES
		if left == (was < HALF):
			return _aside(-1 if left else 1)
	elif pad.again(PokeButton.L) or pad.again(PokeButton.R):
		return _aside(-1 if pad.again(PokeButton.L) else 1)
	if at != was:
		page.sound(page.shape["move"])
		_light(at)
		_before = was
	return Act.NONE


func _aside(way: int) -> Act:
	_book().press_arrow(int(way > 0))
	return Act.LEFT if way < 0 else Act.RIGHT


func _touch(pad: Gen4Pad) -> Act:
	if not pad.touched:
		return Act.NONE
	for place: int in PLACES + 1:
		var area := Gen4HeartGoldPalPadPage.RETURN_TOUCHED if place == CANCEL else Rect2i(Vector2i(TOUCH_COLUMNS[place / HALF], (FIRST_ROW + place % HALF * PLATE.y) * Nds2d.TILE), TOUCH_PLATE)
		if area.has_point(pad.touch):
			page.sound(page.shape["move"])
			_move_to(place)
			return _take()
	for side: int in TOUCH_ARROWS.size():
		if TOUCH_ARROWS[side].has_point(pad.touch):
			return _aside(side * 2 - 1)
	var numbers := Rect2i(NUMBERS.position * Nds2d.TILE, NUMBERS.size * Nds2d.TILE)
	return _to_page((pad.touch.x - numbers.position.x) / (NUMBER.x * Nds2d.TILE)) if numbers.has_point(pad.touch) else Act.NONE


func _to_page(wanted: int) -> Act: ## Straight to it, however far.
	if wanted == number:
		return Act.NONE
	_wanted = wanted
	return _aside(signi(wanted - number))


func _next(way: int) -> int:
	var out: int = _wanted if _wanted >= 0 else super(way)
	_wanted = -1
	return out


# --- What is done with one ------------------------------------------------------------------------------------------

func _ask_what(friend: int, entries: Array) -> int:
	await page.clock.steps(LIST_WAIT)
	page.show_arrows(false)
	var texts := PackedStringArray(entries.map(func(row: int) -> String: return page.text(row)))
	var list := Gen4HeartGoldTouchList.new(page.sheet, page.data, page.shape["front"], LIST_AT, LIST_ROW, texts, LIST_WIDE)
	_book().veil()
	await page.say(ASKED, {0: page.friends.given(friend)})
	var chosen: int = Gen4List.NOTHING
	while chosen == Gen4List.NOTHING:
		await page.clock.stepped
		chosen = list.step(page.pad)
		if list.heard != &"":
			page.sound(list.heard)
	list.close()
	page.hush()
	_book().unveil()
	return Row.CANCEL if chosen == Gen4List.CANCEL else entries[chosen]


func _open_details(friend: int) -> int:
	return await Gen4HeartGoldPalPadCard.new(_book(), places).run(friend)


func _tell_code(friend: int) -> void:
	var code: int = page.friends.code(friend)
	await page.clock.stepped
	page.sound(page.shape["decide"])
	await _show_code(NO_CODE if code == 0 else int(page.shape["their_code"]), page.in_code(code, page.friends.given(friend)))


func _rub_out() -> void:
	_light(-1)
	await super()
	_light(at)
