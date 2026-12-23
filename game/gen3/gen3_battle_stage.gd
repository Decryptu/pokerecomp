class_name Gen3BattleStage
extends RefCounted # `sprite.c`, `task.c` and the display registers for one battle: sprites and tasks by id, four backgrounds, blending and windows, drawn with whole-[Image] blits.

const MAX_SPRITES: int = 64
const MAX_TASKS: int = 16
const SLOTS: int = 256 # Every u8 id is valid: those past the real slots share one idle object.
const NONE: int = 0 # Colour effects, the first number of an effect triple.
const ALPHA: int = 1
const LIGHTEN: int = 2
const DARKEN: int = 3
const TARGET_OBJ: int = 0x10
const TARGET_BACKDROP: int = 0x20
const SCREEN := Rect2i(0, 0, 240, 160)
const IMAGE_LIMIT: int = 900
const LAYER_IMAGE_LIMIT: int = 48

var palette := Gen3BattlePalette.new()
var sprites: Array[Gen3BattleSprite] = []
var tasks: Array[Gen3BattleTask] = []
var layers: Array[Gen3BattleLayer] = []
var coord_offset := Vector2i.ZERO # `gSpriteCoordOffsetX` and `Y`.
var targets: int = 0 # `BLDCNT`'s first targets.
var under: int = 0x3F # Its second ones: with none, nothing is translucent.
var effect: int = NONE
var eva: int = 0
var evb: int = 0
var alpha_lines := PackedInt32Array() # `BLDALPHA` by scanline, or empty.
var brightness: int = 0 # `BLDY`.
var mosaic: int = 0 # The OBJ block side less one.
var layer_mosaic: int = 0 # The backgrounds'.
var win_h := PackedInt32Array([0, 0]) # `WIN0H` and `WIN1H`, `WIN_RANGE` halfwords.
var win_v := PackedInt32Array([0, 0])
var window_on: int = 0 # Bit 0 for WIN0, 1 for WIN1, 2 for the OBJ window.
var window_in: Array[int] = [0x3F, 0x3F] # `WININ`, by window.
var window_out: int = 0x3F
var window_obj: int = 0x3F
var affine_disabled: bool = false
var foreground: Array = [] # `[image, position]` rows drawn over everything: the text box's background.
var image: Image
var _images: Dictionary = {}
var _layer_images: Dictionary = {}


func _init() -> void:
	sprites.resize(SLOTS)
	tasks.resize(SLOTS)
	for id: int in SLOTS:
		tasks[id] = Gen3BattleTask.new() if id <= MAX_TASKS else tasks[MAX_TASKS]
	for bg: int in 4:
		layers.append(Gen3BattleLayer.new())
		layers[bg].priority = bg
	for id: int in SLOTS:
		sprites[id] = Gen3BattleSprite.new() if id <= MAX_SPRITES else sprites[MAX_SPRITES]
		sprites[id].in_use = false
	image = Image.create_empty(SCREEN.size.x, SCREEN.size.y, false, Image.FORMAT_RGBA8)


func create_sprite(template: Dictionary, sheet: Gen3TileSheet, bank: int, x: int, y: int, subpriority: int, at_end: bool = false) -> int: # `CreateSprite`; [constant MAX_SPRITES] when every slot is taken.
	for step: int in MAX_SPRITES:
		var id: int = MAX_SPRITES - 1 - step if at_end else step
		if not sprites[id].in_use:
			sprites[id] = _new_sprite(id, template, sheet, bank, x, y, subpriority)
			return id
	return MAX_SPRITES


