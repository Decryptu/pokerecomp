class_name Gen4ContestDanceStage
extends RefCounted
## What the dance round's upper screen shows (`ov17_0224A0FC`): the four contestants, the song's measure with what has been danced
## in it, and the lights.

const Rating := Gen4ContestDance.Rating
const Way := Gen4ContestDance.Way
const TIMELINE: int = 3 ## Backgrounds.
const WORDS: int = 1
const TILES: int = 13
const COLOURS: int = 32
const TEXT_COLOURS := Vector2i(36, 13) ## The file, and the row here.
const FRAME_ROW: int = 14
const TIMELINE_ROW: int = 19
const FULL: int = 8 ## So many tiles further on, a tile of the timeline is all lit.
const LIT_ROWS: Array[Vector2i] = [Vector2i(0, 2), Vector2i(5, 8)] ## The first and how many: those that a step colours.
const LEADERS_ROW: int = 4 ## They flash when the player's turn to dance comes.
const OTHERS_ROW: int = 3
const FLASH: int = 10
const WHOLE: int = 16
const DIM: int = 6
const MARKS: Dictionary = {Way.UP: [60, 7], Way.FRONT: [58, 2], Way.LEFT: [59, 2], Way.RIGHT: [61, 6]} ## Tiles and row of colours.
const MARK_CELLS := Vector2i(62, 63)
const MARK_HEIGHTS: Array[int] = [176, 168, 176, 184] ## By place.
const MARK_RANKS: Array[int] = [45, 48, 47, 46]
const ECHO: int = 10 ## How much farther the leader's steps are shown again where they are to be repeated.
const RATED: Vector3i = Vector3i(55, 56, 57)
const RATED_AT: Array[Vector2i] = [Vector2i(128, 88), Vector2i(48, 32), Vector2i(128, 32), Vector2i(208, 32)]
const RATED_RISE := Vector3i(5, 4, 15) ## Steps up, pixels each, and steps it stays.
const RATED_INKS := Vector3i(0xB, 0xC, 0)
const RATED_TEXTS: Array[String] = ["excellent", "good", "miss"]
const ARROW: Vector3i = Vector3i(64, 65, 66)
const BALL: Vector3i = Vector3i(76, 77, 78)
const BALL_FLIGHT := Vector2i(144, 10) ## Where it lands, and how high it goes.
const SHADOW: Vector3i = Vector3i(90, 89, 88)
const HEART: Vector3i = Vector3i(96, 95, 94)
const HEARTS: int = 16
const HEART_STEPS: int = 10
const HEART_FALL: int = 0x200
const CURSOR: Vector3i = Vector3i(99, 98, 97) ## Diamond and Pearl have none.
const CURSOR_Y: int = 176
const SPARKS: int = 3 ## The `particledata` member.
const SPARK_KINDS: Dictionary = {Rating.EXCELLENT: [2, 3], Rating.GOOD: [0, 1]}
const SPARK_AT := Vector2i(-17700, -5248)
const SHOWERS: Array[Array] = [[[5, 6, 7], [-13000, 20500]], [[8, 9, 10, 11, 12], [-17000, 16500]]] ## Kinds, and where from.
const SHOWER_Y: int = -6300
const FINE: float = 4096.0
const LIGHT: int = Gen4DressUpFigure.WHITE
const DARK: int = 0x254A

var page: Gen4ContestPage
var dance: Gen4ContestDance
var top: Gen4Surface
var stage: Gen4Stage
var figures: Array[Gen4ContestDanceFigure] = [] ## By contestant.
var _base: PackedByteArray
var _sprite_base: PackedByteArray
var _tints: PackedByteArray
var _tint: int = 0
var _dark := Vector3i.ZERO ## How dark by now, of sixteen, to where, and how much a step.
var _white: Array[int] = [0, 0] ## How white the backgrounds and the sprites are.
var _flash := Vector2i.ZERO ## Which row, and how white.
var _stale: bool = false
var _night: Polygon2D
var _marks: Dictionary[Vector3i, Gen4Sprite] = {}
var _ball: Gen4Sprite
var _cursor: Gen4Sprite
var _arrow: Gen4Sprite
var _rated: Dictionary = {} ## By place: sprite, label, steps.
var _hearts: Array[Dictionary] = []
var _sparks: NdsParticles
var _entries: Array[int] = [] ## The timeline's own tiles.
var _origin: int = 0 ## Its first tile.
var _texts: Dictionary


