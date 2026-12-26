class_name Gen4HeartGoldBerryPotsPage
extends Gen4Page

## The Berry Pots (`berry_pots_app.c`): four pots to fertilize, plant, water and pick. The bag is opened for what
## goes into one.

signal stepped

enum Entry { CANCEL, EXIT, WATER, PLANT, FERTILIZE, TAKE }
enum Say { TOUCH = 6, NO_BERRIES, NO_MULCH, MOVE, SOIL, LAID, PLANTED, RIPE = 16, SCATTERED, SOWN, HAPPY, PICKED, PUT_AWAY, FULL } ## After [constant Say.PLANTED], one for each stage.
enum Motion { CLOSE, POT = 4, PLANTED, SPROUT, SPARK, CAN, POURS } ## Of the sprites; the frame of a pot and of a berry in it is how moist it is.
enum Part { CHARS = 7, CELLS, MOTIONS, PLANT_CELLS, PLANT_MOTIONS, PALETTES, PLANTS = 76 } ## Members: one of the last two for each berry.

const ARCHIVE: StringName = &"a/2/1/6"
const BANK: int = 248
const NAMES: int = 251
const TALK_LAYER: int = 0
const LABEL_LAYER: int = 2
const PICTURE_LAYER: int = 3
const POTS: int = Gen4HeartGoldBerryPots.POTS
const APART: int = 27
const PLANT_ROW: int = 9 ## Of the first pot's, after those of the other sprites,
const ITEM_ROW: int = 13 ## and before the picked berries'.
const POT_AT := Vector2i(27, 99)
const PLANT_AT := Vector2i(27, 96) ## Also the cursor's.
const SPARK_AT := Vector2i(27, 88)
const CAN_AT := Vector2i(31, 56)
const FRUIT_AT := Vector2i(35, 80)
const CLOSE_AT := Vector2i(224, 176)
const CLOSE_BOX := Rect2i(192, 160, 64, 32)
const CLOSE_TEXT := Rect2i(25, 21, 6, 2)
const CLOSE_ROW: int = 9
const LOW_BOX := Rect2i(16, 88, 22, 24) ## What is touched of a pot,
const HIGH_BOX := Rect2i(16, 72, 22, 32) ## and of one with something tall in it.
const BOXES_APART: int = 28
const TALK_ROWS := Rect2i(0, 18, 32, 6)
const SHORT_TALK := Rect2i(2, 19, 19, 4)
const TALK := Rect2i(2, 19, 27, 4)
const MENU_END := Vector2i(15, 16)
const MENU_WIDE: int = 14
const MENU_ROW: int = 11
const TALK_STEPS: int = 60
const LEAVES: int = -3 ## Of what [method _tend] answers, besides a pocket of the bag.
const LIFTS: int = 15 ## Steps before the can pours, and after,
const POURING: int = 30 ## and those it does over a pot.
const CAN_SPEED: int = 4
const TOSSED_EVERY: int = 8
const TOSSED_FOR: int = 9
const SPARKS_FOR: int = 30
const SELECT: StringName = &"SEQ_SE_DP_SELECT"
const POURING_SOUND: StringName = &"SEQ_SE_GS_MIZU"

var state: Gen4State
var pots: Gen4HeartGoldBerryPots
var _now: Callable ## A date and time, as [member Gen4FieldClock.now].
var _pad: Gen4Pad
var _begun: bool = false
var _texts: PackedStringArray
var _at: int = 0
var _busy: int = 0 ## How many small things are going on.
var _close: Gen4Sprite
var _cursor: Gen4Sprite
var _can: Gen4Sprite
var _soils: Array[Gen4Sprite] = []
var _sparks: Array[Gen4Sprite] = []
var _plants: Array[Gen4Sprite] = [null, null, null, null]
var _seen: Array[Vector2i] = [] ## The stage and the moisture each pot is drawn with.
var _short: Gen4Window
var _long: Gen4Window


