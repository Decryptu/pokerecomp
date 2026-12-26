class_name Gen4PalPadRoster
extends RefCounted

## Platinum's FRIEND ROSTER (`ov64_0222F0C4`): four pages of eight friends, and what can be done with one of them.

enum Act { NONE, LEFT, RIGHT, LEAVE, CHOOSE }
enum Row { DETAILS = 8, REWRITE = 9, DELETE = 10, CANCEL = 11 } ## By their texts; that of who was not met has `unmet` for the first.
const ASKED: int = 12
const PIECES: int = 3 ## The archive's map of loose parts.
const PAGE_MAP: int = 2
const PAGES: int = 4
const PLACES: int = 8
const CANCEL: int = PLACES
const HALF: int = PLACES / 2
const PLATE := Vector2i(15, 4)
const COLUMNS: Array[int] = [1, 16]
const FIRST_ROW: int = 4
const CANCEL_CORNER := Vector2i(9, 20) ## Of its plate, which is as wide as the others in Diamond and Pearl.
const CANCEL_PLATE := Rect2i(11, 20, 10, 4)
const CANCEL_FROM := Vector2i(6, 0)
const CANCEL_GONE := Vector2i(0, 8)
const CANCEL_TEXT := Rect2i(13, 21, 8, 3)
const LIT: int = 6
const NOBODY := Rect2i(0, 0, 3, 4)
const MARKS := Rect2i(22, 0, 9, 3)
const MARKS_FROM := Vector2i(0, 4)
const MARKS_GONE := Vector2i(16, 0)
const MARK_NOW: int = 3 ## The column of the four marks of a page that is shown, and of one that no longer is.
const MARK_BEFORE: int = 4
const SCROLL_STEPS: int = 12
const SCROLL: int = 256
const LIST := Rect2i(16, 9, 15, 8)
const NAME_AT := Vector2i(32, 8) ## From a plate's corner.
const PERSON_AT := Vector2i(8, 6)
const PEOPLE: StringName = &"wifi_unionobj"
const PEOPLE_TILES: int = 1
const PEOPLE_CELLS: int = 17
const STANDS: int = 1 ## The sequence of somebody who looks at the player.
const RUBS_OUT: int = 2
const RUB_AT := Vector2i(0, -4)
const RUB_SOUND: StringName = &"SEQ_SE_DP_UG_025"
const RUB_EVERY: int = 2

var page: Gen4PalPadPage
var at: int = 0
var number: int = 0 ## Of the page shown.
var places: Array[int] = [] ## Where in the list each friend shown is.
var _page_map: int = PAGE_MAP
var _steps: int = SCROLL_STEPS
var _rubber: int = RUBS_OUT
var _before: int = 0
var _pieces: Dictionary
var _people: Array[Gen4Sprite] = []
var _colours := Gen4Palette.new()
var _cancel: Gen4Window


func _init(shown_on: Gen4PalPadPage) -> void:
	page = shown_on
	_pieces = page.pieces(_pieces_map())
	_colours.load(page.files, PEOPLE, 0)


func _pieces_map() -> int:
	return PIECES


func run() -> void:
	_open()
	while true:
		await page.clock.stepped
		match _hear():
			Act.LEFT: await _turn(-1)
			Act.RIGHT: await _turn(1)
			Act.CHOOSE: await _ask()
			Act.LEAVE:
				await page.clock.stepped
				_close()
				return


func _open() -> void:
	places = page.friends.known()
	page.title(5)
	_put(CANCEL_FROM, CANCEL_PLATE)
	_cancel = page.sheet.window(page.shape["front"], CANCEL_TEXT, page.shape["text_row"])
	_cancel.colours(Gen4PalPadPage.INK.x, Gen4PalPadPage.INK.y, 0)
	_cancel.fill(0)
	_cancel.write_centred(Gen4Font.of(page.data), page.text(7))
	_point()
	_show()


