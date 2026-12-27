class_name Gen5ChampionPage
extends Gen5StoryPage
## The team enters the Hall of Fame (`demo/hall_of_fame`): each Pokémon among the signs of its type, then the player, whom they pass.

signal ticked

const ARCHIVE: StringName = &"hall_of_fame_demo"
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 32, Gen5Layout.SECOND: 34}
enum Text { TITLE, NAME, LEVEL, NUMBER, CHAMPION, PLAYER, ID, TIME }
enum Member { GROUND_COLOURS = 1, COLOURS = 3, GROUND_TILES = 22, TILES = 24, TOP_TILES, CELLS, TOP_CELLS, GROUND_MAP, ANIMS = 32, TOP_ANIMS, NAME_SPARKS = 51 }
enum Act { TITLE, NAME, PLATE, CONFETTI = 4, FLASH = 6 }
const SPARKS: Array[int] = [45, 38, 40, 46, 43, 48, 34, 41, 49, 39, 50, 42, 37, 47, 44, 36, 35] ## By type.
const COLOURS: Array[int] = [3, 9, 11, 16, 14, 18, 5, 12, 19, 10, 20, 13, 8, 17, 15, 7, 6]
const SPARKS_AT := Vector3(0.0, 0.0, 0.1)
const EYE := Vector3(0.0, 0.0, 4.0)
const HALVES: Array[Vector2] = [Vector2(6.0, 14.0), Vector2(-4.0, 4.0)] ## What the upper and the lower screen see of them, from bottom to top.
const SONG: StringName = &"SEQ_BGM_E_DENDOUIRI"
const STOP: StringName = &"SEQ_SE_ROTATION_B"
const INKS := Vector2i(15, 2)
const PACE: int = 16
const SHAKES: int = 8
const CRY: int = 128
const FADE: int = 3 ## Steps.
enum Row { FRONT = 3, BACK, PLAYER = 6 }
enum Below { WORDS, PLATES, MONS, GROUND } ## Priorities.
const GROUND: int = 3
const HUB := Vector2(160, 160) ## Of the wheel,
const HUB_AT: Array[Vector2] = [Vector2(0, 312), Vector2(0, 48)] ## and where the two screens have it.
const DROP: Array[Vector2i] = [Vector2i(88, -48), Vector2i(88, -304)]
const FALL := Vector2i(51, 8) ## Frames and dots.
const PLATES: Array[Vector2i] = [Vector2i(128, 24), Vector2i(128, 168)]
const PASSERS := Vector2i(304, 144)
const MOST_CONFETTI: int = 24
const TOP_CONFETTI: int = 24 ## Rows at the foot of the upper screen.
const LEAVING := Vector2i(188, 220) ## Frames of the darkening and of the song's end.

var state: Gen5State
var _texts: PackedStringArray
var _mons: Array
var _plates: Array[Gen4Sprite] = []
var _words: Array[Gen4Window] = []
var _views: Array[Gen5View] = []
var _systems: Array[NdsParticles] = []
var _sparks: Array[NdsParticleView] = []
var _confetti: Array[Gen4Sprite] = []
var _raining: bool = false
var _wheel: int = 0
var _turning: bool = false
var _leaves: bool = false ## A button ends it.
var _left: int = 0


func _init(game_data: GameData, game_state: Gen5State) -> void:
	super(game_data)
	state = game_state
	_texts = data.gen4_text(TEXTS[Gen5Layout.family(data.id)])
	_mons = state.party.filter(func(mon: Dictionary) -> bool: return not mon.get("egg", false))


func _tell() -> void:
	music(SONG)
	_enter()
	await _pass(32)
	sound(&"SEQ_SE_DDEMO_02A")
	await _pass(48)
	sound(&"SEQ_SE_DDEMO_02B")
	for mon: Dictionary in _mons:
		while playing(&"effect"):
			await ticked
		await _present(mon)
	top.clear()
	bottom.clear()
	_words.clear()
	_views.clear()
	await _salute()


func step(now: Gen4Pad) -> void:
	super(now)
	for frame: int in Gen5View.FRAMES:
		_tick()
		ticked.emit()
	_follow()
	for index: int in _sparks.size():
		_sparks[index].draw(Transform3D(Basis.IDENTITY, EYE))
	for view: Gen5View in _views:
		view.step()


func _tick() -> void:
	for system: NdsParticles in _systems:
		system.step()
	if _turning:
		_wheel += 1
		for screen: int in 2:
			([top, bottom][screen] as Gen4Surface).turn(GROUND, _wheel, HUB, HUB_AT[screen])
	if _raining:
		_rain()
	if _left > 0:
		_left -= 1
		if _left == 0:
			finish()
	elif _leaves and (pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched):
		_left = LEAVING.y
		sounds.append({"kind": "fade_music", "frames": LEAVING.y})
		fade(0, DARK, LEAVING.x / Gen5View.FRAMES)


func _pass(frames: int) -> void:
	for frame: int in frames:
		await ticked


