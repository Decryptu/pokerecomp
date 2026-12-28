class_name Gen5BattleLineScreen
extends Gen4BattleSubScreen

## The lines a player can say in a scene of a shoot, on the lower screen (`b_choice_main.c`).

enum File { COLOURS, TILES = 2, BACK, MAPS }
const ARCHIVE: StringName = &"b_choice"
const ROWS: int = 7
const WORDS_ROW: int = 8
const FIRST: Array[int] = [5, 2, 1] ## The first button's row of tiles by how many there are, from two on,
const APART: Array[int] = [7, 6, 5] ## and from one to the next.
const TALL: int = 4
const WIDE: int = 32
const COLOURS: Array[int] = [0, 2, 3, 4] ## Of each button,
const LIT: int = 5 ## of the one just pressed,
const OTHERS: int = 6 ## and of the others then.
const LIT_AT := Vector2i(1, 5) ## Ticks.
const PRESSED: int = 20
const WORDS_LAST: int = 10 ## Ticks for which the others' words stay.
const BRIGHTER: int = 15
const INKS := Vector3i(1, 2, 0)

var _count: int
var _words: Array[Gen4Window] = []


func _dressed() -> Gen4BattleSkin:
	return Gen5BattleSkin.new(page, state)


func pick(lines: Array) -> int:
	_count = lines.size()
	surface.colours.load(files, ARCHIVE, File.COLOURS, 0, ROWS)
	surface.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.SYSTEM), WORDS_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	_lay(Layer.BACK, File.BACK, 3)
	_lay(Layer.BUTTONS, File.MAPS + _count - 2, 2)
	var rows: Array = []
	var ways: Array = []
	for index: int in _count:
		var area := Rect2i(0, _area(index).position.y * Nds2d.TILE, WIDE * Nds2d.TILE - 1, TALL * Nds2d.TILE)
		rows.append([Rect2i(Nds2d.TILE, area.position.y, area.size.x + 1 - Nds2d.TILE * 2, area.size.y), Vector2i.ZERO, &"", area])
		ways.append([maxi(index - 1, 0), mini(index + 1, _count - 1), index, index])
	show_buttons(rows, ways, 0)
	for index: int in _count:
		_words.append(line(loose(), lines[index], Rect2i(2, _area(index).position.y + 1, 28, 2), INKS, 0, Vector2i.ZERO, Gen4Font.SYSTEM, WORDS_ROW))
	await fade(true)
	var chosen: int = NOTHING
	while chosen == NOTHING:
		await stepped
		chosen = _picked()
	page.sound(&"SEQ_SE_DECIDE2")
	cursor.clear()
	await _press(chosen)
	await shut()
	return chosen


func _lay(layer: int, member: int, priority: int) -> void:
	surface.layer(layer).load_tiles(files, ARCHIVE, File.TILES)
	surface.layer(layer).load_map(files, ARCHIVE, member)
	surface.set_priority(layer, priority)


func _area(index: int) -> Rect2i: ## In tiles.
	return Rect2i(0, FIRST[_count - 2] + index * APART[_count - 2], WIDE, TALL)


func paint(_button: int, _look: Look) -> void:
	pass


func _picked() -> int:
	return NOTHING if pad.hit(PokeButton.B) else super()


func _press(chosen: int) -> void: ## The others fade into what is behind them.
	var layer: Gen4Layer = surface.layer(Layer.BUTTONS)
	for index: int in _count:
		if index != chosen:
			layer.repaint(_area(index), OTHERS)
	_lay(Layer.MESSAGES, File.MAPS + _count - 2, 2)
	var alone := Rect2i(_area(chosen).position * Nds2d.TILE, _area(chosen).size * Nds2d.TILE)
	surface.layer(Layer.MESSAGES).shown = alone
	layer.parts = [Rect2i(0, 0, Gen4Surface.SIZE.x, alone.position.y), Rect2i(0, alone.end.y, Gen4Surface.SIZE.x, Gen4Surface.SIZE.y - alone.end.y)]
	for tick: int in range(1, PRESSED + 1):
		if tick == LIT_AT.x or tick == LIT_AT.y:
			surface.layer(Layer.MESSAGES).repaint(_area(chosen), LIT if tick == LIT_AT.x else COLOURS[chosen])
		var gone: int = mini(tick, Gen4Layer.WHOLE)
		layer.add_up(Gen4Layer.WHOLE - gone, gone + BRIGHTER)
		for index: int in _count:
			_words[index].visible = index == chosen or gone <= WORDS_LAST
		await stepped
