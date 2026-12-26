class_name Gen4MigrationPage
extends Gen4RoutinePage

## MIGRATE FROM a Generation 3 game (`gba_migrator.c`): six of its boxes' Pokémon are chosen with the pen and
## leave for Pal Park. [Gen4Migration] knows who may; both games are saved before the page says so.

enum Entry {
	TOO_FEW = 5, CHOOSE_SIX, STOCKED, EGG, HIDDEN_MOVE, SIX_CHOSEN, CANNOT_RETURN, SAVING = 18, MIGRATED = 29, NOT_A_DAY = 31,
	TO_THIS_CARD = 34, FAILED = 36, NOT_ALLOWED = 38, LEVEL = 43, ITEM = 44,
}
const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.EMERALD, RomRegistry.FIRERED, RomRegistry.LEAFGREEN] ## In the order of their texts and of their colours.
const SECONDS: Array[StringName] = [RomRegistry.PEARL, RomRegistry.SOULSILVER] ## Whose texts are behind the other version's.
const REFUSED: Dictionary = {Gen4Migration.Status.WAIT: Entry.NOT_A_DAY, Gen4Migration.Status.TOO_FEW: Entry.TOO_FEW, Gen4Migration.Status.STOCKED: Entry.STOCKED}
const STOPPED: Dictionary = {Gen4Migration.Refusal.EGG: Entry.EGG, Gen4Migration.Refusal.HIDDEN_MOVE: Entry.HIDDEN_MOVE, Gen4Migration.Refusal.NOT_ALLOWED: Entry.NOT_ALLOWED}
const ARCHIVE: StringName = &"mystery"
const FIRST_MEMBER: Dictionary = {&"heartgold": 23}
const FIRST_MEMBER_ELSEWHERE: int = 19
enum Member { COLOURS, BOX, CHOSEN, TILES, SPRITE_COLOURS, MOTION, CELLS, CHARACTERS }
enum Layer { TALK, WORDS, PICTURE }
enum Motion { BACK = 0, ON = 3, RETURN = 6, MARK = 9, ITEM = 40 }
const MUSIC: StringName = &"SEQ_PRESENT"
const PRESSED: StringName = &"SEQ_SE_DP_SELECT"
const SAVED: StringName = &"SEQ_SE_DP_SAVE"
const TEXT_ROW: int = 15
const ICON_ROW: int = 8
const SCREEN := Rect2i(0, 0, 32, 24)
const ANSWERS := Vector4i(25, 7, 512, 8)
const NAME := Rect2i(6, 21, 13, 2)
const FACTS := Rect2i(0, 0, 32, 4)
const INK := Vector2i(15, 2)
const COLUMNS: int = 6
const FIRST_ICON := Vector2i(28, 40)
const APART := Vector2i(40, 24)
const ICON := Vector2i(28, 28) ## What the pen can press of it.
const HELD_AT := Vector2i(6, 12) ## From the icon, as the mark of a chosen one.
const MARK_AT := Vector2i(-8, -4)
const CHOSEN_Y: int = 142
const BUTTONS: Dictionary = {Motion.RETURN: Rect2i(203, 160, 50, 32), Motion.ON: Rect2i(160, 160, 32, 32), Motion.BACK: Rect2i(8, 160, 32, 32)}
const MARKINGS_AT := Vector2i(11, 3)
const MARKING := Vector2i(0x60, 0x80) ## Its tile when it is not there and when it is.
const MARKINGS: int = 4
const FULL_PAUSE: int = 45
const SAVING_STEPS: int = 60

var migration: Gen4Migration
var _texts: PackedStringArray
var _font: Gen4Font
var _member: int
var _second: int
var _game: int
var _box: int
var _chosen: Array[Vector2i] = [] ## Box and slot.
var _talk: Gen4Window
var _name: Gen4Window
var _facts: Gen4Window
var _icons: Array[Gen4Sprite] = []
var _held: Array[Gen4Sprite] = []
var _marks: Array[Gen4Sprite] = []
var _buttons: Array[Gen4Sprite] = []
var _six: Array[Gen4Sprite] = []


func _init(with: Gen4Migration) -> void:
	super(with.data)
	migration = with
	_texts = data.gen4_names(&"migration")
	_font = Gen4Font.of(data, Gen4Font.MESSAGE)
	_member = FIRST_MEMBER.get(Gen4Layout.family(data.id), FIRST_MEMBER_ELSEWHERE)
	_second = int(data.id in SECONDS)
	_game = maxi(GAMES.find(migration.from.id), 0)
	_box = migration.storage.current
	bottom.colours.load(files, ARCHIVE, _member + Member.COLOURS, 0, GAMES.size() + 1)
	bottom.colours.put(Gen4Font.text_colours(data), TEXT_ROW * Gen4Palette.ROW)
	bottom.sprite_colours.load(files, ARCHIVE, _member + Member.SPRITE_COLOURS)
	bottom.sprite_colours.put(Gen4Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW)
	bottom.layer(Layer.PICTURE).load_tiles(files, ARCHIVE, _member + Member.TILES)


