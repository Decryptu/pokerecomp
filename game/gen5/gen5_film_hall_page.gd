class_name Gen5FilmHallPage
extends Gen5StoryPage

## The set of a film of Pokéstar Studios, that the camera wanders over, above its audience (`pokestar_briefing.c`). [member result] says
## whether the player has `left`, and which `seats` are taken.

const ART: StringName = &"pkwd_count"
const SETS: Array[int] = [
	141, 205, 313, 273, 189, 293, 314, 161, 189, 161, 122, 189, 207, 189, 207, 273, 181, 191, 163, 142, 141,
	253, 237, 239, 293, 294, 313, 189, 295, 223, 257, 276, 273, 273, 274, 255, 296, 296, 125, 161, 141,
] ## A film's model in `batt_obj`,
const MOTIONS: Array[int] = [
	5, 4, 3, 5, 4, 5, 3, 5, 4, 5, 5, 4, 4, 4, 4, 5, 2, 4, 5, 5, 5, 5, 4, 4, 5, 5, 3, 4, 5, 4, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5,
] ## and how much further its motion is.
const WANDERS: int = 35
const HALF_VIEW: float = 13.0
const DEPTHS := Vector2(1.0, 512.0) ## The nearest and the farthest seen.
const BACKMOST: int = 3
const BARS: Array[Rect2i] = [Rect2i(0, 0, 256, 16), Rect2i(0, 176, 256, 16), Rect2i(255, 16, 1, 160)] ## Left black.
const SLOWNESS: int = 2
const FIRST_WAIT: int = 90
const WHOLE: int = 16
const HALF: int = 8

var audience: Gen5Audience
var _film: int
var _view: Gen5View
var _may_leave: bool
var _runs: bool = false


func _init(game_data: GameData, film: int, people: int, seats: int, may_leave: bool) -> void:
	super(game_data)
	_film = film
	_may_leave = may_leave
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.set_colour(0, Color.BLACK)
	top.backdrop = false
	blacken(top, BARS)
	_view = Gen5View.over(top, BACKMOST, HALF_VIEW)
	_view.camera.set_clip(DEPTHS)
	_view.add(files, &"batt_obj", SETS[film], [SETS[film] + MOTIONS[film]])
	_view.follow(files.member(ART, WANDERS))
	audience = Gen5Audience.new(self, people, seats, FIRST_WAIT)


static func blacken(screen: Gen4Surface, bars: Array[Rect2i]) -> void: ## Over all that is on it.
	for bar: Rect2i in bars:
		var black := ColorRect.new()
		black.color = Color.BLACK
		black.position = bar.position
		black.size = bar.size
		black.z_index = Gen4Surface.plane(0, 0)
		screen.add_child(black)


func step(now: Gen4Pad) -> void:
	super(now)
	_view.step()
	for index: int in FRAMES:
		audience.tick()
	if _runs and _may_leave and now.hit(PokeButton.B):
		_end(true)


func _tell() -> void:
	shade(DARK, 0, SLOWNESS)
	await shaded()
	_runs = true
	await _go_on()
	_end(false)


func _go_on() -> void:
	pass


func _end(left: bool) -> void:
	if not _runs:
		return
	_runs = false
	shade(0, DARK, SLOWNESS)
	await shaded()
	finish({"left": left, "seats": audience.seats})
