class_name Gen3PhoneCall
extends RefCounted # match_call.c's window over the field, for a trainer who rings on the road and for a script's `pokenavcall`.

enum State { GONE, LOADING, DRAWING, READYING, ENTERING, RINGING, SPEAKING, LEAVING, CLOSING, ENDING }

const SE_CALL: int = 263
const SE_HANG_UP: int = 264
const WINDOW := Rect2i(1, 15, 28, 4) # In cells.
const OUTSIDE := Rect2i(0, 112, 240, 48) # With its frame.
const TEXT_AT := Vector2i(32, 1)
const INK: Array[int] = [10, 14, 8] # Text, shadow and paper in the icon's palette.
const ICON_CELLS: int = 4
const POSES: int = 8
const POSE_FRAMES: int = 9
const HIDDEN: int = 32 # How far down it starts: the frame's top already shows.
const SPEED: int = 6
const DOTS: String = "………………<PROMPT_CLEAR>"

var state: State = State.GONE
var said: String = "" # The last call's words.
var _data: GameData
var _assets: Gen3Assets
var _words: Callable
var _after: Callable
var _scripted: bool = false
var _offset: int = 0
var _turns: int = 0
var _speed: int = 0
var _printer: Gen3Printer
var _pictures: Dictionary = {}


func _init(data: GameData) -> void:
	_data = data


func ring(words: Callable, after: Callable, speed: int, scripted: bool = false) -> Dictionary: # `StartMatchCall`, whose sound it returns. [param words] is asked for the text once the dots are answered, [param after] follows the end and [param speed] is a TEXT SPEED.
	_words = words
	_after = after
	_speed = Gen3Printer.SPEEDS[&"emerald"][clampi(speed, 0, 2)]
	_scripted = scripted
	_offset = HIDDEN
	_turns = 0
	state = State.LOADING
	return {"kind": "sound", "id": SE_CALL}


func frame(held: Array[int], pressed: Array[int], sounding: bool) -> Array[Dictionary]: # `ExecuteMatchCall`; the sounds it makes. [param sounding] holds the end of the call back.
	var out: Array[Dictionary] = []
	match state:
		State.LOADING: state = State.DRAWING
		State.DRAWING: state = State.READYING
		State.READYING:
			_make_printer()
			_printer.start(DOTS, _speed)
			state = State.ENTERING
		State.ENTERING:
			_offset = maxi(_offset - SPEED, 0)
			if _offset == 0:
				state = State.RINGING
		State.RINGING:
			if _spoken(held, pressed, out):
				said = _words.call()
				_printer.start(said, _speed)
				state = State.SPEAKING
		State.SPEAKING:
			if _spoken(held, pressed, out) and not sounding and _answers(pressed):
				_printer.clear()
				out.append({"kind": "sound", "id": SE_HANG_UP})
				state = State.LEAVING
		State.LEAVING:
			_offset += SPEED
			if _offset >= HIDDEN:
				state = State.CLOSING
		State.CLOSING:
			if not sounding:
				_end(State.ENDING if _scripted else State.GONE)
		State.ENDING: _end(State.GONE)
	_turns += int(is_shown())
	return out


func is_shown() -> bool:
	return state >= State.READYING and state <= State.LEAVING


func _end(next: State) -> void: # A script hears of it a frame later: `Task_HidePokenavMessageWhenDone`.
	state = next
	if state == State.GONE:
		var after: Callable = _after
		_after = Callable()
		_words = Callable()
		after.call()


static func _answers(pressed: Array[int]) -> bool:
	return PokeButton.A in pressed or PokeButton.B in pressed


func _spoken(held: Array[int], pressed: Array[int], out: Array[Dictionary]) -> bool: # `RunMatchCallTextPrinter`: only A hurries the letters.
	var answered: bool = _answers(pressed) and (_printer.waiting() or PokeButton.A in held)
	if _printer.frame(PokeButton.A in held or PokeButton.B in held, answered):
		out.append({"kind": "sound", "name": "select"})
	return _printer.done()


func _make_printer() -> void:
	var palette: PackedInt32Array = Gen3Canvas.colors(_art().bytes("ring_palette"), true)
	_printer = Gen3Printer.new(Gen3Font.new(_data.gen3_assets(&"ui"), &"emerald"), WINDOW.size * 8, palette, INK, {"top": TEXT_AT, "arrow": Gen3Printer.arrow_frames(_data, &"emerald", palette)})


func _art() -> Gen3Assets:
	if _assets == null:
		_assets = _data.gen3_assets(&"match_call")
	return _assets


func draw(image: Image) -> void:
	if not is_shown():
		return
	var shown: Image = _window(_turns / POSE_FRAMES % POSES)
	image.blend_rect(shown, Rect2i(Vector2i.ZERO, OUTSIDE.size), OUTSIDE.position + Vector2i(0, _offset))
	if _printer != null:
		var beside := Rect2i(TEXT_AT.x, 0, WINDOW.size.x * 8 - TEXT_AT.x, WINDOW.size.y * 8)
		image.blend_rect(_printer.image, beside, WINDOW.position * 8 + Vector2i(TEXT_AT.x, _offset))


func _window(pose: int) -> Image: # The icon's cells take the place of the window's, and are clear where it is.
	if not _pictures.has(pose):
		var colors: PackedInt32Array = Gen3Canvas.colors(_art().bytes("ring_palette"))
		var icon: Image = Gen3Canvas.tiles(_art().bytes("ring_tiles"), colors, ICON_CELLS, pose * ICON_CELLS * ICON_CELLS, ICON_CELLS * ICON_CELLS)
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, OUTSIDE.size)
		var inside := Rect2i(Vector2i.ONE, WINDOW.size)
		Gen3MatchCallArt.draw_call_frame(canvas, _art(), inside, Gen3Canvas.colors(_art().bytes("ring_palette"), true)[INK[2]])
		canvas.image.blit_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), inside.position * 8)
		_pictures[pose] = canvas.image
	return _pictures[pose]
