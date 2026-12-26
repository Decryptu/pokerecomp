class_name Gen4ContestActingStage
extends RefCounted
## What the acting round's upper screen shows around whoever performs (`ov17_022413D8`): the judges with their voltage, and by the
## order of the turn a panel for each contestant with its hearts and its place in the next.

enum Look { SMALL, CROWDED, UP, FULL }

const PANELS: int = 2 ## Backgrounds.
const FRAME: int = 1
const HALL: int = 3
const PANEL := Vector2i(10, 6) ## Tiles.
const PANEL_ROWS: Array[int] = [6, 7, 10, 11] ## Of colours, by contestant.
const FLASH: int = 10
const COLOURS: int = 30
const NAMES: Vector2i = Vector2i(9, 6) ## Which colours, and in which row here.
const OWN_INKS := Vector3i(1, 2, 0)
const INKS := Vector3i(5, 6, 0)
const JUDGES: Array[Array] = [[Vector3i(31, 32, 30), 1], [Vector3i(37, 38, 36), 3], [Vector3i(34, 35, 33), 2]] ## Cells and colours.
const JUDGE_ROW: int = 7
const DESK: Vector3i = Vector3i(39, 40, 41)
const DESK_ROWS: Array[int] = [2, 4, 5]
const STAR: Vector3i = Vector3i(14, 13, 12)
const HEAD: Vector3i = Vector3i(20, 19, 18)
const HEART: Vector3i = Vector3i(17, 16, 15)
const LEVEL: Vector3i = Vector3i(26, 25, 24)
const SPARK: Vector3i = Vector3i(29, 28, 27)
const MARK: Vector3i = Vector3i(23, 22, 21)
const HEARTS: int = 6 ## In a row of them; more take the place of the first ones.
const LAYERS_OF_HEARTS: int = 4
const LEVELS: int = 5
const POP: Array[float] = [0.1, 0.3, 1.5] ## How large a heart comes up, by how much more a step, and to what.
const HOPS: Array = [[-0x200, 2], [], [-0x300, 1], [-0x400, 1], [-0x480, 1], [-0x280, 1], [-0x100, 1]] ## Speed in 256ths of a pixel, and how often.
const SHAKE := Vector2i(5, 16) ## Steps, and those of rest after them.
const STAR_SOUNDS: Array[StringName] = [&"SEQ_SE_DP_CON_003", &"SEQ_SE_DP_CON_001", &"SEQ_SE_DP_DECIDE", &"SEQ_SE_DP_DECIDE"]
const APPLAUSE: StringName = &"SEQ_SE_DP_CON_007"
const WAVES: int = 3 ## Of the public.
const WAVE: int = 4
const GLOW: int = 0x237E
const SPIN: int = 0x2000 ## 65536ths of a turn a step.

var page: Gen4ContestPage
var top: Gen4Surface
var art: Gen4ContestArt
var order: Array[int] = [0, 1, 2, 3]
var clapping: int = 0 ## How many bursts of applause go on.
var _hall: Array[PackedInt32Array] = [] ## The public, waving and at rest.
var _base: PackedByteArray
var _judges: Array[Gen4Sprite] = []
var _star: Gen4Sprite
var _hearts: Array = [] ## By contestant, [constant HEARTS] each.
var _levels: Array = []
var _marks: Array = [null, null, null, null] ## By place.
var _names: Array = [] ## By contestant, the Pokémon's and the trainer's.


func _init(of: Gen4ContestPage, places: Array[int]) -> void:
	page = of
	top = of.top
	art = of.art
	order = places
	art.colours(top.colours, COLOURS)
	_open_backs()
	art.sprite_colours(top.sprite_colours, 0, 0, 6)
	art.sprite_colours(top.sprite_colours, NAMES.x, NAMES.y, 1)
	_open_judges()
	for who: int in Gen4SuperContest.ENTRANTS:
		_hearts.append([null, null, null, null, null, null])
		_open_names(who)
	show_order()
	_base = top.colours.bytes.duplicate()


func _open_backs() -> void:
	var hall: Gen4Layer = top.layer(HALL)
	hall.resize(64, 32)
	art.tiles(hall, 1)
	for number: int in [0, 2]:
		art.map(hall, number)
		_hall.append(hall.entries.duplicate())
	var frame: Gen4Layer = top.layer(FRAME)
	frame.resize(64, 32)
	art.tiles(frame, 3)
	art.map(frame, 4)
	var panels: Gen4Layer = top.layer(PANELS)
	panels.resize(64, 64)
	art.tiles(panels, 3)
	art.map(panels, 5)
	_raise_panels(true)


