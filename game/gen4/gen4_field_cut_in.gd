class_name Gen4FieldCutIn
extends RefCounted

## The banner of a hidden move (`hm_cut_in.c`): a window opens across the map on streaks of wind and the player, the
## Pokémon slides through it, and it closes again. For Fly the bird has left its ball by then ([Gen4FieldTravelFly]).

const ARCHIVE := &"field_cutin"
const MEMBERS: Dictionary = { ## Ground: tiles, map, colours. Then the first members of the bird, the streaks and the players, and the sprites' colours.
	&"platinum": {"ground": [0, 1, 2], "bird": 7, "streaks": 10, "players": 13, "colours": [3, 4]},
	RomRegistry.HEARTGOLD: {"ground": [0, 1, 2], "bird": 11, "streaks": 14, "players": 17, "colours": [6, 7, 8]},
	RomRegistry.SOULSILVER: {"ground": [3, 4, 5], "bird": 11, "streaks": 14, "players": 17, "colours": [6, 7, 8]},
}
const PLAYER_AT := Vector2(128.0, 96.0)
const AFOOT := Vector2(128.0, 84.0) ## Where the map shows the player.
const CALLS: int = 20 ## Frames until the bird comes back.
const RIGHT: float = 255.0 ## The window's own edge, which leaves the last column out.
const SHUT := Vector2(95.0, 97.0)
const OPEN := Vector2(56.0, 136.0)
const NEARLY_SHUT := Vector2(88.0, 104.0) ## Where Sinnoh's banner is cut off.
const STREAKS: Array[Array] = [ ## `sWindParticleAnimConfigs`: x, y, speed, whether it is a near one.
	[15, 63, 16, false], [76, 67, 16, false], [128, 61, 24, true], [240, 69, 16, false], [40, 78, 24, true], [72, 91, 16, false], [208, 86, 24, true],
	[56, 116, 16, false], [95, 109, 24, true], [159, 100, 16, false], [24, 126, 24, true], [140, 125, 24, true], [221, 124, 24, true],
]
const STREAK_LAP: float = 512.0
const PLAYER_ORDER: int = 3 ## Of `SpriteList`: 131, among 128 to 133.
const MON_ORDER: int = 1
const FAR_ORDER: int = 5
const BIRD_ORDER: int = -1

enum Pose { HIDDEN_BALL = 1, FROM_AFAR = 2, CARRIED = 3, SET_DOWN = 4, PICKED_UP = 5, THROW = 6 }

var player: Gen4Sprite
var carried: bool = false ## By the bird: the player shows outside the window too.
var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _ground: Gen4Layer
var _mon: Gen4Sprite
var _streaks: Array[Gen4Sprite] = []
var _left: float = RIGHT - 1.0
var _across := SHUT ## The window's upper and lower edge.


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows
	_page = shows.page


static func members(data: GameData) -> Dictionary:
	return MEMBERS.get(data.id, MEMBERS[&"platinum"])


static func sprite(page: Gen4FieldPage, first: int, colours: int, order: int) -> Gen4Sprite: ## With characters, cells and animations from member [param first] on.
	var out: Gen4Sprite = page.top.sprite(Gen4Cells.open(page.files, ARCHIVE, first, first + 1, first + 2), 0, Vector2i.ZERO, 0, order)
	out.palette = Gen4Palette.new()
	out.palette.load(page.files, ARCHIVE, colours)
	return out


static func player_sprite(page: Gen4FieldPage, who: int) -> Gen4Sprite: ## [param who]: a boy, a girl, or HeartGold's third.
	var own: Dictionary = members(page.data)
	var out: Gen4Sprite = sprite(page, own["players"] + who * 3, own["colours"][who], PLAYER_ORDER)
	out.play(Pose.THROW)
	out.position = PLAYER_AT
	return out


func show(mon: Dictionary) -> void:
	await _open(mon)
	await _pass(mon)
	var grow: float = 1.0
	var end: Vector2 = SHUT if _page.field.is_heartgold() else NEARLY_SHUT
	while _across != end:
		_narrow(grow, end)
		grow = minf(grow + 4.0, 32.0)
		await _tick()
	_close()


func fly(mon: Dictionary) -> void: ## `SysTask_CutInFly`: ends on a white screen.
	await _open(mon)
	await _pass(mon)
	_mon.hide()
	await _shows.wait(3)
	var flight := Gen4FieldTravelFly.new(_shows)
	flight.release_bird()
	_shows.body().hidden = true
	while flight.stage != Gen4FieldTravelFly.Stage.GONE:
		await _tick()
		flight.step()
	player.play(Pose.HIDDEN_BALL)
	await _tick()
	carried = true
	flight.fetch(player)
	while flight.stage != Gen4FieldTravelFly.Stage.TAKEN:
		await _tick()
		flight.step()
	_page.sound(&"SEQ_SE_DP_FW019")
	var grow: float = 0.5
	while flight.stage != Gen4FieldTravelFly.Stage.GONE or _across != SHUT:
		_narrow(grow, SHUT)
		grow = minf(grow + 0.5, 16.0)
		if _across == SHUT:
			_ground.hide()
		await _tick()
		flight.step()
	_page.fade(0, Gen4Page.WHITE, Gen4FieldShows.FADE_STEPS)
	flight.close()
	await _shows.wait_fade()
	_close()