func _new_sprite(id: int, template: Dictionary, sheet: Gen3TileSheet, bank: int, x: int, y: int, subpriority: int) -> Gen3BattleSprite:
	var out := Gen3BattleSprite.new()
	out.id = id
	out.template = template
	out.sheet = sheet
	out.palette = bank
	out.x = x
	out.y = y
	out.subpriority = subpriority
	out.shape = int(template.get("shape", 0))
	out.size = int(template.get("size", 0))
	out.priority = int(template.get("priority", 0))
	out.blend = int(template.get("blend", 0))
	out.mosaic = int(template.get("mosaic", 0)) != 0
	out.affine_mode = int(template.get("affine_mode", 0))
	out.tile = int(template.get("tile", 0))
	out.h_flip = int(template.get("h_flip", 0)) != 0
	out.v_flip = int(template.get("v_flip", 0)) != 0
	out.anim.anims = template.get("anims", [])
	out.affine.anims = template.get("affine", [])
	out.callback = template.get("run", Callable())
	out.center_to_corner()
	return out


func destroy_sprite(sprite: Gen3BattleSprite) -> void: # `DestroySprite`.
	sprite.in_use = false
	sprite.invisible = true
	sprite.callback = Callable()


func animate_sprites() -> void:
	for id: int in MAX_SPRITES:
		var sprite: Gen3BattleSprite = sprites[id]
		if not sprite.in_use:
			continue
		if sprite.callback.is_valid():
			sprite.callback.call(sprite)
			_wrap(sprite.data)
		if sprite.in_use:
			sprite.animate()


static func _wrap(data: PackedInt32Array) -> void: # The struct's `s16` fields.
	for index: int in data.size():
		var value: int = data[index]
		if value > 32767 or value < -32768:
			data[index] = ((value + 32768) & 0xFFFF) - 32768


func create_task(run: Callable, priority: int) -> int: # `CreateTask`: the slot past the last when all are taken.
	for id: int in MAX_TASKS:
		if not tasks[id].active:
			tasks[id] = Gen3BattleTask.new()
			tasks[id].run = run
			tasks[id].priority = priority
			_insert(id)
			tasks[id].active = true
			return id
	return MAX_TASKS


func _insert(id: int) -> void: # `InsertTask`.
	var last: int = Gen3BattleTask.NONE
	var at: int = _first_task()
	while at != Gen3BattleTask.NONE and tasks[at].priority <= tasks[id].priority:
		last = at
		at = tasks[at].next
	tasks[id].previous = last
	tasks[id].next = at
	if last != Gen3BattleTask.NONE:
		tasks[last].next = id
	if at != Gen3BattleTask.NONE:
		tasks[at].previous = id


func _first_task() -> int:
	for id: int in MAX_TASKS:
		if tasks[id].active and tasks[id].previous == Gen3BattleTask.NONE:
			return id
	return Gen3BattleTask.NONE


func destroy_task(id: int) -> void: # `DestroyTask`, which leaves the slot's own links for [method run_tasks].
	var task: Gen3BattleTask = tasks[id]
	if not task.active:
		return
	task.active = false
	if task.previous != Gen3BattleTask.NONE:
		tasks[task.previous].next = task.next
	if task.next != Gen3BattleTask.NONE:
		tasks[task.next].previous = task.previous


func run_tasks() -> void:
	var id: int = _first_task()
	while id != Gen3BattleTask.NONE:
		var task: Gen3BattleTask = tasks[id]
		if task.run.is_valid():
			task.run.call(id)
			_wrap(task.data)
		id = tasks[id].next


func has_task(run: Callable) -> bool: # `FuncIsActiveTask`.
	for id: int in MAX_TASKS:
		if tasks[id].active and tasks[id].run == run:
			return true
	return false


func set_blend(first: int, kind: int, second: int = 0x3F) -> void: # `BLDCNT`.
	targets = first
	under = second
	effect = kind


func set_alpha(first: int, second: int) -> void: # `BLDALPHA`.
	eva = mini(first, 16)
	evb = mini(second, 16)


func reset_blend() -> void:
	set_blend(0, NONE)
	set_alpha(0, 0)
	brightness = 0


