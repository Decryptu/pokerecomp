class_name Gen3IntroScreen
extends Gen3Screen # intro.c: the copyright notice and the opening before the title, whose scenes follow one another; a button cuts them short once the notice is gone. [member result] is empty: the title comes next.

static var SCENES: Dictionary = {
	&"ruby": [Gen3IntroCopyright, Gen3IntroPond, Gen3IntroRide],
	&"emerald": [Gen3IntroCopyright, Gen3IntroPond, Gen3IntroRide],
	&"firered": [Gen3IntroCopyright, Gen3IntroPresents, Gen3IntroForest, Gen3IntroFight],
}
const KANTO_SKIPS: Array[int] = [PokeButton.A, PokeButton.START, PokeButton.SELECT] # Any button does in Hoenn, but not during a fade.

var _data: GameData
var _engine: StringName
var _index: int = 0
var _scene: Gen3IntroScene


func _init(data: GameData) -> void:
	_data = data
	_engine = Gen3FieldInput.ENGINES[data.id]
	_open()


func _open() -> void:
	_scene = SCENES[_engine][_index].new(_data)


func frame(held: Array[int], pressed: Array[int]) -> void:
	if finished:
		return
	if _skips(pressed):
		finish()
		return
	_scene.frame(held, pressed)
	sounds.append_array(_scene.take_sounds())
	if not _scene.finished:
		return
	_index += 1
	if _index < SCENES[_engine].size():
		_open()
	else:
		finish()


func _skips(pressed: Array[int]) -> bool:
	if _index == 0 or pressed.is_empty():
		return false
	if _engine == &"firered":
		return pressed.any(func(button: int) -> bool: return button in KANTO_SKIPS)
	return not _scene.fading()


func picture() -> Image:
	return _scene.picture()
