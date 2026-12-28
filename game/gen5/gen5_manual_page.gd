class_name Gen5ManualPage
extends Gen5StoryPage

## The in-game manual (`app/manual`): its categories or all its titles, and a title's pages with their pictures. Answers `{closed}`.

enum Ground { WORDS, BAR, BUTTONS, WALL } ## The lower screen's backgrounds.
enum Member { COLOURS = 0, TILES = 2, TOP_MAP = 4, LIST_MAP, PAGE_MAP }
enum Text { CATEGORIES, ALL, CHOOSE_CATEGORY, CHOOSE_TITLE, PAGE }
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 61, Gen5Layout.SECOND: 72} ## The topics are in the next.
const BAR_COLOURS: int = 3
const TOUCH_ROW: int = 1
const PLACES: Dictionary = {
	Gen5TouchBar.Round.LEFT: Vector2i(16, 168), Gen5TouchBar.Round.RIGHT: Vector2i(80, 168), Gen5TouchBar.Round.CLOSE: Vector2i(200, 168),
	Gen5TouchBar.Round.RETURN: Vector2i(232, 168),
}
const PROMPT := Rect2i(2, 21, 26, 3)
const PROMPT_Y: int = 4
const PAGE_X: int = 32
const TITLE := Rect2i(1, 0, 30, 2)
const PAPER := Rect2i(0, 2, 32, 19)
const PAPER_AT := Vector2i(4, 6)
const PALE_INKS := Vector2i(15, 2)
const INKS := Vector2i(1, 2)
const LEFT: int = Gen4List.CANCEL
const CLOSED: int = Gen4List.CANCEL - 1

var _book: Gen5Manual
var _texts: PackedStringArray
var _topics: PackedStringArray
var _picture := Sprite2D.new()
var _bar: Gen5TouchBar
var _prompt: Gen5Window
var _list: Gen5ManualList
var _by_pen: bool = false


func _init(game_data: GameData, state: Gen5State) -> void:
	super(game_data)
	_book = Gen5Manual.new(files, state)


func _tell() -> void:
	_paint()
	var place: int = 0
	var chosen: int = 0
	_lay_top(place)
	shade(DARK, 0, 0)
	await shaded()
	while chosen >= 0:
		chosen = await _choose()
		place = maxi(chosen, 0)
		if chosen == Text.CATEGORIES:
			await _read_categories()
		elif chosen == Text.ALL:
			await _read_titles(_book.titles)
		if chosen >= 0:
			_lay_top(place)
	leave({"closed": chosen == CLOSED}, DARK, LEVELS / 2)


func _paint() -> void:
	var bank: int = TEXTS[Gen5Layout.family(data.id)]
	_texts = data.gen4_text(bank)
	_topics = data.gen4_text(bank + 1)
	_picture.centered = false
	top.add_child(_picture)
	_picture.texture = _book.picture(_book.cover)
	bottom.colours.load(files, Gen5Manual.ARCHIVE, Member.COLOURS, 0, 2)
	Gen5Common.load_bar(bottom, data, Ground.BAR, BAR_COLOURS)
	_bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, PLACES, 1)
	_bar.apart = [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]
	_prompt = Gen5Window.open(bottom, data, Ground.WORDS, PROMPT)


func _lay(map: Member, prompt: String, across: int = 0) -> void:
	paint(bottom, Ground.WALL, Gen5Manual.ARCHIVE, Member.TILES, map)
	for button: Gen5TouchBar.Round in PLACES:
		_bar.show(button, button == Gen5TouchBar.Round.RETURN or button == Gen5TouchBar.Round.CLOSE and map == Member.TOP_MAP)
	_say(prompt, across)


func _say(prompt: String, across: int = 0) -> void:
	_prompt.fill(0)
	_prompt.colours(PALE_INKS.x, PALE_INKS.y, 0)
	_prompt.write(Gen5Font.of(data), prompt, across, PROMPT_Y)


func _lay_top(place: int) -> void:
	_lay(Member.TOP_MAP, "")
	_list = Gen5ManualList.new(
			bottom, data, Ground.BUTTONS, [[_texts[Text.CATEGORIES], false], [_texts[Text.ALL], false]], Vector2i(0, place), _by_pen, true)


