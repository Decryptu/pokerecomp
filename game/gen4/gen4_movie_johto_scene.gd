class_name Gen4MovieJohtoScene
extends Gen4MovieScene

## What the scenes of HeartGold's and SoulSilver's movie share (`intro_movie_scenes_lib.c`). Their acts are counted in
## steps from the act before. What moves goes evenly from one place to another: the backgrounds and the windows at each
## vertical blank, two of them to a step, the rest once a step.

const ARCHIVE: StringName = &"gs_opening"
const FOREVER: int = -1
const BLEND: int = 31 ## Sixteenths, of which the hardware takes 16 for as many as there are.
const SWEEP: int = 8 ## Steps.
const HALF_TURN: int = 0x8000
const MIDDLE: int = 127
enum Sweep { FROM_WHITE, TO_WHITE, FROM_BLACK, TO_BLACK }


class Glide extends RefCounted:
	var from: Vector4i
	var by: Vector4i ## In all of [member parts], or in one of them if it goes on for ever.
	var parts: int
	var pace: int ## Frames a part takes.
	var start: int ## The frame before the first of them.
	var apply: Callable


	func go(frame: int) -> bool: ## Whether it has arrived.
		var part: int = (frame - start) / pace
		if frame < start or part == 0:
			return false
		if parts == FOREVER:
			apply.call(from + by * part)
			return false
		part = mini(part, parts)
		apply.call(from + by * part / parts)
		return part == parts


var _frame: int = 0
var _glides: Array[Glide] = []
var _sent: Array[Callable] = [] ## What is seen on the next step only.


func _now() -> int:
	return page.count - _since


func _is_free() -> bool: ## Every one of them knows how long the one before takes.
	return true


func halfway() -> bool:
	var moves: bool = _glides.any(func(glide: Glide) -> bool: return glide.pace == 1)
	_frame += 1
	_go()
	return moves


func _move() -> void:
	_frame = page.count * 2
	for tell: Callable in _sent:
		tell.call()
	_sent.clear()
	_go()


func _move_after() -> void:
	_go()


func _go() -> void:
	for glide: Glide in _glides.duplicate():
		if glide.go(_frame):
			_glides.erase(glide)


func _add(from: Vector4i, by: Vector4i, parts: int, apply: Callable, pace: int, late: int) -> void: ## [param late] steps before it is seen.
	var glide := Glide.new()
	glide.from = from
	glide.by = by
	glide.parts = parts
	glide.apply = apply
	glide.pace = pace
	glide.start = _frame + (late - 1 if pace == 2 else 0) * 2
	_glides.append(glide)


func _scroll(layer: Gen4Layer, by: Vector2i, frames: int) -> void: ## `IntroMovie_StartBgScroll_VBlank`
	_add(_corner(layer.scroll), _corner(by), frames, _put_scroll.bind(layer), 1, 0)


func _scroll_by_step(layer: Gen4Layer, by: Vector2i, steps: int) -> void: ## `IntroMovie_StartBgScroll_NotVBlank`
	_add(_corner(layer.scroll), _corner(by), steps, _put_scroll.bind(layer), 2, 1)


func _corner(at: Vector2i) -> Vector4i:
	return Vector4i(at.x, at.y, 0, 0)


func _put_scroll(at: Vector4i, layer: Gen4Layer) -> void:
	layer.scroll = Vector2i(at.x, at.y)


func _blend_out(layer: Gen4Layer, steps: int) -> void: ## `IntroMovie_StartBlendFadeEffect`, the other way being never used.
	_add(Vector4i(BLEND, 0, 0, 0), Vector4i(-BLEND, BLEND, 0, 0), steps, _put_blend.bind(layer), 2, 0)


func _put_blend(parts: Vector4i, layer: Gen4Layer) -> void:
	layer.add_up(parts.x, parts.y)


