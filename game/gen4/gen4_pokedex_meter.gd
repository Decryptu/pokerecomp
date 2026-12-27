class_name Gen4PokedexMeter
extends RefCounted

## A cry as the Pokédex shows it while it is heard (`ov21_021E3FFC.c`): the wave running past under nine
## columns of lamps, which count how quick its last swings were (`Sound_WaveData_AccumulateAmplitudes`).

const COLUMNS: int = 9
const BARS := Vector2i(112, 96) ## The lowest lamp of the first column.
const LAMP := Vector2i(16, -8)
const LAMP_COLOURS: int = 19
enum Shape { PEAK, LAMP }
const PEAK_WAITS: int = 16
const WAVE := Rect2i(0, 119, 256, 64)
const INK: int = 6
const ROW: int = 9
const ACROSS: int = 4 ## Columns drawn on a step.
const EDGE: int = 252 ## Where they come in.
const TICKS: float = 100.0 * 48.0 / 60.0 / 30.0 ## Of the cry's sequence, on a step.
const BEGUN: float = 0.67 ## A sequence ticks as it starts.
const SAMPLES: int = 32 ## A tick.
const SLOW: int = 8 ## The same when the ball lowers the cry.
const LAST_SAMPLES: int = 100
const LOUDEST: int = 9

var _samples := PackedByteArray()
var _length: int = 0
var _ticks: float = -1.0 ## Since the cry began, -1 when none is heard.
var _at: int = 0
var _strip := Image.create_empty(WAVE.size.x, WAVE.size.y, false, Image.FORMAT_R8)
var _height: int = 0 ## Of the last column.
var _window: Gen4Window
var _lamps: Array = []
var _lit: Array = [] ## Steps each lamp still burns.
var _peaks: Array[Gen4Sprite] = []
var _highest: Array[int] = []
var _waits: Array[int] = []


func _init(art: Gen4PokedexArt, species: int) -> void:
	var wave: PackedByteArray = NdsSoundArchive.new(art.files.member).wave_bytes(species)
	if wave.size() > NdsSoundWave.HEADER:
		_length = wave.decode_u32(8)
		_samples = wave.slice(NdsSoundWave.HEADER)
	_window = art.page_text(1, ROW)
	var unlit := PackedInt32Array()
	unlit.resize(COLUMNS)
	for column: int in COLUMNS:
		var lamps: Array[Gen4Sprite] = []
		for up: int in COLUMNS:
			lamps.append(art.sprite(Gen4PokedexArt.BARS, LAMP_COLOURS, Shape.LAMP, BARS + LAMP * Vector2i(column, up), 17))
			lamps[up].visible = false
		_lamps.append(lamps)
		_lit.append(unlit.duplicate())
		_peaks.append(art.sprite(Gen4PokedexArt.BARS, LAMP_COLOURS, Shape.PEAK, BARS + LAMP * Vector2i(column, 0), 17))
		_peaks[column].visible = false
		_highest.append(0)
		_waits.append(0)
	_strip.fill_rect(Rect2i(0, WAVE.size.y / 2, WAVE.size.x, 1), Color8(INK, 0, 0))
	_window.put_image(_strip, WAVE.position)


func begin() -> void:
	_ticks = BEGUN


func end() -> void:
	_ticks = -1.0


func played(low: bool = false) -> int: ## `Sound_GetNumberOfPlayedCrySamples`: how far into the wave the screen is.
	var samples: int = int(maxf(_ticks, 0.0)) * (SLOW if low else SAMPLES)
	return samples if samples < _length else 0


func step(low: bool = false) -> void:
	if _ticks >= 0.0:
		_ticks += TICKS
	var now: int = played(low)
	var counts: PackedInt32Array = swings(_samples, _at) # The wave is a step ahead of the lamps and the ball.
	_run(now)
	for column: int in COLUMNS:
		_light(column, counts[column])
	_at = now


func _run(now: int) -> void: ## `ov21_021E4A28`
	var out: Image = _strip.get_region(Rect2i(0, 0, ACROSS, WAVE.size.y))
	_strip.blit_rect(_strip.get_region(Rect2i(ACROSS, 0, WAVE.size.x - ACROSS, WAVE.size.y)), Rect2i(0, 0, WAVE.size.x - ACROSS, WAVE.size.y), Vector2i.ZERO)
	_strip.blit_rect(out, Rect2i(Vector2i.ZERO, out.get_size()), Vector2i(WAVE.size.x - ACROSS, 0))
	_strip.fill_rect(Rect2i(EDGE, 0, ACROSS, WAVE.size.y), Color8(0, 0, 0))
	for index: int in ACROSS:
		var sample: int = _samples[clampi((now - _at) * index / ACROSS + _at, 0, _samples.size() - 1)] if now != _at else 0
		var height: int = floori((sample - 255 if sample > 127 else sample) * 32 / 127.0)
		var from: int = mini(height, _height)
		_strip.fill_rect(Rect2i(EDGE + index, WAVE.size.y / 2 + from, 1, maxi(height, _height) - from + 1), Color8(INK, 0, 0))
		_height = height
	_window.fill_rect(WAVE, 0)
	_window.put_image(_strip, WAVE.position)


## How many of the last swings took each length of time, the shortest last.
static func swings(samples: PackedByteArray, now: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(COLUMNS)
	if samples.is_empty():
		return out
	var from: int = maxi(now - LAST_SAMPLES, 0)
	var rising: bool = samples[from] < 128
	var length: int = 0
	var slot: int = 0
	for at: int in range(from, mini(now, samples.size()), 2):
		if samples[at] > 128 if rising else samples[at] < 128:
			if length <= COLUMNS:
				slot = maxi(length - 1, 0)
			if length != 0:
				out[COLUMNS - 1 - slot] += 1
			length = 0
			rising = samples[at] < 128
		else:
			length += 1
	return _smoothed(out)


static func _smoothed(counts: PackedInt32Array) -> PackedInt32Array:
	for index: int in counts.size():
		counts[index] = mini(counts[index], LOUDEST)
	for index: int in counts.size() - 1:
		if counts[index] == 0 and counts[index + 1] != 0:
			counts[index] = counts[index + 1] / 2
			break
	return counts


func _light(column: int, count: int) -> void: ## `ov21_021E4B94`: a lamp burns the longer the higher it is, and the mark over them falls after a while.
	var burning: PackedInt32Array = _lit[column]
	var top: int = 0
	for up: int in COLUMNS:
		if up < count:
			burning[up] = 2 * (up + 1)
		burning[up] = maxi(burning[up] - 1, 0)
		_lamps[column][up].visible = burning[up] > 0
		if burning[up] > 0:
			top = up + 1
	_lit[column] = burning
	if _highest[column] <= top:
		_highest[column] = top
		_waits[column] = PEAK_WAITS
	if _highest[column] > 0:
		_waits[column] -= 1
		if _waits[column] < -1:
			_highest[column] -= 1
	_peaks[column].visible = _highest[column] > 0
	_peaks[column].position = BARS + LAMP * Vector2i(column, _highest[column])
