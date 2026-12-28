class_name Gen5PokedexRowsPage
extends Gen5PokedexScreen
## What the Pokédex's lists of Pokémon and of habitats share: rows over both screens, the button of each list and the lower bar.

const BANK: Array[int] = [276, 478]
enum Line { REGIONAL, NATIONAL, SEEN, OBTAINED, RESULTS, UNKNOWN = 7, TO_NATIONAL = 9, TO_REGIONAL, TO_HABITATS }
const ROWS: int = 7
const HEADING := Rect2i(1, 0, 17, 3)
const HEADING_ROW: int = 4
const INK := Vector2i(14, 15)
const BUTTON_INK := Vector2i(15, 2)
const ACROSS := Vector2i(128, 232)
const RAIL := Rect2i(232, 8, 24, 152)
const GLOW: int = 1
enum Look {
	START, SELECT, KNOB, RAIL, START_PUSHED, SELECT_PUSHED, FRAME, CAUGHT, SEEN, WAITING = 11, BUTTON = 13, BUTTON_ON, PLACE, AROUND = 32, PLACE_PUSHED = 40,
	BUTTON_PUSHED = 42,
}
enum To { REGIONAL, NATIONAL, HABITATS }
const BUTTON_AT: Array[Vector2i] = [Vector2i(32, 110), Vector2i(32, 133), Vector2i(32, 156)]
const BUTTON_TEXT: Array[Rect2i] = [Rect2i(0, 12, 7, 3), Rect2i(0, 15, 7, 3), Rect2i(0, 18, 7, 3)]
const BUTTON_AREAS: Array[Rect2i] = [Rect2i(0, 98, 65, 24), Rect2i(0, 122, 65, 24), Rect2i(0, 146, 65, 23)]
const FLASH: int = 5 ## Vertical blanks that the chosen row is lit and not.
const FLASHES: int = 5
const ARROWS: Array[Gen5TouchBar.Round] = [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]
const ARROW_AREAS: Array[Rect2i] = [Rect2i(136, 168, 24, 24), Rect2i(160, 168, 24, 24)]

var list: Gen5FrameList
var _knob: Gen4Sprite
var _select: Gen4Sprite
var _buttons: Dictionary[To, Gen4Sprite] = {}
var _glow: Gen5Blink ## Of the frame around what is chosen.


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	texts = data.gen4_text(BANK[int(later)])


func _open_bottom(map: int, rows: int) -> void: ## [param rows] of colours.
	bottom.colours.load(files, ARCHIVE, member(49), 0, rows)
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW)
	put(bottom, BACK, 58, map)
	Gen5Common.load_bar(bottom, data, BAR, BAR_ROW)
	bottom.sprite_colours.load(files, ARCHIVE, member(53))
	_glow = blink(bottom.sprite_colours, 53, Vector2i(GLOW, GLOW + 1), GLOW)


func _open_bar(arrow: int, check: Vector2i) -> void: ## [param arrow] is where the first is; [param check] zero for none.
	var round_ones: Dictionary = {
		Gen5TouchBar.Round.RETURN: Vector2i(232, 168), Gen5TouchBar.Round.CLOSE: Vector2i(208, 168),
		Gen5TouchBar.Round.LEFT: Vector2i(arrow, 168), Gen5TouchBar.Round.RIGHT: Vector2i(arrow + 24, 168),
	}
	if check != Vector2i.ZERO:
		round_ones[Gen5TouchBar.Round.CHECK] = check
	bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, round_ones, 1)
	bar.apart = ARROWS
	if check != Vector2i.ZERO:
		bar.cover(Gen5TouchBar.Round.CHECK, Rect2i(184, 168, 24, 24))
		bar.checked = Gen5Shortcuts.has(state, Gen5Shortcuts.Kind.POKEDEX)


func _open_select(at: Vector2i) -> void:
	_select = _object(Look.SELECT, at, 0)
	_riders.append(_select)


