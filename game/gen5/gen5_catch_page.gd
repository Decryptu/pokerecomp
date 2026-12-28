class_name Gen5CatchPage
extends Gen5PokedexScreen

## After a catch (`zukan_toroku.c`): the Pokédex's entry of a kind that is new, and whether the Pokémon gets a name. It answers `{"name": bool}`.

const COVER := Vector3i(7, 17, 40) ## Colours, tiles and map of what is behind the question.
const COVER_LAYER: int = 2
const BEFORE: int = 8 ## Steps until its shadow goes, a line at a time.
const SHADOW := Rect2i(0, 8, 100, 128)
const UNSEEN: int = 8 ## Lines of it that never go by themselves.
const MIDDLE_X: int = 128
const DIMS: int = 4 ## Ticks for each of
const LIGHTS: int = 16 ## levels of light.
const FADE_STEPS: int = 24
const GLOWS := Vector3i(17, 33, 5) ## Colours that go from the first ones to the second, and how many.
const QUESTION: int = 175 ## In the texts; the next is about one that was N's in the sequels.
const TO_BOX: int = 176
const BOX_STAYS: int = 30
const OWNER_KNOWN: Dictionary[StringName, int] = {Gen5Layout.FIRST: 0x96D, Gen5Layout.SECOND: 0x96B} ## The flag: whose PC it is.
const ENTRY_LAYERS: Array[int] = [0, 2, 3]

var mon: Dictionary
var _is_new: bool
var _box: int
var _figure: Gen4Sprite
var _entry: Gen5PokedexEntry
var _glow: Gen5Blink
var _veil: Gen4Window
var _talk: Gen5Talk
var _choices: Gen5TwoChoices


## [param box] is the one that it goes to, or -1.
func _init(game_data: GameData, game_state: Gen4State, caught: Dictionary, is_new: bool, box: int = -1) -> void:
	super(game_data, game_state)
	texts = data.gen4_text(DETAIL_BANK[int(later)])
	mon = caught
	_is_new = is_new
	_box = box
	_talk = Gen5Talk.new(self, state.options)
	_talk.ticks = Gen4StorageClock.TICKS
	_talk.by_touch = true
	_talk.text_x = 0


## Over a page that is dark by now, and then [param then].
static func after_battle(over: Gen4Page, game_state: Gen4State, caught: Dictionary, is_new: bool, box: int, then: Callable) -> void:
	if caught.is_empty():
		then.call()
		return
	over.open(Gen5CatchPage.new(over.data, game_state, caught, is_new, box), func(answer: Dictionary) -> void:
		if answer["name"]:
			_name(over, game_state, caught, box, then)
		else:
			then.call())


static func _name(over: Gen4Page, game_state: Gen4State, caught: Dictionary, box: int, then: Callable) -> void:
	var named: Dictionary = {"mon": caught, "by_pen": by_pen}
	if box >= 0:
		named["message"] = func(name: String) -> String: return _box_line(over.data, game_state, name, box)
	over.open(Gen5NamingPage.new(over.data, game_state, Gen5NamingPage.Kind.MON, named), func(answer: Dictionary) -> void:
		if answer["changed"]:
			caught["nickname"] = answer["name"]
			Gen5Counts.add(Gen5Layout.family(over.data.id), game_state, Gen5Counts.Id.NAMED)
		then.call())


static func _box_line(from: GameData, game_state: Gen4State, name: String, box: int) -> String:
	var pair: StringName = Gen5Layout.family(from.id)
	var line: int = TO_BOX + int(pair == Gen5Layout.SECOND) + int(game_state.flag(OWNER_KNOWN[pair]))
	return Gen4Text.filled(from.gen4_text(DETAIL_BANK[int(pair == Gen5Layout.SECOND)])[line], {0: name, 1: Gen5Storage.called(from, game_state)[box]})


func numbers_national() -> bool:
	return state.has_national_dex()


func _move() -> void:
	if _glow != null:
		_glow.step()
	_drift += 1
	if _drift % DRIFT == 0 and _entry != null:
		top.layer(Gen5PokedexEntry.BACK).scroll.x += 1


func step(buttons: Gen4Pad) -> void:
	if buttons.touched or not buttons.pressed.is_empty():
		by_pen = buttons.touched
	_talk.step(buttons)
	if _choices != null:
		_choices.step(buttons)
	super(buttons)


func _live() -> void:
	if _is_new:
		await _show_entry()
	else:
		_cover()
		_figure = Gen5PokedexEntry.stand(self, mon, Vector2i(MIDDLE_X, Gen5PokedexEntry.PICTURE_AT.y))
		await _light()
		_cry()
	var named: bool = await _ask()
	fade(0, DARK, FADE_STEPS)
	await clock.until(_still)
	finish({"name": named})


func _light() -> void:
	fade(DARK, 0, FADE_STEPS)
	await clock.until(_still)


func _cry() -> void:
	sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon.get("form", 0)), "delay": 0})