func _init(of: Gen4ContestPage, rules: Gen4ContestDance, texts: Dictionary) -> void:
	page = of
	dance = rules
	_texts = texts
	top = page.top
	page.art.colours(top.colours, COLOURS)
	page.art.colours(top.colours, TEXT_COLOURS.x, TEXT_COLOURS.y, 1)
	_tints = Gen4Tables.of(page.files, &"contest_step_tints")
	_open_timeline()
	page.art.sprite_colours(top.sprite_colours, 6, 0, 8)
	stage = Gen4Stage.on(top, 2)
	_sparks = NdsParticles.new(NdsParticleFile.open(page.files.unpacked(&"particledata", SPARKS)))
	stage.add_particles(_sparks, NdsParticleView.deep())
	_open_figures()
	_open_sprites()
	_night = Polygon2D.new()
	_night.polygon = PackedVector2Array([Vector2.ZERO, Vector2(256, 0), Vector2(256, 192), Vector2(0, 192)])
	_night.color = Color(0.0, 0.0, 0.0, DIM / float(WHOLE))
	_night.z_index = Gen4Surface.depth(1, 0) + 1
	top.add_child(_night)
	_base = top.colours.bytes.duplicate()
	_sprite_base = top.sprite_colours.bytes.duplicate()


func _open_timeline() -> void:
	var metre: Vector3i = Gen4ContestDance.METRES[dance.metre]
	var ground: Gen4Layer = top.layer(TIMELINE)
	page.art.tiles(ground, TILES)
	page.art.map(ground, metre.x)
	_origin = (32 - metre.z) / 2
	for tile: int in metre.z:
		_entries.append(ground.entries[TIMELINE_ROW * ground.size.x + _origin + tile])


func _open_figures() -> void:
	for who: int in Gen4SuperContest.ENTRANTS:
		var figure := Gen4ContestDanceFigure.new(stage, page.data, page.contest.photos[who], who, dance.places.find(who))
		figure.shadow = page.art.sprite(top, SHADOW, Vector2i.ZERO, 1, Vector2i(3, 48))
		figure.shadow.visible = false
		figure.show()
		figures.append(figure)


func _open_sprites() -> void:
	_ball = page.art.sprite(top, BALL, Vector2i.ZERO, 5, Vector2i(1, 11))
	_ball.visible = false
	_arrow = page.art.sprite(top, ARROW, Vector2i.ZERO, 1, Vector2i(1, 46))
	_arrow.speed = 1.0
	if page.files.count(Gen4ContestArt.SPRITES) > CURSOR.x:
		_cursor = page.art.sprite(top, CURSOR, Vector2i(-1, CURSOR_Y), 2, Vector2i(3, 14))
		_cursor.visible = false


func step() -> void:
	var player: Gen4ContestDanceFigure = figures[Gen4SuperContest.PLAYER]
	_arrow.position = player.at - Vector2i(0, 40)
	_step_rated()
	_step_hearts()
	_step_light()
	_sparks.step()
	stage.step()
	top.step_sprites()


# --- Light -----------------------------------------------------------------------------------------------------

func rise_curtain() -> void: ## The end of the dark the round begins in.
	_night.visible = false
	for figure: Gen4ContestDanceFigure in figures:
		figure.shadow.visible = true


func dim(on: bool) -> void:
	_dark.y = DIM if on else 0


func dimming() -> bool:
	return _dark.x != _dark.y


func tint(which: int) -> void: ## `ov17_0224C864`: a [enum Gen4ContestDance.Way], or one past them for a step that failed.
	if _tint != which:
		_tint = which
		_stale = true


func flash_row(leads: bool) -> void: ## `ov17_0224C9F0`
	_flash = Vector2i(LEADERS_ROW if leads else OTHERS_ROW, FLASH)
	_stale = true


func shower(perfect: bool) -> void: ## `ov17_0224CB80`
	var from: Array = SHOWERS[int(perfect)]
	for x: int in from[1]:
		for kind: int in from[0]:
			_sparks.emit(kind, Vector3(x, SHOWER_Y, SPARK_AT.y) / FINE)
	_white.fill(WHOLE)
	_stale = true


