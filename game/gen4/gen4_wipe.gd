class_name Gen4Wipe

## The shapes a screen disappears and comes back in (`screen_fade_funcs.c`): one of [constant ROWS]
## a `FADE_TYPE_*`, the even ones covering the screen and the odd ones uncovering it. The hardware
## does it with its two windows, which end at column 255 and so never let the last one be seen.

enum Shape { SHADE, LINES, BOXES, CIRCLE, FAN, HOURGLASS, PINWHEEL, WINGS, CLAMP, CLOCK }
const HIDES: bool = true ## What is inside the shape is the covered part, not the one still seen.
const SHOWS: bool = false
const WIDTH: int = Gen4Surface.SIZE.x
const HEIGHT: int = Gen4Surface.SIZE.y
const EDGE: int = WIDTH - 1 ## As far right as a window goes.
const MIDDLE := Vector2i(WIDTH / 2, HEIGHT / 2)
const FINE: int = 128 ## What a step is a whole number of parts of.
const QUARTER: int = 0xFFFF * 90 / 360 ## Of a turn.
const CLAMP_SHARE: int = 2867 ## `FX32_CONST(0.70f)`: of the steps, those its slit takes to close.
const CLOCK_START: int = 0x8E38
const ROWS: Array[Array] = [
	[Shape.SHADE], [Shape.SHADE],
	[Shape.LINES, [[0, 192]]], [Shape.LINES, [[0, 192]]],
	[Shape.LINES, [[192, 0]]], [Shape.LINES, [[192, 0]]],
	[Shape.BOXES, SHOWS, [[0, 0, 255, 192], [0, 0, 0, 192]]], [Shape.BOXES, SHOWS, [[0, 0, 0, 192], [0, 0, 255, 192]]],
	[Shape.LINES, [[0, 96], [192, 96]]], [Shape.LINES, [[96, 0], [96, 192]]],
	[Shape.LINES, [[96, 0], [96, 192]]], [Shape.LINES, [[0, 96], [192, 96]]],
	[Shape.BOXES, SHOWS, [[0, 0, 255, 192], [128, 0, 128, 192]]], [Shape.BOXES, SHOWS, [[128, 0, 128, 192], [0, 0, 255, 192]]],
	[Shape.BOXES, HIDES, [[128, 0, 128, 192], [0, 0, 128, 192]], [[128, 0, 128, 192], [128, 0, 255, 192]]],
	[Shape.BOXES, HIDES, [[0, 0, 128, 192], [128, 0, 128, 192]], [[128, 0, 255, 192], [128, 0, 128, 192]]],
	[Shape.CIRCLE, SHOWS, 256, 0, 96], [Shape.CIRCLE, SHOWS, 0, 256, 96],
	[Shape.CIRCLE, SHOWS, 512, 0, 288], [Shape.CIRCLE, SHOWS, 0, 512, 288],
	[Shape.FAN, SHOWS, QUARTER, 0], [Shape.FAN, SHOWS, 0, QUARTER],
	[Shape.BOXES, SHOWS, [[0, 0, 255, 192], [128, 96, 128, 96]]], [Shape.BOXES, SHOWS, [[128, 96, 128, 96], [0, 0, 255, 192]]],
	[Shape.BOXES, HIDES, [[128, 96, 128, 96], [0, 0, 255, 192]]], [Shape.BOXES, HIDES, [[0, 0, 255, 192], [128, 96, 128, 96]]],
	[Shape.HOURGLASS, SHOWS, QUARTER, 0], [Shape.HOURGLASS, SHOWS, 0, QUARTER],
	[Shape.BOXES, SHOWS, [[0, 0, 255, 48], [0, 0, 0, 48]], [[0, 48, 255, 96], [255, 48, 255, 96]], [[0, 96, 255, 144], [0, 96, 0, 144]], [[0, 144, 255, 192], [255, 144, 255, 192]]],
	[Shape.BOXES, SHOWS, [[255, 0, 255, 48], [0, 0, 255, 48]], [[0, 48, 0, 96], [0, 48, 255, 96]], [[255, 96, 255, 144], [0, 96, 255, 144]], [[0, 144, 0, 192], [0, 144, 255, 192]]],
	[Shape.LINES, [[0, 64], [64, 128], [128, 192]]], [Shape.LINES, [[64, 0], [128, 64], [192, 128]]],
	[Shape.PINWHEEL, HIDES], [Shape.PINWHEEL, SHOWS],
	[Shape.WINGS, SHOWS], [Shape.WINGS, HIDES],
	[Shape.CIRCLE, SHOWS, 512, 0, -80], [Shape.CIRCLE, SHOWS, 0, 512, -80],
	[Shape.BOXES, HIDES, [[0, 0, 0, 192], [0, 0, 255, 192]]], [Shape.BOXES, HIDES, [[0, 0, 255, 192], [0, 0, 0, 192]]],
	[Shape.CLAMP, [[0, 94], [192, 98]], [[0, 94, 255, 98], [128, 96, 128, 96]]], [Shape.CLAMP, [[94, 0], [98, 192]], [[128, 96, 128, 96], [0, 94, 255, 98]]],
	[Shape.CLOCK, HIDES], ## Only HeartGold and SoulSilver have this one.
]
const LATE: Array[Shape] = [Shape.LINES, Shape.PINWHEEL, Shape.WINGS, Shape.CLAMP] ## Those whose last picture stands for a step of its own.


