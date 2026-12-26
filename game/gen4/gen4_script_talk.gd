class_name Gen4ScriptTalk
extends Gen4ScriptCommands
## The script commands that say and ask something: the message box, signposts, choices (`script_message.c`,
## `field_menu.c`, `signpost.c`). What a choice answers goes into its variable, B as [constant CANCELLED].

const CANCELLED: int = 0xFFFE ## `MENU_CANCEL`
const HEADER: int = 0xFA ## `LIST_MENU_BUILDER_HEADER`
const NO_HELP: int = 0xFF ## `LIST_MENU_ENTRY_NO_ALT_TEXT`
const MENU_TEXTS: Dictionary[StringName, int] = {&"diamond": 321, &"platinum": 361, &"heartgold": 191} ## `TEXT_BANK_MENU_ENTRIES`
const SLIDE: int = 4 ## Frames a signpost takes.
const WAYS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT] ## By [enum Gen4Object.Way].
const FLOOR_ROW: Dictionary[StringName, int] = {&"diamond": 15, &"platinum": 15, &"heartgold": 16} ## "Current floor"; the number is next.
const FLOOR_AT := Vector2i(32, 16)
const NO_FLOOR: int = 0xFFFF
## `ov01_021EE934`: a map and floor of HeartGold that have a name in place of a number, as [code][row, x][/code].
const NAMED_FLOORS: Dictionary[Vector2i, Array] = {Vector2i(441, 0): [122, 32], Vector2i(443, 3): [125, 16], Vector2i(444, 3): [125, 16]}

enum SignOrder { NONE, DRAW, SLIDE_OUT, SLIDE_IN, REMOVE } ## `SIGNPOST_CMD_*`

var _menu: Dictionary = {} ## The choice being put together.
var _menu_bank: int = 0
var _menu_variable: int = 0
var _sign_until: int = 0


## Opens the box when none is, and asks for the text to be printed. [param how] as in [method Gen4Talk.say].
func say(context: Gen4ScriptContext, text: String, how: Dictionary = {}) -> bool:
	open_box()
	return ask(context, {"kind": "say", "text": text}.merged(how))


func open_box() -> void:
	if not host.box_open:
		host.box_open = true
		put({"kind": "open_box"})


func close_box() -> void:
	if host.box_open:
		host.box_open = false
		put({"kind": "close_box"})


