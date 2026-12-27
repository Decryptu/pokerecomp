class_name Gen4PokedexCry
extends Gen4PokedexView

## The page a species is heard on (`crysub.c`): play, play over and over, the switch and the dial that bend the
## cry, and the ball, which bends it while the pen rests there. The upper screen is a [Gen4PokedexMeter].

enum Member { MAIN = 33, SUB = 34, WHEEL = 35, PAGE_MAP = 70, SUB_MAP = 71, WHEEL_MAP = 72, WHEEL_COLOURS = 20 }
enum Shape { TO_PAN, DIAL, PLAY_IN, PLAY_OUT, TO_CHORUS, LOOP_IN, LOOP_OUT }
const DIALS: int = 18
const PICTURE := Vector2i(48, 64)
const SWITCH := Vector2i(64, 67)
const SWITCH_TOUCHED := Vector2i(84, 28)
const SWITCH_FRAMES: int = 8
const SWITCH_WAY: int = 12 ## The pen goes this far before it turns.
const LABEL_Y: int = 84
const DIAL := Vector2i(51, 157)
const DIAL_RADIUS: float = 32.0
const DIAL_ROUND: int = 88
const DIAL_NOTCH: int = 4
const DIAL_STOP: int = 32 ## It cannot be turned past this, either way.
const DIAL_TURN: float = 87.0 ## `CalcRadialAngle`, the length of a whole turn.
const BALL_MOVED := Vector2i(-48, -16)
const BALL_CENTRE := Vector2(179, 115)
const BALL_TURN: int = 16 ## Back by this for a sample of the cry, in 65536ths.
const BALL_HELD := Vector2i(179, 123)
const BALL_RADIUS: float = 72.0
const BALL_ROW: int = 7
const BALL_LOWER: int = 131 ## Under this the pen lowers the cry; above, it bends it by the switch.
const PLAY := Vector2i(180, 131)
const PLAY_SIZE := Vector2i(48, 48)
const LOOP := Vector2i(230, 166)
const LOOP_SIZE := Vector2i(32, 32)
const LAST_FRAME: int = 5
const HELD_FRAME: int = 2
const WAIT: int = 10 ## Between two of the cries of a loop.
const FADE: int = 3
const QUICK: float = 2.0

var _meter: Gen4PokedexMeter
var _heard: bool = false
var _loops: bool = false
var _wait: int = WAIT
var _play: Gen4Sprite
var _loop: Gen4Sprite
var _switch: Gen4Sprite
var _labels: Array[Gen4Window] = []
var _pans: bool = false
var _switch_x: int = -1 ## Where the pen took it, -1 when it does not hold it.
var _dial: Gen4Sprite
var _turned: int = 0 ## Of the dial.
var _dial_held: Vector2i = Gen4Pad.NO_TOUCH
var _angle: int = 0 ## Of the ball.
var _sample: int = 0
var _bends: bool = false ## The pen is on the ball while the cry is heard.
var _low: bool = false
var _pen_down: StringName = &"" ## The button the pen came down on.


func open_top() -> void:
	open_page(top, order.national, Gen4PokedexText.say(data, Gen4PokedexText.Entry.INFO + Gen4PokedexTabs.Tab.CRY))
	top.background(3, Member.MAIN, Member.PAGE_MAP)
	_meter = Gen4PokedexMeter.new(top, order.current())
	picture = top.picture(order.current(), PICTURE, Gen4PokedexArt.shown_as(data, state, order.current()))
	page.sounds.append({"kind": "fade_out_music", "frames": FADE, "volume": 0})


func close() -> void:
	_stop()
	page.sounds.append({"kind": "fade_in_music", "frames": FADE})


func open_bottom() -> void:
	bottom.background(2, Member.SUB, Member.SUB_MAP)
	var wheel: Gen4Layer = bottom.background(3, Member.WHEEL, Member.WHEEL_MAP, 3)
	wheel.scroll = BALL_MOVED
	wheel.shown = Rect2i(-BALL_MOVED, wheel.size * Nds2d.TILE)
	_colour_ball(false)
	_switch = _shape(Shape.TO_CHORUS, SWITCH, SWITCH_FRAMES)
	_dial = _shape(Shape.DIAL, DIAL, 0)
	_play = _shape(Shape.PLAY_OUT, PLAY, LAST_FRAME)
	_loop = _shape(Shape.LOOP_OUT, LOOP, LAST_FRAME)
	_labels.clear()
	for entry: int in [Gen4PokedexText.Entry.CHORUS, Gen4PokedexText.Entry.PAN]:
		var text: String = Gen4PokedexText.say(data, entry)
		var words: Gen4Window = bottom.words(DIALS, 0, Vector2i(8, 2))
		words.position = Vector2(SWITCH.x - bottom.font().text_width(text) / 2, LABEL_Y)
		words.write(bottom.font(), text)
		_labels.append(words)
	_labels[1].visible = false