func _init(game_data: GameData, game_state: Gen4State, now: Callable = Time.get_datetime_dict_from_system) -> void:
	super(game_data)
	state = game_state
	_now = now
	_texts = data.gen4_text(BANK)
	pots = Gen4HeartGoldBerryPots.new(data, state, _time())
	_open_screens()
	pots.catch_up(_time())
	_show_pots()
	_say(Say.TOUCH)


func _time() -> int:
	return int(Time.get_unix_time_from_datetime_dict(_now.call()))


func step(pad: Gen4Pad) -> void:
	_pad = pad
	if _begun:
		stepped.emit()
	else:
		_begun = true
		_run()
	bottom.step_sprites()


func _wait(steps: int) -> void:
	for index: int in steps:
		await stepped


func _fade_done() -> void:
	while fading():
		await stepped


func _run() -> void:
	fade(DARK, 0)
	await _fade_done()
	while true:
		var pocket: int = await _tend()
		if pocket == LEAVES:
			leave()
			return
		fade(0, DARK)
		await _fade_done()
		var planted: int = await _take_from(pocket)
		pots.catch_up(_time())
		_show_pots()
		_say(planted if planted != Gen4List.NOTHING else Say.TOUCH)
		_stir(planted == Gen4List.NOTHING)
		fade(DARK, 0)
		await _fade_done()
		if planted != Gen4List.NOTHING:
			sound(&"SEQ_SE_GS_KP01")
			await _read()


# --- What is seen ----------------------------------------------------------------------------------------------

func _open_screens() -> void:
	for surface: Gen4Surface in [top, bottom]:
		var first: int = 3 * int(surface == bottom)
		surface.layer(PICTURE_LAYER).load_tiles(files, ARCHIVE, first + 1)
		surface.layer(PICTURE_LAYER).load_map(files, ARCHIVE, first + 2)
		surface.colours.load(files, ARCHIVE, first)
	bottom.sprite_colours.load(files, ARCHIVE, Part.CHARS - 1)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Part.CHARS, Part.CELLS, Part.MOTIONS)
	_close = bottom.sprite(cells, Motion.CLOSE, CLOSE_AT, 3, 15)
	_cursor = bottom.sprite(cells, 2, PLANT_AT, 3, 0)
	_can = bottom.sprite(cells, Motion.CAN, CAN_AT, 3, 1)
	_can.visible = false
	for pot: int in POTS:
		var along := Vector2i(APART * pot, 0)
		_soils.append(bottom.sprite(cells, Motion.POT, POT_AT + along, 3, 14))
		_sparks.append(bottom.sprite(cells, Motion.SPARK, SPARK_AT + along, 3, 12))
		_sparks[pot].visible = false
		_sparks[pot].speed = Gen4Sprite.SPEED
		_seen.append(Vector2i.ZERO)
	for sprite: Gen4Sprite in [_close, _cursor, _can]:
		sprite.speed = Gen4Sprite.SPEED
	var label: Gen4Window = bottom.window(LABEL_LAYER, CLOSE_TEXT, CLOSE_ROW)
	label.colours(1, 2, 0)
	label.fill(0)
	label.write_centred(Gen4Font.of(data, Gen4HeartGoldTouchList.FONT), _texts[Entry.CANCEL])
	_short = text_window(bottom, TALK_LAYER, SHORT_TALK)
	_long = text_window(bottom, TALK_LAYER, TALK)
	for window: Gen4Window in [_short, _long]:
		window.palette.put(Gen4Font.battle_colours(data))


func _show_pots() -> void:
	for pot: int in POTS:
		_show_pot(pot)
	_point()


func _look_of(pot: int) -> Vector2i:
	return Vector2i(int(pots.list[pot]["stage"]), Gen4BerryGrowth.moisture(pots.list[pot]))