func _open_judges() -> void:
	for judge: int in Gen4ContestActing.JUDGES:
		var at := Vector2i(96 + 32 * judge, 40)
		art.sprite_colours(top.sprite_colours, JUDGES[judge][1], JUDGE_ROW + judge, 1)
		_judges.append(art.sprite(top, JUDGES[judge][0], at, JUDGE_ROW + judge, Vector2i(3, 44)))
		art.sprite(top, DESK, at - Vector2i(0, 8), DESK_ROWS[judge], Vector2i(3, 43))
		_levels.append([null, null, null, null, null])
	art.sprite(top, HEAD, Vector2i(96 + 32 * Gen4SuperContest.HEAD_JUDGE, 56), 0, Vector2i(3, 41))
	_star = art.sprite(top, STAR, Vector2i.ZERO, 0, Vector2i(3, 42))
	_star.visible = false


func _open_names(who: int) -> void:
	var how: Dictionary = {"inks": OWN_INKS if who == Gen4SuperContest.PLAYER else INKS, "row": NAMES.y, "order": 15}
	var both: Array[Gen4ContestLabel] = []
	for text: String in [page.contest.nickname(who), page.contest.entrants[who]["trainer"]]:
		both.append(Gen4ContestLabel.on(top, page.data, text, Vector2i.ZERO, how))
	_names.append(both)


# --- The panels ------------------------------------------------------------------------------------------------

func _raise_panels(on: bool) -> void: ## `ov17_0223BB14`
	top.set_priority(FRAME, int(on))
	top.set_priority(PANELS, int(not on))
	top.layer(PANELS).visible = on


func show_order() -> void: ## `ov17_02242FE8`, `ov17_02241428`
	for place: int in order.size():
		var who: int = order[place]
		top.layer(PANELS).repaint(Rect2i(Vector2i(0, place * PANEL.y), PANEL), PANEL_ROWS[who])
		(_names[who][0] as Gen4ContestLabel).put(Vector2i(1, 12 + place * 48))
		(_names[who][1] as Gen4ContestLabel).put(Vector2i(1, 28 + place * 48))


func renew(places: Array[int]) -> void: ## `ov17_02245DBC`: for the next turn.
	order = places
	for who: int in order.size():
		_keep_hearts(who, 0)
		if _marks[who] != null:
			(_marks[who] as Gen4Sprite).queue_free()
			_marks[who] = null
	show_order()


func fade_panels(on: bool) -> void: ## `ov17_02242720`: what is on the panels goes first and comes last.
	if on:
		_weigh(0)
		_raise_panels(true)
	for part: int in 2:
		var sprites: bool = (part == 0) != on
		if on and sprites:
			_show_parts(true)
		for step: int in range(2, Gen4Layer.WHOLE + 1, 2):
			await page.ticked
			var weight: int = step if on else Gen4Layer.WHOLE - step
			if sprites:
				for one: CanvasItem in _parts():
					one.modulate.a = float(weight) / Gen4Layer.WHOLE
			else:
				_weigh(weight)
		await page.ticked
		if not on and sprites:
			_show_parts(false)
	if not on:
		_raise_panels(false)


func _weigh(sixteenths: int) -> void:
	top.layer(PANELS).modulate.a = float(sixteenths) / Gen4Layer.WHOLE


func _parts() -> Array:
	var out: Array = []
	for row: Array in _hearts + _names + [_marks]:
		out.append_array(row.filter(func(one: Variant) -> bool: return one != null))
	return out


func _show_parts(on: bool) -> void:
	for one: CanvasItem in _parts():
		one.visible = on
		one.modulate.a = 0.0 if on else 1.0


func mark(place: int, rank: int) -> void: ## `ov17_022430AC`: when it performs next turn.
	if _marks[place] == null:
		_marks[place] = art.sprite(top, MARK, Vector2i(64, 42 + 48 * place), 0, Vector2i(0, 14))
	(_marks[place] as Gen4Sprite).play(rank)


# --- Hearts ----------------------------------------------------------------------------------------------------

func hearts(who: int, place: int, points: int) -> void: ## `ov17_02241F34`: so many tenths of [param points].
	var count: int = mini(points / Gen4ContestActing.HEART, HEARTS * LAYERS_OF_HEARTS)
	_keep_hearts(who, count)
	for index: int in range(count - 1, -1, -1):
		var slot: int = index % HEARTS
		var layer: int = index / HEARTS
		var heart: Gen4Sprite = _hearts[who][slot]
		if heart == null:
			heart = art.sprite(top, HEART, Vector2i(5 + slot * 8, 43 + 48 * place), 3, Vector2i(0, 11), layer)
			_hearts[who][slot] = heart
			_pop(heart)
		elif heart.sequence < layer:
			heart.play(layer)
			_pop(heart)
	page.sounds.append({"kind": "sound", "id": &"SEQ_SE_DP_CON_003", "pitch": 64 * (count - 1)})