func reset_windows() -> void:
	window_on = 0
	window_in = [0x3F, 0x3F]
	window_out = 0x3F
	window_obj = 0x3F


func picture() -> Image:
	image.fill(_backdrop())
	var order: PackedInt64Array = _sprite_order()
	var next: int = 0
	for priority: int in [3, 2, 1, 0]:
		for bg: int in [3, 2, 1, 0]:
			if layers[bg].priority == priority and layers[bg].visible:
				_draw_layer(bg)
		while next < order.size() and -order[next] >> 24 >= priority:
			_draw_sprite(sprites[-order[next] & 0xFF])
			next += 1
	if effect >= LIGHTEN and targets & 0x3F == 0x3F:
		_veil(effect, brightness)
	var seen: Array[Rect2i] = _areas(1)
	for row: Array in foreground:
		_place(row[0], row[1], seen)
	return image


func _backdrop() -> Color:
	var color: int = palette.faded_color(0)
	if effect >= LIGHTEN and targets & 0x3F != 0x3F and targets & TARGET_BACKDROP != 0:
		color = Gen3Palette.blend_color(color, mini(brightness, 16), 0x7FFF if effect == LIGHTEN else 0)
	return _color(color)


func _place(source: Image, at: Vector2i, areas: Array[Rect2i]) -> void:
	for area: Rect2i in areas:
		var part: Rect2i = area.intersection(Rect2i(at, source.get_size()))
		if part.has_area():
			image.blend_rect(source, Rect2i(part.position - at, part.size), part.position)


static func _color(color: int) -> Color:
	return Color8(Gen3FieldVram.rgba(color) & 0xFF, Gen3FieldVram.rgba(color) >> 8 & 0xFF, Gen3FieldVram.rgba(color) >> 16 & 0xFF)


func _veil(kind: int, coefficient: int) -> void:
	if coefficient > 0:
		var tint: int = 0xFFFFFF if kind == LIGHTEN else 0
		image.blend_rect(Gen3Canvas.solid(SCREEN.size, tint | mini(coefficient * 16, 255) << 24), SCREEN, Vector2i.ZERO)


func _sprite_order() -> PackedInt64Array: # Back to front, negated so that the native sort runs that way.
	var out := PackedInt64Array()
	for id: int in MAX_SPRITES:
		var sprite: Gen3BattleSprite = sprites[id]
		if sprite.in_use and not sprite.invisible and sprite.sheet != null and sprite.blend != Gen3BattleSprite.WINDOW:
			var top: int = clampi(sprite.position().y + sprite.center.y, -96, 159)
			out.append(-(sprite.priority << 24 | (sprite.subpriority & 0xFF) << 16 | (159 - top) << 8 | id))
	out.sort()
	return out


func back_to_front() -> Array[Gen3BattleSprite]: # The sprites a picture composed elsewhere has to draw, in that order.
	var out: Array[Gen3BattleSprite] = []
	for key: int in _sprite_order():
		out.append(sprites[-key & 0xFF])
	return out


func _sprite_effect(sprite: Gen3BattleSprite) -> Vector3i:
	if sprite.blend == Gen3BattleSprite.BLEND and under != 0:
		return Vector3i(ALPHA, eva, evb)
	if targets & TARGET_OBJ == 0 or targets & 0x3F == 0x3F:
		return Vector3i.ZERO
	return _look()


func _look() -> Vector3i:
	if effect == ALPHA:
		return Vector3i(ALPHA, eva, evb) if under != 0 else Vector3i.ZERO
	return Vector3i(effect, brightness, 0) if effect != NONE else Vector3i.ZERO


