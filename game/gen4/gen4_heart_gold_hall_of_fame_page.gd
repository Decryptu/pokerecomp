class_name Gen4HeartGoldHallOfFamePage
extends Gen4EndingPage

## Johto's ceremony for a Champion's team (`register_hall_of_fame.c`): each Pokémon from behind, as it
## walks and from the front, then a photograph of all of them with the player.

const ARCHIVE: StringName = &"a/1/0/1"
enum Member { RIBBONS = 3, PORTRAIT_COLOURS, DOTS_MAP, WHITE_MAP, DOTS, PARTY_COLOURS, SMALL, SPARKLE = 16, SPARKLE_COLOURS = 19 }
const BANK: int = 180
enum Entry { WELCOME, MALE, FEMALE, GENDERLESS, NICKNAME, LEVEL, TRAINER, MET, HATCHED, TRADED, KANTO, HOENN, DISTANT, FATEFUL, SINNOH, RECEIVED, CHAMPION, PLAYER }
const REGIONS: Dictionary = {
	1: Entry.HOENN, 2: Entry.HOENN, 3: Entry.HOENN, 4: Entry.KANTO, 5: Entry.KANTO, 10: Entry.SINNOH, 11: Entry.SINNOH, 12: Entry.SINNOH, 15: Entry.DISTANT,
} ## By `VERSION_*`.
const LENT: Array[int] = [6, 7] ## Shuckie and Kenya, among the trades.
const SPECIAL_PLACES: int = 2000
const SCENE: int = 8
const FADE: int = 6
const TEXT: int = 0
const DOTS: int = 2
const WHITE_LAYER: int = 3
const WALKER_FRAMES: int = 8
const LEFT: Array[int] = [146, 2] ## Of the words, beside a Pokémon on the left and on the right.
const LINES: Array[int] = [24, 48, 64, 96, 120]
const GROUND: int = 160
const SHADOW_SCALE: float = 1.5
const BLACK := Color.BLACK
const RED := Color(1, 0, 0)
enum Part { FRONT, FRONT_SHADOW, BACK, BACK_SHADOW, WALKER, WALKER_SHADOW }
const PARTS: int = 6
const PRIORITIES: Array[int] = [2, 2, 3, 3, 2, 2]
const STARTS: Array[Array] = [
	[Vector2i(256, -40), Vector2i(296, -80), Vector2i(288, GROUND), Vector2i(296, GROUND), Vector2i(-82, -2), Vector2i(-89, -3)],
	[Vector2i(0, -40), Vector2i(-40, -80), Vector2i(-80, GROUND), Vector2i(-92, GROUND), Vector2i(338, -2), Vector2i(345, -3)],
]
const BACK_AT: Array[Vector2i] = [Vector2i(48, 46), Vector2i(160, 158)] ## Across, it and its shadow.
const WALKER_AT: Array[Vector2i] = [Vector2i(32, 40), Vector2i(224, 40)]
const FRONT_AT: Array[Vector2i] = [Vector2i(88, 88), Vector2i(168, 88)]
const FRONT_SHADOW_AT: Array[Vector2i] = [Vector2i(104, 72), Vector2i(152, 72)]
const RIBBON_STARTS: Array[Array] = [[Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO], [Vector2i(0, 256), Vector2i(-184, 0), Vector2i(256, 0)]] ## Backgrounds 1 to 3.
const OPENED: Array[Vector2i] = [Vector2i(-72, 72), Vector2i(72, -256)] ## Backgrounds 1 and 2, across.
const FLAG_FROM: Array[Vector2i] = [Vector2i(-16, 256), Vector2i(272, 256)]
const FLAG_AT: Array[Vector2i] = [Vector2i(112, 192), Vector2i(144, 192)]
const FLAG_AWAY: Array[int] = [72, -256]
const FLIGHT: int = 6
const FLIGHTS: Array[Array] = [ ## From where to where the team comes.
	[Vector2i(168, -40), Vector2i(96, 120)], [Vector2i(-92, 88), Vector2i(160, 120)], [Vector2i(348, 88), Vector2i(56, 104)],
	[Vector2i(88, -40), Vector2i(200, 104)], [Vector2i(336, 0), Vector2i(40, 80)], [Vector2i(-80, 0), Vector2i(216, 80)],
]
const SHADOWS: Array[Vector2i] = [Vector2i(93, 110), Vector2i(157, 110), Vector2i(53, 96), Vector2i(197, 96), Vector2i(37, 72), Vector2i(213, 72)]
const SHADOW_SLIDE := Vector2i(6, 0)
const PLAYER_AT := Vector2i(128, 128)
const PLAYER_SHADOW := Vector2i(125, 120)
const LAST: Array[Array] = [ ## Where the second photograph takes them, and how small.
	[Vector2i(108, 100), 0.8], [Vector2i(148, 100), 0.8], [Vector2i(84, 90), 0.75], [Vector2i(170, 90), 0.75], [Vector2i(64, 75), 0.7], [Vector2i(190, 75), 0.7],
]
const LAST_SHADOWS: Array[Array] = [
	[Vector2i(96, 90), Vector2i(108, 100), 0.9], [Vector2i(160, 90), Vector2i(148, 100), 0.9], [Vector2i(56, 80), Vector2i(84, 90), 0.8],
	[Vector2i(200, 80), Vector2i(170, 90), 0.8], [Vector2i(40, 60), Vector2i(64, 75), 0.75], [Vector2i(216, 60), Vector2i(190, 75), 0.75],
]
const LAST_PLAYER: Array = [Vector2i(128, 120), 0.7]
const LAST_PLAYER_SHADOW: Array = [Vector2i(128, 100), Vector2i(128, 120), 0.8]
const SETTLE: int = 80
const SHRINK: int = 60
const FLASH: int = 40
const FLASH_AGAIN: int = 15

