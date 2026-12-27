class_name Gen4TrainerCasePage
extends Gen4Page

## The Sinnoh TRAINER CARD (`applications/trainer_case`): the card on the top screen, which A turns
## over, and the badge case on the lower one, which the pen opens and polishes badges in. How
## HeartGold's differs is [Gen4HeartGoldTrainerCardPage]'s.

enum State { SHOWN, TURNING, LID }
const ARCHIVE: StringName = &"trainer_case"
const MEMBERS: Dictionary = { ## Platinum added three cases and the older player's picture.
	&"diamond": {"cards": 0, "no_dex": 6, "cases": {&"diamond": 7, &"pearl": 8}, "lid_colours": 10, "sprite_colours": 11, "badges": 13, "card": 23, "case": 24, "badge_case": 25, "lid": 26,
		"player": 27, "sprites": 28, "front": 30, "back": 31, "case_map": 32, "badge_case_map": 33, "lid_map": 34, "player_map": 35, "cells": 37},
	&"platinum": {"cards": 0, "no_dex": 6, "cases": {&"platinum": 10}, "lid_colours": 13, "sprite_colours": 14, "badges": 16, "card": 27, "case": 28, "badge_case": 29, "lid": 30,
		"player": 31, "sprites": 33, "front": 35, "back": 36, "case_map": 37, "badge_case_map": 38, "lid_map": 39, "player_map": 40, "cells": 44},
}
const ANIMATIONS: int = 2 ## The animations follow both files of cells.
const BANKS: Dictionary = {&"diamond": 557, &"platinum": 616}
const MONTHS: Dictionary = {&"diamond": 364, &"platinum": 414, &"heartgold": 239}
const FRONT: Array[Rect2i] = [ ## In tiles; the text of each is the entry of its number.
	Rect2i(2, 4, 17, 2), Rect2i(2, 6, 17, 2), Rect2i(2, 9, 17, 2), Rect2i(2, 12, 17, 2), Rect2i(2, 15, 17, 2), Rect2i(2, 18, 28, 2), Rect2i(2, 20, 28, 2),
]
const BACK: Array[Rect2i] = [Rect2i(2, 2, 28, 4), Rect2i(2, 7, 28, 2), Rect2i(2, 9, 28, 2), Rect2i(2, 11, 28, 2)]
const DEX_ROW: int = 3
const TIME_ROW: int = 5
enum Entry { COLON = 11, NO_DATE = 12, MONEY = 14, TIME = 15, TIME_NO_COLON = 16, DATE = 17, WON = 18, LOST = 19, BLANK_DATE = 20 }
const TURNING_HEIGHT: float = 1.0 + 2.0 / 64.0
const THINNEST: float = 36.0 / 4096.0
const COLON: Rect2i = Rect2i(205, 0, 5, 16)
const TEXT_ROW: int = 15
const INK := Vector2i(1, 2)
const SIGNATURE := Rect2i(4, 14, 24, 8)
const BUTTON := Rect2i(120, 152, 32, 32) ## Opens and closes the case.
const BUTTON_MAP := Rect2i(14, 19, 4, 4)
const BUTTON_TILE: int = 128
const PUSHED: Array[int] = [1, 2, 2] ## The button's pictures, one a step.
const RELEASED: Array[int] = [1, 0, 0]
const BADGE_X: Array[int] = [24, 80, 136, 192]
const BADGE_WIDTHS: Array[int] = [40, 40, 32, 40]
const BADGE_Y: Array[int] = [40, 96]
const SLOT_PIXEL: int = 6 ## Of the case where a badge lies.
const LID_SPEEDS: Array[int] = [2, 2, 2, 2, 2, 4, 4, 4, 4, 4, 8, 8, 8, 8] ## In 64ths of the lid's height.
const CHIMES: Array[int] = [0, 128, 256, 320, 448, 576, 704, 768] ## Pitch of each badge, in 64ths of a semitone.
const POLISH_LEVELS: Array[int] = [100, 140, 170, 190] ## Dirty, plain, two sparkles, four sparkles.
const POLISH_STROKES: Array[int] = [1, 3, 4, 15, 15] ## Strokes a point takes at each level.
const MOST_POLISH: int = 199
const FIRST_POLISH: int = 140
const DIRT: int = 10 ## A day.
const TIDY: int = 3 ## The level from which a badge sparkles.
const RECORD_SCORE: Dictionary = {&"diamond": 0, &"platinum": 1, &"heartgold": 2}
const LINK_RECORDS: Dictionary = {"trades": [19, 24], "won": [21, 26], "lost": [22, 27], "times": [19, 20, 24, 25, 32]}
const LINK_CONTESTS: Dictionary = {&"diamond": 64, &"platinum": 91, &"heartgold": 92} ## One more of the times.

