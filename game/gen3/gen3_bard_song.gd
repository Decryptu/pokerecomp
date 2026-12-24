class_name Gen3BardSong
extends RefCounted # `Task_BardSong` and `BardSing`: six words sung sound by sound over the field, each letter written as its word is heard.

enum State { START, QUIET, WORD, SPELL, HOLD, REST }
enum Voice { START, TUNE, SING, END, NONE }

const BASES: Dictionary = {&"ruby": 0x41701C, &"sapphire": 0x41707C, &"emerald": 0x5F5494} # Where `bard` starts in each cartridge.
const TABLES: Dictionary = {&"ruby": {"groups": 0x151EC, "lengths": 0xEC, "pitches": 0x60, "first": 249}, # In it; `first` is the first sound's held song.
	&"emerald": {"groups": 0x14CD4, "lengths": 0x14F48, "pitches": 0x14E8C, "first": 560, "species": 0, "moves": 0x4D44}}
const MOVE_GROUPS: Array[int] = [18, 19]
const SOUNDS: int = 6 # A word's most, `struct BardSoundTemplate` each.
const SOUND_BYTES: int = 8
const PITCHES: int = 30 # The first of the five pitch tables long enough.
const HELD: int = 51 # Past the songs: the sound before goes on.
const SILENT: int = 0xFF
const SPACE: int = 0
const FILL_WINDOW: int = 15
const GAP: int = 0x37 # A space inside a word.
const LEFT: Dictionary = {&"ruby": 16, &"emerald": 0}
const VOLUME: int = 0x100
const PITCH: int = 0x200
const PARAGRAPH_REST: int = 8

var _field: Gen3FieldScreen
var _tables: Dictionary
var _bank: PackedByteArray
var _base: int
var _words: Array = []
var _next: int = 0
var _letters := PackedByteArray()
var _at: int = 0
var _state: State = State.START
var _beat: int = 0
var _delay: int = 0
var _pace: int = 1 # Frames to a letter.
var _voice: Voice = Voice.NONE
var _sounds: Array = [] # The word's: song, length and pitch.
var _sound: int = 0
var _timer: int = 0
var _volume: int = 0
var _pitch: int = 0
var _bend: int = 0
var _song: int = 0


func _init(field: Gen3FieldScreen, words: Array, chat: Gen3EasyChat) -> void:
	_field = field
	_words = words
	_tables = TABLES[chat.engine]
	_bank = field.data.gen3_assets(&"field").bytes("bard")
	_base = int(BASES[field.data.id]) | 0x08000000
	var shown := PackedByteArray()
	for index: int in words.size():
		var word: PackedByteArray = Gen3Text.encode(chat.text(int(words[index])))
		for code: int in word.slice(0, word.find(Gen3Text.EOS)):
			shown.append(code)
			_letters.append(GAP if code == SPACE else code)
		var after: Array = [[SPACE], [Gen3Text.NEWLINE], [Gen3Text.EXT_CTRL_CODE, FILL_WINDOW]][index % 3] if index < words.size() - 1 else [Gen3Text.EOS]
		shown.append_array(after)
		_letters.append_array(after)
	field.message.hold(shown, LEFT[chat.engine])


func step(requests: Array) -> bool:
	if _state in [State.SPELL, State.HOLD]:
		_sing(requests)
	match _state:
		State.START:
			requests.append({"kind": "fadeoutbgm", "operands": [1]})
			_state = State.QUIET
		State.QUIET:
			if not _field.hears(&"music"):
				_state = State.WORD
		State.WORD: _begin_word()
		State.SPELL: return _spell(requests)
		State.HOLD:
			_delay -= 1
			if _delay == 0:
				_state = State.SPELL
		State.REST:
			if _delay == 0:
				_state = State.SPELL
			_delay = maxi(_delay - 1, 0)
	return false