var team: Array[Dictionary] = []
var _texts: PackedStringArray
var _font: Gen4Font
var _window: Gen4Window
var _parts: Array[Gen4Sprite] = []
var _motions: Array[Gen4PicFrames] = []
var _lights: Gen4HallOfFameLights
var _shadows: Array[Gen4Sprite] = []
var _sparkle: Gen4Sprite
var _sparkle_time: int = 0
var _sparkle_wait: int = 0
var _drift: bool = false


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	team.assign(state.party.filter(func(mon: Dictionary) -> bool: return not bool(mon["egg"])))
	_texts = data.gen4_text(BANK)
	_font = Gen4Font.of(data)
	for number: int in 3:
		var layer: Gen4Layer = top.layer(number + 1)
		layer.resize(64, 64)
		layer.load_tiles(files, ARCHIVE, Member.RIBBONS)
		layer.load_map(files, ARCHIVE, number)
	top.colours.load(files, ARCHIVE, Member.PORTRAIT_COLOURS)
	_open_window()


func _open_window() -> void:
	_window = text_window(top, TEXT, Rect2i(0, 0, 32, 24))
	_window.colours(15, 2, 0)


func _step_scene() -> void:
	for motion: Gen4PicFrames in _motions:
		motion.step()
	if not _motions.is_empty():
		for part: int in [Part.FRONT, Part.BACK]: # A shadow is drawn from the same characters.
			_parts[part + 1].play(_parts[part].sequence)
	for sprite: Gen4Sprite in _parts.slice(Part.WALKER):
		sprite.step()
	if _drift:
		_sparkle.step()
		_lights.fall()


func _tick_scene() -> void:
	if not _drift:
		return
	_lights.sweep()
	top.layer(DOTS).scroll.x -= 2
	_sparkle_time += 1
	if _sparkle_time > _sparkle_wait:
		_sparkle.position = Vector2(16 + randi() % 224, 16 + randi() % 64)
		_sparkle.play(0, true)
		_sparkle_wait = 28 + randi() % 255
		_sparkle_time = 0


func _play() -> void:
	sounds.append({"kind": "scene", "scene": SCENE, "id": &"SEQ_GS_E_DENDOUIRI"})
	fade(DARK, 0, FADE)
	await lit()
	for index: int in team.size():
		_set_out(index)
		await wait(2)
		await _present(index)
		await stepped
		_clear_parts()
		await stepped
	fade(0, DARK, FADE)
	await lit()
	_gather()
	fade(DARK, 0, FADE)
	await lit()
	await stepped
	await _photograph()
	finish()


# --- One at a time -------------------------------------------------------------------------------------------------

func _set_out(index: int) -> void:
	var mon: Dictionary = team[index]
	var side: int = index & 1
	_window.fill(0)
	_window.position = Vector2.ZERO
	for number: int in 3:
		top.layer(number + 1).scroll = RIBBON_STARTS[side][number]
	var walker: Array = Gen4HallOfFameWalker.of(data, mon, ARCHIVE, Member.SMALL, range(WALKER_FRAMES))
	var pictures: Array[Array] = [Gen4Pics.picture(data, mon), Gen4Pics.picture(data, mon, Gen4Pics.Face.BACK), walker]
	for part: int in PARTS:
		var at: Vector2i = STARTS[side][part]
		if part == Part.BACK or part == Part.BACK_SHADOW:
			at.y += Gen4Pics.height(data, mon, Gen4Pics.Face.BACK)
		elif part >= Part.WALKER:
			at -= _corner(walker[0])
		_parts.append(stand(pictures[part / 2], at, PRIORITIES[part], part))
		if part & 1:
			_paint(_parts[part], BLACK)
	_parts[Part.FRONT_SHADOW].scale = Vector2.ONE * SHADOW_SCALE
	for part: int in range(Part.WALKER, PARTS):
		_parts[part].speed = 1.0
		_parts[part].play(_way(mon), true)


