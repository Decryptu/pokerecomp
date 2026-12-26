class_name Gen4BagDial
extends RefCounted

## The touch screen of Sinnoh's bag: a button for each pocket and, in the middle, the ball that is
## turned by hand to go through a list, a menu or an amount, with a button of its own.

const MEMBERS: Dictionary = { ## Of `bag_gra`; the shockwave is a sprite.
	&"platinum": {"borders": 15, "colours": 16, "border_map": 17, "button_colours": 18, "buttons": 19, "ball": 32, "ball_map": 33, "wave": [36, 35, 34, 37]},
	&"diamond": {"borders": 11, "colours": 12, "border_map": 13, "button_colours": 14, "buttons": 15, "ball": 37, "ball_map": 36, "wave": [30, 29, 28, 31]},
}
const SPOTS: Dictionary = { ## Tiles of the buttons, by how many pockets there are.
	8: [Vector2i(1, 4), Vector2i(2, 10), Vector2i(5, 15), Vector2i(10, 18), Vector2i(17, 18), Vector2i(22, 15), Vector2i(25, 10), Vector2i(26, 4)],
	7: [Vector2i(2, 10), Vector2i(5, 15), Vector2i(10, 18), Vector2i(17, 18), Vector2i(22, 15), Vector2i(25, 10), Vector2i(26, 4)],
	2: [Vector2i(10, 18), Vector2i(17, 18)],
	1: [Vector2i(17, 18)],
}
const BUTTON: int = 5 ## Tiles across.
const BUTTON_COLOURS: int = 2
const DIAL_AT := Vector2i(13, 7)
const DIAL_SIZE: int = 6
const DIAL_FIRST: int = 0x276
const DIAL_COLOURS: int = 3
const SHEET_WIDTH: int = 30
const CENTRE := Vector2i(128, 80)
const RADIUS: int = 80
const HELD: Vector2i = Vector2i(16, 80) ## The ring the pen turns the ball in, and the one it has to start in.
const TOUCHED: Vector2i = Vector2i(26, 64)
const AROUND: int = 502 ## `2 * RADIUS * 3.14`
const LIST_TURN: int = 36 ## Degrees a row of the list is worth, and one of a menu or an amount.
const MENU_TURN: int = 18
const WAVE_GONE: int = 2
const PRESSED: StringName = &"SEQ_SE_DP_BUTTON9"

var surface: Gen4Surface
var page: Gen4Page
var pockets: Array
var degrees: int = 0
var touching: bool = false ## The pen is turning the ball.
var _queued: int = 0
var _rest: int = 0
var _pen := Vector2i.ZERO
var _wave: Gen4Sprite
var _button_step: int = 0 ## `dialButtonAnimStep`
var _button_frame: int = 0


func _init(owner: Gen4Page, shown: Array) -> void:
	page = owner
	surface = owner.bottom
	pockets = shown
	var members: Dictionary = MEMBERS[Gen4Layout.family(page.data.id)]
	var archive: StringName = Gen4BagView.ARCHIVE
	surface.colours.load(page.files, archive, members["colours"])
	surface.colours.load(page.files, archive, members["button_colours"], BUTTON_COLOURS, 2)
	surface.layer(0).load_tiles(page.files, archive, members["buttons"])
	surface.layer(1).load_tiles(page.files, archive, members["borders"])
	surface.layer(1).load_map(page.files, archive, members["border_map"])
	surface.layer(3).load_tiles(page.files, archive, members["ball"])
	surface.layer(3).load_map(page.files, archive, members["ball_map"])
	surface.set_priority(3, 2)
	surface.sprite_colours.load(page.files, archive, members["wave"][3], 0, 1)
	_wave = surface.sprite(Gen4Cells.open(page.files, archive, members["wave"][0], members["wave"][1], members["wave"][2]), 0, CENTRE)
	_wave.speed = 1.0
	_wave.visible = false


func draw(current: int) -> void: ## `DrawTouchScreenButtons`
	for index: int in pockets.size():
		pocket_button(index, 1 if index == current else 0)
	_dial_button(0)


func pocket_button(index: int, picture: int) -> void: ## 0 at rest, 1 for the open pocket, 2 pressed.
	if pockets.size() == 1:
		return
	var type: int = pockets[index]
	var first: int = type / 2 * SHEET_WIDTH * BUTTON + (type & 1) * SHEET_WIDTH / 2 + SHEET_WIDTH + picture * BUTTON
	_put(SPOTS[pockets.size()][index], BUTTON, first, BUTTON_COLOURS)


