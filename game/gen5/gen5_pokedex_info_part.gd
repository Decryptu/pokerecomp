class_name Gen5PokedexInfoPart
extends Gen5PokedexPart

## The page with a Pokémon's entry (`zukan_detail_info`), and above it the same entry in another
## language it was met in, once its button is pushed.

const HIGHER: int = 24 ## The lower screen's entry is this much over its own place, the title's height.
const PLAIN := Vector3i(2, 12, 37) ## Colours, tiles and map of the upper screen without an entry.
const PLAIN_ROWS := Vector2i(4, 5)
const BUTTON_X: Array[int] = [2, 17, 38, 59, 80, 101] ## Of the languages, as [enum Gen5PokedexEntry.Language].
const BUTTON_Y: int = 91
const BUTTON_AREAS: Array[Rect2i] = [
	Rect2i(2, 91, 16, 15), Rect2i(19, 91, 20, 15), Rect2i(40, 91, 20, 15), Rect2i(61, 91, 20, 15), Rect2i(82, 91, 20, 15), Rect2i(103, 91, 20, 15),
]
const LOOKS: Array[Vector2i] = [Vector2i(8, 15), Vector2i(9, 16), Vector2i(10, 27), Vector2i(11, 17), Vector2i(12, 18), Vector2i(13, 19)] ## And pushed.
const CODES: Array[int] = [1, 3, 5, 4, 7, 8] ## As [method Gen5Dex.has_language] knows them.
const BLANKS: int = 4

var _entry: Gen5PokedexEntry
var _above: Gen5PokedexEntry
var _buttons: Array[Gen4Sprite] = []
var _pushed: int = -1
var _language: int = -1


func _open() -> void:
	_entry = Gen5PokedexEntry.new(page, page.bottom, HIGHER)
	var cells: Gen4Cells = page.cells(13, 28, 45)
	for number: int in LOOKS.size():
		_buttons.append(sprite(page.bottom, cells, LOOKS[number].x, Vector2i(BUTTON_X[number], BUTTON_Y)))
		_buttons.back().row = Gen5PokedexTabs.TAB_ROW
	_plain()
	change()


func _plain() -> void:
	if _above != null:
		_above.close()
		_above = null
	page.top.drop(MIDDLE)
	page.top.drop(FRONT)
	page.top.colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(PLAIN.x), PLAIN_ROWS.x, 2)
	page.put(page.top, BACK, PLAIN.y, PLAIN.z)
	page.top.set_priority(BACK, 3)
	page.top.layer(BACK).repaint(Rect2i(0, 0, 32, LOWEST), PLAIN_ROWS.x)
	page.top.layer(BACK).repaint(Rect2i(0, LOWEST, 32, 3), PLAIN_ROWS.y)


func close() -> void:
	_entry.close()
	if _above != null:
		_above.close()
	super()


func step() -> void:
	_blanks += Gen4StorageClock.TICKS
	if _blanks >= BLANKS:
		_blanks -= BLANKS
		page.top.layer(BACK).scroll.x += 1
		page.bottom.layer(BACK).scroll.x += 1
	if _pushed >= 0 and _buttons[_pushed].finished():
		_buttons[_pushed].play(LOOKS[_pushed].x)
		_pushed = -1
		_free(true)


func _free(on: bool) -> void: ## The bar, which waits for a language's button.
	page.tabs.bar.enable_all(on)
	page.tabs.select(page.at)


func change() -> void: ## In the language that was chosen, if this one was met in it too.
	var species: int = page.species_shown()
	_entry.show(page.dex.shown(species), page.dex.has(species, true))
	for number: int in _buttons.size():
		_buttons[number].visible = page.dex.has_language(species, CODES[number])
	if _language >= 0 and _buttons[_language].visible:
		_show_above()
	elif _language >= 0:
		_light(false)
		_language = -1
		_plain()


func _show_above() -> void:
	if _above == null:
		_above = Gen5PokedexEntry.new(page, page.top, 0)
	var species: int = page.species_shown()
	_above.show(page.dex.shown(species), page.dex.has(species, true), _language as Gen5PokedexEntry.Language)


func _light(on: bool) -> void:
	_buttons[_language].row = Gen5PokedexTabs.TAB_ROW + (Gen5PokedexTabs.GLOW if on else 0)


func heed(pad: Gen4Pad) -> void:
	if _pushed >= 0:
		pad.hush()
		return
	for number: int in _buttons.size():
		if _buttons[number].visible and number != _language and pad.touched_in(BUTTON_AREAS[number]):
			_push(number, true)
			return
	var way: int = int(pad.again(PokeButton.R) or pad.hit(PokeButton.A)) - int(pad.again(PokeButton.L))
	if way == 0:
		return
	var from: int = _language if _language >= 0 else -1
	way = way if _language >= 0 else 1
	for count: int in range(1, _buttons.size() + int(_language < 0)):
		var number: int = posmod(from + way * count, _buttons.size())
		if _buttons[number].visible:
			_push(number, false)
			return


func _push(number: int, by_pen: bool) -> void:
	if _language >= 0:
		_light(false)
	_language = number
	_light(true)
	_show_above()
	_pushed = number
	_buttons[number].play(LOOKS[number].y, true)
	page.sound(Gen5PokedexTabs.TAB_SOUND)
	Gen5PokedexScreen.by_pen = by_pen
	_free(false)
