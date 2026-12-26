class_name Gen4RecorderBars
extends RefCounted

## The six bars of the Vs. Recorder (`ov62_02230C28`), the same on both screens: they shake, draw aside to where the
## pages have their edges, and sway there.

const CELLS: Array[int] = [65, 46, 47]
const FROM: Array[int] = [82, 178, 118, 42, 150, 210]
const WIDTHS: Array[float] = [1.4, 1.8, 2.0, 1.6, 1.4, 1.6]
const OUT: Array[int] = [-1, -3, 2] ## How much further from the edge, and half of how many steps longer on the way.
const EDGE: int = 8
const RIGHT: int = 255
const STEPS: int = 10
const ANGLES: Array[int] = [90, 135, 270]
const HIGH: int = 96
const THINNEST: float = 0.1
const SHAKE: int = 32
const SWAY: int = 4
const SWAYS: int = 3 ## Pixels.
enum Phase { STILL, SHAKING, LEAVING, SWAYING }

class Bar:
	var sprites: Array[Gen4Sprite] = []
	var phase: Phase = Phase.STILL
	var way: int ## Of the shaking and swaying.
	var group: int
	var steps: int
	var goal: int
	var at: int ## In 4096ths, as [member base].
	var base: int
	var pace: int
	var count: int = 0
	var angle: int = 0
	var width := PackedFloat32Array([0.0]) ## The games' own floats are short ones.

	func step() -> void:
		match phase:
			Phase.STILL:
				_count_to(3)
			Phase.SHAKING:
				if not _count_to(4):
					at += Gen4Recorder.swing(angle) * way
					angle = (angle + SHAKE) % 360
			Phase.LEAVING:
				_leave()
			Phase.SWAYING:
				at = base + Gen4Recorder.swing(angle) * SWAYS * way
				angle = (angle + (-SWAY if group % 2 == 1 else SWAY)) % 360
		if phase >= Phase.LEAVING and width[0] > PackedFloat32Array([THINNEST])[0]:
			width[0] -= THINNEST
		show()

	func _count_to(last: int) -> bool:
		var over: bool = count == last
		count = 0 if over else count + 1
		phase = phase + int(over) as Phase
		return over

	func _leave() -> void:
		var x: int = at >> NdsFixed.SHIFT
		if count == 0:
			pace = (goal - x) / steps
		elif count <= steps:
			x += pace
		else:
			x = goal
			angle = ANGLES[group]
			phase = Phase.SWAYING
		count += 1
		at = x * NdsFixed.ONE
		base = at

	func show() -> void:
		for sprite: Gen4Sprite in sprites:
			sprite.position = Vector2i(at >> NdsFixed.SHIFT, HIGH)
			sprite.enlarged = Vector2(width[0], 1.0)

var _bars: Array[Bar] = []


func _init(surfaces: Array[Gen4Surface], files: Gen4Files) -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, Gen4Recorder.ARCHIVE, CELLS[0], CELLS[1], CELLS[2])
	for index: int in FROM.size():
		var bar := Bar.new()
		bar.group = index % OUT.size()
		var out: int = OUT[bar.group]
		bar.steps = STEPS + out * 2
		bar.way = 1 if index < OUT.size() else -1
		bar.goal = EDGE + out if index < OUT.size() else RIGHT - EDGE - out
		bar.at = FROM[index] * NdsFixed.ONE
		bar.width[0] = WIDTHS[index]
		for surface: Gen4Surface in surfaces:
			bar.sprites.append(surface.sprite(cells, 0, Vector2i.ZERO, 2, index))
			bar.sprites[-1].row = 1
		bar.show()
		_bars.append(bar)


func step() -> void:
	for bar: Bar in _bars:
		bar.step()


func settled() -> bool: ## What the pages wait for.
	return _bars[0].phase == Phase.SWAYING


func settle() -> void: ## For who comes back: all the way at once.
	for bar: Bar in _bars:
		while bar.phase != Phase.SWAYING:
			bar.step()
