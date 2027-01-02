class_name Gen4AudioCries
extends RefCounted

## Pokémon cries: one sequence with the instruments of the species' own bank, and the fifteen ways the games bend it
## (`Sound_PlayPokemonCryEx`). Two of those play the sample backwards on a hardware channel, with no sequence.

enum Way { ## `PokemonCryMod`.
	NORMAL, HALF, FIELD_EVENT, MID_MOVE, HYPER_VOICE_1, FAINT, HYPER_VOICE_2, HOWL_1, HOWL_2, UPROAR_1, UPROAR_2, PINCH, PINCH_HALF, CHORUS, POKEDEX,
}

const SEQUENCE: int = 1 ## `SEQ_PV001`.
const LAST_SPECIES: int = 493
const FIRST_SPECIES: int = 1
const SHAYMIN: int = 492
const SKY_SHAYMIN: int = 494 ## A bank past the species, from Platinum on.
const FADE: int = 10 ## The last frames of a cry cut short.
const QUIETER: int = 30
const ARCHIVE_VOLUME: int = -1 ## The sequence's own, 120, as `Sound_PlayPokemonCry` leaves it.
const SLOTS: int = 2
const BACKWARDS_RATE: float = 13379.0
const WAVE_CHANNELS: Array[int] = [14, 15] ## Of a wave with no sequence.
const TAUGHT: Array[int] = [Way.NORMAL, Way.HALF, Way.FAINT, Way.PINCH, Way.PINCH_HALF] ## `Sound_CanPlayChatotCry`
const TAUGHT_VARIANCE: float = 0.25 ## Over its own speed, at most.
const WAYS: Dictionary = { ## Frames before the cut, pitch in 64ths of a semitone, and the second voice's; or the speed of a backwards one.
	Way.HALF: {"frames": 20},
	Way.FIELD_EVENT: {"pitch": 64, "second": 20},
	Way.MID_MOVE: {"frames": 30, "pitch": 192, "second": 16},
	Way.HYPER_VOICE_1: {"frames": 15, "speed": 1.046875, "voices": 2},
	Way.FAINT: {"pitch": -224},
	Way.HYPER_VOICE_2: {"pitch": 44, "second": -64},
	Way.HOWL_1: {"frames": 11, "pitch": -128},
	Way.HOWL_2: {"frames": 60, "pitch": 60},
	Way.UPROAR_1: {"frames": 13, "speed": 0.8125, "voices": 1},
	Way.UPROAR_2: {"frames": 100, "pitch": -44},
	Way.PINCH: {"pitch": -96},
	Way.PINCH_HALF: {"frames": 20, "pitch": -96},
	Way.CHORUS: {"second": 20},
}

var two_at_once: bool = false ## `Sound_Set2PokemonCriesAllowed`, for a double battle's openings.

var _engine: WeakRef
var _frames: int = 0
var _taught: NdsSoundWave = null
var _held: int = 0 ## Channels a wave with no sequence plays on.
var _waiting: Array[Dictionary] = [{}, {}]
var _slot: int = 0


func _init(engine: Gen4AudioEngine) -> void:
	_engine = weakref(engine)


func _sound() -> NdsSound:
	return (_engine.get_ref() as Gen4AudioEngine).sound


func teach(samples: PackedByteArray) -> void: ## What the player's Chatot says from now on; nothing, and it has its own cry again.
	_taught = NdsSoundWave.once(samples) if not samples.is_empty() else null


## [param pan] is -128 left to 127 right, [param delay] frames before it starts, which what an [param own] Chatot was taught knows nothing of.
func play(species: int, form: int = 0, way: Way = Way.NORMAL, volume: int = ARCHIVE_VOLUME, pan: int = 0, delay: int = 0, own: bool = true) -> void:
	var bank: int = _bank(species, form)
	if own and species == Gen4ChatotCry.SPECIES and _taught != null and way in TAUGHT:
		stop()
		_play_wave(0, _taught, Gen4ChatotCry.RATE * (1.0 + randf() * TAUGHT_VARIANCE), volume, pan)
	elif delay > 0:
		_waiting[_slot] = {"delay": delay, "bank": bank, "way": way, "volume": volume, "pan": pan}
		_slot = (_slot + int(two_at_once)) % SLOTS
	else:
		_play(bank, way, volume, pan)


func _bank(species: int, form: int) -> int:
	if species == SKY_SHAYMIN or species == SHAYMIN and form == 1:
		return SKY_SHAYMIN if (_engine.get_ref() as Gen4AudioEngine).family != &"diamond" else SHAYMIN
	return species if species >= FIRST_SPECIES and species <= LAST_SPECIES else FIRST_SPECIES


func _play(bank: int, way: Way, volume: int, pan: int) -> void:
	stop_waves()
	var bent: Dictionary = WAYS.get(way, {})
	if bent.has("speed"):
		_play_backwards(bank, volume, pan, bent)
	else:
		_play_sequences(bank, way, volume, pan, bent)
	if bent.has("frames"):
		_frames = bent["frames"]


