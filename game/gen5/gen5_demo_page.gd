class_name Gen5DemoPage
extends Gen5StoryPage

## Plays a [Gen5DemoScene] (`demo3d.c`): the cruise, the ferris wheel, the flights, what the dragons do. [member result] is `{"frame": int}`, where it
## was left: the cruise alone can be, by a button.

const MODELS: StringName = &"demo3d_resource"
const PICTURES: StringName = &"demo3d_2d"
const VERSIONS: Dictionary = {RomRegistry.WHITE: 20, RomRegistry.BLACK: 21, RomRegistry.WHITE2: 22, RomRegistry.BLACK2: 23}
const ANY_VERSION: int = 255
const KEEP: int = -1 ## Of a sound's values: as it is.
const TEXT_LAYER: int = 1
const PICTURE_LAYER: int = 2
const WHOLE: int = 16
const CRUISE: int = 1
const LEAVING: Array[int] = [
	PokeButton.A, PokeButton.B, PokeButton.X, PokeButton.Y, PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT,
]
const HOUR: int = 3600

var state: Gen5State
var clock: Gen5FieldClock
var scene: Gen5DemoScene
var _value: int
var _view: Gen5View
var _frame: int = 0
var _next: int = 0 ## Of its commands.
var _fades: Array[Slide] = [] ## Of the brightness and the sounds.
var _course: Gen5CruiseMap
var _printer: Gen5Printer
var _window: Gen5Window
var _window_left: int = 0
var _picture: int = -1 ## Frames that it has been on show,
var _picture_times := Vector3i.ZERO ## of those it takes to come, to stay and to go.
var _shade: int = 0 ## The brightness that the page's own fade gives,
var _own_light: Array[int] = [0, 0] ## and the scene, by screen.


## Something that goes from one value to another, or to several in turn.
class Slide:
	extends RefCounted

	var legs: Array[Vector3i] ## From, to, frames.
	var at: int = 0
	var use: Callable


	func _init(ways: Array[Vector3i], what: Callable) -> void:
		legs = ways
		use = what


	func step() -> bool: ## Whether it goes on.
		var leg: Vector3i = legs[0]
		use.call(leg.y if at >= leg.z else leg.x + (leg.y - leg.x) * at / leg.z)
		at += 1
		if at > leg.z:
			legs.remove_at(0)
			at = 0
		return not legs.is_empty()


## [param value]: one of the scene's own, such as who sits in the ferris wheel; [param from]: the frame it starts at.
func _init(game_data: GameData, game_state: Gen5State, number: int, value: int = 0, now: Gen5FieldClock = null, from: int = 0) -> void:
	super(game_data)
	state = game_state
	clock = now if now != null else Gen5FieldClock.new(Gen5Tables.of(files, &"season_hours"))
	scene = Gen5DemoScene.of(data, number)
	_value = value
	_frame = from
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.set_colour(0, Color.BLACK)
	if scene == null:
		return
	if scene.enters.y > 0:
		_shade = WHITE if scene.enters.x != 0 else DARK
	for screen: Gen4Surface in [top, bottom]:
		screen.brightness = _shade
	_build()
	if number == CRUISE:
		_course = Gen5CruiseMap.new(files, bottom)


func _build() -> void:
	_view = Gen5View.over(top, TEXT_LAYER, scene.half_view)
	_view.pace = 1 if scene.slow else Gen5View.FRAMES
	_view.camera.near = scene.nearest
	_view.camera.far = scene.farthest
	if scene.both:
		_view.show_on(bottom, 0)
	_look(scene.half_view, scene.shifts)
	if scene.lined:
		_view.outline(scene.edges)
	var choices: Dictionary = {Gen5DemoScene.By.GENDER: state.gender, Gen5DemoScene.By.VALUE: _value, Gen5DemoScene.By.SEASON: clock.season}
	for model: Dictionary in scene.models:
		var members: PackedInt32Array = scene.files_for(model, choices, clock.part())
		var movements: Array[int] = []
		movements.assign(members.slice(1))
		_view.add(files, MODELS, members[0], movements)
	_light()
	_view.follow(files.member(MODELS, scene.camera))
	_view.seek(_frame)


func _look(half_view: float, shifts: Vector2) -> void:
	_view.camera.tilt = shifts.x
	_view.camera.set_half_view(deg_to_rad(half_view))
	if _view.other != null:
		_view.other.camera.tilt = shifts.y
		_view.other.camera.set_half_view(deg_to_rad(half_view))


func _light() -> void: ## The zone's, at this hour, from the scenes' own sides.
	var header: Dictionary = Gen5ZoneHeader.parse(files.member(&"zone_data"), scene.zone)
	var area: Gen5Area = Gen5Area.of(files, int(header["area"]), clock.season, Gen5Layout.family(data.id))
	var now: Dictionary = clock.now.call()
	_view.light(Gen5View.CROSSED, Gen5MapViewLight.of(files, area.lights, clock.season).colours_at(int(now.hour) * HOUR + int(now.minute) * 60))


func _tell() -> void:
	if scene == null:
		finish({"frame": 0})
		return
	var blanks: int = 2 if scene.slow else 1
	for command: PackedInt32Array in scene.commands:
		if command[1] == Gen5DemoScene.AT_START:
			_obey(command)
		if command[1] < _frame:
			_next += 1
	if scene.enters.y > 0:
		fade(WHITE if scene.enters.x != 0 else DARK, 0, scene.enters.y * blanks / 2)
	while _view.curve.frame < _view.curve.frames - 1 and not _left():
		_play(blanks)
		await stepped
	var frame: int = _view.curve.frame
	while fading():
		await stepped
	if scene.leaves.y > 0:
		fade(0, WHITE if scene.leaves.x != 0 else DARK, scene.leaves.y * blanks / 2)
		await shaded()
	for command: PackedInt32Array in scene.last_commands:
		_obey(command)
	sounds.append({"kind": "stop_sounds"})
	_shade = WHITE if scene.leaves.x != 0 else DARK
	finish({"frame": frame})