func _show_pot(pot: int) -> void: ## `ov17_02202A84`: an empty one looks moist.
	_seen[pot] = _look_of(pot)
	var stage: int = _seen[pot].x
	if _plants[pot] != null:
		_plants[pot].queue_free()
		_plants[pot] = null
	_soils[pot].set_frame(_seen[pot].y if stage != Gen4BerryGrowth.Stage.NONE else 2)
	if stage == Gen4BerryGrowth.Stage.NONE:
		return
	var at: Vector2i = PLANT_AT + Vector2i(APART * pot, 0)
	if stage < Gen4BerryGrowth.Stage.GROWING:
		_plants[pot] = bottom.sprite(_close.cells, Motion.PLANTED + stage - 1, at, 3, 13)
	else:
		var berry: int = int(pots.list[pot]["berry"]) - 1
		bottom.sprite_colours.load(files, ARCHIVE, Part.PALETTES + berry, PLANT_ROW + pot, 1)
		_plants[pot] = bottom.sprite(Gen4Cells.open(files, ARCHIVE, Part.PLANTS + berry, Part.PLANT_CELLS, Part.PLANT_MOTIONS), stage - Gen4BerryGrowth.Stage.GROWING, at, 3, 13)
		_plants[pot].row = PLANT_ROW + pot
	if stage == Gen4BerryGrowth.Stage.PLANTED:
		_plants[pot].set_frame(_seen[pot].y)
	else:
		_plants[pot].speed = Gen4Sprite.SPEED


func _show_moisture(pot: int) -> void:
	_seen[pot].y = _look_of(pot).y
	_soils[pot].set_frame(_seen[pot].y)
	if _seen[pot].x == Gen4BerryGrowth.Stage.PLANTED:
		_plants[pot].set_frame(_seen[pot].y)


func _point() -> void: ## `ov17_022028B8`
	_cursor.position = Vector2(PLANT_AT + Vector2i(APART * _at, 0))
	_cursor.play(3 if _seen[_at].x > Gen4BerryGrowth.Stage.GROWING else 2)


func _stir(moving: bool) -> void: ## `ov17_02202910`
	var speed: float = Gen4Sprite.SPEED if moving else 0.0
	_cursor.speed = speed
	for pot: int in POTS:
		if _seen[pot].x >= Gen4BerryGrowth.Stage.SPROUTED:
			_plants[pot].speed = speed


func _say(entry: int) -> void: ## `ov17_02202944`
	var window: Gen4Window = _short if entry == Say.TOUCH else _long
	var pot: Dictionary = pots.list[_at]
	var names: PackedStringArray = data.gen4_text(NAMES)
	var text: String = Gen4Text.filled(_texts[entry], {0: names[maxi(int(pot["berry"]) - 1, 0)], 1: str(int(pot["yield"])), 2: Gen4BagRules.name_of(data, Gen4BerryGrowth.mulch_of(pot))})
	bottom.layer(TALK_LAYER).fill(TALK_ROWS, 0)
	_short.visible = window == _short
	_long.visible = window == _long
	window.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	window.fill(Gen4Font.PAPER)
	window.write(Gen4Font.of(data, Gen4Font.MESSAGE), text)


func _read() -> void: ## `ov17_02202460`: a press, or a while.
	for index: int in TALK_STEPS:
		await stepped
		if _pad.touched or _pad.hit(PokeButton.A) or _pad.hit(PokeButton.B):
			break
	sound(SELECT)


# --- Tending ---------------------------------------------------------------------------------------------------

func _tend() -> int: ## The pocket something is wanted from, or [constant LEAVES].
	while true:
		_say(Say.TOUCH)
		_stir(true)
		while not _chosen():
			if _leaves():
				sound(SELECT)
				_close.play(Motion.CLOSE + 1, true)
				return LEAVES
			_grow()
			await stepped
		var pocket: int = await _tend_one()
		if pocket != Gen4List.NOTHING:
			return pocket
		await stepped
	return LEAVES


func _touched() -> int: ## `ov17_02203C78`
	for pot: int in POTS:
		var box: Rect2i = LOW_BOX if _seen[pot].x < Gen4BerryGrowth.Stage.GROWING else HIGH_BOX
		box.position.x += BOXES_APART * pot
		if _pad.touched_in(box):
			return pot
	return Gen4List.NOTHING


