class_name Gen4AbyssWarpPage
extends Gen4Page

## The way from the Spear Pillar into the Distortion World: a whirl seen from above, which the view falls into
## (`dw_warp.c`).

const ARCHIVE: StringName = &"titledemo"
const WHIRL: int = 16
const MOVES: Array[int] = [18, 17]
const DISTANCE: float = 160.0
const FROM_ABOVE: int = 0xC011
const HALF_VIEW: int = 22 * 0xFFFF / 360
const CLIP := Vector2(1, 300) ## The cartridge's own near end is 0.
const LIGHT := Vector3.ONE * 28.0
const NARROWS: int = 60 << 8 ## A frame, in 256ths of a 65536th of a turn, and by how much less in each.
const NARROWS_LESS: int = 0x80
const NARROWS_LEAST: int = 16 << 8
const FADE_IN: int = 16
const FADE_OUT: int = 20
const SOUND_AT: int = 15
const LASTS: int = 86

var _view: Gen4TitleView
var _half_view: int = HALF_VIEW
var _narrows: int = NARROWS
var _frame: int = -1 ## Since the screens are lit.


func _init(game_data: GameData) -> void:
	super(game_data)
	_view = Gen4TitleView.on(top, 1)
	_view.add(files, ARCHIVE, WHIRL, MOVES)
	_view.light([Vector3.FORWARD, Vector3.ZERO], [LIGHT, Vector3.ZERO])
	_view.camera.distance = DISTANCE
	_view.camera.angles = Vector3(FROM_ABOVE * Gen4MapViewCamera.TURN, 0.0, 0.0)
	_view.camera.set_clip(CLIP)
	_view.camera.set_half_view(HALF_VIEW * Gen4MapViewCamera.TURN)
	_view.look(_view.camera.away(), Vector3.ZERO)
	fade(DARK, 0, FADE_IN, 1, func() -> void: _frame = 0)


func step(_pad: Gen4Pad) -> void:
	if _frame >= 0 and _frame <= LASTS:
		if _frame == SOUND_AT:
			sound(&"SEQ_SE_PL_SYUWA2")
		_frame += 1
		if _frame == LASTS:
			fade(0, DARK, FADE_OUT, 1, finish)
	_half_view -= _narrows >> 8
	_narrows = maxi(_narrows - NARROWS_LESS, NARROWS_LEAST)
	_view.camera.set_half_view(maxi(_half_view, 1) * Gen4MapViewCamera.TURN)
	_view.step()
