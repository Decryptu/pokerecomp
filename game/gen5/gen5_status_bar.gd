class_name Gen5StatusBar
extends RefCounted

## The console's own bar at the top of the touch panel (`infowin.c`): the time, whether something is
## heard by infrared, online or through the air, and the battery, which is always full here.

const ARCHIVE: StringName = &"infowin"
const DIGIT: int = 1 ## Tile of a 0; the row under it is sixteen tiles further.
const COLON: int = 11
const EMPTY: int = 15
const UNDER: int = 16
const SIGNS: Array[Vector3i] = [Vector3i(9, 3, 0x48), Vector3i(13, 6, 0x28), Vector3i(19, 7, 0x20)] ## Where each is, how wide, and its first tile.
const BATTERY := Vector2i(28, 0x44)
const MIRRORED: int = 0x400
const SILENT: Array[int] = [0x18C6, 0x2529]
const SIGN_COLOURS: int = 6 ## Two for each of the three.
const BATTERY_COLOUR := Vector2i(13, 0x7FFF)

var _layer: Gen4Layer
var _row: int
var _second: int = -1


func _init(surface: Gen4Surface, data: GameData, number: int, row: int) -> void:
	_layer = surface.layer(number)
	_row = row
	surface.colours.load(data.gen4_files(), ARCHIVE, 0, row, 1)
	_layer.load_tiles(data.gen4_files(), ARCHIVE, 1)
	for index: int in SIGNS.size() * 2:
		surface.colours.set_colour(row * Gen4Palette.ROW + SIGN_COLOURS + index, Gen4Palette.colour_of(SILENT[index & 1]))
	surface.colours.set_colour(row * Gen4Palette.ROW + BATTERY_COLOUR.x, Gen4Palette.colour_of(BATTERY_COLOUR.y))
	for x: int in 32:
		_put(x, EMPTY)
	for about: Vector3i in SIGNS:
		for x: int in about.y:
			_put(about.x + x, about.z + x)
	_put(BATTERY.x, BATTERY.y)
	_put(BATTERY.x + 1, BATTERY.y | MIRRORED)
	tick()


func _put(x: int, tile: int) -> void:
	_layer.put_entry(x, 0, tile | _row << 12)
	_layer.put_entry(x, 1, tile + UNDER | _row << 12)


func tick() -> void:
	var now: Dictionary = Time.get_time_dict_from_system()
	if int(now["second"]) == _second:
		return
	_second = now["second"]
	var hour: int = now["hour"]
	var minute: int = now["minute"]
	var shown: Array[int] = [
		DIGIT + hour / 10 if hour >= 10 else EMPTY, DIGIT + hour % 10, COLON if _second & 1 else EMPTY, DIGIT + minute / 10, DIGIT + minute % 10]
	for index: int in shown.size():
		_put(1 + index, shown[index])