func _object(look: int, at: Vector2i, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(cells(57, 63, 73), look, at, 1, order)
	out.speed = Gen4Sprite.SPEED
	return out


func _open_buttons() -> void: ## Without the National Pokédex, Unova's is where that one's would be.
	var places: Dictionary[To, int] = {To.REGIONAL: 1, To.HABITATS: 2}
	if state.has_national_dex():
		places = {To.REGIONAL: 0, To.NATIONAL: 1, To.HABITATS: 2}
	for to: To in places:
		_buttons[to] = _object(Look.BUTTON_ON if to == _here() else Look.BUTTON, BUTTON_AT[places[to]], 10)
		var words: Gen4Window = window(bottom, WINDOWS, BUTTON_TEXT[places[to]], BUTTON_INK)
		words.write(font, texts[[Line.TO_REGIONAL, Line.TO_NATIONAL, Line.TO_HABITATS][to]], 2, 7 - places[to])


func _open_rows(count: int, item: int, own: Dictionary) -> void: ## [param own] is what else [Gen5FrameList] asks for.
	if count > ROWS:
		_object(Look.RAIL, Vector2i(252, 84), 10)
		_knob = _object(Look.KNOB, Vector2i(252, 12), 0)
	list = Gen5FrameList.new(self, own.merged({
		"count": count, "visible": ROWS, "height": 3, "plane": MIDDLE, "across": ACROSS, "bar": RAIL,
		"up": ARROW_AREAS[0], "down": ARROW_AREAS[1], "upper": share_at, "draw": _draw_row, "moved": _show, "riders": _ride,
	}))
	list.by_pen = by_pen
	list.open(item)
	_show_arrows()


func _draw_row(_number: int, _row: Gen4Window) -> void:
	pass


func _show(_number: int) -> void: ## What the cursor is on now.
	pass


func _ride(_number: int, _above: bool) -> Array[Gen4Sprite]: ## The sprites of a row.
	return []


func _show_arrows() -> void:
	bar.enable(ARROWS[0], list.item() > 0)
	bar.enable(ARROWS[1], list.item() < int(list.how.count) - 1)
	if _knob != null:
		_knob.position.y = list.knob(int(_knob.position.y))


func _live() -> void:
	await slide_in()
	while not finished:
		await clock.steps(1)
		await _heed()


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	_glow.step()


func _heed() -> void:
	var done: Gen5TouchBar.Round = Gen5TouchBar.Round.NONE
	if not bar.pushing():
		var told: Gen5FrameList.Told = list.step(pad)
		by_pen = list.by_pen
		_show_arrows()
		match told:
			Gen5FrameList.Told.PAGED_UP, Gen5FrameList.Told.PAGED_DOWN, Gen5FrameList.Told.TOP, Gen5FrameList.Told.BOTTOM:
				await _turn(ARROWS[int(told in [Gen5FrameList.Told.PAGED_DOWN, Gen5FrameList.Told.BOTTOM])])
				return
			Gen5FrameList.Told.CHOSEN:
				await _choose(list.item())
				return
		if not list.idle:
			return
		if await _touched():
			return
	done = bar.step(pad)
	if bar.heard != &"":
		sound(bar.heard)
		by_pen = bar.by_pen
		list.show_cursor(not by_pen)
	match done:
		Gen5TouchBar.Round.CHECK:
			Gen5Shortcuts.put(state, Gen5Shortcuts.Kind.POKEDEX, bar.checked)
		Gen5TouchBar.Round.RETURN:
			await _leave(&"back")
		Gen5TouchBar.Round.CLOSE:
			await _leave(&"closed")


func _turn(arrow: Gen5TouchBar.Round) -> void:
	bar.enable(arrow, true)
	bar.flash(arrow)
	while bar.flashing() or list.moving():
		await clock.steps(1)
		pad.hush()
		list.step(pad)
		bar.step(pad)
	_show_arrows()


func _touched() -> bool: ## The page's own buttons; whether one was pressed.
	if _select != null and (pad.hit(PokeButton.SELECT) or pad.touched_in(_area_of(_select))):
		return await _push(_select, Look.SELECT_PUSHED, _go_to(_next()))
	for to: To in _buttons:
		if pad.touched_in(BUTTON_AREAS[BUTTON_AT.find(Vector2i(_buttons[to].position))]) and to != _here():
			return await _push(_buttons[to], Look.BUTTON_PUSHED, _go_to(to))
	return false


static func _area_of(button: Gen4Sprite) -> Rect2i:
	return Rect2i(int(button.position.x) - 32, 168, 64, 24)


func _here() -> To:
	return int(dex.mode()) as To


func _next() -> To: ## After this one.
	return To.REGIONAL


func _go_to(to: To) -> StringName:
	dex.set_mode(to as int)
	for other: To in _buttons:
		_buttons[other].play(Look.BUTTON_ON if other == to else Look.BUTTON)
	return &"habitats" if to == To.HABITATS else &"list"


func _push(button: Gen4Sprite, look: Look, to: StringName) -> bool:
	sound(DECIDED)
	button.play(look, true)
	while not button.finished():
		await clock.steps(1)
	await _leave(to)
	return true


func _pick(row: int) -> bool: ## A row that the pen chose by something of its own.
	list.set_cursor(row)
	return await _choose(list.item(), true)


func _choose(_number: int, _with_pen: bool = false) -> bool: ## Whether there is anything to see.
	return false


func _enter(to: StringName, with_pen: bool, last: int) -> void: ## [param last] of the flashes is the one that stays.
	if with_pen:
		by_pen = true
		list.show_cursor(false)
	sound(DECIDED)
	clock.play(FLASH * FLASHES, func(tick: int) -> void: list.light(mini((tick - 1) / FLASH, last) % 2 == 1))
	await clock.settled()
	await _leave(to)


func _keep() -> void: ## Where to begin the next time.
	pass


func _leave(to: StringName) -> void:
	_keep()
	await slide_out()
	finish({"to": to})
