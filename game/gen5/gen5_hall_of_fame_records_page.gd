class_name Gen5HallOfFameRecordsPage
extends Gen5StoryPage
## The PC's Record System (`hall_of_fame_pc`): a team stands in a ring below, which turns to bring the one read about above to the front.

const ARCHIVE: StringName = &"hall_of_fame_pc"
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 85, Gen5Layout.SECOND: 105}
enum Text { FIRST_ADVENTURE, NUMBER, DATE, SLASH, PAGE, SPECIES, MALE, FEMALE, LEVEL, NICKNAME, TRAINER, LEVEL_SIGN, MOVES }
enum Member { TILES, COLOURS, WALL, LIGHT, GLASS, TOP_TILES, TOP_COLOURS, TOP_MAP }
enum Mode { FIRST_ADVENTURE, HALL_OF_FAME }
enum Ground { WALL, LIGHT, GLASS, WORDS } ## The lower screen's backgrounds, the last nearest.
const INFORMATION: int = 1 ## The upper screen's.
const BAR := Rect2i(0, 21, 32, 3)
const BAR_ROW: int = 12
const PLACES: Dictionary = {
	Gen5TouchBar.Round.LEFT: Vector2i(8, 168), Gen5TouchBar.Round.RIGHT: Vector2i(88, 168), Gen5TouchBar.Round.CLOSE: Vector2i(200, 168),
	Gen5TouchBar.Round.RETURN: Vector2i(232, 168),
}
const TITLE := Rect2i(1, 0, 30, 2)
const TITLE_ROW: int = 3
const COUNTER := Rect2i(5, 21, 5, 3)
const COUNTER_INKS := Vector2i(6, 8)
const PAPER := Rect2i(4, 7, 24, 15)
const INKS := Vector2i(1, 2)
const BLUE := Vector2i(3, 4)
const RED := Vector2i(5, 6)
const GENDER_X: int = 64
const LEVEL_X: int = 80
const LINES: Array[int] = [0, 24, 48, 88]
const MOVE_APART := Vector2i(96, 16)
const NAMED_BY_GENDER: Array[int] = [29, 32]
const BLEND := Vector2i(16, 8)
const RING := Rect2i(128, 88, 100, 44) ## Its middle and its radii.
const FRONT: int = 90 ## Degrees.
const SPEEDS: Array[int] = [5, 5, 5, 5, 4, 4] ## Degrees a frame, by how many stand in it.
const SHADES: Array[Array] = [[0], [0, 12], [0, 10, 10], [0, 7, 12, 7], [0, 8, 10, 10, 8], [0, 8, 10, 12, 10, 8]] ## From the front around.
const HALF: int = 48
const FADE: int = 3 ## Steps.
const NOBODY: int = -1

var teams: Array ## Rows of `{number, date, team}`, the newest first.
var mode: Mode
var _texts: PackedStringArray
var _font: Gen4Font
var _bar: Gen5TouchBar
var _title: Gen5Window
var _counter: Gen5Window
var _paper: Gen5Window
var _mons: Array[Gen4Sprite] = []
var _angles: Array[int] = []
var _shades: Array[int] = []
var _plain: PackedByteArray
var _page: int = 0
var _front: int = 0


func _init(game_data: GameData, state: Gen5State, which: Mode) -> void:
	super(game_data)
	mode = which
	teams = [state.extra.get("first_team", {"date": [0, 0, 0], "team": []})] if mode == Mode.FIRST_ADVENTURE else state.extra.get("hall_of_fame", []).duplicate()
	teams.reverse()


func _tell() -> void:
	if teams.is_empty():
		finish()
		return
	_paint()
	_show_team()
	fade(DARK, 0, FADE)
	await shaded()
	var done: Gen5TouchBar.Round = Gen5TouchBar.Round.NONE
	while done not in [Gen5TouchBar.Round.CLOSE, Gen5TouchBar.Round.RETURN]:
		await stepped
		done = await _choose()
	leave({"closed": true} if done == Gen5TouchBar.Round.CLOSE else {}, DARK, FADE)


func _paint() -> void:
	_texts = data.gen4_text(TEXTS[Gen5Layout.family(data.id)])
	_font = Gen5Font.of(data)
	bottom.colours.load(files, ARCHIVE, Member.COLOURS)
	top.colours.load(files, ARCHIVE, Member.TOP_COLOURS)
	paint(top, 0, ARCHIVE, Member.TOP_TILES, Member.TOP_MAP, 1)
	top.set_priority(INFORMATION, 0)
	var wall: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, Member.WALL))
	for ground: Ground in [Ground.WALL, Ground.LIGHT, Ground.GLASS] as Array[Ground]:
		paint(bottom, ground, ARCHIVE, Member.TILES, Member.WALL + ground, Ground.WORDS - ground)
	for ground: Ground in [Ground.LIGHT, Ground.GLASS] as Array[Ground]:
		bottom.layer(ground).add_up(BLEND.x, BLEND.y)
	bottom.layer(Ground.LIGHT).visible = false
	bottom.set_priority(Ground.WORDS, 0)
	bottom.layer(Ground.WORDS).load_tiles(files, ARCHIVE, Member.TILES)
	bottom.layer(Ground.WORDS).copy_map(wall["entries"], BAR.size.x, BAR, BAR.position)
	_bar = Gen5TouchBar.new(bottom, data, BAR_ROW, PLACES)
	_bar.apart = [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]
	_title = _window(bottom, Ground.WORDS, TITLE, bottom.colours, TITLE_ROW)
	_counter = _window(bottom, Ground.WORDS, COUNTER, bottom.sprite_colours, BAR_ROW + 1)
	_paper = _window(top, INFORMATION, PAPER, top.colours, 1)
	for arrow: Gen5TouchBar.Round in _bar.apart:
		_bar.show(arrow, teams.size() > 1)


