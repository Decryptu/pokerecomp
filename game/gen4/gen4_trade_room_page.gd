class_name Gen4TradeRoomPage
extends Gen4RoutinePage ## The Union Room's trade (`trade_room/application.c`, HeartGold's `overlay_65.s`). The player offers one of theirs, then answers for the other console as well: its own cursor goes to one of its six.

const PRESSED: int = 1500 ## `SEQ_SE_DP_SELECT`
const WAYS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const NEXT: Array = [ ## `sCursorMoveCandidates`: by slot and by [constant WAYS], the first where somebody is; the first slot otherwise.
	[[4, 2, 12], [2, 4, 12], [7, 6, 1], [1, 6, 7]], [[5, 3, 12], [3, 5, 12], [0], [6, 7]], [[0], [4], [9, 8, 7, 6], [3, 1]], [[1], [5, 1], [2], [8, 9, 6]],
	[[2], [0], [11, 10, 9, 8, 7, 6], [5, 3, 1]], [[3], [1], [4], [10, 8, 6]], [[10, 8, 12], [8, 10, 12], [1], [7]], [[12], [9, 12], [6], [0]],
	[[6], [10, 6], [3, 2, 1], [9, 7]], [[7], [11, 12], [8], [2]], [[8], [6], [5, 4, 3, 2, 1], [11, 9, 7]], [[9], [12], [10], [4, 2]], [[11, 9, 7, 6], [7, 6], [12], [12]],
]
const MUSIC: Dictionary[StringName, Array] = {&"heartgold": [&"SEQ_GS_POKESEN", &"SEQ_GS_POKESEN"]}
const MUSIC_ELSEWHERE: Array = [&"SEQ_PC_01", &"SEQ_PC_02"] ## By day and by night.
const TALK := Rect2i(2, 19, 27, 4)
const CHOOSE := Rect2i(2, 21, 20, 2)
const SELECTED: Array[Rect2i] = [Rect2i(2, 19, 14, 4), Rect2i(2, 21, 27, 2)] ## The other is Johto's.
const MENUS: Array[Vector3i] = [Vector3i(20, 17, 11), Vector3i(20, 19, 11)] ## Whose: corner and width.
const TOUCH_MENUS: Array[Vector3i] = [Vector3i(17, 9, 13), Vector3i(17, 12, 13)]
const TOUCH_ROW: int = 13
const ANSWERS := Vector4i(26, 10, 0x180, 14)
const VEIL := Color(247.2 / 255.0, 247.2 / 255.0, 247.2 / 255.0, 7.0 / 16.0) ## `G2x_SetBlendBrightness_(30, 7)`
const CRY := Rect2i(24, 56, 80, 80)
const SLOT := Vector2i(64, 40)
const QUIT_AT := Rect2i(200, 160, 55, 32)
const GRID_STEPS: int = 8
const DIAL_STEPS: int = 60
const SYNC_STEPS: int = 20
enum Choice { SUMMARY, TRADE, CANCEL }

var state: Gen4State
var peer: Gen4Peer
var store: Callable
var view: Gen4TradeRoomView
var traded: int = 0
var _johto: bool
var _chosen: Array[int] = [0, Gen4TradeRoomView.PARTY] ## Each side's cursor.
var _box: Gen4Window
var _veil := Node2D.new()
var _veiled := Color.BLACK ## What is over all but the talk.
var _clock := Gen4FieldClock.new(null)


static func for_game(game_data: GameData, game_state: Gen4State, other: Gen4Peer, writer: Callable) -> Gen4Page:
	return Gen4TradeRoomPage.new(game_data, game_state, other, writer)


func _init(game_data: GameData, game_state: Gen4State, other: Gen4Peer, writer: Callable) -> void:
	super(game_data)
	state = game_state
	peer = other
	store = writer
	_johto = Gen4Layout.family(data.id) == &"heartgold"
	swapped = _johto
	Gen4LinkTrade.arrive(peer.data, peer.state)
	view = Gen4TradeRoomView.new(data, top, bottom)
	_veil.z_index = Gen4Surface.plane(0, 0) - 1
	_veil.draw.connect(func() -> void: _veil.draw_rect(Rect2(Vector2.ZERO, Gen4Surface.SIZE), _veiled))
	top.add_child(_veil)


func step(pad: Gen4Pad) -> void:
	_go_on(pad)
	view.step()