func _draw_sprite(sprite: Gen3BattleSprite) -> void:
	var at: Vector2i = _on_screen(sprite.position() + (coord_offset if sprite.coord_offset else Vector2i.ZERO) + sprite.center)
	var look: Vector3i = _sprite_effect(sprite)
	if look.x == ALPHA and look.y == 0 and look.z >= 16:
		return
	if sprite.subsprites.is_empty():
		var shown: Image = sprite_image(sprite, look)
		_stamp(shown if sprite.cut == 0 else shown.get_region(Rect2i(0, 0, shown.get_width(), sprite.cut)), at)
		if at.y + shown.get_height() > 256:
			_stamp(shown, at - Vector2i(0, 256))
		return
	for row: Array in sprite.subsprites:
		var offset: Vector2i = row[0]
		if sprite.h_flip:
			offset.x = -offset.x - (row[1] as Vector2i).x
		_stamp(_cell_image(sprite, sprite.tile + int(row[2]), row[1], look), _on_screen(sprite.position() + offset))


static func _on_screen(at: Vector2i) -> Vector2i: # OAM holds nine bits of x and eight of y.
	return Vector2i(posmod(at.x + 256, 512) - 256, posmod(at.y + 96, 256) - 96)


func _stamp(source: Image, at: Vector2i) -> void:
	if window_on == 0 or window_out & 0x10 != 0 and window_on & 3 == 0:
		image.blend_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), at)
		return
	_place(source, at, _areas(0x10))


func _areas(bit: int) -> Array[Rect2i]: # The screen rectangles where the windows show [param bit].
	var out: Array[Rect2i] = []
	if window_on & 3 == 0:
		if window_on == 0 or window_out & bit != 0:
			out.append(SCREEN)
		return out
	var first: Rect2i = _window(0)
	var second: Rect2i = _window(1)
	if window_on & 1 != 0 and window_in[0] & bit != 0 and first.has_area():
		out.append(first)
	if window_on & 2 != 0 and window_in[1] & bit != 0 and second.has_area():
		out.append_array(_without(second, first))
	if window_out & bit != 0:
		for area: Rect2i in _without(SCREEN, first):
			out.append_array(_without(area, second))
	return out


func _window(number: int) -> Rect2i: # An end past the screen, or before its start, reaches the edge.
	if window_on >> number & 1 == 0:
		return Rect2i()
	var from := Vector2i(win_h[number] >> 8 & 0xFF, win_v[number] >> 8 & 0xFF)
	var to := Vector2i(win_h[number] & 0xFF, win_v[number] & 0xFF)
	if to.x > SCREEN.size.x or to.x < from.x:
		to.x = SCREEN.size.x
	if to.y > SCREEN.size.y or to.y < from.y:
		to.y = SCREEN.size.y
	return Rect2i(from, to - from).intersection(SCREEN)


static func _without(area: Rect2i, hole: Rect2i) -> Array[Rect2i]:
	var cut: Rect2i = area.intersection(hole)
	if not cut.has_area():
		return [area]
	var out: Array[Rect2i] = []
	for part: Rect2i in [Rect2i(area.position, Vector2i(area.size.x, cut.position.y - area.position.y)), Rect2i(area.position.x, cut.end.y, area.size.x, area.end.y - cut.end.y),
			Rect2i(area.position.x, cut.position.y, cut.position.x - area.position.x, cut.size.y), Rect2i(cut.end.x, cut.position.y, area.end.x - cut.end.x, cut.size.y)]:
		if part.has_area():
			out.append(part)
	return out


func sprite_image(sprite: Gen3BattleSprite, look: Vector3i = Vector3i.ZERO) -> Image:
	return _cell_image(sprite, sprite.tile, sprite.dimensions(), look)


func _cell_image(sprite: Gen3BattleSprite, tile: int, size: Vector2i, look: Vector3i) -> Image:
	var colors: Array = palette.colors(16 + sprite.palette, look)
	var affine: bool = sprite.affine_mode & 1 != 0
	var blocks: int = mosaic if sprite.mosaic else 0
	var pose: Variant = [sprite.matrix, sprite.affine_mode] if affine and sprite.matrix != Vector4i(256, 0, 0, 256) else (int(sprite.h_flip) | int(sprite.v_flip) << 1 if not affine else (4 if sprite.affine_mode == Gen3BattleSprite.AFFINE_DOUBLE else 0))
	var key: Array = [sprite.sheet.id, tile, size, colors[0], pose, blocks]
	if not _images.has(key):
		if _images.size() >= IMAGE_LIMIT:
			_images.clear()
		_images[key] = _render(sprite.sheet.cell(tile, size), size, colors[1], pose, blocks)
	return _images[key]