func _run() -> void:
	music(MUSIC)
	fade(DARK, 0)
	if await _ask(_game, true) and await _ask(Entry.TO_THIS_CARD + _second):
		var status: Gen4Migration.Status = migration.status()
		await _tell(REFUSED.get(status, Entry.CHOOSE_SIX))
		await _press()
		if status != Gen4Migration.Status.READY:
			sound(PRESSED)
		elif await _choose_and_confirm():
			await _migrate()
	leave({}, WHITE)


func _choose_and_confirm() -> bool:
	while true:
		await _shade(0, DARK)
		_open_box()
		await _shade(DARK, 0)
		if not await _choose():
			return false
		for wait: int in FULL_PAUSE:
			await stepped
		await _shade(0, DARK)
		_open_chosen()
		await _shade(DARK, 0)
		if await _ask(Entry.SIX_CHOSEN, true) and await _ask(Entry.CANNOT_RETURN, true):
			return true
		_chosen.clear()
	return false


func _migrate() -> void:
	_say(Entry.SAVING + _game * 2 + _second).finish()
	for wait: int in SAVING_STEPS:
		_talk.dial(wait)
		await stepped
	var done: bool = migration.move(_chosen)
	_talk.arrow(-1)
	sound(SAVED)
	_say(Entry.MIGRATED + _second if done else Entry.FAILED).finish()
	await _press()
	sound(PRESSED)


# --- Talk ------------------------------------------------------------------------------------------------------

func _ask(entry: int, at_once: bool = false) -> bool:
	_hush()
	var question := Gen4SignatureQuestion.new(bottom, data, migration.state.options.merged({"text_speed": 2}, true), _told(entry), TEXT_ROW, ANSWERS)
	if at_once:
		question.tell_at_once()
	elif entry != _game:
		sound(PRESSED)
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = question.step(_pad)
		if question.heard != &"":
			sound(question.heard)
	return answer == Gen4TouchYesNo.YES


func _told(entry: int) -> String:
	return Gen4Text.filled(_texts[entry], {1: migration.slot.player_name})


func _tell(entry: int) -> void:
	sound(PRESSED)
	var printer: Gen4Printer = _say(entry)
	while not printer.done:
		await stepped
		printer.step(_pad)


func _say(entry: int) -> Gen4Printer:
	_hush()
	_talk = bottom.window(Layer.TALK, Gen4SignatureQuestion.BOX, TEXT_ROW)
	_talk.frame(data, Gen4Window.Frame.MESSAGE, int(migration.state.options.get("frame", 0)))
	_talk.fill(Gen4Font.PAPER)
	return Gen4Printer.new(_talk, _font, _told(entry))


func _hush() -> void:
	if _talk != null:
		_talk.queue_free()
		_talk = null


func _press() -> void:
	await stepped
	while not _pad.confirmed():
		await stepped


func _shade(from: int, to: int) -> void:
	fade(from, to)
	while fading():
		await stepped


# --- The boxes -------------------------------------------------------------------------------------------------

func _open_box() -> void:
	_hush()
	_show_picture(Member.BOX)
	if _icons.is_empty():
		_make_box()
	_name.visible = true
	_facts.visible = true
	for sprite: Gen4Sprite in _six:
		sprite.queue_free()
	_six.clear()
	for button: Gen4Sprite in _buttons:
		button.visible = true
	_show_box()
	_show_facts({})


func _make_box() -> void:
	_name = bottom.window(Layer.WORDS, NAME, TEXT_ROW)
	_facts = bottom.window(Layer.WORDS, FACTS, TEXT_ROW)
	_facts.colours(INK.x, INK.y, 0)
	_name.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	for slot: int in Gen3Storage.SLOTS:
		_icons.append(_icon(_place(slot), 10 + slot))
		_held.append(_sprite(Motion.ITEM, _place(slot) + HELD_AT, 0))
	for mark: int in Gen4Migration.MONS:
		_marks.append(_sprite(Motion.MARK, Vector2i.ZERO, 1))
	for button: Motion in BUTTONS:
		_buttons.append(_sprite(button, (BUTTONS[button] as Rect2i).get_center(), 1))


func _show_picture(map: Member) -> void:
	bottom.layer(Layer.PICTURE).load_map(files, ARCHIVE, _member + map)
	bottom.layer(Layer.PICTURE).repaint(SCREEN, _game + 1)


