class_name Gen5BadgeCasePage
extends Gen5BadgePage
## The badge case of Black and White: a ring of leaders to turn, and badges to polish.

enum { RING = 1, CASE, GRID }
const EMBLEM_SHARE := Vector2i(7, 16) ## Sixteenths of its colours and of those behind.
const RINGS: Dictionary[StringName, int] = {&"black": 50, &"white": 49} ## Members, each with its motion two further.
const LAST_LEADERS: Dictionary[StringName, int] = {&"black": 7, &"white": 8}
const HALF_VIEW: float = 20.0
const EYE := Vector3(0, 5734, 22487) / 4096.0
const TARGET := Vector3(0, 0, -6103) / 4096.0
const RING_AT := Vector3(0, 1.671, -2.08)
const RING_TILT: float = 16.4
const RING_SIZE: float = 1.34
const TURN: float = 256.0
const EACH: float = TURN / COUNT
const TO_BADGE: float = 40000 / 4096.0 ## Frames of its motion at each vertical blank, until the leader is nearer than that.
const TO_REST: float = 1.0
const REST: float = 2.0
const BY_DOT: float = 0.25
const RING_AREA := Rect2i(40, 32, 176, 55)
const PORTRAITS: Array[Rect2i] = [ ## Where the pen finds each of them, the nearest first and then to the left.
	Rect2i(96, 32, 64, 55), Rect2i(40, 22, 48, 50), Rect2i(32, 16, 48, 8), Rect2i(80, 2, 24, 22), Rect2i(112, 2, 32, 30), Rect2i(152, 2, 24, 22),
	Rect2i(176, 14, 48, 10), Rect2i(168, 24, 48, 48),
]
const NEAREST_FIRST: Array[int] = [0, 1, 7, 2, 6, 3, 5, 4]
const WINDOW := Rect2i(2, 10, 28, 12)
const INKS := Vector2i(1, 2)
const PAPER: int = 15
const LINE: int = 16
const CARD_X: int = 8
const DULL: int = 4 ## The colours of badges that nobody polishes; the brighter ones are before.
const LEVEL: int = 96 ## Polish from one to the next: dull, plain, bright, then one, two and three sparks.
const MOST: int = 575
const NEW: int = 240
const DULLS: int = 2 ## An hour.
const RUB: int = 5 ## Dots that the pen goes in a step for it to polish, once or, if more, twice.
const SPARKS: Array[Vector3i] = [Vector3i(16, 112, 9), Vector3i(32, 136, 10), Vector3i(24, 152, 8)]

var _view: Gen5View
var _ring: Gen4ModelBody
var _turned: float = 0.0 ## Frames of the ring's motion.
var _goal: int = -1 ## The leader that comes to the front, -1 for whoever is next.
var _spins: bool = false
var _held_at: int = -1
var _held_from: float = 0.0
var _rubbed := Gen4Pad.NO_TOUCH
var _polish: Array[int] = []
var _levels: Array[int] = []
var _sparks: Array[Gen4Sprite] = []
var _window: Gen5Window


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.load(files, ARCHIVE, 1, 0, 1)
		screen.layer(GRID).load_tiles(files, ARCHIVE, 25)
		screen.layer(GRID).load_map(files, ARCHIVE, 34)
	top.layer(CASE).load_tiles(files, ARCHIVE, 26)
	top.layer(CASE).load_map(files, ARCHIVE, 35)
	top.layer(CASE).mix(EMBLEM_SHARE.x, EMBLEM_SHARE.y)
	bottom.layer(CASE).load_tiles(files, ARCHIVE, 25)
	bottom.layer(CASE).load_map(files, ARCHIVE, 33)
	_open_ring()
	bottom.sprite_colours.load(files, ARCHIVE, DULL)
	var icons: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 27, 45, 47)
	_open_buttons(icons, CARD_X)
	_load_polish()
	for number: int in COUNT:
		var corner := Vector2i(number * WIDE, 0)
		bottom.sprite(icons, number, BADGE_SPOT + corner, CASE).visible = _owns(number)
		_levels.append(0)
		for spark: Vector3i in SPARKS:
			_sparks.append(bottom.sprite(icons, spark.z, Vector2i(spark.x, spark.y) + corner, RING))
			_sparks[-1].speed = Gen4Sprite.SPEED
			_sparks[-1].visible = false
		_show_polish(number)
	fade(DARK, 0, FADE)


