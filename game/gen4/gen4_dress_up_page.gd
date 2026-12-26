class_name Gen4DressUpPage
extends Gen4ToldPage
## A Pokemon dressed up for a photo, at leisure (`ov22_02255D44`). Answers whether the photo is kept.

const SCENE: int = 53 ## `SOUND_SCENE_SUB_53`
const SHAPE: int = 5
const DARKENS: int = 8 ## Steps.
const SLIDES: int = 8
const TURNS: int = 2 ## Steps between two movements.
const BUTTONS_DOWN: int = 8 ## Dots a step.
const ROOM_BY := Vector2i(-8, 5)
const QUESTION := Rect2i(2, 1, 27, 2) ## Tiles.
const ANSWERS_AT := Vector2i(25, 4)
const ANSWERS_ROW: int = 5
const FINISHED: int = 1 ## Texts.
const KEEPS: int = 2
const WELCOME: int = 47
const HOW_TO: int = 48
const KEPT_SCORES: Dictionary[StringName, int] = {&"diamond": 7, &"platinum": 7, &"heartgold": 8} ## `TRAINER_SCORE_EVENT_UNK_07`, `SCORE_EVENT_POKEMON_DRESSED`
const LAYER: int = Gen4DressUpTable.Layer.LINING

var table: Gen4DressUpTable
var board: Gen4DressUpBoard
var _mon: Dictionary
var _texts: PackedStringArray
var _family: StringName
var _answers: Gen4TouchYesNo ## Sinnoh's,
var _prompt: Gen4YesNoPrompt ## and HeartGold's.
var _dresses: bool = false ## The pen counts.
var _done: bool = false
var _stirs: bool = false


func _init(game_data: GameData, game_state: Gen4State, slot: int, first: bool) -> void:
	super(game_data, game_state)
	goes_on = false
	_mon = state.party[slot]
	_family = Gen4Layout.family(data.id)
	_texts = data.gen4_text(Gen4DressUpTable.TEXTS[_family])
	table = Gen4DressUpTable.new(self, state, _mon, -1)
	board = Gen4DressUpBoard.new(self, state, Gen4DressUp.FREE_MOST)
	table.told.connect(board.tell)
	sounds.append({"kind": "scene", "scene": SCENE})
	wipe_in_turn(false, bottom, top, Vector2i(SHAPE, SHAPE))
	_run(first)


func _animate() -> void:
	_done = table.step(pad, _dresses)
	board.count(table.up.count)
	if _stirs:
		table.stir()


func _run(first: bool) -> void: ## `ov22_02255E50`
	await until(func() -> bool: return not fading())
	if first:
		box = board.box()
		await say(_texts[WELCOME])
		await until(func() -> bool: return pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched)
		board.tell(_texts[HOW_TO])
	var kept: bool = false
	while true:
		_dresses = true
		_done = false
		await until(func() -> bool: return _done)
		await wait()
		_dresses = false
		await _look_at_it()
		_stirs = true
		if await _answered():
			_ask(KEEPS)
			kept = await _answered()
			break
		await _go_back()
	if kept:
		_photograph()
	wipe_in_turn(true, bottom, top, Vector2i.ZERO, finish.bind({"kept": kept}))


func _look_at_it() -> void: ## `ov22_02256C70`
	table.tray.slide_to(Gen4DressUpTray.Page.EMPTY, 0)
	await until(func() -> bool: return not table.tray.sliding)
	await _darken(true)
	await wait()
	for index: int in SLIDES:
		await wait()
		table.buttons.slide(BUTTONS_DOWN)
	await _slide_room(ROOM_BY)
	await wait()
	table.show_frame(1)
	bottom.layer(Gen4DressUpTable.Layer.FRAME).scroll.y = 0
	table.ask_over()
	box = _question()
	_ask(FINISHED)
	table.darken(16)
	await wait(TURNS)
	await _darken(false)


func _go_back() -> void: ## `ov22_02256DE0`
	await _darken(true)
	box.queue_free()
	table.ask_no_more()
	table.darken(16)
	table.buttons.let_go()
	table.show_frame(0)
	bottom.layer(Gen4DressUpTable.Layer.FRAME).scroll.y = -ROOM_BY.y * SLIDES
	await wait(TURNS)
	await _slide_room(-ROOM_BY)
	for index: int in SLIDES:
		await wait()
		table.buttons.slide(-BUTTONS_DOWN)
	await _darken(false)
	await wait(TURNS + 1)
	table.tray.slide_to(Gen4DressUpTray.Page.ACCESSORIES, 0)
	await until(func() -> bool: return not table.tray.sliding)
	_stirs = false
	table.lie_still()


func _slide_room(by: Vector2i) -> void: ## `ov22_02257098`
	for index: int in SLIDES + 1:
		await wait()
		if index > 0:
			table.scroll_room(by)
		if index < SLIDES:
			table.slide_room(by)


func _darken(on: bool) -> void:
	for index: int in range(1, DARKENS + 1):
		await wait()
		table.darken((index if on else DARKENS - index) * 16 / DARKENS)


func _question() -> Gen4Window: ## `ov22_022572A0`
	var out: Gen4Window = bottom.window(LAYER, QUESTION)
	out.palette.put(Gen4Font.battle_colours(data))
	out.fill(Gen4Font.PAPER)
	out.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	return out


func _ask(line: int) -> void:
	box.fill(Gen4Font.PAPER)
	box.write(Gen4Font.of(data, Gen4Font.MESSAGE), _texts[line])
	if _family == &"heartgold":
		_prompt = Gen4YesNoPrompt.new(bottom, data, LAYER, ANSWERS_AT, 0, ANSWERS_ROW)
	else:
		_answers = Gen4TouchYesNo.new(bottom, data, LAYER, ANSWERS_AT, 0, ANSWERS_ROW)


func _answered() -> bool:
	var chosen: int = Gen4List.NOTHING
	while chosen == Gen4List.NOTHING:
		await wait()
		chosen = _prompt_step() if _prompt != null else _answers.step(pad)
		if _answers != null and _answers.pressed:
			sound(Gen4YesNoPrompt.CHOSEN)
	return chosen == Gen4YesNoPrompt.YES


func _prompt_step() -> int:
	var out: int = _prompt.step(pad)
	if _prompt.heard != &"":
		sound(_prompt.heard)
	return out


func _photograph() -> void: ## `ov22_02256F38`: the room has slid to where a photo has it.
	var photo := Gen4ContestPhoto.new()
	photo.stand(data, _mon, 0)
	photo.trainer = state.player_name
	photo.gender = state.gender
	table.up.photograph(photo, table.up.worn(), Vector2i.ZERO)
	var kept: Array = state.extra.get_or_add("dress_up_photos", [])
	if kept.is_empty():
		kept.append({})
	kept[0] = photo.to_dict()
	Gen4FieldRecords.score(state, _family, KEPT_SCORES[_family])
