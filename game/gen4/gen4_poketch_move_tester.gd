class_name Gen4PoketchMoveTester
extends Gen4PoketchApp
## `move_tester`: how a type of move does against one or two types of Pokémon.

const NONE: int = -1
const ORDER: Array[int] = [0, 10, 11, 13, 12, 15, 1, 3, 4, 2, 14, 6, 5, 7, 16, 17, 8] ## `sMoveTesterTypeOrder`, for the arrows alone.
const ARROWS: Array[Vector2i] = [Vector2i(28, 128), Vector2i(116, 128), Vector2i(108, 40), Vector2i(196, 40), Vector2i(108, 72), Vector2i(196, 72)]
const BOXES: Array[Rect2i] = [Rect2i(6, 15, 6, 2), Rect2i(16, 4, 6, 2), Rect2i(16, 8, 6, 2)] ## The move's type, then the Pokémon's: tiles.
const VERDICT := Rect2i(3, 19, 22, 2)
const REGULAR: int = 3 ## Marks of a hit that is neither weak nor strong.
const NO_TYPE: int = 6 ## The bank's entry for it, after one for each number of marks.
const MARKS: int = 5
const MARK: int = 4 ## The sequences of one that counts and of one that does not.
const NO_MARK: int = 5

var _types: Array[int] = [0, 0, NONE]
var _arrows: Array[Gen4Sprite] = []
var _marks: Array[Gen4Sprite] = []
var _boxes: Array[Gen4Window] = []
var _verdict: Gen4Window
var _down: bool = false


func open() -> void:
	paper(61, 60)
	_types = watch.memory.get("types", _types)
	var look: Gen4Cells = cells(64, 62, 63)
	for index: int in ARROWS.size():
		var at: Vector2i = ARROWS[index]
		_arrows.append(add(look, index % 2 * 2, at))
		buttons.add(at.x - 12, at.y - 16, at.x + 12, at.y + 16)
	for index: int in MARKS:
		_marks.append(add(look, NO_MARK, Vector2i(44 + 8 * index, 48)))
	for area: Rect2i in BOXES:
		_boxes.append(text_box(area))
	_verdict = text_box(VERDICT)
	_show()


func close() -> void:
	watch.memory["types"] = _types


func step() -> void:
	if not _down and buttons.took(Gen4PoketchButtons.Event.TOUCH):
		_down = true
		_arrows[buttons.button].play(buttons.button % 2 * 2 + 1)
		sound(PRESSED)
	elif _down and buttons.event in [Gen4PoketchButtons.Event.DRAG, Gen4PoketchButtons.Event.TAP]:
		_down = false
		_arrows[buttons.button].play(buttons.button % 2 * 2)
		if buttons.take() == Gen4PoketchButtons.Event.TAP:
			_turn(buttons.button / 2, 1 if buttons.button % 2 == 1 else -1)
			_show()


func _turn(which: int, by: int) -> void: ## `GetTypeAfterShift`; the second type may be none, which lies between the last and the first.
	if _types[which] == NONE:
		_types[which] = ORDER[0 if by > 0 else -1]
		return
	var index: int = ORDER.find(_types[which]) + by
	if index in range(ORDER.size()):
		_types[which] = ORDER[index]
	else:
		_types[which] = NONE if which == 2 else ORDER[posmod(index, ORDER.size())]


func _show() -> void:
	var names: PackedStringArray = watch.data.gen4_names(&"type_names")
	for which: int in _boxes.size():
		_boxes[which].fill(PAPER)
		_boxes[which].write_centred(font(), text(Bank.MOVE_TESTER, NO_TYPE) if _types[which] == NONE else names[_types[which]])
	var count: int = marks(watch.data.gen4_type_chart(), _types[0], _types[1], _types[2])
	_verdict.fill(PAPER)
	_verdict.write(font(), text(Bank.MOVE_TESTER, count), 0, 0)
	for index: int in MARKS:
		_marks[index].play(MARK if index < count else NO_MARK)


static func marks(chart: PackedInt32Array, attack: int, first: int, second: int) -> int: ## `GetExclamationCount`: 0 to 5. The application's own chart says the same as the battles'.
	var out: int = REGULAR
	for at: int in range(0, chart.size() - 2, 3):
		if chart[at] != attack or chart[at + 1] not in [first, second]:
			continue
		if chart[at + 2] == 0:
			return 0
		out += signi(chart[at + 2] - Gen2Layout.MATCHUP_EFFECTIVE)
	return out
