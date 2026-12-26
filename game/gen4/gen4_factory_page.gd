class_name Gen4FactoryPage
extends Gen4Page
## `applications/frontier/battle_factory/main.c`: three of six Pokémon to rent, or one's own to give and the last
## trainer's to take. Answers `slots`: those rented in order, or `[given, taken]`, or nothing when no trade was made.

signal stepped

enum Entry { CHOOSE, SURE, YES = 3, NO, SUMMARY, RENT, CANCEL, REMOVE, GIVE, NO_TRADE, TAKE = 13, ACCEPT, EXCHANGE = 21, BACK = 23, MALE = 25, FEMALE }
enum Map { ONE = 5, NONE = 7, BELT, WHEELS, THREE }
enum Anim { ONE_OPENS, ONE_SHUTS, THREE_OPENS = 4, THREE_SHUTS, BALL, BALL_SHAKES, CURSOR, HAND, BALL_ROCKS, CURSOR_CHOSEN = 13 }

const PICTURES: StringName = &"frontier_bg"
const TILES: int = 4
const CELLS := Vector3i(0, 2, 1)
const COLOURS := Vector2i(130, 36) ## Of the backgrounds and the sprites.
const LOWER := Vector3i(125, 126, 171)
const TEXTS: int = 364
const WHEEL_LAYER: int = 1
const BELT_LAYER: int = 2
const BACK_LAYER: int = 3
const BALL_Y: int = 112
const RENTAL_X: Array[int] = [24, 64, 104, 144, 184, 224]
const TRADE_X: Array[int] = [64, 120, 176]
const MENU_AT := Vector2i(212, 144)
const LINE: int = 16
const MIDDLE := Vector2i(120, 43)
const THREE_X: Array[int] = [44, 128, 212]
const AWAY: int = 248 ## How far right the balls come from.
const PACE: int = 8
const FIRST_BELT: int = 264
const GONE_X: int = -24
const NAME := Rect2i(1, 1, 10, 2)
const CHOSEN := Rect2i(1, 4, 9, 2)
const SPEECH := Rect2i(2, 19, 17, 4)
const MENU := Rect2i(23, 17, 8, 6)
const FADING: int = 1
const LIT: int = 2
const PANEL := Rect2i(0, 0, 21, 11)
const WIDE_PANEL := Rect2i(0, 0, 32, 11)
const WHEEL_ROWS: int = 6
const FULL: int = 3
const SWITCHED: int = -3 ## What [method _pick] answers when the pen went to another ball.

var state: Gen4State
var factory: Gen4FrontierFactory
var trading: bool
var board: Gen4Surface ## The screen with the belt.
var at: int = 0
var chosen: Array[int] = []
var _pad: Gen4Pad
var _texts: PackedStringArray
var _cells: Gen4Cells
var _balls: Array[Gen4Sprite] = []
var _cursor: Gen4Sprite
var _shown: Array[Gen4Sprite] = []
var _speech: Gen4Window
var _menu: Gen4Window
var _name: Gen4Window
var _names: Array[Gen4Window] = []
var _wheel: int = 0
var _begun: bool = false


static func open_for(game_data: GameData, game_state: Gen4State, rules: Gen4FrontierFactory, for_trade: bool) -> Gen4FactoryPage:
	var page: GDScript = Gen4HeartGoldFactoryPage if Gen4Layout.family(game_data.id) == &"heartgold" else Gen4FactoryPage
	return page.new(game_data, game_state, rules, for_trade)


func _init(game_data: GameData, game_state: Gen4State, rules: Gen4FrontierFactory, for_trade: bool) -> void:
	super(game_data)
	state = game_state
	factory = rules
	trading = for_trade
	_cells = Gen4Cells.open(files, &"frontier_obj", CELLS.x, CELLS.y, CELLS.z)
	_furnish()
	fade(DARK, 0, 6, 3, func() -> void: _begun = true)
	_run()


func _furnish() -> void:
	board = top
	_texts = data.gen4_text(TEXTS)
	top.colours.load(files, PICTURES, COLOURS.x, 0, 11)
	top.sprite_colours.load(files, &"frontier_obj", COLOURS.y, 0, 8)
	for number: int in [WHEEL_LAYER, BELT_LAYER, BACK_LAYER]:
		top.layer(number).load_tiles(files, PICTURES, TILES)
		top.set_priority(number, maxi(number, BELT_LAYER))
	top.layer(WHEEL_LAYER).load_map(files, PICTURES, Map.WHEELS)
	top.layer(BELT_LAYER).load_map(files, PICTURES, Map.BELT)
	top.layer(BELT_LAYER).scroll.x = FIRST_BELT
	top.layer(BACK_LAYER).load_map(files, PICTURES, Map.NONE)
	bottom.colours.load(files, PICTURES, LOWER.z, 0, 1)
	bottom.layer(0).load_tiles(files, PICTURES, LOWER.x)
	bottom.layer(0).load_map(files, PICTURES, LOWER.y)