static func _render(indices: PackedByteArray, size: Vector2i, colors: PackedInt32Array, pose: Variant, blocks: int) -> Image:
	var pixels := PackedInt32Array()
	pixels.resize(indices.size())
	if blocks > 0:
		for at: int in indices.size():
			var y: int = at / size.x
			pixels[at] = colors[indices[(y - y % (blocks + 1)) * size.x + at % size.x - at % size.x % (blocks + 1)]]
	else:
		for at: int in indices.size():
			pixels[at] = colors[indices[at]]
	if pose is Array:
		return _transform(pixels, size, pose[0], int(pose[1]) == Gen3BattleSprite.AFFINE_DOUBLE)
	var out := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, pixels.to_byte_array())
	if int(pose) & 1 != 0:
		out.flip_x()
	if int(pose) & 2 != 0:
		out.flip_y()
	if int(pose) & 4 != 0:
		var framed := Image.create_empty(size.x * 2, size.y * 2, false, Image.FORMAT_RGBA8)
		framed.blit_rect(out, Rect2i(Vector2i.ZERO, size), size / 2)
		return framed
	return out


static func _transform(pixels: PackedInt32Array, size: Vector2i, matrix: Vector4i, double: bool) -> Image: # The OBJ affine unit: each screen pixel of the box samples the texel its matrix names.
	var box: Vector2i = size * 2 if double else size
	var out := PackedInt32Array()
	out.resize(box.x * box.y)
	var half: Vector2i = box / 2
	var width: int = size.x
	var height: int = size.y
	for row: int in box.y:
		var u: int = -half.x * matrix.x + (row - half.y) * matrix.y + (width << 7)
		var v: int = -half.x * matrix.z + (row - half.y) * matrix.w + (height << 7)
		var to: int = row * box.x
		var span: Vector2i = _span(_span(Vector2i(0, box.x), u, matrix.x, width << 8), v, matrix.z, height << 8)
		u += matrix.x * span.x
		v += matrix.z * span.x
		for column: int in range(to + span.x, to + span.y):
			out[column] = pixels[(v >> 8) * width + (u >> 8)]
			u += matrix.x
			v += matrix.z
	return Image.create_from_data(box.x, box.y, false, Image.FORMAT_RGBA8, out.to_byte_array())


static func _span(within: Vector2i, start: int, step: int, limit: int) -> Vector2i: # The columns of [param within] whose coordinate stays in 0 to [param limit].
	if step == 0:
		return within if start >= 0 and start < limit else Vector2i.ZERO
	var from: int = within.x
	var to: int = within.y
	if step > 0:
		from = maxi(from, ceili(float(-start) / step))
		to = mini(to, ceili(float(limit - start) / step))
	else:
		from = maxi(from, floori(float(limit - start) / step) + 1)
		to = mini(to, floori(float(-start) / step) + 1)
	return Vector2i(from, to) if to > from else Vector2i.ZERO


func _layer_look(bg: int) -> Vector3i:
	return _look() if targets >> bg & 1 != 0 and (targets & 0x3F != 0x3F or effect == ALPHA) else Vector3i.ZERO


func _draw_layer(bg: int) -> void:
	var layer: Gen3BattleLayer = layers[bg]
	var look: Vector3i = _layer_look(bg)
	if look.x == ALPHA and not alpha_lines.is_empty() and not layer.map.is_empty():
		_draw_bands(bg)
		return
	if look.x == ALPHA and look.y == 0 and look.z >= 16:
		return
	if not layer.mon.is_empty():
		_draw_mon(bg, look)
	if not layer.map.is_empty():
		_draw_map(bg, look)


