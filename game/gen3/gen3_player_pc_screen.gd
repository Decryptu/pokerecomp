class_name Gen3PlayerPcScreen
extends Gen3PcPage # player_pc.c: the player's own PC over the field, in the bedroom with option `bedroom`, else in a Pokémon Center.

const MENU_AT := Vector2i(1, 1)
const MENUS: Dictionary = { # Each menu's cells across; Emerald fits them to their text. `mail` is the mailbox's title, its list and that list's first row.
	&"ruby": {"top": 9, "storage": 10, "letter": 11, "title": Rect2i(1, 1, 7, 2), "mail": Rect2i(21, 1, 8, 18), "first": 8, "up": Vector2i(200, 8), "down": Vector2i(200, 152)},
	&"firered": {"top": 13, "storage": 14, "letter": 15, "title": Rect2i(1, 1, 10, 2), "mail": Rect2i(19, 1, 10, 18), "first": 10, "up": Vector2i(194, 12), "down": Vector2i(194, 148)},
	&"emerald": {"title": Rect2i(1, 1, 8, 2), "mail": Rect2i(21, 1, 8, 18), "first": 9, "up": Vector2i(200, 12), "down": Vector2i(200, 148)},
}
const YES_NO: Dictionary = {&"ruby": Rect2i(21, 9, 5, 4)}
const STORAGE: Dictionary = { # The item storage's rows and what the dialogue box says about each.
	"withdraw": ["pc_withdraw_item", "pc_take_out"], "deposit": ["pc_deposit_item", "pc_store"], "toss": ["pc_toss_item", "pc_throw_away"], "leave": ["cancel", "pc_go_back"],
}
const MAIL_ROWS: int = 8

var _storage: Array[String] = []


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	events.pc_away = not options.get("bedroom", false)
	_storage.assign(STORAGE.keys())
	if engine == &"firered":
		_storage.erase("toss")
	list = Gen3ListMenu.new(1, 1, Vector2i.ZERO, engine != &"ruby")
	_ask()


func _ask() -> void:
	help_for = Gen3HelpTopics.Context.NONE
	windows.clear()
	tell(words("pc_what"), _open_top)


func _open_top() -> void:
	var rows: Array[String] = ["item_storage", "mailbox", "turn_off"]
	if options.get("bedroom", false) and engine != &"firered":
		rows.insert(2, "decoration")
	_menu("top", rows.map(func(row: String) -> String: return words("pc_%s" % row)), _run_top.bind(rows))


func _run_top(row: int, rows: Array[String]) -> void:
	close(&"menu")
	var chosen: String = "turn_off" if row == CANCELLED else rows[row]
	match chosen:
		"item_storage": _open_storage(0)
		"mailbox": _open_mailbox()
		"decoration": _decorate()
		_: finish({"action": "close"})


func _menu(kind: String, labels: Array, then: Callable, settings: Dictionary = {}) -> void:
	var width: int = int(MENUS[engine].get(kind, 0))
	if width == 0:
		width = menu_width(labels.map(func(label: String) -> int: return font.width(label)).max())
	settings.merge({"wrap": engine == &"ruby" or engine == &"emerald" and labels.size() > 3})
	choose(&"menu", Rect2i(MENU_AT, Vector2i(width, labels.size() * 2)), labels, then, settings)


static func menu_width(pixels: int) -> int: # `ConvertPixelWidthToTileWidth`.
	return (pixels + 9) / 8 + 1


func _open_storage(at: int) -> void: # `InitItemStorageMenu`.
	help_for = Gen3HelpTopics.Context.PC_ITEMS if events.pc_away else Gen3HelpTopics.Context.BEDROOM_ITEMS
	_menu("storage", _storage.map(func(row: String) -> String: return words(_storage_label(row))), _run_storage,
		{"cursor": at, "wrap": engine != &"firered", "moved": func(row: int) -> void: show_line(words(STORAGE[_storage[row]][1]))})


func _storage_label(row: String) -> String:
	return "exit" if row == "leave" and engine == &"ruby" else String(STORAGE[row][0])


func _run_storage(row: int) -> void:
	var chosen: String = "leave" if row == CANCELLED else _storage[row]
	match chosen:
		"deposit": _deposit()
		"leave": _ask()
		_: _open_items(chosen == "toss")


func _deposit() -> void:
	var asked: Dictionary = {"mode": "deposit"}
	var page: Gen3Screen = hosted(&"bag", asked)
	nest(page if page != null else Gen3BagScreen.new(data, events, page_options(asked)), func(_answer: Dictionary) -> void: resume(_open_storage.bind(1)))


func _open_items(toss: bool) -> void: # FireRed's list is a page of its own behind a fade; the others open it over the field.
	if events.bag.pc_contents().is_empty():
		close(&"menu")
		tell(words("pc_no_items"), _open_storage.bind(0))
		return
	var asked: Dictionary = page_options({"toss": toss, "backdrop": options.get("backdrop"), "open_screen": options.get("open_screen", Callable())})
	var back: Callable = _open_storage.bind(_storage.find("toss" if toss else "withdraw"))
	if engine == &"firered":
		nest(Gen3KantoItemPcScreen.new(data, events, asked), func(_answer: Dictionary) -> void: resume(back))
	else:
		close(&"menu")
		_child = Gen3ItemPcScreen.new(data, events, asked)
		_child_done = func(_answer: Dictionary) -> void: back.call()


