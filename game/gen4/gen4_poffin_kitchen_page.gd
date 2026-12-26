class_name Gen4PoffinKitchenPage
extends Gen4Page

## Cooking Poffins from one Berry (`applications/poffin_cooking`): it falls in, the batter is stirred with the pen on
## the bottom screen, and the Poffin goes into the case. Answers whether to go on with another Berry as `again`.

signal stepped

enum Entry { WENT_IN = 1, TITLE = 9, TIME, CLOCK, OVERFLOWED, ONCE, BURNT, TIMES, MADE, MADE_ROW, PUT_AWAY = 20, KEEP_COOKING, CHOOSE = 23, CASE_FULL, NO_BERRY }
enum Sign { COUNT, SPLASH, READY }
const BANKS: Dictionary = {&"diamond": 413, &"platinum": 464}
const ARCHIVE: StringName = &"nutmixer"
const BERRIES: StringName = &"ntag_gra"
const MUSIC: StringName = &"SEQ_KINOMI1"
const SCENE: int = 12
const RECORD: int = 52 ## `RECORD_TIMES_COOKED_POFFINS_ALONE`, which Diamond does not keep.
const SCORE: int = 12 ## `TRAINER_SCORE_EVENT_COOKED_POFFINS_ALONE`
const BERRY_COLOURS: int = 10
const FALL_AFTER: int = 20
const FALLING: int = 32
const FALL_FROM := Vector2(64, -32)
const FALL_TO := Vector2(96, 88)
const READY_AT := Vector2i(168, 60)
const READY_AFTER: int = 24
const LAST_COUNT: int = 10 ## The frame from which it is over.
const SECOND: int = 30
const VALUES_AT: int = 160
const TITLE_AT: int = 56
const LINES: Array[int] = [24, 48, 68]
const POFFIN_AT := Vector2i(128, 144)
const YES_NO_AT := Vector2i(24, 8)
const YES_NO_TILE: int = 256

var state: Gen4State
var pot: Gen4PoffinPot
var hob: Gen4PoffinHob
var pad: Gen4Pad
var _item: int
var _texts: PackedStringArray
var _signs: Array[Gen4Sprite] = []
var _done: Gen4Sprite
var _berry: Gen4Sprite
var _box: Gen4Window ## On either screen, one at a time.
var _started: bool = false


func _init(game_data: GameData, game_state: Gen4State, how: Dictionary, random: RandomNumberGenerator = null) -> void: ## [param how]: the `item` that goes in, already out of the bag.
	super(game_data)
	state = game_state
	_item = how["item"]
	_texts = data.gen4_text(BANKS[_family()])
	pot = Gen4PoffinPot.new(random)
	top.colours.load(files, ARCHIVE, 1, 2, 2)
	top.layer(1).load_tiles(files, ARCHIVE, 0)
	top.layer(1).load_map(files, ARCHIVE, 2)
	top.layer(1).repaint(Rect2i(0, 0, 32, 24), 3)
	bottom.colours.load(files, &"winframe", int(Gen4Window.PALETTES.get(_family(), Gen4Window.PALETTES_ELSEWHERE)) + 1 + int(state.options.get("frame", 0)), 0, 1) # What is seen around the results.
	hob = Gen4PoffinHob.new(bottom, data, _texts)
	hob.called.connect(sound)
	bottom.sprite_colours.load(files, ARCHIVE, 8, 0, 2)
	for look: int in Sign.size():
		_signs.append(hob.sprite(Gen4Cells.open(files, ARCHIVE, 14, 13, 12), 0, look))
	_done = hob.sprite(Gen4Cells.open(files, ARCHIVE, 29, 28, 27), 0, 0)
	var number: int = _item - Gen4BagRules.FIRST_BERRY
	bottom.sprite_colours.load(files, BERRIES, 70 + number, BERRY_COLOURS, 1)
	_berry = hob.sprite(Gen4Cells.open(files, BERRIES, 6 + number, 5, 4), BERRY_COLOURS, 0)
	fade(DARK, DARK)


func _family() -> StringName:
	return Gen4Layout.family(data.id)