func _play_sequences(bank: int, way: Way, volume: int, pan: int, bent: Dictionary) -> void:
	if not two_at_once:
		stop()
	match way:
		Way.POKEDEX:
			_start(Gen4AudioEngine.Handle.CRY, bank, 0, 0, ARCHIVE_VOLUME)
		Way.CHORUS:
			_start(Gen4AudioEngine.Handle.CRY, bank, 0, 0, NdsSoundPlayer.FULL)
			_start(Gen4AudioEngine.Handle.ECHO, bank, pan, bent["second"], ARCHIVE_VOLUME)
			_sound().move_volume(Gen4AudioEngine.Handle.ECHO, volume if volume != ARCHIVE_VOLUME else NdsSoundPlayer.FULL, 0)
		_:
			_start(Gen4AudioEngine.Handle.CRY, bank, pan, bent.get("pitch", 0), volume)
			if bent.has("second"):
				_start(Gen4AudioEngine.Handle.ECHO, bank, pan, bent["second"], _quieter(volume))


static func _quieter(volume: int) -> int:
	return maxi((volume if volume != ARCHIVE_VOLUME else NdsSoundPlayer.FULL) - QUIETER, 1)


func _start(handle: int, bank: int, pan: int, pitch: int, volume: int) -> void:
	(_engine.get_ref() as Gen4AudioEngine).start(handle, SEQUENCE, NdsSound.NONE, bank)
	_sound().set_pan(handle, pan)
	_sound().set_pitch(handle, pitch)
	if volume != ARCHIVE_VOLUME:
		_sound().set_own_volume(handle, volume)


func _play_backwards(bank: int, volume: int, pan: int, bent: Dictionary) -> void: ## `Sound_PlayWaveOutReversed`.
	var engine: Gen4AudioEngine = _engine.get_ref()
	var stored: PackedByteArray = engine.sound.archive.wave_bytes(bank)
	if stored.size() <= NdsSoundWave.HEADER:
		return
	stored = stored.slice(NdsSoundWave.HEADER)
	stored.reverse()
	var wave := NdsSoundWave.once(stored)
	for voice: int in int(bent["voices"]):
		_play_wave(voice, wave, BACKWARDS_RATE * float(bent["speed"]), volume if voice == 0 else _quieter(volume), pan)


func _play_wave(voice: int, wave: NdsSoundWave, rate: float, volume: int, pan: int) -> void: ## `Sound_PlayWaveOut`
	_held |= 1 << WAVE_CHANNELS[voice]
	_start_wave(WAVE_CHANNELS[voice], wave, rate, volume, pan)


func _start_wave(channel: int, wave: NdsSoundWave, rate: float, volume: int, pan: int) -> void:
	var driver: NdsSoundDriver = _sound().driver
	driver.lock(1 << channel)
	var level: int = clampi(volume, 0, NdsSoundPlayer.FULL) if volume != ARCHIVE_VOLUME else NdsSoundPlayer.FULL
	var gain: float = (_engine.get_ref() as Gen4AudioEngine).cry_gain()
	driver.mixer.start(channel, wave, level, clampi(NdsSoundMixer.MONO + pan / 2, 0, 127), int(NdsSoundTables.CLOCK / rate), gain)


func stop(frames: int = 0) -> void: ## `Sound_StopPokemonCries`, and those still to come.
	_sound().stop(Gen4AudioEngine.Handle.CRY, frames)
	_sound().stop(Gen4AudioEngine.Handle.ECHO, frames)
	stop_waves()
	_waiting = [{}, {}]
	_frames = 0


func stop_waves() -> void:
	for channel: int in WAVE_CHANNELS:
		if _held >> channel & 1:
			_sound().driver.mixer.stop(channel)
	_sound().driver.unlock(_held)
	_held = 0


func is_playing() -> bool: ## `Sound_IsPokemonCryPlaying`; a cry still waiting does not count.
	if _held != 0:
		return _sound().driver.mixer.is_sounding(WAVE_CHANNELS[0])
	return _sound().count(Gen4AudioEngine.Player.CRY) > 0


func is_waiting() -> bool:
	return _waiting.any(func(cry: Dictionary) -> bool: return not cry.is_empty())


func frame() -> void:
	_step_cut()
	if _held != 0 and not is_playing(): # `Sound_UpdateChatotCry`
		stop_waves()
	for slot: int in SLOTS:
		var cry: Dictionary = _waiting[slot]
		if cry.is_empty():
			continue
		cry["delay"] -= 1
		if cry["delay"] == 0:
			_waiting[slot] = {}
			_play(cry["bank"], cry["way"], cry["volume"], cry["pan"])


func _step_cut() -> void: ## `Sound_Impl_CryDurationTask`.
	if _frames == 0:
		return
	if _frames == FADE:
		_sound().move_volume(Gen4AudioEngine.Handle.CRY, 0, FADE)
		_sound().move_volume(Gen4AudioEngine.Handle.ECHO, 0, FADE)
	_frames -= 1
	if _frames == 0 or not is_playing():
		stop()