func step(pad: Gen4Pad) -> void:
	_pad = pad
	top.step_sprites()
	stepped.emit()


func _run() -> void:
	_put_balls()
	while not _begun:
		await stepped
	await _roll_in()
	if trading:
		await _trade()
	else:
		await _rent()
	leave({"slots": chosen})


func _offered() -> Array: ## The six rentals; or in a trade the player's own, then the last trainer's.
	return factory.rentals if not trading else factory.run["foes"] if chosen.size() == 1 else factory.run["party"]


func _mon(slot: int) -> Dictionary:
	return _offered()[slot]["mon"]


# --- Renting and trading ---------------------------------------------------------------------------------------

func _rent() -> void:
	while true:
		_speak(Entry.CHOOSE, chosen.size() + 1)
		_show_names()
		match await _point(_balls.size(), false):
			Gen4List.CANCEL:
				if not chosen.is_empty():
					sound(&"SEQ_SE_DP_SELECT")
					_let_go(chosen.back())
			_:
				await _ask_rental()
		if chosen.size() == FULL:
			if await _agree():
				return


func _ask_rental() -> void:
	while true:
		var held: bool = at in chosen
		match await _pick([Entry.SUMMARY, Entry.REMOVE if held else Entry.RENT, Entry.CANCEL]):
			SWITCHED:
				continue
			0:
				await _summary()
				continue
			1:
				if held:
					_let_go(at)
				else:
					chosen.append(at)
					_colour(at, true)
		break


func _let_go(slot: int) -> void: ## `RemoveSelectedMonUnderCursor`
	chosen.erase(slot)
	_colour(slot, false)


func _agree() -> bool: ## `State_ConfirmPartySelection`: the three side by side.
	_cursor.visible = false
	_forget_names()
	await _shut(Anim.ONE_SHUTS, PANEL)
	for index: int in chosen.size():
		_show(_mon(chosen[index]), Vector2i(THREE_X[index], MIDDLE.y))
	await _open(Anim.THREE_OPENS, Map.THREE, WIDE_PANEL)
	_speak(Entry.SURE, chosen.size())
	if await _pick([Entry.YES, Entry.NO]) == 0:
		return true
	await _shut(Anim.THREE_SHUTS, WIDE_PANEL)
	_let_go(chosen.back())
	_show(_mon(at), MIDDLE)
	await _open(Anim.ONE_OPENS, Map.ONE, PANEL)
	_cursor.visible = true
	_cursor.play(Anim.CURSOR)
	return false


func _trade() -> void:
	while true:
		_speak(Entry.TAKE if chosen.size() == 1 else Entry.GIVE)
		_show_names()
		var rows: Array[int] = [Entry.CANCEL]
		if chosen.size() == 1:
			rows.push_front(Entry.BACK)
		_list(rows)
		var picked: int = await _point(_balls.size() + rows.size(), true)
		if picked == Gen4List.CANCEL or picked == _balls.size() + rows.size() - 1:
			if await _give_up():
				chosen = []
				return
		elif picked == _balls.size():
			chosen = []
			await _roll_over()
		elif chosen.is_empty():
			if await _ask_own():
				chosen.append(at)
				await _roll_over()
		elif await _ask_theirs():
			chosen.append(at)
			return


func _ask_theirs() -> bool:
	_speak(Entry.ACCEPT)
	return await _pick([Entry.YES, Entry.NO]) == 0


func _ask_own() -> bool:
	while true:
		match await _pick([Entry.SUMMARY, Entry.EXCHANGE, Entry.CANCEL]):
			SWITCHED: continue
			0: await _summary()
			1: return true
			_: return false
	return false


func _give_up() -> bool:
	_forget_names()
	_hide_mons()
	_cursor.visible = false
	_speak(Entry.NO_TRADE)
	if await _pick([Entry.YES, Entry.NO]) == 0:
		return true
	at = 0
	_cursor.visible = true
	_show(_mon(at), MIDDLE, chosen.is_empty())
	return false


func _summary() -> void:
	var done: Array[bool] = [false]
	fade(0, DARK, 6, 1, func() -> void:
		open(Gen4SummaryPage.open_for(data, state, {"list": _offered().map(func(row: Dictionary) -> Dictionary: return row["mon"]), "at": at, "locked": true}), func(answer: Dictionary) -> void:
			at = int(answer.get("at", at))
			_turn_to()
			fade(DARK, 0, 6, 3, func() -> void: done[0] = true)))
	while not done[0]:
		await stepped


# --- The belt and the panels -----------------------------------------------------------------------------------