func _begin_word() -> void:
	_sounds = sounds_of(int(_words[_next]))
	_next += 1
	_sound = 0
	_bend = 0
	_voice = Voice.START if not _sounds.is_empty() else Voice.NONE
	var letters: int = 0
	while _letters[_at + letters] not in [SPACE, Gen3Text.NEWLINE, Gen3Text.EXT_CTRL_CODE, Gen3Text.EOS]:
		letters += 1
	var length: int = 0
	for row: Array in _sounds:
		length += int(row[1])
	_pace = maxi(length / maxi(letters, 1), 1)
	_beat = 0
	_state = State.SPELL if _delay == 0 else State.REST


func sounds_of(word: int) -> Array: # `GetWordSoundTemplates` and `CalcWordSounds`.
	var group: int = word >> Gen3EasyChat.INDEX_BITS
	if word == Gen3EasyChat.NO_WORD or group >= Gen3EasyChat.GROUPS:
		return []
	var from: int = _bank.decode_u32(int(_tables["groups"]) + group * 4)
	from = from - _base if from != 0 else int(_tables["moves" if group in MOVE_GROUPS else "species"])
	from += (word & Gen3EasyChat.INDEX_MASK) * SOUNDS * SOUND_BYTES
	var pitches: int = _bank.decode_u32(int(_tables["pitches"]) + (PITCHES + (word & 3) + ((word >> 3) & 1)) * 4) - _base
	var out: Array = []
	for index: int in SOUNDS:
		var at: int = from + index * SOUND_BYTES
		if _bank[at] == SILENT:
			break
		out.append([_bank[at], _bank.decode_s8(at + 1) + _bank.decode_s32(int(_tables["lengths"]) + _bank[at] * 4), _bank.decode_s16(pitches + index * 2), _bank.decode_s16(at + 4)])
	return out


func _spell(requests: Array) -> bool:
	match _letters[_at]:
		Gen3Text.EOS:
			requests.append({"kind": "song_over", "speed": 6})
			_field.host.resume()
			return true
		SPACE:
			_field.message.letter()
			_go_on(1, 0)
		Gen3Text.NEWLINE: _go_on(1, 0)
		Gen3Text.EXT_CTRL_CODE: _go_on(2, PARAGRAPH_REST)
		GAP:
			_field.message.letter()
			_at += 1
		_:
			if _beat == 0:
				_field.message.letter()
			_beat += 1
			if _beat == 3:
				_at += 1
				_beat = 0
				_delay = _pace
				_state = State.HOLD
	return false


func _go_on(letters: int, delay: int) -> void:
	_at += letters
	_delay = delay
	_state = State.WORD


func _sing(requests: Array) -> void:
	match _voice:
		Voice.START:
			_timer = int(_sounds[_sound][1]) - 1
			if int(_sounds[_sound][0]) < HELD:
				_song = int(_tables["first"]) + int(_sounds[_sound][0]) / 3 * 3
				requests.append({"kind": "sound", "id": _song})
			_voice = Voice.TUNE
		Voice.TUNE:
			if int(_sounds[_sound][0]) < HELD:
				_volume = VOLUME + int(_sounds[_sound][3]) * 16
				_pitch = PITCH + int(_sounds[_sound][2])
				_tune(requests)
			_voice = Voice.SING
		Voice.SING:
			_volume -= 2 if _bend > 10 else 0
			_pitch += 64 if _bend & 1 else -64
			_bend += 1
			_tune(requests)
			_timer -= 1
			if _timer <= 0:
				_sound += 1
				_voice = Voice.START if _sound < _sounds.size() else Voice.END
				_timer = 2
		Voice.END:
			_timer -= 1
			if _timer == 0:
				requests.append({"kind": "stop", "id": _song})
				_voice = Voice.NONE


func _tune(requests: Array) -> void:
	requests.append_array([{"kind": "sound_volume", "volume": _volume}, {"kind": "pitch", "pitch": _pitch}])
