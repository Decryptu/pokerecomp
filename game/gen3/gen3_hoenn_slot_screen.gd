class_name Gen3HoennSlotScreen
extends Gen3CornerGame # Mauville's slot machines, slot_machine.c on Ruby, Sapphire and Emerald.

const MAP_WIDTH: int = 32
const LIGHTS_BANK: int = 1
const LINES_BANK: int = 4
const LINE_COLORS: Array[int] = [10, 11, 12, 14, 13] # `sMatchLinePalOffsets`, by [constant Gen3HoennReels.LINES].
const REEL_CELLS := Rect2i(3, 1, 16, 16) # `sSubsprites_ReelBackground`.
const SYMBOL_START := Vector2i(48, 28)
const SYMBOL_STEP := Vector2i(40, 24)
const SYMBOLS: int = 5
const OVERLAY := Rect2i(4, 5, 14, 9)
const OVERLAY_WIDTH: int = 4
const OVERLAY_ROWS: Array = [[0, 0x2051], [8, 0x2851], [1, 0x2061], [7, 0x2861]]
const OVERLAY_EDGE: Array[int] = [0x20BE, 0x20BF, 0x20BF, 0x20BF, 0x20BF, 0x20BF, 0x28BE]
const DIGITS: Array[Vector2i] = [Vector2i(199, 15), Vector2i(231, 15)] # The coins' and the payout's last.
const DIGIT_STEP: int = 7
const MISC_BANK: int = 4
const BUTTON_CELL: int = 15 * MAP_WIDTH + 5
const BUTTON_STEP: int = 5
const BUTTON_WORDS: Array = [0x62, 0x63, 0x72, 0x73]
const BUTTON_FRAMES: int = 12
const YES_NO := Vector2i(22, 8)
const HELP_AT: Dictionary = {&"ruby": Vector2i(10, 32), &"emerald": Vector2i(10, 29)}
const SPIN_UP: int = 30
const LOSS_WAIT: int = 64
const COIN_WAIT: int = 8
const FAST_COIN_WAIT: int = 4
const FLASHES: int = 4
const LIGHT_FRAMES: int = 4

enum Pay { NONE, WAIT, GIVE, STOP }

var reels: Gen3HoennReels
var display: Gen3SlotDisplay
var meter: Gen3PowerMeter
var reel_time: Gen3ReelTime
var _assets: Gen3Assets
var _reel: int = 0
var _menu: Gen3SceneMenu
var _box: Gen3SceneBox
var _lit: int = 0
var _presses: Array[int] = [0, 0, 0]
var _pay: int = Pay.NONE
var _pay_wait: int = 0
var _flash: Dictionary = {} # The winning lines' `SpriteCB_FlashMatchingLines`; they beat as one.
var _lights: Dictionary = {}
var _info: bool = false


func _init(game_data: GameData, event_data: Gen3EventData, options: Dictionary = {}) -> void: # Option: `machine`, the column of chances this one plays by.
	super(game_data, event_data, options)
	_assets = data.gen3_assets(&"slot_machine")
	reels = Gen3HoennReels.new(_assets, int(options.get("machine", 0)), events.random)
	display = Gen3SlotDisplay.new(self, _assets, reels)
	meter = Gen3PowerMeter.new(self, _assets)
	_box = Gen3SceneBox.dialogue(self)
	_box.visible = false
	fade(0, 16, 0)
	_to(&"_open")


func _step() -> void:
	while bool(call(_step_now)):
		pass
	reels.step()
	_step_payout()
	for reel: int in _presses.size():
		_presses[reel] = maxi(_presses[reel] - 1, 0)
	_step_lights()
	if reel_time != null:
		reel_time.step()
	meter.step()
	_step_flash()
	display.step()
	if reel_time != null:
		reel_time.animate()
		if reel_time.done:
			reel_time = null
	meter.animate()


func _open() -> bool:
	if not fading():
		_to(&"_ready")
	return false


