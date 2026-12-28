class_name Gen5MedalBoxView
extends RefCounted
## The two screens of the Medal Box (`medalbox.c`): columns of medals that slide past, with or without their names, and one of them at large.

enum Layer { PANEL, MENU, BACK, TEXT }
enum Glass { CASE, SHEEN, BACK, TEXT }
enum Look { SLIDER, SLOT, CURSOR, FAVORITE, SPARKLE, COVER } ## Sequences.
enum Text { GOAL, COLLECTED, HINTS, NUMBER, SHARE, OBTAINED = 18, RECEIVED, DATE }

const ARCHIVE: StringName = &"medalbox"
const MEDALS: StringName = &"medal"
const TEXTS: int = 78
const DESCRIPTIONS: int = 80
const TELLS_OF_HINTS: int = 81
const HINT_NAME: int = 255
const RIGHT: String = "{ALN_RIGHT 24}"
const EDGE: int = 231 ## Where that text ends.
const SHOWN: int = 5 ## Columns, the first of them left of the screen.
const WITH_NAMES: int = 3
const APART: int = 80 ## Dots from a column to the next.
const MEDAL_AT: Array[Vector2i] = [Vector2i(24, 20), Vector2i(48, 52), Vector2i(24, 84), Vector2i(48, 116), Vector2i(24, 148)]
const MARK_AT: Array[Vector2i] = [Vector2i(224, 24), Vector2i(240, 56), Vector2i(224, 88), Vector2i(240, 120), Vector2i(224, 152)]
const NAME_AT: Array[Vector2i] = [Vector2i(96, 12), Vector2i(112, 44), Vector2i(96, 76), Vector2i(112, 108), Vector2i(96, 140)]
const NUMBER_AT: Array[Vector2i] = [Vector2i(8, 2), Vector2i(2, 6), Vector2i(8, 10), Vector2i(2, 14), Vector2i(8, 18)] ## Of the last digit, in tiles.
const NUMBER_STEP: int = 10
const BLANK: int = 10
const MARKED_ROW: int = 8
const SHADE_ROW: int = 1
const TEXT_ROW: int = 15
const OWN_ROW: int = 6
const SHADED: int = 3 ## The row of sprites in the rank's colours.
const TOUCH_ROW: int = 10
const TOUCH := {
	Gen5TouchBar.Round.LEFT: Vector2i(32, 168), Gen5TouchBar.Round.RIGHT: Vector2i(176, 168), Gen5TouchBar.Round.CLOSE: Vector2i(208, 168),
	Gen5TouchBar.Round.RETURN: Vector2i(232, 168),
}
const MENU_AT := Vector2i(0, 168)
const SLIDER := Rect2i(60, 180, 112, 0) ## What its middle moves along.
const COVER_AT := Vector2i(48, 96)
const LARGE_AT := Vector2i(44, 70)
const ASIDE: int = 184 ## How far the names' panel goes.
const SPARKLES: int = 10
const SPREAD: int = 26
const SHINE_PACE: int = 10
const SHINE_WAIT := Vector2i(100, 139)
const SHINE: String = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D shine : filter_nearest;
uniform float along;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	ivec2 spot = ivec2(floor(at)) + ivec2(256 - int(along), 0);
	bool lit = spot.x >= 0 && spot.x < 256 && texture(TEXTURE, UV).r > 0.0;
	COLOR = vec4(1.0, 1.0, 1.0, lit && texelFetch(shine, spot, 0).r > 0.9 ? 1.0 : 0.0);
}
"""

var case: Gen5MedalCase
var bar: Gen5TouchBar
var texts: PackedStringArray
var column: int = 0 ## The one at the left edge.
var wide: bool = false ## No names, but medals all over the screen.
var moved: int = 0: ## Dots that the columns are on their way to the next.
	set(value):
		_slide(value - moved)
		moved = value
var cursor: Gen4Sprite
var _data: GameData
var _state: Gen4State
var _top: Gen4Surface
var _bottom: Gen4Surface
var _names: Gen4Window
var _info: Gen4Window
var _medals: Array[Gen4Sprite] = []
var _shines: Array[Gen4Sprite] = []
var _sparkles: Array[Gen4Sprite] = []
var _large: Gen4Sprite
var _mark: Gen4Sprite
var _slider: Gen4Sprite
var _cover: Gen4Sprite
var _menu: Gen4Sprite
var _pulse: Gen5Blink
var _shine: ShaderMaterial
var _along: int = -1 ## The shine's way over the screen, or none.
var _rest: int = 0
var _sequences := PackedByteArray() ## Of each medal's picture.


func _init(data: GameData, state: Gen4State, top: Gen4Surface, bottom: Gen4Surface) -> void:
	_data = data
	_state = state
	_top = top
	_bottom = bottom
	case = Gen5MedalCase.new(data, state)
	texts = data.gen4_text(TEXTS)
	for medal: int in Gen5Medals.ALL:
		_sequences.append(data.gen4_files().member(&"medal_def", medal)[Gen5Medals.TYPE])
	_paint_top()
	_paint_bottom()
	_make_sprites()
	bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, TOUCH, 2)
	bar.apart = [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]


func _paint(surface: Gen4Surface, number: int, priority: int, tiles: int, map: int, size := Vector2i(64, 32)) -> void:
	var layer: Gen4Layer = surface.layer(number)
	surface.set_priority(number, priority)
	layer.resize(size.x, size.y)
	layer.load_tiles(_data.gen4_files(), ARCHIVE, tiles)
	layer.load_map(_data.gen4_files(), ARCHIVE, map)


func _paint_top() -> void:
	_top.colours.load(_data.gen4_files(), ARCHIVE, 1, 0, Gen4Palette.ROW)
	_paint(_top, Glass.CASE, 2, 4, 10, Vector2i(32, 64))
	_paint(_top, Glass.SHEEN, 0, 4, 11, Vector2i(32, 64))
	_paint(_top, Glass.BACK, 3, 4, 9, Vector2i(32, 64))
	_top.layer(Glass.SHEEN).mix(15, 15)
	_top.set_priority(Glass.TEXT, 1)
	_info = _top.window(Glass.TEXT, Rect2i(0, 0, 32, 24), TEXT_ROW)


func _paint_bottom() -> void:
	var files: Gen4Files = _data.gen4_files()
	_bottom.colours.load(files, ARCHIVE, 0, 0, Gen4Palette.ROW)
	_bottom.colours.load(files, ARCHIVE, 0, SHADE_ROW, 1, Gen5Medals.shade(_data, Gen5Medals.rank(_state)) + 1)
	_paint(_bottom, Layer.PANEL, 2, 3, 7)
	_paint(_bottom, Layer.BACK, 3, 3, 6)
	_bottom.set_priority(Layer.TEXT, 1)
	_bottom.set_priority(Layer.MENU, 0)
	_names = _bottom.window(Layer.TEXT, Rect2i(0, 0, 32, 24), TEXT_ROW)


func _make_sprites() -> void:
	var files: Gen4Files = _data.gen4_files()
	for surface: Gen4Surface in [_top, _bottom]:
		surface.sprite_colours.load(files, MEDALS, 0, 0, OWN_ROW)
	_bottom.sprite_colours.load(files, ARCHIVE, 2, OWN_ROW, 4)
	_bottom.sprite_colours.load(files, ARCHIVE, 2, OWN_ROW + SHADED, 1, SHADED + Gen5Medals.shade(_data, Gen5Medals.rank(_state)))
	var pictures: Gen4Cells = Gen4Cells.open(files, MEDALS, 1, 2, 3)
	_large = _top.sprite(pictures, 0, LARGE_AT, 1, 2)
	_shine = _make_shine()
	for index: int in SHOWN * Gen5MedalCase.COLUMN:
		_medals.append(_bottom.sprite(pictures, 0, Vector2i.ZERO, 3, 3))
		_shines.append(_bottom.sprite(pictures, 0, Vector2i.ZERO, 3, 2))
		_shines[index].material = _shine
	for index: int in SPARKLES:
		_sparkles.append(_own(Look.SPARKLE, Vector2i.ZERO, 3, 1))
		_sparkles[index].visible = false
		_sparkles[index].speed = Gen4Sprite.SPEED
	cursor = _own(Look.CURSOR, Vector2i.ZERO, 3, 1)
	cursor.visible = false
	_own(Look.SLOT, Vector2i(116, SLIDER.position.y), 2, 3)
	_slider = _own(Look.SLIDER, SLIDER.position, 2, 2)
	_mark = _own(Look.FAVORITE, Vector2i.ZERO, 2, 2)
	_cover = _own(Look.COVER, COVER_AT, 2, 0)
	_menu = _bottom.sprite(Gen4Cells.open(files, Gen5Common.ARCHIVE, 175, 174, 173), 0, MENU_AT, 2, 2)
	_menu.row = TOUCH_ROW
	_menu.speed = Gen4Sprite.SPEED
	var colours: PackedByteArray = Nds2d.palette(files.unpacked(ARCHIVE, 2))
	var long: int = Gen4Palette.ROW * 4
	_pulse = Gen5Blink.new(_bottom.sprite_colours, OWN_ROW * Gen4Palette.ROW, colours.slice(0, long), colours.slice(long, long * 2))
	_slide(0)


func _own(look: Look, at: Vector2i, priority: int, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = _bottom.sprite(Gen4Cells.open(_data.gen4_files(), ARCHIVE, 5, 12, 13), look, at, priority, order)
	out.row = OWN_ROW
	return out


func _make_shine() -> ShaderMaterial:
	var surface := Gen4Surface.new()
	surface.colours.load(_data.gen4_files(), ARCHIVE, 0, 0, Gen4Palette.ROW)
	_paint(surface, 0, 0, 3, 8)
	surface.layer(0).scroll.x = Gen4Surface.SIZE.x
	var out := ShaderMaterial.new()
	out.shader = Shader.new()
	out.shader.code = SHINE
	out.set_shader_parameter(&"shine", ImageTexture.create_from_image(surface.picture()))
	surface.free()
	return out


func _slide(by: int) -> void:
	var now: int = moved + by
	_bottom.layer(Layer.BACK).scroll.x = APART + now
	for index: int in _medals.size():
		_medals[index].position = MEDAL_AT[index % MEDAL_AT.size()] + Vector2i((index / MEDAL_AT.size() - 1) * APART - now, 0)
		_shines[index].position = _medals[index].position
	for sparkle: Gen4Sprite in _sparkles:
		sparkle.position.x -= by


func clear_names() -> void:
	_names.fill(0)


func draw(with_names: bool = true) -> void:
	if with_names:
		clear_names()
	_mark.visible = false
	for shown: int in SHOWN if wide else WITH_NAMES:
		for slot: int in Gen5MedalCase.COLUMN:
			_draw_medal(shown, slot, with_names)
	_slider.position.x = SLIDER.position.x + SLIDER.size.x * column / (case.columns() - 1)


func _draw_medal(shown: int, slot: int, with_names: bool) -> void:
	var medal: int = case.at(column + shown - 1, slot)
	var there: bool = medal != Gen5Medals.NO_MEDAL
	var favorite: bool = there and medal == Gen5Medals.favorite(_state)
	var index: int = shown * Gen5MedalCase.COLUMN + slot
	_medals[index].visible = there
	_shines[index].visible = there
	_medals[index].play(_picture_of(medal))
	_shines[index].play(_picture_of(medal))
	_write_number((posmod(column + shown - 1, case.columns()) * Gen5MedalCase.COLUMN + slot + 1) if there else 0, shown, slot, favorite)
	if shown == 1 and there and not wide:
		if with_names:
			_names.colours(2, 3, 0)
			_names.write(Gen5Font.of(_data), name_of(medal), NAME_AT[slot].x, NAME_AT[slot].y)
		if favorite:
			_mark.position = MARK_AT[slot]
			_mark.visible = true


func name_of(medal: int) -> String:
	return case.names[medal if case.has(medal) else HINT_NAME]


func _picture_of(medal: int) -> int:
	return _sequences[medal] if medal != Gen5Medals.NO_MEDAL and case.has(medal) else _medals[0].cells.sequences.size() - 1


func _write_number(number: int, shown: int, slot: int, marked: bool) -> void: ## A 0 looks like no digit at all.
	for back: int in 3:
		var digit: int = number % 10
		number /= 10
		var spot: Vector2i = NUMBER_AT[slot] + Vector2i(shown * NUMBER_STEP - back, 0)
		_bottom.layer(Layer.BACK).put_entry(spot.x, spot.y, (digit if digit > 0 else BLANK) | (MARKED_ROW << 12 if marked else 0))


func show_slider(at: int) -> void: ## Dots from its left end.
	_slider.position.x = SLIDER.position.x + at


func place_cursor(at: int) -> void: ## From the first of the column at the left edge.
	cursor.position = _medals[at + Gen5MedalCase.COLUMN].position - Vector2(0, 4)


func tell_of(medal: int) -> void: ## On the upper screen; without one, how many it takes for the next rank.
	var there: bool = medal != Gen5Medals.NO_MEDAL
	_info.fill(0)
	_info.colours(1, 2, 0)
	_large.visible = there
	if there:
		_large.play(_picture_of(medal))
		_describe(medal)
		Gen5Medals.look_at(_state, medal)
	elif Gen5Medals.rank(_state) < Gen5Medals.TOP_RANK:
		_write(texts[Text.GOAL], Vector2i(8, 8))
		_write(Gen4Text.filled(texts[Text.NUMBER], {0: "%3d" % Gen5Medals.count(_state, Gen5Medals.Count.NEXT_RANK, [])}), Vector2i(EDGE, 8))


func _describe(medal: int) -> void:
	var own: bool = case.has(medal)
	var many: int = case.obtained() if own else case.total() - case.obtained()
	var day: Array = Gen5Medals.date(_state, medal)
	_write(texts[Text.COLLECTED if own else Text.HINTS], Vector2i(8, 8))
	_write(Gen4Text.filled(texts[Text.SHARE], {0: "%3d" % many, 1: "%3d" % case.total()}), Vector2i(EDGE, 8))
	_info.write_right(Gen5Font.of(_data), name_of(medal), EDGE + 1, 48)
	_write(texts[Text.OBTAINED if own else Text.RECEIVED], Vector2i(EDGE, 80))
	_write(Gen4Text.filled(texts[Text.DATE], {0: "%02d" % (int(day[0]) % 100), 1: str(int(day[1])), 2: str(int(day[2]))}), Vector2i(EDGE, 96))
	_write(_data.gen4_text(DESCRIPTIONS if own else TELLS_OF_HINTS)[medal], Vector2i(20, 128))


func _write(text: String, at: Vector2i) -> void:
	if text.begins_with(RIGHT):
		_info.write_right(Gen5Font.of(_data), text.trim_prefix(RIGHT), at.x, at.y)
	else:
		_info.write(Gen5Font.of(_data), text, at.x, at.y)


func lower_case(by: int) -> void: ## The case on the upper screen, so many dots under its place.
	for number: int in [Glass.CASE, Glass.SHEEN]:
		_top.layer(number).scroll.y = -by
	_info.position.y = by
	_large.position.y = LARGE_AT.y + by


func uncover(by: int) -> void: ## 0 for a cover over the first column, and up to its width.
	_cover.position.x = COVER_AT.x + APART - by


func push_aside(by: float) -> void: ## The names' panel.
	_bottom.layer(Layer.PANEL).scroll.x = -int(by)
	_names.position.x = int(by)


func push_menu() -> void:
	_menu.play(1, true)


func menu_pushed() -> bool:
	return _menu.finished()


func rest_menu() -> void:
	_menu.play(0)


func pulse(blanks: int = 2) -> void:
	_pulse.step(blanks)


func shine() -> void: ## A band of light that crosses the medals now and then.
	if _along < 0:
		_rest -= 2
		_along = 0 if _rest <= 0 else -1
	else:
		_along += SHINE_PACE * 2
	if _along >= Gen4Surface.SIZE.x * 2:
		_rest = randi_range(SHINE_WAIT.x, SHINE_WAIT.y)
		_along = -1
	_shine.set_shader_parameter(&"along", float(_along))


func hide_shine() -> void:
	_along = -1
	_shine.set_shader_parameter(&"along", -1.0)


func sparkle() -> void: ## Over the medals not looked at yet.
	for sprite: Gen4Sprite in _sparkles:
		if sprite.visible and sprite.finished():
			sprite.visible = false
		if sprite.visible or randi() % 5 != 0:
			continue
		var index: int = randi_range(1, SHOWN - 1) * Gen5MedalCase.COLUMN + randi() % Gen5MedalCase.COLUMN
		var medal: int = case.at(column + index / Gen5MedalCase.COLUMN - 1, index % Gen5MedalCase.COLUMN)
		if medal != Gen5Medals.NO_MEDAL and Gen5Medals.is_new(_state, medal):
			sprite.position = _medals[index].position - Vector2(randi() % SPREAD - SPREAD / 2, randi() % SPREAD - SPREAD / 2)
			sprite.visible = true
			sprite.play(Look.SPARKLE, true)
