class_name Gen4UndergroundDecorating
extends RefCounted
## Decorating the Secret Base with the goods in its PC (`base_decoration.c`, `decoration_menu.c`): the player is out of
## the way and the pieces are set down, moved and put away with the buttons or the pen.

enum Line {
	DECOR, FIRST, ABOUT = 5, COUNT = 9, COUNT_VALUE, PLACED, NOT_HERE, BACK_IN_PC, BOULDER_GONE, BOULDER_STAYS, BOULDER_FAST, ONE_MORE, NO_MORE_BOULDERS, NO_GOODS,
	FULL, ON_DISPLAY, PC_STAYS, PC_FAST, MORE = 25,
}
enum Act { DECORATE, PUT_AWAY, MOVE, CANCEL }
enum Does { NOTHING, PICKS, GOES_BACK }

const VIEW := Vector2i(15, 17) ## The square looked at.
const START := Vector2i(16, 13)
const SHADE: int = 0 ## `FADE_TYPE_BRIGHTNESS_OUT`
const CLAMP: int = 40 ## `FADE_TYPE_CLAMP_OUT`
const MENU := Rect2i(19, 3, 12, 8)
const TITLE := Rect2i(1, 1, 7, 2)
const GOODS := Rect2i(19, 3, 12, 14)
const COUNT := Rect2i(1, 1, 8, 4)
const ARROWS_AT := Vector2i(26, 134)
const LINGERS: int = 31 ## Frames that a line stays once it is printed.
const COUNTS_AFTER: int = 10
const CURSOR: StringName = &"ug_base_cur.nsbmd"
const HELD: int = Gen4UndergroundBase.Tag.PIECES + Gen4SecretBase.PIECES
const HELD_BLINKS: int = 4 ## Frames.
const SEEN_BLINKS: int = 8
const NONE: int = 0

var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _tunnels: Gen4FieldPuzzleUnderground
var _base: Gen4SecretBase
var _places: Dictionary[StringName, Vector2i] = {} ## Where the cursor of each list was left.
var _at: Vector2i ## The square of the cursor, or of the corner of what is held.
var _drags: bool = false ## With the pen.
var _blinking: int = NONE ## The tag of the piece that does.
var _blinks: int = 0
var _timer: int = 0
var _hidden: bool = false


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows
	_page = shows.page
	_tunnels = _page.field.features.puzzle as Gen4FieldPuzzleUnderground
	_base = _tunnels.base.base


func run() -> void: ## `BaseDecoration_DecorationMenuTask`
	_page.sound(&"SEQ_SE_DP_PC_LOGIN")
	await _wipe(true, SHADE)
	_look(VIEW - _tunnels.square(), false)
	await _wipe(false, CLAMP)
	var act: int = await _choose()
	while act != Act.CANCEL:
		match act:
			Act.DECORATE: await _decorate()
			Act.PUT_AWAY: await _put_away()
			Act.MOVE: await _move()
		act = await _choose()
	_page.sound(&"SEQ_SE_DP_PC_LOGOFF")
	await _wipe(true, CLAMP)
	_look(Vector2i.ZERO, true)
	await _wipe(false, SHADE)


func _wipe(out: bool, type: int) -> void:
	_page.wipe_in_turn(out, _page.bottom if out else _page.top, _page.top if out else _page.bottom, Vector2i(type, type))
	await _shows.wait_fade()


func _look(aside: Vector2i, player: bool) -> void: ## `UndergroundPC_MoveCamera`
	_shows.body().hidden = not player
	_page.camera.shift(Vector3i(aside.x, 0, aside.y) * int(Gen4FieldPage.UNITS))