# The Pokémon, one by one.


func _enter() -> void:
	_load_sprites()
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.TILES, Member.CELLS, Member.ANIMS)
	for act: Act in [Act.TITLE, Act.NAME, Act.FLASH] as Array[Act]:
		var spot: Vector2i = {Act.TITLE: Vector2i(-8, 24), Act.NAME: Vector2i(264, 168), Act.FLASH: Vector2i(48, 144)}[act]
		var sprite: Gen4Sprite = bottom.sprite(cells, act, spot, Below.PLATES, 0 if act == Act.FLASH else 1)
		sprite.speed = Gen4Sprite.SPEED
		_plates.append(sprite)
	_plates[-1].visible = false
	for index: int in 2:
		_words.append(_window(Rect2i(0, 0, 22, 2)))
	_words[0].write(Gen5Font.of(data), _texts[Text.TITLE], 12)
	for surface: Gen4Surface in [top, bottom]:
		_views.append(Gen5View.over(surface, Below.MONS))


func _load_sprites() -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.sprite_colours.load(files, ARCHIVE, Member.COLOURS)


func _window(area: Rect2i) -> Gen4Window:
	var out: Gen5Window = Gen5Window.open(bottom, data, Below.WORDS, area)
	out.fill(0)
	out.colours(INKS.x, INKS.y, 0)
	return out


func _follow() -> void: ## The words go with their plates.
	if not _words.is_empty() and not _turning:
		_words[0].position = _plates[0].position + Vector2(-176, -8)
		_words[1].position = _plates[1].position + Vector2(0, -8)


func _present(mon: Dictionary) -> void:
	sound(&"SEQ_SE_DDEMO_01")
	var type: int = int(Gen5Mon.types(data, mon)[0])
	bottom.sprite_colours.load(files, ARCHIVE, COLOURS[type], 0, 1)
	_name(mon)
	_light_sparks([SPARKS[type], Member.NAME_SPARKS])
	var front: Gen4Sprite = _still(mon, Row.FRONT)
	var back: Gen4Sprite = _still(mon, Row.BACK)
	fade(DARK, 0, FADE)
	await shaded()
	await _slide(back, -48)
	await _pass(8)
	for kind: int in 2:
		_systems[0].emit(kind, SPARKS_AT)
	await _pass(8)
	_systems[1].emit(1)
	await _slide(_plates[0], 168)
	sound(STOP)
	_systems[1].emit(0)
	await _slide(_plates[1], 88, _plates[0])
	sound(STOP)
	await _slide(front, 48, _plates[1])
	sound(STOP)
	await _slide(front, 48, front)
	await _shout(mon)
	await _slide(front, -48)
	await _slide(_plates[1], 264)
	await _slide(_plates[0], -8)
	fade(0, DARK, FADE)
	await shaded()
	for sprite: Gen4Sprite in [front, back]:
		Gen4MartFlow.drop(sprite)
	for sparks: NdsParticleView in _sparks:
		Gen4MartFlow.drop(sparks)
	_sparks.clear()
	_systems.clear()


func _name(mon: Dictionary) -> void:
	var font: Gen4Font = Gen5Font.of(data)
	_words[1].fill(0)
	_words[1].write(font, Gen4TradeRoomView.name_of(data, mon), 8)
	_words[1].write(font, _texts[Text.LEVEL] + str(mon["level"]), 112)


func _still(mon: Dictionary, row: Row) -> Gen4Sprite:
	var back: bool = row == Row.BACK
	var still: Array = Gen5Pics.still(data, mon, back)
	bottom.sprite_colours.put(still[1], row * Gen4Palette.ROW)
	var out: Gen4Sprite = bottom.sprite(still[0], 0, Vector2i(304 if back else -48, 144), Below.PLATES, 1)
	out.row = row
	return out


func _light_sparks(members: Array[int]) -> void:
	for member: int in members:
		var system := NdsParticles.new(NdsParticleFile.open(files.unpacked(ARCHIVE, member)), randi())
		_systems.append(system)
		for screen: int in 2:
			var seen := NdsParticleView.new(system)
			var wide: float = NdsParticleView.DISTANCE * NdsParticleView.WIDE
			var half: Vector2 = HALVES[screen]
			seen.look_through(Projection.create_orthogonal(-wide, wide, half.x, half.y, 0.01, NdsParticleView.FAR), _systems.size())
			_views[screen].place(seen)
			_sparks.append(seen)


func _slide(what: Gen4Sprite, to: int, shaken: Gen4Sprite = null) -> void: ## [param shaken] has just stopped.
	var home: Vector2 = shaken.position if shaken != null else Vector2.ZERO
	var shakes: int = SHAKES if shaken != null else -1
	while true:
		if shakes >= 0:
			shaken.position = home + (Vector2(randi() % 8 - 4, randi() % 8 - 4) if shakes > 0 else Vector2.ZERO)
			shakes -= 1
		if what != shaken and what.position.x != to:
			what.position.x = move_toward(what.position.x, to, PACE)
		elif shakes < 0:
			return
		await ticked