func _sprite(motion: Motion, at: Vector2i, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(Gen4Cells.open(files, ARCHIVE, _member + Member.CHARACTERS, _member + Member.CELLS, _member + Member.MOTION), motion, at, Layer.WORDS, order)
	out.speed = Gen4Sprite.SPEED
	return out


func _icon(at: Vector2i, order: int) -> Gen4Sprite: ## A still one.
	var out: Gen4Sprite = bottom.sprite(Gen4Pics.icon(data, 0), 0, at, Layer.WORDS, order)
	out.playing = false
	return out


func _show_icon(out: Gen4Sprite, mon: Dictionary) -> void:
	out.visible = not mon.is_empty()
	if mon.is_empty():
		return
	var form: int = Gen4Migration.form_of(migration.from.id, mon)
	out.change_cells(Gen4Pics.icon(data, int(mon["species"]), form, bool(mon["egg"])))
	out.row = ICON_ROW + Gen4Pics.icon_row(data, int(mon["species"]), form, bool(mon["egg"]))


static func _place(slot: int) -> Vector2i:
	return FIRST_ICON + APART * Vector2i(slot % COLUMNS, slot / COLUMNS)


func _show_box() -> void:
	for slot: int in Gen3Storage.SLOTS:
		var mon: Dictionary = migration.storage.at(_box, slot)
		_show_icon(_icons[slot], mon)
		_held[slot].visible = int(mon.get("item", 0)) != 0
	_name.fill(0)
	_name.write_centred(_font, migration.storage.names[_box])
	_show_marks()


func _show_marks() -> void:
	for mark: int in _marks.size():
		_marks[mark].visible = mark < _chosen.size() and _chosen[mark].x == _box
		if _marks[mark].visible:
			_marks[mark].position = _place(_chosen[mark].y) + MARK_AT


func _choose() -> bool: ## Six of them; false when the player would rather go.
	while _chosen.size() < Gen4Migration.MONS:
		await stepped
		if _pad.touched_in(BUTTONS[Motion.RETURN]) or _pad.hit(PokeButton.B):
			sound(PRESSED)
			return false
		var turn: int = int(_pad.touched_in(BUTTONS[Motion.ON]) or _pad.hit(PokeButton.R)) - int(_pad.touched_in(BUTTONS[Motion.BACK]) or _pad.hit(PokeButton.L))
		if turn != 0:
			sound(PRESSED)
			_box = posmod(_box + turn, Gen3Storage.BOXES)
			_show_box()
			continue
		for slot: int in Gen3Storage.SLOTS:
			if _pad.touched_in(Rect2i(_place(slot) - ICON / 2, ICON)) and _icons[slot].visible:
				await _touch(slot)
				break
	return true


func _touch(slot: int) -> void:
	var mon: Dictionary = migration.storage.at(_box, slot)
	var refusal: Gen4Migration.Refusal = Gen4Migration.refusal(files, mon)
	if refusal != Gen4Migration.Refusal.NONE:
		sound(PRESSED)
		_say(STOPPED[refusal]).finish()
		await _press()
		_hush()
		await stepped
		return
	var at := Vector2i(_box, slot)
	var taken_back: bool = at in _chosen
	if taken_back:
		_chosen.erase(at)
	else:
		_chosen.append(at)
	_show_marks()
	_show_facts({} if taken_back else mon)


func _show_facts(mon: Dictionary) -> void:
	_facts.fill(0)
	_facts.write(_font, _texts[Entry.ITEM], 144, 0)
	_facts.write(_font, _texts[Entry.LEVEL], 80, 8)
	var picture: Gen4Layer = bottom.layer(Layer.PICTURE)
	for marking: int in MARKINGS:
		picture.put_entry(MARKINGS_AT.x + marking, MARKINGS_AT.y, MARKING[int(mon.get("markings", 0)) >> marking & 1] + marking)
	if mon.is_empty():
		return
	var species: int = int(mon["species"])
	_facts.write(_font, String(mon["nickname"]), 8, 0)
	_facts.write(_font, data.gen4_names(&"species_names")[species], 16, 16)
	if int(mon.get("item", 0)) != 0:
		_facts.write(_font, Gen4Records.item_text(data, Gen4Migration.item_of(files, int(mon["item"]))), 152, 16)
	_facts.write(_font, Gen4SummaryText.padded(Gen3Mon.level_for_exp(migration.from, species, int(mon["exp"])), 3), 100, 8)
	sounds.append({"kind": &"cry", "species": species})


# --- The six ---------------------------------------------------------------------------------------------------

func _open_chosen() -> void:
	for sprites: Array[Gen4Sprite] in [_icons, _held, _marks, _buttons]:
		for sprite: Gen4Sprite in sprites:
			sprite.visible = false
	_name.visible = false
	_facts.visible = false
	_show_picture(Member.CHOSEN)
	for mon: int in _chosen.size():
		_six.append(_icon(Vector2i(FIRST_ICON.x + mon * APART.x, CHOSEN_Y), mon))
		_show_icon(_six[mon], migration.storage.at(_chosen[mon].x, _chosen[mon].y))
