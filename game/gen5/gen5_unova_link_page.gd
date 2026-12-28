class_name Gen5UnovaLinkPage
extends Gen5KeySystemPage
## The sequels' Unova Link from its first menu (`KeySystem_SequenceTop`): the Key System, and the Memory Link (`data_convert_flow.c`) with a journey through
## Black or White in another save of this device. What a Nintendo 3DS would send is left out.

const PICTURE: StringName = &"data_convert"
enum Drawn { BACK_COLOURS = 2, FRONT_COLOURS, BACK_TILES = 6, FRONT_TILES, BACK_MAP = 10, FRONT_MAP }
const BACK_ROWS := Vector2i(9, 3) ## Where colours go, and how many.
const FRONT_ROWS := Vector2i(13, 1)
const SHEET := Rect2i(2, 4, 28, 16)
const QUESTION := Rect2i(2, 4, 28, 12)
const ANSWER := Rect2i(21, 19, 10, 4)
const HELPS: Array[Text] = [Text.KEYS_HELP, Text.MEMORIES_HELP, Text.MENU_BACK_HELP]
const LONG: int = 180 ## Vertical blanks that the other console is told how to answer.

var _memories: Gen5MemoryLink


func _init(game_data: GameData, game_state: Gen4State, zone: int = -1, parent: int = -1) -> void:
	super(game_data, game_state, zone, parent)
	_memories = Gen5MemoryLink.new(state)
	_from = Tone.MENU
	_tone = Tone.MENU
	_show_tone()


func _menu() -> void:
	var at: int = 0
	while at != 2:
		_entitle(Text.MENU)
		at = await _pick([Text.MENU_KEYS, Text.MENU_MEMORIES, Text.MENU_BACK], at, func(row: int) -> int: return HELPS[row])
		if at == 2:
			return
		_turn_to(Tone.KEYS if at == 0 else Tone.MEMORIES)
		if at == 0:
			_entitle(Text.KEY_SYSTEM)
			await super()
		else:
			await _memory_menu()
		_turn_to(Tone.MENU)


func _memory_menu() -> void:
	var chosen: Text = Text.WIRELESS
	while chosen != Text.LINK_BACK:
		_entitle(Text.LINK)
		var rows: Array[Text] = [Text.WIRELESS, Text.WIFI, Text.LINK_BACK]
		if not _memories.listed().is_empty():
			rows.insert(2, Text.LIST)
		var help: Callable = func(row: int) -> int: return Text.LINK_HELP + (row if row < 2 else row + 4 - rows.size())
		chosen = rows[await _pick(rows, rows.find(chosen), help)]
		match chosen:
			Text.WIRELESS: await _link()
			Text.WIFI: await _told(_texts[Text.NO_WIFI])
			Text.LIST: await _list()


func _list() -> void:
	_entitle(Text.LIST_TITLE)
	var memories: Array[int] = _memories.listed()
	var rows: Array[String] = []
	var told: Array[int] = []
	for memory: int in memories:
		if _memories.was_told(memory):
			told.append(rows.size())
		rows.append(_texts[Text.MEMORY + memory])
	rows.append(_texts[Text.LIST_BACK])
	var at: int = 0
	while true:
		at = await _choose(rows, at, told)
		if at == memories.size():
			return
		await _told(_texts[Text.MEMORY_HELP + memories[at]])


func _link() -> void: ## `DataConvert_SequenceWireless`
	var box: Gen5Window = _box(top, TALK)
	var wished: bool = await _wants(box, Text.LAUNCH_WIRELESS)
	Gen4Talk.drop(box)
	var others: Array[Gen4Peer] = await _neighbours([RomRegistry.BLACK, RomRegistry.WHITE]) if wished else ([] as Array[Gen4Peer])
	if others.is_empty():
		return
	_draw_consoles()
	box = _box(top, SHEET, Gen4Text.filled(_texts[Text.INSERT], {0: "%05d" % (state.trainer_id & 0xFFFF)}))
	if await _dial(box, LONG if others[0] != null else 0):
		_fill(box, _texts[Text.LINKING])
		await _dial(box, ANSWERS, false)
		await _join(box, Gen5MemoryLink.summary(others[0].state))
	else:
		Gen4Talk.drop(box)
	bottom.drop(Layer.TALK)
	bottom.drop(Layer.PICTURE)


func _join(box: Gen5Window, journey: Dictionary) -> void:
	var line: Text = Text.NOT_LINKED
	var sure: bool = _memories.is_same(journey)
	if not sure:
		Gen4Talk.drop(box)
		box = _box(top, QUESTION)
		sure = await _wants(box, Text.NOT_THE_SAME, ANSWER)
	if sure:
		line = Text.SOMETHING_NEW if _memories.link(journey) else Text.LINKED
	await _say(box, _texts[line])
	Gen4Talk.drop(box)


func _draw_consoles() -> void: ## Two of them, with what to do.
	bottom.colours.load(files, PICTURE, Drawn.BACK_COLOURS, BACK_ROWS.x, BACK_ROWS.y, BACK_ROWS.x)
	bottom.colours.load(files, PICTURE, Drawn.FRONT_COLOURS, FRONT_ROWS.x, FRONT_ROWS.y, FRONT_ROWS.x)
	paint(bottom, Layer.PICTURE, PICTURE, Drawn.BACK_TILES, Drawn.BACK_MAP, 2)
	paint(bottom, Layer.TALK, PICTURE, Drawn.FRONT_TILES, Drawn.FRONT_MAP)