func _put_balls() -> void:
	for ball: Gen4Sprite in _balls:
		ball.queue_free()
	_balls = []
	for x: int in TRADE_X if trading else RENTAL_X:
		_balls.append(_new_ball(x + AWAY))
		_colour(_balls.size() - 1, trading and chosen.is_empty(), Anim.BALL)


func _colour(slot: int, on: bool, sequence: int = -1) -> void:
	_balls[slot].row = 0 if on else 1
	_balls[slot].play(sequence if sequence >= 0 else Anim.BALL_SHAKES if on else Anim.BALL, true)


func _new_ball(x: int) -> Gen4Sprite:
	return top.sprite(_cells, Anim.BALL, Vector2i(x, BALL_Y))


func _bring_balls() -> void:
	sound(&"SEQ_SE_DP_ELEBETA2")
	var stops: Array[int] = TRADE_X if trading else RENTAL_X
	while _balls[0].position.x > stops[0]:
		for index: int in _balls.size():
			_balls[index].position.x = maxf(_balls[index].position.x - PACE, stops[index])
		await _turn_wheels()
	sounds.append({"kind": "stop_sound", "id": &"SEQ_SE_DP_ELEBETA2"})
	sound(&"SEQ_SE_DP_KASYA")
	at = 0


func _roll_in() -> void:
	await _bring_balls()
	for ball: Gen4Sprite in _balls:
		ball.play(Anim.BALL_ROCKS, true)
	_show(_mon(at), MIDDLE, trading and chosen.is_empty())
	await _open(Anim.ONE_OPENS, Map.ONE, PANEL)
	_make_windows()


func _roll_over() -> void: ## `State_ChangeExchangeToReceiveSelect`
	_free_windows()
	await _shut(Anim.ONE_SHUTS, PANEL)
	top.layer(WHEEL_LAYER).load_map(files, PICTURES, Map.WHEELS)
	await _send_balls()
	_put_balls()
	await _roll_in()


func _send_balls() -> void:
	sound(&"SEQ_SE_DP_ELEBETA2")
	while _balls.any(func(ball: Gen4Sprite) -> bool: return ball.position.x - PACE >= GONE_X):
		for ball: Gen4Sprite in _balls:
			ball.position.x -= PACE
		await _turn_wheels()


func _turn_wheels() -> void:
	top.layer(BELT_LAYER).scroll.x += PACE
	if _wheel % 4 == 0:
		top.layer(WHEEL_LAYER).repaint(Rect2i(0, 0, 32, 32), WHEEL_ROWS + _wheel / 4 % 4)
	_wheel += 1
	await stepped


func _open(sequence: int, map: Map, area: Rect2i) -> void:
	for mon: Gen4Sprite in _shown:
		mon.visible = false
	sound(&"SEQ_SE_DP_OPEN2")
	await _panel(sequence, area)
	var back: Gen4Layer = top.layer(BACK_LAYER)
	back.load_map(files, PICTURES, map)
	top.layer(WHEEL_LAYER).clear()
	back.repaint(area, FADING)
	for mon: Gen4Sprite in _shown:
		mon.visible = true
	for _index: int in 2:
		await stepped
	back.repaint(area, LIT)


func _shut(sequence: int, area: Rect2i) -> void:
	top.layer(BACK_LAYER).repaint(area, FADING)
	for _index: int in 2:
		await stepped
	_hide_mons()
	top.layer(BACK_LAYER).load_map(files, PICTURES, Map.NONE)
	sound(&"SEQ_SE_DP_CLOSE2")
	await _panel(sequence, area)


func _panel(sequence: int, area: Rect2i) -> void:
	var panel: Gen4Sprite = top.sprite(_cells, sequence, Vector2i(80 if area == PANEL else 128, 40))
	panel.speed = 1.0
	while not panel.finished():
		await stepped
	panel.queue_free()


func _show(mon: Dictionary, spot: Vector2i, turned: bool = false) -> void:
	if spot == MIDDLE:
		_hide_mons()
	_shown.append(_picture(mon, spot, turned, 0))


func _picture(mon: Dictionary, spot: Vector2i, turned: bool, priority: int) -> Gen4Sprite:
	var picture: Array = Gen4Pics.picture(data, mon)
	var out: Gen4Sprite = top.sprite(picture[0], 0, spot, priority, 1)
	out.palette = Gen4Palette.new(Gen4Palette.ROW)
	out.palette.put(picture[1])
	out.palette.flush()
	out.flip_x = turned and not bool(Gen4Mon.record(data, int(mon["species"]), int(mon["form"])).get("no_flip", false))
	return out


func _hide_mons() -> void:
	for mon: Gen4Sprite in _shown:
		mon.queue_free()
	_shown = []


# --- Words and choices -----------------------------------------------------------------------------------------