func _left() -> bool:
	return _course != null and not fading() and LEAVING.any(pad.hit)


func _play(blanks: int) -> void: ## One step, two vertical blanks of the console's.
	for blank: int in 2:
		_fades.assign(_fades.filter(func(slide: Slide) -> bool: return slide.step()))
		if blanks == 2 and blank == 1:
			continue
		while _next < scene.commands.size() and scene.commands[_next][1] <= _frame:
			_obey(scene.commands[_next])
			_next += 1
		_frame += 1
	_step_picture()
	_step_text()
	if _course != null:
		_course.step(_view.curve.frame)
	_view.step()


func _times(frames: int) -> int: ## In vertical blanks.
	return frames * 2 if scene.slow else frames


func _obey(command: PackedInt32Array) -> void:
	var with: PackedInt32Array = command.slice(2)
	match command[0]:
		Gen5DemoScene.Command.SOUND:
			_play_sound(with)
		Gen5DemoScene.Command.STOP_SOUND:
			sounds.append(_of_player({"kind": "stop_sound", "id": with[0]}, with[1]))
		Gen5DemoScene.Command.SOUND_VOLUME:
			_fades.append(Slide.new([Vector3i(with[1], with[2], _times(with[3]))], func(value: int) -> void:
				sounds.append(_of_player({"kind": "adjust_sound", "id": with[0], "volume": value}, with[4]))))
		Gen5DemoScene.Command.MUSIC:
			music(with[0])
		Gen5DemoScene.Command.STOP_MUSIC:
			sounds.append({"kind": "stop_music"})
		Gen5DemoScene.Command.FADE_MUSIC:
			sounds.append({"kind": "fade_in_music" if with[0] == 0 else "fade_out_music", "frames": _times(with[1])})
		Gen5DemoScene.Command.BRIGHTNESS:
			if with[1] == 0:
				_shine(with[2], with[0])
			else:
				_fades.append(Slide.new([Vector3i(with[2], with[3], _times(with[1]))], _shine.bind(with[0])))
		Gen5DemoScene.Command.FLASH:
			_fades.append(Slide.new([Vector3i(with[1], with[2], _times(with[4])), Vector3i(with[2], with[3], _times(with[5]))], _shine.bind(with[0])))
		Gen5DemoScene.Command.MESSAGE:
			_write(with)
		Gen5DemoScene.Command.PICTURE:
			if with[0] == ANY_VERSION or with[0] == VERSIONS[data.id]:
				_show_picture(with)
		Gen5DemoScene.Command.CAMERA:
			_look(with[0] / Gen5DemoScene.ONE / 2.0, Vector2(with[2], with[3]) / Gen5DemoScene.ONE)


func _of_player(row: Dictionary, player: int) -> Dictionary:
	if player != KEEP:
		row["player"] = player
	return row


func _play_sound(with: PackedInt32Array) -> void:
	var row: Dictionary = _of_player({"kind": "sound", "id": with[0]}, with[4])
	for index: int in 3:
		if with[index + 1] != KEEP:
			row[["volume", "pan", "pitch"][index]] = with[index + 1]
	sounds.append(row)


func _shine(value: int, screens: int) -> void:
	for index: int in 2:
		if screens & 1 << index:
			_own_light[index] = value


func _step_fade() -> void: ## The page's own over the scene's.
	super()
	if fading():
		_shade = top.brightness
	elif _fade_end == _fade_step and _fade_step > 0:
		_shade = _fade.y
	for index: int in 2:
		([top, bottom][index] as Gen4Surface).brightness = _shade if absi(_shade) > absi(_own_light[index]) else _own_light[index]


func _write(with: PackedInt32Array) -> void:
	_close_text()
	_window = Gen5Window.open(top, data, TEXT_LAYER, Rect2i(with[4], with[5], with[6], with[7]))
	top.set_priority(TEXT_LAYER, 0)
	_window.dress_up(data, Gen5Window.Edge.LIST)
	_window.fill(Gen4Font.PAPER)
	_window.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	_printer = Gen5Printer.new(_window, Gen5Font.of(data), Gen4Text.filled(data.gen4_text(with[0])[with[1] + with[2] * _value], {0: state.player_name}), Vector2i.ZERO)
	_printer.by_touch = false
	_window_left = _times(with[3]) / 2


func _step_text() -> void:
	if _window == null:
		return
	_printer.step(Gen4Pad.new())
	_window_left -= 1
	if _window_left <= 0:
		_close_text()


func _close_text() -> void:
	if _window != null:
		_window.queue_free()
	_window = null
	_printer = null


func _show_picture(with: PackedInt32Array) -> void:
	top.drop(PICTURE_LAYER)
	top.colours.load(files, PICTURES, with[1])
	top.colours.set_colour(0, Color.BLACK)
	paint(top, PICTURE_LAYER, PICTURES, with[2], with[3], 0).add_up(0, WHOLE)
	_picture = 0
	_picture_times = Vector3i(_times(with[5]), _times(with[4]), _times(with[6]))


func _step_picture() -> void:
	if _picture < 0:
		return
	_picture += 2
	var goes: int = _picture - _picture_times.x - _picture_times.y
	var there: int = mini(_picture * WHOLE / _picture_times.x, WHOLE) if goes <= 0 else WHOLE - goes * WHOLE / _picture_times.z
	if there <= 0 and goes > 0:
		_picture = -1
		top.drop(PICTURE_LAYER)
	else:
		top.layer(PICTURE_LAYER).add_up(there, WHOLE - there)