func _draw_map(bg: int, look: Vector3i) -> void:
	var layer: Gen3BattleLayer = layers[bg]
	var tint: Vector2i = _even_tint(layer) if look.x != ALPHA else Gen3BattlePalette.MIXED
	var mixed: bool = tint == Gen3BattlePalette.MIXED
	var source: Image = layer_image(layer, look if mixed else Vector3i.ZERO, not mixed)
	if window_on & 4 != 0 and window_out >> bg & 1 == 0 and window_obj >> bg & 1 != 0:
		_draw_masked(layer, source)
		return
	for area: Rect2i in _areas(1 << bg):
		_scroll(image, layer, source, area)
		if not mixed:
			_tint(area, Gen3FieldVram.rgba(tint.y), tint.x)
			if look != Vector3i.ZERO:
				_tint(area, 0xFFFFFF if look.x == LIGHTEN else 0, look.y)


func _draw_bands(bg: int) -> void: # A layer whose blend [member alpha_lines] changes down the screen.
	var row: int = 0
	while row < SCREEN.size.y:
		var alpha: int = alpha_lines[row] if row < alpha_lines.size() else 0
		var end: int = row + 1
		while end < SCREEN.size.y and end < alpha_lines.size() and alpha_lines[end] == alpha:
			end += 1
		var look := Vector3i(ALPHA, mini(alpha & 0x1F, 16), mini(alpha >> 8 & 0x1F, 16))
		if look.y != 0 or look.z < 16:
			var source: Image = layer_image(layers[bg], look, false)
			for area: Rect2i in _areas(1 << bg):
				var part: Rect2i = area.intersection(Rect2i(0, row, SCREEN.size.x, end - row))
				if part.has_area():
					_scroll(image, layers[bg], source, part)
		row = end


func _draw_mon(bg: int, look: Vector3i) -> void: # A battler's picture in the top left corner of the background's map.
	var layer: Gen3BattleLayer = layers[bg]
	var shown: Image = _mon_image(layer, look)
	var span: Vector2i = layer.size * 8
	var areas: Array[Rect2i] = _areas(1 << bg)
	if layer.lines.is_empty() and layer.columns.is_empty():
		_place(shown, _corner(layer.x, layer.y, span), areas)
		return
	for row: int in SCREEN.size.y:
		var from: int = posmod(row + (layer.columns[row] if row < layer.columns.size() else layer.y), span.y)
		if from < shown.get_height():
			var left: int = _corner(layer.lines[row] if row < layer.lines.size() else layer.x, 0, span).x
			for area: Rect2i in areas:
				var part: Rect2i = area.intersection(Rect2i(left, row, shown.get_width(), 1))
				if part.has_area():
					image.blend_rect(shown, Rect2i(part.position.x - left, from, part.size.x, 1), part.position)


static func _corner(x: int, y: int, span: Vector2i) -> Vector2i: # Where the map's origin shows, from just left of or above the screen.
	return Vector2i(posmod(64 - x, span.x) - 64, posmod(64 - y, span.y) - 64)


func _mon_image(layer: Gen3BattleLayer, look: Vector3i) -> Image:
	var size := Vector2i(64, 64)
	var sheet: Gen3TileSheet = layer.mon["sheet"]
	var colors: Array = palette.colors(int(layer.mon["bank"]), look)
	var blocks: int = layer_mosaic if layer.mosaic else 0
	var key: Array = [sheet.id, int(layer.mon["tile"]), size, colors[0], 0, blocks]
	if not _images.has(key):
		_images[key] = _render(sheet.cell(int(layer.mon["tile"]), size), size, colors[1], 0, blocks)
	return _images[key]