func _clear_parts() -> void:
	for sprite: Gen4Sprite in _parts:
		sprite.queue_free()
	_parts.clear()
	_motions.clear()


static func _paint(sprite: Gen4Sprite, colour: Color) -> void: ## A silhouette.
	for index: int in Gen4Palette.ROW:
		sprite.palette.set_colour(index, colour)


static func _way(mon: Dictionary) -> int: ## The sequence it stands in, the next being the one it walks in.
	return 2 if Gen4HallOfFameWalker.sideways(mon) else 0


static func _corner(cells: Gen4Cells) -> Vector2i: ## Half of what is drawn, a walker's cells starting where it is.
	return cells.image(0).get_size() / 2


func _move(ticks: int, each: Callable, last: Callable) -> void: ## [param each] so many vertical blanks, and [param last] on the next.
	for tick: int in ticks:
		await ticked
		each.call()
	await ticked
	last.call()


func _push(part: Part, by: Vector2i) -> void:
	_parts[part].position += Vector2(by)


func _present(index: int) -> void: ## `RegisterHallOfFame_ShowMon_LeftSide`, and its mirror for every other one.
	var mon: Dictionary = team[index]
	var side: int = index & 1
	var way: int = -1 if side == 1 else 1
	await _move(10, func() -> void:
		top.layer(1).scroll.x -= 7 * way
		top.layer(DOTS).scroll.x += 7 * way
		_push(Part.BACK, Vector2i(-24 * way, 0))
		_push(Part.BACK_SHADOW, Vector2i(-25 * way, 0)),
	func() -> void:
		top.layer(1).scroll.x = OPENED[side].x
		top.layer(DOTS).scroll.x = OPENED[side].y
		_parts[Part.BACK].position.x = BACK_AT[side].x
		_parts[Part.BACK_SHADOW].position.x = BACK_AT[side].y)
	await ticked
	_enliven(mon, Part.BACK)
	await wait_ticks(51)
	var corner: Vector2i = _corner(_parts[Part.WALKER].cells)
	await _move(6, func() -> void:
		_push(Part.WALKER, Vector2i(19 * way, 7))
		_push(Part.WALKER_SHADOW, Vector2i(20 * way, 7)),
	func() -> void:
		_parts[Part.WALKER].position = WALKER_AT[side] - corner
		_parts[Part.WALKER_SHADOW].position = WALKER_AT[side] - Vector2i(way, 1) - corner)
	await ticked
	for part: int in range(Part.WALKER, PARTS):
		_parts[part].play(_way(mon) + 1, true)
	await wait_ticks(22)
	_window.write_centred(_font, _texts[Entry.WELCOME], 0)
	await wait_ticks(61)
	await _show_front(side, way)
	await _describe(mon, side)
	await _leave(side, way)
	await wait_ticks(61)


func _enliven(mon: Dictionary, part: Part) -> void: ## `Task_RegisterHallOfFame_IndivMonAnimAndCry`
	var motion := Gen4PicFrames.new(data, int(mon["species"]), _parts[part], part == Part.BACK)
	_motions.append(motion)
	sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon["form"]), "delay": motion.cry_delay})


func _show_front(side: int, way: int) -> void:
	top.layer(DOTS).scroll = FLAG_FROM[side]
	for part: int in [Part.BACK, Part.BACK_SHADOW]:
		_parts[part].z_index = Gen4Surface.depth(2, part)
	await _move(8, func() -> void:
		top.layer(DOTS).scroll += Vector2i(16 * way, -8)
		_push(Part.FRONT, Vector2i(-21 * way, 16))
		_push(Part.FRONT_SHADOW, Vector2i(-24 * way, 19)),
	func() -> void:
		top.layer(DOTS).scroll = FLAG_AT[side]
		top.layer(WHITE_LAYER).scroll.y = 256
		_parts[Part.FRONT].position = FRONT_AT[side]
		_parts[Part.FRONT_SHADOW].position = FRONT_SHADOW_AT[side])


