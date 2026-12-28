class_name Gen5BattleTalk
extends RefCounted

## The message window of a battle (`btlv_scu.c`), whose texts go on by themselves.

enum Fade { HIDDEN, ASKED, SHOWING, SHOWN, HIDING }
const AREA := Rect2i(1, 19, 30, 4)
const FRAME := Vector2i(0x164, 0x165) ## Characters and colours, in the sequels' `batt_obj`.
const INKS := Vector3i(1, 9, 12)
const FADE_TICKS: int = 6
const LIT := Vector2i(31, 7) ## How much of the window is seen and of what is behind it,
const GONE := Vector2i(0, 16) ## and when it is hidden.
const PATIENCE: int = 80
const SOUND: StringName = &"SEQ_SE_MESSAGE"
const BARS: Array[Rect2i] = [Rect2i(0, 0, 256, 8), Rect2i(0, 158, 256, 34), Rect2i(255, 8, 1, 150)] ## What a finished film leaves black,
const LOWER: int = 8 ## with its words there.

var window: Gen5Window
var speed: int = 1 ## The option's.
var _page: Gen4Page
var _font: Gen4Font
var _printer: Gen5Printer
var _fade: Fade = Fade.HIDDEN
var _faded: int = 0
var _left: int = 0
var _hides: bool = false
var _bare: bool
var _paper: int = INKS.z


func _init(page: Gen4Page, bare: bool = false) -> void: ## [param bare]: for a finished film.
	_page = page
	_bare = bare
	_font = Gen5Font.of(page.data)
	window = Gen5Window.open(page.top, page.data, 1, AREA)
	var sequel: bool = Gen5Layout.family(page.data.id) == Gen5Layout.SECOND
	var files: Gen4Files = page.data.gen4_files()
	window.palette.load(files, &"batt_obj", Gen5Arena.member(sequel, FRAME.y), 0, 1)
	if bare:
		_paper = 0
		_lay_bars()
	else:
		window.surround(Nds2d.characters(files.unpacked(&"batt_obj", Gen5Arena.member(sequel, FRAME.x)))["pixels"], window.palette, Gen5Window.ring_tile)
		window.glow(GONE)
	window.colours(INKS.x, INKS.y, _paper)
	window.fill(_paper)
	window.visible = bare


func _lay_bars() -> void:
	window.position.y += LOWER
	_page.top.set_priority(1, 0)
	for bar: Rect2i in BARS:
		var black := ColorRect.new()
		black.color = Color.BLACK
		black.position = bar.position
		black.size = bar.size
		black.z_index = Gen4Surface.plane(0, 0)
		_page.top.add_child(black)


func say(text: String, wait: int = PATIENCE) -> void: ## [param wait] ticks at its end.
	_appear(true)
	_printer = Gen5Printer.new(window, _font, text)
	_printer.speed = speed
	_printer.patience = PATIENCE
	_left = wait


func show(text: String) -> void: ## All of it at once.
	window.fill(_paper)
	_printer = null
	_left = 0
	Gen5Printer.new(window, _font, text).finish()
	_appear(false)


func _appear(empty: bool) -> void:
	_hides = false
	if empty:
		window.fill(_paper)
	if _fade in [Fade.HIDDEN, Fade.HIDING]:
		_fade = Fade.ASKED
		_faded = 0


func hide() -> void:
	_printer = null
	_hides = true


func clear_if_hidden() -> void:
	if _fade == Fade.HIDDEN:
		window.fill(_paper)


func busy() -> bool:
	return _printer != null or _hides or _fade not in [Fade.HIDDEN, Fade.SHOWN]


func printing() -> bool:
	return _printer != null and not _printer.done


func tick(pad: Gen4Pad) -> void: ## A sixtieth of a second.
	if _hides and _fade in [Fade.SHOWN, Fade.SHOWING]:
		_fade = Fade.HIDING
		_faded = FADE_TICKS
	elif _fade == Fade.ASKED:
		_fade = Fade.SHOWING
	elif _fade == Fade.SHOWING or _fade == Fade.HIDING:
		_step_fade()
	elif _hides:
		_hides = false
		window.fill(_paper)
	elif _printer != null:
		_print(pad)


func _step_fade() -> void:
	var showing: bool = _fade == Fade.SHOWING
	var end: int = FADE_TICKS if showing else 0
	if _faded == end:
		_fade = Fade.SHOWN if showing else Fade.HIDDEN
	else:
		_faded += 1 if showing else -1
	if _bare:
		return
	window.glow(GONE + Vector2i(LIT.x - GONE.x, 0) * _faded / FADE_TICKS - Vector2i(0, (GONE.y - LIT.y) * _faded / FADE_TICKS))
	window.visible = _fade != Fade.HIDDEN


func _print(pad: Gen4Pad) -> void:
	if not _printer.done:
		_printer.step(pad)
		if _printer.pressed:
			_page.sound(SOUND)
	elif _left > 0 and not (pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched):
		_left -= 1
	else:
		_printer = null
