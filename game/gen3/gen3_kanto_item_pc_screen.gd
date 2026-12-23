class_name Gen3KantoItemPcScreen
extends Gen3ItemPcScreen # item_pc.c: FireRed and LeafGreen's full page of the PC's items, to withdraw or give to a Pokémon.

const SHOWN: int = 6
const MENU := Rect2i(22, 13, 7, 6)
const NOTES: Dictionary = {"is_selected": 14, "pc_withdraw_how_many": 16} # The prompt box's cells across; its answers take 23.
const COUNT_ARROWS: Array[Vector2i] = [Vector2i(212, 120), Vector2i(212, 152)]
const WORDS_ROW: int = 14 # The map's rows under the description, which a menu turns grey.
const SCREEN_STEPS: int = 12
const LOGIN: int = 2 # SE_PC_LOGIN.
const TURN_OFF: int = 3 # SE_PC_OFF.

var _screen: int = 0 # Frames into the picture's switch-on.
var _shaded: bool = false # `ItemPc_SetMessageWindowPalette`, while a menu is up.


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	sounds.append({"kind": "sound", "id": LOGIN})
	task(_turn_on)


func open_windows() -> void:
	open(&"list", layout["list"], &"none", &"menu")
	open(&"words", layout["words"], &"none", &"help")
	var title: Gen3MenuWindow = open(&"title", layout["title"], &"none", &"menu")
	title.text(Vector2i(0, 1), words("pc_title"), pair(title.palette, [1, 2]), Gen3Font.SMALL, 14)


func window_rows() -> int:
	return SHOWN


func cursor_x() -> int:
	return 1


func draw(canvas: Gen3Canvas) -> void:
	var bank: int = 2 if _shaded else 1
	canvas.draw(image("back_%d" % bank, func() -> Image:
		var assets: Gen3Assets = data.gen3_assets(&"bag_ui")
		var map: PackedByteArray = assets.bytes("item_pc_map").duplicate()
		for cell: int in range(WORDS_ROW * 32, 20 * 32):
			map.encode_u16(cell * 2, map.decode_u16(cell * 2) & 0x0FFF | bank << 12)
		return Gen3Canvas.tilemap(assets.bytes("item_pc_tiles"), map, Gen3Canvas.colors(assets.bytes("item_pc_palette")), Vector2i(30, 20), {"stride": 32})), Vector2i.ZERO)


func draw_over(canvas: Gen3Canvas) -> void:
	super(canvas)
	if windows.has(&"count"):
		draw_arrow(canvas, "up", COUNT_ARROWS[0])
		draw_arrow(canvas, "down", COUNT_ARROWS[1])
	Gen3MenuBox.computer_screen(canvas, _screen)


func draw_item(window: Gen3MenuWindow, slot: Vector2i, y: int, _marked: bool) -> void:
	window.text(Vector2i(layout["text"], y), String(data.item(slot.x).get("name", "")))
	window.text(Vector2i(110, y), words("times", {1: str(slot.y).lpad(3)}), window.ink, Gen3Font.SMALL)


func describe() -> void: # A machine shows its move's name.
	var number: int = item()
	var window: Gen3MenuWindow = windows[&"words"]
	var text: String = words("pc_return")
	if number >= Gen3Bag.TM01 and number <= Gen3Bag.HM08:
		text = String(data.move(data.tmhm_move(number - Gen3Bag.TM01 + 1)).get("name", ""))
	elif number != 0:
		text = String(data.item(number).get("description", ""))
	_print_words(text, pair(window.palette, [10, 2]))


func print_words(text: String) -> void:
	_print_words(text, pair((windows[&"words"] as Gen3MenuWindow).palette, [1, 2]))


func _print_words(text: String, ink: PackedInt32Array) -> void:
	var window: Gen3MenuWindow = windows[&"words"]
	window.clear()
	window.text(Vector2i(0, 3), text, ink, Gen3Font.NORMAL, 14)


func _turn_on() -> void:
	_screen += 1
	if _screen == SCREEN_STEPS:
		task(browse)


func leave_list() -> void: # `Task_ItemPcTurnOff1`.
	sounds.append({"kind": "sound", "id": TURN_OFF})
	arrows = {}
	task(func() -> void:
		_screen -= 1
		if _screen == 0:
			finish({"action": "close"}))


func choose_item() -> void: # `Task_ItemPcSubmenuInit`.
	arrows = {}
	source = list.at()
	_shaded = true
	draw_rows()
	_note("is_selected", words("is_selected", {1: item_name()}))
	choose(&"menu", MENU, [words("pc_withdraw"), words("give"), words("cancel")], _run_menu, {"wrap": false})


func _note(text: String, message: String) -> void:
	var window: Gen3MenuWindow = open(&"note", Rect2i(6, 15, NOTES.get(text, 23), 4), &"std", &"menu")
	window.text(Vector2i(0, 2), message, window.ink, Gen3Font.NORMAL, 14)


func _run_menu(row: int) -> void:
	close(&"menu")
	close(&"note")
	match row:
		0:
			if rows[list.at()].y == 1:
				take(1)
			else:
				_note("pc_withdraw_how_many", words("pc_withdraw_how_many", {1: item_name()}))
				pick_count(take)
		1: _give()
		_: resume_list()


func resume_list() -> void:
	source = -1
	_shaded = false
	close(&"note")
	super()


func draw_count() -> void:
	var window: Gen3MenuWindow = windows[&"count"]
	window.clear()
	window.text(Vector2i(8, 10), words("times", {1: "%03d" % _number}), window.ink, Gen3Font.SMALL)


func report(message: String, then: Callable) -> void:
	source = list.at() if rows[list.at()].y == 1 else -1
	draw_rows()
	_note("", message)
	task(func() -> void:
		if PokeButton.A in pressed or PokeButton.B in pressed:
			sound("select")
			then.call())


func _give() -> void: # `Task_ItemPcGive`.
	if events.party.is_empty():
		say(words("no_pokemon"), func() -> void:
			close(&"message")
			resume_list(), Rect2i(2, 15, 26, 4))
		return
	var asked: Dictionary = {"mode": "give_item", "item": item(), "from_pc": true}
	var page: Gen3Screen = hosted(&"party", asked)
	nest(page if page != null else Gen3PartyScreen.new(data, events, page_options(asked)), func(_answer: Dictionary) -> void: resume(refresh))