var _state: Gen4State
var _stage: Gen4Surface ## The card's screen.
var _front_areas: Array[Rect2i] = FRONT
var _back_areas: Array[Rect2i] = BACK
var _signature_area: Rect2i = SIGNATURE
var _texts: PackedStringArray ## By [enum Entry].
var _doing: State = State.SHOWN
var _member: Dictionary
var _windows: Array[Gen4Window] = []
var _back: bool = false
var _open: bool = false
var _width: float = 1.0 ## The card's, while it turns.
var _pace: int = 8
var _lid: float = 1.0
var _lid_step: int = 0
var _button: Array[int] = [] ## Pictures it still goes through.
var _pressing: bool = false
var _badges: Array[Gen4Sprite] = []
var _sparkles: Array[Gen4Sprite] = []
var _flash: Gen4Sprite
var _polish: Array[int] = []
var _strokes: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var _pen := Gen4Pad.NO_TOUCH
var _stroke := Vector2i.ZERO ## The way the pen went last.
var _rub: int = 0
var _clock: int = 0
var mine: bool = true ## Another player's clock stands still and their badges take no polish.


static func for_game(game_data: GameData, state: Gen4State) -> Gen4TrainerCasePage:
	return Gen4HeartGoldTrainerCardPage.new(game_data, state) if Gen4Layout.family(game_data.id) == &"heartgold" else Gen4TrainerCasePage.new(game_data, state)


func _init(game_data: GameData, state: Gen4State) -> void:
	super(game_data)
	_state = state
	_set_up()
	_write_front()
	sound(&"SEQ_SE_DP_CARD3")
	_appear()


func _set_up() -> void:
	_stage = top
	_member = MEMBERS[Gen4Layout.family(data.id)]
	_texts = data.gen4_text(BANKS[Gen4Layout.family(data.id)])
	_polish.assign(shine(_state))
	_open_card()
	_open_badges()


func _appear() -> void:
	fade(DARK, 0)


func _case() -> Dictionary:
	return _state.extra.get("trainer_case", {})


func _open_card() -> void:
	top.colours.load(files, ARCHIVE, _member["cards"])
	var card: int = _member["cards"] + Gen4FieldRecords.card_level(files, _state, Gen4Layout.family(data.id)) if _has_dex() else _member["no_dex"]
	top.colours.load(files, ARCHIVE, card, 1, 3, 1)
	top.colours.load(files, ARCHIVE, card, TEXT_ROW, 1, TEXT_ROW)
	top.colours.load(files, ARCHIVE, (_member["cases"] as Dictionary)[data.id], 0, 1)
	_show(top, 1, "case", "case_map", 3)
	_show(top, 2, "card", "front", 2)
	_show_player()
	for number: int in [2, 3]:
		top.layer(number).step = 0
	_show(bottom, 2, "badge_case", "badge_case_map", 3)
	_show(bottom, 3, "lid", "lid_map", 0)
	bottom.layer(3).step = 0
	bottom.colours.load(files, ARCHIVE, _member["lid_colours"])
	bottom.colours.load(files, ARCHIVE, (_member["cases"] as Dictionary)[data.id], 0, 1)


func _show(screen: Gen4Surface, number: int, tiles: String, map: String, priority: int, after: int = 0) -> void:
	screen.layer(number).load_tiles(files, ARCHIVE, _member[tiles])
	screen.layer(number).load_map(files, ARCHIVE, int(_member[map]) + after)
	screen.set_priority(number, priority)