func _dial_button(picture: int) -> void:
	_put(DIAL_AT, DIAL_SIZE, DIAL_FIRST + DIAL_SIZE * picture, DIAL_COLOURS)


func _put(at: Vector2i, wide: int, first: int, row: int) -> void:
	for y: int in wide:
		for x: int in wide:
			surface.layer(0).put_entry(at.x + x, at.y + y, first + y * SHEET_WIDTH + x | row << 12)


func pocket_at(pen: Vector2i) -> int: ## The pocket whose button is under the pen, or -1.
	if pockets.size() == 1:
		return -1
	for index: int in pockets.size():
		if Rect2i(SPOTS[pockets.size()][index] * Nds2d.TILE, Vector2i.ONE * BUTTON * Nds2d.TILE).has_point(pen) and surface.layer(0).pixel(pen) != 0:
			return index
	return -1


func button_hit(pad: Gen4Pad) -> bool: ## `CheckDialButtonPressed`: the button in the middle, which then sinks.
	if not pad.touched or not Rect2i(DIAL_AT * Nds2d.TILE, Vector2i.ONE * DIAL_SIZE * Nds2d.TILE).has_point(pad.touch) or surface.layer(0).pixel(pad.touch) == 0:
		return false
	_button_step = 1
	return true


func press_pocket(index: int) -> void:
	page.sound(PRESSED)
	pocket_button(index, 2)
	_shock(SPOTS[pockets.size()][index] * Nds2d.TILE + Vector2i.ONE * BUTTON * Nds2d.TILE / 2)


func _shock(at: Vector2i) -> void: ## `BagUI_DrawBtnShockwave`
	_wave.position = at
	_wave.visible = true
	_wave.play(0, true)


func step() -> void: ## What moves by itself.
	_step_button()
	surface.step_sprites()
	if _wave.visible and _wave.frame == WAVE_GONE:
		_wave.visible = false


func _step_button() -> void: ## `StepDialButtonPressedAnim`
	if _button_step == 1:
		_shock(CENTRE)
		page.sound(PRESSED)
		_dial_button(2)
		_button_step = 2
		_button_frame = 0
		return
	if _button_step == 0:
		return
	if _button_frame < 5 - _button_step:
		_button_frame += 1
		return
	_dial_button(3 - _button_step)
	_button_step = (_button_step + 1) % 4
	_button_frame = 0


func turn(by: int) -> void: ## `RotateDial`, in degrees.
	degrees = posmod(degrees + by, 360)
	surface.turn(3, degrees, CENTRE)


## `CalcDialScroll`: follows the pen, [param worth] degrees being one row. Answers 1 for a row up, -1 for a row down and 0
## for none; one of them a step, whatever the pen has gone further staying due.
func scrolled(pad: Gen4Pad, worth: int) -> int:
	if pad.touched and _within(pad.touch, TOUCHED):
		touching = true
		_queued = 0
		_rest = 0
		_pen = pad.touch
	if touching:
		if pad.down and _within(pad.touch, HELD):
			var arc: int = arc_between(CENTRE - _pen, CENTRE - pad.touch)
			turn(floori((arc * 2 * 0xFFFF / AROUND * 256) / 182 / 256.0))
			_queue(arc, AROUND / worth)
			_pen = pad.touch
		else:
			touching = false
			_queued = 0
	var way: int = signi(_queued)
	_queued -= way
	return way


static func _within(pen: Vector2i, ring: Vector2i) -> bool:
	var far: int = (pen - CENTRE).length_squared()
	return far > ring.x * ring.x and far <= ring.y * ring.y


func _queue(arc: int, distance: int) -> void:
	if arc == 0:
		return
	if signi(_queued) == -signi(arc):
		_queued = 0
		_rest = 0
	_queued += (_rest + arc) / distance
	_rest = (_rest + arc) % distance


func stop() -> void: ## What is due is dropped where the end of a list was reached.
	_queued = 0


static func arc_between(from: Vector2i, to: Vector2i) -> int: ## `ApproximateArcLength`, positive clockwise: the pen's way along the tangent, which the source takes at [param from] with its two parts exchanged.
	var way: Vector2i = to - from
	var along: int = absi(floori((from.y * way.x + from.x * way.y) / Vector2(from).length()))
	return along if from.x * to.y - from.y * to.x > 0 else -along
