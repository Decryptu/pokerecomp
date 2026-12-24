class_name Gen3BattleList
extends Gen3Screen # A plain list of choices, which keeps a battle playable where its host opens no party, bag or summary page.

const VISIBLE: int = 8
const TOP := Vector2i(16, 24)
const LINE: int = 16
const INK: Array[int] = [0xFF424242, 0xFFC6C6C6]
const FAINT: Array[int] = [0xFFA0A0A0, 0xFFE0E0E0]
const PAPER: int = 0xFFF8F8F8
const BAND: int = 0xFFF0D8B8

var title: String = ""
var rows: Array = [] # `text`, `note` and `usable`.
var cancel: bool = true
var cursor: int = 0
var _font: Gen3Font
var _shown: Image
var _dirty: bool = true


func _init(data: GameData, options: Dictionary) -> void:
	_font = Gen3Font.new(data.gen3_assets(&"ui"), Gen3FieldInput.ENGINES.get(data.id, &"emerald"))
	title = String(options.get("title", ""))
	rows = options.get("rows", [])
	cancel = bool(options.get("cancel", true)) or not rows.any(func(row: Dictionary) -> bool: return bool(row.get("usable", true)))


func frame(_held: Array[int], pressed: Array[int]) -> void:
	if PokeButton.B in pressed and cancel:
		sound("select")
		finish({})
	elif PokeButton.A in pressed and cursor < rows.size() and bool(rows[cursor].get("usable", true)):
		sound("select")
		finish({"index": cursor})
	else:
		var way: int = int(PokeButton.DOWN in pressed) - int(PokeButton.UP in pressed)
		if way != 0 and not rows.is_empty():
			cursor = posmod(cursor + way, rows.size())
			sound("select")
			_dirty = true


func picture() -> Image:
	if not _dirty:
		return _shown
	_dirty = false
	_shown = Gen3Canvas.solid(Gen3Canvas.SIZE, PAPER).duplicate()
	_font.draw(_shown, Vector2i(8, 4), title, PackedInt32Array(INK))
	var first: int = clampi(cursor - VISIBLE / 2, 0, maxi(rows.size() - VISIBLE, 0))
	for line: int in mini(VISIBLE, rows.size()):
		var row: Dictionary = rows[first + line]
		var at: Vector2i = TOP + Vector2i(0, line * LINE)
		if first + line == cursor:
			_shown.blend_rect(Gen3Canvas.solid(Vector2i(208, LINE), BAND), Rect2i(0, 0, 208, LINE), at)
		var ink := PackedInt32Array(INK if bool(row.get("usable", true)) else FAINT)
		_font.draw(_shown, at, String(row.get("text", "")), ink)
		_font.draw_right(_shown, at + Vector2i(204, 0), String(row.get("note", "")), ink)
	return _shown