func _run() -> void:
	_play()
	await _enter()
	while await _browse():
		if not await _choose_other():
			continue
		await _come_together()
		if await _agreed():
			await _trade()
	_tell(TALK, Gen4TradeRoomView.Entry.WAITING)
	await _wait(SYNC_STEPS)
	leave({"traded": traded}, DARK, 8)


func _cover(colour: Color) -> void:
	_veiled = colour
	_veil.queue_redraw()


func _play() -> void:
	music(MUSIC.get(Gen4Layout.family(data.id), MUSIC_ELSEWHERE)[int(_clock.night())])


func _enter() -> void: ## `TradeRoom_ConnectAndSyncParties`
	_cover(Color.BLACK)
	bottom.brightness = DARK
	view.print_labels(state.player_name, peer.state.player_name)
	view.show_parties(state.party, peer.state.party)
	_point()
	_tell(TALK, Gen4TradeRoomView.Entry.COMMUNICATING)
	await _shade(DARK, 0, 16, [top])
	for wait: int in DIAL_STEPS:
		_box.dial(wait)
		await stepped
	for step_now: int in GRID_STEPS:
		_cover(Color(0, 0, 0, 1.0 - float(step_now + 1) / GRID_STEPS))
		await stepped
	view.show_card(0, state.party[0])
	await _shade(DARK, 0, GRID_STEPS, [bottom])
	_ready_to_choose()


func _ready_to_choose() -> void:
	_tell(CHOOSE, Gen4TradeRoomView.Entry.CHOOSE)


func _point() -> void:
	for whose: int in 2:
		view.move_cursor(whose, _chosen[whose])


func _browse() -> bool: ## Until one of the player's own is offered, at [member _chosen]; false when they go.
	while true:
		await stepped
		var slot: int = _pressed(0)
		if slot == Gen4TradeRoomView.QUIT:
			if await _ask(Gen4TradeRoomView.Entry.STOP):
				return false
			_ready_to_choose()
		elif slot >= 0:
			var choice: Choice = await _choice(0, slot < Gen4TradeRoomView.PARTY)
			if choice == Choice.TRADE:
				_tell(TALK, Gen4TradeRoomView.Entry.COMMUNICATING)
				await _wait(SYNC_STEPS)
				return true
			if choice == Choice.SUMMARY:
				await _show_summary(0)
			_ready_to_choose()
	return false


func _choose_other() -> bool: ## The same on the other console, where only its own six are of any use.
	_show_other()
	_ready_to_choose()
	while true:
		await stepped
		if _pad.hit(PokeButton.B):
			sound(PRESSED)
			break
		if _pressed(1) >= 0:
			var choice: Choice = await _choice(1, true)
			if choice == Choice.TRADE:
				_tell(TALK, Gen4TradeRoomView.Entry.COMMUNICATING)
				await _wait(SYNC_STEPS)
				return true
			if choice == Choice.SUMMARY:
				await _show_summary(1)
			_ready_to_choose()
	await _notify(Gen4TradeRoomView.Entry.CANCELED)
	return false


func _pressed(whose: int) -> int: ## The slot that was chosen, if any; moves the cursor.
	if whose == 0 and not _johto and _chosen[0] < Gen4TradeRoomView.PARTY and _pad.touched_in(CRY):
		_cry()
		view.bounce()
	if _johto and _pad.touched:
		return _touched(whose)
	if whose == 0 and _pad.hit(PokeButton.B):
		sound(PRESSED)
		_move(0, Gen4TradeRoomView.QUIT)
		return -1
	for way: int in WAYS.size():
		if _pad.again(WAYS[way]):
			var next: int = _next(whose, way)
			if next != _chosen[whose]:
				sound(PRESSED)
				_move(whose, next)
			return -1
	return _chosen[whose] if _pad.hit(PokeButton.A) else -1


func _next(whose: int, way: int) -> int:
	for slot: int in NEXT[_chosen[whose]][way]:
		if whose == 1 and slot / Gen4TradeRoomView.PARTY != 1:
			continue
		if slot == Gen4TradeRoomView.QUIT or not view.mons[slot].is_empty():
			return slot
	return 0 if whose == 0 else _chosen[1]


