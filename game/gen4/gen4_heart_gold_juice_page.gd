class_name Gen4HeartGoldJuicePage
extends Gen4ScenePage

## A Pokémon drinks an Aprijuice (`ov59_0223A8E0`): its performance, and what becomes of the stars of each
## stat. Answers `{"drunk": bool, "slot": int}`, the slot being the one last looked at.

enum Entry { TITLE, USE, BACK, LEVEL = 4, STATS, SIGNS = 10, USED = 12, UNCHANGED = 18, BETTER, WORSE = 24 }
enum Cup { RISES = 10, SHAKES }
enum Star { EMPTY = 7, MORE, LESS }
enum Spark { RING, BURST, GLOW }

const ARCHIVE: StringName = &"a/2/4/2"
const BANK: int = 22
const TALK_LAYER: int = 1
const LABEL_LAYER: int = 2
const PICTURE_LAYER: int = 3
const TEXT_ROW: int = 12
const BUTTON_FONT: int = 4
const PARTICLES: int = 10
const ORDER: Array[int] = [Gen4Performance.Stat.SPEED, Gen4Performance.Stat.POWER, Gen4Performance.Stat.SKILL, Gen4Performance.Stat.STAMINA, Gen4Performance.Stat.JUMP] ## Of the stats, from above.

const BOX := Rect2i(2, 1, 27, 2)
const TITLE := Rect2i(20, 1, 10, 2)
const WHO := Rect2i(20, 4, 10, 4)
const LABELS := Rect2i(25, 18, 6, 6)
const LABEL_INKS: Array[Vector2i] = [Vector2i(3, 15), Vector2i(7, 15)]
const SIGN_INKS: Array[Vector2i] = [Vector2i(5, 6), Vector2i(3, 4)]
const SIGN_AT: int = 64
const STAT := Rect2i(1, 4, 16, 2)
const APART: int = 32 ## Pixels from one stat to the next.
const BUTTONS_AT: Array[Vector2i] = [Vector2i(224, 160), Vector2i(224, 184)]
const BOXES: Array[Rect2i] = [Rect2i(192, 144, 64, 24), Rect2i(192, 168, 64, 24)]
const CUP_AT := Vector2i(208, 88)
const MARK_AT := Vector2i(80, 40)
const STARS_AT := Vector2i(64, 56)
const STARS: int = 5
const MON_AT := Vector2i(204, 112)
const SELECT: StringName = &"SEQ_SE_DP_SELECT"
const SERVED: int = 2337
const DRINKS: int = 2338
const GLOWS: int = 2339
const SHINES: int = 2340
const GAINS: int = 2341
const LOSES: int = 2342
const SWALLOWS: int = 4
const SWALLOW: int = 8 ## Steps it grows wide or tall for, by twelve 256ths each.
const TURNS: int = 30 ## Steps a star comes or goes for,
const TURN: float = 12.0 / 360.0 * 65536.0
const NEXT_STAR: int = 16 ## and those before the next one follows.
const SMALL: float = 0.1

var slot: int
var _number: int ## Of the juice, for [method Gen4HeartGoldAprijuice.served].
var _texts: PackedStringArray
var _slots: Array[int] = [] ## Of all but eggs.
var _who: Gen4Window
var _labels: Gen4Window
var _buttons: Array[Gen4Sprite] = []
var _cup: Gen4Sprite
var _marks: Array[Gen4Sprite] = [] ## By stat, as the stars are.
var _stars: Array[Array] = []
var _box: Gen4Window
var _printer: Gen4Printer
var _turning: int = 0


func _init(game_data: GameData, game_state: Gen4State, at: int, number: int) -> void:
	super(game_data, game_state)
	slot = at
	_number = number
	_texts = data.gen4_text(BANK)
	for index: int in state.party.size():
		if not bool(state.party[index]["egg"]):
			_slots.append(index)
	stage.queue_free()
	stage = Gen4Stage.on(bottom, 1)
	bottom.set_priority(TALK_LAYER, 0)
	for surface: Gen4Surface in [top, bottom]:
		var other: int = int(surface == bottom)
		surface.layer(PICTURE_LAYER).load_tiles(files, ARCHIVE, 6 + other)
		surface.layer(PICTURE_LAYER).load_map(files, ARCHIVE, 8 + other)
		surface.colours.load(files, ARCHIVE, 4 + other)
	bottom.colours.put(Gen4Font.battle_colours(data), TEXT_ROW * Gen4Palette.ROW)
	bottom.sprite_colours.load(files, ARCHIVE, 0)
	load_sparks(ARCHIVE, PARTICLES)
	_open_sprites()
	_write_labels()
	_show_mon()