func _decorate() -> void: # `DoPlayerRoomDecorationMenu` is the host's; without one the choice is refused.
	var page: Gen3Screen = hosted(&"decoration", {})
	if page != null:
		close(&"menu")
		hush()
		_child = page
		_child_done = func(_answer: Dictionary) -> void:
			options["backdrop"] = (page as Gen3MenuScreen).options.get("backdrop")
			_ask()
		return
	effect("failure")
	if events.decorations.is_empty():
		tell(words("pc_no_decorations"), _ask)
	else:
		_ask()


func _open_mailbox() -> void: # `PlayerPC_Mailbox`.
	if events.mailbox.is_empty():
		tell(words("mailbox_empty"), _ask)
		return
	list = Gen3ListMenu.new(events.mailbox.size() + 1, MAIL_ROWS, Vector2i.ZERO, engine != &"ruby")
	help_for = Gen3HelpTopics.Context.PC_MAILBOX if events.pc_away else Gen3HelpTopics.Context.BEDROOM_MAILBOX
	_show_letters()


func _show_letters() -> void: # `Mailbox_DrawMailboxMenu`.
	windows.clear()
	hush()
	list.resize(events.mailbox.size() + 1, MAIL_ROWS)
	var place: Dictionary = MENUS[engine]
	var title: Gen3MenuWindow = open(&"title", place["title"])
	if engine == &"ruby":
		title.text(Vector2i.ZERO, words("pc_mailbox"))
	else:
		title.text_centered(Vector2i(0, metrics["top"]), title.area.size.x * 8, words("pc_mailbox"))
	open(&"mail", place["mail"])
	arrows = place
	_draw_letters()
	task(_browse_letters)


func _draw_letters() -> void:
	var window: Gen3MenuWindow = windows[&"mail"]
	var first: int = MENUS[engine]["first"]
	window.clear()
	for line: int in list.shown:
		var row: int = list.scroll + line
		var name: String = String(events.mailbox[row]["name"]) if row < events.mailbox.size() else words("cancel")
		window.text(Vector2i(metrics["left"], first + line * ROW), name)
	draw_cursor(window, Vector2i(0, first + list.row * ROW), window.area.size.x * 8)


func _browse_letters() -> void: # `Mailbox_ProcessInput`.
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		windows.clear()
		arrows = {}
		if PokeButton.B in pressed or list.at() == events.mailbox.size():
			_ask()
		else:
			tell(words("mailbox_what", {1: String(_letter()["name"]).strip_edges()}), _open_letter)
	elif step_list():
		_draw_letters()


func _letter() -> Dictionary:
	return events.mailbox[list.at()]


func _open_letter() -> void: # `gMailboxMailOptions`.
	_menu("letter", [words("read"), words("mailbox_move"), words("give"), words("cancel" if engine != &"firered" else "exit")], _run_letter, {"wrap": true})


func _run_letter(row: int) -> void:
	match row:
		0: _read()
		1: _return_to_bag()
		2: _give()
		_: _show_letters()


func _read() -> void: # The host shows a letter; without one the list comes back.
	var page: Gen3Screen = hosted(&"mail", {"letter": _letter(), "pc_away": events.pc_away})
	if page == null:
		effect("failure")
		_show_letters()
		return
	nest(page, func(_answer: Dictionary) -> void: resume(_show_letters))


func _return_to_bag() -> void: # `Mailbox_DoMailMoveToBag`: the letter loses its text.
	if engine == &"ruby":
		_redden(1)
	tell(words("mailbox_lost"), yes_no.bind(func() -> void:
		if events.bag.add(int(_letter()["item"]), 1):
			Gen3Mailbox.remove(events, list.at())
			tell(words("mailbox_returned"), _show_letters)
		else:
			tell(words("mailbox_bag_full"), _show_letters), _show_letters, YES_NO.get(engine, metrics["yes_no"])))


func _redden(row: int) -> void:
	var window: Gen3MenuWindow = windows[&"menu"]
	window.box = Rect2i()
	window.text(Vector2i(0, row * ROW), words("mailbox_move"), pair(window.palette, Gen3ItemPcScreen.RED))


func _give() -> void: # `ChooseMonToGiveMailFromMailbox`; the party's page puts the letter in the Pokémon's hands.
	if events.party.is_empty():
		tell(words("no_pokemon"), _show_letters)
		return
	var asked: Dictionary = {"mode": "give_mail", "letter": _letter()}
	var page: Gen3Screen = hosted(&"party", asked)
	nest(page if page != null else Gen3PartyScreen.new(data, events, page_options(asked)), func(answer: Dictionary) -> void:
		if answer.get("action", "") == "given":
			Gen3Mailbox.remove(events, list.at())
		resume(_show_letters))
