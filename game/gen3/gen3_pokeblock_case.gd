class_name Gen3PokeblockCase
extends Gen3MenuScreen # The Pokéblock case, `pokeblock.c`. Option `mode` is `field`, whose blocks go to the party from here, `feeder` or `battle`, which answer `{slot, name, block, flavors}` with the block already gone from the case; else it answers `{}`.

const ITEM: int = 273 # `ITEM_POKEBLOCK_CASE`.
const ROWS: int = 9 # `MAX_MENU_ITEMS`.
const LIST := Rect2i(15, 1, 14, 18) # In cells, as the title and the feel.
const TITLE := Rect2i(2, 1, 9, 2)
const FEEL := Rect2i(11, 17, 2, 2)
const FLAVORS: Array[String] = ["spicy", "dry", "sweet", "bitter", "sour"]
const DEVICE := Vector2i(24, 32) # The 64x64 sprite's corner.
const ROW_TILE: int = 5 # The list's own tile, in palettes 0, 1 under the cursor and 2 for a block that is being moved.
const FLAVOR_TILE: int = 0x17
const EMPTY_TILE: int = 0xF
const PLAIN: int = 0
const BLUE: int = 1
const RED: int = 2
const ARROW_X: int = 0xB0
const ARROW_Y: Array[int] = [8, 0x98]
const SWAP_LINE_X: int = 120
const LAYOUT: Dictionary = { # Text corners in pixels past the windows', the actions' windows by their number, and a level's x.
	&"ruby": {"style": Gen3Font.NORMAL, "top": 0, "row": Vector2i(0, 0), "level": 94, "digits": 3, "actions": {3: Rect2i(8, 5, 5, 6), 2: Rect2i(8, 7, 5, 4)}, "yes_no": Rect2i(8, 7, 5, 4),
		"message": [Rect2i(2, 15, 26, 4), &"dialogue"]},
	&"emerald": {"style": Gen3Font.NARROW, "top": 1, "row": Vector2i(1, 1), "level": 88, "digits": 0, "actions": {3: Rect2i(7, 5, 6, 6), 2: Rect2i(7, 7, 6, 4)}, "yes_no": Rect2i(21, 9, 5, 4),
		"message": [Rect2i(2, 15, 27, 4), &"message"]},
}

var blocks: Gen3Pokeblocks
var list: Gen3ListMenu # The blocks and STOW CASE.
var held_slot: int = -1 # The block that SELECT has taken up.
var described: Array = Gen3Pokeblocks.NONE # The block whose flavors and feel are on the screen.
var _layout: Dictionary
var _assets: Gen3Assets
var _palette: PackedInt32Array
var _screen: Image
var _device: Image
var _cells: Dictionary = {}
var _shake: int = Gen3BagView.SHAKE.size()
var _arrows: bool = true # Ruby's stand still under a menu, Emerald's go.
var _tossing: bool = false # Ruby's lower one goes then.
var _sway: int = 0
var _arrow_images: Array[Image] = []
var _line: Image


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	vocabulary = &"pokeblock"
	_layout = LAYOUT[engine]
	_assets = data.gen3_assets(&"pokeblock")
	_palette = Gen3Canvas.colors(_assets.bytes("case_palette"))
	_screen = Gen3Canvas.tilemap(_assets.bytes("case_tiles"), _assets.bytes("case_map"), _palette, Vector2i(30, 20), {"stride": 32})
	_device = Gen3Canvas.tiles(_assets.bytes("device_tiles"), Gen3Canvas.colors(_assets.bytes("device_palette")), 8, 0, 64)
	var bag: Gen3Assets = data.gen3_assets(&"bag_ui")
	_arrow_images = [Gen3BagView.arrow_image(bag, "up"), Gen3BagView.arrow_image(bag, "down")]
	if engine == &"emerald":
		_line = Gen3BagView.swap_line(bag, 7, false)
	blocks = Gen3Pokeblocks.new(data, events)
	resume(_open_case)


func _open_case() -> void:
	blocks.compact()
	list = Gen3ListMenu.new(blocks.count() + 1, ROWS, events.pokeblock_place, engine != &"ruby")
	list.center()
	_print_labels()
	_print_list()
	_describe()
	task(_browse)


func _print_labels() -> void:
	var top := Vector2i(0, _layout["top"])
	open(&"title", TITLE, &"none", &"menu").text_centered(top, 72, String(data.item(ITEM).get("name", "")))
	for flavor: int in FLAVORS.size():
		open(StringName(FLAVORS[flavor]), Rect2i(2 + flavor / 3 * 6, 13 + flavor % 3 * 2, 5, 2), &"none", &"menu").text(top, words(FLAVORS[flavor]))