static func covers(type: int) -> bool:
	return type % 2 == 0


static func last(type: int, steps: int) -> int: ## The step from which the screen is all covered, or all clear.
	return steps + int(ROWS[type][0] in LATE)


static func brightness(from: int, to: int, step: int, steps: int) -> int: ## `sub_02010318`
	return _between(from, to, step, steps)


static func covered(type: int, step: int, steps: int) -> Array[Rect2i]: ## The part of the screen hidden after [param step] of [param steps]. The two types that change the brightness hide none.
	var row: Array = ROWS[type]
	if row[0] == Shape.SHADE:
		return []
	if step >= last(type, steps):
		var whole: Array[Rect2i] = [Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)]
		return whole if covers(type) else whole.slice(1)
	var spans := PackedInt32Array() ## Where the two windows begin and end on each line.
	spans.resize(HEIGHT * 4)
	var hides: bool = row[1] is bool and row[1]
	match row[0]:
		Shape.LINES:
			_lines(spans, row[1], covers(type), step, steps)
		Shape.BOXES:
			_boxes(spans, row.slice(2), step, steps)
		Shape.CIRCLE:
			_circle(spans, _between(row[2], row[3], step, steps), row[4])
		Shape.FAN:
			_fan(spans, _between(row[2], row[3], step, steps))
		Shape.HOURGLASS:
			_hourglass(spans, row[2] + (row[3] - row[2]) / steps * step)
		Shape.PINWHEEL:
			_pinwheel(spans, 0xFFFF * 179 / 360 * step / steps)
		Shape.WINGS:
			_wings(spans, 0xFFFF * 45 / 360 * step / steps)
		Shape.CLAMP:
			_clamp(spans, row, covers(type), step, steps)
		Shape.CLOCK:
			hides = _clock(spans, CLOCK_START + 0xFFFF / steps * step)
	return _parts(spans, hides)


static func _between(from: int, to: int, step: int, steps: int) -> int: ## `sub_02010190`, added up.
	return to if step >= steps else (from * FINE + (to - from) * FINE / steps * step) / FINE


static func _put(spans: PackedInt32Array, line: int, window: int, from: int, to: int) -> void:
	spans[line * 4 + window * 2] = from
	spans[line * 4 + window * 2 + 1] = to


static func _parts(spans: PackedInt32Array, hides: bool) -> Array[Rect2i]: ## The windows, or all but them, lines alike put together.
	var out: Array[Rect2i] = []
	var from: int = 0
	for line: int in range(1, HEIGHT + 1):
		if line < HEIGHT and _alike(spans, from * 4, line * 4):
			continue
		var seen: int = 0
		for at: int in [from * 4, from * 4 + 2]:
			var left: int = spans[at]
			var right: int = spans[at + 1]
			if right <= left:
				continue
			if hides:
				out.append(Rect2i(left, from, right - left, line - from))
			elif left > seen:
				out.append(Rect2i(seen, from, left - seen, line - from))
			seen = maxi(seen, right)
		if not hides and seen < WIDTH:
			out.append(Rect2i(seen, from, WIDTH - seen, line - from))
		from = line
	return out


static func _alike(spans: PackedInt32Array, first: int, second: int) -> bool:
	for at: int in 4:
		if spans[first + at] != spans[second + at]:
			return false
	return true


static func _lines(spans: PackedInt32Array, bands: Array, covering: bool, step: int, steps: int) -> void: ## `sub_02012174`: whole lines, seen or not.
	for band: Array in bands:
		var cut: int = band[0] + (band[1] - band[0]) * step / steps
		for line: int in range(mini(band[0], band[1]), maxi(band[0], band[1])):
			var passed: bool = line < cut if band[0] < band[1] else line >= cut
			_put(spans, line, 0, 0, WIDTH if passed != covering else 0)


static func _boxes(spans: PackedInt32Array, boxes: Array, step: int, steps: int) -> void: ## `sub_02010EA4`, `sub_020118E0`
	for box: Array in boxes:
		var now := PackedInt32Array()
		for side: int in 4:
			now.append(_between(box[0][side], box[1][side], step, steps))
		for line: int in range(now[1], now[3]):
			_put(spans, line, int(spans[line * 4] < spans[line * 4 + 1]), now[0], now[2])


static func _circle(spans: PackedInt32Array, radius: int, height: int) -> void: ## `sub_020110EC`
	for line: int in HEIGHT:
		var off: int = absi(line - height)
		if off < radius:
			var half: int = int(sqrt(radius * radius - off * off))
			var left: int = maxi(MIDDLE.x - half, 0)
			_put(spans, line, 0, left, mini(left + half * 2, EDGE))


