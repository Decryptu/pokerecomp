class_name Gen4HeartGoldPokegearPhone
extends Gen4HeartGoldPokegearCard

## The Pokégear's phone (`src/application/pokegear/phone/`): whom the player knows, in the order they like, and
## the calls to them and from them.

const ARCHIVE: StringName = &"pgphone_gra"
enum Member { SPRITE_COLOURS, CHARACTERS, CELLS, ANIMATIONS, TOP_COLOURS, COLOURS = 10, TOP_TILES = 16, TOP_MAP = 22, TILES = 28, MAP = 34 }
enum Mode { LIST, CONTACT, SORT, PLACE, CALL } ## `PHONE_MAIN_STATE_*`
enum Menu { CONTACT, SORT }
enum Tip { CONTACT, PLACE, CALL, SORT } ## The last one is the first of five, by the cursor.
const NOBODY := Vector3i(-1, 0, 0)
const BANK: int = 271
const MENUS: Array = [ ## The first text and how many, the corner in tiles, and its width without the frame.
	[0, 3, Vector2i(13, 9), 16], [3, 5, Vector2i(13, 3), 16], [8, 2, Vector2i(7, 11), 22], [10, 2, Vector2i(7, 11), 22],
	[12, 3, Vector2i(7, 9), 22], [15, 2, Vector2i(7, 11), 22], [18, 2, Vector2i(13, 11), 16],
]
const MENU_ROW: int = 13
const TIPS: int = 20
const TIP := Rect2i(0, 20, 32, 4)
const TIP_FROM := Vector2i(0, 24) ## In the map.
const TIP_TEXT := Rect2i(0, 21, 32, 2)
const TIP_ROW: int = 10
const TIP_TILES: int = 0x100 ## Behind those of the menus.
const TIP_INK := Vector3i(3, 2, 5)
const LIST := Rect2i(0, 0, 32, 20)
const TALK := Rect2i(2, 19, 27, 4)
const NAME := Rect2i(4, 16, 9, 2)
const TALK_ROW: int = 1
const PRIORITIES: Array[int] = [1, 0, 2, 3] ## The row of buttons stands behind the menus.
const TOP_PRIORITIES: Array[int] = [3, 0, 1, 2]
const HURRY: int = 8
const HURRY_AT := Vector2i(128, 160)
const DIM: int = 8 ## Sixteenths.
const DIM_COLOURS: Array[Vector2i] = [Vector2i(0, 0xB0), Vector2i(0xE0, 0x20)] ## First and count: all but the menus' own.
const DIM_SPRITES: Array[Vector2i] = [Vector2i(0, 0x40), Vector2i(0x60, 0x20)]
const ASKED: Array[Vector2i] = [Vector2i(0x10, 0x10), Vector2i(0xA0, 0x10)] ## Bright again while a menu is open.

var mode: Mode = Mode.LIST
var _texts: PackedStringArray
var _field: Gen4Field
var _page: Gen4Page
var _book: Gen4HeartGoldPhoneBook
var _numbers: Array[int]
var _list: Gen4HeartGoldPhoneList
var _menu: Gen4HeartGoldTouchList
var _tip: Gen4Window
var _tip_map: Dictionary
var _talk: Gen4Window
var _name: Gen4Window
var _hurry: Gen4Sprite
var _call: Gen4HeartGoldPokegearCall
var _words: Gen4HeartGoldPhoneTalk ## Held while it lasts.
var _plain: Array[PackedByteArray] = [] ## The colours as they were before a call.
var _comes: Vector3i = NOBODY ## A call to answer once the card is there: who, what about, and which script.


## [param calls] is somebody who calls as the card is opened, as `(contact, about, script)`, or [constant NOBODY].
func _init(page: Gen4Page, game_state: Gen4State, with_skin: int, field: Gen4Field, calls: Vector3i = NOBODY) -> void:
	super(page, game_state, with_skin)
	_page = page
	_field = field
	_comes = calls
	_texts = data.gen4_text(BANK)
	_book = Gen4HeartGoldPhoneBook.new(data)
	_numbers = Gen4HeartGoldPhoneBook.numbers(state)
	_open_pictures()
	_list = Gen4HeartGoldPhoneList.new(bottom, _book, _cells().one_row())
	_list.show(_numbers)
	_hurry = bottom.sprite(_cells(), HURRY, HURRY_AT, 0, 1)
	_hurry.row = SPRITE_ROW
	_hurry.speed = 0.0
	_hurry.visible = false


func _cells() -> Gen4Cells:
	return Gen4Cells.open(files, ARCHIVE, Member.CHARACTERS, Member.CELLS, Member.ANIMATIONS)


