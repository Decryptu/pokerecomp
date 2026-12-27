class_name Gen5ScriptTalk
extends Gen5ScriptCommands
## The commands that say and ask something: the windows of the field, the money, yes or no, lists.

const OWN_BANK: int = 0x400 ## Stands for the script's own texts.
const PLAYER: int = 0xFF
const SPECIAL_TRAINER: int = 0x29F9 ## A script number whose trainers' words lie further on.
const SPECIAL_WORDS: int = 0x500
const SHARED_LISTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 262, Gen5Layout.SECOND: 410} ## The bank of the rows that lists share.
const CANCELS: int = 0x7F ## B leaves a list; the bit above asks for lower rows.
const CANCELLED: int = 0xFFFE

enum Place { AUTO, TOP, BOTTOM, TOP_LEFT, BOTTOM_LEFT, TOP_RIGHT, BOTTOM_RIGHT }
enum Frame { NORMAL, SPIKY, BUMPY }

var open_window: StringName = &"" ## What the scripts opened last and did not close.
var _list: Dictionary = {}
var _numbered: bool = false
var _hands_off: bool = false


func finish() -> void:
	if open_window != &"":
		field.put({"kind": "close_window", "window": open_window, "at_once": true})
		open_window = &""
	if _numbered:
		field.put({"kind": "close_notes"})
	if _hands_off:
		field.put({"kind": "text_goes_on", "on": false})
	_numbered = false
	_hands_off = false


func say(window: StringName, text: String, how: Dictionary = {}) -> bool:
	if open_window != &"" and open_window != window:
		field.put({"kind": "close_window", "window": open_window, "at_once": true})
	open_window = window
	return ask({"kind": "say", "window": window, "text": text}.merged(how))


func balloon(context: Gen5ScriptContext, bank: int, message: int, actor: int, place: int, frame: int) -> bool:
	return say(&"balloon", text_of(context, bank, message), {"actor": actor, "place": place, "frame": frame})


func text_of(context: Gen5ScriptContext, bank: int, message: int) -> String:
	return host.text(context.bank if bank == OWN_BANK else bank, message)


func _close(window: StringName) -> void:
	if open_window == window:
		open_window = &""
		field.put({"kind": "close_window", "window": window})


func do_message_set_autoscrolls(values: PackedInt32Array) -> void: ## Text that waits for no button.
	_hands_off = values[0] != 0
	field.put({"kind": "text_goes_on", "on": _hands_off})