func fly_with(mate: Gen4Object) -> void: ## `ov02_022499B8`: the Pokémon behind the player is the bird, and no banner comes.
	player = player_sprite(_page, _page.state.gender)
	player.play(Pose.HIDDEN_BALL)
	player.position = AFOOT
	player.hide()
	mate.hidden = true
	await _shows.ball.take_off(mate)
	await _shows.wait(CALLS)
	var flight := Gen4FieldTravelFly.new(_shows)
	flight.fetch(player)
	while flight.stage != Gen4FieldTravelFly.Stage.TAKEN:
		await _shows.ticked
		flight.step()
	_page.sound(&"SEQ_SE_DP_FW019")
	while flight.stage != Gen4FieldTravelFly.Stage.GONE:
		await _shows.ticked
		flight.step()
	_page.fade(0, Gen4Page.WHITE, Gen4FieldShows.FADE_STEPS)
	flight.close()
	await _shows.wait_fade()
	player.queue_free()


func _open(mon: Dictionary) -> void:
	_make(mon)
	await _tick()
	while _left > 0.0:
		_left = maxf(_left - 64.0, 0.0)
		await _tick()
	var grow: float = 2.0
	while _across != OPEN:
		_across = Vector2(maxf(_across.x - grow, OPEN.x), minf(_across.y + grow, OPEN.y))
		grow = minf(grow + 2.0, 32.0)
		await _tick()
	player.speed = 1.0
	for left: int in 15:
		await _tick()


func _pass(mon: Dictionary) -> void: ## In at a run, slower to the middle, and out.
	while _mon.position.x > 160.0:
		_mon.position.x -= 64.0
		if _mon.position.x > 160.0:
			await _tick()
	_mon.position.x = 192.0
	await _tick()
	var slide: float = -32.0
	while slide < -1.0:
		_mon.position.x += slide
		await _tick()
		slide /= 2.0
	_page.sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon["form"])})
	_mon.position.x = PLAYER_AT.x
	for left: int in 9:
		await _tick()
	slide = -1.0
	while _mon.position.x > -40.0:
		slide = maxf(slide * 2.0, -64.0)
		_mon.position.x += slide
		await _tick()


func _narrow(by: float, end: Vector2) -> void:
	_across = Vector2(minf(_across.x + by, end.x), maxf(_across.y - by, end.y))


func _make(mon: Dictionary) -> void:
	var own: Dictionary = members(_page.data)
	_ground = Gen4Layer.new()
	_ground.palette = Gen4Palette.new()
	_ground.palette.load(_page.files, ARCHIVE, own["ground"][2])
	_ground.palette.flush()
	_ground.load_tiles(_page.files, ARCHIVE, own["ground"][0])
	_ground.load_map(_page.files, ARCHIVE, own["ground"][1])
	_ground.repaint(Rect2i(0, 0, 32, 32), 0)
	_ground.z_index = Gen4Surface.plane(0, 0)
	_page.top.add_child(_ground)
	player = player_sprite(_page, _page.state.gender)
	for row: Array in STREAKS:
		for lap: int in 2:
			var streak: Gen4Sprite = sprite(_page, own["streaks"], own["colours"][0], 0 if row[3] else FAR_ORDER)
			streak.play(int(row[3]))
			streak.position = Vector2(row[0] + lap * STREAK_LAP / 2.0, row[1])
			_streaks.append(streak)
	var drawn: Array = Gen4Pics.picture(_page.data, mon)
	_mon = _page.top.sprite(drawn[0], 0, Vector2i(296, 96), 0, MON_ORDER)
	_mon.palette = Gen4Palette.new()
	_mon.palette.put(drawn[1])
	_place()


func _tick() -> void:
	_place()
	await _shows.ticked
	for index: int in _streaks.size():
		var streak: Gen4Sprite = _streaks[index]
		streak.position.x = fmod(streak.position.x + float(STREAKS[index / 2][2]), STREAK_LAP)


func _place() -> void: ## What the window lets through; sprites are cut by nobody, so those that would stick out stay hidden.
	_ground.shown = Rect2i(int(_left), int(_across.x), int(RIGHT - _left), int(_across.y) - int(_across.x))
	player.visible = carried or (PLAYER_AT.y - 8.0 >= _across.x and PLAYER_AT.y + 8.0 <= _across.y)
	for streak: Gen4Sprite in _streaks:
		streak.visible = _ground.visible and streak.position.y - 2.0 >= _across.x and streak.position.y + 2.0 <= _across.y


func _close() -> void:
	for part: Node in [_ground, player, _mon] + _streaks:
		part.queue_free()
	_streaks.clear()
