class_name Gen4RecordMixPage
extends Gen4RoutinePage ## Record mixing for two, as its leader sees it (`ov59_021D0D80.c`, HeartGold's `overlay_73.s`): what is exchanged is in both saves before the page says so.

enum Entry { ID = 1, READY, ALL_RIGHT, CANCEL, CANCELED, MIXING = 12, MIXED, DISBAND, SEEKING = 17, UNDER_WAY, NEXT = 21, QUIT }
enum Layer { WORDS, PICTURE }
enum Machine { WAITS = 0, WORKS = 37 }
enum Look { UP, DOWN, AWAY }
const TEXTS: Dictionary[StringName, int] = {&"diamond": 482, &"platinum": 533, &"heartgold": 422}
const ARCHIVE: StringName = &"record"
const MEMBERS: Dictionary = {"tiles": 2, "map": 3, "sprite_colours": 1, "sprites": 12, "look_colours": 7, "looks": 9}
const JOHTO_MEMBERS: Dictionary = {"tiles": 1, "map": 2, "sprite_colours": 7, "sprites": 8, "look_colours": 11, "looks": 12}
const JOHTO_BUTTONS: int = 3
const JOHTO_HEAD: int = 4 ## Its colours, tiles and map.
const PLACES: Array[Vector2i] = [Vector2i(204, 84), Vector2i(204, 53), Vector2i(233, 72)] ## The machine's, the leader's and the other player's.
const JOHTO_PLACES: Array[Vector2i] = [Vector2i(84, 104), Vector2i(85, 72), Vector2i(114, 88)]
const OWN_LOOK: int = 38
const OTHER_LOOK: int = 29
const OTHER_ROW: int = 8
const LOOK_AT: int = 61 * Nds2d.TILE_PIXELS
const LOOK: int = 48 * Nds2d.TILE_PIXELS
const WORDS_ROW: Array[int] = [15, 9]
const TITLE := Rect2i(3, 1, 26, 2)
const NAMES: Array[Rect2i] = [Rect2i(2, 6, 16, 11), Rect2i(8, 7, 16, 11)]
const TALK: Array[Rect2i] = [Rect2i(2, 19, 27, 4), Rect2i(2, 1, 27, 4)]
const LINE: int = 18
const ID_X: int = 70
const ANSWERS := Vector2i(23, 13)
const JOHTO_ANSWERS := Vector4i(25, 6, 0x1F, 14)
const BUTTONS: Array[Rect2i] = [Rect2i(16, 20, 8, 4), Rect2i(24, 20, 8, 4)] ## NEXT and QUIT.
const PULSE: Array[Vector2i] = [Vector2i(8, 2), Vector2i(8, 3), Vector2i(8, 4), Vector2i(24, 0)] ## How many frames, and the colours' row.
const COME: StringName = &"SEQ_SE_DP_TELE2"
const HUM: StringName = &"SEQ_SE_DP_F209"
const PRESSED: Array[int] = [1500, 2368]
const FADE_OUT: int = 16 ## `FADE_TYPE_CIRCLE_OUT`
const FADE_STEPS: int = 16
const COMING: int = 30 ## Steps the other player takes, and the exchange.
const MIXING: int = 150
const CLOSING: Array[int] = [45, 60]
const PHOTOS: int = 11
const SCORES: Dictionary[StringName, int] = {&"diamond": 20, &"platinum": 20, &"heartgold": 19}

var state: Gen4State
var peer: Gen4Peer
var store: Callable
var _johto: int
var _texts: PackedStringArray
var _board: Gen4Surface ## The machine and who stands around it.
var _head: Gen4Surface
var _box: Gen4Window
var _title: Gen4Window
var _names: Gen4Window
var _sprites: Array[Gen4Sprite] = []
var _mixing: bool = false
var _pulse := Vector2i.ZERO ## Which of [constant PULSE], and its frames.
var _angle: int = 0


func _init(game_data: GameData, game_state: Gen4State, other: Gen4Peer, writer: Callable) -> void:
	super(game_data)
	state = game_state
	peer = other
	store = writer
	_johto = int(Gen4Layout.family(data.id) == &"heartgold")
	_texts = data.gen4_text(TEXTS[Gen4Layout.family(data.id)])
	_board = bottom if _johto else top
	_head = top
	_paint()
	_make_sprites()
	_title = _head.window(Layer.WORDS, TITLE, WORDS_ROW[_johto])
	_names = _head.window(Layer.WORDS, NAMES[_johto], WORDS_ROW[_johto])
	_entitle(Entry.SEEKING)


func step(pad: Gen4Pad) -> void:
	_go_on(pad)
	_board.step_sprites()
	if _mixing:
		_glow()