func _close() -> void:
	page.wipe_page()
	page.sheet.layer(page.shape["front"]).remove_child(_cancel)
	_cancel.queue_free()
	_dismiss()
	page.show_arrows(false)
	_put(CANCEL_GONE, CANCEL_PLATE)
	_put(MARKS_GONE, MARKS)


func _point() -> void: ## The arrows are for the pages.
	page.show_arrows(at != CANCEL)


func _put(from: Vector2i, to: Rect2i) -> void: ## Out of the loose parts, on the backdrop.
	page.sheet.layer(page.shape["back"]).copy_map(_pieces["entries"], _pieces["width"], Rect2i(from, to.size), to.position)


func _dismiss() -> void:
	for person: Gen4Sprite in _people:
		person.get_parent().remove_child(person)
		person.queue_free()
	_people = []


func _corner(place: int) -> Vector2i: ## In tiles.
	return Vector2i(COLUMNS[place / HALF], FIRST_ROW + place % HALF * PLATE.y)


func _show() -> void:
	_dismiss()
	page.board.fill(0)
	_draw(page.board, number, 0)
	_mark_page()
	_light(at)


func _mark_page() -> void:
	_put(MARKS_FROM, MARKS)
	_put(Vector2i(MARK_NOW, number), Rect2i(MARKS.position + Vector2i(number * 2 + 1, 1), Vector2i.ONE))


func _light(place: int) -> void:
	var plates: Gen4Layer = page.sheet.layer(page.shape["plates"])
	for other: int in PLACES:
		plates.repaint(Rect2i(_corner(other), PLATE), LIT if other == place else 0)
	page.sheet.layer(page.shape["back"]).repaint(CANCEL_PLATE, LIT if place == CANCEL else 0)


func _draw(board: Gen4Window, of_page: int, column: int) -> void: ## [param column] is where it stands beside the one that is seen, in tiles.
	var plates: Gen4Layer = page.sheet.layer(page.shape["plates"])
	page.show_map(_page_map, absi(column))
	for place: int in PLACES:
		var index: int = of_page * PLACES + place
		var friend: int = places[index] if index < places.size() else -1
		var corner: Vector2i = _corner(place)
		if friend < 0 or not page.friends.has_met(friend):
			plates.copy_map(_pieces["entries"], _pieces["width"], NOBODY, corner + Vector2i(absi(column), 0))
		else:
			_add_person(friend, (corner + Vector2i(column, 0)) * Nds2d.TILE + PERSON_AT)
		if friend >= 0:
			var inks: Vector2i = page.inks_of(friend)
			board.colours(inks.x, inks.y, 0)
			board.write(page.letters(), page.friends.given(friend), corner.x * Nds2d.TILE + NAME_AT.x, corner.y * Nds2d.TILE + NAME_AT.y)


func _add_person(friend: int, corner: Vector2i) -> void:
	var look: int = _look_of(friend)
	var cells: Gen4Cells = Gen4Cells.open(page.files, PEOPLE, PEOPLE_TILES + look, PEOPLE_CELLS + look * 2, PEOPLE_CELLS + look * 2 + 1)
	var person: Gen4Sprite = page.sheet.sprite(cells, STANDS, corner, 1, 9)
	person.palette = _colours
	_people.append(person)


func _look_of(friend: int) -> int: ## The boys' eight, then the girls'.
	return maxi((Gen4ScriptNames.LOOKS[0] + Gen4ScriptNames.LOOKS[1]).find(page.friends.value(friend, "look")), 0)