func _window(screen: Gen4Surface, number: int, area: Rect2i, colours: Gen4Palette, row: int) -> Gen5Window:
	var out: Gen5Window = Gen5Window.open(screen, data, number, area)
	out.palette = colours
	out.row = row
	out.fill(0)
	return out


func _mon(which: int) -> Dictionary:
	return teams[_page]["team"][which]


func _show_team() -> void:
	for sprite: Gen4Sprite in _mons:
		sprite.queue_free()
	_mons.clear()
	_angles.clear()
	_shades.clear()
	_front = 0
	var count: int = teams[_page]["team"].size()
	for which: int in count:
		var still: Array = Gen5Pics.still(data, _mon(which))
		bottom.sprite_colours.put(still[1], which * Gen4Palette.ROW)
		_mons.append(bottom.sprite(still[0], 0, Vector2i.ZERO, 2))
		_mons[which].row = which
		_angles.append((FRONT + which * 360 / count) % 360)
		_shades.append(0)
	_plain = bottom.sprite_colours.bytes.duplicate()
	_place()
	_write_title()
	_write_counter()


func _place() -> void: ## The lower on the screen, the nearer.
	for which: int in _mons.size():
		var angle: float = deg_to_rad(_angles[which])
		var spot := Vector2(cos(angle) * RING.size.x, sin(angle) * RING.size.y).snappedf(1.0 / 4096.0) + Vector2(RING.position)
		_mons[which].position = spot.floor()
	var order: Array[Gen4Sprite] = _mons.duplicate()
	order.sort_custom(func(one: Gen4Sprite, other: Gen4Sprite) -> bool: return one.position.y > other.position.y)
	for index: int in order.size():
		order[index].z_index = Gen4Surface.depth(2, index)


func _shade_team() -> void:
	for which: int in _shades.size():
		bottom.sprite_colours.blend(which * Gen4Palette.ROW, Gen4Palette.ROW, Color.BLACK, _shades[which], _plain)


func _write_title() -> void:
	var row: Dictionary = teams[_page]
	var date: Array = row["date"]
	_title.fill(0)
	_title.colours(INKS.x, INKS.y, 0)
	var title: String = _texts[mode]
	if mode == Mode.HALL_OF_FAME:
		title = Gen4Text.filled(title, {0: str(int(row["number"]))})
	Gen5Printer.new(_title, _font, title).finish()
	_title.colours(RED.x, RED.y, 0)
	_title.write_right(_font, Gen4Text.filled(_texts[Text.DATE], {
		0: "%02d" % (int(date[0]) % 100), 1: "%02d" % int(date[1]), 2: "%02d" % int(date[2]),
	}), TITLE.size.x * Nds2d.TILE)


func _write_counter() -> void:
	if teams.size() == 1:
		return
	var here: String = Gen4Text.filled(_texts[Text.PAGE], {0: str(_page + 1)})
	var wide: int = _font.text_width(_texts[Text.SLASH])
	var middle: int = (COUNTER.size.x * Nds2d.TILE - wide) / 2
	_counter.fill(0)
	_counter.colours(COUNTER_INKS.x, COUNTER_INKS.y, 0)
	_counter.write(_font, here, middle - _font.text_width(here), 4)
	_counter.write(_font, _texts[Text.SLASH], middle, 4)
	_counter.write(_font, Gen4Text.filled(_texts[Text.PAGE], {0: str(teams.size())}), middle + wide, 4)