func _tint(area: Rect2i, color: int, coefficient: int) -> void:
	if coefficient > 0:
		image.blend_rect(Gen3Canvas.solid(area.size, color & 0xFFFFFF | mini(coefficient * 16, 255) << 24), Rect2i(Vector2i.ZERO, area.size), area.position)


func _even_tint(layer: Gen3BattleLayer) -> Vector2i: # The one blend every bank of an opaque layer is under, else [constant Gen3BattlePalette.MIXED].
	if layer != layers[3] or layer.banks.is_empty():
		return Gen3BattlePalette.MIXED
	var out: Vector2i = palette.tints[layer.banks[0]]
	for bank: int in layer.banks:
		if palette.tints[bank] != out:
			return Gen3BattlePalette.MIXED
	return out


func layer_image(layer: Gen3BattleLayer, look: Vector3i, plain: bool) -> Image:
	var key: Array = [layer, layer.version]
	var colors: Array = []
	colors.resize(16)
	for bank: int in 16:
		var row: Array = palette.colors(bank, look, plain) if bank in layer.banks else [0, PackedInt32Array()]
		colors[bank] = row[1]
		key.append(row[0])
	if not _layer_images.has(key):
		if _layer_images.size() >= LAYER_IMAGE_LIMIT:
			_layer_images.clear()
		_layer_images[key] = layer.draw(colors)
	return _layer_images[key]


func _scroll(target: Image, layer: Gen3BattleLayer, source: Image, area: Rect2i) -> void:
	if layer.lines.is_empty() and layer.columns.is_empty():
		_wrapped(target, source, Vector2i(layer.x, layer.y), area)
		return
	for row: int in range(area.position.y, area.end.y):
		var across: int = layer.lines[row] if row < layer.lines.size() else layer.x
		var down: int = layer.columns[row] if row < layer.columns.size() else layer.y
		_wrapped(target, source, Vector2i(across, down), Rect2i(area.position.x, row, area.size.x, 1))


static func _wrapped(target: Image, source: Image, scroll: Vector2i, area: Rect2i) -> void:
	var size: Vector2i = source.get_size()
	var start := Vector2i(posmod(scroll.x + area.position.x, size.x), posmod(scroll.y + area.position.y, size.y))
	var y: int = 0
	while y < area.size.y:
		var from_y: int = (start.y + y) % size.y
		var height: int = mini(size.y - from_y, area.size.y - y)
		var x: int = 0
		while x < area.size.x:
			var from_x: int = (start.x + x) % size.x
			var width: int = mini(size.x - from_x, area.size.x - x)
			target.blend_rect(source, Rect2i(from_x, from_y, width, height), area.position + Vector2i(x, y))
			x += width
		y += height


func _draw_masked(layer: Gen3BattleLayer, source: Image) -> void: # A layer seen only through the OBJ window.
	var mask := Image.create_empty(SCREEN.size.x, SCREEN.size.y, false, Image.FORMAT_RGBA8)
	var bounds := Rect2i()
	for id: int in MAX_SPRITES:
		var sprite: Gen3BattleSprite = sprites[id]
		if sprite.in_use and not sprite.invisible and sprite.sheet != null and sprite.blend == Gen3BattleSprite.WINDOW:
			var shape: Image = sprite_image(sprite)
			var at: Vector2i = sprite.position() + sprite.center
			mask.blend_rect(shape, Rect2i(Vector2i.ZERO, shape.get_size()), at)
			bounds = Rect2i(at, shape.get_size()) if not bounds.has_area() else bounds.merge(Rect2i(at, shape.get_size()))
	bounds = bounds.intersection(SCREEN)
	if not bounds.has_area():
		return
	var drawn := Image.create_empty(SCREEN.size.x, SCREEN.size.y, false, Image.FORMAT_RGBA8)
	_scroll(drawn, layer, source, bounds)
	image.blend_rect_mask(drawn, mask, bounds, bounds.position)
