class_name Gen3TransitionView
extends RefCounted # What a battle transition's registers and scanline buffers make of the field: the map, the people over it, BG0 and the sprites.

const SIZE := Vector2i(240, 160)
const COVER_SIZE := Vector2i(256, 160)
const WHITE: int = 0x7FFF
const LINES: int = 160
const NO_WINDOW: int = 0
const SHOW_INSIDE: int = 1
const SHOW_OUTSIDE: int = 2

var ground: Image # The field without its people.
var people: Image # The people alone, or null when the field came as one picture.
var across := PackedInt32Array() # BG1 to BG3's scroll by line; empty at rest.
var down := PackedInt32Array()
var window := PackedInt32Array() # `REG_WIN0H` by line.
var window_shows: int = NO_WINDOW # Which side of the window keeps the field.
var cover: Image # BG0, over everything but sprites.
var cover_across := PackedInt32Array()
var cover_down := PackedInt32Array()
var cover_at := Vector2i.ZERO # Its scroll as a whole.
var cover_windowed: bool = false
var cover_blend := Vector2i(16, 0) # `REG_BLDALPHA`'s two weights.
var mosaic: int = 0
var ground_dark: int = 0 # Sixteenths of black over the map's palettes, then over the people's and BG0's.
var front_dark: int = 0
var tint := Vector2i.ZERO # Sixteenths and a colour over every palette.
var light := PackedInt32Array() # `REG_BLDY` toward white by line, inside `light_window`.
var light_window := PackedInt32Array()
var dark: int = 0 # `REG_BLDY` toward black.
var sprites: Array = [] # `[image, middle]` rows.
var sprites_behind: bool = false # Whether BG0 is over them.
var _lit: Image
var _lit_for: Array = []


func _init(picture: Image, map: Image = null) -> void:
	ground = _plain(picture if map == null else map)
	if map != null:
		people = _difference(_plain(picture), ground)


static func _plain(source: Image) -> Image:
	var out: Image = source.duplicate()
	if out.get_format() != Image.FORMAT_RGBA8:
		out.convert(Image.FORMAT_RGBA8)
	return out


static func _difference(whole: Image, map: Image) -> Image:
	var pixels: PackedInt32Array = whole.get_data().to_int32_array()
	var under: PackedInt32Array = map.get_data().to_int32_array()
	for at: int in pixels.size():
		if pixels[at] == under[at]:
			pixels[at] = 0
	return Image.create_from_data(whole.get_width(), whole.get_height(), false, Image.FORMAT_RGBA8, pixels.to_byte_array())


static func span(value: int) -> Vector2i: # A window's left edge and the one past its right.
	var left: int = mini(value >> 8 & 0xFF, SIZE.x)
	var right: int = value & 0xFF
	return Vector2i(left, SIZE.x if right > SIZE.x or right < left else right)


static func _at(lines: PackedInt32Array, y: int) -> int: # The horizontal blank sets a register for the line after.
	return lines[maxi(y - 1, 0)]


func picture() -> Image:
	var canvas := Gen3Canvas.new()
	_draw_field(canvas.image, _shaded(ground, ground_dark), true)
	if people != null:
		_draw_field(canvas.image, _shaded(people, front_dark), false)
	if sprites_behind:
		_draw_sprites(canvas)
	if cover != null:
		_draw_cover(canvas)
	if not sprites_behind:
		_draw_sprites(canvas)
	_draw_light(canvas)
	canvas.fade(tint.x, tint.y)
	canvas.fade(dark)
	return canvas.image


func _draw_sprites(canvas: Gen3Canvas) -> void:
	for row: Array in sprites:
		var image: Image = row[0]
		canvas.draw(image, Vector2i(row[1]) - image.get_size() / 2)


func _shaded(source: Image, level: int) -> Image:
	if level <= 0 and (mosaic == 0 or source != ground):
		return source
	var out: Image = source.duplicate()
	if mosaic > 0 and source == ground:
		out.resize(ceili(float(SIZE.x) / (mosaic + 1)), ceili(float(SIZE.y) / (mosaic + 1)), Image.INTERPOLATE_NEAREST)
		out.resize(out.get_width() * (mosaic + 1), out.get_height() * (mosaic + 1), Image.INTERPOLATE_NEAREST)
		out.crop(SIZE.x, SIZE.y)
	if level > 0:
		var shade: Image = Gen3Canvas.solid(SIZE, Gen3FieldVram.rgba(0) & 0xFFFFFF | mini(level * 16, 255) << 24)
		out.blend_rect_mask(shade, source, Rect2i(Vector2i.ZERO, SIZE), Vector2i.ZERO)
	return out