func _open_badges() -> void:
	bottom.sprite_colours.load(files, ARCHIVE, _member["sprite_colours"])
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, _member["sprites"], _member["cells"], int(_member["cells"]) + ANIMATIONS)
	for badge: int in CHIMES.size():
		var column: int = BADGE_X[badge % 4]
		var held: Gen4Sprite = bottom.sprite(cells, badge, Vector2i(column, 40 + 32 * (badge / 4)), 2)
		held.playing = false
		held.visible = _has_badge(badge)
		_badges.append(held)
		_sparkles.append(bottom.sprite(cells, CHIMES.size(), Vector2i(column, BADGE_Y[badge / 4]), 1))
		_show_polish(badge)
	_flash = bottom.sprite(cells, CHIMES.size() + 2, Vector2i(96, 136), 0)
	_flash.visible = false
	for moving: Gen4Sprite in _sparkles + [_flash]:
		moving.speed = Gen4Sprite.SPEED


func _has_dex() -> bool:
	return Gen4PokedexRecords.is_obtained(_state)


static func shine(state: Gen4State) -> Array: ## Of the eight badges, before anybody polished them too.
	var kept: Dictionary = state.extra.get("trainer_case", {})
	return kept["polish"] if kept.has("polish") else range(8).map(func(_badge: int) -> int: return FIRST_POLISH)


static func gather_dirt(state: Gen4State, days: int) -> void: ## `TrainerCase_AccumulateBadgeDirt`
	var kept: Dictionary = state.extra.get("trainer_case", {}).duplicate()
	kept["polish"] = range(8).map(func(badge: int) -> int:
			return int(shine(state)[badge]) if state.badges >> badge & 1 == 0 else maxi(int(shine(state)[badge]) - DIRT * days, 0))
	state.extra["trainer_case"] = kept


func _has_badge(badge: int) -> bool:
	return _state.badges >> badge & 1 == 1


func _level(badge: int) -> int:
	var out: int = 0
	while out < POLISH_LEVELS.size() and _polish[badge] >= POLISH_LEVELS[out]:
		out += 1
	return out


func _show_polish(badge: int) -> void: ## The badge's own file holds its four stages of dirt, the clean one first.
	var level: int = _level(badge)
	bottom.sprite_colours.load(files, ARCHIVE, int(_member["badges"]) + badge, badge, 1, maxi(TIDY - level, 0))
	_sparkles[badge].visible = _has_badge(badge) and level >= TIDY
	_sparkles[badge].play(CHIMES.size() + int(level > TIDY))


func _add_window(area: Rect2i, text: int) -> Gen4Window:
	var out: Gen4Window = _stage.window(3, area, TEXT_ROW)
	out.colours(INK.x, INK.y, 0)
	out.fill(0)
	out.write(Gen4Font.of(data), _texts[text])
	_windows.append(out)
	return out


func _clear_windows() -> void:
	for window: Gen4Window in _windows:
		window.get_parent().remove_child(window)
		window.queue_free()
	_windows = []


func _right(window: Gen4Window, text: String, y: int = 0, before: int = 0) -> void:
	window.write_right(Gen4Font.of(data), text, window.tiles.x * Nds2d.TILE - before, y)


func _write_front() -> void:
	for row: int in _front_areas.size():
		_add_window(_front_areas[row], row)
	_right(_windows[0], "%05d" % (_state.trainer_id & 0xFFFF))
	_right(_windows[1], _state.player_name)
	_right(_windows[2], Gen4Text.filled(_texts[Entry.MONEY], {5: str(_state.money)}))
	if _has_dex():
		_right(_windows[DEX_ROW], str(Gen4FieldRecords.told(files, _state, Gen4Layout.family(data.id))))
	else:
		_windows[DEX_ROW].fill(0)
	_right(_windows[4], str(_record(RECORD_SCORE[Gen4Layout.family(data.id)])))
	_write_time()
	_right(_windows[6], _date(_state.extra.get("started", [])))


func _write_back() -> void:
	for row: int in _back_areas.size():
		_add_window(_back_areas[row], _front_areas.size() + row)
	var done: Array = _state.extra.get("completed", []) if _state.flag(Gen4FieldFlags.CLEARED) else []
	_right(_windows[0], _date(done))
	var dashes: String = _texts[Entry.NO_DATE]
	_right(_windows[0], Gen4Text.filled(_texts[Entry.TIME], {0: Gen4SummaryText.padded(int(done[3]), 3), 1: "%02d" % int(done[4])} if done.size() > 4 else {0: dashes, 1: dashes}), 16)
	_right(_windows[1], str(mini(_records("times"), 999999)))
	for side: Array in [[Entry.WON, 14, "won", 64], [Entry.LOST, 22, "lost", 0]]:
		_windows[2].write(Gen4Font.of(data), _texts[side[0]], int(side[1]) * Nds2d.TILE)
		_right(_windows[2], str(mini(_records(side[2]), 9999)), 0, side[3])
	_right(_windows[3], str(mini(_records("trades"), 99999)))


