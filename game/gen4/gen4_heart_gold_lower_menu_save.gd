class_name Gen4HeartGoldLowerMenuSave
extends RefCounted

## HeartGold's save screen on the lower screen (`touch_save_app.c`): what is to be saved, the questions
## in a message box, and their touch YES and NO.

const ARCHIVE: StringName = &"a/0/1/4"
const COLOURS: int = 75
const TILES: int = 76
const MAP: int = 77
const INFO_TEXTS: int = 423
const INFO := Rect2i(7, 2, 19, 10) ## In tiles.
const INFO_ROW: int = 4
const PLACE_INK: int = 13
const NAME_INKS := Vector2i(15, 2) ## With its shadow, as the next.
const VALUE_INKS := Vector2i(14, 2)
const NAMES: int = 5 ## The first text of the lines under the place: the player, badges, Pokédex and time.
const DEX_LINE: int = 2
const TEXTS: int = 40
const LAYER: int = 1
const QUESTION_LAYER: int = 2
const QUESTION := Vector2i(26, 10)
const QUESTION_ROW: int = 12
const DIAL_PACE: int = 8
const SAVED: StringName = &"SEQ_SE_DP_SAVE"
const LINGER: int = 30 ## Steps the last text stays.

enum Words { SAVING = 15, SAVED = 16, ERROR = 18, SAVING_MUCH = 21, ASK = 81, OVERWRITE = 82 }
enum State { ASK, OVERWRITE, SAVING, TOLD, LINGERING, OVER }

var state: State = State.ASK
var _page_ref: WeakRef
var _much: bool
var _box: Gen4Window
var _printer: Gen4Printer
var _question: Gen4YesNoPrompt
var _steps: int = 0


func _init(page: Gen4FieldPage, much: bool) -> void: ## [param much]: every box of the PC is written.
	_page_ref = weakref(page)
	_much = much
	var screen: Gen4Surface = page.bottom
	screen.colours.load(page.files, ARCHIVE, COLOURS)
	screen.colours.put(Gen4Font.text_colours(page.data), INFO_ROW * Gen4Palette.ROW)
	screen.layer(0).load_tiles(page.files, ARCHIVE, TILES)
	screen.layer(0).load_map(page.files, ARCHIVE, MAP)
	screen.set_priority(0, 3)
	screen.set_priority(LAYER, 2)
	screen.set_priority(QUESTION_LAYER, 0)
	_tell_state(page)
	_box = page.text_window(screen, LAYER, Gen4Talk.BOX)
	_box.frame(page.data, Gen4Window.Frame.MESSAGE, page.talk.box_style)
	_say(Words.ASK)


func _page() -> Gen4FieldPage:
	return _page_ref.get_ref()


static func values(files: Gen4Files, state_now: Gen4State) -> PackedStringArray: ## Beside the names; an empty one leaves its line out.
	var owned: int = Gen4FieldRecords.told(files, state_now, &"heartgold")
	var minutes: int = state_now.play_seconds / 60
	return [state_now.player_name, str(state_now.badge_count()), str(owned) if owned > 0 else "", "%d:%02d" % [minutes / 60, minutes % 60]]


func _tell_state(page: Gen4FieldPage) -> void: ## `ov01_021F426C`
	var texts: PackedStringArray = page.data.gen4_text(INFO_TEXTS)
	var font: Gen4Font = Gen4Font.of(page.data, 0)
	var window: Gen4Window = page.bottom.window(LAYER, INFO, INFO_ROW)
	window.fill(0)
	window.colours(PLACE_INK, 0, 0)
	window.write_centred(font, Gen4Text.filled(texts[0], {0: page.place_name(page.field.map)}))
	var told: PackedStringArray = values(page.files, page.state)
	for line: int in told.size():
		if told[line] == "":
			continue
		var y: int = (line + 1) * Gen4Font.HEIGHT
		window.colours(NAME_INKS.x, NAME_INKS.y, 0)
		window.write(font, texts[NAMES + line], 0, y)
		window.colours(VALUE_INKS.x, VALUE_INKS.y, 0)
		window.write_right(font, told[line], INFO.size.x * Nds2d.TILE, y)


func _say(words: Words) -> void:
	var page: Gen4FieldPage = _page()
	_box.arrow(-1)
	_box.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(_box, Gen4Font.of(page.data, Gen4Font.MESSAGE), Gen4Text.filled(page.data.gen4_text(TEXTS)[words], {0: page.state.player_name}))
	_printer.speed = page.talk.speed


func over() -> bool:
	return state == State.OVER


func step(pad: Gen4Pad) -> void:
	if not _printer.done:
		_printer.step(pad)
		return
	match state:
		State.ASK: _ask(pad, State.OVERWRITE if _page().session().has_save else State.SAVING)
		State.OVERWRITE: _ask(pad, State.SAVING)
		State.SAVING: _save()
		State.TOLD:
			_page().sound(SAVED)
			state = State.LINGERING
		State.LINGERING:
			_steps += 1
			if _steps > LINGER:
				state = State.OVER


func _ask(pad: Gen4Pad, then: State) -> void:
	var screen: Gen4Surface = _page().bottom
	if _question == null:
		_question = Gen4YesNoPrompt.new(screen, _page().data, QUESTION_LAYER, QUESTION, 1, QUESTION_ROW)
		return
	var told: int = _question.step(pad)
	if _question.heard != &"":
		_page().sound(_question.heard)
	if told == Gen4List.NOTHING:
		return
	_question.close()
	_question = null
	state = then if told == Gen4YesNoPrompt.YES else State.OVER
	if state == State.OVERWRITE:
		_say(Words.OVERWRITE)
	elif state == State.SAVING:
		_page().field.player.put_on(Gen4FieldPlayer.Dress.SAVE)
		_say(Words.SAVING_MUCH if _much else Words.SAVING)


func _save() -> void: ## The mark turns once before the file is written.
	if _steps < DIAL_PACE * Gen4Window.DIAL_FRAMES:
		if _steps % DIAL_PACE == 0:
			_box.dial(_steps / DIAL_PACE)
		_steps += 1
		return
	_steps = 0
	var page: Gen4FieldPage = _page()
	page.field.player.dress()
	page.field.store()
	page.saved = page.session().store()
	_say(Words.SAVED if page.saved else Words.ERROR)
	state = State.TOLD if page.saved else State.LINGERING
