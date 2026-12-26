class_name Gen4AthleticsCards
extends RefCounted

## What the Data Cards tell of the Pokéathlon, a third of it over the field until a press (`pokeathlon_records.c`).

const BANK: int = 277
const AREA := Rect2i(2, 1, 28, 22)
const WIDTH: int = 224
const EDGE: int = 8 ## Free on every side.
const LINES: int = 10 ## Of each part; the last has one less.
const COUNT: int = 29
const TIME: int = 9 ## The line that tells how long was played, in minutes.
const WINS: int = 10 ## The first of the ten events'.
const MOST_HOURS: int = 999
enum Entry { UNKNOWN_VALUE = 1, HOURS, UNKNOWN, NAMES }
## By line, the card that has to be bought before it is told, from 1.
const CARDS: Array[int] = [0, 1, 2, 25, 21, 22, 0, 19, 20, 27, 5, 7, 18, 8, 9, 17, 6, 16, 10, 24, 26, 3, 4, 14, 23, 13, 11, 12, 15]
const COUNTERS: Dictionary[int, Gen4Athletics.Counter] = {
	0: Gen4Athletics.Counter.JOINED, 1: Gen4Athletics.Counter.FIRSTS, 2: Gen4Athletics.Counter.LASTS, 3: Gen4Athletics.Counter.BONUSES,
	4: Gen4Athletics.Counter.EVENT_FIRSTS, 5: Gen4Athletics.Counter.EVENT_LASTS, 6: Gen4Athletics.Counter.LINK_JOINED,
	7: Gen4Athletics.Counter.LINK_FIRSTS, 8: Gen4Athletics.Counter.LINK_LASTS, 20: Gen4Athletics.Counter.ORDERS, 21: Gen4Athletics.Counter.DASHES,
	22: Gen4Athletics.Counter.JUMPS, 23: Gen4Athletics.Counter.TACKLES, 24: Gen4Athletics.Counter.SWITCHES, 25: Gen4Athletics.Counter.IMPEDED,
	26: Gen4Athletics.Counter.POINTS, 27: Gen4Athletics.Counter.FAILED, 28: Gen4Athletics.Counter.FALLS,
}

var _athletics: Gen4Athletics
var _texts: PackedStringArray
var _font: Gen4Font
var _shown: bool = false ## Since a step before this one: the press that asked for it does not close it.


func _init(data: GameData, state: Gen4State) -> void:
	_athletics = Gen4Athletics.new(state)
	_texts = data.gen4_text(BANK)
	_font = Gen4Font.of(data)


func lines(part: int) -> Array: ## Texts with their places in the window.
	var out: Array = []
	for line: int in range(part * LINES, mini((part + 1) * LINES, COUNT)):
		var y: int = EDGE + (line - part * LINES) * Gen4Font.HEIGHT
		if CARDS[line] != 0 and CARDS[line] - 1 not in _athletics.state.extra.get("data_cards", []):
			out.append([_texts[Entry.UNKNOWN], Vector2i(EDGE, y)])
			out.append([_texts[Entry.UNKNOWN_VALUE], Vector2i(EDGE, y)])
			continue
		var value: String = value_of(line)
		out.append([_texts[Entry.NAMES + line], Vector2i(EDGE, y)])
		out.append([value, Vector2i(WIDTH - _font.text_width(value) - EDGE, y)])
	return out


func value_of(line: int) -> String:
	if line >= WINS and line < WINS + Gen4Athletics.EVENTS:
		return _padded(_athletics.won(line - WINS), 7)
	if line != TIME:
		return _padded(_athletics.counter(COUNTERS[line]), 7)
	var minutes: int = mini(_athletics.counter(Gen4Athletics.Counter.MINUTES), Gen4Athletics.MOST)
	return Gen4Text.filled(_texts[Entry.HOURS], {0: _padded(minutes / 60, 3, MOST_HOURS), 1: "%02d" % (minutes % 60)})


static func _padded(number: int, places: int, most: int = Gen4Athletics.MOST) -> String:
	return Gen4AthleticsPage.padded(mini(number, most), places)


func gone(page: Gen4FieldPage, pad: Gen4Pad) -> bool: ## Asked every step.
	if _shown and (pad.touched or pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		page.sound(&"SEQ_SE_DP_DECIDE")
		return true
	_shown = true
	return false
