class_name Gen3BattleTutor
extends RefCounted # Oak and the Poké Dude over FireRed's lessons: a box of their own on a field gone half dark, as steps for [Gen3BattleScreen].

const DARKENED: int = 0xFFFFFF7E # Every bank but the message box's and this one's.
const HALF: int = 8
const DELAY: int = 4
const FRAME_AREA := Rect2i(0, 112, 240, 48)
const TEXT_AREA := Rect2i(16, 120, 208, 32)
const ROWS: Array = [[0, 1, 2, 3, 4], [5, 6, 7, 8, 9], [10, 11, 7, 12, 13]] # The frame's tiles by row; the lower three mirror them.
const INK: Array[int] = [2, 3, 1]
const BLACK_INK: int = 6
const FOCUS_TAG: int = 0xD709 # `TAG_HEALTHBOX_PALS_1`; the next is the bar's.

var printer: Gen3Printer
var shown: bool = false
var _asking: bool = false # The Poké Dude waits for A once he has spoken, where Oak's texts end on a prompt.
var _scene: Gen3BattleScene
var _frame: Image
var _lit: Gen3Healthbox
var _banks := Vector2i.ZERO


func _init(scene: Gen3BattleScene) -> void:
	_scene = scene


func frame(held: bool, pressed: bool) -> bool: # True on a frame a prompt was answered.
	if shown and _asking and printer.done():
		_asking = not pressed
		return pressed
	return shown and printer.frame(held, pressed)


func waiting() -> bool:
	return printer.waiting() or _asking and printer.done()


func say(text: PackedByteArray, speed: int, focus: int, last: bool) -> Array[Callable]: # The field stays dark until the [param last] of several remarks.
	var out: Array[Callable] = [_settled]
	if not shown:
		out.append_array([_fade.bind(DARKENED, 0, HALF), _settled, _open])
	if focus >= 0:
		out.append_array([_light.bind(focus), _settled])
	out.append_array([func() -> bool:
		printer.start(text, speed)
		_asking = _scene.setup.has("pokedude")
		return true, func() -> bool: return printer.done() and not _asking])
	if focus >= 0:
		out.append_array([_dim, _settled, _release])
	if last:
		out.append_array([_fade.bind(DARKENED, HALF, 0), _settled, _close])
	return out


func _fade(selected: int, from: int, to: int) -> bool:
	return _scene.stage.palette.begin_fade(selected, DELAY, from, to, 0)


func _settled() -> bool:
	return not _scene.stage.palette.fade_active


func _open() -> bool: # `BtlCtrl_DrawVoiceoverMessageFrame`.
	if _frame == null:
		_draw_frame()
	printer.start("")
	shown = true
	_scene.box.popups = _scene.box.popups + [[_frame, FRAME_AREA.position], [printer.image, TEXT_AREA.position]]
	return true


func _close() -> bool:
	shown = false
	_scene.box.popups = _scene.box.popups.filter(func(row: Array) -> bool: return row[0] != _frame and row[0] != printer.image)
	return true


func _draw_frame() -> void:
	var box: Dictionary = _scene.data.world_text_box()
	var colors: PackedInt32Array = Gen3Canvas.colors(box.get("frame_palette", PackedByteArray()))
	colors.resize(16)
	colors[BLACK_INK] = Gen3FieldVram.rgba(0)
	var tiles: Image = Gen3Canvas.tiles(box.get("frame", PackedByteArray()), colors, 20)
	var last: int = FRAME_AREA.size.x / 8 - 1
	_frame = Image.create_empty(FRAME_AREA.size.x, FRAME_AREA.size.y, false, Image.FORMAT_RGBA8)
	for y: int in 3:
		for x: int in last + 1:
			var column: int = x if x < 2 else (x - last + 4 if x > last - 2 else 2)
			_frame.blit_rect(tiles, Rect2i(int(ROWS[y][column]) * 8, 0, 8, 8), Vector2i(x, y) * 8)
	var lower: Image = _frame.get_region(Rect2i(0, 0, FRAME_AREA.size.x, 24))
	lower.flip_y()
	_frame.blit_rect(lower, Rect2i(Vector2i.ZERO, lower.get_size()), Vector2i(0, 24))
	_frame.fill_rect(Rect2i(TEXT_AREA.position - FRAME_AREA.position, TEXT_AREA.size), Color.from_rgba8(colors[1] & 0xFF, colors[1] >> 8 & 0xFF, colors[1] >> 16 & 0xFF))
	printer = Gen3Printer.new(_scene.box.font, TEXT_AREA.size, colors, INK, {"style": Gen3Font.MALE, "top": Vector2i(0, 1), "line": 15, "arrow": Gen3Printer.arrow_frames(_scene.data, _scene.engine, colors)})


func _light(battler: int) -> bool: # `DoLoadHealthboxPalsForLevelUp`: palettes of its own for the one box, then out of the dark.
	var box: Gen3Healthbox = _scene.mons.views[battler].healthbox
	if box == null:
		return true
	var palette: Gen3BattlePalette = _scene.stage.palette
	_lit = box
	_banks = Vector2i(box.main.palette, box.bar.palette)
	var own := Vector2i(palette.alloc_sprite(FOCUS_TAG) & 15, palette.alloc_sprite(FOCUS_TAG + 1) & 15)
	for pair: Vector2i in [Vector2i(_banks.x, own.x), Vector2i(_banks.y, own.y)]:
		var from: int = (Gen3Palette.OBJ_OFFSET + pair.x * 16) * 2
		palette.load(palette.unfaded.slice(from, from + 32), Gen3Palette.OBJ_OFFSET + pair.y * 16)
	_tint(own)
	return _fade(_focus_banks(), HALF, 0)


func _dim() -> bool:
	return _lit == null or _fade(_focus_banks(), 0, HALF)


func _release() -> bool: # `DoFreeHealthboxPalsForLevelUp`.
	if _lit != null:
		_tint(_banks)
		for tag: int in [FOCUS_TAG, FOCUS_TAG + 1]:
			_scene.stage.palette.sprite_tags[_scene.stage.palette.sprite_index(tag)] = 0xFFFF
		_lit = null
	return true


func _focus_banks() -> int:
	return (1 << _lit.main.palette | 1 << _lit.bar.palette) << 16


func _tint(banks: Vector2i) -> void:
	_lit.main.palette = banks.x
	_lit.other.palette = banks.x
	_lit.bar.palette = banks.y