func _make_windows() -> void:
	_name = text_window(top, WHEEL_LAYER, NAME)
	_speech = text_window(top, WHEEL_LAYER, SPEECH)
	_speech.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	for index: int in FULL:
		_names.append(text_window(top, WHEEL_LAYER, Rect2i(CHOSEN.position + Vector2i(0, index * 2), CHOSEN.size)))
	_cursor = top.sprite(_cells, Anim.CURSOR, Vector2i(int(_balls[0].position.x), BALL_Y))
	_cursor.speed = 1.0


func _free_windows() -> void:
	_close_menu()
	for window: Gen4Window in [_name, _speech] + _names:
		window.queue_free()
	_names = []
	_cursor.queue_free()


func _speak(entry: Entry, number: int = 0) -> void:
	_speech.fill(15)
	_speech.write(Gen4Font.of(data), Gen4Text.filled(_texts[entry], {0: str(number)}), 1, 1)


func _forget_names() -> void:
	for window: Gen4Window in [_name] + _names:
		window.fill(0)


func _show_names() -> void:
	_forget_names()
	_tint(_name, state.gender)
	_name.write(Gen4Font.of(data), state.player_name)
	var rows: Array = [] if trading else chosen.duplicate()
	if at < _balls.size() and rows.size() < FULL:
		rows.append(at)
	for index: int in rows.size():
		var mon: Dictionary = _mon(rows[index])
		_names[index].colours(15, 2, 0)
		_names[index].write(Gen4Font.of(data), data.gen4_names(&"species_names")[int(mon["species"])])
		var gender: int = Gen4Mon.gender(data, mon)
		if gender < 2:
			_tint(_names[index], gender)
			_names[index].write(Gen4Font.of(data), _texts[Entry.MALE + gender], (CHOSEN.size.x - 1) * Nds2d.TILE)


func _tint(window: Gen4Window, gender: int) -> void:
	window.colours(7 if gender == 0 else 3, 8 if gender == 0 else 4, 0)


func _point(count: int, beside: bool) -> int: ## `BattleFactoryAppCursor_ProcessInput`: the place chosen, those of the menu behind the balls, or [constant Gen4List.CANCEL].
	at = mini(at, count - 1)
	_place_cursor()
	await stepped
	while true:
		var to: int = _moved(count, beside)
		if to != at:
			at = to
			sound(&"SEQ_SE_DP_SELECT")
			_turn_to()
		if _pad.hit(PokeButton.A):
			sound(&"SEQ_SE_DP_SELECT")
			return at
		if _pad.hit(PokeButton.B):
			return Gen4List.CANCEL
		await stepped
	return at


func _moved(count: int, beside: bool) -> int:
	if _pad.hit(PokeButton.LEFT):
		return posmod(at - 1, count)
	if _pad.hit(PokeButton.RIGHT):
		return (at + 1) % count
	if beside and _pad.hit(PokeButton.DOWN):
		return _balls.size() if at < _balls.size() else (at + 1) % count
	if beside and _pad.hit(PokeButton.UP):
		return count - 1 if at < _balls.size() else at - 1
	return at


func _turn_to() -> void:
	_place_cursor()
	if at < _balls.size():
		_show(_mon(at), MIDDLE, trading and chosen.is_empty())
		_show_names()


func _place_cursor() -> void:
	var on_ball: bool = at < _balls.size()
	_cursor.play(Anim.CURSOR if on_ball else Anim.HAND)
	_cursor.position = Vector2(_balls[at].position.x, BALL_Y) if on_ball else Vector2(MENU_AT + Vector2i(0, (at - _balls.size()) * LINE))


func _list(rows: Array[int]) -> void: ## What the menu's window says, without a hand on it.
	_close_menu()
	_menu = text_window(top, WHEEL_LAYER, MENU)
	_menu.frame(data, Gen4Window.Frame.SYSTEM)
	_menu.fill(15)
	for index: int in rows.size():
		_menu.write(Gen4Font.of(data), _texts[rows[index]], 1, 1 + index * LINE)


func _close_menu() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null


func _pick(rows: Array[int]) -> int: ## The row chosen, B being the last.
	_cursor.play(Anim.CURSOR_CHOSEN)
	_list(rows)
	var hand: Gen4Sprite = top.sprite(_cells, Anim.HAND, MENU_AT)
	hand.speed = 1.0
	var row: int = 0
	await stepped
	while not _pad.hit(PokeButton.A):
		if _pad.hit(PokeButton.B):
			row = rows.size() - 1
			break
		var way: int = int(_pad.hit(PokeButton.DOWN)) - int(_pad.hit(PokeButton.UP))
		if way != 0:
			row = posmod(row + way, rows.size())
			hand.position.y = MENU_AT.y + row * LINE
			sound(&"SEQ_SE_DP_SELECT")
		await stepped
	sound(&"SEQ_SE_DP_SELECT")
	hand.queue_free()
	_close_menu()
	return row
