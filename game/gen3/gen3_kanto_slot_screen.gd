class_name Gen3KantoSlotScreen
extends Gen3CornerGame # Celadon's slot machines, slot_machine.c on FireRed and LeafGreen.

const SKY: int = 0x7FDE
const MAP_WIDTH: int = 32
const LINE_SIZES: Array[int] = [20, 22, 22, 22, 20] # `sLineStateTileIdxs`.
const LINE_COINS: Array[int] = [3, 2, 1, 2, 3]
const LIGHTS_BANK: int = 1
const PRESSED: int = 0xC0
const COMBOS_BANK: int = 7
const REEL_TOP: int = 0x2C # The line after `HBlankCB_SlotMachine`'s first.
const REEL_ROWS: int = 0x54
const ICONS: int = 5
const ICON_START := Vector2i(64, 28)
const ICON_STEP := Vector2i(40, 24)
const DIGITS: Array[Vector2i] = [Vector2i(81, 22), Vector2i(129, 22)] # The coins' and the payout's first.
const DIGIT_STEP: int = 7
const CLEFAIRY: Array[Vector2i] = [Vector2i(0, 120), Vector2i(208, 120)]
const DANCES: Array = [[[0, 4]], [[0, 24], [16, 24], [Gen3SpriteAnim.JUMP, 0]], [[32, 28], [48, 28], [Gen3SpriteAnim.JUMP, 0]], [[64, 12], [80, 12], [Gen3SpriteAnim.JUMP, 0]]]
const MESSAGE := Rect2i(5, 15, 20, 4)
const YES_NO := Vector2i(19, 9)
const HELP_STEP: int = 16
const HELP_WIDTH: int = 256
const COPY: int = 2 # Frames until a tilemap sent to VRAM is seen to have arrived.
const OPENED: int = 3 # And until a window that waits for its own answers.
const LIGHTS_WAIT: int = 9
const LOSS_WAIT: int = 60
const WIN_WAIT: int = 113
const COIN_WAIT: int = 8
const FAST_COIN_WAIT: int = 2

const NOT_YET: int = -1
const OVER: int = -2

enum Dance { STILL, BOUNCE, WIN, FAINT }

var reels: Gen3KantoReels
var _assets: Gen3Assets
var _reel: int = 0
var _win: int = 0
var _busy: int = 0
var _lit: int = 0 # The bet whose lines glow.
var _pressed: int = 0
var _shown := Vector2i.ZERO # The coins and the payout as the digits last read them.
var _message: String = ""
var _menu: Gen3SceneMenu
var _help: int = 0
var _glow: int = NOT_YET # Frames the winning lines have flashed.
var _dance: Gen3SpriteAnim = anim(DANCES)
var _line_cells: Array = []
var _button_cells: Array = []
var _light_cells: Array = []
var _sheet: PackedByteArray


func _init(game_data: GameData, event_data: Gen3EventData, options: Dictionary = {}) -> void: # Option: `machine`, the row of chances this one plays by.
	super(game_data, event_data, options)
	_assets = data.gen3_assets(&"slot_machine")
	reels = Gen3KantoReels.new(_assets, int(options.get("machine", 0)), events.random)
	var from: int = 0
	for size: int in LINE_SIZES:
		_line_cells.append(_halfwords("line_tiles", from, size))
		from += size
	for reel: int in Gen3KantoReels.REELS:
		_button_cells.append(_halfwords("button_tiles", reel * 4, 4))
	_light_cells = cells_in_bank(_assets.bytes("kanto_map"), LIGHTS_BANK)
	_sheet = _assets.bytes("kanto_tiles").duplicate()
	_sheet.resize(PRESSED * GbaTiles.TILE_BYTES)
	_sheet.append_array(_assets.bytes("pressed_tiles"))
	_show_amounts()
	_dance.animate()
	fade(-1, 16, 0)
	_to(&"_open")


func _step() -> void:
	_busy = maxi(_busy - 1, 0)
	if _glow >= 0:
		_glow += 1
	call(_step_now)
	reels.step()
	_dance.animate()


func _show_amounts() -> void: # `UpdateCoinsDisplay`.
	_shown = Vector2i(events.bag.coins, reels.payout)


func _open() -> void:
	if not fading():
		_to(&"_bet")


