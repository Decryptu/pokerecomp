class_name Gen4RankingsMachine
extends Gen4FieldFlow
## One of the machines of Jubilife's television station that show the records of friends (`rankings_machine.c`): a kind
## of records each, those of everybody met on one side of the hall and of the player's group on the other.

enum Text { EXIT = 13, ENTRY, FIRST_VALUE, WHICH = 22, EXPLANATIONS, DELETE = 36, SELECT, SURE, OWN }

const BANKS: Dictionary[StringName, int] = {&"diamond": 481, &"platinum": 532}
const VALUES: Array[int] = [15, 15, 15, 15, 15, 16, 19, 19, 18, 19, 21, 20, 17] ## The text of each record's.
const ARCHIVE: StringName = &"ranking"
const CORNER := Vector2i(4, 1)
const WIDE: int = 24
const TEXT_X: int = 8
const FRONT: int = LAYER - 1 ## Over the list and the bar on it.
const LABEL := Rect2i(8, 14, 8, 2)
const LABEL_AT := Vector2i(74, 120)
const BAR_AT := Vector2i(126, 16)
const QUESTION := Vector2i(25, 13)
const QUESTION_WIDE: int = 6
const REFUSED: StringName = &"SEQ_SE_DP_CUSTOM06"
enum Bar { PLAIN, ASKED } ## Its colours, after the red the cell has.

var _kind: Vector2i
var _group: bool
var _record: int = 0
var _at: int = 0 ## The entry to delete.
var _from := Vector2i.ZERO ## Where the list of records was left.
var _rows: Array[Dictionary] = []
var _list: Gen4List
var _window: Gen4Window
var _label: Gen4Window
var _bar: Gen4Sprite
var _plate: Gen4Sprite


func _init(over: Gen4Page, game_state: Gen4State, machine: int) -> void:
	super(over, game_state, over.data.gen4_text(BANKS[Gen4Layout.family(over.data.id)]))
	_kind = Gen4Rankings.KINDS[machine % Gen4Rankings.KINDS.size()]
	_group = machine >= Gen4Rankings.KINDS.size()
	_talk.layer = FRONT
	var colours := Gen4Palette.new()
	colours.load(page.files, ARCHIVE, 0)
	var cells: Gen4Cells = Gen4Cells.open(page.files, ARCHIVE, 1, 2, 3)
	_bar = page.top.sprite(cells, 0, BAR_AT, LAYER)
	_plate = page.top.sprite(cells, 1, LABEL_AT, LAYER, 1)
	for sprite: Gen4Sprite in [_bar, _plate]:
		sprite.palette = colours
	_bar.row = Bar.PLAIN
	_label = page.text_window(page.top, FRONT, LABEL)
	_label.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	_label.write(_font, _texts[Text.DELETE])
	_show_records()


func _show_records() -> void:
	_open(_kind.y + 1)
	_plate.visible = false
	_label.visible = false
	var rows: Array = range(_kind.y).map(func(index: int) -> Array: return [_texts[_kind.x + index], index])
	_list = Gen4List.new(_window, _font, rows + [[_texts[Text.EXIT], Gen4List.CANCEL]], rows.size() + 1, _from)
	_list.cursor = ""
	_list.text_x = TEXT_X
	_list.pager = Gen4List.Pager.PAD
	_list.draw()
	_point(_list.index())
	_write(Text.WHICH)
	_doing = _browse


func _open(lines: int) -> void:
	Gen4MartFlow.drop(_window)
	_window = _box(Rect2i(CORNER, Vector2i(WIDE, lines * 2)))


func _write(text: int) -> void:
	_talk.say(_texts[text], {"instant": true})


func _point(line: int) -> void:
	_bar.visible = true
	_bar.position = Vector2(BAR_AT + Vector2i(0, line * Gen4Font.HEIGHT))


func _browse(pad: Gen4Pad) -> void:
	var chosen: int = _list.step(pad)
	if _list.moved or chosen != Gen4List.NOTHING:
		page.sound(HEARD)
		_point(_list.index())
	if chosen == Gen4List.CANCEL:
		done = true
	elif chosen != Gen4List.NOTHING:
		_from = Vector2i(_list.top, _list.at)
		_record = _kind.x + chosen
		_at = 0
		_open(Gen4Rankings.PLACES)
		_plate.visible = true
		_label.visible = true
		_show_entries()
		_explain()


func _show_entries() -> void:
	_rows = Gen4Rankings.board(state, Gen4Layout.family(page.data.id), _record as Gen4Rankings.Record, _group)
	_window.fill(Gen4Font.PAPER)
	for line: int in _rows.size():
		var row: Dictionary = _rows[line]
		_window.write(_font, Gen4Text.filled(_texts[Text.ENTRY], {0: str(row["rank"]), 1: row["name"]}), TEXT_X, line * Gen4Font.HEIGHT)
		_window.write_right(_font, Gen4Text.filled(_texts[VALUES[_record]], {0: Gen4SummaryText.padded(row["value"], Gen4Rankings.DIGITS[_record])}), WIDE * Nds2d.TILE - TEXT_X, line * Gen4Font.HEIGHT)


func _explain() -> void:
	_bar.visible = false
	_write(Text.EXPLANATIONS + _record)
	_doing = func(pad: Gen4Pad) -> void:
		if Gen4MartFlow.pressed(pad):
			page.sound(HEARD)
			_show_records()
		elif pad.hit(PokeButton.SELECT):
			page.sound(HEARD)
			_select()


func _select() -> void:
	_at = mini(_at, _rows.size() - 1)
	_bar.row = Bar.PLAIN
	_point(_at)
	_write(Text.SELECT)
	_doing = _aim


func _aim(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.B):
		page.sound(HEARD)
		_explain()
	elif pad.hit(PokeButton.A):
		page.sound(HEARD)
		_ask_to_delete(_rows[_at]["place"])
	else:
		var to: int = clampi(_at + int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP)), 0, _rows.size() - 1)
		if to != _at:
			page.sound(HEARD)
			_at = to
			_point(_at)


func _ask_to_delete(place: int) -> void:
	_bar.row = Bar.ASKED
	if place == Gen4Rankings.OWN:
		page.sound(REFUSED)
		_tell(_texts[Text.OWN], func() -> void:
			page.sound(HEARD)
			_select())
		return
	_say(_texts[Text.SURE], _ask.bind(QUESTION, QUESTION_WIDE, func(yes: bool) -> void:
		if yes:
			Gen4Rankings.remove(state, _record as Gen4Rankings.Record, _group, place)
			_show_entries()
		_select()))


func close() -> void:
	super()
	for shown: Node in [_window, _label, _bar, _plate]:
		Gen4MartFlow.drop(shown)