func _leaves() -> bool:
	return _busy == 0 and (_pad.hit(PokeButton.B) or _pad.touched_in(CLOSE_BOX))


func _chosen() -> bool: ## `ov17_02203A34`: whether the pot the cursor is on now is to be tended.
	var touched: int = _touched()
	if touched != Gen4List.NOTHING:
		_at = touched
		_point()
		return _busy == 0
	if _pad.hit(PokeButton.B) or _pad.touched_in(CLOSE_BOX):
		return false
	if _pad.hit(PokeButton.A):
		return _busy == 0
	var by: int = _aside()
	if by != 0:
		_at = posmod(_at + by, POTS)
		sound(SELECT)
		_point()
	return false


func _aside() -> int:
	return int(_pad.hit(PokeButton.RIGHT) and not _pad.hit(PokeButton.LEFT)) - int(_pad.hit(PokeButton.LEFT))


func _tend_one() -> int: ## `ov17_02203D00`
	var stage: int = _seen[_at].x
	sound(SELECT)
	_stir(false)
	if stage == Gen4BerryGrowth.Stage.NONE:
		return await _fill()
	if stage == Gen4BerryGrowth.Stage.FRUIT:
		_say(Say.RIPE)
		if await _ask([Entry.TAKE]) == Entry.TAKE:
			await _pick()
		return Gen4List.NOTHING
	_say(Say.LAID + stage)
	if await _ask([Entry.WATER]) == Entry.WATER:
		await _water()
	return Gen4List.NOTHING


func _fill() -> int: ## `ov17_02201F18` and `ov17_02201FE8`
	var bare_soil: bool = int(pots.list[_at]["mulch"]) == Gen4BerryGrowth.Mulch.NONE
	_say(Say.SOIL if bare_soil else Say.LAID)
	var ways: Array[int] = [Entry.PLANT]
	if bare_soil:
		ways.push_front(Entry.FERTILIZE)
	var chosen: int = await _ask(ways)
	if chosen == Entry.EXIT:
		return Gen4List.NOTHING
	var pocket: Gen4Bag.Pocket = Gen4Bag.Pocket.ITEMS if chosen == Entry.FERTILIZE else Gen4Bag.Pocket.BERRIES
	if pots.has_any(pocket):
		return pocket
	_say(Say.NO_MULCH if chosen == Entry.FERTILIZE else Say.NO_BERRIES)
	await _read()
	return Gen4List.NOTHING


func _ask(entries: Array[int]) -> int: ## [constant Entry.EXIT] is below the others.
	var rows: PackedStringArray = []
	for entry: int in entries + [Entry.EXIT]:
		rows.append(_texts[entry])
	var list := Gen4HeartGoldTouchList.new(bottom, data, TALK_LAYER, MENU_END - Vector2i(0, Gen4HeartGoldTouchList.APART * rows.size()), MENU_ROW, rows, MENU_WIDE)
	var chosen: int = Gen4List.NOTHING
	while chosen == Gen4List.NOTHING:
		await stepped
		chosen = list.step(_pad)
		if list.heard != &"":
			sound(list.heard)
	list.close()
	return entries[chosen] if chosen >= 0 and chosen < entries.size() else Entry.EXIT


func _take_from(pocket: int) -> int: ## What is said of what the bag gave (`ov17_022023B0`).
	var answers: Array[Dictionary] = []
	open(Gen4BagPage.for_game(data, state, {"mode": Gen4BagRules.Mode.GARDEN, "pocket": pocket}), func(answer: Dictionary) -> void: answers.append(answer))
	while answers.is_empty():
		await stepped
	var item: int = int(answers[0].get("item", 0))
	if answers[0].get("action", &"") != &"use" or item == 0:
		return Gen4List.NOTHING
	if pocket == Gen4Bag.Pocket.ITEMS:
		pots.fertilize(_at, item)
		return Say.SCATTERED
	pots.plant_in(_at, item)
	return Say.SOWN


