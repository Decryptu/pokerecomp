class_name Gen4TransitionBanner
extends Gen4Layer

## The background a gym leader is shown on, coming in behind an edge of teeth (`ov5_021DED20`:
## window 0 set anew at each H-blank): from the right, or from the left in Diamond and Pearl.

const DEEP: int = 16 ## Of a tooth, in pixels.
const EDGE: int = Gen4Surface.SIZE.x - 1

var from_left: bool = false
var tall: int = 8 ## Of a tooth, in lines.
var _starts := PackedInt32Array()
var _ends := PackedInt32Array()


func _init() -> void:
	super()
	_starts.resize(Gen4Surface.SIZE.y)
	_ends.resize(Gen4Surface.SIZE.y)


func open_to(edge: int) -> void:
	for line: int in _starts.size():
		var tooth: int = line % tall * DEEP / tall
		if line / tall % 2 == 1:
			tooth = DEEP - tooth
		_starts[line] = 0 if from_left else maxi(edge - tooth, 0)
		_ends[line] = mini(edge + tooth, EDGE) if from_left else EDGE
	queue_redraw()


func open_whole() -> void:
	_starts.fill(0)
	_ends.fill(Gen4Surface.SIZE.x)
	queue_redraw()


func flush() -> void:
	palette.flush()
	super()


func _draw() -> void:
	if _tile_texture == null:
		return
	for line: int in _starts.size():
		if _ends[line] > _starts[line]:
			draw_rect(Rect2(_starts[line], line, _ends[line] - _starts[line], 1), Color.WHITE)
