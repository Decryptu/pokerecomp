class_name Gen5AudioCries
extends Gen4AudioCries

## Unova's cries: one wave each and no sequence, with a chorus on a second channel; up to three are heard at once.

const VOLUMES: StringName = &"cry_volume"
const SEVERAL: int = 3
const PAIRS: Array[Array] = [[15, 14], [13, 12], [11, 10]] ## Channels, the cry's then the chorus's.
const LAST_KNOWN: int = 649
const AS_RECORDED: float = 32768.0
const STRANGERS: Dictionary = { ## Forms whose cry is none of their species' own: species, then form and wave.
	&"black": {492: {1: 650}},
	&"black2": {492: {1: 685}, 646: {1: 686, 2: 687}, 641: {1: 688}, 642: {1: 689}, 645: {1: 690}},
}
const TAUGHT_VOLUME: int = 120
const TAUGHT_FASTER: int = 0x2000 ## At most.
const SLOWER: Dictionary = {Way.FAINT: -0x1800, Way.PINCH: -0xA00, Way.PINCH_HALF: -0xA00}

var _files: Gen4Files
var _heard: Array[int] = [0, 0, 0] ## The channels that each of the three plays on, as a mask.
var _next: int = 0
var _put_off: Array[Array] = [] ## `[frames, what to do]`.


func _init(engine: Gen5AudioEngine, files: Gen4Files) -> void:
	super(engine)
	_files = files


func play(species: int, form: int = 0, way: Way = Way.NORMAL, volume: int = ARCHIVE_VOLUME, pan: int = 0, delay: int = 0, own: bool = true) -> void:
	cry(species, form, {"pan": pan, "delay": delay, "chatter": own, "speed": SLOWER.get(way, 0), "volume": volume - 127 if volume != ARCHIVE_VOLUME else 0})


## [param bent] may hold `pan` from -128 to 127, `volume` and `speed` to add, `chorus_volume` and `chorus_speed`, `reverse`, `chatter` for a Chatot
## that says what its trainer taught it, and `delay` in frames.
func cry(species: int, form: int, bent: Dictionary) -> void:
	if int(bent.get("delay", 0)) > 0:
		var later: Dictionary = bent.duplicate()
		later.erase("delay")
		_put_off.append([int(bent["delay"]), cry.bind(species, form, later)])
		return
	var number: int = species if species >= FIRST_SPECIES and species <= LAST_KNOWN else FIRST_SPECIES
	var volume: int = volume_of(_files, number)
	var speed: float = 1.0 + int(bent.get("speed", 0)) / AS_RECORDED
	if number == Gen4ChatotCry.SPECIES and _taught != null and bent.get("chatter", false):
		_sing(_taught, Gen4ChatotCry.RATE, speed + randi_range(0, TAUGHT_FASTER - 1) / AS_RECORDED, TAUGHT_VOLUME, bent)
		return
	var stored: PackedByteArray = _sound().archive.wave_bytes(wave_of((_engine.get_ref() as Gen4AudioEngine).family, number, form))
	if stored.size() <= NdsSoundWave.HEADER:
		return
	var samples: PackedByteArray = stored.slice(NdsSoundWave.HEADER)
	if bent.get("reverse", false):
		samples.reverse()
	_sing(NdsSoundWave.once(samples), NdsSoundTables.CLOCK / float(stored.decode_u16(4)), speed, volume, bent)


static func volume_of(files: Gen4Files, species: int) -> int:
	return files.member(VOLUMES, species).decode_u16(2) if files.count(VOLUMES) > species else NdsSoundPlayer.FULL


static func wave_of(family: StringName, species: int, form: int) -> int:
	var strangers: Dictionary = STRANGERS[family]
	return (strangers.get(species, {}) as Dictionary).get(form, species)


func _sing(wave: NdsSoundWave, rate: float, speed: float, volume: int, bent: Dictionary) -> void:
	var slot: int = _next
	_next = (_next + 1) % (SEVERAL if two_at_once else 1)
	_hush(slot)
	var louder: int = clampi(volume + int(bent.get("volume", 0)), 0, NdsSoundPlayer.FULL)
	var pan: int = bent.get("pan", 0)
	_play_on(slot, 0, wave, rate * speed, louder, pan)
	if int(bent.get("chorus_volume", 0)) != 0 or int(bent.get("chorus_speed", 0)) != 0:
		var other: int = clampi(louder + int(bent.get("chorus_volume", 0)), 0, NdsSoundPlayer.FULL)
		_play_on(slot, 1, wave, rate * (speed + int(bent.get("chorus_speed", 0)) / AS_RECORDED), other, pan)


func _play_on(slot: int, voice: int, wave: NdsSoundWave, rate: float, volume: int, pan: int) -> void:
	var channel: int = PAIRS[slot][voice]
	_heard[slot] |= 1 << channel
	_start_wave(channel, wave, maxf(rate, 1.0), volume, pan)


func _hush(slot: int) -> void:
	for channel: int in PAIRS[slot]:
		if _heard[slot] >> channel & 1:
			_sound().driver.mixer.stop(channel)
	_sound().driver.unlock(_heard[slot])
	_heard[slot] = 0


func stop(_frames_down: int = 0) -> void:
	_put_off.clear()
	stop_waves()


func stop_waves() -> void:
	for slot: int in SEVERAL:
		_hush(slot)


func is_playing() -> bool:
	return _heard.any(func(mask: int) -> bool: return mask != 0)


func is_waiting() -> bool:
	return not _put_off.is_empty()


func frame() -> void:
	for slot: int in SEVERAL:
		if _heard[slot] != 0 and not PAIRS[slot].any(func(channel: int) -> bool:
				return _heard[slot] >> channel & 1 and _sound().driver.mixer.is_sounding(channel)):
			_hush(slot)
	for row: Array in _put_off.duplicate():
		row[0] -= 1
		if row[0] <= 0:
			_put_off.erase(row)
			(row[1] as Callable).call()
