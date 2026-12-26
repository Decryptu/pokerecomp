class_name Gen4HallOfFamePage
extends Gen4EndingPage

## The ceremony that welcomes a Champion's team to Sinnoh's Hall of Fame (`cutscenes/hall_of_fame.c`): each
## Pokémon in a frame of its own with where it comes from, then all of them around the player.

const ARCHIVE: StringName = &"dendou_demo"
enum Member { FRAME_MAP, HALL_MAP, TILES = 3, COLOURS }
const BANK: Dictionary = {&"diamond": 312, &"platinum": 351}
enum Entry { WELCOME, MALE, FEMALE, GENDERLESS, TRAINER, MET, HATCHED, TRADED, KANTO, HOENN, DISTANT, FATEFUL, CHAMPION, PLAYER }
const REGIONS: Dictionary = {1: Entry.HOENN, 2: Entry.HOENN, 3: Entry.HOENN, 4: Entry.KANTO, 5: Entry.KANTO, 15: Entry.DISTANT} ## By `VERSION_*`.
const SPECIAL_PLACES: int = 2000
const SCENE: int = 8
const TEXT_LAYER: int = 1
const FRAME_LAYER: int = 3
const LINE: int = 16
const ROWS: Dictionary = {&"diamond": [24, 72, 88, 120, 136], &"platinum": [16, 48, 64, 96, 112]} ## Where the welcome, the name, the species, the trainer and the place begin.
const TEXT_ROW: int = 1 ## Of the colours.
const COLUMN: int = 136 ## Pixels a Pokémon's words are centred in.
const COLUMNS: Array[int] = [120, 0]
const MIDDLE: int = 96
const SLIDE: int = 28 ## Ticks.
const FRAME_WIDTH: int = 96
const FRAME_TOP := Vector2i(32, -160)
const FRAME_HEIGHT: int = 128
const FRAMES: Array[Vector2i] = [Vector2i(-96, 24), Vector2i(352, 136)] ## Their left edges, from where to where, for every other Pokémon.
const MONS: Array[Vector2i] = [Vector2i(192, 72), Vector2i(64, 184)]
const LATE: int = 20
const HOLD: int = 30
const PLAYER_X: int = 128
const PLAYER_RISE := Vector2i(232, 104)
const HALL := Rect2i(88, 24, 80, 144)
const HALL_FALL := Vector2i(-144, 24)
const WIDEN: int = 12
const WIPE: int = 24
const SIDES: Array[int] = [-40, 296]
const STANDS: Array[Vector2i] = [Vector2i(160, 96), Vector2i(96, 96), Vector2i(192, 88), Vector2i(64, 88), Vector2i(224, 80), Vector2i(32, 80)]
const STEPS_IN: int = 8
const APART: int = 5
const MUSIC_OUT: int = 30

var team: Array[Dictionary] = []
var _sprites: Array[Gen4Sprite] = []
var _player: Gen4Sprite
var _lights: Gen4HallOfFameLights
var _curtain := Gen4HallOfFameCurtain.new()
var _window: Gen4Window
var _texts: PackedStringArray
var _font: Gen4Font
var _motion: Gen4PicFrames


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	team.assign(state.party.filter(func(mon: Dictionary) -> bool: return not bool(mon["egg"])))
	_texts = data.gen4_text(BANK[Gen4Layout.family(data.id)])
	_font = Gen4Font.of(data)
	top.colours.load(files, ARCHIVE, Member.COLOURS)
	top.layer(FRAME_LAYER).load_tiles(files, ARCHIVE, Member.TILES)
	top.layer(FRAME_LAYER).load_map(files, ARCHIVE, Member.FRAME_MAP)
	_lights = Gen4HallOfFameLights.new().over(top, 2)
	_curtain.z_index = Gen4Surface.plane(1, 1)
	top.add_child(_curtain)
	top.set_priority(TEXT_LAYER, 0)
	_window = top.window(TEXT_LAYER, Rect2i(0, 0, 32, 24), TEXT_ROW)
	_window.colours(1, 2, 0)
	for index: int in team.size():
		_sprites.append(stand(Gen4SummaryRules.picture(data, team[index]), Vector2i(0, MIDDLE), 3, index + 1))
		_sprites[index].visible = false
	_player = stand(player_picture(data, state.gender), Vector2i(PLAYER_X, PLAYER_RISE.x), 3, 0)
	_player.visible = false


func _tick_scene() -> void:
	_lights.sweep()


func _step_scene() -> void:
	_lights.fall()
	if _motion != null:
		_motion.step()


func _play() -> void:
	sounds.append({"kind": "scene", "scene": SCENE, "id": &"SEQ_BLD_EV_DENDO2"})
	fade(DARK, 0, 16, 1, Callable(), [top])
	await lit()
	for index: int in team.size():
		if index > 0:
			await wait(HOLD + 1)
		await _welcome(index)
	await _gather()
	while not pressed():
		await stepped
	await slide(WIPE, func(part: float) -> void:
		_curtain.open_to(Rect2i(0, between(HALL.position.y, MIDDLE, part), 255, between(HALL.end.y, MIDDLE, part) - between(HALL.position.y, MIDDLE, part))))
	fade(0, DARK, 2, 1, Callable(), [top])
	sounds.append({"kind": "fade_out_music", "frames": MUSIC_OUT})
	await wait(MUSIC_OUT)
	finish()