func _sheet(name: StringName, area: Rect2i) -> Gen3MenuWindow: # A bare window, which stays under what has opened since.
	if not windows.has(name):
		return open(name, area, &"none", &"menu")
	(windows[name] as Gen3MenuWindow).clear()
	return windows[name]


func _print_list() -> void:
	var window: Gen3MenuWindow = _sheet(&"list", LIST)
	for row: int in list.shown:
		var slot: int = list.scroll + row
		var at: Vector2i = (_layout["row"] as Vector2i) + Vector2i(0, row * 16)
		if not blocks.filled(slot):
			window.text(at, words("stow_case"), window.ink, _layout["style"])
			continue
		var block: Array = blocks.at(slot)
		window.text(at, blocks.title(int(block[Gen3Pokeblocks.COLOR])), window.ink, _layout["style"])
		_print_level(window, Vector2i(int(_layout["level"]), at.y), Gen3Pokeblocks.level(block))


func _print_level(window: Gen3MenuWindow, at: Vector2i, level: int) -> void:
	if engine == &"ruby": # Ruby's digits are held six pixels apart.
		window.text(at + Vector2i(6 * (3 - str(level).length()), 0), str(level))
	else:
		window.text(at, words("level", {1: level}), window.ink, _layout["style"])


func _describe() -> void: # `DrawPokeblockInfo`.
	described = blocks.at(list.at()).duplicate()
	var window: Gen3MenuWindow = _sheet(&"feel", FEEL)
	if blocks.filled(list.at()):
		window.text_right(Vector2i(16, _layout["top"]), str(Gen3Pokeblocks.feel(described)))


func _browse() -> void: # `Task_HandlePokeblockMenuInput`.
	if _steers():
		_move()
	elif PokeButton.SELECT in pressed:
		if list.at() != list.count - 1:
			sound("select")
			held_slot = list.at()
			task(_carry)
	elif PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		if PokeButton.B in pressed or list.at() == list.count - 1:
			_leave({})
		else:
			_show_actions()
	else:
		_move()


func _steers() -> bool: # R/S look at UP and DOWN before the buttons.
	return engine == &"ruby" and (PokeButton.UP in repeated or PokeButton.DOWN in repeated)


func _move() -> void:
	var step: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
	var count: int = 1
	if step == 0 and engine != &"ruby":
		step = int(PokeButton.RIGHT in repeated) - int(PokeButton.LEFT in repeated)
		count = list.shown
	var before: Vector2i = list.place()
	for _row: int in count if step != 0 else 0:
		if not list.move(step):
			break
	if list.place() == before:
		return
	sound("select")
	_shake = 0
	if list.scroll != before.x:
		_print_list()
	if held_slot < 0 or engine == &"ruby": # Emerald leaves the marks and the feel of the block it took up.
		_describe()


func _carry() -> void: # `Task_HandlePokeblocksSwapInput`.
	if not _steers() and (PokeButton.A in pressed or PokeButton.SELECT in pressed or PokeButton.B in pressed):
		sound("select")
		_drop(PokeButton.B in pressed)
	else:
		_move()


func _drop(cancelled: bool) -> void: # `UpdatePokeblockSwapMenu`.
	var to: int = list.at()
	if engine == &"ruby":
		if not cancelled and blocks.filled(to):
			blocks.swap(held_slot, to)
	else:
		if not cancelled and to != held_slot and to != held_slot + 1:
			blocks.move(held_slot, to)
		if held_slot < to:
			list.row -= 1
	held_slot = -1
	_print_list()
	_describe()
	task(_browse)


func _show_actions() -> void:
	_arrows = false
	var tossing: bool = String(options.get("mode", "field")) == "field"
	var labels: Array = [words("use"), words("toss"), words("cancel")] if tossing else [words("give" if options.get("mode") == "lady" else "use"), words("cancel")]
	choose(&"actions", _layout["actions"][labels.size()], labels, func(row: int) -> void:
		close(&"actions")
		if row == 0:
			_use()
		elif row == 1 and tossing:
			_ask_toss()
		else:
			_back(), {"wrap": false})


func _back() -> void:
	close(&"message")
	_arrows = true
	_tossing = false
	task(_browse)


func _use() -> void:
	var slot: int = list.at()
	if String(options.get("mode", "field")) == "field":
		events.pokeblock_place = list.place()
		nest(Gen3PokeblockUseScreen.new(data, events, options.merged({"slot": slot}, true)), func(_answer: Dictionary) -> void: resume(_open_case))
		return
	var block: Array = blocks.at(slot).duplicate()
	blocks.clear(slot)
	_leave({"slot": slot, "name": blocks.title(int(block[Gen3Pokeblocks.COLOR])), "block": block, "flavors": block.slice(Gen3Pokeblocks.FIRST_FLAVOR, Gen3Pokeblocks.FEEL)})