func _shape(sequence: int, at: Vector2i, frame: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(Gen4PokedexArt.DIALS, DIALS, sequence, at, 31)
	out.speed = QUICK
	out.set_frame(frame)
	return out


func _colour_ball(on: bool) -> void: ## `PokeballPaletteActive`
	bottom.surface.colours.load(bottom.files, Gen4PokedexArt.ARCHIVE, Member.WHEEL_COLOURS, BALL_ROW, 1, 0 if on else 1)


func step(pad: Gen4Pad) -> void:
	if _heard and not page.playing(&"cry") and not _loops:
		_stop()
	var key: bool = tabs.body and tabs.by_keys == 2 and pad.hit(PokeButton.A)
	_step_buttons(pad, key)
	_step_switch(pad)
	_step_dial(pad)
	_step_ball(pad)
	if _loops and _heard and not page.playing(&"cry"):
		_wait -= 1
		if _wait <= 0:
			_wait = WAIT
			_start()
	if tabs.body:
		tabs.point(PLAY, PLAY_SIZE / 2)
	_turn_ball()
	_meter.step(_low)


# Play, and again.


func _start() -> void: ## `PlaySpeciesCry`
	_heard = true
	page.sounds.append({"kind": "cry", "species": order.current(), "form": 0, "delay": 0, "variation": Gen4AudioCries.Way.POKEDEX})
	_meter.begin()


func _stop() -> void:
	if _heard:
		page.sounds.append({"kind": "stop_cry"})
	_heard = false
	_meter.end()


func _step_buttons(pad: Gen4Pad, key: bool) -> void:
	if pad.touch == Gen4Pad.NO_TOUCH:
		_pen_down = &""
	elif pad.touched_in(_around(PLAY, PLAY_SIZE)):
		_pen_down = &"play"
	elif pad.touched_in(_around(LOOP, LOOP_SIZE)):
		_pen_down = &"loop"
	if key or pad.touched_in(_around(PLAY, PLAY_SIZE)):
		if _heard and _loops:
			_stop()
		else:
			_start()
	elif pad.touched_in(_around(LOOP, LOOP_SIZE)):
		_loops = not _loops
		_wait = WAIT
		page.sound(&"SEQ_SE_DP_DECIDE")
	var on_play: bool = key or _pen_down == &"play" and _around(PLAY, PLAY_SIZE).has_point(pad.touch)
	_press(_play, Shape.PLAY_IN, _heard if _loops else on_play, on_play)
	_press(_loop, Shape.LOOP_IN, _loops, _pen_down == &"loop" and _around(LOOP, LOOP_SIZE).has_point(pad.touch))


func _around(at: Vector2i, size: Vector2i) -> Rect2i:
	return Rect2i(at - size / 2, size)


func _press(button: Gen4Sprite, pushed: int, on: bool, held: bool) -> void: ## `UpdateButtonStateGraphic`: the way out starts from where the way in has come to.
	var shape: int = pushed if on else pushed + 1
	if button.sequence != shape:
		var frame: int = button.frame
		button.play(shape)
		button.set_frame(LAST_FRAME - frame)
	button.speed = 0.0 if held and button.frame >= HELD_FRAME else QUICK
	if held and button.frame > HELD_FRAME:
		button.set_frame(HELD_FRAME)


# What bends it.


func _step_switch(pad: Gen4Pad) -> void:
	if pad.touched_in(_around(SWITCH, SWITCH_TOUCHED)):
		_stop()
		_switch_x = pad.touch.x
	elif _switch_x < 0:
		return
	elif not _around(SWITCH, SWITCH_TOUCHED).has_point(pad.touch):
		_switch_x = -1
	elif (pad.touch.x - _switch_x) * (-1 if _pans else 1) >= SWITCH_WAY:
		_switch_x = pad.touch.x
		_pans = not _pans
		page.sound(&"SEQ_SE_DP_KATI")
		var frame: int = _switch.frame
		_switch.play(Shape.TO_PAN if _pans else Shape.TO_CHORUS)
		_switch.set_frame(SWITCH_FRAMES - frame)
		_labels[0].visible = not _pans
		_labels[1].visible = _pans


func _step_dial(pad: Gen4Pad) -> void:
	var on: bool = pad.touch != Gen4Pad.NO_TOUCH and Vector2(pad.touch - DIAL).length() <= DIAL_RADIUS
	if on and pad.touched_in(_around(DIAL, Vector2i(DIAL_RADIUS, DIAL_RADIUS) * 2)):
		_stop()
		_dial_held = pad.touch
	elif _dial_held == Gen4Pad.NO_TOUCH:
		return
	elif not on:
		_dial_held = Gen4Pad.NO_TOUCH
		_turned = _turned / DIAL_NOTCH * DIAL_NOTCH
	else:
		var notch: int = _turned / DIAL_NOTCH
		_turned = dialled(_turned, _along(Vector2(_dial_held - DIAL), Vector2(pad.touch - DIAL)))
		if _turned / DIAL_NOTCH != notch:
			page.sound(&"SEQ_SE_DP_KATI")
		_dial_held = pad.touch
	_dial.rotation = _turned / DIAL_TURN * TAU


static func _along(from: Vector2, to: Vector2) -> int: ## `ApproximateArcLength`, clockwise.
	var length: int = absi(int(Vector2(from.y, from.x).normalized().dot(to - from)))
	return length if from.cross(to) > 0.0 else -length


static func dialled(at: int, by: int) -> int: ## `UpdateDialPosition`
	if by == 0:
		return at
	var out: int = posmod(at + by, DIAL_ROUND)
	if out >= DIAL_STOP and out <= DIAL_ROUND - DIAL_STOP:
		return DIAL_STOP if by > 0 else DIAL_ROUND - DIAL_STOP
	return out


func _turn_ball() -> void: ## `UpdateWheelPosition`
	var now: int = _meter.played(_low)
	if now != 0:
		_angle = _angle - (now - _sample) * BALL_TURN & 0xffff
		bottom.surface.turn(3, _angle / Gen4PokedexList.DEGREE, BALL_CENTRE)
	_sample = now


func _step_ball(pad: Gen4Pad) -> void:
	var on: bool = _heard and _pen_down == &"" and pad.touch != Gen4Pad.NO_TOUCH and Vector2(pad.touch - BALL_HELD).length() <= BALL_RADIUS
	_low = on and pad.touch.y >= BALL_LOWER
	var lit: bool = on and not _low
	if lit != _bends:
		_bends = lit
		_colour_ball(lit)