func _hear() -> Act:
	var pad: Gen4Pad = page.pad
	if pad.hit(PokeButton.A):
		if at != CANCEL and _friend() < 0:
			return Act.NONE
		page.sound(page.shape["decide"])
		return Act.LEAVE if at == CANCEL else Act.CHOOSE
	if pad.hit(PokeButton.B):
		page.sound(page.shape["decide"])
		return Act.LEAVE
	var was: int = at
	var act: Act = Act.NONE
	if pad.again(PokeButton.UP):
		at = _before if at == CANCEL else at - int(at % HALF > 0)
	elif pad.again(PokeButton.DOWN):
		if at != CANCEL:
			at = CANCEL if at % HALF == HALF - 1 else at + 1
	elif at != CANCEL and (pad.again(PokeButton.LEFT) or pad.again(PokeButton.RIGHT)):
		var left: bool = pad.again(PokeButton.LEFT)
		act = Act.NONE if left == (at >= HALF) else Act.LEFT if left else Act.RIGHT
		at = (at + HALF) % PLACES
	if at != was:
		_point()
		if act == Act.NONE:
			page.sound(page.shape["move"])
			_light(at)
			_before = was
	return act


func _friend() -> int: ## The place in the list of who is under the cursor, or -1.
	var index: int = number * PLACES + at
	return places[index] if index < places.size() else -1


func _turn(way: int) -> void: ## The next page comes in beside this one.
	var before: int = number
	var layers: Array[Gen4Layer] = [page.sheet.layer(page.shape["plates"]), page.sheet.layer(page.shape["text"])]
	number = _next(way)
	await page.clock.stepped
	var beside: Gen4Window = page.add_board(32 * way)
	_draw(beside, number, 32 * way)
	_light(-1)
	page.hold_arrows(true)
	page.sound(&"SEQ_SE_DP_SELECT5")
	for step: int in _steps + 1:
		await page.clock.stepped
		var moved: int = step * SCROLL / _steps * way
		for layer: Gen4Layer in layers:
			layer.scroll.x = moved if step < _steps else 0
		page.board.position.x = -moved
		beside.position.x = SCROLL * way - moved
		for person: Gen4Sprite in _people:
			person.position.x -= (step * SCROLL / _steps - maxi(step - 1, 0) * SCROLL / _steps) * way
		_mark_turn(step, before)
	beside.get_parent().remove_child(beside)
	beside.queue_free()
	page.board.position.x = 0
	page.hold_arrows(false)
	_show()


func _next(way: int) -> int:
	return posmod(number + way, PAGES)


func _mark_turn(step: int, before: int) -> void:
	if step in [1, 2]:
		_put(Vector2i(MARK_BEFORE, before), Rect2i(MARKS.position + Vector2i(before * 2 + 1, 1), Vector2i.ONE))
	elif step in [7, 8]:
		_mark_page()


# --- What is done with one ------------------------------------------------------------------------------------------

func _ask() -> void:
	var friend: int = _friend()
	var first: int = Row.DETAILS if page.friends.has_met(friend) else int(page.shape["unmet"])
	var chosen: int = await _ask_what(friend, [first, Row.REWRITE, Row.DELETE, Row.CANCEL])
	match chosen:
		Row.DETAILS: await _look(friend)
		Row.REWRITE: await _rewrite(friend)
		Row.DELETE: await _delete(friend)
		page.shape.unmet: await _tell_code(friend)
	_point()


func _ask_what(friend: int, entries: Array) -> int: ## One of those texts.
	await page.clock.stepped
	var rows: Array = entries.map(func(row: int) -> Array: return [page.text(row), row])
	var window: Gen4Window = page.sheet.window(page.shape["front"], LIST, page.shape["text_row"])
	window.frame(page.data, Gen4Window.Frame.SYSTEM)
	var list := Gen4List.new(window, Gen4Font.of(page.data), rows, rows.size())
	list.text_x = 8
	list.draw()
	page.show_arrows(false)
	await page.say(ASKED, {0: page.friends.given(friend)})
	var chosen: int = await _pick(list)
	page.hush()
	window.get_parent().remove_child(window)
	window.queue_free()
	return chosen


func _pick(list: Gen4List) -> int:
	while true:
		await page.clock.stepped
		var chosen: int = list.step(page.pad)
		if list.moved or chosen != Gen4List.NOTHING:
			page.sound(Gen4PalPadPage.CONFIRM)
		if chosen != Gen4List.NOTHING:
			return chosen
	return Gen4List.CANCEL


