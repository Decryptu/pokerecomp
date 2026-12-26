class_name Gen4ScratchCardsPage
extends Gen4Page

## Platinum's Scratch-Off Cards at the Battle Frontier: three cards are chosen, then rubbed with the pen one after the
## other. Answers `prizes`, for each of the three `[item, how many]`, `[0, 0]` for none.

signal stepped ## Ends a step, for what is written as a coroutine.

enum Entry { ITEM = 1, NEXT = 4, CANCEL, STOP, START = 9, TOO_BAD = 11, SELECT }
const BANK: int = 540
const CARDS: int = 3
const SLIDES: StringName = &"SEQ_SE_PL_SYU03"
const RUBS: StringName = &"SEQ_SE_PL_KEZURI"
const PRESSED: StringName = &"SEQ_SE_DP_BUTTON9"
const CHOICES: Array[Rect2i] = [Rect2i(0, 42, 80, 112), Rect2i(88, 42, 50, 112), Rect2i(144, 42, 51, 112), Rect2i(204, 42, 50, 112)]
const NEXT_BUTTON := Rect2i(76, 164, 104, 27)
const CANCEL_BUTTON := Rect2i(94, 164, 70, 27)
const SELECT_BOX := Rect2i(2, 19, 27, 4)
const STOP_BOX := Rect2i(2, 1, 27, 4)
const PLATE_BOX := Rect2i(10, 9, 12, 4)
const NEXT_BOX := Rect2i(10, 21, 13, 3)
const CANCEL_BOX := Rect2i(13, 21, 13, 3)
const NAME_BOXES: Array[Rect2i] = [Rect2i(17, 3, 11, 5), Rect2i(17, 8, 11, 5), Rect2i(17, 14, 11, 5), Rect2i(17, 19, 11, 5)]
const NAME_ROWS: Array[int] = [10, 12, 6, 8]
const NAME_MIDDLE: int = 44
const YES_NO_AT := Vector2i(24, 8)
const YES_NO_TILE: int = 896
const YES_NO_ROW: int = 10
const MARKS := Vector2i(11, 4) ## The colours of the mark that tells the pen's screen, which go out
const MARKS_CYCLE: int = 32 ## for the last quarter of so many steps.
const MARKS_OUT: int = 24
const FALLS: int = 32
const GROWTH: int = 8
const SLIDE: int = 16
const ACROSS: int = 256
const HOLD: int = 31
const TOO_BAD_FOR: int = 60
const FADES_AFTER: int = 11
const COARSER: Array[int] = [1, 2, 3, 4, 4] ## The mosaic a Ditto disappears in, and what it was turned into comes out of.
const FINER: Array[int] = [3, 2, 1, 0]

var state: Gen4State
var view: Gen4ScratchCardsView
var card: Gen4ScratchCard
var pad: Gen4Pad
var _texts: PackedStringArray
var _prizes: Array = []
var _choices: Array[int] = []
var _select: Gen4Window
var _plate: Gen4Window
var _label: Gen4Window
var _names: Array[Gen4Window] = []
var _marks := PackedByteArray()
var _clock: int = -1
var _glow: int = 0
var _last := Gen4Pad.NO_TOUCH ## Where the pen was a step ago.


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	_texts = data.gen4_text(BANK)
	view = Gen4ScratchCardsView.new(self)
	_select = text_window(top, Gen4ScratchCardsView.NAMES, SELECT_BOX)
	_marks = Gen4Font.battle_colours(data)
	_select.palette.put(_marks)
	_select.visible = false
	for box: Rect2i in NAME_BOXES:
		_names.append(_clear_window(top, Gen4ScratchCardsView.NAMES, box))
	_plate = _clear_window(bottom, Gen4ScratchCardsView.TEXT, PLATE_BOX)
	top.brightness = DARK
	bottom.brightness = DARK