func _open_ring() -> void:
	var member: int = RINGS[data.id]
	_view = Gen5View.over(bottom, RING, HALF_VIEW)
	_view.light(Gen5View.CROSSED)
	_view.still = true
	_view.look(EYE, TARGET)
	_ring = _view.add(files, ARCHIVE, member, [member + 2], RING_AT)
	_ring.place.rotation.x = deg_to_rad(RING_TILT)
	_ring.place.scale = Vector3.ONE * RING_SIZE


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	for screen: Gen4Surface in [top, bottom]:
		screen.layer(GRID).scroll = Vector2i.ONE * -(_blanks / 2)
	for blank: int in 2:
		_spin()
	_ring.frame = int(_turned)
	_view.step()


func _spin() -> void: ## The leaders always come to the front from the right.
	if not _spins:
		return
	var pace: float = TO_REST if _goal < 0 else TO_BADGE
	var near: float = REST if _goal < 0 else TO_BADGE
	var goal: float = roundf(_turned / EACH) * EACH if _goal < 0 else _goal * EACH
	if absf(goal - _turned) < near:
		_turned = fposmod(goal, TURN)
		_spins = false
	else:
		_turned = fposmod(_turned + pace, TURN)


func _hear() -> StringName:
	var to: StringName = _hear_bar()
	if to != &"" or _bar.pushing():
		_keep_polish()
		return to
	_drag_ring()
	_rub()
	if pad.touched_in(BADGES_AT):
		var badge: int = pad.touch.x / WIDE
		if _owns(badge):
			_chime(badge)
			_say(_card.badge(badge))
			_goal = badge
			_spins = true
	elif pad.touched_in(Rect2i(0, 0, Gen4Surface.SIZE.x, BADGES_AT.position.y)) and not _spins:
		_touch_leader()
	return &""


func _touch_leader() -> void:
	for place: int in NEAREST_FIRST:
		if PORTRAITS[place].has_point(pad.touch):
			var number: int = (roundi(_turned / EACH) + place) % COUNT
			var texts: Array[String] = _card.leader(LAST_LEADERS[data.id] if number == COUNT - 1 else number)
			texts[1] += "\n"
			if not _owns(number):
				texts.pop_back()
			sound(&"SEQ_SE_SW_CARD_22")
			_say(texts)
			return


func _say(texts: Array[String]) -> void:
	if _window == null:
		_window = Gen5Window.open(top, data, 0, WINDOW)
		_window.dress_up(data, Gen5Window.Edge.SYSTEM)
		_window.colours(INKS.x, INKS.y, PAPER)
	_window.fill(PAPER)
	_window.write(_font, "\n".join(texts))


func _drag_ring() -> void:
	if pad.touch == Gen4Pad.NO_TOUCH:
		if _held_at >= 0:
			_held_at = -1
			_goal = -1
			_spins = true
	elif pad.touched_in(RING_AREA):
		_spins = false
		_held_at = pad.touch.x
		_held_from = _turned
	elif _held_at >= 0:
		_turned = fposmod(_held_from + (pad.touch.x - _held_at) * BY_DOT, TURN)


# --- The badges' polish ------------------------------------------------------------------------------------------

func _load_polish() -> void: ## They are as they were left, less what the hours since took.
	var now: int = int(Time.get_unix_time_from_system())
	var hours: int = maxi((now - int(_card.kept.get("polished", now))) / 3600, 0)
	var kept: Array = _card.kept.get("polish", [])
	for number: int in COUNT:
		_polish.append(maxi(int(kept[number]) - hours * DULLS, 0) if number < kept.size() and kept[number] != null else NEW)


func _keep_polish() -> void:
	_card.kept["polished"] = int(Time.get_unix_time_from_system())
	_card.kept["polish"] = range(COUNT).map(func(number: int) -> Variant: return _polish[number] if _owns(number) else null)


func _show_polish(number: int) -> void:
	var level: int = _polish[number] / LEVEL
	bottom.sprite_colours.load(files, ARCHIVE, DULL - mini(level, 2), number, 1, number)
	for spark: int in SPARKS.size():
		_sparks[number * SPARKS.size() + spark].visible = _owns(number) and level >= 3 + spark
	_levels[number] = level


func _rub() -> void:
	var from: Vector2i = _rubbed
	_rubbed = pad.touch if BADGES_AT.has_point(pad.touch) else Gen4Pad.NO_TOUCH
	if from == Gen4Pad.NO_TOUCH or _rubbed == Gen4Pad.NO_TOUCH or not _owns(_rubbed.x / WIDE):
		return
	var number: int = _rubbed.x / WIDE
	var more: int = clampi(int(Vector2(_rubbed - from).length()) - RUB + 1, 0, 2)
	if _polish[number] < MOST:
		_polish[number] = mini(_polish[number] + more, MOST)
		if _polish[number] / LEVEL != _levels[number]:
			_show_polish(number)