func _shout(mon: Dictionary) -> void:
	sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon.get("form", 0))})
	_plates[2].visible = true
	_plates[2].play(Act.FLASH, true)
	await _pass(CRY)
	while playing(&"cry") or not _plates[2].finished():
		await ticked


# The player, and the team again and again.


func _salute() -> void:
	_load_sprites()
	var people: Array[Gen4Sprite] = _draw_wheel()
	fade(DARK, 0, FADE)
	await shaded()
	await _pass(32)
	sound(&"SEQ_SE_DDEMO_03")
	for frame: int in FALL.x:
		for one: Gen4Sprite in people:
			one.position.y += FALL.y
		await ticked
	sound(STOP)
	await _pass(32)
	await _open_plates()
	sound(&"SEQ_SE_DDEMO_04")
	await _pass(16)
	_write_player()
	await _pass(32)
	var title: Gen4Window = _window(Rect2i(0, 2, 32, 2))
	title.write_centred(Gen5Font.of(data), _texts[Text.CHAMPION])
	_raining = true
	await _pass(300)
	_leaves = true
	while true:
		for index: int in _mons.size():
			await _pass(256 if index == 0 else 128)
			await _pass_by(_mons[index])


func _draw_wheel() -> Array[Gen4Sprite]:
	var out: Array[Gen4Sprite] = []
	var still: Array = Gen5Pics.trainer_still(data, state.gender)
	var map: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, Member.GROUND_MAP))
	for screen: int in 2:
		var surface: Gen4Surface = [top, bottom][screen]
		surface.colours.load(files, ARCHIVE, Member.GROUND_COLOURS)
		surface.colours.set_colour(0, Color.BLACK)
		var ground: Gen4Layer = surface.layer(GROUND)
		ground.resize(64, 64)
		ground.load_tiles(files, ARCHIVE, Member.GROUND_TILES)
		ground.copy_map(map["entries"], 64, Rect2i(0, 0, 64, 64), Vector2i.ZERO)
		ground.shown = Rect2i(0, 0, 512, 512)
		surface.sprite_colours.put(still[1], Row.PLAYER * Gen4Palette.ROW)
		out.append(surface.sprite(still[0], 0, DROP[screen], Below.MONS, 3))
		out[screen].row = Row.PLAYER
	_turning = true
	return out


func _open_plates() -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.TILES, Member.CELLS, Member.ANIMS)
	_plates.clear()
	for spot: Vector2i in PLATES:
		var plate: Gen4Sprite = bottom.sprite(cells, Act.PLATE, spot, Below.PLATES, 1)
		plate.speed = Gen4Sprite.SPEED
		_plates.append(plate)
	while not _plates[0].finished():
		await ticked


func _write_player() -> void:
	var font: Gen4Font = Gen5Font.of(data)
	var window: Gen4Window = _window(Rect2i(0, 20, 32, 2))
	var minutes: int = state.play_seconds / 60
	window.write(font, state.player_name, 8)
	window.write(font, Gen4Text.filled(_texts[Text.ID], {0: "%05d" % (state.trainer_id & 0xFFFF)}), 92)
	window.write(font, Gen4Text.filled(_texts[Text.TIME], {0: str(minutes / 60).lpad(3), 1: "%02d" % (minutes % 60)}), 200)


func _pass_by(mon: Dictionary) -> void:
	var sprite: Gen5Sprite = Gen5Sprite.on(bottom, Gen5Pics.rig(data, mon), PASSERS, Below.MONS, 1)
	sprite.puppet.held = true
	for frame: int in 20:
		sprite.position.x -= 8
		await ticked
	sprite.puppet.held = false
	await _pass(128)
	var ended: Array[bool] = [false]
	sprite.puppet.ended = func() -> void:
		sprite.puppet.held = true
		ended[0] = true
	while not ended[0]:
		await ticked
	for frame: int in 24:
		sprite.position.x -= 8
		await ticked
	Gen4MartFlow.drop(sprite)


func _rain() -> void:
	for star: Gen4Sprite in _confetti.duplicate():
		if star.finished():
			_confetti.erase(star)
			Gen4MartFlow.drop(star)
	var kind: int = randi() % 4
	if kind >= 2 or _confetti.size() >= MOST_CONFETTI:
		return
	var spot := Vector2i(randi() % Gen4Surface.SIZE.x, randi() % (Gen4Surface.SIZE.y + TOP_CONFETTI))
	var high: bool = spot.y >= Gen4Surface.SIZE.y
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.TILES + int(high), Member.CELLS + int(high), Member.ANIMS + int(high))
	var star: Gen4Sprite = (top if high else bottom).sprite(cells, Act.CONFETTI + kind, spot - Vector2i(0, TOP_CONFETTI if high else 0), Below.PLATES, 0)
	star.speed = Gen4Sprite.SPEED
	_confetti.append(star)