func _describe(mon: Dictionary, side: int) -> void:
	var left: int = LEFT[side]
	await ticked
	_window.write(_font, Gen4Text.filled(_texts[Entry.NICKNAME], {0: mon["nickname"]}), left, LINES[0])
	for part: int in [Part.BACK, Part.WALKER]:
		_paint(_parts[part], BLACK)
		_paint(_parts[part + 1], RED)
	await wait_ticks(42)
	_window.write(_font, Gen4Text.filled(_texts[_gender(mon)], {0: data.species(int(mon["species"]))["name"]}), left, LINES[1])
	_window.write(_font, Gen4Text.filled(_texts[Entry.LEVEL], {0: str(mon["level"])}), left, LINES[2])
	_enliven(mon, Part.FRONT)
	await wait_ticks(22)
	_window.write(_font, Gen4Text.filled(_texts[Entry.TRAINER], {0: mon["ot_name"]}), left, LINES[3])
	_window.write(_font, Gen4Text.filled(_texts[Gen4HeartGoldHallOfFamePage.origin(data, state, mon)], {0: Gen4HallOfFamePage.place(data, mon)}), left, LINES[4])
	await wait_ticks(241)


func _leave(side: int, way: int) -> void: ## They fly off with everything around them.
	top.layer(DOTS).scroll = Vector2i(FLAG_AWAY[side], 0)
	for part: int in PARTS:
		_parts[part].z_index = Gen4Surface.depth(3, part)
	await _move(10, func() -> void:
		_window.position += Vector2(8 * way, -20)
		top.layer(1).scroll.x += 7 * way
		top.layer(DOTS).scroll.x -= 7 * way
		top.layer(WHITE_LAYER).scroll += Vector2i(6 * way, -3)
		_push(Part.BACK, Vector2i(10 * way, 10))
		_push(Part.BACK_SHADOW, Vector2i(10 * way, 10))
		_push(Part.WALKER, Vector2i(-6 * way, -7))
		_push(Part.WALKER_SHADOW, Vector2i(-6 * way, -7))
		_push(Part.FRONT, Vector2i(-4 * way, 4))
		_push(Part.FRONT_SHADOW, Vector2i(-4 * way, 4))
		_parts[Part.FRONT].scale += Vector2.ONE * 0.08
		_parts[Part.FRONT_SHADOW].scale += Vector2.ONE * 0.05,
	func() -> void:
		top.layer(1).scroll.x = 0
		top.layer(DOTS).scroll.x = RIBBON_STARTS[side][1].x
		for sprite: Gen4Sprite in _parts:
			sprite.visible = false
		_window.fill(0))


func _gender(mon: Dictionary) -> Entry: ## Not said of a Nidoran, whose name tells.
	if int(mon["species"]) in [29, 32]:
		return Entry.GENDERLESS
	return {Gen4Mon.GENDER_MALE: Entry.MALE, Gen4Mon.GENDER_FEMALE: Entry.FEMALE}.get(Gen4Mon.gender(data, mon), Entry.GENDERLESS)


static func origin(from: GameData, to: Gen4State, mon: Dictionary) -> Entry: ## `RegisterHallOfFame_GetMetLocationType`
	if REGIONS.has(mon["met_game"]):
		return REGIONS[mon["met_game"]]
	if bool(mon["fateful"]):
		return Entry.FATEFUL
	for number: int in LENT: # `MonIsInGameTradePoke`
		var row: PackedByteArray = from.gen4_files().member(&"a/1/1/2", number)
		if int(mon["ot_id"]) == row.decode_u32(32) and int(mon["personality"]) == row.decode_u32(56):
			return Entry.RECEIVED
	if int(mon["ot_id"]) != to.trainer_id or String(mon["ot_name"]) != to.player_name:
		return Entry.TRADED
	if int(mon["met_location"]) >= SPECIAL_PLACES:
		return Entry.FATEFUL
	return Entry.MET if int(mon["egg_date"][1]) == 0 else Entry.HATCHED


# --- All of them ---------------------------------------------------------------------------------------------------

