class_name Gen5CatchPage
extends Gen5PokedexScreen

## After a catch (`zukan_toroku.c`): the Pokédex's entry the first time, and whether to give a nickname. It answers `{"named": bool}`.

const COVER := Vector3i(7, 0x11, 0x28) ## Colours, tiles and map.
const COVER_LAYER: int = Gen5Talk.TALK_LAYER
const FADE: int = 24
const DELAY: int = 15 ## Vertical blanks, as all that follows.
const HIDDEN := Rect2i(0, 8, 100, 128) ## Where the picture is black at first, less by a line at each.
const REVEAL: int = 120
const PICTURE_TO := Vector2i(128, 72)
const SLIDE_TICKS: int = 79
const DARKENING: int = 4 ## For a sixteenth.
const DARK_AT: int = DARKENING * WHOLE
const GLOW := Vector2i(1, 5) ## The colours that come and go, of the entry's second row, and how many.
const TITLE_AREA := Rect2i(2, 0, 28, 3)
const TITLE_Y: int = 5
const TITLE: int = 144
const BOX_WAIT: int = 60
const ASK: int = 175
const OF_N: int = 176 ## The sequels alone, which have what follows one later.
const SENT: Array[int] = [176, 177] ## The next is for who knows Amanita.
const KNOWS_AMANITA: Array[int] = [0x96D, 0x96B] ## Flags.

var mon: Dictionary
var _first: bool
var _sent: Callable
var _entry: Gen5PokedexEntry
var _plain := Gen4Palette.new() ## The upper backgrounds' colours without the darkness over them.
var _dark: int = 0
var _glow: Gen5Blink
var _shadow: Control
var _ready_to_go: bool = false
var _talk: Gen5Talk
var _panel: Gen5BattlePanel
var _still_pad := Gen4Pad.new()


## [param sent] is handed its name and answers what is said of the box it goes to, not valid when it joins the party.
func _init(game_data: GameData, game_state: Gen4State, caught: Dictionary, first: bool, sent: Callable = Callable()) -> void:
	super(game_data, game_state)
	mon = caught
	_first = first
	_sent = sent
	texts = data.gen4_text(DETAIL_BANK[int(later)])
	_entry = Gen5PokedexEntry.new(self, top, 0)
	_entry.show(mon, true)
	window(top, Gen5PokedexEntry.FRONT, TITLE_AREA, Gen5PokedexEntry.TEXT_INK, Gen5PokedexEntry.INK_ROW).write_centred(font, texts[TITLE], TITLE_Y)
	_plain.put(top.colours.bytes)
	var row: int = Gen4Palette.ROW
	var sets: Array = [1, 2].map(func(number: int) -> PackedByteArray: return _plain.bytes.slice((number * row + GLOW.x) * 4, (number * row + GLOW.x + GLOW.y) * 4))
	_glow = Gen5Blink.new(_plain, row + GLOW.x, sets[0], sets[1])
	if first:
		_shadow = _put_shadow()
	else:
		_entry.picture.position = PICTURE_TO
		_cover()
	_talk = Gen5Talk.new(self, state.options)
	_talk.ticks = Gen4StorageClock.TICKS
	_talk.text_x = 0
	_talk.by_touch = true
	_panel = Gen5BattlePanel.new(self)
	fade(DARK, 0, FADE)


## The [param caught] of a battle's results over a page that is dark by now, its name if it is to have one, and then [param then].
static func after_battle(over: Gen4Page, game_state: Gen4State, caught: Dictionary, then: Callable) -> void:
	if caught.is_empty():
		then.call()
		return
	var sent: Callable = _box_message(over.data, game_state, caught)
	var first: bool = not Gen5Dex.new(over.files, game_state).has(int(caught["species"]), true)
	over.open(Gen5CatchPage.new(over.data, game_state, caught, first, sent), func(result: Dictionary) -> void:
		if not result["named"]:
			then.call()
			return
		var named: Dictionary = {"mon": caught, "by_pen": by_pen}
		if sent.is_valid():
			named["message"] = sent
		over.open(Gen5NamingPage.new(over.data, game_state, Gen5NamingPage.Kind.MON, named), func(given: Dictionary) -> void:
			if given["changed"]:
				caught["nickname"] = given["name"]
				Gen5Counts.add(Gen5Layout.family(over.data.id), game_state, Gen5Counts.Id.NAMED)
			then.call()))