func _ready() -> bool: # `SlotTask_ReadyNewSpin`.
	reels.ready()
	_reel = 0
	if events.bag.coins <= 0:
		_to(&"_run_out")
	elif reels.spins_left > 0:
		display.open(Gen3SlotDisplay.Scene.REEL_TIME)
		_to(&"_announce")
		return false
	else:
		_to(&"_invite")
	return true


func _announce() -> bool: # `SlotTask_ReadyNewReelTimeSpin`.
	if not display.busy():
		_to(&"_invite")
	return false


func _invite() -> bool:
	display.open(Gen3SlotDisplay.Scene.INSERT)
	_to(&"_warn_full" if events.bag.coins >= Gen3Bag.MAX_COINS else &"_bet")
	return true


func _bet() -> bool: # `SlotTask_HandleBetInput`.
	if hit(PokeButton.SELECT):
		_to(&"_show_info")
	elif hit(PokeButton.R):
		if events.bag.coins + reels.bet >= 3:
			_insert(3 - reels.bet)
			_to(&"_start")
		else:
			_to(&"_warn_few")
	else:
		if hit(PokeButton.DOWN) and events.bag.coins > 0:
			_insert(1)
		if reels.bet >= 3 or (reels.bet > 0 and hit(PokeButton.A)):
			_to(&"_start")
		if hit(PokeButton.B):
			_to(&"_ask")
	return false


func _insert(coins: int) -> void:
	effect("bet")
	reels.bet += coins
	events.bag.remove_coins(coins)
	_lit = reels.bet


func _start() -> bool: # `SlotTask_StartSpin`.
	reels.start()
	count_use("slots")
	display.close()
	if reels.bias & Gen3HoennReels.REEL_TIME_BIAS != 0:
		reel_time = Gen3ReelTime.new(self, _assets, reels, display, meter)
		_to(&"_reel_time")
	else:
		display.open(Gen3SlotDisplay.Scene.STOP)
		_to(&"_spin_up")
	return false


func _reel_time() -> bool: # `SlotTask_StartReelTimeSpin`.
	if reel_time == null:
		display.open(Gen3SlotDisplay.Scene.STOP)
		reels.bias &= ~Gen3HoennReels.REEL_TIME_BIAS
		_to(&"_spin_up")
	return false


func _spin_up() -> bool:
	_wait += 1
	if _wait >= SPIN_UP:
		reels.hold_bias()
		_to(&"_press")
	return false


func _press() -> bool:
	if hit(PokeButton.A):
		effect("stop")
		reels.stop(_reel)
		_presses[_reel] = BUTTON_FRAMES + 1
		_to(&"_stopping")
	return false


func _stopping() -> bool:
	if reels.moving(_reel):
		return false
	_reel += 1
	_to(&"_press" if _reel < Gen3HoennReels.REELS else &"_check")
	return true


func _check() -> bool: # `SlotTask_CheckMatches`.
	var power: int = reels.power
	reels.check()
	if reels.matches == 0:
		display.open(Gen3SlotDisplay.Scene.LOSE)
		_to(&"_lose")
		return false
	_pay = Pay.WAIT
	_pay_wait = 0
	_flash = {"left": FLASHES, "wait": 0, "level": 0, "by": 2, "home": false}
	_lights = {"wait": 0, "row": 0, "by": 1}
	_step_lights()
	var sevens: bool = reels.has([Gen3HoennReels.Match.RED, Gen3HoennReels.Match.BLUE])
	var mixed: bool = reels.has([Gen3HoennReels.Match.MIXED])
	jingle("jackpot" if sevens or mixed else "win")
	display.open(Gen3SlotDisplay.Scene.BIG if sevens else Gen3SlotDisplay.Scene.REGULAR if mixed else Gen3SlotDisplay.Scene.WIN)
	if reels.power > power:
		meter.add()
	_to(&"_paying")
	return false


func _paying() -> bool:
	if _pay == Pay.NONE:
		_to(&"_paid")
	return false


