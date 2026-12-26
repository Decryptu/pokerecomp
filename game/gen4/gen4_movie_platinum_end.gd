class_name Gen4MoviePlatinumEnd
extends Gen4MovieScene

## The last scene of Platinum's movie (`ov77_021D5390`): Cyrus comes out of the dark.

const ARCHIVE: StringName = &"op_demo"
const LAYER: int = 2
const FROM: int = -24
const RISE: int = 0x400 ## In 4096ths of a pixel a step.
const MOVES_COUNT: int = 2269

var _line: int = FROM * (1 << FX)


func _init(of: Gen4MoviePage) -> void:
	super(of)
	var both: Array[Gen4Surface] = [top, bottom]
	_acts = [[2267, _open], [MOVES_COUNT, _fade.bind(false, 30, true, both)], [0, _show], [2420, _fade.bind(true, 8, false, both)], [2430, _nothing]]


func _open() -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.clear()
		surface.brightness = Gen4Page.WHITE
	top.colours.load(page.files, ARCHIVE, 99)
	var picture: Gen4Layer = _lay(top, LAYER, ARCHIVE, 98, 97, 1, Vector2i(1, 2))
	picture.visible = false
	picture.scroll.y = FROM


func _show() -> void:
	top.layer(LAYER).visible = true
	_fade(false, 90, false, [top, bottom])


func _nothing() -> void:
	pass


func _move_after() -> void:
	if page.count >= MOVES_COUNT:
		_line += RISE
		top.layer(LAYER).scroll.y = _line / (1 << FX)
