class_name Gen5AvenueRecords
extends Gen5Counter

## Join Avenue's nine rankings in a window over the field (`JoinAvenueRecords_PrintPage`). Answers the page it was left on.

enum Text { PAGE = 2173, RANK = 2182, NAME, COLON, VALUE }

const WINDOW: StringName = &"records"
const AREA := Rect2i(1, 1, 30, 22)
const MIDDLE: int = 120 ## Dots.
const FIRST_Y: int = 24
const LINE: int = 16
const RANK_RIGHT: int = 40
const NAME_X: int = 56
const COLON_X: int = 128
const VALUE_RIGHT: int = 216

var _talk: Gen5Talk
var _pages: Array
var _at: int


func _init(over: Gen4Page, talk: Gen5Talk, row: Dictionary) -> void: ## [param row] is the script's.
	super(over, null, {})
	_talk = talk
	_pages = row.pages
	_at = int(row.page)
	_doing = _turn
	_draw()


func _turn(pad: Gen4Pad) -> void:
	var by: int = int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT))
	if pad.confirmed():
		page.sound(&"SEQ_SE_CANCEL1")
		_talk.close_window(WINDOW)
		answer = _at
		done = true
	elif by != 0:
		page.sound(&"SEQ_SE_SELECT1")
		_at = posmod(_at + by, _pages.size())
		_draw()


func _draw() -> void:
	var texts: PackedStringArray = page.data.gen4_text(GameData.GEN5_SCRIPT_TEXTS + Gen5Avenue.BANK)
	var font: Gen4Font = Gen5Font.of(page.data)
	var window: Gen5Window = _talk.panel(WINDOW, AREA, "")
	var title: String = _pages[_at].title
	window.write(font, title, MIDDLE - font.text_width(title) / 2, 0)
	var people: Array = _pages[_at].people
	var rank: int = 1
	for index: int in people.size():
		var y: int = FIRST_Y + index * LINE
		if index > 0 and people[index].value != people[index - 1].value:
			rank = index + 1
		window.write_right(font, Gen4Text.filled(texts[Text.RANK], {0: str(rank)}), RANK_RIGHT, y)
		window.write(font, Gen4Text.filled(texts[Text.NAME], {0: people[index].name}), NAME_X, y)
		window.write(font, texts[Text.COLON], COLON_X, y)
		window.write_right(font, Gen4Text.filled(texts[Text.VALUE], {0: str(people[index].value)}), VALUE_RIGHT, y)