func _keep_hearts(who: int, count: int) -> void:
	for slot: int in range(count, HEARTS):
		if _hearts[who][slot] != null:
			(_hearts[who][slot] as Gen4Sprite).queue_free()
			_hearts[who][slot] = null


func _pop(heart: Gen4Sprite) -> void: ## `ov17_0224207C`
	heart.visible = false
	await page.ticked
	if not is_instance_valid(heart):
		return
	heart.visible = true
	var size: float = POP[0]
	var by: float = POP[1]
	while is_instance_valid(heart) and (by > 0.0 or size > 1.0):
		size += by
		heart.scale = Vector2(size, size)
		if size >= POP[2]:
			by = -by
		await page.ticked
	if is_instance_valid(heart):
		heart.scale = Vector2.ONE


func gather() -> void: ## `ov17_02245CA4`: the hearts wind into their panels, all at the same time.
	var flashes: Array[Dictionary] = []
	for place: int in order.size():
		var those: Array = (_hearts[order[place]] as Array).filter(func(one: Variant) -> bool: return one != null)
		var flash: Dictionary = {"who": order[place], "hearts": those.size(), "mix": -1}
		flashes.append(flash)
		for index: int in those.size():
			_wind(those[index], index, those[0], place, flash)
	while flashes.any(func(flash: Dictionary) -> bool: return int(flash["hearts"]) > 0 or int(flash["mix"]) >= 0):
		await page.ticked
		for flash: Dictionary in flashes:
			_flash_panel(flash)


func _wind(heart: Gen4Sprite, index: int, first: Gen4Sprite, place: int, flash: Dictionary) -> void: ## `ov17_022434E0`: to where the first one is, then round and round.
	var middle: Vector2i = _middle_of(place)
	var from: Vector2i = Vector2i(first.position) - middle
	var radius: int = int(Vector2(from).length()) << 8
	var angle: int = int(fposmod(rad_to_deg(atan2(from.y, from.x)), 360.0) * 100)
	var x: int = int(heart.position.x) << 8
	var end: int = int(first.position.x) << 8
	var pace: int = (x - end) / (3 * index) if index > 0 else 0
	while true:
		await page.ticked
		x = maxi(x - pace, end)
		heart.position.x = x >> 8
		if x == end:
			break
	while radius > 0x200:
		await page.ticked
		angle = (angle + 0x800) % 36000
		radius = maxi(radius - 0x300, 0)
		heart.position = Vector2(middle) + Vector2(Vector2.from_angle(deg_to_rad(angle / 100)) * (radius >> 8)).floor()
	await page.ticked
	heart.visible = false
	page.sound(&"SEQ_SE_DP_SELECT5")
	flash["hearts"] -= 1
	flash["mix"] = FLASH << 8


func _flash_panel(flash: Dictionary) -> void: ## `ov17_022414C0`: white at each heart that arrives.
	var mix: int = flash["mix"]
	if mix < 0:
		return
	top.colours.blend(PANEL_ROWS[flash["who"]] * Gen4Palette.ROW + 1, 4, Color.WHITE, mix >> 8, _base)
	flash["mix"] = -1 if mix == 0 else maxi(mix - 0x280, 0)


static func _middle_of(place: int) -> Vector2i: ## Of a panel, in pixels.
	return Vector2i(PANEL.x * 4, PANEL.y * 4 + place * PANEL.y * 8)


# --- The judges ------------------------------------------------------------------------------------------------

func clap(volume: int, voltage: int = 0) -> void: ## `ov17_022431E8`: the public waves, and the hall takes the colour of the [param voltage].
	clapping += 1
	page.loud(APPLAUSE, volume)
	var most: int = voltage * Gen4Layer.WHOLE / Gen4ContestActing.FULL
	var mix: int = 0
	for turn: int in WAVES * 2:
		top.layer(HALL).copy_map(_hall[turn % 2], 64, Rect2i(0, 0, 64, 32), Vector2i.ZERO)
		for step: int in WAVE:
			await page.ticked
			if mix < most and step > 0:
				mix = mini(mix + 2, most)
				_glow(mix)
	while mix > 0:
		mix = maxi(mix - 2, 0)
		_glow(mix)
		await page.ticked
	clapping -= 1


func _glow(mix: int) -> void:
	top.colours.blend(1, 2, Gen4Palette.colour_of(GLOW), mix, _base)


func star(judge: int, look: Look) -> void: ## `ov17_02241A8C`: over the judge a move is for.
	_star.position = _star_of(judge)
	_star.play(look)
	_star.visible = true
	page.sound(STAR_SOUNDS[look])