func _bet() -> void: # `MainTask_SlotsGameLoop`.
	if events.bag.coins == 0:
		_to(&"_run_out")
	elif hit(PokeButton.DOWN):
		_insert(1)
	elif hit(PokeButton.R):
		_insert(mini(3 - reels.bet, events.bag.coins))
	elif hit(PokeButton.A) and reels.bet != 0:
		_to(&"_spin")
	elif hit(PokeButton.B):
		_to(&"_ask")
	elif hit(PokeButton.RIGHT):
		_to(&"_show_help")


func _insert(coins: int) -> void:
	reels.bet += coins
	events.bag.remove_coins(coins)
	effect("bet")
	_show_amounts()
	_lit = reels.bet
	_busy = COPY
	_to(&"_after_bet")


func _after_bet() -> void:
	if _busy == 0:
		_to(&"_spin" if reels.bet == 3 or events.bag.coins == 0 else &"_bet")


func _spin() -> void:
	reels.start()
	_reel = 0
	_dance.start(Dance.BOUNCE)
	_to(&"_press")


func _press() -> void:
	if hit(PokeButton.A):
		effect("stop")
		reels.stop(_reel)
		_pressed = _reel + 1
		_busy = COPY
		_to(&"_stopping")


func _stopping() -> void:
	if reels.spinning[_reel] or _busy != 0:
		return
	_reel += 1
	if _reel < Gen3KantoReels.REELS:
		_to(&"_press")
		return
	_win = reels.score()
	reels.bet = 0
	if _win == Gen3KantoReels.Win.NONE:
		_to(&"_lose")
		return
	if _win == Gen3KantoReels.Win.SEVEN:
		events.increment_stat(STAT_SLOT_JACKPOTS)
	reels.bias = Gen3KantoReels.Win.NONE
	_to(&"_celebrate")


func _lose() -> void: # `MainTask_DarnNoPayout`.
	if _wait == 0:
		_dance.start(Dance.FAINT)
	elif _wait > LOSS_WAIT:
		_dance.start(Dance.STILL)
		_reset()
	_wait += 1


func _reset() -> void: # The lines and the buttons go dark for the next bet.
	_lit = 0
	_glow = NOT_YET
	_pressed = 0
	_busy = COPY
	_to(&"_resume")


func _resume() -> void:
	if _busy == 0:
		_to(&"_bet")


func _celebrate() -> void: # `MainTask_WinHandlePayout`.
	if _wait == 0:
		jingle("jackpot" if _win >= Gen3KantoReels.Win.ROCKET else "win")
		_show_amounts()
		_dance.start(Dance.WIN)
		_glow = 0
	elif _wait >= WIN_WAIT:
		_to(&"_pay")
		_wait = _coin_wait()
		return
	_wait += 1


func _coin_wait() -> int:
	return FAST_COIN_WAIT if PokeButton.A in held else COIN_WAIT


func _pay() -> void:
	if not ringing() and hit(PokeButton.START):
		events.bag.add_coins(reels.payout)
		reels.payout = 0
	else:
		_wait -= 1
		if _wait == 0:
			if not ringing():
				effect("coin")
			events.bag.add_coins(1)
			reels.payout -= 1
			_wait = _coin_wait()
	_show_amounts()
	if reels.payout == 0:
		_to(&"_paid")


func _paid() -> void:
	if ringing():
		return
	if _glow >= 0:
		_glow = OVER
		_busy = OPENED
	elif _busy == 1:
		_dance.start(Dance.STILL)
	elif _busy == 0:
		_reset()


func _run_out() -> void: # `MainTask_NoCoinsGameOver`.
	_say("no_coins")
	_to(&"_broke")


func _broke() -> void:
	if _busy == 0 and (hit(PokeButton.A) or hit(PokeButton.B) or PokeButton.DIRECTIONS.any(hit)):
		_to(&"_leave")


func _ask() -> void: # `MainTask_ConfirmExitGame`.
	_say("quit")
	_menu = Gen3SceneMenu.yes_no(self, YES_NO, {"frame": _frame_index})
	_to(&"_answer")


func _answer() -> void:
	var choice: int = _menu.step() if _busy == 0 else Gen3SceneMenu.NOTHING
	if choice == Gen3SceneMenu.NOTHING:
		return
	_menu = null
	if choice == 0:
		events.bag.add_coins(reels.bet)
		_show_amounts()
		_to(&"_leave")
		return
	_message = ""
	_busy = COPY
	_to(&"_resume")