func _line(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Underground.text(_page.data, Gen4Underground.Text.DECORATING, entry, slots)


func _tell(entry: Line, slots: Dictionary = {}) -> void:
	_page.talk.say(_line(entry, slots))
	await _shows.ticked
	while _page.talk.printing():
		await _shows.ticked
	await _shows.wait(LINGERS)
	_page.talk.close_box()


func _ask(row: Dictionary, menu: StringName) -> int:
	row["place"] = _places.get(menu, Vector2i.ZERO)
	var shown := Gen4UndergroundList.new(_page, row)
	var chosen: int = Gen4List.NOTHING
	while chosen == Gen4List.NOTHING:
		await _shows.ticked
		chosen = shown.step(_page.field.pad)
	_places[menu] = Vector2i(shown.list.top, shown.list.at)
	shown.close()
	_page.talk.close_box()
	return chosen


func _choose() -> int: ## `DecorationMenu_InitMenu`
	var acts: Array = Act.values()
	var chosen: int = await _ask({
		"rows": acts.map(func(act: int) -> Array: return [_line(Line.FIRST + act), act]), "helps": acts.map(func(act: int) -> String: return _line(Line.ABOUT + act)),
		"area": MENU, "title": _line(Line.DECOR), "title_area": TITLE,
	}, &"menu")
	return Act.CANCEL if chosen == Gen4List.CANCEL else chosen


func _decorate() -> void: ## `BaseDecoration_DecorateTask`
	var goods: Array = _tunnels.own.list("goods")
	if goods.is_empty():
		await _tell(Line.NO_GOODS)
		return
	if _base.on_display() >= _base.limit():
		await _tell(Line.FULL)
		return
	while true:
		var slot: int = await _ask(_shelf(goods), &"goods")
		if slot == Gen4List.CANCEL:
			return
		if _base.shows(slot):
			await _tell(Line.ON_DISPLAY)
		elif await _put_down(slot, int(goods[slot])):
			return


func _shelf(goods: Array) -> Dictionary:
	var row: Dictionary = Gen4UndergroundPc.shelf(_page.data, _base, goods)
	var count: String = _line(Line.COUNT_VALUE, {0: Gen4SummaryText.padded(_base.on_display(), 2), 1: Gen4SummaryText.padded(_base.limit(), 2)})
	row["area"] = Rect2i(GOODS.position, Vector2i(GOODS.size.x, mini(GOODS.size.y, (goods.size() + 1) * 2)))
	row.merge({"arrows": ARROWS_AT, "title": "%s\n%s" % [_line(Line.COUNT), count], "title_area": COUNT})
	return row


func _put_down(slot: int, good: int) -> bool:
	_at = START
	_page.on_prop_add({"tag": HELD, "model": _tunnels.base.model_of(good), "at": _middle(good)})
	var placed: bool = await _carry(HELD, good, Gen4SecretBase.NOWHERE)
	_page.on_prop_remove({"tag": HELD})
	if placed:
		_page.on_prop_add(_tunnels.base.standing(_base.put(slot, _at)))
		await _tell(Line.PLACED, {0: _name(good)})
	return placed


func _name(good: int) -> String:
	return Gen4Underground.text(_page.data, Gen4Underground.Text.GOODS, good)


func _change(tag: int, how: Dictionary) -> void:
	_page.on_prop_place(how.merged({"tag": tag, "index": -1}))


func _middle(thing: int) -> Vector3:
	return Gen4UndergroundBase.middle(Rect2i(_at, _base.size_of(thing)))


func _carry(tag: int, thing: int, but: int) -> bool: ## Until it is put down, or false for B.
	_blink(tag, HELD_BLINKS)
	while true:
		await _shows.ticked
		_step_blink()
		var from: Vector2i = _at
		var does: Does = _steer(_base.size_of(thing), &"")
		if _at != from:
			_change(tag, {"at": _middle(thing)})
		if does == Does.GOES_BACK:
			break
		if does != Does.PICKS:
			continue
		if _base.fits(Rect2i(_at, _base.size_of(thing)), but):
			_page.sound(&"SEQ_SE_DP_BOWA")
			_blink(NONE)
			return true
		_page.sound(&"SEQ_SE_DP_WALL_HIT2")
		await _tell(Line.NOT_HERE)
	_blink(NONE)
	return false


## The pen moves what is held and lets go of it where it is lifted; [param at_once] it picks where it comes down.
func _steer(size: Vector2i, heard: StringName, at_once: bool = false) -> Does:
	var pad: Gen4Pad = _page.field.pad
	if pad.touched or pad.touch != Gen4Pad.NO_TOUCH and not at_once:
		_drags = _drags or pad.touched and pad.held.is_empty()
		if _drags:
			_go(Gen4UndergroundRadar.new(_shows).square(pad.touch), size)
		return Does.PICKS if at_once and _drags else Does.NOTHING
	var let_go: bool = _drags and not at_once
	_drags = false
	for button: int in Gen4FieldPuzzleUnderground.WAYS:
		if pad.again(button):
			if heard != &"":
				_page.sound(heard)
			_go(_at + Gen4Object.STEPS[Gen4FieldPuzzleUnderground.WAY_OF[button]], size)
			break
	if pad.hit(PokeButton.A):
		return Does.PICKS
	return Does.GOES_BACK if pad.hit(PokeButton.B) else Does.PICKS if let_go else Does.NOTHING


func _go(to: Vector2i, size: Vector2i) -> void:
	if Gen4SecretBase.ROOM.encloses(Rect2i(to, size)):
		_at = to


func _pick(at_once: bool) -> int: ## The place of the piece chosen with the cursor, or NOWHERE for B.
	_show_cursor()
	while true:
		await _shows.ticked
		_step_blink()
		var from: Vector2i = _at
		var does: Does = _steer(Vector2i.ONE, &"SEQ_SE_DP_BUTTON3", at_once)
		if _at != from:
			_show_cursor()
		if does == Does.GOES_BACK:
			_hide_cursor()
			return Gen4SecretBase.NOWHERE
		if does == Does.PICKS and _base.place_at(_at) != Gen4SecretBase.NOWHERE:
			return _base.place_at(_at)
	return Gen4SecretBase.NOWHERE


func _show_cursor() -> void: ## `DecorateCursor_SetPosition`; what is under it blinks.
	_page.effects.take({
		"kind": "model_add", "tag": Gen4UndergroundBase.Tag.CURSOR, "archive": CURSOR, "model": 0, "animations": PackedInt32Array(), "plays": false,
		"at": Gen4UndergroundBase.middle(Rect2i(_at, Vector2i.ONE)),
	})
	var place: int = _base.place_at(_at)
	var tag: int = Gen4UndergroundBase.Tag.PIECES + place if place != Gen4SecretBase.NOWHERE else NONE
	if tag != _blinking:
		_blink(tag, SEEN_BLINKS)


func _hide_cursor() -> void:
	_page.effects.take({"kind": "model_remove", "tag": Gen4UndergroundBase.Tag.CURSOR})
	_blink(NONE)


func _blink(tag: int, every: int = 0) -> void: ## `PropBlinkContext_Init`, after what blinked is seen again.
	if _blinking != NONE:
		_change(_blinking, {"shown": true})
	_blinking = tag
	_blinks = every
	_timer = 0
	_hidden = false


func _step_blink() -> void:
	if _blinking == NONE:
		return
	_timer += 1
	if _timer >= _blinks:
		_timer = 0
		_hidden = not _hidden
		_change(_blinking, {"shown": not _hidden})


func _put_away() -> void: ## `BaseDecoration_PutAwayTask`
	_at = START
	while true:
		var place: int = await _pick(false)
		if place == Gen4SecretBase.NOWHERE:
			return
		if place == 0:
			await _tell(Line.PC_STAYS)
		elif place <= Gen4SecretBase.MOST_GOODS:
			var name: String = _name(_base.piece(place)[0])
			_page.sound(&"SEQ_SE_DP_BOX02")
			_take_away(place)
			await _tell(Line.BACK_IN_PC, {0: name})
		elif _base.staying() == Gen4SecretBase.MOST_BOULDERS:
			await _tell(Line.BOULDER_STAYS)
		elif _base.boulders() <= _base.staying():
			await _tell(Line.NO_MORE_BOULDERS)
		else:
			await _clear_boulder(place)
			return


func _take_away(place: int) -> void:
	_hide_cursor()
	_page.on_prop_remove({"tag": Gen4UndergroundBase.Tag.PIECES + place})
	_base.remove(place)


func _clear_boulder(place: int) -> void:
	_page.sound(&"SEQ_SE_DP_F017")
	_take_away(place)
	await _tell(Line.BOULDER_GONE)
	var left: int = _base.boulders() - _base.staying()
	if left > 0:
		await _shows.wait(COUNTS_AFTER)
		await _tell(Line.ONE_MORE if left == 1 else Line.MORE, {0: str(left)})


func _move() -> void: ## `BaseDecoration_SelectGoodToMoveTask`, `BaseDecoration_MoveSelectedGoodTask`
	_at = START
	while true:
		var place: int = await _pick(true)
		if place == Gen4SecretBase.NOWHERE:
			return
		if place == 0 or place > Gen4SecretBase.MOST_GOODS:
			await _tell(Line.PC_FAST if place == 0 else Line.BOULDER_FAST)
			continue
		await _move_one(place)


func _move_one(place: int) -> void:
	var there: Array = _base.piece(place)
	var tag: int = Gen4UndergroundBase.Tag.PIECES + place
	var picked: Vector2i = _at
	_page.sound(&"SEQ_SE_DP_BOX02")
	_hide_cursor()
	_at = Vector2i(there[1], there[2])
	if await _carry(tag, there[0], place):
		_base.move(place, _at)
		await _shows.wait(LINGERS)
		return
	_at = Vector2i(there[1], there[2])
	_change(tag, {"at": _middle(there[0])})
	_at = picked
