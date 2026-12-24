class_name Gen3BattleReferee
extends RefCounted # The Battle Arena's referee over the battle: a message box of their own, and the window their judgment is drawn up in, as steps for [Gen3BattleScreen].

const WINDOW := Rect2i(5, 0, 20, 14)
const TEXT := Rect2i(2, 15, 27, 4)
const INK: Array[int] = [2, 3, 1]
const BLACK_INK: int = 6
const DARKENED: int = 0x7FFFFF1C # Every bank but the text's and the bank the cartridge gives the marks.
const HALF: int = 8
const DELAY: int = 4
const MARK_TILES: int = 4 # Each: a cross, a triangle, a circle and a piece of the line over the totals.
const LINE: int = 3
const MARK_X: Array[int] = [72, 152]
const FIRST_MARK_Y: int = 32
const LINE_Y: int = 76
const LINE_X: int = 56
const LINE_PIECES: int = 8
const NAMES: Array[Rect2i] = [Rect2i(48, 8, 64, 16), Rect2i(128, 8, 64, 16)]
const VERSUS := Rect2i(112, 8, 16, 16)
const HEADINGS: Dictionary = {"mind": Rect2i(96, 32, 48, 16), "skill": Rect2i(96, 48, 48, 16), "body": Rect2i(96, 64, 48, 16)}
const TITLE := Rect2i(64, 88, 112, 16)
const PLAYER_INK: Array[int] = [1, 15]
const OTHER_INK: Array[int] = [13, 15]
const SE_MARK: int = 265
const SE_VERDICT: int = 266

var printer: Gen3Printer
var shown: bool = false
var _scene: Gen3BattleScene
var _frame: Image
var _table: Image


func _init(scene: Gen3BattleScene) -> void:
	_scene = scene


func box(open: bool) -> Array[Callable]:
	return [_open if open else _close]


func say(text: PackedByteArray, speed: int) -> Array[Callable]:
	return [func() -> bool:
		printer.start(text, speed)
		return true, func() -> bool: return printer.done()]


func judge(event: Dictionary) -> Array[Callable]:
	match int(event["step"]):
		Gen3BattleHalls.Judgment.OPEN:
			return [_fade.bind(0, HALF), _settled, _draw_table.bind(event)]
		Gen3BattleHalls.Judgment.VERDICT:
			return [_sound.bind(SE_VERDICT)]
		Gen3BattleHalls.Judgment.CLOSE:
			return [_clear_table, _fade.bind(HALF, 0), _settled]
	return [_sound.bind(SE_MARK), _mark.bind(event)]


func _fade(from: int, to: int) -> bool:
	return _scene.stage.palette.begin_fade(DARKENED, DELAY, from, to, 0)


func _settled() -> bool:
	return not _scene.stage.palette.fade_active


func _sound(number: int) -> bool:
	_scene.sound(number)
	return true


func _open() -> bool: # `DrawArenaRefereeTextBox`.
	if _frame == null:
		var config: Dictionary = _scene.data.world_text_box()
		var colors: PackedInt32Array = Gen3Canvas.colors(config.get("frame_palette", PackedByteArray()))
		colors.resize(16)
		colors[BLACK_INK] = Gen3FieldVram.rgba(0)
		_frame = Gen3SceneBox.frame_picture(_scene.engine, config.get("frame", PackedByteArray()), TEXT, colors)
		printer = Gen3Printer.new(_scene.box.font, TEXT.size * 8, colors, INK, {"top": Vector2i(0, 1), "arrow": Gen3Printer.arrow_frames(_scene.data, _scene.engine, colors)})
	printer.start("")
	shown = true
	_scene.box.popups = _scene.box.popups + [[_frame, Vector2i.ZERO], [printer.image, TEXT.position * 8]]
	return true


func _close() -> bool:
	shown = false
	_drop([_frame, printer.image] if printer != null else [])
	return true


func _drop(pictures: Array) -> void:
	_scene.box.popups = _scene.box.popups.filter(func(row: Array) -> bool: return not row[0] in pictures)


func _draw_table(event: Dictionary) -> bool:
	_table = _scene.box.window(WINDOW)
	for side: int in 2:
		_write(NAMES[side], String(event["names"][side]), PLAYER_INK if side == 0 else OTHER_INK)
	_write(VERSUS, String(event["versus"]), OTHER_INK)
	for heading: String in HEADINGS:
		_write(HEADINGS[heading], String(event[heading]), OTHER_INK)
	_write(TITLE, String(event["title"]), OTHER_INK)
	_scene.box.popups = [[_table, WINDOW.position * 8]] + _scene.box.popups
	for piece: int in LINE_PIECES:
		_place(LINE, Vector2i(LINE_X + piece * 16, LINE_Y))
	return true


func _write(area: Rect2i, text: String, pair: Array[int]) -> void:
	var local := Rect2i(area.position - WINDOW.position * 8, area.size)
	var paper: int = _scene.box.ink(14)
	_table.fill_rect(local, Color8(paper & 0xFF, paper >> 8 & 0xFF, paper >> 16 & 0xFF))
	var bytes: PackedByteArray = Gen3Text.encode(text)
	var x: int = maxi(local.size.x - _scene.box.font.width(bytes), 0) / 2
	_scene.box.font.draw(_table, local.position + Vector2i(x, 1), bytes, PackedInt32Array([_scene.box.ink(pair[0]), _scene.box.ink(pair[1])]))


func _mark(event: Dictionary) -> bool: # `ShowJudgmentSprite`: a side's 2 points are a circle, 1 a triangle and none a cross.
	var row: int = int(event["step"]) - Gen3BattleHalls.Judgment.MIND
	for side: int in 2:
		_place(int(event["marks"][side]), Vector2i(MARK_X[side], FIRST_MARK_Y + row * 16))
	_write(TITLE, String(event["title"]), OTHER_INK)
	return true


func _place(kind: int, at: Vector2i) -> void:
	var mark: Image = Gen3Canvas.tiles(_scene.assets.bytes("judgment_marks"), Gen3Canvas.colors(_scene.assets.bytes("judgment_palette")), 2, kind * MARK_TILES, MARK_TILES)
	_table.blend_rect(mark, Rect2i(Vector2i.ZERO, mark.get_size()), at - WINDOW.position * 8)


func _clear_table() -> bool:
	_drop([_table])
	_scene.sounds.append({"kind": "music_volume", "volume": Gen3BattleHalls.LOUD})
	return true