func _leave(answer: Dictionary) -> void:
	events.pokeblock_place = list.place()
	leave(answer)


func _ask_toss() -> void:
	_tossing = true
	var slot: int = list.at()
	var values: Dictionary = {1: blocks.title(int(blocks.at(slot)[Gen3Pokeblocks.COLOR]))}
	var early: bool = engine == &"ruby" # Whose block is gone before the message says so.
	var told := func() -> void:
		if early:
			_reopen()
		task(_wait_tossed.bind(slot, early))
	var toss := func() -> void:
		if early:
			_toss(slot)
		say(words("thrown_away", values), told, _layout["message"][0], _layout["message"][1])
	say(words("throw_away", values), func() -> void: yes_no(toss, _back, _layout["yes_no"]), _layout["message"][0], _layout["message"][1])


func _wait_tossed(slot: int, gone: bool) -> void:
	if not (PokeButton.A in pressed or PokeButton.B in pressed):
		return
	if not gone:
		sound("select")
		_toss(slot)
		_reopen()
	_back()


func _toss(slot: int) -> void:
	blocks.clear(slot)
	blocks.compact()


func _reopen() -> void:
	list.resize(blocks.count() + 1, ROWS)
	_print_list()
	_describe()


func animate() -> void:
	_shake = mini(_shake + 1, Gen3BagView.SHAKE.size())
	_sway += int(_arrows)


func draw(canvas: Gen3Canvas) -> void:
	canvas.fill(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), _palette[0])
	canvas.draw(_screen, Vector2i.ZERO)
	for row: int in ROWS:
		_draw_row(canvas, row)
	for flavor: int in FLAVORS.size():
		var filled: bool = int(described[Gen3Pokeblocks.FIRST_FLAVOR + flavor]) > 0
		for half: int in 2:
			var cell := Vector2i(flavor / 3 * 6 + 1, flavor % 3 * 2 + 13 + half)
			canvas.draw(_cell(FLAVOR_TILE + half if filled else EMPTY_TILE, flavor if filled else 0), cell * 8)
	var angle: int = Gen3BagView.SHAKE[_shake] if _shake < Gen3BagView.SHAKE.size() else 0
	canvas.draw(_turned(angle), DEVICE)


func _draw_row(canvas: Gen3Canvas, row: int) -> void: # `DrawPokeblockMenuHighlight`.
	var bank: int = PLAIN
	if held_slot < 0:
		bank = BLUE if row == list.row else PLAIN
	elif engine == &"ruby":
		bank = RED if row == list.row else (BLUE if list.scroll + row == held_slot else PLAIN)
	elif list.scroll + row == held_slot:
		bank = RED
	canvas.draw(_strip(bank), Vector2i(LIST.position.x, row * 2 + 1) * 8)


func _strip(bank: int) -> Image:
	if not _cells.has([&"strip", bank]):
		var strip := Gen3Canvas.new(_palette[0], Vector2i(LIST.size.x * 8, 16))
		for index: int in LIST.size.x * 2:
			strip.draw(_cell(ROW_TILE, bank), Vector2i(index % LIST.size.x, index / LIST.size.x) * 8)
		_cells[[&"strip", bank]] = strip.image
	return _cells[[&"strip", bank]]


func _cell(tile: int, bank: int) -> Image:
	if not _cells.has([tile, bank]):
		var cell := Gen3Canvas.new(_palette[0], Vector2i(8, 8))
		cell.draw(Gen3Canvas.tiles(_assets.bytes("case_tiles"), _palette, 1, tile, 1, bank), Vector2i.ZERO)
		_cells[[tile, bank]] = cell.image
	return _cells[[tile, bank]]


func _turned(angle: int) -> Image:
	if angle == 0:
		return _device
	if not _cells.has([&"device", angle]):
		_cells[[&"device", angle]] = Gen3Canvas.rotated(_device, TAU * angle / 256.0)
	return _cells[[&"device", angle]]


func draw_over(canvas: Gen3Canvas) -> void:
	if held_slot >= 0 and _line != null:
		canvas.draw(_line, Vector2i(SWAP_LINE_X, list.row * 16 + 1))
	if not _arrows and engine != &"ruby":
		return
	var sway: int = Gen3BagView.arrow_sway(_sway, engine)
	for end: int in 2:
		if list.above() if end == 0 else list.below() and not _tossing:
			canvas.draw(_arrow_images[end], Vector2i(ARROW_X - 8, ARROW_Y[end] - 8 + (sway if end == 0 else -sway)))
