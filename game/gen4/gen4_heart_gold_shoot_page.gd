class_name Gen4HeartGoldShootPage
extends Gen4Page

## Cameron takes a photo (`FieldTask_TakePhoto`): the scene of [Gen4PhotoScene] in the viewfinder, a while of holding
## still, and the shutter. The photo goes into the album while it is shut, with the time of then.

const VIEWFINDER: StringName = &"viewfinder"
enum Member { COLOURS, TILES, MAP }
const FINDER: int = 2 ## Its background.
const HOLDS: int = 33 ## Steps from the light to the shutter, and again to the dark.
const SHUT: int = 2
const SHUTTER: int = 8 ## `FADE_TYPE_CAMERA_SHUTTER_CLOSE`

var state: Gen4State
var photo: Dictionary
var scene: Gen4PhotoScene
var _now: Callable ## As [member Gen4FieldClock.now].
var _doing: Callable = _hold
var _steps: int = 0


func _init(game_data: GameData, game_state: Gen4State, posed: Dictionary, now: Callable) -> void:
	super(game_data)
	state = game_state
	photo = posed
	_now = now
	top.backdrop = false
	top.colours.load(files, VIEWFINDER, Member.COLOURS)
	top.layer(FINDER).load_tiles(files, VIEWFINDER, Member.TILES)
	top.layer(FINDER).load_map(files, VIEWFINDER, Member.MAP)
	top.set_priority(FINDER, 0)
	Gen4HeartGoldLowerMenuChoice.paint_ball(self)
	scene = Gen4PhotoScene.new(data, top)
	scenes[0] = scene.view
	scene.open(state, photo)
	fade(DARK, 0)


func step(_pad: Gen4Pad) -> void:
	scene.step()
	if not fading():
		_steps += 1
		_doing.call()


func _hold() -> void:
	if _steps == HOLDS:
		sound(&"SEQ_SE_GS_SHUTTER")
		wipe(true, SHUTTER, 6, 1, false, _shut, [top] as Array[Gen4Surface])


func _shut() -> void:
	Gen4Photos.keep(state, Gen4Photos.dated(photo, _now.call()))
	_steps = 0
	_doing = _open


func _open() -> void:
	if _steps == SHUT:
		wipe(false, SHUTTER, 6, 1, false, _look, [top] as Array[Gen4Surface])


func _look() -> void:
	_steps = 0
	_doing = func() -> void:
		if _steps == HOLDS:
			leave()


func close() -> void:
	scene.close()
	super()