func _pressed() -> bool:
	return pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched


# --- The entry --------------------------------------------------------------------------------------------------------

func _show_entry() -> void:
	_entry = Gen5PokedexEntry.new(self, top, 0)
	_entry.show(mon, true)
	_figure = _entry.figure
	var own: PackedByteArray = Nds2d.palette(files.unpacked(ARCHIVE, member(9)))
	_glow = Gen5Blink.new(top.colours, GLOWS.x, own.slice(GLOWS.x * 4, (GLOWS.x + GLOWS.z) * 4), own.slice(GLOWS.y * 4, (GLOWS.y + GLOWS.z) * 4))
	var shadow: Control = _shadow()
	await _light()
	var read: Array[bool] = [false]
	await _pass(BEFORE, read)
	clock.play(SHADOW.size.y - UNSEEN, func(tick: int) -> void: shadow.size.y = SHADOW.size.y - tick)
	while clock.moving():
		await _pass(1, read)
	shadow.queue_free()
	_cry()
	while not read[0]:
		await _pass(1, read)
	await _leave_entry()


func _pass(steps: int, read: Array[bool]) -> void: ## What is pressed meanwhile counts once the shadow has gone.
	for index: int in steps:
		await clock.stepped
		read[0] = read[0] or _pressed()


func _shadow() -> Control: ## `G2_SetWnd0Position`: the sprites within are black.
	var out := Control.new()
	out.clip_contents = true
	out.position = SHADOW.position
	out.size = SHADOW.size
	out.z_index = _figure.z_index + 1
	top.add_child(out)
	var black := Gen4Sprite.new()
	black.palette = Gen4Palette.new(Gen4Palette.ROW)
	black.palette.put(_black(Gen4Palette.ROW))
	black.flip_x = _figure.flip_x
	black.position = _figure.position - Vector2(SHADOW.position)
	out.add_child(black)
	black.show_cells(_figure.cells)
	return out


static func _black(count: int) -> PackedByteArray:
	var out := PackedByteArray()
	for index: int in count:
		out.append_array([0, 0, 0, 0xFF])
	return out


func _leave_entry() -> void: ## The Pokémon walks to the middle while all that is behind it changes.
	_veil = Gen4Window.new(Gen4Surface.SIZE / Nds2d.TILE)
	_veil.palette = Gen4Palette.new(Gen4Palette.ROW)
	_veil.palette.put(_black(2))
	_veil.fill(1)
	_veil.modulate.a = 0.0
	_veil.z_index = Gen4Surface.plane(0, 0)
	top.add_child(_veil)
	clock.play(MIDDLE_X - Gen5PokedexEntry.PICTURE_AT.x, func(tick: int) -> void: _figure.position.x = Gen5PokedexEntry.PICTURE_AT.x + tick)
	await _dim(1)
	_entry.close_but_figure()
	_entry = null
	_glow = null
	_cover()
	await _dim(-1)
	Gen4Talk.drop(_veil)


func _dim(way: int) -> void:
	var from: float = _veil.modulate.a
	var going: Array[bool] = [true]
	clock.play(LIGHTS * DIMS, func(tick: int) -> void:
		_veil.modulate.a = from + way * (tick / DIMS) / float(LIGHTS)
		going[0] = tick < LIGHTS * DIMS)
	await clock.until(func() -> bool: return not going[0])


func _cover() -> void:
	for number: int in ENTRY_LAYERS:
		top.drop(number)
	top.colours.load(files, ARCHIVE, member(COVER.x), 0, 1)
	put(top, COVER_LAYER, COVER.y, COVER.z)
	top.set_priority(COVER_LAYER, 3)
	top.set_priority(Gen5Talk.TALK_LAYER, 0)


# --- The question -----------------------------------------------------------------------------------------------------

func _ask() -> bool:
	var of_n: bool = mon.get("of_n", false)
	await _say(Gen4Text.filled(texts[QUESTION + int(of_n)], {0: data.species(int(mon["species"]))["name"]}))
	if of_n:
		await clock.until(_pressed)
		sound(&"SEQ_SE_MESSAGE")
	elif await _choose():
		return true
	if _box >= 0:
		await _say(_box_line(data, state, mon["nickname"], _box))
		await clock.steps(BOX_STAYS)
	return false


func _say(text: String) -> void:
	_talk.tell(text, true, Gen5Window.Edge.SYSTEM)
	await clock.until(func() -> bool: return not _talk.printing())


func _choose() -> bool:
	var answers: PackedStringArray = data.gen4_text(Gen5Talk.YES_NO[int(later)])
	_choices = Gen5TwoChoices.new(self, by_pen)
	_choices.ask([answers[0], answers[1]] as Array[String])
	await clock.until(func() -> bool: return _choices.answer != Gen5TwoChoices.NONE)
	var yes: bool = _choices.answer == 0
	_choices.close()
	_choices = null
	return yes


func close() -> void:
	_talk.close()
	super()