func _pan(windows: Gen4Windows, from: Vector4i, to: Vector4i, frames: int) -> void: ## `IntroMovie_StartWindowPanEffect`: each a window's left, top, right and bottom.
	_put_windows(from, windows)
	_add(from, to - from, frames, _put_windows.bind(windows), 1, 0)


func _put_windows(corners: Vector4i, windows: Gen4Windows) -> void:
	windows.spread(corners)
	windows.cut()


func _sweep(surface: Gen4Surface, kind: Sweep) -> void: ## `IntroMovie_BeginCircleWipeEffect`: a line turns half round about the middle of the upper edge and hides or shows what it passes.
	var white: bool = kind in [Sweep.FROM_WHITE, Sweep.TO_WHITE]
	surface.colours.set_colour(0, Color.WHITE if white else Color.BLACK)
	if kind in [Sweep.FROM_WHITE, Sweep.FROM_BLACK]:
		surface.brightness = 0
	_add(Vector4i(-1, 0, 0, 0), Vector4i(SWEEP, 0, 0, 0), SWEEP, _put_sweep.bind(surface, kind), 2, 0)


func _put_sweep(at: Vector4i, surface: Gen4Surface, kind: Sweep) -> void:
	var closes: bool = kind in [Sweep.TO_WHITE, Sweep.TO_BLACK]
	var colour: Color = surface.colours.colour(0)
	var hidden: Array[Rect2i] = []
	if at.x < SWEEP - 1:
		hidden = _swept(HALF_TURN * at.x / SWEEP, closes)
	elif closes:
		surface.brightness = Gen4Page.WHITE if kind == Sweep.TO_WHITE else Gen4Page.DARK
	surface.cover(hidden, colour)


## What is hidden: all that the line has passed, or all that it has still to pass. A line of the screen is cut at the end
## of the one before, the first of them always in the middle; and the first column is with those not passed, by the second window.
static func _swept(angle: int, closes: bool) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var across: int = NdsFixed.cosine(angle)
	var down: int = NdsFixed.sine(angle)
	for line: int in Gen4Surface.SIZE.y:
		var edge: int = MIDDLE
		if line > 0:
			edge = clampi((line - 1) * across / down + MIDDLE, 1, Gen4Windows.EDGE) if down != 0 else Gen4Windows.EDGE
		if edge == Gen4Windows.EDGE:
			edge = Gen4Surface.SIZE.x
		var part := Rect2i(edge, line, Gen4Surface.SIZE.x - edge, 1) if closes else Rect2i(0, line, edge, 1)
		if not part.has_area():
			continue
		if not out.is_empty() and out.back().position.x == part.position.x and out.back().size.x == part.size.x:
			out.append((out.pop_back() as Rect2i).merge(part))
		else:
			out.append(part)
	return out


func _appear(sprite: Gen4Sprite, on: bool = true) -> void: ## `IntroMovie_StartSpriteAnimAndMakeVisible`
	_sent.append(func() -> void:
		sprite.visible = on
		sprite.speed = Gen4Sprite.SPEED if on else 0.0)


func _still(surface: Gen4Surface, members: Vector4i, row: int, at: Vector2i, priority: int, sequence: int = 0, rows: int = 1) -> Gen4Sprite: ## One that waits for [method _appear].
	var out: Gen4Sprite = _sprite(surface, ARCHIVE, members, row, at, priority, rows)
	out.play(sequence)
	out.upright = true
	out.speed = 0.0
	out.visible = false
	return out


func _open(swapped: bool, brightness: int) -> void: ## What every scene begins with (`IntroMovie_InitBgAnimGxState`).
	page.swapped = swapped
	for surface: Gen4Surface in [top, bottom]:
		surface.clear()
		surface.cover([])
		surface.brightness = brightness


func _colour(surface: Gen4Surface, member: int, backdrop: Color = Color.BLACK) -> void:
	surface.colours.load(page.files, ARCHIVE, member)
	surface.colours.set_colour(0, backdrop)


func _nothing() -> void:
	pass