func _look(friend: int) -> void:
	await page.clock.steps(4)
	_close()
	await page.clock.steps(page.shape["rest"])
	var index: int = places.find(await _open_details(friend))
	number = index / PLACES
	at = index % PLACES
	await page.clock.steps(page.shape["rest"])
	_open()


func _open_details(friend: int) -> int: ## Whom it was left at.
	return await Gen4PalPadCard.new(page, places).run(friend)


func _rewrite(friend: int) -> void:
	await page.away()
	_people = []
	var told: Dictionary = await page.visit(Gen4NamingPage.new(page.data, page.state, Gen4NamingPage.Kind.FRIEND, {"text": page.friends.given(friend)}))
	if String(told.get("name", "")) != "":
		page.friends.rename(friend, told["name"])
	page.set_up()
	_open()
	await page.uncover()


func _tell_code(friend: int) -> void:
	await _say_code(friend)


func _say_code(friend: int, at_once: bool = false) -> void: ## Nothing of somebody whose code is not kept.
	var code: int = page.friends.code(friend)
	if code == 0:
		return
	await page.clock.stepped
	page.sound(page.shape["decide"])
	await _show_code(page.shape["their_code"], page.in_code(code, page.friends.given(friend)), at_once)


func _show_code(entry: int, slots: Dictionary, at_once: bool = false) -> void:
	await page.say(entry, slots, at_once)
	await page.clock.until(func() -> bool: return not page.pad.pressed.is_empty() or page.pad.touched)
	page.hush()


func _is_sure(friend: int) -> bool:
	await page.say(page.shape["delete"], {0: page.friends.given(friend)})
	var sure: bool = await page.agree(true)
	page.hush()
	return sure


func _delete(friend: int) -> void:
	if not await _is_sure(friend):
		return
	await _rub_out()
	page.friends.remove(friend)
	places = page.friends.known()
	_show()


func _rub_out() -> void: ## A shape within which neither the names nor who stands there is seen (`GX_SetVisibleWnd`).
	var rubber: Gen4Sprite = page.sheet.sprite(page.cells, _rubber, _corner(at) * Nds2d.TILE + RUB_AT)
	rubber.speed = Gen4Sprite.SPEED
	rubber.visible = false
	var shown: Array[Gen4Picture] = [page.board]
	for person: Gen4Sprite in _people:
		shown.append(_flat(person))
	_dismiss()
	var heard: int = 0
	page.sound(RUB_SOUND)
	while not rubber.finished():
		_rub(rubber, shown)
		await page.clock.stepped
		if rubber.frame - heard >= RUB_EVERY:
			heard = rubber.frame
			page.sound(RUB_SOUND)
	for gone: Node2D in shown.slice(1) + [rubber]:
		gone.get_parent().remove_child(gone)
		gone.queue_free()


func _flat(person: Gen4Sprite) -> Gen4Picture: ## As it stands, to be rubbed at.
	var out := Gen4Picture.new()
	var cell: int = person.cells.sequences[STANDS]["frames"][person.frame]["cell"]
	out.palette = person.palette
	out.position = person.position
	out.z_index = person.z_index
	out.show_pixels(person.cells.image(cell).duplicate() as Image, person.cells.offset(cell))
	page.sheet.add_child(out)
	return out


func _rub(rubber: Gen4Sprite, shown: Array[Gen4Picture]) -> void:
	var cell: int = rubber.cells.sequences[_rubber]["frames"][rubber.frame]["cell"]
	var form: Image = rubber.cells.image(cell)
	var corner: Vector2i = Vector2i(rubber.position) + rubber.cells.offset(cell)
	var nothing := Image.create_empty(form.get_width(), form.get_height(), false, Image.FORMAT_R8)
	for picture: Gen4Picture in shown:
		picture.pixels.blit_rect_mask(nothing, Gen4Window.mask(form), Rect2i(Vector2i.ZERO, form.get_size()), corner - Vector2i(picture.position) - picture.origin)
		picture.touch()