func _gather() -> void: ## White on black until the photograph is taken.
	top.clear()
	top.colours.load(files, ARCHIVE, Member.PARTY_COLOURS)
	top.colours.set_colour(0, BLACK)
	for number: int in [DOTS, WHITE_LAYER]:
		top.layer(number).load_tiles(files, ARCHIVE, Member.DOTS)
		top.layer(number).load_map(files, ARCHIVE, Member.DOTS_MAP if number == DOTS else Member.WHITE_MAP)
		top.layer(number).visible = false
	top.set_priority(1, 0)
	_window = text_window(top, 1, Rect2i(0, 0, 32, 24))
	_window.colours(15, 2, 1)
	_window.fill_rect(Rect2i(0, 0, 256, 16), 1)
	_window.fill_rect(Rect2i(0, 176, 256, 16), 1)
	_window.write_centred(_font, _texts[Entry.CHAMPION], 0)
	_window.write_centred(_font, Gen4Text.filled(_texts[Entry.PLAYER], party_words()), 176)
	_window.visible = false
	for index: int in team.size():
		var picture: Array = Gen4Pics.picture(data, team[index])
		_shadows.append(stand(picture, SHADOWS[index], 3, 40))
		_parts.append(stand(picture, FLIGHTS[index][0], 2, 20 + index))
		_paint(_parts[index], Color.WHITE)
	var player: Array = player_picture(data, state.gender)
	_shadows.append(stand(player, PLAYER_SHADOW, 3, 40))
	_parts.append(stand(player, PLAYER_AT, 2, 10))
	_parts[-1].visible = false
	for shadow: Gen4Sprite in _shadows:
		_paint(shadow, BLACK)
		shadow.visible = false


func _photograph() -> void: ## `RegisterHallOfFame_WholeMonsSceneSubproc`
	await wait_ticks(21)
	for index: int in FLIGHTS.size():
		for tick: int in FLIGHT + 1:
			await ticked
			if index < team.size():
				_put(_parts[index], FLIGHTS[index][0], FLIGHTS[index][1], 1.0, tick, FLIGHT)
	await wait_ticks(34)
	await stepped
	_light_up()
	_flash(FLASH)
	for tick: int in SETTLE + 1:
		await ticked
		_mix(tick, SETTLE)
		for index: int in _shadows.size():
			var from: Vector2i = SHADOWS[index] if index < team.size() else PLAYER_SHADOW
			_put(_shadows[index], from, from + SHADOW_SLIDE, 1.0, tick, SETTLE)
	while fading() or not pressed():
		await stepped
	await stepped
	_flash(FLASH_AGAIN)
	for tick: int in SHRINK / 2:
		await ticked
		_mix(tick, SHRINK)
		_shrink(tick)
	await lit()
	fade(0, DARK, FLASH_AGAIN)
	for tick: int in range(SHRINK / 2, SHRINK + 1):
		await ticked
		_shrink(tick)
	await lit()


func _light_up() -> void:
	for number: int in [DOTS, WHITE_LAYER]:
		top.layer(number).visible = true
	_window.visible = true
	_lights = Gen4HallOfFameLights.new(2).over(top, 1)
	_lights.falling = true
	for index: int in team.size():
		_parts[index].palette.put(Gen4Pics.picture(data, team[index])[1])
	_parts[-1].visible = true
	for shadow: Gen4Sprite in _shadows:
		shadow.visible = true
	_sparkle = stand([Gen4Cells.open(files, ARCHIVE, Member.SPARKLE, Member.SPARKLE + 1, Member.SPARKLE + 2), Nds2d.palette(files.unpacked(ARCHIVE, Member.SPARKLE_COLOURS))], Vector2i.ZERO, 2, 0)
	_sparkle.speed = 1.0
	_drift = true


func _flash(steps: int) -> void:
	fade(WHITE, 0, steps, 1, Callable(), [top])
	sound(&"SEQ_SE_GS_DENDOUIRI_FLASH")
	sound(&"SEQ_SE_GS_DENDOUIRI_KANSEI")


func _mix(tick: int, ticks: int) -> void: ## The dots come over white, with the shadows between the two (`RegisterHallOfFame_BlendAlphaFadeStep`).
	top.layer(DOTS).modulate.a = 1.0 if tick == ticks else (16 * tick / ticks) / 16.0


func _shrink(tick: int) -> void:
	for index: int in _parts.size():
		var player: bool = index == team.size()
		var goal: Array = LAST_PLAYER if player else LAST[index]
		_put(_parts[index], PLAYER_AT if player else FLIGHTS[index][1], goal[0], goal[1], tick, SHRINK)
		var shadow: Array = LAST_PLAYER_SHADOW if player else LAST_SHADOWS[index]
		_put(_shadows[index], shadow[0], shadow[1], shadow[2], tick, SHRINK)


static func _put(sprite: Gen4Sprite, from: Vector2i, to: Vector2i, small: float, tick: int, ticks: int) -> void: ## `RegisterHallOfFame_MonSpritePosScaleAnimStep`, in 256ths of a pixel for each vertical blank.
	var way: Vector2i = to - from
	sprite.position = from + way.sign() * (way.abs() * 256 / ticks * tick / 256) if tick < ticks else to
	sprite.scale = Vector2.ONE * lerpf(1.0, small, tick / float(ticks))
