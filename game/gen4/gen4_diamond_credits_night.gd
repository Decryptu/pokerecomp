class_name Gen4DiamondCreditsNight
extends Gen4DiamondCreditsRide

## The ride by night, which Diamond and Pearl's credits end on (`ov84_021D9CD4`): stars fall, the lights of a town come up,
## and once the last name is gone the end is written on the sky.

const SKIES: Array[Vector2i] = [Vector2i(22, 26), Vector2i(20, 24), Vector2i(28, 24), Vector2i(32, 30)]
const FADE: int = 32
const BEFORE_STARS: int = 240
const BEFORE_TOWN: int = 151
const BEFORE_LIGHTS: int = 200
const BEFORE_FIN: int = 90
const FIN_LIT: int = 66 ## Steps, of which the first has it written and each of the last 64 a quarter of a sixteenth.
const FIN_STEPS: int = 4
const FIN_STAYS: int = 150
const DARK_FOR: int = 61
const COLOURS: int = Gen4DiamondCreditsPage.COLOURS_BEHIND


class Twinkle extends RefCounted: ## `ov84_021DA5F0`: a row of a screen's colours that others of the file take turns in.
	var palette: Gen4Palette
	var row: int
	var turns: Array[int]
	var every: int
	var _step: int = 0
	var _turn: int = 0


	func _init(colours: Gen4Palette, where: int, rows: Array[int], steps: int) -> void:
		palette = colours
		row = where
		turns = rows
		every = steps


	func step(colours: PackedByteArray) -> void:
		_step += 1
		if _step == every:
			_step = 0
			palette.put(colours, row * Gen4Palette.ROW, Gen4Palette.ROW, turns[_turn] * Gen4Palette.ROW)
			_turn = (_turn + 1) % turns.size()


var _stars: Gen4DiamondCreditsStars
var _twinkles: Array[Twinkle] = []
var _colours: PackedByteArray


func _init(owner: Gen4DiamondCreditsPage) -> void:
	super(owner, Hour.NIGHT)


func _set_out() -> void:
	_lay(NEAR, SKIES[0].x, SKIES[0].y)
	_lay(FAR, SKIES[1].x, SKIES[1].y)
	_stars = Gen4DiamondCreditsStars.new(page)
	_colours = Nds2d.palette(page.files.unpacked(ARCHIVE, COLOURS))
	_twinkles = [Twinkle.new(page.bottom.colours, 10, [5, 4, 3, 4], 4), Twinkle.new(page.top.colours, 12, [0, 1, 2, 1], 6)]


func run() -> bool:
	for twinkle: Twinkle in _twinkles:
		twinkle.step(_colours)
	match _state:
		0:
			_light_up(FADE)
		1:
			if page.darkened():
				_next()
		2:
			if _passed(BEFORE_STARS):
				_next()
		3:
			if _stars.step():
				_seen(NEAR, 0)
				_lay(NEAR, SKIES[2].x, SKIES[2].y)
				_next()
		4:
			if _passed(BEFORE_TOWN):
				_melt(NEAR, FAR)
		5:
			if _melted():
				_lay(FAR, SKIES[3].x, SKIES[3].y)
				_next()
		6:
			if _passed(BEFORE_LIGHTS):
				_melt(FAR, NEAR)
		_:
			return _run_end()
	return false


func _run_end() -> bool:
	match _state:
		7:
			if _melted():
				_next()
		8:
			if page.names_gone():
				_next()
		9:
			if _passed(BEFORE_FIN):
				page.write_fin_over(0)
				page.show_fin(0)
				_next()
		10:
			if _passed(FIN_LIT):
				_next()
			else:
				page.show_fin(maxi(_time - 1, 0) / FIN_STEPS)
		11:
			if _passed(FIN_STAYS):
				_go_dark()
		12:
			if page.darkened():
				_next()
		13:
			return _passed(DARK_FOR)
	return false


func close() -> void:
	_stars.close()
	super()
