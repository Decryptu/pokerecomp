class_name Gen5EntreePowersPage
extends Gen5EntreeListPage
## The Pass Powers that the player's Entree gives (`monolith_power_select.c`, `monolith_power_info.c`), three at a time.

const NAMES: Dictionary[StringName, int] = {Gen5Layout.FIRST: 160, Gen5Layout.SECOND: 263}
const WORDS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 161, Gen5Layout.SECOND: 264}
const FANFARE: StringName = &"SEQ_ME_DEL_POWER"
const ORBS_AT := Vector2i(112, 52)
const MENU_AT := Vector2i(12, 6)
const MENU_WIDE: int = 20
const NO_SLOT: int = -1
const SHADE := Color(Color.BLACK, 10 / 16.0) ## Behind the question which one to give up.

var powers: Gen5PassPowers
var _levels: Array
var _numbers: Array = []
var _titles: PackedStringArray
var _words: PackedStringArray
var _held_names: Gen5Window
var _sheet: Gen5Window


func _init(game_data: GameData, game_state: Gen5State, pass_powers: Gen5PassPowers, levels: Array, with_pen: bool) -> void:
	super(game_data, game_state, Line.POWERS_TITLE, Line.RECEIVE, with_pen)
	powers = pass_powers
	_levels = levels
	_titles = data.gen4_text(NAMES[Gen5Layout.family(data.id)])
	_words = data.gen4_text(WORDS[Gen5Layout.family(data.id)])
	_over_back(top, Member.UPPER_TILES, Member.POWER)
	_write(Rect2i(2, 0, 28, 3), texts[Line.HELD_TITLE], Vector2i(0, 4))
	_held_names = _window(top, Rect2i(2, 4, 28, 8))
	_sheet = _window(top, Rect2i(2, 15, 28, 9))
	_numbers = range(powers.count()).filter(func(number: int) -> bool: return powers.access(number, levels) != Gen5PassPowers.Access.NONE)
	_fill()


func _held() -> Array:
	return state.extra.get_or_add(Gen5PassPowers.HELD, [])


func _holds(number: int) -> bool:
	return _held().any(func(held: Variant) -> bool: return int(held) == number)


func _can_have(number: int) -> bool:
	return powers.access(number, _levels) == Gen5PassPowers.Access.OPEN and not _holds(number)


func _name(number: int) -> String:
	return _titles[int(powers.row(number).name)]


func _fill() -> void:
	for name: Gen4Sprite in _names:
		Gen4Talk.drop(name)
	_names.clear()
	_list(_numbers.map(_name), _numbers.map(func(number: int) -> Vector2i: return INKS if _can_have(number) else DEAD_INKS))
	_held_names.fill(0)
	var held: Array = _held()
	for slot: int in held.size():
		_held_names.write(Gen5Font.of(data), _name(int(held[slot])), 0, slot * 16)
	if held.is_empty():
		_held_names.write(Gen5Font.of(data), texts[Line.NONE_HELD])


func _help() -> String:
	return texts[Line.POWERS_HELP]


func _alive(row: int) -> bool:
	return _can_have(_numbers[row - 1])


func _show(row: int) -> void:
	_sheet.fill(0)
	if row == NOBODY:
		return
	var number: int = _numbers[row - 1]
	var power: Dictionary = powers.row(number)
	if _can_have(number) or _holds(number):
		_sheet.write(Gen5Font.of(data), _words[int(power["text"])], 0, 4)
		_sheet.write(Gen5Font.of(data), _filled(Line.PRICE, {0: str(power["price"])}), ORBS_AT.x, ORBS_AT.y)
		return
	var white: bool = int(power["levels"][0]) > int(_levels[0])
	var line: Line = Line.WHITE_NEEDED if white else Line.BLACK_NEEDED
	_sheet.write(Gen5Font.of(data), _filled(line, {0: str(power["levels"][int(not white)]), 1: str(_levels[0]), 2: str(_levels[1])}), 0, 4)


func _choose() -> Dictionary:
	await _flashed()
	var number: int = _numbers[cursor - 1]
	var slot: int = _held().size()
	var asked: Gen5Window = await _said(texts[Line.RECEIVE_ASKED if slot < Gen5PassPowers.MOST_HELD else Line.FULL])
	if slot >= Gen5PassPowers.MOST_HELD:
		slot = await _give_up()
	elif not await _agrees():
		slot = NO_SLOT
	Gen4Talk.drop(asked)
	if slot != NO_SLOT:
		await _receive(number, slot)
	_point(cursor)
	return {}


func _give_up() -> int: ## Which of those held.
	var rows: Array = []
	for slot: int in _held().size():
		rows.append([_name(int(_held()[slot])), slot])
	rows.append([texts[Line.CANCEL], NO_SLOT, Gen5Buttons.INK, true])
	bottom.veil(true, 2, SHADE)
	bottom.layer(Layer.PICTURE).mix(Gen4Layer.WHOLE, 0)
	var out: int = await _picked(rows, MENU_AT, MENU_WIDE)
	bottom.veil(false)
	bottom.layer(Layer.PICTURE).mix(BLEND, BLEND)
	return out


func _receive(number: int, slot: int) -> void:
	var held: Array = _held()
	var trades: bool = slot < held.size()
	var words: Dictionary = {0: _name(int(held[slot])), 1: _name(number)} if trades else {0: _name(number)}
	var told: Gen5Window = await _said(_filled(Line.EXCHANGED if trades else Line.RECEIVED, words))
	sounds.append({"kind": "fanfare", "id": FANFARE})
	await stepped
	while playing(&"fanfare"):
		await stepped
	await _answered(told)
	Gen4Talk.drop(told)
	if trades:
		held[slot] = number
	else:
		held.append(number)
	_fill()