func _leave() -> void: # `MainTask_ExitSlots`.
	fade(-1, 0, 16)
	_to(&"_close")


func _close() -> void:
	if not fading():
		finish()


func _show_help() -> void: # `SlotsTask_ShowHelp`.
	if _help == 0:
		play(SE_WIN_OPEN)
	_help += HELP_STEP
	if _help == HELP_WIDTH:
		_busy = OPENED
		_to(&"_read_help")


func _read_help() -> void:
	if _busy == 0 and hit(PokeButton.LEFT):
		play(SE_WIN_OPEN)
		_help -= HELP_STEP * 2
		_to(&"_hide_help")


func _hide_help() -> void: # `SlotsTask_HideHelp`.
	_help -= HELP_STEP
	if _help == 0:
		_busy = OPENED
		_to(&"_resume")


func _say(text: String) -> void:
	_message = text
	_busy = OPENED


func _machine() -> Image:
	return cached("machine", func() -> Image:
		return Gen3Canvas.tilemap(_sheet, _assets.bytes("kanto_map"), colors_of("kanto_palettes", _assets), Vector2i(30, 20), {"stride": MAP_WIDTH}))


func _cells(key: Variant, cells: Array, colors: PackedInt32Array) -> Image:
	return stamped(key, _sheet, cells, words_at(_assets.bytes("kanto_map"), cells), colors)


func _halfwords(name: String, from: int, count: int) -> Array:
	return range(from, from + count).map(func(index: int) -> int: return _assets.bytes(name).decode_u16(index * 2))


func _draw_lines(canvas: Gen3Canvas) -> void: # `SetLineStatesByBet`, and `Task_FlashWinningLine` over it.
	var level: int = Gen3ObjectEvents.SINE[maxi(_glow, 0) * 8 & 0x7F] >> 5
	for line: int in LINE_SIZES.size():
		if _glow >= 0 and reels.won[line]:
			canvas.draw(_cells(["line", line, level], _line_cells[line], _flash(level)), Vector2i.ZERO)
		elif _lit >= LINE_COINS[line] and not (_glow == OVER and reels.won[line]):
			canvas.draw(_cells(["line", line], _line_cells[line], colors_of("line_palette", _assets)), Vector2i.ZERO)


func _flash(level: int) -> PackedInt32Array:
	var plain_colors: PackedByteArray = _assets.bytes("line_palette")
	var out: PackedByteArray = blended(plain_colors, level, BLACK)
	for index: int in [2, 4]:
		out.encode_u16(index * 2, plain_colors.decode_u16(index * 2))
	return Gen3Canvas.colors(out)


func _draw_lights(canvas: Gen3Canvas) -> void:
	if _glow > 0:
		var row: int = Gen3ObjectEvents.SINE[(_glow - 1) / LIGHTS_WAIT * 32 & 0x7F] >> 7
		canvas.draw(_cells(["lights", row], _light_cells, colors_of("light_palettes", _assets).slice(row * 16, row * 16 + 16)), Vector2i.ZERO)


func _shade(line: int) -> int: # `sReelIconBldY`, by the screen's line.
	var row: int = line - REEL_TOP
	return _assets.bytes("shade")[row] if row >= 0 and row < REEL_ROWS else 0


func _sprite(name: String, tile: int, palette: PackedByteArray, top: int, squeezed: bool = false) -> Image: # A 32x32 sprite under the reels' darkness and, for an icon, their curve.
	return cached([name, tile, top], func() -> Image:
		var dots: PackedByteArray = GbaTiles.decode(_assets.bytes(name), 4, 4, tile * GbaTiles.TILE_BYTES)
		var pixels := PackedInt32Array()
		pixels.resize(32 * 32)
		for y: int in 32:
			var row: int = top + y - REEL_TOP
			var scale: int = _assets.bytes("squeeze").decode_u16(row * 2) if squeezed and row >= 0 and row < REEL_ROWS else 0x100
			var colors: PackedInt32Array = Gen3Canvas.colors(blended(palette, _shade(top + y), BLACK))
			for x: int in 32:
				var from: int = 16 + (scale * (x - 16) >> 8)
				if from >= 0 and from < 32:
					pixels[y * 32 + x] = colors[dots[y * 32 + from]]
		return Image.create_from_data(32, 32, false, Image.FORMAT_RGBA8, pixels.to_byte_array()))


