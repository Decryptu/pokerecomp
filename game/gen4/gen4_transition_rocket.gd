class_name Gen4TransitionRocket
extends Gen4TransitionEffect

## Team Rocket's executives and Giovanni (`ov117_0225F524`): the team's sign opens over the field,
## and one of them slides in on it and out again with what is left of the screen.

const FIRST: int = 40 ## Petrel; Proton, Archer, Ariana and Giovanni follow.
const LAST: int = 44
const PORTRAITS: int = 222 ## Palette, tiles, cells and animations.
const PORTRAIT_FILES: int = 4
const LINES_FILES: Array[int] = [215, 216, 217] ## Palette, tiles and map.
const SIGN_FILES: Array[int] = [215, 216, 218]
const BAND_FILES: Array[int] = [215, 216, 221]
const HEIGHT: int = 128
const FROM: int = 320
const NAME_AT := Vector2i(8, 160) ## From where the portrait is across.
const HURRY: int = 24 ## What the lines run in a frame.
const GREY := Color(5.0 / 31.0, 5.0 / 31.0, 5.0 / 31.0)

var _who: Gen4Sprite
var _name: Gen4Window


func play(kind: int) -> void:
	leaves = WHITE
	leaves_below = WHITE
	var files: int = PORTRAITS + (kind - FIRST) * PORTRAIT_FILES
	_who = sprite([files + 1, files + 2, files + 3], files, Vector2(FROM, HEIGHT))
	_name = label(foe()["name"], Vector2(NAME_AT), Vector2i(16, 2))
	var sign_of: Gen4Layer = backdrop(SIGN_FILES, Gen4Surface.plane(2, 0))
	var band: Gen4Layer = backdrop(BAND_FILES, Gen4Surface.plane(1, 0))
	flash(WHITE)
	await _open_sign(sign_of)
	await wait(13)
	await _slide_in(band)
	top.brightness = WHITE
	veil(GREY)
	for frame: int in 8: # `StartBrightnessTransition`, which has its turn at the frame's end.
		await settled
		top.brightness -= 2
	await ticked
	await wait(16)
	sign_of.visible = false
	await _slide_out()
	page.bottom.brightness = WHITE # The screen is turned off.
	await wipe_away(0, 4, true)
	await ticked


func _open_sign(sign_of: Gen4Layer) -> void: ## From the middle line, while lines rush past.
	var rush: Gen4Layer = backdrop(LINES_FILES, Gen4Surface.plane(3, 1))
	rush.modulate.a = 12.0 / 16.0
	for frame: int in 12:
		await ticked
		rush.visible = true
		rush.scroll.x += HURRY
	var open: Gen4Tween = Gen4Tween.curved(0.0, LINES / 2.0, 4.0, 4)
	await follow([open], func() -> void:
		rush.scroll.x += HURRY
		var half: int = open.value >> NdsFixed.SHIFT
		sign_of.shown = Rect2i(0, LINES / 2 - half, EDGE, half * 2)
		sign_of.visible = true)
	sign_of.shown = Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)
	rush.visible = false


func _slide_in(band: Gen4Layer) -> void:
	var middle: int = Gen4Surface.SIZE.x / 2 * NdsFixed.ONE
	var x: int = FROM * NdsFixed.ONE
	var solid: int = 0
	var there: bool = false
	while not there:
		await ticked
		there = solid == 16
		solid = mini(solid + 4, 16)
		see_through(_who, solid)
		band.modulate.a = solid / 16.0
		x += (middle - x) * 2 / 3
		if x >> NdsFixed.SHIFT <= 130:
			x = middle
		else:
			there = false
		_place(x >> NdsFixed.SHIFT)
		_who.visible = true
		band.visible = true
		_name.visible = solid > 4


func _slide_out() -> void:
	var out: Gen4Tween = Gen4Tween.curved(Gen4Surface.SIZE.x / 2.0, -96.0, 2.0, 8)
	while not out.done:
		await ticked
		_place(out.value >> NdsFixed.SHIFT)
		out.step()


func _place(x: int) -> void:
	_who.position.x = x
	_name.position.x = x + NAME_AT.x
	_name.visible = x + NAME_AT.x > 0 and _name.visible
