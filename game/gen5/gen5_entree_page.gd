class_name Gen5EntreePage
extends Gen5EntreeScreen
## The Entree in the Entralink (`monolith_top.c`): Funfest Missions, Pass Powers and records. It answers `{mission, level}`, or nothing.

enum Choice { MISSIONS, POWERS, RECORDS }
const NAMES: Array[Line] = [Line.MISSIONS, Line.POWERS, Line.RECORDS]
const FIRST_POWER: int = 4 ## Of [constant Gen5Funfest.VISIT]: the old man waits for the player to receive one,
const GOT_POWER: int = 5 ## and this follows.
const FIRST_Y: int = 44
const APART: int = 40
const REACH := Vector2i(144, 17)
const BAR := Rect2i(1, 20, 30, 1)
const HALF: int = 120 ## Dots.
const FULL_TILE: int = 1 ## Of black; the next eight have a dot less each.
const RECORD_ROWS: Array[Array] = [
	[Line.HOSTED, "hosted", 5], [Line.JOINED, "joined", 7], [Line.COMPLETED, "completed", 9], [Line.MOST_PLAYERS, "players", 14], [Line.TOP_SCORES, "tops", 16],
]
const RECORD_RIGHT: int = 224

var powers: Gen5PassPowers
var _row: Dictionary
var _at: Choice = Choice.MISSIONS
var _buttons: Array[Array] = []
var _lit: bool = true


## [param row]: `missions` as [method Gen5Funfest.offered] has them, and the Entree's `levels`.
func _init(game_data: GameData, game_state: Gen5State, pass_powers: Gen5PassPowers, row: Dictionary) -> void:
	super(game_data, game_state)
	powers = pass_powers
	_row = row
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = DARK
	_show_status()
	for choice: Choice in NAMES.size():
		_buttons.append(_button(Look.MEDIUM, Vector2i(128, FIRST_Y + choice * APART), NAMES[choice], _opens(choice)))
	_point(true)


func _show_status() -> void:
	var picture: Gen4Layer = _over_back(top, Member.UPPER_TILES, Member.STATUS)
	var levels: Array = _row["levels"]
	var receivable: int = powers.open_ones(levels).size() if state.flag(Gen5Funfest.VISITED) else 0
	_write(Rect2i(2, 0, 28, 3), texts[Line.ENTREE], Vector2i(0, 4))
	_write(Rect2i(2, 8, 28, 2), _filled(Line.TOTAL_LEVEL, {0: str(int(levels[0]) + int(levels[1]))}))
	var both: Gen5Window = _write(Rect2i(2, 11, 28, 2), _filled(Line.BLACK_LEVEL, {0: str(levels[1])}))
	both.write(Gen5Font.of(data), _filled(Line.WHITE_LEVEL, {0: str(levels[0])}), HALF)
	_write(Rect2i(2, 14, 28, 2), _filled(Line.POWER_COUNT, {0: str(receivable)}))
	var black: int = black_share(int(levels[0]), int(levels[1]))
	for column: int in BAR.size.x:
		var dots: int = clampi(black - column * Nds2d.TILE, 0, Nds2d.TILE)
		picture.put_entry(BAR.position.x + column, BAR.position.y, FULL_TILE + Nds2d.TILE - dots | 1 << 12)


static func black_share(white: int, black: int) -> int: ## Dots of the bar; a level above 0 has at least one.
	if white == black:
		return HALF
	return HALF * 2 - clampi(HALF * 2 * white / (white + black), mini(white, 1), HALF * 2 - mini(black, 1))


func _opens(choice: Choice) -> bool:
	if state.variable(Gen5Funfest.VISIT) == FIRST_POWER:
		return choice == Choice.POWERS
	return choice == Choice.MISSIONS or state.flag(Gen5Funfest.VISITED)


func _point(on: bool) -> void:
	_lit = on
	for choice: Choice in _buttons.size():
		_buttons[choice][0].row = LIT if on and choice == _at else 0
	_buttons_glow.mode = Gen5EntreeGlow.Mode.PULSE if on else Gen5EntreeGlow.Mode.STILL


func _tell() -> void:
	shade(DARK, 0, 0)
	var answer: Dictionary = {}
	while answer.is_empty():
		await stepped
		if _wants_back():
			await _go_back()
			break
		if _heed():
			answer = await _enter()
	_note_power()
	shade(0, DARK, 0)
	await shaded()
	finish(answer)


func _heed() -> bool: ## Whether something was chosen.
	for choice: Choice in _buttons.size():
		if pad.touched_in(Rect2i(Vector2i(128, FIRST_Y + choice * APART) - REACH / 2, REACH)):
			by_pen = true
			_at = choice
			return _pressed()
	if not _lit:
		if not pad.pressed.is_empty():
			_turn(0)
		return false
	if pad.hit(PokeButton.A):
		by_pen = false
		return _pressed()
	if pad.again(PokeButton.DOWN):
		_turn(1)
	elif pad.again(PokeButton.UP):
		_turn(-1)
	return false


func _turn(by: int) -> void:
	_at = posmod(_at + by, NAMES.size()) as Choice
	_point(true)
	sound(&"SEQ_SE_SELECT1")


func _pressed() -> bool:
	_point(true)
	if not _opens(_at):
		sound(&"SEQ_SE_BEEP")
	return _opens(_at)


func _enter() -> Dictionary: ## A mission, if one was chosen.
	sound(&"SEQ_SE_DECIDE1")
	_buttons_glow.mode = Gen5EntreeGlow.Mode.FLASH
	await _flashed()
	var answer: Dictionary = {}
	match _at:
		Choice.MISSIONS:
			answer = await _follow(Gen5EntreeMissionsPage.new(data, state, _row["missions"], by_pen))
		Choice.POWERS:
			answer = await _follow(Gen5EntreePowersPage.new(data, state, powers, _row["levels"], by_pen))
		Choice.RECORDS:
			await _show_records()
	_point(not by_pen)
	return answer


func _follow(page: Gen5EntreeListPage) -> Dictionary:
	var answer: Dictionary = await visit(page)
	by_pen = page.by_pen
	return answer


func _show_records() -> void:
	var known: Dictionary = Gen5Funfest.record_in(state)
	_show_buttons(false)
	_over_back(bottom, Member.LOWER_TILES, Member.RECORDS)
	var shown: Array[Gen5Window] = [_window(bottom, Rect2i(2, 0, 30, 3))]
	shown[0].write(Gen5Font.of(data), texts[Line.RECORDS_TITLE], 0, 4)
	for row: Array in RECORD_ROWS:
		var line: Gen5Window = _window(bottom, Rect2i(2, int(row[2]), 28, 2))
		line.write(Gen5Font.of(data), texts[row[0]])
		line.write_right(Gen5Font.of(data), _filled(Line.NUMBER, {0: str(known.get(row[1], 0))}), RECORD_RIGHT)
		shown.append(line)
	await stepped
	while not _wants_back():
		await stepped
	await _go_back()
	for window: Gen5Window in shown:
		Gen4Talk.drop(window)
	bottom.layer(Layer.PICTURE).clear()
	_show_buttons(true)


func _show_buttons(on: bool) -> void:
	for button: Array in _buttons:
		for part: Gen4Sprite in button:
			part.visible = on


func _note_power() -> void:
	if state.variable(Gen5Funfest.VISIT) == FIRST_POWER and not (state.extra.get(Gen5PassPowers.HELD, []) as Array).is_empty():
		state.set_variable(Gen5Funfest.VISIT, GOT_POWER)