static func _box_message(game_data: GameData, game_state: Gen4State, caught: Dictionary) -> Callable:
	var box: int = game_state.free_box()
	if game_state.party.size() < Gen4State.MOST_PARTY or box < 0:
		return Callable()
	var pair: int = int(Gen5Layout.family(game_data.id) == Gen5Layout.SECOND)
	var text: String = game_data.gen4_text(DETAIL_BANK[pair])[SENT[pair] + int(game_state.flag(KNOWS_AMANITA[pair]))]
	var called: String = Gen5Storage.called(game_data, game_state)[box]
	return func(name: String) -> String: return Gen4Text.filled(text, {0: name if name != "" else String(caught["nickname"]), 1: called})


func numbers_national() -> bool:
	return state.has_national_dex()


func step(buttons: Gen4Pad) -> void:
	if buttons.touched:
		by_pen = true
	elif not buttons.pressed.is_empty():
		by_pen = false
	_ready_to_go = _ready_to_go or buttons.touched or buttons.hit(PokeButton.A) or buttons.hit(PokeButton.B)
	super(buttons)
	_talk.step(buttons)
	_still_pad.held = buttons.held
	_still_pad.touch = buttons.touch
	for now: Gen4Pad in [buttons, _still_pad]:
		_panel.tick(now)


func _move() -> void:
	if _glow != null:
		_drift += 1
		if _drift % DRIFT == 0:
			top.layer(Gen5PokedexEntry.BACK).scroll.x += 1
		_glow.step()
	top.colours.dim(0, _plain.bytes.size() / 4, _dark, _plain.bytes)


func close() -> void:
	_talk.close()
	_panel.close()
	super()


func _live() -> void:
	await clock.until(_still)
	if _first:
		await _show_entry()
	else:
		_cry()
	leave({"named": await _ask()}, DARK, FADE)


func _cry() -> void:
	sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon.get("form", 0))})


func _show_entry() -> void:
	_ready_to_go = false
	await clock.steps(DELAY / Gen4StorageClock.TICKS)
	clock.play(REVEAL, func(tick: int) -> void: _shadow.size.y = HIDDEN.size.y - tick)
	await clock.settled()
	Gen4Talk.drop(_shadow)
	_cry()
	await clock.until(func() -> bool: return _ready_to_go)
	clock.play(SLIDE_TICKS, func(tick: int) -> void: _entry.picture.position.x = mini(Gen5PokedexEntry.PICTURE_AT.x + tick, PICTURE_TO.x))
	clock.play(DARK_AT * 2, func(tick: int) -> void:
		_dark = WHOLE - absi(DARK_AT - tick) / DARKENING
		if tick == DARK_AT:
			_cover())
	await clock.settled()


func _put_shadow() -> Control: ## The picture in black, over itself.
	var out := Control.new()
	out.clip_contents = true
	out.position = HIDDEN.position
	out.size = HIDDEN.size
	top.add_child(out)
	var black := Gen4Sprite.new()
	black.show_cells(_entry.picture.cells)
	black.palette = Gen4Palette.new(Gen4Palette.ROW)
	black.flip_x = _entry.picture.flip_x
	black.position = Vector2(Gen5PokedexEntry.PICTURE_AT - HIDDEN.position)
	out.z_index = _entry.picture.z_index + 1
	out.add_child(black)
	return out


func _cover() -> void: ## In the entry's place, behind the picture.
	_glow = null
	_entry.strip()
	for number: int in [Gen5PokedexEntry.BACK, Gen5PokedexEntry.MIDDLE, Gen5PokedexEntry.FRONT]:
		top.drop(number)
	_plain.load(files, ARCHIVE, member(COVER.x), 0, 1)
	put(top, COVER_LAYER, COVER.y, COVER.z)


func _ask() -> bool: ## Whether it is to have a name of its own.
	var strange: bool = later and mon.get("of_n", false)
	await _say(Gen4Text.filled(texts[OF_N if strange else ASK], {0: String(data.species(int(mon["species"]))["name"])}))
	if strange:
		await clock.until(func() -> bool: return pad.down(PokeButton.A) or pad.down(PokeButton.B) or pad.touch != Gen4Pad.NO_TOUCH)
		sound(&"SEQ_SE_MESSAGE")
	else:
		Gen5BattlePanel.by_keys = not by_pen
		var choices: PackedStringArray = data.gen4_text(Gen5Talk.YES_NO[int(later)])
		var given: Dictionary = await _panel.ask({"kind": "yes_no", "choices": [choices[0], choices[1]]})
		by_pen = not Gen5BattlePanel.by_keys
		if given["yes"]:
			return true
	if _sent.is_valid():
		await _say(_sent.call(""))
		await clock.steps(BOX_WAIT / Gen4StorageClock.TICKS)
	return false


func _say(text: String) -> void:
	_talk.tell(text, true, Gen5Window.Edge.SYSTEM)
	await clock.until(func() -> bool: return not _talk.printing())