func _draw_field(target: Image, source: Image, scrolled: bool) -> void:
	var moved: bool = scrolled and not (across.is_empty() and down.is_empty())
	if window_shows == NO_WINDOW and not moved:
		target.blend_rect(source, Rect2i(Vector2i.ZERO, SIZE), Vector2i.ZERO)
		return
	for y: int in LINES:
		var from := Vector2i(0, y)
		if moved:
			from.x = _at(across, y) if not across.is_empty() else 0
			from.y = posmod(y + (_at(down, y) if not down.is_empty() else 0), SIZE.y)
		if window_shows == NO_WINDOW:
			_row(target, source, from, y, 0, SIZE.x)
			continue
		var shown: Vector2i = span(_at(window, y))
		if window_shows == SHOW_INSIDE:
			_row(target, source, from, y, shown.x, shown.y)
		else:
			_row(target, source, from, y, 0, shown.x)
			_row(target, source, from, y, shown.y, SIZE.x)


static func _row(target: Image, source: Image, from: Vector2i, y: int, left: int, right: int) -> void: # One line of [param source], wrapped, between two columns of the screen.
	var width: int = source.get_width()
	while left < right:
		var x: int = posmod(from.x + left, width)
		var count: int = mini(right - left, width - x)
		target.blend_rect(source, Rect2i(x, from.y, count, 1), Vector2i(left, y))
		left += count


func _draw_cover(canvas: Gen3Canvas) -> void:
	if cover_blend.x == 0 and cover_blend.y == 16:
		return
	if cover_blend == Vector2i(16, 0):
		_cover_rows(canvas.image, _shaded_cover())
		return
	if cover_blend.y < 16:
		_cover_rows(canvas.image, Gen3Canvas.solid(cover.get_size(), Gen3FieldVram.rgba(0) & 0xFFFFFF | (16 - cover_blend.y) * 255 / 16 << 24), cover)
	canvas.image.convert(Image.FORMAT_RGBAF)
	_cover_rows(canvas.image, _lit_cover())
	canvas.image.convert(Image.FORMAT_RGBA8)


func _shaded_cover() -> Image:
	if front_dark <= 0:
		return cover
	var out: Image = cover.duplicate()
	out.blend_rect_mask(Gen3Canvas.solid(cover.get_size(), Gen3FieldVram.rgba(0) & 0xFFFFFF | mini(front_dark * 16, 255) << 24), cover, Rect2i(Vector2i.ZERO, cover.get_size()), Vector2i.ZERO)
	return out


func _lit_cover() -> Image: # BG0 at its weight and 1/256 opaque, so that blending it adds.
	if _lit_for == [cover, cover_blend.x]:
		return _lit
	_lit_for = [cover, cover_blend.x]
	var pixels: PackedInt32Array = cover.get_data().to_int32_array()
	for at: int in pixels.size():
		pixels[at] = 0 if pixels[at] >> 24 == 0 else pixels[at] & 0xFFFFFF | 1 << 24
	_lit = Image.create_from_data(cover.get_width(), cover.get_height(), false, Image.FORMAT_RGBA8, pixels.to_byte_array())
	_lit.convert(Image.FORMAT_RGBAF)
	_lit.adjust_bcs(255.0 * cover_blend.x / 16.0, 1.0, 1.0)
	return _lit


func _cover_rows(target: Image, source: Image, mask: Image = null) -> void:
	if cover_across.is_empty() and cover_down.is_empty() and cover_at == Vector2i.ZERO and not cover_windowed:
		_cover_row(target, source, mask, Rect2i(0, 0, SIZE.x, LINES), Vector2i.ZERO)
		return
	for y: int in LINES:
		var shown := Vector2i(0, SIZE.x)
		if cover_windowed:
			shown = span(_at(window, y))
		if shown.y > shown.x:
			var from := cover_at + Vector2i(_at(cover_across, y) if not cover_across.is_empty() else 0, y + (_at(cover_down, y) if not cover_down.is_empty() else 0))
			_cover_row(target, source, mask, Rect2i(shown.x, y, shown.y - shown.x, 1), Vector2i(from.x, posmod(from.y, source.get_height())))


static func _cover_row(target: Image, source: Image, mask: Image, area: Rect2i, scroll: Vector2i) -> void:
	var width: int = source.get_width()
	var left: int = area.position.x
	while left < area.end.x:
		var x: int = posmod(scroll.x + left, width)
		var count: int = mini(area.end.x - left, width - x)
		var from := Rect2i(x, scroll.y, count, area.size.y)
		if mask == null:
			target.blend_rect(source, from, Vector2i(left, area.position.y))
		else:
			target.blend_rect_mask(source, mask, from, Vector2i(left, area.position.y))
		left += count


func _draw_light(canvas: Gen3Canvas) -> void:
	if light.is_empty():
		return
	for y: int in LINES:
		var level: int = mini(_at(light, y), 16)
		var from: int = span(_at(light_window, y)).y if not light_window.is_empty() else 0
		if level > 0 and from < SIZE.x:
			canvas.fill(Rect2i(from, y, SIZE.x - from, 1), Gen3FieldVram.rgba(WHITE) & 0xFFFFFF | mini(level * 16, 255) << 24)