func _record(number: int) -> int:
	return int((_state.extra.get("records", {}) as Dictionary).get(number, 0)) # A loaded save has whole numbers for keys.


func _records(kind: String) -> int:
	var numbers: Array = LINK_RECORDS[kind] + ([LINK_CONTESTS[Gen4Layout.family(data.id)]] if kind == "times" else [])
	return numbers.reduce(func(sum: int, number: int) -> int: return sum + _record(number), 0)


func _time(seconds: int, entry: Entry) -> String:
	return Gen4Text.filled(_texts[entry], {0: Gen4SummaryText.padded(mini(seconds / 3600, 999), 3), 1: "%02d" % (seconds / 60 % 60)})


func _date(row: Array) -> String:
	if row.size() < 3:
		return _texts[Entry.BLANK_DATE]
	var month: String = data.gen4_text(MONTHS[Gen4Layout.family(data.id)])[clampi(int(row[1]) - 1, 0, 11)]
	return Gen4Text.filled(_texts[Entry.DATE], {2: "%02d" % int(row[0]), 3: month, 4: "%02d" % int(row[2])})


func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	if not fading():
		match _doing:
			State.SHOWN:
				_listen(pad)
				_tick()
			State.TURNING:
				_turn()
			State.LID:
				_press(pad)
				_move_lid()
	if not _button.is_empty():
		_draw_button(_button.pop_front())


func _listen(pad: Gen4Pad) -> void:
	_press(pad)
	if pad.touch != Gen4Pad.NO_TOUCH:
		_rub_badge(pad)
		return
	_pen = pad.touch
	_stroke = Vector2i.ZERO
	_rub = 0
	if pad.hit(PokeButton.A):
		_begin_turn()
	elif pad.hit(PokeButton.B):
		sound(&"SEQ_SE_DP_SELECT")
		_keep_polish()
		leave()


func _begin_turn() -> void:
	sound(&"SEQ_SE_DP_CARD5")
	_doing = State.TURNING
	_pace = 8
	_width = TURNING_HEIGHT


func _write_time() -> void:
	_windows[TIME_ROW].fill_rect(Rect2i(184, 0, 40, 16), 0)
	_right(_windows[TIME_ROW], _time(_state.play_seconds, Entry.TIME_NO_COLON))
	_windows[TIME_ROW].write(Gen4Font.of(data), _texts[Entry.COLON], COLON.position.x)


func _tick() -> void: ## The colon goes out for half of every second.
	if mine and not _back:
		if _clock == 15:
			_write_time()
		elif _clock == 0:
			_windows[TIME_ROW].fill_rect(COLON, 0)
	_clock = (_clock + 1) % STEPS_PER_SECOND


func _turn() -> void: ## `TrainerCase_FlipTrainerCard`: narrower, over, and wide again, at a pace that doubles.
	if _pace >= 0 and _width > THINNEST:
		_width -= 2.0 / (1 << _pace)
		_pace = maxi(_pace - 1, 1)
		_width = maxf(_width, THINNEST)
	elif _pace >= 0:
		_turn_over()
		_pace = -_pace
	else:
		_pace = maxi(_pace - 1, -8)
		_width = minf(_width + 2.0 / (1 << -_pace), 1.0)
		if _width == 1.0:
			_doing = State.SHOWN
	for number: int in [2, 3]:
		_stage.stretch(number, Vector2(_width, 1.0 if _doing == State.SHOWN else TURNING_HEIGHT))


func _turn_over() -> void:
	_back = not _back
	_show_side()


func _show_side() -> void:
	_clear_windows()
	_stage.layer(2).load_map(files, ARCHIVE, _member["back" if _back else "front"])
	_stage.layer(3).clear()
	if _back:
		_write_back()
		_show_signature()
	else:
		_show_player()
		_write_front()