static func _about(spans: PackedInt32Array, line: int, half: int) -> void:
	_put(spans, line, 0, maxi(MIDDLE.x - half, 0), mini(MIDDLE.x + half, EDGE))


static func _along(slope: int, lines: int) -> int:
	return NdsFixed.times(slope, lines << NdsFixed.SHIFT) >> NdsFixed.SHIFT


static func _fan(spans: PackedInt32Array, angle: int) -> void: ## `sub_020113B0`: wider all the way down.
	var slope: int = NdsFixed.slope(angle)
	for line: int in HEIGHT:
		_about(spans, line, _along(slope, line))


static func _hourglass(spans: PackedInt32Array, angle: int) -> void: ## `sub_020115B8`: a slit whose ends open out.
	var half: int = NdsFixed.times(NdsFixed.sine(angle), MIDDLE.x << NdsFixed.SHIFT) >> NdsFixed.SHIFT
	var slope: int = NdsFixed.slope(0xFFFF * (180 - (half * 2 / 21 + 1) * 2) / 360 / 2)
	var tall: int = NdsFixed.over(MIDDLE.x << NdsFixed.SHIFT, slope) >> NdsFixed.SHIFT
	for line: int in MIDDLE.y:
		var wide: int = maxi(half, _along(slope, tall - line - 1)) if tall > line + 1 else half
		_about(spans, line, wide)
		_about(spans, HEIGHT - 1 - line, wide)


static func _pinwheel(spans: PackedInt32Array, angle: int) -> void: ## `sub_02011B58`: two arms half a turn apart.
	var opening: bool = angle < QUARTER
	var slope: int = NdsFixed.slope(angle if opening else QUARTER - angle % QUARTER)
	for line: int in HEIGHT:
		var near: int = 0
		var far: int = 0
		if opening and line < MIDDLE.y:
			far = mini(_along(slope, MIDDLE.y - line), 127)
		elif not opening:
			near = mini(_along(slope, line - MIDDLE.y), 127) if line >= MIDDLE.y else 0
			far = 128
		_put(spans, HEIGHT - 1 - line, 0, MIDDLE.x - far, MIDDLE.x - near)
		_put(spans, line, 1, MIDDLE.x + near, mini(MIDDLE.x + far, EDGE))


static func _wings(spans: PackedInt32Array, angle: int) -> void: ## `sub_02011E60`: from above and below to the diagonals.
	var inner: int = NdsFixed.slope(angle)
	var outer: int = NdsFixed.slope(QUARTER - angle)
	for line: int in MIDDLE.y:
		var near: int = mini(_along(inner, MIDDLE.y - line), 127)
		var far: int = mini(_along(outer, MIDDLE.y - line), 127)
		for at: int in [line, HEIGHT - 1 - line]:
			_put(spans, at, 0, MIDDLE.x - far, MIDDLE.x - near)
			_put(spans, at, 1, MIDDLE.x + near, MIDDLE.x + far)


static func _clamp(spans: PackedInt32Array, row: Array, covering: bool, step: int, steps: int) -> void: ## `sub_020123F4`, `sub_02012310`: two jaws leave a slit, which closes on its middle.
	var slit: int = steps * CLAMP_SHARE >> NdsFixed.SHIFT
	var jaws: int = steps - slit
	if covering and step > jaws:
		_boxes(spans, [row[2]], step - jaws - 1, slit)
	elif not covering and step <= slit:
		_boxes(spans, [row[2]], step, slit)
	else:
		_lines(spans, row[1], covering, step if covering else step - slit, jaws)
		for line: int in range(94, 98):
			_put(spans, line, 0, 0, WIDTH if covering else EDGE)


static func _clock(spans: PackedInt32Array, angle: int) -> bool: ## `sub_020131AC`: a hand sweeps round the middle, clockwise. Past half a turn what it has not reached is told instead.
	var now: int = angle % 0xFFFF
	var above: bool = now >= 0x7FFF
	for line: int in HEIGHT:
		var behind: int = _hand(CLOCK_START, line)
		var ahead: int = _hand(now, line)
		if above:
			var from: int = maxi(behind, 0)
			var to: int = ahead if ahead >= 0 else from
			_put(spans, line, 0, mini(from, to), maxi(from, to))
		else:
			_put(spans, line, 0, behind if behind >= 0 else maxi(ahead, 0), EDGE)
	return not (above and now < CLOCK_START)


static func _hand(angle: int, line: int) -> int: ## `sub_02013004`: where a hand of the clock crosses [param line], -1 where it does not.
	var across: int = 0xFFFF * NdsFixed.cosine(angle) >> NdsFixed.SHIFT
	var down: int = 0xFFFF * NdsFixed.sine(angle) >> NdsFixed.SHIFT
	var off: int = line - MIDDLE.y
	if down == 0 or absi(off) > absi(down) or off != 0 and signi(off) != signi(down):
		return -1
	return clampi(MIDDLE.x + across + (off - down) * across / down, 0, EDGE)