func _step_light() -> void:
	var before: Array = [_dark.x, _white.duplicate(), _flash]
	if _stale or _flash.y > 0:
		_recolour()
	_dark.x = move_toward(_dark.x, _dark.y, 4)
	_white[0] = maxi(_white[0] - 2, 0)
	_white[1] = maxi(_white[1] - 3, 0)
	_flash.y = maxi(_flash.y - 1, 0)
	_stale = before != [_dark.x, _white, _flash]


func _recolour() -> void:
	var palette: Gen4Palette = top.colours
	var row: int = Gen4Palette.ROW
	var tinted: Color = Gen4Palette.colour_of(_tints.decode_u16(_tint * 4))
	for rows: Vector2i in LIT_ROWS:
		palette.blend(rows.x * row, rows.y * row, tinted, _tints.decode_u16(_tint * 4 + 2), _base)
	if _flash.x > 0:
		palette.blend(_flash.x * row, row, Color.WHITE, _flash.y, _base)
	var lit: PackedByteArray = palette.bytes.duplicate()
	for rows: Vector2i in LIT_ROWS:
		if _dark.x > 0:
			palette.blend(rows.x * row, rows.y * row, Color.BLACK, _dark.x, lit)
		elif _white[0] > 0:
			palette.blend(rows.x * row, rows.y * row, Color.WHITE, _white[0], lit)
	top.sprite_colours.blend(0, 14 * row, Color.WHITE, _white[1], _sprite_base)


func light(leader: int, on_leader: bool) -> void: ## `ov17_0224CDC0`
	for who: int in figures.size():
		figures[who].figure.light(LIGHT if (who == leader) == on_leader else DARK)
	page.sound(&"SEQ_SE_DP_CON_019")


func light_all() -> void:
	for figure: Gen4ContestDanceFigure in figures:
		figure.figure.light(LIGHT)


func fade_figure(who: int, share: int, time: int) -> void: ## `ov17_0224CEE4`: by [param share] sixteenths towards the dark.
	for index: int in range(1, time + 1):
		await page.wait()
		figures[who].figure.light(blended(LIGHT, DARK, share * index / time))


static func blended(from: int, to: int, share: int) -> int:
	var out: int = 0
	for shift: int in [0, 5, 10]:
		var own: int = from >> shift & 31
		out |= own + (((to >> shift & 31) - own) * share >> 4) << shift
	return out


# --- The measure -----------------------------------------------------------------------------------------------

func begin_turn() -> void:
	clear_marks()
	_put_ball(0)
	_ball.visible = true
	if _cursor != null:
		_cursor.visible = true
		_cursor.position = Vector2(-1, CURSOR_Y)


func end_turn() -> void:
	clear_marks()
	_fill_timeline(0)
	_ball.visible = false
	if _cursor != null:
		_cursor.visible = false


func show_time(time: int) -> void:
	var far: int = time * _entries.size() * Nds2d.TILE / dance.measure
	_fill_timeline(far)
	_put_ball(far)
	if _cursor != null:
		_cursor.position = Vector2(_origin * Nds2d.TILE + far - 1, CURSOR_Y)


func _put_ball(far: int) -> void: ## `ov17_0224C49C`
	var bounce: int = _entries.size() * Nds2d.TILE * 10000 / (16 if dance.metre == 0 else 8)
	var part: int = 180 * (far * 10000 % bounce) / bounce
	_ball.position = Vector2(_origin * Nds2d.TILE + far, BALL_FLIGHT.x - int(sin(deg_to_rad(part)) * BALL_FLIGHT.y))


func _fill_timeline(far: int) -> void: ## `ov17_0224A214`
	far = mini(far, _entries.size() * Nds2d.TILE)
	for tile: int in _entries.size():
		top.layer(TIMELINE).put_entry(_origin + tile, TIMELINE_ROW, _entries[tile] + clampi(far - tile * Nds2d.TILE, 0, FULL))


func clear_marks() -> void:
	for mark: Gen4Sprite in _marks.values():
		mark.queue_free()
	_marks.clear()