func cmd_message_instant(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	open_box()
	put({"kind": "say", "text": host.text(context.bank, values[0]), "instant": true})
	return false


func cmd_message(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return say(context, host.text(context.bank, values[0] & 0xFF))


func cmd_message_var(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_message(context, values)


func cmd_message_no_skip(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return say(context, host.text(context.bank, values[0] & 0xFF), {"fixed": true})


func cmd_message_synchronized(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_message(context, values)


func cmd_message_auto_scroll(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return say(context, host.text(context.bank, values[0] & 0xFF), {"auto": true})


func cmd_message_unown(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return say(context, host.text(context.bank, values[0]), {"font": Gen4Font.UNOWN, "fixed": true})


func cmd_message_from_bank(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return say(context, host.text(values[0], values[1]))


func cmd_message_from_trainer_type(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return say(context, host.text(context.bank, host.target.trainer if host.target != null else 0))


func cmd_gender_msg_box(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return say(context, host.text(context.bank, values[mini(state.gender, 1)]))


func cmd_open_message(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	open_box()
	return false


func cmd_close_message(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	close_box()
	return false


func cmd_close_message_without_erasing(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## The picture stays until something is drawn over it.
	host.box_open = false
	put({"kind": "close_box", "keep": true})
	return false


func _pressed() -> bool:
	return field.pad.hit(PokeButton.A) or field.pad.hit(PokeButton.B)


func _way_pressed() -> int:
	for way: int in WAYS.size():
		if field.pad.hit(WAYS[way]):
			return way
	return Gen4Object.NO_WAY


func _look_away(way: int) -> void: ## `PlayerAvatar_TryFace`
	if field.player.body.ready():
		field.player.body.order(Gen4ObjectAction.FACE + way)


func cmd_wait_ab_press(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(_pressed)


func cmd_wait_ab_press_time(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var until: int = field.frame + values[0]
	return context.wait(func() -> bool: return _pressed() or field.frame >= until)


func cmd_wait_button(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool:
		if _pressed():
			return true
		var way: int = _way_pressed()
		if way != Gen4Object.NO_WAY:
			_look_away(way)
			return true
		if field.pad.hit(PokeButton.X):
			host.after = field.open_menu
			return true
		return false)


func cmd_wait_ab_pad_press(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool: return _pressed() or _way_pressed() != Gen4Object.NO_WAY)


func cmd_show_start_menu(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Once this script is over.
	host.after = field.open_menu
	return false


func cmd_draw_signpost_instant_message(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var picture: int = values[2]
	if picture == 0 and host.target != null:
		picture = host.target.data[0]
	put({"kind": "sign", "type": values[1], "picture": picture})
	put({"kind": "say", "text": host.text(context.bank, values[0]), "instant": true})
	return true


func cmd_draw_signpost_text_box(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "sign", "type": values[0], "picture": values[1]})
	return true


func cmd_set_signpost_command(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	match values[0]:
		SignOrder.SLIDE_IN, SignOrder.SLIDE_OUT:
			put({"kind": "slide", "up": values[0] == SignOrder.SLIDE_IN})
			_sign_until = field.frame + SLIDE
		SignOrder.REMOVE:
			put({"kind": "close_box"})
	return true


func cmd_wait_for_signpost_done(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return field.frame < _sign_until and context.wait(func() -> bool: return field.frame >= _sign_until)


func cmd_draw_signpost_scrolling_message(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "say", "text": host.text(context.bank, values[0])})
	field.asking = true
	return context.wait(func() -> bool:
		if not field.asking:
			host.set_variable(values[1], 2)
			return true
		var way: int = _way_pressed()
		if way == Gen4Object.NO_WAY and not field.pad.hit(PokeButton.X):
			return false
		field.asking = false
		put({"kind": "hush"})
		if way != Gen4Object.NO_WAY:
			_look_away(way)
		host.set_variable(values[1], int(way == Gen4Object.NO_WAY))
		return true)


func cmd_get_signpost_input(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool:
		var way: int = _way_pressed()
		if way != Gen4Object.NO_WAY:
			_look_away(way)
		var menu: bool = field.pad.hit(PokeButton.X)
		host.set_variable(values[0], int(menu and way == Gen4Object.NO_WAY and not _pressed()))
		return _pressed() or menu or way != Gen4Object.NO_WAY)


func cmd_show_yes_no_menu(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## 0 for yes, 1 for no.
	put({"kind": "yes_no"})
	field.asking = true
	return context.wait(func() -> bool:
		if not field.asking:
			host.set_variable(values[0], 0 if field.answered is int and field.answered == 1 or field.answered is bool and field.answered else 1)
		return not field.asking)


func cmd_get_menu_choice(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## HeartGold's, on the bottom screen.
	return cmd_show_yes_no_menu(context, values)


## `FieldMenuManager_New`: a corner, where the cursor starts, whether B leaves it, and the variable for the answer.
func start_menu(bank: int, values: PackedInt32Array) -> bool:
	_menu = {"kind": "choose", "rows": [], "x": values[0], "y": values[1], "at": values[2], "cancel": values[3] == 1}
	_menu_bank = bank
	_menu_variable = values[4]
	return true


func cmd_init_global_text_menu(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return start_menu(MENU_TEXTS[field.family], values)


func cmd_init_local_text_menu(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return start_menu(context.bank, values)


func cmd_init_global_text_list_menu(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return start_menu(MENU_TEXTS[field.family], values)


func cmd_init_local_text_list_menu(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return start_menu(context.bank, values)


func add_row(text: String, value: int, help: String = "") -> void:
	if _menu.is_empty():
		return
	(_menu.rows as Array).append([text, value])
	(_menu.get_or_add("helps", []) as Array).append(help)


func cmd_add_menu_entry_imm(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	add_row(host.text(_menu_bank, values[0]), values[1])
	return false


func cmd_add_menu_entry(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_add_menu_entry_imm(context, values)


func cmd_add_list_menu_entry(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var help: String = host.text(_menu_bank, values[1]) if values[1] != NO_HELP else ""
	add_row(host.text(_menu_bank, values[0]), Gen4List.HEADER if values[2] == HEADER else values[2], help)
	return false


func cmd_set_menu_x_origin_side(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_menu["right"] = values[0] != 0
	return false


## Shows what was put together. With two variables in [param place], the list opens where they say and tells them
## where it was left: the page then answers `[value, first row, cursor]`.
func show(context: Gen4ScriptContext, more: Dictionary = {}, place: PackedInt32Array = PackedInt32Array()) -> bool:
	var into: int = _menu_variable
	var row: Dictionary = _menu.merged(more)
	_menu = {}
	if row.is_empty():
		return false
	if not row.get("list", false):
		row.erase("helps")
	put(row)
	field.asking = true
	return context.wait(func() -> bool:
		if field.asking:
			return false
		var told: Variant = field.answered
		if told is Array and place.size() == 2:
			host.set_variable(place[0], int(told[1]))
			host.set_variable(place[1], int(told[2]))
			told = told[0]
		host.set_variable(into, CANCELLED if not told is int or int(told) == Gen4List.CANCEL else int(told))
		return true)


func cmd_show_menu(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return show(context)


func cmd_show_menu_multi_column(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return show(context, {"across": maxi(values[0], 1)})


func cmd_show_list_menu(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return show(context, {"list": true})


func cmd_show_list_menu_set_width(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return show(context, {"list": true, "wide": values[0]})


func cmd_show_list_menu_remember_cursor(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return show(context, {"list": true, "place": true, "top": host.variable(values[0]), "at": host.variable(values[1])}, values)


func cmd_show_union_room_menu(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return show(context)


func cmd_show_current_floor(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var bank: int = MENU_TEXTS[field.family]
	var row: int = FLOOR_ROW[field.family]
	var named: Array = NAMED_FLOORS.get(Vector2i(field.map, values[3]), []) if field.is_heartgold() else []
	var number: Array = [row + 1, FLOOR_AT.x] if named.is_empty() else named
	put({"kind": "floor", "x": values[0], "y": values[1], "title": host.text(bank, row), "floor": host.text(bank, number[0]), "at": Vector2i(number[1], FLOOR_AT.y)})
	_watch_floor(values[2])
	return false


func _watch_floor(variable: int) -> void: ## `CurrentFloorWindowSystaskCallback`: until the script empties the variable.
	while host.variable(variable) != NO_FLOOR:
		await field.passed
	put({"kind": "close_purse", "what": "floor"})


func cmd_show_saving_icon(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "wait_mark", "on": true})
	return false


func cmd_hide_saving_icon(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "wait_mark", "on": false})
	return false