# --- One at a time -------------------------------------------------------------------------------------------------

func _welcome(index: int) -> void:
	var side: int = index & 1
	var sprite: Gen4Sprite = _sprites[index]
	var column: int = COLUMNS[side]
	var rows: Array = ROWS[Gen4Layout.family(data.id)]
	sprite.visible = true
	await slide(SLIDE, func(part: float) -> void:
		sprite.position.x = between(MONS[side].x, MONS[side].y, part)
		_curtain.open_to(Rect2i(between(FRAMES[side].x, FRAMES[side].y, part), FRAME_TOP.x, FRAME_WIDTH, FRAME_HEIGHT)))
	await wait(LATE + 1)
	_motion = Gen4PicFrames.new(data, int(team[index]["species"]), sprite)
	sounds.append({"kind": "cry", "species": int(team[index]["species"]), "form": int(team[index]["form"])})
	_write(_texts[Entry.WELCOME], column, rows[0])
	await wait(LATE + 1)
	_write(String(team[index]["nickname"]), column, rows[1])
	_write(_what(team[index]), column, rows[2])
	await wait(LATE + 1)
	_write(Gen4Text.filled(_texts[Entry.TRAINER], {0: team[index]["ot_name"]}), column, rows[3])
	_write(Gen4Text.filled(_texts[Gen4HallOfFamePage.origin(state, team[index])], {0: Gen4HallOfFamePage.place(data, team[index])}), column, rows[4])
	await wait(2)
	while not _motion.finished:
		await stepped
	await wait(HOLD + 1)
	await slide(SLIDE, func(part: float) -> void:
		_window.position.y = -between(0, 256, part)
		_curtain.open_to(Rect2i(FRAMES[side].y, between(FRAME_TOP.x, FRAME_TOP.y, part), FRAME_WIDTH, FRAME_HEIGHT)))
	_window.fill(0)
	_window.position.y = 0
	_motion = null
	await stepped
	sprite.visible = false


func _write(text: String, left: int, y: int) -> void: ## Each line of it in the middle of a Pokémon's column.
	for line: String in text.split("\n"):
		_window.write(_font, line, left + (COLUMN - _font.text_width(line)) / 2, y)
		y += LINE


func _what(mon: Dictionary) -> String:
	var entry: int = {Gen4Mon.GENDER_MALE: Entry.MALE, Gen4Mon.GENDER_FEMALE: Entry.FEMALE}.get(Gen4Mon.gender(data, mon), Entry.GENDERLESS)
	return Gen4Text.filled(_texts[entry], {0: data.species(int(mon["species"]))["name"], 1: str(mon["level"])})


static func origin(to: Gen4State, mon: Dictionary) -> Entry: ## `HallOfFame_GetMetStringIndex`
	if REGIONS.has(mon["met_game"]):
		return REGIONS[mon["met_game"]]
	if bool(mon["fateful"]):
		return Entry.FATEFUL
	if int(mon["ot_id"]) != to.trainer_id or String(mon["ot_name"]) != to.player_name:
		return Entry.TRADED
	if int(mon["met_location"]) >= SPECIAL_PLACES:
		return Entry.FATEFUL
	return Entry.MET if int(mon["egg_date"][1]) == 0 else Entry.HATCHED


static func place(from: GameData, mon: Dictionary) -> String:
	var names: PackedStringArray = from.gen4_names(&"locations")
	var at: int = int(mon["met_location"])
	return names[at] if at < names.size() else ""


# --- All of them ---------------------------------------------------------------------------------------------------

func _gather() -> void:
	top.layer(FRAME_LAYER).load_map(files, ARCHIVE, Member.HALL_MAP)
	await stepped
	_player.visible = true
	await slide(SLIDE, func(part: float) -> void:
		_player.position.y = between(PLAYER_RISE.x, PLAYER_RISE.y, part)
		_curtain.open_to(Rect2i(HALL.position.x, between(HALL_FALL.x, HALL_FALL.y, part), HALL.size.x, HALL.size.y)))
	await wait(LATE + 1)
	await slide(WIDEN, func(part: float) -> void:
		var left: int = between(HALL.position.x, 0, part)
		_curtain.open_to(Rect2i(left, HALL.position.y, between(HALL.end.x, 255, part) - left, HALL.size.y)))
	_window.write_centred(_font, _texts[Entry.CHAMPION], 4)
	_window.write_centred(_font, Gen4Text.filled(_texts[Entry.PLAYER], party_words()), 172)
	await wait(LATE + 1)
	await _line_up()
	await wait(LATE + 1)
	_lights.falling = true
	await stepped


func _line_up() -> void: ## They come from either side in turn, those that are not there taking theirs all the same.
	for index: int in _sprites.size():
		_sprites[index].position = Vector2i(SIDES[index & 1], STANDS[index].y)
		_sprites[index].visible = true
	for now: int in STANDS.size() * APART + 1:
		for index: int in _sprites.size():
			var part: float = clampf((now - index * APART) / float(STEPS_IN), 0.0, 1.0)
			_sprites[index].position.x = between(SIDES[index & 1], STANDS[index].x, part)
		await stepped
	if _sprites.size() == STANDS.size():
		for now: int in range(APART + 1, STEPS_IN + 1):
			_sprites[-1].position.x = between(SIDES[1], STANDS[-1].x, now / float(STEPS_IN))
			await stepped