func _paid() -> bool: # `SlotTask_EndPayout`.
	if int(_lights["row"]) != 0:
		return false
	_lights = {}
	if reels.has([Gen3HoennReels.Match.RED, Gen3HoennReels.Match.BLUE]):
		events.increment_stat(STAT_SLOT_JACKPOTS)
	if reels.has([Gen3HoennReels.Match.REPLAY]) and reels.spins_left > 0:
		display.open(Gen3SlotDisplay.Scene.REEL_TIME)
		_to(&"_replay")
	elif reels.has([Gen3HoennReels.Match.POWER]):
		_to(&"_charge")
	else:
		_go_on()
	return false


func _charge() -> bool: # `SlotTask_MatchedPower`.
	if not meter.busy():
		_go_on()
	return false


func _replay() -> bool: # `SlotTask_WaitReelTimeAnim`.
	if not display.busy():
		_go_on()
	return false


func _go_on() -> void: # A replay keeps its bet and spins again.
	_reel = 0
	_to(&"_start" if reels.has([Gen3HoennReels.Match.REPLAY]) else &"_reset")


func _lose() -> bool:
	_wait += 1
	if _wait > LOSS_WAIT:
		_to(&"_reset")
	return false


func _reset() -> bool:
	_lit = 0
	_to(&"_ready")
	return false


func _say(text: String, step: StringName) -> bool:
	_box.start(_assets.bytes(text), 0)
	_box.frame(false, false)
	_to(step)
	return false


func _hush(step: StringName) -> void:
	_box.visible = false
	_to(step)


func _warn_few() -> bool:
	return _say("few_coins", &"_heard")


func _warn_full() -> bool:
	return _say("most_coins", &"_heard")


func _run_out() -> bool:
	return _say("no_coins", &"_broke")


func _heard() -> bool:
	if hit(PokeButton.A) or hit(PokeButton.B):
		_hush(&"_bet")
	return false


func _broke() -> bool:
	if hit(PokeButton.A) or hit(PokeButton.B):
		_hush(&"_leave")
	return false


func _ask() -> bool:
	_menu = Gen3SceneMenu.yes_no(self, YES_NO, {"frame": _frame_index})
	return _say("quit", &"_answer")


func _answer() -> bool:
	var choice: int = _menu.step()
	if choice == Gen3SceneMenu.NOTHING:
		return false
	_menu = null
	if choice == 0:
		_lit = 0
		events.bag.add_coins(reels.bet)
	_hush(&"_leave" if choice == 0 else &"_bet")
	return false


func _leave() -> bool:
	fade(0, 0, 16)
	_to(&"_close")
	return false


func _close() -> bool:
	if not fading():
		finish()
	return false


func _show_info() -> bool: # `Task_InfoBox`.
	fade(0, 0, 16)
	_to(&"_open_info")
	return false


func _open_info() -> bool:
	if not fading():
		display.close()
		_info = true
		fade(0, 16, 0)
		_to(&"_read_info")
	return false


func _read_info() -> bool:
	if not fading() and (hit(PokeButton.B) or hit(PokeButton.SELECT)):
		fade(0, 0, 16)
		_to(&"_close_info")
	return false


func _close_info() -> bool:
	if not fading():
		_info = false
		display.open(Gen3SlotDisplay.Scene.INSERT)
		fade(0, 16, 0)
		_to(&"_return_to_machine")
	return false


func _return_to_machine() -> bool:
	if not fading():
		_to(&"_bet")
	return false


func _step_payout() -> void: # `Task_Payout`.
	match _pay:
		Pay.WAIT:
			if int(_flash["left"]) == 0:
				_pay = Pay.GIVE if reels.payout > 0 else Pay.STOP
				if _pay == Pay.STOP:
					_stop_flash()
		Pay.GIVE:
			_give()
		Pay.STOP:
			_stop_flash()


