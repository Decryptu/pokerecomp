class_name Gen4HeartGoldAlbumPage
extends Gen4Page
## HeartGold's photo album (`overlay_109`), at a Pokémon Center's PC: the photos of [Gen4Photos] to be seen again, put in
## another order or thrown away.

const PLACES: int = Gen4HeartGoldAlbumView.PLACES
const ROWS: int = Gen4HeartGoldAlbumView.ROWS
const COLUMNS: int = Gen4HeartGoldAlbumView.COLUMNS
const MOVED: StringName = &"SEQ_SE_DP_SELECT"
const TURNED: StringName = &"SEQ_SE_GS_ALBUMMEKURU"
const LEAVES := Rect2i(194, 162, 60, 26)
const TURNS: Array[Rect2i] = [Rect2i(8, 48, 16, 32), Rect2i(232, 48, 16, 32)]
const PRESS_AT: Array[int] = [32, 80, 136, 184] ## A photo's place for the pen, by its column,
const PRESS_SIZE := Vector2i(40, 32)
const PRESS_FROM: int = 12 ## and from the top, with so much from one to the next.
const PRESS_APART: int = 40
const BOX := Rect2i(2, 19, 19, 4)
const MENU_AT := Vector2i(24, 11)
const MENU_ROW: int = 11 ## Of colours, as the next but one.
const MENU_WIDTH: int = 6
const PROMPT_AT := Vector2i(25, 16)
const PROMPT_TILE: int = 122
const PROMPT_ROW: int = 14
const EMPTY_STEPS: int = 15 ## Two photos about to change places are not seen,
const TOLD_STEPS: int = 30 ## and that they did is said for so long at least.

var state: Gen4State
var photos: Array
var turned: int = 0 ## The page.
var at := Vector2i.ZERO ## The cursor's column and row, the last of which is the exit.
var chosen: int = -1
var moving: bool = false ## The next one chosen changes places with [member chosen].
var view: Gen4HeartGoldAlbumView
var _doing := Callable() ## Given the pad on every step.
var _steps: int = 0
var _way: int = 0
var _menu: Gen4HeartGoldTouchList
var _prompt: Gen4YesNoPrompt
var _box: Gen4Window
var _printer: Gen4Printer


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	photos = Gen4Photos.all(state)
	view = Gen4HeartGoldAlbumView.new(data, state, top, bottom)
	_box = bottom.window(Gen4HeartGoldAlbumView.TALK, BOX)
	_box.palette.put(Gen4Font.battle_colours(data))
	_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_open_at(0)


func _open_at(photo: int) -> void:
	turned = photo / PLACES
	_settle(photo)
	_look()
	fade(DARK, 0)


func _look() -> void: ## As when nothing has been chosen.
	chosen = -1
	moving = false
	view.note.tell({})
	view.mark(at, false)
	view.point(at)
	_say(Gen4HeartGoldAlbumView.Text.SELECT)
	_doing = _browse


func _settle(photo: int) -> void:
	at = Gen4HeartGoldAlbumView.place(photo)
	view.draw(photos, turned)
	view.show_arrows(turned > 0, turned < _last_page())


func _last_page() -> int:
	return maxi(photos.size() - 1, 0) / PLACES


func _say(text: Gen4HeartGoldAlbumView.Text, instant: bool = true) -> void:
	_box.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(_box, Gen4Font.of(data), data.gen4_text(Gen4Photos.TEXTS)[text])
	_printer.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]
	if instant:
		_printer.finish()


func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	if not fading() and not finished:
		_doing.call(pad)
	if not _printer.done:
		_printer.step(pad)


# The leaves.


func _browse(pad: Gen4Pad) -> void:
	if pad.touched and _press(pad):
		return
	if pad.hit(PokeButton.A):
		if at.y == ROWS:
			_turn_away()
		else:
			_choose()
	elif pad.hit(PokeButton.B):
		_turn_away()
	elif pad.hit(PokeButton.LEFT):
		_go_aside(-1)
	elif pad.hit(PokeButton.RIGHT):
		_go_aside(1)
	elif pad.hit(PokeButton.UP) or pad.hit(PokeButton.DOWN):
		_point(Vector2i(at.x, posmod(at.y + (1 if pad.hit(PokeButton.DOWN) else -1), ROWS + 1)))


func _press(pad: Gen4Pad) -> bool:
	for row: int in ROWS:
		for column: int in COLUMNS:
			if pad.touched_in(Rect2i(Vector2i(PRESS_AT[column], PRESS_FROM + row * PRESS_APART), PRESS_SIZE)):
				_point(Vector2i(column, row))
				_choose()
				return true
	for way: int in TURNS.size():
		if pad.touched_in(TURNS[way]):
			_turn(way * 2 - 1)
			return true
	if pad.touched_in(LEAVES):
		_turn_away()
		return true
	return false


func _point(spot: Vector2i) -> void:
	at = spot
	sound(MOVED)
	view.point(at)


func _go_aside(way: int) -> void:
	if at.y == ROWS:
		return
	if at.x + way >= 0 and at.x + way < COLUMNS:
		_point(at + Vector2i(way, 0))
	elif _turn(way) and moving:
		at.x = posmod(at.x + way, COLUMNS)


func _turn(way: int) -> bool:
	if turned + way < 0 or turned + way > _last_page():
		return false
	view.press(Gen4HeartGoldAlbumView.Part.ON if way > 0 else Gen4HeartGoldAlbumView.Part.BACK)
	sound(TURNED)
	_way = way
	_steps = 0
	_doing = _turn_leaf
	return true