func mark(step: Gen4ContestDance.Step) -> void: ## `ov17_0224B0E8`
	var own: bool = step.who == Gen4SuperContest.PLAYER
	var margin: int = _origin * Nds2d.TILE
	var x: int = _spot(step.beat)
	_put_mark(step.way, Vector2i(x, MARK_HEIGHTS[step.place]), 0 if own else 1, MARK_RANKS[step.place])
	if step.place == 0 and not own:
		var place: int = figures[Gen4SuperContest.PLAYER].place
		_put_mark(step.way, Vector2i(x + 128 - margin, MARK_HEIGHTS[place]), 2, MARK_RANKS[place] + ECHO)


func _spot(half_beat: int) -> int:
	return Gen4Surface.SIZE.x / dance.half_beats() * half_beat + _origin * Nds2d.TILE


func _put_mark(way: Way, at: Vector2i, sequence: int, order: int) -> void:
	var key := Vector3i(at.x, at.y, int(sequence == 2))
	if _marks.has(key):
		return
	var look: Array = MARKS[way]
	_marks[key] = page.art.sprite(top, Vector3i(look[0], MARK_CELLS.x, MARK_CELLS.y), at, look[1], Vector2i(3, order), sequence)
	_marks[key].speed = 1.0


func spark(step: Gen4ContestDance.Step) -> void: ## `ov17_0224CB00`
	var table: PackedByteArray = Gen4Tables.of(page.files, &"contest_sparks" if dance.metre == 0 else &"contest_sparks_in_three")
	if step.beat * 4 + 4 > table.size() or not SPARK_KINDS.has(step.rating):
		return
	for kind: int in SPARK_KINDS[step.rating]:
		_sparks.emit(kind, Vector3(table.decode_s32(step.beat * 4), SPARK_AT.x, SPARK_AT.y) / FINE)


# --- Ratings and hearts ----------------------------------------------------------------------------------------

func rate(step: Gen4ContestDance.Step) -> void: ## `ov17_0224A7E0`
	_drop_rated(step.place)
	var at: Vector2i = RATED_AT[step.place]
	var how: Dictionary = {"inks": RATED_INKS, "row": 1, "priority": 1, "order": 12, "centred": true}
	_rated[step.place] = {
		"sprite": page.art.sprite(top, RATED, at, 3, Vector2i(1, 13), step.rating), "steps": 0, "at": at,
		"label": Gen4ContestLabel.on(top, page.data, _texts[RATED_TEXTS[step.rating]], at, how),
	}


func _drop_rated(place: int) -> void:
	if _rated.has(place):
		_rated[place]["sprite"].queue_free()
		_rated[place]["label"].queue_free()
		_rated.erase(place)


func _step_rated() -> void:
	for place: int in _rated.keys():
		var one: Dictionary = _rated[place]
		one["steps"] += 1
		if one["steps"] > RATED_RISE.x + RATED_RISE.z:
			_drop_rated(place)
		elif one["steps"] <= RATED_RISE.x:
			one["at"] -= Vector2i(0, RATED_RISE.y)
			(one["sprite"] as Gen4Sprite).position = one["at"]
			(one["label"] as Gen4ContestLabel).put(one["at"], true)


func cheer(step: Gen4ContestDance.Step) -> void: ## `ov17_0224AF3C`: more of them the better its score.
	if step.rating == Rating.MISS:
		return
	var random: Gen3Random = page.contest.random
	for index: int in mini(dance.scores[step.who] / 2, HEARTS):
		var heart: Gen4Sprite = page.art.sprite(top, HEART, figures[step.who].at, 3, Vector2i(3, 47), int(step.place > 0))
		var aside: int = random.next() % 0x500
		var speed := Vector2i(-aside if aside & 1 else aside, -(0x400 + random.next() % 0xF00))
		_hearts.append({"sprite": heart, "at": figures[step.who].at * 0x100, "speed": speed, "steps": 0})


func _step_hearts() -> void:
	for one: Dictionary in _hearts.duplicate():
		one["steps"] += 1
		if one["steps"] > HEART_STEPS:
			(one["sprite"] as Gen4Sprite).queue_free()
			_hearts.erase(one)
			continue
		one["at"] += one["speed"]
		one["speed"] += Vector2i(0, HEART_FALL)
		(one["sprite"] as Gen4Sprite).position = one["at"] / 0x100