func _give() -> void:
	_pay_wait -= 1
	if _pay_wait < 0:
		if not ringing():
			effect("coin")
		reels.payout -= 1
		events.bag.add_coins(1)
		_pay_wait = FAST_COIN_WAIT if PokeButton.A in held else COIN_WAIT
	if not ringing() and hit(PokeButton.START):
		effect("coin")
		events.bag.add_coins(reels.payout)
		reels.payout = 0
	if reels.payout == 0:
		_pay = Pay.STOP


func _stop_flash() -> void: # `TryStopMatchLinesFlashing`.
	if _flash["home"]:
		_flash = {}
		_pay = Pay.NONE


func _step_flash() -> void: # `SpriteCB_FlashMatchingLines`.
	if _flash.is_empty():
		return
	_flash["wait"] -= 1
	if int(_flash["wait"]) >= 0:
		return
	_flash["level"] += _flash["by"]
	_flash["home"] = int(_flash["level"]) <= 0
	if _flash["home"] or int(_flash["level"]) >= (8 if int(_flash["left"]) > 0 else 4):
		_flash["by"] = -int(_flash["by"])
	if _flash["home"]:
		_flash["left"] = maxi(int(_flash["left"]) - 1, 0)
	_flash["wait"] = 2 if int(_flash["left"]) > 0 else 1


func _step_lights() -> void: # `Task_FlashSlotMachineLights`.
	if _lights.is_empty():
		return
	_lights["wait"] -= 1
	if int(_lights["wait"]) < 0:
		_lights["wait"] = LIGHT_FRAMES
		_lights["row"] += _lights["by"]
		if int(_lights["row"]) in [0, 2]:
			_lights["by"] = -int(_lights["by"])


func _map() -> PackedByteArray:
	return _assets.bytes("info_map" if _info else "map")


func _menu_image() -> Image:
	return cached(["menu", _info], func() -> Image:
		return Gen3Canvas.tilemap(_assets.bytes("tiles"), _map(), colors_of("palettes", _assets), Vector2i(30, 20), {"stride": MAP_WIDTH}))


func _lights_image() -> Image:
	var row: int = int(_lights["row"])
	return cached(["lights", row, _info], func() -> Image:
		var cells: Array = cells_in_bank(_map(), LIGHTS_BANK)
		return stamped(["lit", row, _info], _assets.bytes("tiles"), cells, words_at(_map(), cells), colors_of("flash_palettes", _assets).slice(row * 16, row * 16 + 16)))


func _line_image(line: int, level: int) -> Image: # Only the pixels of [param line]'s own colour.
	return cached(["line", line, level, _info], func() -> Image:
		var lit: PackedByteArray = _assets.bytes("lit_colors").slice(line * 2, line * 2 + 2)
		var colors := PackedInt32Array()
		colors.resize(16)
		colors[LINE_COLORS[line]] = Gen3FieldVram.rgba(blended(lit, level, BLACK).decode_u16(0))
		var cells: Array = cells_in_bank(_map(), LINES_BANK)
		return stamped(["glow", line, level, _info], _assets.bytes("tiles"), cells, words_at(_map(), cells), colors))


func _draw_menu(canvas: Gen3Canvas) -> void: # BG2, and the colours that change on it.
	canvas.draw(_menu_image(), Vector2i.ZERO)
	if not _lights.is_empty():
		canvas.draw(_lights_image(), Vector2i.ZERO)
	for line: int in Gen3HoennReels.LINES.size():
		var flashing: bool = not _flash.is_empty() and reels.lines >> line & 1 != 0
		if flashing or _lit >= int(Gen3HoennReels.LINES[line][3]):
			canvas.draw(_line_image(line, maxi(int(_flash["level"]), 0) if flashing else 0), Vector2i.ZERO)
	if _info:
		return
	for reel: int in _presses.size():
		if _presses[reel] > 0:
			var corner: int = BUTTON_CELL + reel * BUTTON_STEP
			var cells: Array = [corner, corner + 1, corner + MAP_WIDTH, corner + MAP_WIDTH + 1]
			canvas.draw(stamped(["button", reel], _assets.bytes("tiles"), cells, BUTTON_WORDS, colors_of("palettes", _assets)), Vector2i.ZERO)
	meter.draw(canvas)