func _choose() -> int: ## A row of the list, [constant LEFT] or [constant CLOSED]; the list is gone then.
	var out: int = Gen5Buttons.NOTHING
	while out == Gen5Buttons.NOTHING:
		await stepped
		if not _list.is_chosen():
			var done: Gen5TouchBar.Round = _step_bar()
			if done != Gen5TouchBar.Round.NONE:
				out = CLOSED if done == Gen5TouchBar.Round.CLOSE else LEFT
		if out == Gen5Buttons.NOTHING and not _bar.pushing():
			out = _list.step(pad)
			_hear(_list.heard)
	_by_pen = _list.by_pen
	_list.close()
	return out


func _step_bar() -> Gen5TouchBar.Round:
	var done: Gen5TouchBar.Round = _bar.step(pad)
	_hear(_bar.heard)
	return done


func _hear(what: StringName) -> void:
	if what != &"":
		sound(what)


func _read_categories() -> void:
	var rows: Array = _book.categories.map(func(category: Dictionary) -> Array: return [_topics[category.name], false])
	var place := Vector2i.ZERO
	while true:
		var chosen: int = await _pick(rows, Text.CHOOSE_CATEGORY, place)
		if chosen < 0:
			return
		place = _place()
		await _read_titles(_book.categories[chosen].titles)


func _read_titles(titles: Array[Dictionary]) -> void:
	var place := Vector2i.ZERO
	while true:
		var rows: Array = titles.map(func(title: Dictionary) -> Array: return [_topics[title.name], _book.is_new(title)])
		var chosen: int = await _pick(rows, Text.CHOOSE_TITLE, place)
		if chosen < 0:
			return
		place = _place()
		await _explain(titles[chosen])


func _pick(rows: Array, prompt: Text, place: Vector2i) -> int:
	_lay(Member.LIST_MAP, _texts[prompt])
	_list = Gen5ManualList.new(bottom, data, Ground.BUTTONS, rows, place, _by_pen)
	return await _choose()


func _place() -> Vector2i:
	return Vector2i(_list.scroll, _list.cursor)


func _explain(title: Dictionary) -> void:
	_book.read(title)
	_lay(Member.PAGE_MAP, "")
	var name_window: Gen5Window = Gen5Window.open(bottom, data, Ground.BUTTONS, TITLE)
	var paper: Gen5Window = Gen5Window.open(bottom, data, Ground.BUTTONS, PAPER)
	name_window.colours(PALE_INKS.x, PALE_INKS.y, 0)
	name_window.write(Gen5Font.of(data), _topics[title.name], 0, 1)
	paper.colours(INKS.x, INKS.y, 0)
	var page: int = 0
	_open(title, page, paper)
	_count(title, page)
	var done: Gen5TouchBar.Round = Gen5TouchBar.Round.NONE
	while done != Gen5TouchBar.Round.RETURN:
		await stepped
		done = _step_bar()
		if done in _bar.apart:
			_count(title, page)
		var way: Gen5TouchBar.Round = _bar.arrow(pad) if done == Gen5TouchBar.Round.NONE and not _bar.pushing() else Gen5TouchBar.Round.NONE
		if way != Gen5TouchBar.Round.NONE:
			_by_pen = _bar.touched(pad, way)
			_bar.push(way)
			_hear(_bar.heard)
			page += 1 if way == Gen5TouchBar.Round.RIGHT else -1
			_open(title, page, paper)
	Gen4Talk.drop(name_window)
	Gen4Talk.drop(paper)
	_picture.texture = _book.picture(_book.cover)


func _open(title: Dictionary, page: int, paper: Gen5Window) -> void:
	paper.fill(0)
	paper.write(Gen5Font.of(data), _topics[title.pages[page][0]], PAPER_AT.x, PAPER_AT.y)
	_picture.texture = _book.picture(title.pages[page][1])


func _count(title: Dictionary, page: int) -> void: ## The arrows and the number between them.
	var pages: int = title.pages.size()
	_bar.show(Gen5TouchBar.Round.LEFT, page > 0)
	_bar.show(Gen5TouchBar.Round.RIGHT, page < pages - 1)
	if pages > 1:
		_say(Gen4Text.filled(_texts[Text.PAGE], {0: str(page + 1), 1: str(pages)}), PAGE_X)