func hide_star() -> void:
	_star.visible = false


func _star_of(judge: int) -> Vector2i:
	return Vector2i(96 + 32 * judge, 20)


func hop(judge: int, way: int) -> void: ## `ov17_02241B3C`
	var sprite: Gen4Sprite = _judges[judge]
	var home: Vector2 = sprite.position
	if (HOPS[way] as Array).is_empty():
		for step: int in SHAKE.x:
			sprite.position.x = home.x + (0.0 if step == SHAKE.x - 1 else 2.0 if step & 1 == 1 else -2.0)
			await page.ticked
		await page.wait(SHAKE.y)
		return
	for time: int in HOPS[way][1]:
		var speed: int = HOPS[way][0]
		var y: int = 0
		while true:
			y += speed
			speed += 0x80
			sprite.position.y = home.y + mini(y, 0) / 256.0
			await page.ticked
			if y >= 0:
				break
	sprite.position = home


func level_of(judge: int) -> int:
	return (_levels[judge] as Array).filter(func(one: Variant) -> bool: return one != null).size()


func settled(judge: int) -> bool: ## `ov17_022424A8`: nothing flies to its voltage any more.
	return (_levels[judge] as Array).all(func(one: Variant) -> bool: return one == null or (one as Gen4Sprite).visible)


func voltage(judge: int, points: int) -> void: ## `ov17_022424D4`: what is new comes flying.
	for index: int in LEVELS:
		var there: bool = _levels[judge][index] != null
		var wanted: bool = index < points / Gen4ContestActing.HEART
		if wanted and not there:
			var sprite: Gen4Sprite = art.sprite(top, LEVEL, Vector2i(88 + 32 * judge + index * 5, 12), 2, Vector2i(3, 13))
			sprite.visible = false
			_levels[judge][index] = sprite
			_fly_in(sprite, _star_of(judge))
		elif there and not wanted:
			(_levels[judge][index] as Gen4Sprite).queue_free()
			_levels[judge][index] = null


func _fly_in(sprite: Gen4Sprite, from: Vector2i) -> void: ## `ov17_022422B8`
	var spark: Gen4Sprite = art.sprite(top, SPARK, from, 0, Vector2i(3, 12))
	var way: Array = [[Vector2i(from), from + Vector2i(32, 72), 10, 4], [from + Vector2i(32, 72), Vector2i(sprite.position), 6, 3]]
	for leg: Array in way:
		for step: int in int(leg[2]) + int(leg[3]):
			spark.position = Vector2(Vector2(leg[0]).lerp(Vector2(leg[1]), minf((step + 1.0) / float(leg[2]), 1.0))).floor()
			spark.tilt += SPIN
			await page.ticked
	spark.queue_free()
	sprite.visible = true
	page.sound(&"SEQ_SE_DP_CON_002")


func blink(judge: int, on: bool) -> void: ## `ov17_022436A4`: its full voltage.
	for one: Variant in _levels[judge]:
		if one != null:
			(one as Gen4Sprite).speed = Gen4Sprite.SPEED if on else 0.0


func fly_out(judge: int, place: int) -> void: ## `ov17_022436D0`: all its voltage goes to a contestant's panel.
	var left: Array[int] = [0]
	for index: int in LEVELS:
		if _levels[judge][index] != null:
			_fly_to(_levels[judge][index], 12 * left[0], _middle_of(place), left)
			left[0] += 1
	await page.until(func() -> bool: return left[0] == 0)


func _fly_to(sprite: Gen4Sprite, delay: int, to: Vector2i, left: Array[int]) -> void: ## `ov17_02243750`: round and down, then straight there.
	await page.wait(delay + 1)
	page.sound(&"SEQ_SE_DP_W234")
	var from: Vector2 = sprite.position + Vector2(0, 6)
	var angle: int = 0
	for step: int in 81:
		await page.ticked
		angle = (angle + 0x800) % 36000
		from.y += 0.5
		var turn: float = deg_to_rad(angle / 100)
		sprite.position = Vector2(from + Vector2(sin(turn) * 12.0, cos(turn) * 6.0)).floor()
	page.sound(&"SEQ_SE_DP_CON_013")
	var steps: int = maxi(absi(int(sprite.position.x) - to.x) / 3, 1)
	var by := Vector2(-3.0, (to.y - sprite.position.y) / steps)
	from = sprite.position
	while from.x > to.x:
		from.x = maxf(from.x + by.x, to.x)
		from.y += by.y
		sprite.position = from.floor()
		await page.ticked
	await page.ticked
	sprite.visible = false
	page.sound(&"SEQ_SE_DP_SELECT5")
	left[0] -= 1