func _touched(whose: int) -> int: ## `ov65_0221DFB8`
	if QUIT_AT.has_point(_pad.touch) and whose == 0:
		sound(PRESSED)
		_move(0, Gen4TradeRoomView.QUIT)
		return Gen4TradeRoomView.QUIT
	for slot: int in Gen4TradeRoomView.QUIT:
		if Rect2i(Gen4TradeRoomView.SLOTS[slot], SLOT).has_point(_pad.touch) and not view.mons[slot].is_empty() and (whose == 0 or slot >= Gen4TradeRoomView.PARTY):
			_move(whose, slot)
			if whose == 0 and slot < Gen4TradeRoomView.PARTY:
				_cry()
			return slot
	return -1


func _cry() -> void:
	var mon: Dictionary = view.mons[_chosen[0]]
	if not bool(mon["egg"]):
		sounds.append({"kind": &"cry", "species": int(mon["species"]), "form": int(mon.get("form", 0))})


func _move(whose: int, slot: int) -> void: ## `TradeRoom_RefreshFocusedMonDetails`
	_chosen[whose] = slot
	view.move_cursor(whose, slot)
	if slot == Gen4TradeRoomView.QUIT:
		return
	view.show_card(slot / Gen4TradeRoomView.PARTY, view.mons[slot])
	if whose == 0:
		view.hide_card(1 - slot / Gen4TradeRoomView.PARTY)


func _show_other() -> void:
	view.show_card(1, view.mons[_chosen[1]])


func _choice(whose: int, may_trade: bool) -> Choice:
	_tell(SELECTED[int(_johto)], Gen4TradeRoomView.Entry.SELECTED, [view.mons[_chosen[whose]]])
	var choices: Array = Choice.values()
	if not may_trade:
		choices.erase(Choice.TRADE)
	var words: Array = choices.map(func(choice: int) -> String: return view.text(Gen4TradeRoomView.Entry.SUMMARY + choice))
	var out: int = -1
	if _johto:
		out = await _choice_by_touch(words, TOUCH_MENUS[int(not may_trade)])
	else:
		out = await _choice_by_pad(words, MENUS[int(not may_trade)])
	return choices[out] if out >= 0 else Choice.CANCEL


func _choice_by_pad(words: Array, place: Vector3i) -> int:
	var menu: Gen4Menu = Gen4Menu.open(top, data, Gen4TradeRoomView.Layer.TALK, range(words.size()).map(func(row: int) -> Array: return [words[row], row]), Vector2i(place.x, place.y), place.z)
	var out: int = Gen4Menu.NOTHING
	while out == Gen4Menu.NOTHING:
		await stepped
		out = menu.step(_pad)
		if menu.heard:
			sound(PRESSED)
	menu.close()
	return out


func _choice_by_touch(words: Array, place: Vector3i) -> int:
	var list := Gen4HeartGoldTouchList.new(top, data, Gen4TradeRoomView.Layer.TALK, Vector2i(place.x, place.y), TOUCH_ROW, PackedStringArray(words), place.z)
	_cover(VEIL)
	var out: int = Gen4List.NOTHING
	while out == Gen4List.NOTHING:
		if list.heard != &"":
			sound(list.heard)
		await stepped
		out = list.step(_pad)
	if list.heard != &"":
		sound(list.heard)
	list.close()
	_cover(Color.TRANSPARENT)
	return out


func _show_summary(whose: int) -> void: ## Of either party; the cursor follows the last one looked at.
	_hush()
	await _shade(0, DARK, 8)
	var side: int = _chosen[whose] / Gen4TradeRoomView.PARTY
	var party: Array = [state.party, peer.state.party][side]
	var seen: Dictionary = await visit(Gen4SummaryPage.open_for(data, state, {"list": party, "at": _chosen[whose] % Gen4TradeRoomView.PARTY, "locked": true}))
	_move(whose, side * Gen4TradeRoomView.PARTY + int(seen.get("at", 0)))
	await _shade(DARK, 0, 8)


func _come_together() -> void:
	_hush()
	view.part(_chosen)
	for at: int in Gen4TradeRoomView.SLIDE + 1:
		view.slide(_chosen, at + 1)
		await stepped
	view.meet(_chosen)


