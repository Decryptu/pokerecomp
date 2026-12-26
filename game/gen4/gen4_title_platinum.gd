class_name Gen4TitlePlatinum
extends Gen4TitleDiamond

## Platinum's title screen: Giratina hovers and moves, the border above has a second, half seen one
## in front, and the logo is smeared as Giratina cries.

const TITLE_BANK: int = 609
const FRONT: Array[int] = [23, 25] ## The second border's tiles and map.
const HALF: int = 10
const SMEAR: int = 26
const TURN: int = 360
const PACE: int = 2 ## Degrees a step.
const LINGER: int = 10
const GIRATINA: Dictionary = {"kind": "cry", "species": 487, "form": 1}

var _hover: int = 0
var _sunk: int = 0 ## How far it has come down, in 4096ths.
var _white: bool = false
var _entrance: Gen4TitleEntrance


func _init(game_data: GameData) -> void:
	super(game_data)
	_show(top, 1, FRONT, 1)
	top.layer(1).add_up(HALF, HALF)


func enter() -> void:
	var row: Dictionary = SCREENS[data.id]
	_entrance = Gen4TitleEntrance.new(self, row["from"], row["to"], _ways())
	_state = State.ENTER
	_held = HOLD


func advance(pad: Gen4Pad) -> void: ## No fade keeps a button from ending the entrance, whose last picture stays until the title is there.
	if _state == State.ENTER and (_chosen(pad) or pad.hit(PokeButton.SELECT)):
		_fade_steps = 0
		_asked = Callable()
		_state = State.SOUND
		return
	super(pad)


func _enter() -> void:
	_bob()
	if _entrance.step():
		_state = State.SOUND


func ask(what: Callable) -> void: ## Of the entrance, for the next step.
	_asked = what


func close() -> void:
	_entrance = null
	super()


func _bank() -> int:
	return TITLE_BANK


func _run() -> void:
	if _entrance != null and not _begun:
		_begin()
		return
	if _entrance != null:
		_entrance.drop_portal()
		_entrance = null
	_bob()
	super()


func _begin() -> void: ## After an entrance: its models are seen for one step more than the rest of it.
	var seen: bool = view.visible
	_entrance.settle()
	view.look(SCREENS[data.id]["from"], SCREENS[data.id]["to"])
	_bob()
	super._run()
	view.visible = seen


func _bob() -> void: ## The angle meant for the sine table is given as degrees, so it bobs unevenly.
	_hover = (_hover + PACE) % TURN
	_sunk -= int(NdsFixed.sine((_hover * 0xFFFF / TURN % TURN) * 0xFFFF / TURN) * 0.3)
	view.bodies[0].at.y = float(_sunk) / NdsFixed.ONE


func _blink(on: bool) -> void:
	if _state == State.RUN:
		super(on)


func _answer() -> void:
	if _action == &"start":
		sounds.append(GIRATINA.duplicate())
		_smear()
	else:
		top.layer(0).visible = false


func _smear() -> void: ## `TitleScreen_ShowBlurEffect`: the logo again, over itself a line higher; it adds up with that alone, hence the black behind.
	var logo: Array = SCREENS[data.id]["logo"]
	var again: Gen4Layer = top.layer(0)
	for window: Node in again.get_children():
		window.queue_free()
	again.palette = _logo_colours
	_draw(again, logo)
	again.add_up(SMEAR, HALF)
	again.visible = true
	var behind := Gen4Layer.new()
	behind.palette = Gen4Palette.new()
	_draw(behind, logo)
	behind.z_index = Gen4Surface.plane(0, 0)
	top.add_child(behind)
	top.layer(1).add_up(SMEAR, HALF)
	top.layer(2).scroll.y = 1


func _leave() -> void:
	if _action == &"restart":
		super()
		return
	if _white:
		return
	_run()
	if _left == LINGER:
		_asked = fade.bind(0, WHITE)
	elif _left > LINGER and not fading() and not playing(&"cry"):
		_white = true
		sounds.append({"kind": "stop_music"})
		for surface: Gen4Surface in [top, bottom]:
			surface.clear()
			surface.colours.set_colour(0, Color.BLACK)
		_asked = wipe.bind(false, 0, 6, 1, true, finish.bind({"action": _action}))
