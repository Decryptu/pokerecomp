class_name Gen3ContestPainter
extends RefCounted # image_processing_effects.c: a Pokémon's picture reworked in the manner of the category it won. Colours are BGR555 halfwords.

const SIDE: int = 64
const CLEAR: int = 0x8000 # `RGB_ALPHA`.
const BLACK: int = 0
const WHITE: int = 0x7FFF
const FULL: int = 31
const DARK: int = 17 # Below this in every channel a colour counts as black.
const PALE: int = 25
const POINT_BYTES: int = 3
const GRAY: Array[int] = [76, 151, 29] # 0.3, 0.59 and 0.1133 of 256.
const MOST_COLORS: int = 0xDE # What `QuantizePalette_Standard` has room for beside the transparent one,
const TOO_MANY: int = 0x3DEF # and what every colour past them becomes.
const LOWEST: int = 6
const HIGHEST: int = 30
const TINTS: Array[Vector3i] = [Vector3i(0, 21, 21), Vector3i(21, 21, 0), Vector3i(21, 0, 21), Vector3i(23, 0, 0), Vector3i(0, 0, 23), Vector3i(0, 23, 0)] # `GetColorFromPersonality`.

var _dots: PackedInt32Array


static func paint(indices: PackedByteArray, palette: PackedByteArray, category: int, personality: int, points: PackedByteArray) -> PackedInt32Array:
	var work := Gen3ContestPainter.new()
	work._dots.resize(SIDE * SIDE)
	for at: int in SIDE * SIDE:
		work._dots[at] = palette.decode_u16(indices[at] * 2) & WHITE if indices[at] != 0 else CLEAR
	match category:
		0: work._color_edges(personality & 0xFF)
		1: work._shimmer()
		2: work._stipple(points)
		3: work._charcoal()
		_: work._gray(3)
	if category < 3:
		work._limit_colors()
	else:
		work._each(func(color: int) -> int: return _level((_red(color) + _green(color) + _blue(color)) / 3))
	return work._dots


static func _red(color: int) -> int:
	return color & FULL


static func _green(color: int) -> int:
	return color >> 5 & FULL


static func _blue(color: int) -> int:
	return color >> 10 & FULL


static func _mix(red: int, green: int, blue: int) -> int:
	return red | green << 5 | blue << 10


static func _level(value: int) -> int:
	return _mix(value, value, value)


static func _is_dark(color: int) -> bool:
	return _red(color) < DARK and _green(color) < DARK and _blue(color) < DARK


func _each(change: Callable) -> void: # Of every dot that is not clear.
	for at: int in _dots.size():
		if _dots[at] != CLEAR:
			_dots[at] = change.call(_dots[at])


func _color_edges(personality: int) -> void: # `IMAGE_EFFECT_OUTLINE_COLORED`: dark in the Pokémon's own tint, all else white.
	_outline()
	var tint: Vector3i = TINTS[personality % TINTS.size()]
	var strength: int = personality / TINTS.size() % 3
	var edge: int = _mix(maxi(tint.x - strength, 0), maxi(tint.y - strength, 0), maxi(tint.z - strength, 0))
	_each(func(color: int) -> int: return edge if _is_dark(color) else WHITE)


func _outline() -> void: # `ApplyImageEffect_BlackOutline`: along the rows, then down the columns, each dot as its neighbors now stand.
	for step: Vector2i in [Vector2i(1, SIDE), Vector2i(SIDE, 1)]:
		for line: int in SIDE:
			var at: int = line * step.y
			_edge(at, at + step.x)
			for dot: int in range(1, SIDE - 1):
				_edge(at + dot * step.x, at + (dot + 1) * step.x)
				_edge(at + dot * step.x, at + (dot - 1) * step.x)
			_edge(at + (SIDE - 1) * step.x, at + (SIDE - 2) * step.x)


func _edge(at: int, beside: int) -> void:
	if _dots[at] != CLEAR and _dots[beside] == CLEAR:
		_dots[at] = BLACK


func _shimmer() -> void: # Darkened twice while inverted, which leaves the edges light.
	_each(func(color: int) -> int: return WHITE - color)
	for pass_number: int in 2:
		_blur(1)
		for column: int in SIDE:
			_dots[column] = CLEAR
			_dots[(SIDE - 1) * SIDE + column] = CLEAR
	_each(func(color: int) -> int: return WHITE - color)