# --- Growing, watering, picking --------------------------------------------------------------------------------

func _grow() -> void: ## `ov17_02203928`
	if not pots.catch_up(_time()):
		return
	for pot: int in POTS:
		var look: Vector2i = _look_of(pot)
		if look.x != _seen[pot].x:
			_sparkle(pot)
		elif look.y != _seen[pot].y and look.x != Gen4BerryGrowth.Stage.NONE:
			_show_moisture(pot)


func _sparkle(pot: int) -> void: ## `ov17_022039A0`
	_busy += 1
	_sparks[pot].visible = true
	sound(&"SEQ_SE_PL_EFF05")
	await _wait(SPARKS_FOR / 2)
	_show_pot(pot)
	if pot == _at:
		_point()
	await _wait(SPARKS_FOR / 2)
	_sparks[pot].visible = false
	_busy -= 1


func _water() -> void: ## `ov17_022025B8`: one pot after the other, as long as the player moves on.
	_say(Say.MOVE)
	var under: int = _at
	_can.position = Vector2(CAN_AT + Vector2i(APART * under, 0))
	_can.play(Motion.CAN, true)
	_can.visible = true
	await _wait(LIFTS)
	sound(POURING_SOUND)
	_can.play(Motion.POURS, true)
	_cursor.speed = Gen4Sprite.SPEED
	while true:
		_wet(under)
		var next: int = under
		for index: int in POURING:
			await stepped
			if next == under:
				next = _next_pot()
		if next == under:
			break
		await _carry(under, next)
		_cursor.speed = Gen4Sprite.SPEED
		under = next
	sounds.append({"kind": "stop_sound", "id": POURING_SOUND, "frames": 2})
	_can.play(Motion.CAN)
	await _wait(LIFTS)
	_can.visible = false
	_say(Say.HAPPY)
	await _read()


func _wet(pot: int) -> void:
	pots.water(pot)
	_show_moisture(pot)


func _next_pot() -> int: ## `ov17_02203A54`
	var touched: int = _touched()
	var next: int = touched if touched != Gen4List.NOTHING else posmod(_at + _aside(), POTS)
	if next != _at:
		_at = next
		_cursor.speed = 0.0
		_point()
	return next


func _carry(from: int, to: int) -> void: ## `ov17_022035A4`: over the pots between, which get wet.
	var wet: int = from
	for index: int in APART * absi(to - from) / CAN_SPEED:
		await stepped
		_can.position.x += CAN_SPEED * signi(to - from)
		var over: int = (int(_can.position.x) - CAN_AT.x) / APART
		if over != wet and over != to:
			_wet(over)
			wet = over
	_can.position.x = CAN_AT.x + APART * to


func _pick() -> void: ## `ov17_02202184`
	if not pots.fits(_at):
		_say(Say.FULL)
		await _read()
		return
	_cursor.visible = false
	var item: int = Gen4BerryGrowth.item_of(pots.list[_at])
	for index: int in int(pots.list[_at]["yield"]):
		_toss(item)
		await _wait(TOSSED_EVERY)
	while _busy > 0:
		await stepped
	_say(Say.PICKED)
	sounds.append({"kind": "fanfare", "id": &"SEQ_ME_KINOMI"})
	while playing(&"fanfare"):
		await stepped
	_say(Say.PUT_AWAY)
	await _read()
	pots.pick(_at)
	_show_pot(_at)
	_point()
	_cursor.visible = true


func _toss(item: int) -> void: ## `ov17_02203674`
	_busy += 1
	var fruit: Gen4Sprite = Gen4BagView.picture_of(bottom, data, item, ITEM_ROW, FRUIT_AT + Vector2i(APART * _at, 0))
	sound(&"SEQ_SE_DP_DECIDE")
	for index: int in TOSSED_FOR:
		await stepped
		fruit.position += Vector2(2, -2)
	await stepped
	fruit.queue_free()
	_busy -= 1