func _open_sprites() -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 1, 2, 3)
	for index: int in BUTTONS_AT.size():
		_buttons.append(bottom.sprite(cells, 2 * index, BUTTONS_AT[index], 1, 2 - index))
	_cup = bottom.sprite(cells, Cup.RISES, CUP_AT, 1, 0)
	_cup.visible = false
	for stat: int in ORDER.size():
		var down := Vector2i(0, APART * ORDER.find(stat))
		_marks.append(bottom.sprite(cells, Star.MORE, MARK_AT + down, 3, 5))
		_stars.append(range(STARS).map(func(place: int) -> Gen4Sprite: return bottom.sprite(cells, Star.EMPTY, STARS_AT + down + Vector2i(16 * place, 0), 3, 4)))
	for sprite: Gen4Sprite in _buttons + [_cup] + _marks:
		sprite.speed = Gen4Sprite.SPEED


func _write_labels() -> void:
	_window(TITLE).write(Gen4Font.of(data), _texts[Entry.TITLE])
	for row: int in ORDER.size():
		_window(Rect2i(STAT.position + Vector2i(0, APART / 8 * row), STAT.size)).write(Gen4Font.of(data), _texts[Entry.STATS + ORDER[row]], 4)
	_labels = bottom.window(TALK_LAYER, LABELS, TEXT_ROW)
	_labels.fill(0)
	for index: int in LABEL_INKS.size():
		_labels.colours(LABEL_INKS[index].x, LABEL_INKS[index].y, 0)
		_labels.write(Gen4Font.of(data, BUTTON_FONT), _texts[Entry.USE + index], 0, 4 + 24 * index)
	_who = _window(WHO)


func _window(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = bottom.window(LABEL_LAYER, area, TEXT_ROW)
	out.colours(1, 2, 0)
	out.fill(0)
	return out


func _mon() -> Dictionary:
	return state.party[slot]


func _show_mon() -> void: ## `ov59_0223BC88`
	var font: Gen4Font = Gen4Font.of(data)
	var gender: int = Gen4Mon.gender(data, _mon())
	_who.fill(0)
	_who.colours(15, 2, 0)
	_who.write(font, String(_mon()["nickname"]))
	if gender < SIGN_INKS.size():
		_who.colours(SIGN_INKS[gender].x, SIGN_INKS[gender].y, 0)
		_who.write(font, _texts[Entry.SIGNS + gender], SIGN_AT)
	_who.colours(1, 2, 0)
	_who.write(font, Gen4Text.filled(_texts[Entry.LEVEL], {0: str(int(_mon()["level"]))}), 0, 16)
	for mon: Gen4BattleMon in mons:
		mon.close()
	mons.clear()
	add_mon(_mon(), MON_AT)
	var stars: Array[Dictionary] = _performance()
	for stat: int in stars.size():
		_show_stat(stat, stars[stat])


func _performance() -> Array[Dictionary]:
	return Gen4Performance.stars(data, _mon(), int(Time.get_date_dict_from_system()["day"]), _mon().get("aprijuice", []))


func _show_stat(stat: int, row: Dictionary) -> void: ## `ov59_0223BD4C`
	var juice: Array = _mon().get("aprijuice", [])
	var drunk: int = int(juice[stat]) if stat < juice.size() else 0
	_marks[stat].visible = drunk != 0
	_marks[stat].play(Star.MORE if drunk > 0 else Star.LESS)
	for place: int in STARS:
		var star: Gen4Sprite = _stars[stat][place]
		star.visible = place <= int(row["most"])
		star.play(4 + int(row["than"]) if place <= int(row["stars"]) else Star.EMPTY)


# --- The scene -------------------------------------------------------------------------------------------------

func _play() -> void:
	fade(DARK, 0)
	await lit()
	while true:
		await stepped
		var by: int = int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP))
		if pad.hit(PokeButton.B) or pad.touched_in(BOXES[1]):
			_press(1)
			leave({"drunk": false, "slot": slot})
			return
		if pad.hit(PokeButton.A) or pad.touched_in(BOXES[0]):
			await _drink()
			leave({"drunk": true, "slot": slot})
			return
		if by != 0:
			sound(SELECT)
			slot = _slots[posmod(_slots.find(slot) + by, _slots.size())]
			_show_mon()