func _write_mon() -> void:
	var mon: Dictionary = _mon(_front)
	var numbers: Gen4Font = Gen5Font.of(data, Gen5Font.NUMBERS)
	_paper.fill(0)
	_paper.colours(INKS.x, INKS.y, 0)
	_paper.write(_font, data.species(int(mon["species"]))["name"])
	_paper.write(numbers, _texts[Text.LEVEL_SIGN], LEVEL_X, 4)
	_paper.write(_font, str(int(mon["level"])), LEVEL_X + numbers.text_width(_texts[Text.LEVEL_SIGN]))
	_paper.write(_font, Gen4Text.filled(_texts[Text.NICKNAME], {0: String(mon["nickname"])}), 0, LINES[1])
	_paper.write(_font, Gen4Text.filled(_texts[Text.TRAINER], {0: String(mon["ot_name"])}), 0, LINES[2])
	var moves: Array = mon["moves"]
	for index: int in 4:
		var move: int = int(moves[index]) if index < moves.size() else 0
		_paper.write(_font, data.gen4_names(&"move_names")[move], index % 2 * MOVE_APART.x, LINES[3] + index / 2 * MOVE_APART.y)
	var gender: int = Gen4Mon.gender(data, mon)
	if gender != Gen4Mon.GENDERLESS and int(mon["species"]) not in NAMED_BY_GENDER:
		var male: bool = gender == Gen4Mon.GENDER_MALE
		var inks: Vector2i = BLUE if male else RED
		_paper.colours(inks.x, inks.y, 0)
		_paper.write(_font, _texts[Text.MALE if male else Text.FEMALE], GENDER_X)


func _choose() -> Gen5TouchBar.Round: ## A step among the teams; the button that is through.
	var done: Gen5TouchBar.Round = _bar.step(pad)
	if _bar.heard != &"":
		sound(_bar.heard)
	if done in _bar.apart:
		_page = posmod(_page + (1 if done == Gen5TouchBar.Round.RIGHT else -1), teams.size())
		_show_team()
	elif done == Gen5TouchBar.Round.NONE and not _bar.pushing():
		var way: Gen5TouchBar.Round = _way()
		var which: int = _touched()
		if way != Gen5TouchBar.Round.NONE and teams.size() > 1:
			_bar.push(way)
			sound(&"SEQ_SE_SELECT4")
		elif which != NOBODY or pad.hit(PokeButton.A) and not _mons.is_empty():
			sound(&"SEQ_SE_DECIDE1")
			await _look_at(which if which != NOBODY else _front)
	return done


func _way() -> Gen5TouchBar.Round:
	for arrow: Gen5TouchBar.Round in _bar.apart:
		var left: bool = arrow == Gen5TouchBar.Round.LEFT
		if _bar.touched(pad, arrow) or pad.again(PokeButton.LEFT if left else PokeButton.RIGHT) or pad.again(PokeButton.L if left else PokeButton.R):
			return arrow
	return Gen5TouchBar.Round.NONE


func _touched() -> int: ## The Pokémon under the pen, the nearest of several.
	var out: int = NOBODY
	for which: int in _mons.size():
		if pad.touched_in(Rect2i(Vector2i(_mons[which].position) - Vector2i(HALF, HALF), Vector2i(HALF, HALF) * 2)):
			if out == NOBODY or _mons[which].position.y > _mons[out].position.y:
				out = which
	return out


func _look_at(which: int) -> void: ## In the light, until it is left.
	_light(true)
	await stepped
	if which != _front:
		await _turn_to(which)
	_write_mon()
	while true:
		await stepped
		var done: Gen5TouchBar.Round = _bar.step(pad)
		if _bar.heard != &"":
			sound(_bar.heard)
		if done == Gen5TouchBar.Round.RETURN:
			break
		if not _bar.pushing():
			await _turn_ring()
	_light(false)
	await stepped
	_paper.fill(0)


func _light(on: bool) -> void:
	for button: Gen5TouchBar.Round in [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT, Gen5TouchBar.Round.CLOSE]:
		_bar.enable(button, not on)
	bottom.layer(Ground.LIGHT).visible = on
	for which: int in _mons.size():
		_shades[which] = _shade_of(which) if on else 0
	_shade_team()


func _shade_of(which: int) -> int:
	return SHADES[_mons.size() - 1][posmod(which - _front, _mons.size())]


func _turn_ring() -> void:
	var which: int = _touched()
	var way: Gen5TouchBar.Round = _way()
	if which != NOBODY and which != _front:
		await _turn_to(which)
	elif which == NOBODY and way != Gen5TouchBar.Round.NONE and _mons.size() > 1:
		var step_to: int = 1 if way == Gen5TouchBar.Round.LEFT else -1
		await _turn(posmod(_front + step_to, _mons.size()), -step_to, 1)
	else:
		return
	_write_mon()


func _turn_to(which: int) -> void: ## By the side on which it stands.
	var way: int = -1 if _mons[which].position.x < RING.position.x else 1
	await _turn(which, way, posmod((_front - which) * way, _mons.size()))


func _turn(which: int, way: int, places: int) -> void:
	var speed: int = SPEEDS[_mons.size() - 1]
	var frames: int = 360 / _mons.size() / speed * places
	sound(&"SEQ_SE_TRIPLE_S")
	_front = which
	while frames > 0:
		await stepped
		for tick: int in mini(Gen5View.FRAMES, frames):
			frames -= 1
			for index: int in _mons.size():
				_angles[index] = posmod(_angles[index] + speed * way, 360)
				_shades[index] = move_toward(_shades[index], _shade_of(index), 1)
		_place()
		_shade_team()
