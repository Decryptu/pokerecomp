class_name Gen5GearMenuPage
extends Gen5GearPage
## The menus behind the marks of the C-Gear: [member how] has `menu` (`&"infrared"`, `&"online"`, `&"wireless"`), `keep` and `taken`, as
## [Gen5LowerScreen] has them. It answers `{"action": &"entralink" | &"xtransceiver" | &"back"}`.

const BACK: StringName = &"back"
const COLOURS: int = 3
const SPRITES: Array[int] = [5, 7, 16]
const MENUS: Dictionary[StringName, Dictionary] = { ## Each button's motion and place, its text with where that is and its middle there, and where the pen finds it.
	&"infrared": {"bank": Vector2i(46, 62), "colours": 2, "map": 11, "buttons": {
		&"battle": [2, Vector2i(128, 96), 0, Rect2i(6, 6, 10, 4), Vector2i(32, 8), [Rect2i(16, 32, 112, 48), Rect2i(8, 80, 56, 48)]],
		&"trade": [1, Vector2i(128, 96), 1, Rect2i(18, 6, 10, 4), Vector2i(33, 8), [Rect2i(128, 32, 112, 48), Rect2i(192, 80, 56, 48)]],
		&"feeling": [3, Vector2i(128, 96), 14, Rect2i(12, 11, 10, 4), Vector2i(40, 16), [Rect2i(64, 80, 128, 48)]],
		&"friend": [4, Vector2i(128, 96), 13, Rect2i(6, 19, 16, 4), Vector2i(42, 8), [Rect2i(24, 128, 48, 48), Rect2i(72, 144, 72, 32)]],
	}},
	&"count": {"bank": Vector2i(46, 62), "colours": 2, "map": 12, "buttons": {
		&"two": [9, Vector2i(128, 72), 3, Rect2i(8, 8, 24, 4), Vector2i(-1, -1), [Rect2i(8, 48, 240, 40)]],
		&"four": [10, Vector2i(128, 120), 4, Rect2i(8, 14, 24, 4), Vector2i(-1, -1), [Rect2i(8, 96, 240, 40)]],
	}},
	&"kind": {"bank": Vector2i(46, 62), "colours": 2, "map": 13, "buttons": {
		&"single": [5, Vector2i(128, 24), 5, Rect2i(8, 2, 24, 4), Vector2i(-1, -1), [Rect2i(8, 0, 240, 32)]],
		&"double": [6, Vector2i(128, 64), 6, Rect2i(8, 7, 24, 4), Vector2i(-1, -1), [Rect2i(8, 40, 240, 32)]],
		&"triple": [7, Vector2i(128, 104), 7, Rect2i(8, 12, 24, 4), Vector2i(-1, -1), [Rect2i(8, 80, 240, 32)]],
		&"rotation": [8, Vector2i(128, 144), 31, Rect2i(8, 17, 24, 4), Vector2i(-1, -1), [Rect2i(8, 120, 240, 32)]],
	}},
	&"team": {"bank": Vector2i(46, 62), "colours": 2, "map": 13, "buttons": {
		&"box": [17, Vector2i(128, 72), 40, Rect2i(8, 8, 24, 4), Vector2i(-1, -1), [Rect2i(8, 56, 240, 32)]],
		&"party": [17, Vector2i(128, 120), 41, Rect2i(8, 14, 24, 4), Vector2i(-1, -1), [Rect2i(8, 104, 240, 32)]],
	}},
	&"online": {"bank": Vector2i(39, 44), "colours": 1, "map": 14, "buttons": {
		&"sync": [14, Vector2i(128, 96), 0, Rect2i(7, 12, 18, 5), Vector2i(72, 8), [Rect2i(40, 72, 176, 64)]],
		&"settings": [13, Vector2i(128, 96), -1, Rect2i(), Vector2i.ZERO, [Rect2i(0, 160, 56, 32)]],
	}},
	&"wireless": {"bank": Vector2i(23, 26), "colours": 1, "map": 15, "buttons": {
		&"entralink": [12, Vector2i(128, 96), 0, Rect2i(5, 5, 10, 4), Vector2i(40, 16), [Rect2i(24, 32, 104, 48), Rect2i(8, 80, 56, 24)]],
		&"xtransceiver": [11, Vector2i(128, 96), 1, Rect2i(17, 5, 11, 4), Vector2i(40, 16), [Rect2i(128, 32, 104, 48), Rect2i(192, 80, 56, 24)]],
	}},
}
const BACK_BUTTON: Array = [0, Vector2i(224, 177), -1, Rect2i(), Vector2i.ZERO, [Rect2i(192, 160, 64, 32)]]
const SIGNAL: int = 15 ## The motion of nobody's call beside the wireless menu.
const NEWS: Array[Array] = [ ## What the wireless menu tells: nobody is there.
	[2, Rect2i(2, 15, 16, 2)], [3, Rect2i(18, 15, 8, 2)], [4, Rect2i(2, 18, 16, 2)], [6, Rect2i(18, 18, 8, 2)], [12, Rect2i(2, 21, 16, 2)], [6, Rect2i(18, 21, 8, 2)],
]
const SAVING: Dictionary[StringName, Array] = {&"infrared": [25, 26, 27, 28, 45], &"online": [3, 4, 5, 6, 46]} ## The question, its answers, the wait, and that it can't be done.
const SAVES: int = 60 ## Steps, at least.
const NOT_ENOUGH: int = 44
const REALLY_SETTINGS: int = 7
const ERRORS := Vector2i(232, 439)
const NO_CONNECTION: int = 47
const SETTINGS: int = 32
const ERROR_HIGH: int = 10

var _menu: StringName
var _texts: PackedStringArray
var _cells: Gen4Cells
var _sprites: Dictionary[StringName, Gen4Sprite] = {}
var _words: Array[Gen4Window] = []