func _show_player() -> void:
	_show(top, 3, "player", "player_map", 0, _state.gender)


func _show_signature() -> void:
	var bits: PackedByteArray = Marshalls.base64_to_raw(_case().get("signature", ""))
	if bits.size() < _signature_area.get_area() * Nds2d.TILE:
		return
	var pixels := PackedByteArray()
	for row: int in bits:
		for bit: int in Nds2d.TILE:
			pixels.append(row >> bit & 1)
	_stage.layer(3).put_tiles(pixels, 1)
	_stage.layer(3).fill(_signature_area, 1, _signature_area.size.x)


func _press(pad: Gen4Pad) -> void:
	if pad.touched_in(BUTTON):
		_pressing = true
		_button = PUSHED.duplicate()
		if _doing == State.SHOWN:
			_flash.visible = true
			_flash.play(CHIMES.size() + 2, true)
			_doing = State.LID
			_lid_step = -1
	elif _pressing and _button.is_empty() and not (pad.touch != Gen4Pad.NO_TOUCH and BUTTON.has_point(pad.touch)):
		_pressing = false
		_button = RELEASED.duplicate()


func _draw_button(picture: int) -> void:
	for y: int in BUTTON_MAP.size.y:
		for x: int in BUTTON_MAP.size.x:
			bottom.layer(2).put_entry(BUTTON_MAP.position.x + x, BUTTON_MAP.position.y + y, BUTTON_TILE + 4 * picture + y * 32 + x)


func _move_lid() -> void:
	if _lid_step == LID_SPEEDS.size():
		_open = not _open
		_doing = State.SHOWN
		return
	if _lid_step < 0:
		sound(&"SEQ_SE_DP_CARD11")
		_lid_step = 0
		return
	_lid += (LID_SPEEDS[LID_SPEEDS.size() - 1 - _lid_step] if _open else -LID_SPEEDS[_lid_step]) / 64.0
	_lid_step += 1
	bottom.stretch(3, Vector2(1.0, _lid), Vector2.ZERO)


func _badge_at(spot: Vector2i) -> int: ## -1 for none, or beside one.
	if not _open:
		return -1
	for badge: int in CHIMES.size():
		if Rect2i(BADGE_X[badge % 4], BADGE_Y[badge / 4], BADGE_WIDTHS[badge % 4], 40).has_point(spot):
			return badge if _has_badge(badge) and bottom.layer(2).pixel(spot) == SLOT_PIXEL else -1
	return -1


func _rub_badge(pad: Gen4Pad) -> void: ## `TrainerCase_HandleBadgePolishing`.
	if not mine:
		return
	var badge: int = _badge_at(pad.touch)
	if pad.touched and badge >= 0:
		sounds.append({"kind": "sound", "id": &"SEQ_SE_DP_BADGE_C", "pitch": CHIMES[badge] - 152 * (POLISH_LEVELS.size() - _level(badge))})
	var moved: Vector2i = pad.touch - _pen
	var known: bool = _pen != Gen4Pad.NO_TOUCH and not pad.touched
	_pen = pad.touch
	if not known or badge < 0 or maxi(absi(moved.x), absi(moved.y)) > 40 or maxi(absi(moved.x), absi(moved.y)) < 3:
		return
	var way := Vector2i(1 if moved.x >= 0 else -1, 1 if moved.y >= 0 else -1)
	if _stroke == Vector2i.ZERO:
		sound(&"SEQ_SE_DP_MIGAKU01")
	elif way != _stroke:
		_rub = 1 - _rub
		sound([&"SEQ_SE_DP_MIGAKU01", &"SEQ_SE_DP_MIGAKU02"][_rub])
	_stroke = way
	_polish_badge(badge)


func _polish_badge(badge: int) -> void:
	if _polish[badge] >= MOST_POLISH:
		return
	var level: int = _level(badge)
	_strokes[badge] += 1
	if _strokes[badge] >= POLISH_STROKES[level]:
		_strokes[badge] = 0
		_polish[badge] += 1
		if _level(badge) != level:
			_show_polish(badge)


func _keep_polish() -> void:
	var kept: Dictionary = _case().duplicate()
	kept["polish"] = _polish.duplicate()
	_state.extra["trainer_case"] = kept