func _turn_leaf(_pad: Gen4Pad) -> void: ## `ov109_021E656C` and `ov109_021E66C4`: over the next page's leaf goes the last one, then the back of it over the last page's other.
	var last: int = Gen4HeartGoldAlbumView.TURN.size() - 1
	var before: Gen4HeartGoldAlbumView.Leaf = Gen4HeartGoldAlbumView.Leaf.RIGHT if _way > 0 else Gen4HeartGoldAlbumView.Leaf.LEFT
	var after: Gen4HeartGoldAlbumView.Leaf = Gen4HeartGoldAlbumView.Leaf.LEFT if _way > 0 else Gen4HeartGoldAlbumView.Leaf.RIGHT
	view.turn_leaf(mini(_steps, last * 2 - _steps))
	if _steps == 0:
		view.point(at, false)
		view.mark(at, false)
		view.lift_leaf(photos, turned, before)
		view.draw(photos, turned + _way, before)
	elif _steps == last:
		view.lift_leaf(photos, turned + _way, after)
	elif _steps == last * 2:
		view.lay_leaf()
		turned += _way
		view.draw(photos, turned, after)
		view.show_arrows(turned > 0, turned < _last_page())
		view.point(at)
		_mark(moving)
		_doing = _browse
	_steps += 1


func _mark(shown: bool) -> void:
	view.mark(Gen4HeartGoldAlbumView.place(maxi(chosen, 0)), shown and chosen / PLACES == turned)


func _turn_away() -> void: ## EXIT, or no exchange after all.
	sound(MOVED)
	view.press(Gen4HeartGoldAlbumView.Part.EXIT)
	if not moving:
		_doing = func(_pad: Gen4Pad) -> void: leave()
		return
	_look()
	_doing = func(pad: Gen4Pad) -> void:
		if not view.pressing_exit():
			view.release_exit()
			_doing = _browse
			_browse(pad)


# A photo.


func _choose() -> void:
	var photo: int = Gen4HeartGoldAlbumView.photo_at(turned, at)
	if photo >= photos.size():
		return
	sound(MOVED)
	if moving:
		_change_places(photo)
		return
	chosen = photo
	view.point(at, false)
	view.note.tell(photos[chosen])
	_mark(true)
	var names: PackedStringArray = data.gen4_text(Gen4Photos.TEXTS).slice(Gen4HeartGoldAlbumView.Text.VIEW, Gen4HeartGoldAlbumView.Text.CANCEL + 1)
	_menu = Gen4HeartGoldTouchList.new(bottom, data, Gen4HeartGoldAlbumView.TALK, MENU_AT, MENU_ROW, names, MENU_WIDTH)
	_doing = _hear_menu


func _hear_menu(pad: Gen4Pad) -> void:
	var pressed: int = _menu.step(pad)
	if _menu.heard != &"":
		sound(_menu.heard)
	if pressed == Gen4List.NOTHING:
		return
	_menu.close()
	_menu = null
	match Gen4HeartGoldAlbumView.Text.CANCEL if pressed == Gen4List.CANCEL else Gen4HeartGoldAlbumView.Text.VIEW + pressed:
		Gen4HeartGoldAlbumView.Text.VIEW:
			_doing = func(_pad: Gen4Pad) -> void: fade(0, DARK, 6, 1, _view)
		Gen4HeartGoldAlbumView.Text.DELETE:
			_say(Gen4HeartGoldAlbumView.Text.OK)
			_doing = _ask
		Gen4HeartGoldAlbumView.Text.MOVE:
			moving = true
			view.point(at)
			_say(Gen4HeartGoldAlbumView.Text.SWITCH)
			_doing = _browse
		_:
			_look()


func _view() -> void:
	var page := Gen4HeartGoldPhotoPage.new(data, state, chosen)
	open(page, func(answer: Dictionary) -> void: _open_at(int(answer["photo"])))


func _ask(pad: Gen4Pad) -> void:
	if _prompt == null:
		_prompt = Gen4YesNoPrompt.new(bottom, data, Gen4HeartGoldAlbumView.TALK, PROMPT_AT, PROMPT_TILE, PROMPT_ROW, false, true)
		return
	var answer: int = _prompt.step(pad)
	if _prompt.heard != &"":
		sound(_prompt.heard)
	if answer == Gen4List.NOTHING:
		return
	_prompt.close()
	_prompt = null
	if answer == Gen4YesNoPrompt.YES:
		_throw_away()
	_look()


func _throw_away() -> void: ## The others close up (`ov109_021E5DEC`).
	photos.remove_at(chosen)
	var next: int = mini(chosen, photos.size() - 1)
	turned = maxi(next, 0) / PLACES
	_settle(maxi(next, 0))
	if photos.is_empty():
		at = Vector2i(COLUMNS - 1, ROWS)


func _change_places(photo: int) -> void:
	view.note.tell({})
	view.mark(at, false)
	if photo == chosen:
		_look()
		return
	var other: Variant = photos[photo]
	photos[photo] = photos[chosen]
	photos[chosen] = other
	for one: int in [photo, chosen]:
		if one / PLACES == turned:
			view.clear_place(Gen4HeartGoldAlbumView.place(one))
	view.point(at, false)
	_steps = 0
	_doing = func(_pad: Gen4Pad) -> void:
		_steps += 1
		if _steps == EMPTY_STEPS:
			view.draw(photos, turned)
			_say(Gen4HeartGoldAlbumView.Text.SWITCHED, false)
		elif _steps >= EMPTY_STEPS + TOLD_STEPS and _printer.done:
			_doing = _end_change


func _end_change(_pad: Gen4Pad) -> void:
	sound(MOVED)
	_look()