func _clear_window(on: Gen4Surface, layer: int, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = text_window(on, layer, area)
	out.fill(0)
	return out


func step(now: Gen4Pad) -> void:
	pad = now
	_clock += 1
	bottom.step_sprites() # The original moves its sprites on after drawing them.
	if _clock == 0:
		_play()
	else:
		stepped.emit()
	_last = pad.touch
	_blink()


func _blink() -> void:
	var out: bool = (_clock + 2) % MARKS_CYCLE >= MARKS_OUT
	for index: int in range(MARKS.x, MARKS.x + MARKS.y):
		_select.palette.put(_marks, index, 1, Gen4Font.PAPER if out else index)


func _play() -> void:
	wipe(false, 1, 6, 3)
	while fading():
		await stepped
	await stepped
	for turn: int in CARDS:
		await _choose(turn)
	view.close_choices()
	for turn: int in CARDS:
		_prizes.append([0, 0])
		await _bring(turn)
		await _scratch(turn)
		if turn < CARDS - 1:
			await _carry_off()
	await _wait(FADES_AFTER)
	wipe(true, 0, 6, 1, false, finish.bind({"prizes": _prizes}))


func _wait(steps: int) -> void:
	for index: int in steps:
		await stepped


# --- Choosing -----------------------------------------------------------------------------------------------------

func _choose(turn: int) -> void:
	for number: int in Gen4ScratchCardsView.CHOICES:
		view.place_choice(number, -ACROSS)
	_ask_for_card(turn)
	for number: int in range(Gen4ScratchCardsView.CHOICES - 1, -1, -1):
		sound(SLIDES)
		for aside: int in range(FALLS - ACROSS, 1, FALLS):
			await stepped
			view.place_choice(number, aside)
	await _wait(3)
	var choice: int = -1
	while choice < 0:
		choice = CHOICES.find_custom(func(area: Rect2i) -> bool: return area.has_point(pad.touch))
		if choice < 0:
			await stepped
	sound(PRESSED)
	_choices.append(choice)
	_select.visible = false
	await _wait(2)
	view.raise_choice(choice)
	for grown: int in GROWTH:
		await stepped
		view.grow_choice(choice, grown)
	sound(SLIDES)
	for slid: int in ACROSS / SLIDE:
		await stepped
		for sprite: Gen4Sprite in view.choices:
			sprite.position.x += SLIDE
	await _wait(2)


func _ask_for_card(turn: int) -> void:
	_select.fill(Gen4Font.PAPER)
	_select.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_select.write(Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(_texts[Entry.SELECT], {0: turn + 1}), 1, 1)
	_select.visible = true


# --- One card -----------------------------------------------------------------------------------------------------

func _bring(turn: int) -> void:
	view.show_card(true)
	view.slide_card(-ACROSS)
	card = Gen4ScratchCard.new(state.random)
	_glow = 0
	await stepped
	view.deal(card, _choices[turn])
	view.slide_icons(-ACROSS)
	sound(SLIDES)
	for aside: int in range(-ACROSS, 1, SLIDE):
		await stepped
		view.slide_card(mini(aside + SLIDE, 0))
		if aside < 0: # The icons are left a step short of their place.
			view.slide_icons(aside)
	await _wait(2)


func _carry_off() -> void:
	_show_words(false)
	await stepped
	view.hide_button()
	sound(SLIDES)
	for aside: int in range(0, ACROSS + 1, SLIDE):
		await stepped
		view.slide_card(mini(aside + SLIDE, ACROSS))
		if aside < ACROSS:
			view.hide_pair()
			view.slide_icons(aside)
	await _wait(2)


func _show_words(on: bool) -> void:
	top.layer(Gen4ScratchCardsView.NAMES).visible = on
	bottom.layer(Gen4ScratchCardsView.TEXT).visible = on


func _scratch(turn: int) -> void:
	_label_card(turn)
	view.show_plate(true)
	_say(Gen4Text.filled(_texts[Entry.START], {0: turn + 1}))
	_show_words(true)
	sound(&"SEQ_SE_PL_UG_020")
	await _wait(HOLD)
	_plate.fill(0)
	await stepped
	view.show_plate(false)
	await stepped
	while true:
		_rub()
		if card.winner() >= 0:
			await _win(turn)
			return
		if card.opened.size() == Gen4ScratchCard.TRIES:
			await _lose()
			return
		if card.has_pair():
			_glow += 1
			view.light_pair(card, _glow)
		if pad.touched_in(CANCEL_BUTTON if turn == CARDS - 1 else NEXT_BUTTON) and await _stops():
			return
		await stepped


func _label_card(turn: int) -> void:
	var last: bool = turn == CARDS - 1
	if _label != null:
		_label.queue_free()
	_label = _clear_window(bottom, Gen4ScratchCardsView.TEXT, CANCEL_BOX if last else NEXT_BOX)
	_label.colours(Gen4Font.INK, Gen4Font.INK, 0)
	_write_centred(_label, Gen4Font.SUBSCREEN, _texts[Entry.CANCEL if last else Entry.NEXT], 24 if last else 48, 1)
	view.show_button(Gen4ScratchCardsView.Box.CANCEL if last else Gen4ScratchCardsView.Box.NEXT)
	for icon: int in _names.size():
		_names[icon].fill(0)
		_names[icon].colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
		_write_centred(_names[icon], Gen4Font.SYSTEM, data.item_name(card.prizes[icon]), NAME_MIDDLE, NAME_ROWS[icon])


func _write_centred(window: Gen4Window, font: int, text: String, middle: int, y: int) -> void:
	var letters: Gen4Font = Gen4Font.of(data, font)
	window.write(letters, text, middle - (letters.text_width(text) + 1) / 2, y)


func _say(text: String) -> void: ## On the plate in the middle.
	_plate.fill(0)
	_plate.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	_write_centred(_plate, Gen4Font.SYSTEM, text, 48, 5)


func _rub() -> void:
	var cell: int = Gen4ScratchCard.cell_at(pad.touch)
	if cell < 0:
		_hush()
	elif card.begin(cell):
		var spots: Array[Vector2i] = [pad.touch if _last == Gen4Pad.NO_TOUCH else (_last + pad.touch) / 2, pad.touch]
		if card.rub(cell, spots):
			sound(&"SEQ_SE_DP_PIRORIRO")
		view.wear_off(cell, spots)
		if not _is_rubbing():
			sound(RUBS)


func _is_rubbing() -> bool: ## As it is heard.
	return speaker != null and bool(speaker.call(&"is_effect_playing", RUBS))


func _hush() -> void:
	if _is_rubbing():
		sounds.append({"kind": "stop_sound", "id": RUBS})


# --- What comes of it ---------------------------------------------------------------------------------------------

func _win(turn: int) -> void:
	_hush()
	_prizes[turn] = card.prize()
	view.show_win(card)
	sound(&"SEQ_SE_PL_CALL")
	if Gen4ScratchCard.DITTO in card.shown():
		await _wait(HOLD - 1)
		sound(&"SEQ_SE_PL_W100")
		for coarse: int in COARSER:
			view.turn_dittos(card, Gen4ScratchCard.DITTO, coarse)
			await stepped
		for coarse: int in FINER:
			view.turn_dittos(card, card.winner(), coarse)
			await stepped
		await _wait(2)
	else:
		await _wait(3)
	while not view.popup.finished():
		await stepped
	view.hide_win()
	view.show_plate(false)


func _lose() -> void:
	_hush()
	view.show_plate(true)
	sound(&"SEQ_SE_DP_BOX03")
	_say(_texts[Entry.TOO_BAD])
	await _wait(TOO_BAD_FOR)
	view.clear_film()
	_plate.fill(0)
	await stepped
	view.show_plate(false)
	await _wait(HOLD)


func _stops() -> bool: ## Whether the player would rather leave this card. If not, the pen has to be lifted first.
	var question: Gen4Window = _clear_window(bottom, Gen4ScratchCardsView.TEXT, STOP_BOX)
	question.palette.put(_marks)
	question.fill(Gen4Font.PAPER)
	question.frame(data, Gen4Window.Frame.SYSTEM)
	question.write(Gen4Font.of(data), _texts[Entry.STOP], 1, 1)
	view.press_button(true)
	sound(PRESSED)
	var choice := Gen4TouchYesNo.new(bottom, data, Gen4ScratchCardsView.TEXT, YES_NO_AT, YES_NO_TILE, YES_NO_ROW)
	question.recolour_frame(bottom.colours, YES_NO_ROW + 1) # The buttons' two rows go over the frame's one.
	var chosen: int = Gen4List.NOTHING
	while chosen == Gen4List.NOTHING:
		await stepped
		chosen = choice.step(pad)
		if choice.pressed:
			sound(PRESSED)
	view.press_button(false)
	bottom.layer(Gen4ScratchCardsView.TEXT).clear()
	question.queue_free()
	if chosen == Gen4TouchYesNo.YES:
		return true
	await stepped
	while pad.touch != Gen4Pad.NO_TOUCH:
		await stepped
	return false
