class_name Gen4PoketchLinkSearcher
extends Gen4PoketchApp
## `link_searcher`: it looks for other consoles that are playing together. There is no radio here, so it finds none.
## Its refusal inside a Pokémon Center is not here: no map of any of the games is of the type it asks for.

enum Mode { TITLE, SEARCHING, RESULTS, ERROR }
enum Line { TITLE, SEARCHING, ERROR, STAND_STILL = 4, STATUS, FIRST_KIND, TOUCH = 10 }

const AREA := Rect2i(2, 2, 24, 20)
const CONSOLE := Vector2i(112, 150)
const ABOVE := Vector2i(112, 102)
const PLAYING: int = 0 ## Sequences: two consoles, the waves, a bubble and a console alone.
const WAVES: int = 1
const BUBBLE: int = 2
const ALONE: int = 3
const SEARCH: int = 60 ## Steps.
const KINDS: int = 4

var _mode: Mode = Mode.TITLE
var _since: int = 0
var _page: Gen4Window
var _signs: Array[Gen4Sprite] = []


func open() -> void:
	paper(96, 95)
	_page = text_box(AREA)
	var look: Gen4Cells = cells(99, 97, 98)
	for sequence: int in [PLAYING, WAVES, BUBBLE, ALONE]:
		_signs.append(add(look, sequence, CONSOLE if sequence in [PLAYING, ALONE] else ABOVE))
	_title()


func step() -> void:
	var tap: bool = tapped() != Gen4Pad.NO_TOUCH
	match _mode:
		Mode.TITLE:
			if tap:
				_search()
		Mode.SEARCHING: _wait_for_others()
		_:
			if tap or _mode == Mode.RESULTS and _disturbed():
				_title()
				sound(PRESSED)


func _disturbed() -> bool: ## `CheckPlayerMoving`
	return watch.moved or not watch.calm()


func _wait_for_others() -> void:
	_since += 1
	if _disturbed():
		_complain()
	elif _since > SEARCH:
		_results()


func _show(mode: Mode, shown: Array[int]) -> void:
	_mode = mode
	_since = 0
	for sequence: int in _signs.size():
		_signs[sequence].visible = sequence in shown
		_signs[sequence].play(sequence, true)
	_page.fill(PAPER)


func _title() -> void:
	_show(Mode.TITLE, [ALONE])
	_page.write_centred(font(), text(Bank.LINKS, Line.TITLE), 8)
	var words: String = text(Bank.LINKS, Line.TOUCH)
	_page.write_centred(font(), words, 64 - (words.count("\n") + 1) * 8)


func _search() -> void:
	_show(Mode.SEARCHING, [ALONE, WAVES])
	_page.write_centred(font(), text(Bank.LINKS, Line.SEARCHING), 16)
	sound(PRESSED)


func _complain() -> void: ## The player moved.
	_show(Mode.ERROR, [ALONE, BUBBLE])
	_page.write_centred(font(), text(Bank.LINKS, Line.ERROR), 8)
	_page.write_centred(font(), text(Bank.LINKS, Line.STAND_STILL), 24)
	sound(REFUSED)


func _results() -> void:
	_show(Mode.RESULTS, [PLAYING])
	_page.write_centred(font(), text(Bank.LINKS, Line.STATUS), 8)
	for kind: int in KINDS:
		_page.write(font(), text(Bank.LINKS, Line.FIRST_KIND + kind), 8, 32 + 16 * kind)
		_page.write(font(), "00", 160, 32 + 16 * kind)
	sound(PRESSED)