func _blur(softness: int) -> void: # `ApplyImageEffect_Blur` down each column: a dot darkens by how far its neighbors' brightness lies from its own.
	for column: int in SIDE:
		var before: int = _dots[column]
		for at: int in range(column + SIDE, column + (SIDE - 1) * SIDE, SIDE):
			if _dots[at] != CLEAR:
				before = _blurred(before, _dots[at], _dots[at + SIDE], softness)
				_dots[at] = before


static func _blurred(before: int, color: int, after: int, softness: int) -> int:
	var own: int = _brightness(color)
	var gap: int = maxi(absi(_brightness(before) - own), absi(_brightness(after) - own))
	return _dimmed(color, FULL - gap / softness)


static func _brightness(color: int) -> int:
	return (_red(color) + _green(color) + _blue(color)) / 3


static func _dimmed(color: int, share: int) -> int:
	return _mix(_red(color) * share / FULL, _green(color) * share / FULL, _blue(color) * share / FULL)


func _smear(step: int, stride: int) -> void: # `ApplyImageEffect_BlurRight` and `ApplyImageEffect_BlurDown`.
	for line: int in SIDE:
		var before: int = _dots[line * stride]
		for dot: int in range(1, SIDE - 1):
			var at: int = line * stride + dot * step
			if _dots[at] != CLEAR:
				before = _smeared(before, _dots[at])
				_dots[at] = before


static func _smeared(before: int, color: int) -> int:
	if before == color or _is_pale(before) or _is_pale(color):
		return color
	var gap: int = maxi(maxi(absi(_red(before) - _red(color)), absi(_green(before) - _green(color))), absi(_blue(before) - _blue(color)))
	return _dimmed(color, FULL - gap / 2)


static func _is_pale(color: int) -> bool:
	return _red(color) > PALE and _green(color) > PALE and _blue(color) > PALE


func _charcoal() -> void:
	_outline()
	_smear(1, SIDE)
	_smear(SIDE, 1)
	_each(func(color: int) -> int: return BLACK if _is_dark(color) else WHITE)
	_blur(2)
	_blur(2)
	_each(func(color: int) -> int:
		var gray: int = mini(_red(color) + 2, FULL)
		return _level(29 if gray > 27 else gray))


func _gray(lift: int) -> void:
	_each(func(color: int) -> int: return _level(mini((_red(color) * GRAY[0] + _green(color) * GRAY[1] + _blue(color) * GRAY[2] >> 8) + lift, FULL)))


func _stipple(points: PackedByteArray) -> void: # `ApplyImageEffect_Pointillism`: strokes of up to six dots, each fainter than the last.
	for from: int in range(0, points.size(), POINT_BYTES):
		var column: int = points[from]
		var row: int = points[from + 1]
		var bits: int = points[from + 2]
		var weight: int = bits >> 3 & 7
		var length: int = weight
		for dot: int in range(1, weight):
			var next: Vector2i = _stroke(column, row, dot, bits)
			if next.x < 0 or next.x >= SIDE or next.y < 0 or next.y >= SIDE:
				length = dot - 1
				break
		for dot: int in length:
			var place: Vector2i = _stroke(column, row, dot, bits)
			var at: int = place.y * SIDE + place.x
			if _dots[at] != CLEAR:
				_dots[at] = _dabbed(_dots[at], (length if dot == 0 else weight - dot), bits >> 1 & 3, weight % 3)


static func _stroke(column: int, row: int, dot: int, bits: int) -> Vector2i: # Down to the left; the other kind goes back and forth between two dots.
	if dot == 0:
		return Vector2i(column, row)
	return Vector2i(column + 1, row - 1) if bits & 1 != 0 else Vector2i(column - dot, row + dot)


static func _dabbed(color: int, amount: int, kind: int, channel: int) -> int:
	var parts: Array[int] = [_red(color), _green(color), _blue(color)]
	if kind < 2:
		parts[channel] = maxi(parts[channel] - amount, 0)
	else:
		for part: int in 3:
			parts[part] = mini(parts[part] + amount, FULL)
	return _mix(parts[0], parts[1], parts[2])


func _limit_colors() -> void: # `QuantizePalette_Standard(TRUE)`: steps of four, and only so many colours, the first met first.
	var known: Dictionary = {}
	for at: int in _dots.size():
		if _dots[at] == CLEAR:
			continue
		var color: int = _mix(_step(_red(_dots[at])), _step(_green(_dots[at])), _step(_blue(_dots[at])))
		if not known.has(color) and known.size() < MOST_COLORS:
			known[color] = true
		_dots[at] = color if known.has(color) else TOO_MANY


static func _step(value: int) -> int:
	return clampi((value & 0x1C) + (4 if value & 3 != 0 else 0), LOWEST, HIGHEST)
