class_name Gen4MicTestPage
extends Gen4Page

## HeartGold's microphone test (`overlay_mic_test.c`): a Pokémon that pricks up its ears, and notes when it hears something.

enum State { LISTEN, PRESSED, PUSHED }

const ARCHIVE: StringName = &"a/1/7/6"
const BANK: int = 234
const FADE_OUT: int = 10 ## Of the title's music.
const RATE: float = 8056.0 ## Timer 0x1040 of 33.5 MHz.
const SIZE: int = 256
const SILENCE: int = 128
const LEVELS: Array[int] = [140, 152, 166, 187] ## The loudest each look of the ears still stands for.
const FALLS: int = 2
const RETURN := Rect2i(184, 160, 64, 32)
const EARS_AT: Array[Vector2i] = [Vector2i(64, 96), Vector2i(192, 96)]
const FACE_AT := Vector2i(128, 96)
const BUTTON_AT := Vector2i(216, 176)
const TEXTS: Array[Rect2i] = [Rect2i(1, 1, 9, 3), Rect2i(5, 8, 22, 5), Rect2i(24, 21, 6, 2)]
const NOTES: int = 3
const NOTE_AT := Vector2i(128, 64)
const NOTE_EVERY: int = 10 ## Buffers, while another is in the air.
const NOTE_GONE: int = -16
const ONE: int = 4096
const TURN: int = 6
const PACE: float = Gen4Sprite.SPEED + 1.0 ## The page moves them on besides.
const BEFORE_PUSH: int = 3 ## Steps from the press to the button's motion, and from its end to the fade.

var microphone := NdsMicrophone.new()
var _state: State = State.LISTEN
var _count: int = 0
var _loudness: int = 0
var _new: bool = false
var _next: int = NOTE_EVERY
var _ears: Array[Gen4Sprite] = []
var _face: Gen4Sprite
var _button: Gen4Sprite
var _notes: Array[Note] = []


class Note:
	var sprite: Gen4Sprite
	var at: Vector2i
	var way: Vector2i
	var sway: int
	var phase: int
	var flying: bool = false

	func start() -> void:
		var degrees: int = randi_range(60, 121)
		var pace: int = randi_range(4915, 9012)
		at = NOTE_AT * ONE
		way = Vector2i(pace * _sine(degrees + 90) >> 12, -(pace * _sine(degrees) >> 12))
		sway = randi_range(6, 21)
		phase = 0
		flying = true
		sprite.position = NOTE_AT

	func step() -> void:
		if not sprite.visible:
			sprite.visible = true
			return
		at += way
		phase = (phase + TURN) % 360
		sprite.position = Vector2((at.x >> 12) + (_sine(phase) * sway >> 12), at.y >> 12)
		flying = at.y >> 12 >= NOTE_GONE
		sprite.visible = flying

	static func _sine(degrees: int) -> int:
		return roundi(sin(deg_to_rad(degrees)) * ONE)


func _init(game_data: GameData) -> void:
	super(game_data)
	for index: int in 2:
		var screen: Gen4Surface = [top, bottom][index]
		screen.colours.load(files, ARCHIVE, index, 0, 1)
		screen.layer(1).load_tiles(files, ARCHIVE, 2 + index * 2)
		screen.layer(1).load_map(files, ARCHIVE, 3 + index * 2)
	var texts: PackedStringArray = data.gen4_text(BANK)
	for index: int in TEXTS.size():
		var last: bool = index == 2
		var window: Gen4Window = (top if index == 0 else bottom).window(0, TEXTS[index], 0)
		window.colours(14 if last else 15, 15 if last else 2, 0)
		window.write(Gen4Font.of(data, Gen4Font.BUTTONS if last else Gen4Font.SYSTEM), texts[index])
	for index: int in 2:
		_ears.append(_sprite(top, 6, 0, EARS_AT[index], index))
	_ears[0].flip_x = true
	_face = _sprite(top, 10, 1, FACE_AT, 2)
	_button = _sprite(bottom, 18, 0, BUTTON_AT, 0, 1)
	for index: int in NOTES:
		var note := Note.new()
		note.sprite = _sprite(top, 14, 2, NOTE_AT, 3 + index)
		note.sprite.visible = false
		_notes.append(note)
	sounds.append({"kind": "fade_out_music", "frames": FADE_OUT})
	fade(DARK, 0, 6, 1, _listen)


func _sprite(screen: Gen4Surface, first: int, row: int, at: Vector2i, order: int, priority: int = 0) -> Gen4Sprite: ## Four members from [param first] on: colours, tiles, cells and motions.
	screen.sprite_colours.load(files, ARCHIVE, first, row, 1)
	var out: Gen4Sprite = screen.sprite(Gen4Cells.open(files, ARCHIVE, first + 1, first + 2, first + 3), 0, at, priority, order)
	out.row = row
	out.speed = PACE
	return out


func _listen() -> void:
	microphone.filled.connect(_hear)
	microphone.listen(RATE, SIZE, true)


func close() -> void:
	microphone.close()
	super()


func step(pad: Gen4Pad) -> void:
	for note: Note in _notes:
		if note.flying:
			note.step()
	for screen: Gen4Surface in [top, bottom]:
		screen.step_sprites()
	if fading():
		return
	match _state:
		State.LISTEN:
			if pad.hit(PokeButton.B) or pad.touched_in(RETURN):
				sound(&"SEQ_SE_DP_SELECT")
				microphone.close()
				_state = State.PRESSED
		State.PRESSED:
			_count += 1
			if _count == BEFORE_PUSH:
				_button.play(1)
				_state = State.PUSHED
				_count = 0
		State.PUSHED:
			_count += int(_button.finished())
			if _count == BEFORE_PUSH:
				leave()


func _hear() -> void: ## `MicTest_MicrophoneCallback`
	var heard: int = loudness(microphone.heard)
	_new = _new or _loudness < heard
	var level: int = LEVELS.filter(func(most: int) -> bool: return maxi(heard, _loudness) > most).size()
	_loudness = heard if _loudness < heard else _loudness - FALLS
	for ear: Gen4Sprite in _ears:
		ear.play(level, true)
	if level == 0:
		_face.play(0, true)
		return
	if _new:
		_face.play(1, true)
		_new = false
	var alone: bool = not _notes.any(func(note: Note) -> bool: return note.flying)
	_next -= int(not alone)
	if alone or _next == 0:
		_throw()
	if _next == 0:
		_next = NOTE_EVERY


func _throw() -> void:
	for note: Note in _notes:
		if not note.flying:
			note.start()
			return


static func loudness(samples: PackedByteArray) -> int: ## The mean distance from silence of all but the last, over [constant SILENCE].
	var sum: int = 0
	for index: int in samples.size() - 1:
		sum += SILENCE + absi(samples.decode_s8(index))
	return sum / (samples.size() - 1)