func _draw_reels(canvas: Gen3Canvas) -> void:
	canvas.draw(cached("paper", func() -> Image:
		var map := PackedByteArray()
		map.resize(REEL_CELLS.get_area() * 2)
		return Gen3Canvas.tilemap(_assets.bytes("reel_paper"), map, colors_of("sprite_palettes", _assets), REEL_CELLS.size)), REEL_CELLS.position * 8)
	for reel: int in Gen3HoennReels.REELS:
		for index: int in SYMBOLS:
			var down: int = (reels.offsets[reel] + index * SYMBOL_STEP.y) % (SYMBOLS * SYMBOL_STEP.y)
			var symbol: int = reels.symbol_at(reel, down / SYMBOL_STEP.y)
			var at := Vector2i(SYMBOL_START.x + reel * SYMBOL_STEP.x, SYMBOL_START.y + down + reels.shocks[reel])
			centered(canvas, cached(["symbol", symbol], func() -> Image:
				return Gen3Canvas.tiles(_assets.bytes("symbols"), colors_of("sprite_palettes", _assets), 4, symbol * 16, 16)), at)


func _overlay() -> Image: # The reels' shade: `BLDALPHA_BLEND(9, 8)`, as an even mix of a colour nine eighths as strong.
	return cached("overlay", func() -> Image:
		var words := PackedByteArray()
		words.resize(OVERLAY.get_area() * 2)
		for reel: int in Gen3HoennReels.REELS:
			for row: Array in OVERLAY_ROWS:
				for x: int in OVERLAY_WIDTH:
					words.encode_u16((int(row[0]) * OVERLAY.size.x + reel * BUTTON_STEP + x) * 2, row[1])
			for y: int in OVERLAY_EDGE.size():
				words.encode_u16(((y + 1) * OVERLAY.size.x + reel * BUTTON_STEP) * 2, OVERLAY_EDGE[y])
		var out: Image = Gen3Canvas.tilemap(_assets.bytes("tiles"), words, colors_of("palettes", _assets), OVERLAY.size)
		var pixels: PackedByteArray = out.get_data()
		for at: int in range(0, pixels.size(), 4):
			if pixels[at + 3] != 0:
				for channel: int in 3:
					pixels[at + channel] = mini(pixels[at + channel] * 9 / 8, 255)
				pixels[at + 3] = 128
		return Image.create_from_data(out.get_width(), out.get_height(), false, Image.FORMAT_RGBA8, pixels))


func _draw_digits(canvas: Gen3Canvas) -> void:
	for amount: int in 2:
		var left: int = reels.payout if amount == 1 else events.bag.coins
		for place: int in 4:
			var digit: int = left % 10
			left /= 10
			canvas.draw(cached(["digit", digit], func() -> Image:
				return Gen3Canvas.tiles(_assets.bytes("numbers"), colors_of("sprite_palettes", _assets).slice(MISC_BANK * 16, MISC_BANK * 16 + 16), 1, digit * 2, 2)), DIGITS[amount] - Vector2i(place * DIGIT_STEP, 0))


func _help() -> Image:
	return cached("help", func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		var colors: PackedInt32Array = Gen3Canvas.colors(PackedByteArray([0, 0, 0xFF, 0x7F, 0, 0]))
		write(canvas.image, HELP_AT[engine], _assets.bytes("help"), colors, [1, 2])
		return canvas.image)


func picture() -> Image:
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(_assets.bytes("palettes").decode_u16(0)))
	display.draw(canvas)
	_draw_reels(canvas)
	if not _info:
		canvas.draw(_overlay(), OVERLAY.position * 8)
	_draw_menu(canvas)
	_draw_digits(canvas)
	meter.draw_spark(canvas)
	if reel_time != null:
		reel_time.draw(canvas)
	if _info:
		canvas.draw(_help(), Vector2i.ZERO)
	_box.draw(canvas)
	if _menu != null:
		_menu.draw(canvas)
	return shaded(canvas)