func _open_pictures() -> void: ## `ov101_021F017C`, `ov101_021F0284`
	colour(ARCHIVE, Member.COLOURS + skin, Member.TOP_COLOURS + skin)
	for surface: Gen4Surface in [bottom, top]:
		surface.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS, SPRITE_ROW, Gen4Palette.ROW - SPRITE_ROW)
	for number: int in Gen4Surface.LAYERS:
		bottom.set_priority(number, PRIORITIES[number])
		top.set_priority(number, TOP_PRIORITIES[number])
	bottom.layer(2).load_tiles(files, ARCHIVE, Member.TILES + skin)
	_tip_map = Nds2d.screen(files.unpacked(ARCHIVE, Member.MAP + skin))
	bottom.layer(2).copy_map(_tip_map["entries"], _tip_map["width"], LIST, Vector2i.ZERO)
	top.layer(3).load_tiles(files, ARCHIVE, Member.TOP_TILES + skin)
	top.layer(3).load_map(files, ARCHIVE, Member.TOP_MAP + skin)
	_talk = top.window(2, TALK, TALK_ROW)
	_name = top.window(2, NAME, TALK_ROW)
	_name.colours(Gen4HeartGoldPokegearCall.INK.x, Gen4HeartGoldPokegearCall.INK.y, Gen4HeartGoldPokegearCall.INK.z)


func busy() -> bool:
	return mode != Mode.LIST or _list.scrolling() or _comes != NOBODY


func wake(awake: bool) -> void:
	_list.wake(awake and _comes == NOBODY)


func slide(left: int) -> void:
	if left == 0 and _comes != NOBODY and mode != Mode.CALL:
		_dim()


func close() -> void:
	_put_order()
	_shut_menu()
	_list.close()
	_hurry.queue_free()
	bottom.set_priority(0, 0)
	super()


func _put_order() -> void: ## `PokegearPhone_ContactList_FlushAndDestroyLinkedList`
	Gen4HeartGoldPhoneBook.gear(state)["numbers"] = _numbers


# --- The list --------------------------------------------------------------------------------------------------

func touch(pad: Gen4Pad) -> bool:
	if mode != Mode.LIST or _comes != NOBODY or _list.scrolling() or not pad.touched:
		return false
	var index: int = _list.hear_pen(pad)
	if index != Gen4HeartGoldPhoneList.NONE:
		_choose(index)
	return index != Gen4HeartGoldPhoneList.NONE or _list.scrolling()


func press(pad: Gen4Pad) -> bool:
	if mode != Mode.LIST or _comes != NOBODY or _list.scrolling():
		return false
	var index: int = _list.hear_pad(pad)
	if index == Gen4HeartGoldPhoneList.CANCEL:
		return true
	if index != Gen4HeartGoldPhoneList.NONE:
		heard.append(DECIDE)
		_choose(index)
	return false


func _choose(index: int) -> void:
	if index >= _numbers.size():
		return
	_list.light(index)
	_list.wake(true, false)
	_ask(Menu.CONTACT)
	_tell(Tip.CONTACT)
	mode = Mode.CONTACT


func _to_list() -> void: ## `PokegearPhone_ReturnToContactList`
	mode = Mode.LIST
	_hush()
	_list.light(Gen4HeartGoldPhoneList.NONE)
	_list.wake(true)


func _ask(which: int) -> void: ## `PokegearPhoneApp_TouchscreenListMenu_Create`
	var row: Array = MENUS[which]
	_menu = Gen4HeartGoldTouchList.new(bottom, data, 1, row[2], MENU_ROW, _texts.slice(row[0], int(row[0]) + int(row[1])), row[3])


func _shut_menu() -> void:
	if _menu != null:
		_menu.close()
		_menu = null


func _tell(tip: int) -> void: ## `PokegearPhone_PrintContextMenuTooltip`
	_hush()
	bottom.layer(1).load_tiles(files, ARCHIVE, Member.TILES + skin, TIP_TILES)
	for y: int in TIP.size.y:
		for x: int in TIP.size.x:
			var entry: int = (_tip_map["entries"] as PackedInt32Array)[(TIP_FROM.y + y) * int(_tip_map["width"]) + x]
			bottom.layer(1).put_entry(x, TIP.position.y + y, entry + TIP_TILES)
	_tip = bottom.window(1, TIP_TEXT, TIP_ROW)
	_tip.fill(TIP_INK.z)
	_tip.colours(TIP_INK.x, TIP_INK.y, TIP_INK.z)
	_tip.write_centred(Gen4Font.of(data, 0), _texts[TIPS + tip])


func _hush() -> void:
	if _tip != null:
		_tip.queue_free()
		_tip = null
		bottom.layer(1).fill(TIP, 0)


# --- What was asked --------------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> void:
	if _comes != NOBODY:
		var calls: Vector3i = _comes
		_comes = NOBODY
		_open_call(calls.x, func(scripts: Gen4HeartGoldPhoneScripts) -> Vector2i: return scripts.call_from(calls.x, calls.y, calls.z), true)
	elif _list.step():
		return
	match mode:
		Mode.CONTACT, Mode.SORT: _hear_menu(pad)
		Mode.PLACE: _hear_place(pad)
		Mode.CALL: _hear_call(pad)
	heard.append_array(_list.heard)
	_list.heard.clear()


