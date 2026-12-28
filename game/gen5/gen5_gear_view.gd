class_name Gen5GearView
extends RefCounted
## The C-Gear on the lower screen, as both pairs have it: how it starts, its lamps, its clock and the shade over it while something else goes on.

enum Lamp { INFRARED, ONLINE, WIRELESS }
const ARCHIVE: StringName = &"c_gear"
const POWER: StringName = &"power"
const DARK: Array[int] = [0x0441, 0x0423] ## What it is shaded with, for a boy and a girl.
const SHADE: int = 8 ## Sixteenths,
const SHADED_AFTER: int = 8 ## and the steps until then.
const COMING: int = 23 ## The lamps blink twice as they come on,
const COMING_BLINK := Vector2i(10, 20)
const PACE: int = 160 ## and slowly from then on, as nobody is near.
const BLINK := Vector2i(12, 100)
const EARLIER: Array[int] = [24, 12, 0]
const BLINKS: int = 29 ## Of the table.
const FULL: int = 31
const LAMP_COLOURS: int = 6 ## The row of the first lamp's bright ones.
const OPENS: StringName = &"SEQ_SE_DECIDE3"
const TOUCHED: StringName = &"SEQ_SE_MSCL_07"

var wish: StringName = &"" ## What was touched, once it has shown it.
var touched: StringName = &"" ## The same as soon as the pen is down.
var starts: bool = false
var comes: bool = false ## It has shown its start, but for the last of it.
var gear: Gen5Gear
var page: Gen4Page
var now: Callable = Time.get_datetime_dict_from_system
var _clock := Gen4StorageClock.new()
var _girl: int
var _dark: bool
var _wait: int = 0
var _counts: Array[int] = []
var _coming: bool = false
var _lights: PackedByteArray
var _bright: PackedByteArray


## [param opens] when it has just been switched on; [param dark] while something goes on already.
func _init(on: Gen4Page, state: Gen4State, clock: Callable, opens: bool, dark: bool) -> void:
	page = on
	gear = Gen5Gear.new(state)
	now = clock
	_girl = state.gender
	_dark = dark and not opens
	starts = opens
	comes = not opens
	_lights = Gen5Tables.of(page.files, &"gear_lights")
	_build()
	_shade()
	_start_lamps(opens)
	if opens:
		_open()


func dark_colour() -> Color:
	return Gen4Palette.colour_of(DARK[_girl])


func shaded() -> int:
	return SHADE if _dark else 0


func seen() -> bool:
	return not page.fading() and page.bottom.brightness == 0


func step(pad: Gen4Pad, free: bool) -> void: ## [param free] while the player may walk.
	_clock.step()
	if starts or touched != &"" or not seen():
		return
	if free and not _dark:
		_touch(pad)
	_step_shade(not free)
	_tick(now.call())
	if gear.on and not _dark:
		_step_lamps()


func _step_shade(dark: bool) -> void:
	_wait = _wait + 1 if dark != _dark else 0
	if _wait >= SHADED_AFTER:
		_wait = 0
		_dark = dark
		_shade()


func _start_lamps(coming: bool) -> void:
	_coming = coming
	_counts.assign([0, 0, 0] if coming else EARLIER)


func _step_lamps() -> void:
	for lamp: int in _counts.size():
		_counts[lamp] += 1
		var gone: int = _counts[lamp] if _coming else _counts[lamp] - BLINK.x
		if _coming and gone <= COMING_BLINK.y:
			_light(lamp, _brightness(gone % COMING_BLINK.x, COMING_BLINK.x))
		elif not _coming and gone >= 0 and gone <= BLINK.y:
			_light(lamp, _brightness(gone, BLINK.y))
		elif not _coming and _counts[lamp] >= PACE:
			_counts[lamp] = 0
	if _coming and _counts[0] >= COMING:
		_start_lamps(false)


func _brightness(at: int, of: int) -> int:
	return _lights[_lights_at() + (BLINKS - 1) * at / of]


static func between(from: Color, to: Color, part: int) -> Color: ## In the display's five bits.
	var out := Color.BLACK
	for channel: int in 3:
		var own: int = roundi(from[channel] * FULL)
		out[channel] = float(own + (roundi(to[channel] * FULL) - own) * part / FULL) / FULL
	return out


func answer(what: StringName, noise: StringName = TOUCHED) -> void: ## The pen is on it: [method _show_touch] comes before anything else.
	touched = what
	page.sound(noise)
	await _show_touch(what)
	wish = what


func _build() -> void:
	pass


func _open() -> void: ## Until [member starts] is false again.
	pass


func _lights_at() -> int: ## Of the blinking in the table.
	return 0


func _shade() -> void:
	pass


func _light(_lamp: int, _part: int) -> void:
	pass


func _tick(_time: Dictionary) -> void:
	pass


func _touch(_pad: Gen4Pad) -> void:
	pass


func _show_touch(_what: StringName) -> void:
	pass


func close() -> void:
	_clock.stop()
	page = null