func _run() -> void:
	wipe(false, FADE_OUT + 1, FADE_STEPS)
	_join(0)
	await _wait(COMING)
	_join(1)
	var mixed: bool = await _agreed() and await _mix()
	if not mixed:
		await _tell(Entry.CANCELED)
	await _wait(CLOSING[int(mixed)])
	wipe(true, FADE_OUT, FADE_STEPS, 1, false, finish.bind({"mixed": mixed}))


func _agreed() -> bool:
	while true:
		await _tell(Entry.READY)
		if await _goes_on():
			if await _ask(Entry.ALL_RIGHT):
				return true
		elif await _ask(Entry.CANCEL) and await _ask(Entry.DISBAND):
			return false
	return false


func _goes_on() -> bool: ## `ov59_021D1864`
	while true:
		await stepped
		for button: int in 2:
			if _pad.hit([PokeButton.A, PokeButton.B][button]) or _johto and _pad.touched_in(Rect2i(BUTTONS[button].position * Nds2d.TILE, BUTTONS[button].size * Nds2d.TILE)):
				if _johto:
					sound(PRESSED[button])
					_show_button(button, Look.DOWN)
				return button == 0
	return false


func _mix() -> bool:
	_entitle(Entry.UNDER_WAY)
	_sprites[0].play(Machine.WORKS)
	_mixing = true
	sound(HUM)
	await _tell(Entry.MIXING)
	await _wait(MIXING)
	var done: bool = exchange(data, state, peer, store)
	_mixing = false
	sounds.append({"kind": "stop_sound", "id": HUM})
	_sprites[0].play(Machine.WAITS)
	if done:
		await _tell(Entry.MIXED)
	return done


static func exchange(data: GameData, state: Gen4State, peer: Gen4Peer, store: Callable) -> bool: ## False when a save could not be written: then nothing happened.
	return peer.settle(state, store, func() -> void:
		for one: Gen4State in [state, peer.state]:
			Gen4RecordGroups.new(one)
		var own: Gen4State = Gen4State.from_dict(state.to_dict())
		_receive(data, state, peer.state)
		_receive(peer.data, peer.state, own))


static func _receive(data: GameData, state: Gen4State, from: Gen4State) -> void: ## `ov59_021D313C`
	var family: StringName = Gen4Layout.family(data.id)
	Gen4RecordGroups.new(state).receive(Gen4RecordGroups.new(from))
	if family != &"heartgold":
		_receive_photo(state, from)
		Gen4Television.new(state).receive(Gen4Television.new(from))
	Gen4Rankings.receive(state, Gen4Rankings.entries(from))
	Gen4Journal.join(state, Gen4Journal.Meeting.MIXED_RECORDS)
	Gen4FieldRecords.score(state, family, SCORES[family])


static func _receive_photo(state: Gen4State, from: Gen4State) -> void: ## `ImageClips_AddReceivedDressUpPhotos`: after the player's own.
	var sent: Array = from.extra.get("dress_up_photos", [])
	var kept: Array = state.extra.get("dress_up_photos", [])
	if sent.is_empty() or (sent[0] as Dictionary).is_empty() or sent[0] in kept:
		return
	kept = (kept.slice(0, 1) if not kept.is_empty() else [{}]) + [sent[0].duplicate(true)] + kept.slice(1)
	state.extra["dress_up_photos"] = kept.slice(0, PHOTOS)


func _paint() -> void:
	var members: Dictionary = JOHTO_MEMBERS if _johto else MEMBERS
	_board.colours.load(files, ARCHIVE, 0)
	_board.layer(Layer.PICTURE).load_tiles(files, ARCHIVE, members["tiles"])
	_board.layer(Layer.PICTURE).load_map(files, ARCHIVE, members["map"])
	if not _johto:
		paint_unavailable()
		return
	_head.colours.load(files, ARCHIVE, JOHTO_HEAD)
	_head.layer(Layer.PICTURE).load_tiles(files, ARCHIVE, JOHTO_HEAD + 1)
	_head.layer(Layer.PICTURE).load_map(files, ARCHIVE, JOHTO_HEAD + 2)
	for button: int in 2:
		_show_button(button, Look.UP)
		var words: Gen4Window = _board.window(Layer.WORDS, Rect2i(BUTTONS[button].position + Vector2i(0, 1), Vector2i(8, 2)), WORDS_ROW[_johto])
		words.colours(4, 1, 0)
		words.write_centred(Gen4Font.of(data, Gen4Font.BUTTONS_HEARTGOLD), _texts[Entry.NEXT + button])


func _show_button(button: int, how: Look) -> void: ## `ov73_021E71E4`
	var size: Vector2i = BUTTONS[button].size
	_board.layer(Layer.PICTURE).copy_map(Nds2d.screen(files.unpacked(ARCHIVE, JOHTO_BUTTONS))["entries"], size.x, Rect2i(Vector2i(0, how * size.y), size), BUTTONS[button].position)