func _press(button: int) -> void:
	sound(SELECT)
	_buttons[button].play(2 * button + 1, true)


func _drink() -> void:
	var before: Array[Dictionary] = _performance()
	var flavours: Array = Gen4HeartGoldAprijuice.served(state, _number)["flavours"].duplicate()
	Gen4HeartGoldAprijuice.drink(state, _mon(), _number)
	_press(0)
	await _shown(_buttons[0])
	for button: Gen4Sprite in _buttons:
		button.visible = false
	_labels.fill(0)
	_open_box(_texts[Entry.USED + Gen4HeartGoldAprijuice.named(flavours)])
	_printer.finish()
	sound(SERVED)
	_cup.visible = true
	_cup.play(Cup.RISES, true)
	await _shown(_cup)
	_cup.play(Cup.SHAKES, true)
	await _shown(_cup)
	await _swallow()
	_cup.visible = false
	await _shine()
	var after: Array[Dictionary] = _performance()
	var changed: bool = false
	for stat: int in ORDER:
		var by: int = int(after[stat]["stars"]) - int(before[stat]["stars"])
		if by != 0:
			changed = true
			await _change(stat, before[stat], by)
			_show_stat(stat, after[stat])
			await _tell((Entry.BETTER if by > 0 else Entry.WORSE) + stat)
	if not changed:
		await _tell(Entry.UNCHANGED)


func _shown(sprite: Gen4Sprite) -> void:
	await stepped
	while not sprite.finished():
		await stepped


func _swallow() -> void: ## `ov59_0223C09C`
	sound(DRINKS)
	for time: int in SWALLOWS:
		for index: int in SWALLOW:
			await stepped
			mons[0].stretch += Vector2i(12, -12) * (1 if time % 2 == 0 else -1)
	mons[0].stretch = Vector2i(Gen4BattleMon.WHOLE, Gen4BattleMon.WHOLE)


func _shine() -> void: ## `ov59_0223C16C`
	var at := Vector3(13072, -4128, -6880) / 4096.0 ## `ov59_0223C4EC`
	emit_sparks([Spark.GLOW], at)
	sound(GLOWS)
	await wait(20)
	mons[0].fade(0, WHITE, 4, Color.WHITE)
	emit_sparks([Spark.BURST, Spark.RING], at)
	await wait(25)
	sound(SHINES)
	while mons[0].fading() or sparkling():
		await stepped
	fade(WHITE, 0, 6, 6)
	mons[0].fade(WHITE, 0, 4, Color.WHITE)
	while fading() or mons[0].fading():
		await stepped


func _change(stat: int, before: Dictionary, by: int) -> void: ## `ov59_0223B164`: the stars come, or go, one after the other.
	sound(GAINS if by > 0 else LOSES)
	for index: int in absi(by):
		if index > 0:
			await wait(NEXT_STAR)
		var place: int = int(before["stars"]) + (index + 1 if by > 0 else -index)
		var star: Gen4Sprite = _stars[stat][place]
		star.play(4 + int(before["than"]))
		_turn(star, by > 0)
	while _turning > 0:
		await stepped


func _turn(star: Gen4Sprite, comes: bool) -> void: ## `ov59_0223BFC8`
	_turning += 1
	star.visible = true
	for index: int in TURNS:
		var part: float = float(index) / TURNS
		star.scale = Vector2.ONE * (SMALL + part if comes else 1.0 + SMALL - part)
		star.tilt = int(TURN * index * (1 if comes else -1))
		await stepped
	star.scale = Vector2.ONE
	star.tilt = 0
	star.visible = comes
	_turning -= 1


func _open_box(text: String) -> void:
	if _box == null:
		_box = text_window(bottom, TALK_LAYER, BOX)
		_box.palette.put(Gen4Font.battle_colours(data))
		_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_box.fill(Gen4Font.PAPER)
	_printer = Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), text)
	_printer.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]


func _tell(entry: int) -> void:
	_open_box(_texts[entry])
	while not _printer.done:
		await stepped
		_printer.step(pad)
		if _printer.pressed:
			sound(SELECT)