func _backdrop() -> Image:
	return cached("backdrop", func() -> Image:
		var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(SKY))
		for line: int in range(REEL_TOP, REEL_TOP + REEL_ROWS):
			canvas.fill(Rect2i(0, line, Gen3Canvas.SIZE.x, 1), Gen3FieldVram.rgba(Gen3Palette.blend_color(SKY, _shade(line), BLACK)))
		return canvas.image)


func _draw_reels(canvas: Gen3Canvas) -> void:
	for reel: int in Gen3KantoReels.REELS:
		for row: int in ICONS:
			var icon: int = reels.icon(reel, reels.positions[reel] + row)
			var bank: int = _assets.bytes("icon_tags").decode_u16(icon * 2) * 32
			var at: Vector2i = ICON_START + ICON_STEP * Vector2i(reel, row) + Vector2i(0, reels.slips[reel] * 8)
			canvas.draw(_sprite("icons", icon * 16, _assets.bytes("icon_palettes").slice(bank, bank + 32), at.y, true), at)


func _draw_digits(canvas: Gen3Canvas) -> void:
	for amount: int in 2:
		var text: String = "%04d" % _shown[amount]
		for index: int in text.length():
			var digit: int = int(text[index])
			canvas.draw(cached(["digit", digit], func() -> Image:
				return Gen3Canvas.tiles(_assets.bytes("digits"), colors_of("digits_palette", _assets), 1, digit * 2, 2)), DIGITS[amount] + Vector2i(index * DIGIT_STEP, 0))


func _draw_clefairy(canvas: Gen3Canvas) -> void:
	var pose: Image = _sprite("clefairy", _dance.image, _assets.bytes("clefairy_palette"), CLEFAIRY[0].y)
	canvas.draw(pose, CLEFAIRY[0])
	canvas.draw(cached(["flipped", _dance.image], func() -> Image: return Gen3Canvas.flipped(pose)), CLEFAIRY[1])


func _controls() -> Image: # The window along the top.
	return cached("controls", func() -> Image:
		var colors: PackedInt32Array = Gen3Canvas.colors(shared.bytes("window_palettes").slice(0x40, 0x60))
		var words := Gen3Canvas.new(Gen3Canvas.CLEAR)
		var width: int = write(words.image, Vector2i.ZERO, _assets.bytes("controls"), colors, [1, 2], {"style": Gen3Font.SMALL})
		var canvas := Gen3Canvas.new(colors[15], Vector2i(Gen3Canvas.SIZE.x, 16))
		canvas.draw(words.image, Vector2i(BAR_END - width, 0))
		return canvas.image)


func _combos() -> Image:
	return cached("combos", func() -> Image:
		return Gen3Canvas.tilemap(_assets.bytes("combos_tiles"), _assets.bytes("combos_map"), colors_of("combos_palettes", _assets), Vector2i(MAP_WIDTH, 20), {"bank": COMBOS_BANK}))


func _message_box() -> Image:
	return cached(["message", _message], func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		var colors: PackedInt32Array = Gen3Canvas.colors(shared.bytes("window_palettes").slice(0x60, 0x80))
		canvas.frame(window_frame(), MESSAGE, colors[1])
		write(canvas.image, MESSAGE.position * 8 + Vector2i(1, 2), _assets.bytes(_message), colors, [2, 3])
		return canvas.image)


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(_backdrop(), Vector2i.ZERO)
	_draw_reels(canvas)
	canvas.draw(_machine(), Vector2i.ZERO)
	_draw_lights(canvas)
	_draw_lines(canvas)
	for reel: int in _pressed:
		canvas.draw(stamped(["button", reel], _sheet, _button_cells[reel], range(PRESSED, PRESSED + 4), colors_of("kanto_palettes", _assets)), Vector2i.ZERO)
	_draw_digits(canvas)
	_draw_clefairy(canvas)
	if _help > 0:
		var left: int = 1 if _help == HELP_WIDTH else 0
		canvas.draw(_combos(), Vector2i(left, 0), Rect2i(HELP_WIDTH - _help + left, 0, _help - left, 160))
	canvas.draw(_controls(), Vector2i.ZERO)
	if _message != "":
		canvas.draw(_message_box(), Vector2i.ZERO)
	if _menu != null:
		_menu.draw(canvas)
	return shaded(canvas)