func _make_sprites() -> void:
	var members: Dictionary = JOHTO_MEMBERS if _johto else MEMBERS
	var places: Array[Vector2i] = JOHTO_PLACES if _johto else PLACES
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, members["sprites"], members["sprites"] + 1, members["sprites"] + 2)
	var look: int = (Gen4ScriptNames.LOOKS[0] + Gen4ScriptNames.LOOKS[1]).find(Gen4ScriptNames.chosen_look(peer.state))
	var looks: PackedByteArray = Nds2d.characters(files.unpacked(ARCHIVE, members["looks"]))["pixels"]
	cells.pixels = cells.pixels.slice(0, LOOK_AT) + looks.slice(look * LOOK, (look + 1) * LOOK) + cells.pixels.slice(LOOK_AT + LOOK)
	_board.sprite_colours.load(files, ARCHIVE, members["sprite_colours"])
	_board.sprite_colours.load(files, ARCHIVE, members["look_colours"], OTHER_ROW, 1, look)
	for index: int in places.size():
		var sprite: Gen4Sprite = _board.sprite(cells, [Machine.WAITS, OWN_LOOK + 2 * state.gender, OTHER_LOOK][index], places[index], 1, 100 if index == 0 else index)
		sprite.speed = Gen4Sprite.SPEED
		sprite.visible = index == 0
		_sprites.append(sprite)


func _join(who: int) -> void: ## `ov59_021D26E8` and `ov59_021D2418`
	var player: Gen4State = [state, peer.state][who]
	_sprites[who + 1].visible = true
	_sprites[who + 1].play([OWN_LOOK + 2 * state.gender, OTHER_LOOK][who], true)
	sound(COME)
	_names.colours(2 - who, 3, 0)
	_names.write(Gen4Font.of(data), player.player_name, 5, 1 + who * LINE)
	_names.write(Gen4Font.of(data), Gen4Text.filled(_texts[Entry.ID], {0: "%05d" % (player.trainer_id & 0xFFFF)}), ID_X, 1 + who * LINE)


func _entitle(entry: Entry) -> void:
	_title.fill(0)
	_title.colours(1, 4, 0)
	_title.write_centred(Gen4Font.of(data, Gen4Font.MESSAGE), _texts[entry], 1)


func _glow() -> void: ## `ov59_021D109C`, twice a step.
	for frame: int in 2:
		_pulse.y += 1
		if _pulse.y > PULSE[_pulse.x].x + 1:
			_pulse = Vector2i((_pulse.x + 1) % PULSE.size(), 0)
			_board.sprite_colours.load(files, ARCHIVE, (JOHTO_MEMBERS if _johto else MEMBERS)["sprite_colours"], 0, 1, PULSE[_pulse.x].y)
		_angle = _angle + 10 if _angle < 360 else 0
	for row: int in 2:
		_board.sprite_colours.set_colour(row * Gen4Palette.ROW + 5, Gen4Palette.colour_of(29 | 15 + int(sin(deg_to_rad(_angle)) * 10) << 5))


func _tell(entry: Entry) -> void:
	if _box != null:
		_box.queue_free()
	_box = text_window(_board, Layer.WORDS, TALK[_johto])
	_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_box.fill(Gen4Font.PAPER)
	var printer := Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), _texts[entry])
	while not printer.done:
		await stepped
		printer.step(_pad)


func _show_buttons(how: Look) -> void:
	for button: int in 2:
		_show_button(button, how)


func _ask(entry: Entry) -> bool:
	await _tell(entry)
	if _johto:
		return await _ask_by_touch()
	var menu: Gen4Menu = Gen4Menu.yes_no(_board, data, Layer.WORDS, ANSWERS, 7)
	var out: int = Gen4Menu.NOTHING
	while out == Gen4Menu.NOTHING:
		await stepped
		out = menu.step(_pad)
		if menu.heard:
			sound(PRESSED[0])
	menu.close()
	return out == 1


func _ask_by_touch() -> bool:
	_show_buttons(Look.AWAY)
	var prompt := Gen4YesNoPrompt.new(_board, data, Layer.WORDS, Vector2i(JOHTO_ANSWERS.x, JOHTO_ANSWERS.y), JOHTO_ANSWERS.z, JOHTO_ANSWERS.w)
	var out: int = Gen4List.NOTHING
	while out == Gen4List.NOTHING:
		await stepped
		out = prompt.step(_pad)
		if prompt.heard != &"":
			sound(prompt.heard)
	prompt.close()
	_show_buttons(Look.UP)
	return out == Gen4YesNoPrompt.YES


func _wait(steps: int) -> void:
	for wait: int in steps:
		await stepped
