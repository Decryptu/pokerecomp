class_name Gen3MenuBox
extends RefCounted # The windows full-screen pages share with the field: user frame, dialogue box, list cursor and their ink.

const DIALOGUE_TEXT: Dictionary = {&"ruby": Vector2i(16, 120), &"firered": Vector2i(16, 122), &"emerald": Vector2i(16, 121)}
const RUBY_CURSOR: int = 0x2D9F # `outline_cursor_12`'s colour, which every `InitMenu` passes.
const CURSOR: int = 0xEF # ▶.
const STEP_STAGES: Array[int] = [2, 8, 12] # `Task_ComputerScreenOpenEffect`: dark, then the line widens, then the picture opens.

var engine: StringName
var font: Gen3Font
var ink := PackedInt32Array() # Text and shadow on [member paper], as the field's menus print.
var paper: int = 0
var _sheet: Image
var _dialogue: Image


func _init(data: GameData, engine_name: StringName, frame: int = 0) -> void: # [param frame] is OPTION's window type, from 0.
	engine = engine_name
	var ui: Gen3Assets = data.gen3_assets(&"ui")
	font = Gen3Font.new(ui, engine)
	_sheet = Gen3Canvas.tiles(ui.bytes("frame_%d" % frame), Gen3Canvas.colors(ui.bytes("frame_palette_%d" % frame)), 9)
	var config: Dictionary = data.world_text_box()
	var colors: PackedInt32Array = Gen3Canvas.colors(config.get("frame_palette", PackedByteArray()), true)
	var row: Array = Gen3FieldMessage.ENGINES[engine]["colors"]
	colors.resize(16)
	ink = PackedInt32Array([colors[row[0]], colors[row[2]]])
	paper = colors[row[1]]
	_dialogue = _draw_dialogue(config, engine) if not config.is_empty() else Gen3Canvas.solid(Gen3Canvas.SIZE, Gen3Canvas.CLEAR)


static func _draw_dialogue(config: Dictionary, engine_name: StringName) -> Image:
	var palette := Gen3Palette.new()
	var message := Gen3FieldMessage.new(config, engine_name, palette)
	message.show(PackedByteArray([Gen3Text.EOS]), "messageinstant", 0)
	var overlay: Dictionary = message.overlay()
	var map := PackedByteArray()
	for word: int in overlay["bg0_map"]:
		map.append_array([word & 0xFF, word >> 8])
	var colors := PackedInt32Array()
	colors.resize(256)
	var box: PackedInt32Array = Gen3Canvas.colors(config["frame_palette"])
	for index: int in box.size():
		colors[Gen3FieldMessage.PALETTE * 16 + index] = box[index]
	return Gen3Canvas.tilemap(overlay["bg0_tiles"], map, colors, Vector2i(30, 20), {"stride": 32})


func window(canvas: Gen3Canvas, cells: Rect2i, background: int = 0) -> void: # `DrawStdWindowFrame` around the text area [param cells].
	canvas.frame(_sheet, cells, paper if background == 0 else background)


func dialogue(canvas: Gen3Canvas, text: Variant) -> void:
	canvas.draw(_dialogue, Vector2i.ZERO)
	font.draw(canvas.image, DIALOGUE_TEXT[engine], text, ink)


func text(canvas: Gen3Canvas, at: Vector2i, value: Variant, style: StringName = Gen3Font.NORMAL) -> void:
	font.draw(canvas.image, at, value, ink, style)


func cursor(canvas: Gen3Canvas, at: Vector2i, width: int, colors: PackedInt32Array = ink) -> void: # The arrow left of a row, or Ruby's rounded box over [param width] pixels of it.
	if engine != &"ruby":
		font.draw(canvas.image, at, PackedByteArray([CURSOR]), colors)
		return
	var red: int = Gen3FieldVram.rgba(RUBY_CURSOR)
	for side: int in 2:
		canvas.fill(Rect2i(at.x, at.y + side * 15, width, 1), red)
		canvas.fill(Rect2i(at.x - 1 + side * (width + 1), at.y + 1, 1, 14), red)


static func computer_screen(canvas: Gen3Canvas, step: int) -> void: # The PC's switch-on after [param step] frames; run backwards it switches off.
	if step >= STEP_STAGES[2]:
		return
	var black: int = Gen3FieldVram.rgba(0)
	var rise: int = clampi((step - STEP_STAGES[1]) * 20, 0, 80)
	if step < STEP_STAGES[1]:
		var half: int = clampi((step - STEP_STAGES[0]) * 20, 0, 119)
		_band(canvas, Rect2i(0, 80, 240, 1), black)
		_band(canvas, Rect2i(120 - half, 80, half * 2, 1), Gen3FieldVram.rgba(0x7FFF))
	_band(canvas, Rect2i(0, 0, 240, 80 - rise), black)
	_band(canvas, Rect2i(0, 81 + rise, 240, 79 - rise), black)


static func _band(canvas: Gen3Canvas, area: Rect2i, color: int) -> void:
	if area.has_area():
		canvas.fill(area, color)