func _heed_menu(pad: Gen4Pad) -> int: ## `PokegearPhone_ContextMenu_OnCursorMove_DynamicTooltip`: the menus have the Pokégear's own sound.
	var before: int = _menu.at
	var out: int = _menu.step(pad)
	if _menu.heard != &"":
		heard.append(DECIDE)
	if _menu.at != before and mode == Mode.SORT:
		_tell(Tip.SORT + _menu.at)
	if out != Gen4List.NOTHING:
		_shut_menu()
	return out


func _hear_menu(pad: Gen4Pad) -> void: ## `PokegearPhone_HandleContextMenuInput`, `PokegearPhone_HandleSortMenuInput`
	var row: int = _heed_menu(pad)
	if row == Gen4List.NOTHING:
		return
	if mode == Mode.CONTACT:
		if row == 0:
			_hush()
			_dial(_numbers[_list.chosen])
		elif row == 1:
			mode = Mode.SORT
			_ask(Menu.SORT)
			_tell(Tip.SORT)
		else:
			_to_list()
	elif row == 3:
		mode = Mode.PLACE
		_tell(Tip.PLACE)
		_list.ask_place(true)
	else:
		if row >= 0 and row < 3:
			_numbers = Gen4HeartGoldPhoneBook.sorted(_numbers, _book.ranks(_numbers, row))
			_list.show(_numbers)
		_to_list()


func _hear_place(pad: Gen4Pad) -> void: ## `PokegearPhone_HandleMoveContactsInput`
	var to: int = _list.hear_pen(pad)
	if to == Gen4HeartGoldPhoneList.NONE:
		to = _list.hear_pad(pad)
	if to == Gen4HeartGoldPhoneList.NONE:
		return
	if to >= 0 and to != _list.chosen:
		_numbers = Gen4HeartGoldPhoneBook.moved(_numbers, _list.chosen, to)
		_list.show(_numbers, _list.first, _list.at)
	_list.ask_place(false)
	_to_list()


# --- A call ----------------------------------------------------------------------------------------------------

func _dial(contact: int) -> void:
	_open_call(contact, func(scripts: Gen4HeartGoldPhoneScripts) -> Vector2i: return scripts.call_to(contact), false)


func _open_call(contact: int, choose: Callable, incoming: bool) -> void: ## `PokegearPhone_SetTouchscreenDimState`
	mode = Mode.CALL
	_dim()
	_name.write(Gen4Font.of(data, 0), _book.name_of(contact), 0, 0)
	_hurry.visible = true
	var scripts := Gen4HeartGoldPhoneScripts.new(_book, state, _field.map, _field.clock.now.call(), _below)
	_words = Gen4HeartGoldPhoneTalk.new(_field, scripts)
	var say: Callable = func() -> Array[Dictionary]: return _words.steps(choose.call(scripts))
	var reach: bool = _field.header["calls_in" if incoming else "calls_out"]
	_call = Gen4HeartGoldPokegearCall.new(_talk, data, int(state.options.get("text_speed", 1)), incoming, reach, say, _page.playing)


func _below(many: int) -> int:
	return randi() % many


func _dim() -> void:
	if not _plain.is_empty():
		return
	_plain = [bottom.colours.bytes.duplicate(), bottom.sprite_colours.bytes.duplicate()]
	_shade(bottom.colours, DIM_COLOURS, DIM, _plain[0])
	_shade(bottom.sprite_colours, DIM_SPRITES, DIM, _plain[1])


static func _shade(colours: Gen4Palette, parts: Array[Vector2i], dark: int, from: PackedByteArray) -> void:
	for part: Vector2i in parts:
		colours.blend(part.x, part.y, Color.BLACK, dark, from)


func _hear_call(pad: Gen4Pad) -> void:
	if _menu != null:
		var row: int = _heed_menu(pad)
		if row != Gen4List.NOTHING:
			_hush()
			_hurry.visible = true
			_shade(bottom.colours, ASKED, DIM, _plain[0])
			_call.answer(row)
		return
	if pad.touched_in(Gen4HeartGoldPokegearCall.PEN):
		_hurry.speed = Gen4Sprite.SPEED
		_hurry.play(HURRY, true)
	_call.step(pad)
	heard.append_array(_call.heard)
	_call.heard.clear()
	if _call.fanfare != "":
		_page.sounds.append({"kind": "fanfare", "id": _call.fanfare})
		_call.fanfare = ""
	if _call.asking():
		_ask(_call.menu)
		_tell(Tip.CALL)
		_hurry.visible = false
		_shade(bottom.colours, ASKED, 0, _plain[0])
	elif _call.over:
		_hang_up()


func _hang_up() -> void:
	_call = null
	_words = null
	_talk.fill(0)
	_name.fill(0)
	_hurry.visible = false
	_shade(bottom.colours, DIM_COLOURS, 0, _plain[0])
	_shade(bottom.sprite_colours, DIM_SPRITES, 0, _plain[1])
	_plain = []
	_to_list()