func step(now: Gen4Pad) -> void:
	pad = now
	if _started:
		stepped.emit()
	else:
		_started = true
		_play()
	hob.stage.step()
	top.step_sprites()
	bottom.step_sprites()


func _play() -> void:
	sounds.append({"kind": "scene", "scene": SCENE, "id": MUSIC})
	fade(DARK, 0)
	while fading():
		await stepped
	await _drop()
	await _count_down()
	while not pot.step(pad.touch):
		hob.step(pot)
		hob.still(pot)
		hob.blink()
		await stepped
	await _take_off()
	var poffin: Dictionary = pot.poffin(Array(files.member(&"nuts_data", _item - Gen4BagRules.FIRST_BERRY).slice(6, 12)), state.random)
	await _show_result(poffin)
	await _put_away(poffin)
	var again: bool = await _ask()
	if again:
		_say(_texts[Entry.CHOOSE])
		await _wait(SECOND * 2)
	leave({"again": again})


func _wait(steps: int, any_key: bool = false) -> void:
	for index: int in steps:
		await stepped
		if any_key and (pad.touched or pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
			return


func _wait_for(shown: Gen4Sprite) -> void:
	shown.visible = true
	shown.play(shown.sequence, true)
	while not shown.finished():
		await stepped


# --- Cooking ------------------------------------------------------------------------------------------------------

func _drop() -> void:
	await _wait(FALL_AFTER)
	if _family() == &"platinum":
		_say_on(top, Rect2i(4, 19, 23, 4), Gen4Text.filled(_texts[Entry.WENT_IN], {0: data.item(_item)["name"]}))
	_berry.visible = true
	for index: int in FALLING:
		_berry.position = Gen4PoffinHob.glide(FALL_FROM, FALL_TO, Vector2.ZERO, index, FALLING)
		await stepped
	_berry.visible = false
	_signs[Sign.SPLASH].position = FALL_TO
	sound(&"SEQ_SE_DP_NM09")
	await _wait_for(_signs[Sign.SPLASH])
	_signs[Sign.SPLASH].visible = false
	if _box != null:
		_close_box()
	await _wait(READY_AFTER)


func _count_down() -> void:
	_signs[Sign.READY].position = READY_AT
	await _wait_for(_signs[Sign.READY])
	var count: Gen4Sprite = _signs[Sign.COUNT]
	count.visible = true
	count.play(Sign.COUNT, true)
	var beat: int = 0
	while not count.finished():
		await stepped
		var now: int = (count.frame + 1) / 3
		if now != beat:
			sound(&"SEQ_SE_DP_NM10" if count.frame < LAST_COUNT else &"SEQ_SE_DP_NM10_2")
			beat = now


func _take_off() -> void: ## It is cooked.
	hob.put_out()
	for effect: StringName in [&"SEQ_SE_DP_NM07_2", &"SEQ_SE_DP_NM08", &"SEQ_SE_DP_NM11", &"SEQ_SE_DP_NM12_2"]:
		sounds.append({"kind": "stop_sound", "id": effect})
	sound(&"SEQ_SE_DP_NM13")
	_done.visible = true
	_done.play(0, true)
	while not _done.finished():
		hob.still(pot)
		await stepped
	fade(0, DARK, 6, 1, Callable(), [bottom])
	while fading():
		hob.still(pot)
		await stepped
	Gen4FieldRecords.score(state, _family(), SCORE)
	if _family() == &"platinum":
		Gen4FieldRecords.add(state, RECORD)


# --- What came of it ----------------------------------------------------------------------------------------------

func _show_result(poffin: Dictionary) -> void:
	hob.clear()
	_done.visible = false
	var totals: Gen4Window = _sheet(Rect2i(2, 1, 28, 15))
	if _family() == &"platinum":
		totals.write_centred(Gen4Font.of(data), _texts[Entry.TITLE])
	else:
		totals.write(Gen4Font.of(data), _texts[Entry.TITLE], TITLE_AT)
	var made: Gen4Window = _sheet(Rect2i(2, 18, 28, 5))
	made.write(Gen4Font.of(data), _texts[Entry.MADE])
	fade(DARK, 0, 6, 1, Callable(), [bottom])
	while fading():
		await stepped
	await _wait(SECOND)
	var left: int = pot.steps % (SECOND * 60)
	_write_total(totals, 0, Entry.TIME, Gen4Text.filled(_texts[Entry.CLOCK], {
		0: "%02d" % (pot.steps / (SECOND * 60)), 1: "%02d" % (left / SECOND), 2: "%02d" % (left % SECOND * 100 / SECOND)}))
	_write_total(totals, 1, Entry.OVERFLOWED, _times(pot.overflowed))
	_write_total(totals, 2, Entry.BURNT, _times(pot.burnt))
	sound(&"SEQ_SE_DP_NM14")
	await _wait(SECOND)
	made.write(Gen4Font.of(data), Gen4Text.filled(_texts[Entry.MADE_ROW], {
		3: Gen4Poffins.title(data, poffin["type"]), 1: "%02d" % Gen4Poffins.level(poffin), 2: "01"}), 16, 24)
	bottom.sprite_colours.load(files, Gen4PoffinCaseView.POFFIN_ARCHIVE, Gen4PoffinCaseView.FIRST_POFFIN_COLOURS + int(poffin["type"]), BERRY_COLOURS, 1)
	var shown: Gen4Sprite = hob.sprite(Gen4Cells.open(files, Gen4PoffinCaseView.POFFIN_ARCHIVE, 0, 1, 2).one_row(), BERRY_COLOURS, 0, POFFIN_AT)
	shown.visible = true
	sound(&"SEQ_SE_DP_NM14")
	await _wait(SECOND * 20, true)
	shown.visible = false
	for window: Gen4Window in [totals, made]:
		window.unframe()
		window.visible = false


func _sheet(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = bottom.window(2, area)
	out.palette.put(Gen4Font.text_colours(data))
	out.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	out.fill(Gen4Font.PAPER)
	out.frame(data, Gen4Window.Frame.SYSTEM)
	return out


func _write_total(window: Gen4Window, line: int, title: Entry, value: String) -> void:
	window.write(Gen4Font.of(data), _texts[title], 0, LINES[line])
	window.write(Gen4Font.of(data), value, VALUES_AT, LINES[line])


func _times(count: int) -> String:
	return Gen4Text.filled(_texts[Entry.ONCE if count == 1 else Entry.TIMES], {0: str(count)})


func _put_away(poffin: Dictionary) -> void:
	Gen4Poffins.add(state, poffin)
	Gen4TelevisionNews.cooked(state, poffin["type"])
	_say(Gen4Text.filled(_texts[Entry.PUT_AWAY], {0: state.player_name, 3: Gen4Poffins.title(data, poffin["type"])}))
	await _wait(SECOND * 5, true)


func _ask() -> bool: ## Whether another Berry goes in.
	_say(_texts[Entry.KEEP_COOKING])
	var choice := Gen4TouchYesNo.new(bottom, data, 2, YES_NO_AT, YES_NO_TILE, 5)
	var chosen: int = Gen4List.NOTHING
	while chosen == Gen4List.NOTHING:
		await stepped
		chosen = choice.step(pad)
		if choice.pressed:
			sound(&"SEQ_SE_DP_BUTTON9")
	bottom.layer(2).clear()
	if chosen == Gen4TouchYesNo.NO:
		return false
	var full: bool = Gen4Poffins.of(state).size() >= Gen4Poffins.MOST
	if not full and not Gen4Bag.contents(state, Gen4Bag.Pocket.BERRIES).is_empty():
		return true
	_say(_texts[Entry.CASE_FULL if full else Entry.NO_BERRY])
	await _wait(SECOND * 5, true)
	return false


func _say(text: String) -> void:
	_say_on(bottom, Rect2i(2, 2, 27, 5), text)


func _say_on(screen: Gen4Surface, area: Rect2i, text: String) -> void:
	if _box == null:
		_box = screen.window(0 if screen == top else 2, area)
		_box.palette.put(Gen4Font.battle_colours(data))
		_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_box.fill(Gen4Font.PAPER)
	_box.write(Gen4Font.of(data, Gen4Font.MESSAGE), text)


func _close_box() -> void:
	_box.unframe()
	_box.queue_free()
	_box = null