func cmd_system_message(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return say(&"system", text_of(context, OWN_BANK, values[0]), {"place": values[1]})


func cmd_system_message_async(context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## All of it at once.
	open_window = &"system"
	field.put({"kind": "say", "window": &"system", "text": text_of(context, OWN_BANK, values[0]), "place": values[1], "at_once": true})
	return false


func do_system_message_close(_values: PackedInt32Array) -> void:
	_close(&"system")


func do_message_set_loading_spinner(values: PackedInt32Array) -> void:
	if open_window == &"system":
		field.put({"kind": "waiting_icon", "on": values[0] == 0})


func cmd_info_message(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return say(&"plain", text_of(context, OWN_BANK, values[0]), {"place": Place.TOP if values[1] == Place.TOP else Place.BOTTOM, "frame": Frame.NORMAL})


func cmd_scream_message(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return say(&"plain", text_of(context, OWN_BANK, values[0]), {"place": Place.TOP if values[1] == Place.TOP else Place.BOTTOM, "frame": Frame.SPIKY})


func do_info_message_close(_values: PackedInt32Array) -> void:
	_close(&"plain")


func cmd_multi_message(context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## A window of its own size, up to several at once.
	_numbered = true
	field.put({"kind": "note", "text": text_of(context, OWN_BANK, values[0]), "at": Vector2i(values[1], values[2]), "slot": values[3]})
	return false


func do_message_window_close_number(values: PackedInt32Array) -> void:
	field.put({"kind": "close_note", "slot": values[0]})


func cmd_actor_message(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return balloon(context, values[0], values[1], values[2], values[3], values[4])


func cmd_parent_actor_message(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return host.target == null or balloon(context, values[0], values[1], host.target.id, values[2], values[3])


func cmd_actor_message_gendered(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return balloon(context, OWN_BANK, values[1 + mini(state.gender, 1)], values[3], values[4], values[5])


func cmd_actor_message_versioned(context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## White's words first, then Black's.
	var black: bool = field.data.id in [RomRegistry.BLACK, RomRegistry.BLACK2]
	return balloon(context, OWN_BANK, values[1 + int(black)], values[3], values[4], values[5])


func cmd_actor_message_close(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return _shrink()


func _shrink() -> bool: ## A balloon goes back to whom it belongs to.
	if open_window != &"balloon":
		return true
	open_window = &""
	return ask({"kind": "close_window", "window": &"balloon"})


func cmd_message_window_close_all(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	if open_window != &"balloon":
		_close(open_window)
	return _shrink()


func cmd_trainer_say_message(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	if open_window == &"balloon":
		return true
	var trainer: int = values[0] + (SPECIAL_WORDS if host.target != null and host.target.script_id == SPECIAL_TRAINER else 0)
	var actor: int = values[2] if field.actor(values[2]) != null else PLAYER
	return say(&"balloon", host.fill(Gen5TrainerWords.of(field.data.id, field.files, trainer, values[1])), {"actor": actor, "place": Place.AUTO,
			"frame": Frame.NORMAL, "tail": false})


func cmd_message_place_sign(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return say(&"sign", text_of(context, OWN_BANK, values[0]), {"type": values[1]})


func cmd_message_place_sign_font4(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return say(&"sign", text_of(context, OWN_BANK, values[0]), {"type": values[1], "font": 4})


func do_message_place_sign_close(_values: PackedInt32Array) -> void:
	_close(&"sign")


func cmd_checker_message(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return say(&"checker", text_of(context, OWN_BANK, values[0]), {"at": Vector2i(values[1], values[2]), "type": values[3]})


func do_checker_message_close(_values: PackedInt32Array) -> void:
	_close(&"checker")


func cmd_message_wait_advance(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	return true if open_window in [&"", &"sign", &"checker"] else ask({"kind": "wait_key", "window": open_window})


func do_money_window_display(values: PackedInt32Array) -> void:
	field.put({"kind": "money", "at": Vector2i(values[0] - 9, values[1]), "money": state.money})


func do_money_window_update(_values: PackedInt32Array) -> void:
	field.put({"kind": "money", "money": state.money})


func do_money_window_close(_values: PackedInt32Array) -> void:
	field.put({"kind": "close_money"})


func cmd_yes_no_window(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## 0 for yes, 1 for no.
	return ask({"kind": "yes_no"}, [values[0]])


func _begin_list(values: PackedInt32Array, bank: int, right: bool) -> bool:
	_list = {"kind": "list", "at": Vector2i(values[0], values[1]), "cursor": values[2], "cancel": values[3] & CANCELS != 0, "low": values[3] > CANCELS,
			"right": right, "rows": [], "helps": [], "values": []}
	_list["bank"] = bank
	_list["into"] = values[4]
	return true


func cmd_list_menu_init_common(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool: ## Its rows are in the bank of all lists.
	return _begin_list(values, SHARED_LISTS[field.family], false)


func cmd_list_menu_anchor_top_left(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _begin_list(values, context.bank, false)


func cmd_list_menu_anchor_top_right(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return _begin_list(values, context.bank, true)


func do_list_menu_add(values: PackedInt32Array) -> void:
	add_row(_list_text(values[0]), values[2], _list_text(values[1]) if values[1] != 0xFFFF else "")


func add_row(text: String, value: int, help: String = "") -> void:
	(_list.rows as Array).append(text)
	(_list.helps as Array).append(help)
	(_list.values as Array).append(value)


func _list_text(message: int) -> String:
	return host.text(_list.bank, message)


func cmd_list_menu_show(_context: Gen5ScriptContext, _values: PackedInt32Array) -> bool:
	var row: Dictionary = _list.duplicate()
	var into: int = row.into
	row.erase("into")
	row.erase("bank")
	field.ask(row, func(answer: Variant) -> void:
		host.set_variable(into, int(row.values[answer]) if answer is int and int(answer) >= 0 else CANCELLED))
	return hold(func() -> bool: return not field.asking)


func cmd_list_menu_show2(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return cmd_list_menu_show(context, values)
