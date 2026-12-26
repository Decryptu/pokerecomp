class_name Gen4MapViewLight
extends RefCounted

## `area_light.c`: a map's light through the day. A text file of templates, each good until a time:
## four lights, then the four material colours land and outdoor props are drawn with. It also keeps
## what the hour does to a person's shadow, which slides from one look to the next.

## `ov01_02206450`. Diamond and Pearl have the first three; Platinum packs its own in `arealight`,
## which HeartGold still carries and never opens.
const LOOSE: Array[StringName] = [&"area00light.txt", &"area01light.txt", &"area02light.txt", &"dun20_01light.txt", &"dun20_02light.txt"]
const LIGHTHOUSE_DARK: int = 3 ## While its Pokémon is ill,
const LIGHTHOUSE_LIT: int = 4 ## and once it is well (`ov01_021E6580`).
const LINES: int = 10
const DAY: int = 86400
const UNITS: float = 4096.0
const COLOUR_STEP: float = 512.0 / UNITS ## A 30 Hz step of a shadow's shade and of its size.
const SIZE_STEP: float = 16.0 / UNITS

var number: int = 0 ## Which file it is.
var _templates: Array[Dictionary] = [] ## `{until, ways, colours, materials}`.
var _active: int = -1
var _shades := PackedFloat32Array() ## A shadow's alpha for each part of the day, 0..31.
var _sizes := PackedVector3Array()
var shade: float = 0.0
var shade_size := Vector3.ONE


static func open(files: Gen4Files, which: int) -> Gen4MapViewLight:
	var out := Gen4MapViewLight.new()
	out.number = which
	var loose: bool = files.has(LOOSE[0])
	out._read((files.member(LOOSE[clampi(which, 0, LOOSE.size() - 1)]) if loose else files.member(&"arealight", which)).get_string_from_ascii())
	var shades: PackedByteArray = files.member(&"table/object_shades")
	var sizes: PackedByteArray = files.member(&"table/object_shade_sizes")
	for index: int in shades.size() / 4:
		out._shades.append(shades.decode_s32(index * 4) / UNITS)
	for index: int in sizes.size() / 12:
		out._sizes.append(Vector3(sizes.decode_s32(index * 12), sizes.decode_s32(index * 12 + 4), sizes.decode_s32(index * 12 + 8)) / UNITS)
	return out


func _read(text: String) -> void:
	var lines: PackedStringArray = text.replace("\n", "").split("\r")
	for at: int in range(0, lines.size() - LINES + 1, LINES):
		if lines[at].begins_with("EOF"):
			return
		var ways := PackedVector3Array()
		var colours := PackedVector3Array()
		var materials := PackedInt32Array()
		for light: int in 4:
			var parts: PackedInt32Array = _numbers(lines[at + 1 + light])
			var valid: bool = parts.size() > 6 and parts[0] == 1
			colours.append(Vector3(parts[1], parts[2], parts[3]) if valid else Vector3.ZERO)
			ways.append(Vector3(part(parts[4]), part(parts[5]), part(parts[6])) if valid else Vector3.ZERO)
		for line: int in range(5, 9):
			var parts: PackedInt32Array = _numbers(lines[at + line])
			materials.append(parts[0] & 31 | (parts[1] & 31) << 5 | (parts[2] & 31) << 10)
		_templates.append({"until": int(lines[at]), "ways": ways, "colours": colours, "materials": materials})


## `LIGHT_VECTOR` has ten bits, sign included, for each part: a whole 1 does not fit and turns into
## -1, and the light meant to shine on windows from inside comes from the front.
static func part(value: int) -> float:
	var bits: int = clampi(value, -int(UNITS), int(UNITS)) >> 3 & 1023
	return (bits - 1024 if bits > 511 else bits) / 512.0


static func _numbers(line: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for part: String in line.split(",", false):
		out.append(int(part))
	return out


func template_at(seconds: int) -> int:
	for index: int in _templates.size():
		if _templates[index]["until"] > seconds / 2:
			return index
	return 0


func apply(atlases: Array[NdsModelAtlas], seconds: int, again: bool = false) -> void: ## Nothing to do while the same template lasts.
	var now: int = template_at(seconds)
	if _templates.is_empty() or now == _active and not again:
		return
	_active = now
	for atlas: NdsModelAtlas in atlases:
		light(atlas)
		atlas.commit()


func light(atlas: NdsModelAtlas) -> void:
	if _active < 0:
		return
	atlas.set_parameter(&"light_ways", _templates[_active]["ways"])
	atlas.set_parameter(&"light_colours", _templates[_active]["colours"])
	atlas.set_scene_colours(_templates[_active]["materials"])


static func part_of_day(hour: int) -> int: ## `TimeOfDayForHour`: morning, day, twilight, night, late night.
	if hour < 4:
		return 4
	if hour < 10:
		return 0
	if hour < 17:
		return 1
	return 2 if hour < 20 else 3


func step_shadow(seconds: int, at_once: bool = false) -> bool: ## `ov5_021F1424`; true when the shade or the size changed.
	var part: int = part_of_day(seconds / 3600 % 24)
	if part >= _shades.size() or part >= _sizes.size():
		return false
	var before: float = shade
	var size: Vector3 = shade_size
	shade = _shades[part] if at_once else move_toward(shade, _shades[part], COLOUR_STEP)
	for axis: int in 3:
		shade_size[axis] = _sizes[part][axis] if at_once else move_toward(size[axis], _sizes[part][axis], SIZE_STEP)
	return shade != before or shade_size != size