func _live() -> void:
	_cells = Gen4Cells.open(files, PLATE, SPRITES[0], SPRITES[1], SPRITES[2])
	var menu: StringName = how.menu
	_open_menu(menu)
	fade(DARK, 0, FADE)
	await clock.until(_still)
	var chosen: StringName = &""
	while chosen == &"":
		match menu:
			&"infrared": chosen = await _infrared()
			&"online": chosen = await _online()
			_: chosen = await _press()
	if chosen in [BACK, &"entralink", &"xtransceiver"]:
		_leave({"action": chosen})
		return
	fade(0, DARK, FADE)
	await clock.until(_still)
	finish(await visit(Gen5InfraredPage.new(data, state, {"looks_for": chosen})))


func _open_menu(menu: StringName) -> void:
	_menu = menu
	var of: Dictionary = MENUS[menu]
	_texts = data.gen4_text(_of_pair(of.bank))
	_lay_plate(of.colours, of.map)
	bottom.sprite_colours.load(files, PLATE, COLOURS)
	for sprite: Gen4Sprite in _sprites.values():
		Gen4Talk.drop(sprite)
	for window: Gen4Window in _words:
		Gen4Talk.drop(window)
	_sprites.clear()
	_words.clear()
	for name: StringName in of.buttons:
		_add_button(name, of.buttons[name])
	_add_button(BACK, BACK_BUTTON)
	if menu == &"wireless":
		_moving(bottom, _cells, SIGNAL, Vector2i(128, 96), 2)
		for row: Array in NEWS:
			_words.append(_write(row[1], Gen4Text.filled(_texts[row[0]], {0: "0"})))


func _of_pair(members: Vector2i) -> int:
	return members.x if Gen5Layout.family(data.id) == Gen5Layout.FIRST else members.y


func _add_button(name: StringName, row: Array) -> void:
	_sprites[name] = _moving(bottom, _cells, row[0], row[1], 1 if _menu not in [&"online", &"wireless"] else 2)
	_sprites[name].playing = false
	if row[2] >= 0:
		_words.append(_write(row[3], _texts[row[2]], row[4]))


func _touched_button() -> StringName:
	for name: StringName in _sprites:
		var areas: Array = BACK_BUTTON[5] if name == BACK else MENUS[_menu].buttons[name][5]
		if areas.any(func(area: Rect2i) -> bool: return pad.touched_in(area)):
			return name
	return &""


func _press() -> StringName: ## The button that the pen chose, once it has blinked.
	var chosen: StringName = &""
	while chosen == &"":
		await clock.stepped
		chosen = _touched_button()
		if chosen == &"trade" and _able() < 2:
			chosen = &""
			await _tell(NOT_ENOUGH)
	sound(LEFT if chosen == BACK else PRESSED)
	_sprites[chosen].play(_sprites[chosen].sequence, true)
	await clock.until(_sprites[chosen].finished)
	return chosen


func _able() -> int:
	return state.party.filter(func(mon: Dictionary) -> bool: return not mon.get("egg", false)).size()


func _tell(message: int) -> void:
	await _say(_texts[message])
	await _touched()
	_close_box()


func _infrared() -> StringName: ## What to look for, [constant BACK], or nothing yet.
	var chosen: StringName = await _press()
	if chosen == BACK:
		return BACK
	var goes_on: bool = int(state.options.get(Gen5OptionsPage.SAVES_FIRST, 1)) != 1 or await _save()
	_light_up()
	if not goes_on:
		return &""
	if chosen == &"battle":
		chosen = await _choose_battle()
		if chosen == &"":
			_open_menu(&"infrared")
	return chosen


func _choose_battle() -> StringName:
	while true:
		_open_menu(&"count")
		var count: StringName = await _press()
		if count == BACK:
			return &""
		if count == &"four":
			if await _choose_team():
				return &"four"
		elif await _choose_kind():
			return &"battle"
	return &""


func _choose_kind() -> bool:
	while true:
		_open_menu(&"kind")
		if await _press() == BACK:
			return false
		if await _choose_team():
			return true
	return false


func _choose_team() -> bool: ## Only for who has one in the Battle Box.
	if (state.extra.get("battle_box", []) as Array).all(func(mon: Variant) -> bool: return mon == null):
		return true
	_open_menu(&"team")
	return await _press() != BACK


func _online() -> StringName:
	var chosen: StringName = await _press()
	if chosen == BACK:
		return BACK
	var errors: PackedStringArray = data.gen4_text(_of_pair(ERRORS))
	var goes_on: bool = await _ask(REALLY_SETTINGS) if chosen == &"settings" else await _save()
	if goes_on:
		_show(errors[SETTINGS if chosen == &"settings" else NO_CONNECTION], Rect2i(BOX.position, Vector2i(BOX.size.x, ERROR_HIGH)))
		await _touched()
		sound(PRESSED)
	_light_up()
	return &""


func _light_up() -> void:
	_close_box()
	_dim(false)


func _ask(question: int) -> bool: ## Over the darkened menu, which stays so.
	var answers: Array = SAVING[how.menu]
	_dim(true)
	await _say(_texts[question])
	return await _choose([[_texts[answers[1]], 1], [_texts[answers[2]], 0]]) == 1


func _save() -> bool: ## Whether it is, after asking.
	var words: Array = SAVING[how.menu]
	var saved: bool = await _ask(words[0])
	if saved and how.get("taken", false):
		await _tell(words[4])
		saved = false
	elif saved:
		_show(_texts[words[3]])
		await clock.stepped
		saved = how.has("keep") and how.keep.is_valid() and bool(how.keep.call())
		for step: int in SAVES:
			_box.dial(step)
			await clock.stepped
	return saved