func _agreed() -> bool: ## `TradeRoom_HandleTradeConfirm`, for this console and then for what the other would answer.
	var mine: Dictionary = view.mons[_chosen[0]]
	var theirs: Dictionary = view.mons[_chosen[1]]
	if not await _ask(Gen4TradeRoomView.Entry.REALLY, [mine, theirs]):
		return await _notify(Gen4TradeRoomView.Entry.CANCELED)
	if Gen4LinkTrade.stuck(state.party, _chosen[0]):
		return await _notify(Gen4TradeRoomView.Entry.STUCK)
	for refused: Array in [[mine, peer.data, Gen4TradeRoomView.Entry.STAYS], [theirs, data, Gen4TradeRoomView.Entry.REFUSED]]:
		if Gen4LinkTrade.stays(refused[0], refused[1]):
			return await _notify(Gen4TradeRoomView.Entry.CANCELED if Gen4Layout.family(data.id) == &"diamond" else refused[2])
	if int(mine.get("capsule", 0)) != 0 and not await _ask(Gen4TradeRoomView.Entry.CAPSULE):
		return await _notify(Gen4TradeRoomView.Entry.CANCELED)
	if Gen4LinkTrade.stuck(peer.state.party, _chosen[1] - Gen4TradeRoomView.PARTY):
		return await _notify(Gen4TradeRoomView.Entry.CANCELED)
	return true


func _trade() -> void:
	_tell(TALK, Gen4TradeRoomView.Entry.COMMUNICATING)
	await _wait(SYNC_STEPS)
	var slot: int = _chosen[0]
	var given: Dictionary = (state.party[slot] as Dictionary).duplicate(true)
	if not Gen4LinkTrade.move(data, state, peer, store, slot, _chosen[1] - Gen4TradeRoomView.PARTY):
		await _notify(Gen4TradeRoomView.Entry.CANCELED)
		return
	traded += 1
	await _shade(0, DARK, 8)
	_hush()
	await visit(Gen4TradePage.new(data, state, {"given": given, "got": state.party[slot], "with": peer.state.player_name, "part": _clock.part()}))
	store.call()
	_chosen = [0, Gen4TradeRoomView.PARTY]
	view.hide_card(1)
	_play()
	await _enter()


func _tell(area: Rect2i, entry: Gen4TradeRoomView.Entry, about: Array = []) -> void: ## Whole at once, about those Pokémon.
	_hush()
	_box = text_window(top, Gen4TradeRoomView.Layer.TALK, area)
	_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_box.fill(Gen4Font.PAPER)
	var names: Dictionary = {}
	for index: int in about.size():
		names[index] = Gen4TradeRoomView.name_of(data, about[index])
	Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(view.text(entry), names)).finish()


func _hush() -> void:
	if _box != null:
		_box.get_parent().remove_child(_box)
		_box.free()
		_box = null


func _notify(entry: Gen4TradeRoomView.Entry) -> bool: ## `TradeRoom_WaitForNotificationDismiss`; never agreed.
	_tell(TALK, entry)
	await stepped
	while not (_pad.hit(PokeButton.A) or _johto and _pad.touched):
		await stepped
	view.show_grid()
	_move(0, _chosen[0])
	view.hide_card(1)
	_ready_to_choose()
	return false


func _ask(entry: Gen4TradeRoomView.Entry, about: Array = []) -> bool:
	_tell(TALK, entry, about)
	if _johto:
		return await _ask_by_touch()
	var menu: Gen4Menu = Gen4Menu.yes_no(top, data, Gen4TradeRoomView.Layer.TALK)
	var out: int = Gen4Menu.NOTHING
	while out == Gen4Menu.NOTHING:
		await stepped
		out = menu.step(_pad)
		if menu.heard:
			sound(PRESSED)
	menu.close()
	return out == 1


func _ask_by_touch() -> bool:
	var prompt := Gen4YesNoPrompt.new(top, data, Gen4TradeRoomView.Layer.TALK, Vector2i(ANSWERS.x, ANSWERS.y), ANSWERS.z, ANSWERS.w)
	_cover(VEIL)
	var out: int = Gen4List.NOTHING
	while out == Gen4List.NOTHING:
		await stepped
		out = prompt.step(_pad)
		if prompt.heard != &"":
			sound(prompt.heard)
	prompt.close()
	_cover(Color.TRANSPARENT)
	return out == Gen4YesNoPrompt.YES


func _wait(steps: int) -> void:
	for wait: int in steps:
		await stepped


func _shade(from: int, to: int, steps: int, screens: Array[Gen4Surface] = [top, bottom]) -> void:
	fade(from, to, steps, 1, Callable(), screens)
	while fading():
		await stepped
