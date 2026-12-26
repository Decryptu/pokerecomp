class_name Gen4SlotsLights
extends RefCounted

## What glows on a slot machine: the lamps of its five lines, by the colours of their part of the
## picture, and the sky of the lower screen.

const ARCHIVE: StringName = &"slot"
const TABLE: StringName = &"slot_lights" ## Rows of a mask of lamps, from, to and pace, played over and over between two games.
const ROW_SIZE: int = 16
const ALL_LAMPS: int = 31
const WAIT: int = 32
const AGAIN: int = 64
const LAMPS: int = 5
const ROWS: Array[int] = [2, 3, 12, 4, 11] ## The row of colours each has on the screen,
const OWN: Array[int] = [2, 3, 3, 4, 4] ## in the picture's file,
const LIT: Array[int] = [74, 75, 75, 76, 76] ## and the file with it lit.
const PICTURE: int = 3
const WHOLE: int = 16
const ONE: int = 0x1000
const IN_PLAY: int = 10
const IN_BONUS: int = 12
const FLASHES: int = 4
const SKY_ROW: int = 1
const NIGHT: int = 5
const FLASH: Array[int] = [6, 7] ## White and red.

var _top: Gen4Palette
var _bottom: Gen4Palette
var _own: Array[PackedByteArray] = []
var _lit: Array[PackedByteArray] = []
var _day: PackedByteArray
var _night: PackedByteArray
var _flash: Array[PackedByteArray] = []
var _table: PackedByteArray
var _show_row: int = -1 ## Of [constant TABLE]; none is played at -1.
var _show_begun: bool = false
var _show_wait: int = 0
var _bright: Array[int] = [0, 0, 0, 0, 0] ## In 4096ths of a sixteenth.
var _winning: Dictionary[int, Dictionary] = {} ## Lamps of the lines that pay: `{step, pays}`
var _sky: Array[PackedByteArray] = [] ## What it turns from and to, while it does.
var _sky_at: int = 0 ## In 4096ths of a sixteenth.
var _sky_pace: int = 0


func _init(files: Gen4Files, top: Gen4Palette, bottom: Gen4Palette) -> void:
	_top = top
	_bottom = bottom
	_table = Gen4Tables.of(files, TABLE)
	for lamp: int in LAMPS:
		_own.append(_row(files, PICTURE, OWN[lamp]))
		_lit.append(_row(files, LIT[lamp], 0))
	_day = _row(files, PICTURE, SKY_ROW)
	_night = _row(files, NIGHT, 0)
	for member: int in FLASH:
		_flash.append(_row(files, member, 0))


static func _row(files: Gen4Files, member: int, row: int) -> PackedByteArray:
	return Nds2d.palette(files.unpacked(ARCHIVE, member)).slice(row * Gen4Palette.ROW * 4, (row + 1) * Gen4Palette.ROW * 4)


static func mixed(from: PackedByteArray, to: PackedByteArray, sixteenths: int) -> PackedByteArray: ## `ov101_021D4F18`
	var out: PackedByteArray = from.duplicate()
	for index: int in out.size():
		if index % 4 != 3:
			var value: int = (from[index] >> 3) + (((to[index] >> 3) - (from[index] >> 3)) * mini(sixteenths, WHOLE) >> 4)
			out[index] = value << 3 | value >> 2
	return out


func light(lamp: int, sixteenths: int) -> void:
	_top.put(mixed(_own[lamp], _lit[lamp], sixteenths), ROWS[lamp] * Gen4Palette.ROW)


func light_all(sixteenths: int) -> void: ## 0 for the machine at rest.
	for lamp: int in LAMPS:
		light(lamp, sixteenths)


func play_show() -> void:
	_show_row = 0
	_show_begun = false
	_show_wait = -ONE ## Whatever is set going here starts a step later.


func stop_show() -> void:
	_show_row = -1
	light_all(0)


func step() -> void:
	if _show_row >= 0:
		_step_show()
	for lamp: int in _winning:
		_step_winning(lamp)
	if not _sky.is_empty():
		_step_sky()


func _step_show() -> void: ## `ov101_021D5268`
	var row: int = _show_row * ROW_SIZE
	var mask: int = _table.decode_u32(row)
	var from: int = _table.decode_s32(row + 4)
	var over: bool = true
	if mask & WAIT != 0:
		_show_wait += ONE
		over = _show_wait >= from
	for lamp: int in LAMPS:
		if mask & 1 << lamp != 0:
			over = _brighten(lamp, Vector3i(from, _table.decode_s32(row + 8), _table.decode_s32(row + 12))) and over
			light(lamp, _bright[lamp] / ONE)
	_show_begun = true
	if over:
		_show_begun = false
		_show_wait = 0
		_show_row += 1
		if _table.decode_u32(_show_row * ROW_SIZE) == AGAIN:
			_show_row = 0


func _brighten(lamp: int, way: Vector3i) -> bool:
	_bright[lamp] = int(move_toward(_bright[lamp], way.y, way.z)) if _show_begun else way.x
	return _show_begun and _bright[lamp] == way.y


func win(lines: Array[int], pays: bool) -> void:
	for lamp: int in lines:
		_winning[lamp] = {"step": -1, "pays": pays}


func shown() -> bool: ## The lines that won have flashed enough for the coins to come.
	return _winning.values().all(func(row: Dictionary) -> bool: return int(row["step"]) >= FLASHES * 8)


func end_win() -> void:
	for lamp: int in _winning:
		light(lamp, 0)
	_winning.clear()


func _step_winning(lamp: int) -> void: ## `ov101_021D5098`: four times over eight steps, then every four for as long as the coins fall.
	var row: Dictionary = _winning[lamp]
	row["step"] += 1
	var at: int = row["step"]
	if at <= FLASHES * 8:
		light(lamp, WHOLE - absi(posmod(at, 8) - 4) * 4)
	elif row["pays"]:
		light(lamp, WHOLE - absi(posmod(at, 4) - 2) * 8)


# --- The sky ---------------------------------------------------------------------------------------------------

func night_falls() -> void:
	_change_sky(_day, _night, 0, ONE / 2)


func day_breaks() -> void:
	_change_sky(_night, _day, 0, ONE / 2)


func flash(red: bool) -> void: ## The night is lit at once and slowly dark again.
	_change_sky(_night, _flash[int(red)], ONE * 8, ONE)


func _change_sky(from: PackedByteArray, to: PackedByteArray, first: int, pace: int) -> void:
	_sky = [from, to]
	_sky_at = first - pace
	_sky_pace = pace


func _step_sky() -> void:
	_sky_at += _sky_pace
	var shown: int = clampi(_sky_at / ONE, 0, WHOLE)
	_bottom.put(mixed(_sky[0], _sky[1], shown), SKY_ROW * Gen4Palette.ROW)
	if _sky_pace == ONE:
		_sky_pace = -ONE / 4 if _sky_at > WHOLE * ONE else ONE
	elif shown == (0 if _sky_pace < 0 else WHOLE):
		_sky.clear()


func stop() -> void: ## The player leaves.
	stop_show()
	_sky.clear()
