class_name Gen5IntroPage
extends Gen5StoryPage

## Professor Juniper's talk before a new game (`src/demo/intro`): who the player is, their name, and in the sequels their rival's. It fills in the
## state. The texts have the same numbers up to the friends, whom Black and White introduce and the sequels ask the name of.

const ARCHIVE: StringName = &"intro"
const BANKS: Dictionary = {Gen5Layout.FIRST: 44, Gen5Layout.SECOND: 54}
const COLOURS: Dictionary = {RomRegistry.BLACK2: 2} ## The member; White 2 has the first pair's number.
const COLOURS_ELSEWHERE: int = 1
const MAPS: Dictionary = {Gen5Layout.FIRST: Vector2i(3, 2), Gen5Layout.SECOND: Vector2i(4, 3)} ## The top screen's and the bottom one's.
const BANDS: Dictionary = {Gen5Layout.FIRST: Vector2i(12, 14), Gen5Layout.SECOND: Vector2i(5, 7)} ## Tiles and map of what the friends stand before.
const BAND_ROWS := Vector2i(4, 14)
const BAND_WIDE: int = 64
const BLOCK: int = 32 ## Its map is two, one after the other.
const JUNIPER: Dictionary = {Gen5Layout.FIRST: [31, 30, 36, 35, 32, 34], Gen5Layout.SECOND: [25, 24, 30, 29, 26, 28]} ## As [method Gen5Rig.from_bytes] takes them.
const FRIENDS: Dictionary = { ## Tiles, cells, movement and colours, and where they stand. The player's own is the second by their gender.
	Gen5Layout.FIRST: [[6, 5, 4, 7, 128], [10, 9, 8, 11, 128], [17, 16, 15, 18, 64], [21, 20, 19, 22, 192]], Gen5Layout.SECOND: [[10, 9, 8, 11, 128]],
}
enum { BOY, GIRL, CHEREN, BIANCA }
const FRIEND_Y: int = 72
const MODELS: Dictionary = { ## The two in their frames: how they open, and how they turn to one or the other.
	Gen5Layout.FIRST: [25, [27, 28], [23, 24, 26]], RomRegistry.BLACK2: [22, [12, 13], [16, 17, 18]], RomRegistry.WHITE2: [23, [14, 15], [19, 20, 21]],
}
const LIGHTS: Array[Vector3] = [-Vector3.ONE, Vector3(1.0, -1.0, -1.0), -Vector3.ONE, -Vector3.ONE]
const HEIGHT: float = 12.0 ## Of what the models' camera sees.
const EVEN: int = 60 ## The frame that favours neither,
const NEAR_BOY: int = 50
const NEAR_GIRL: int = 70
const TURNED: int = 60 ## and how far from it one of them is alone.
const SPECIES: Dictionary = {Gen5Layout.FIRST: 572, Gen5Layout.SECOND: 573}
const SPARKS: StringName = &"battle_particles"
const SPARKS_MEMBER: int = 6
const SPARKS_VIEW := Vector2(3.0, 4.0)
const SPARKS_AT := Vector3(-0.4, 0.5, 0.0)
const EYE: float = 70.0 ## The sprites stand where a camera this far off, that sees 20 degrees either way and aims a unit up, has them.
const DOTS: float = 96.0 / 0.36397 ## To a unit that is a unit off.
const FEET: Dictionary = {&"professor": Vector3(0.0, 5.628, 0.0), &"mon": Vector3(-5.0, -0.5, 1.0)}
const ASIDE: float = 8.0
const PACE: float = 0.4 ## Units a step.
const FALLEN: float = -11.5
const OPAQUE: int = 31
const TALKING: int = 12 ## Frames of a mouth opening and closing.
const REST := Vector2i(200, 20) ## Frames between two of the Pokémon's rounds, and of which as many as four more.
const MENU := Rect2i(22, 13, 9, 4)
const TEXT_X: int = 4
const SLOWNESS: int = 2
enum { IDLE, THROWN, THROW }
enum { MALE, FEMALE }

var state: Gen5State
var _family: StringName
var _texts: PackedStringArray
var _talk: Gen5Talk
var _professor: Gen5Sprite
var _mon: Gen5Sprite
var _rounds: Dictionary = {} ## A sprite's puppet to whether it has ended one.
var _rest: int = 0
var _view: Gen5View
var _sparks: NdsParticles
var _sparks_seen: NdsParticleView
var _band: Gen4Layer
var _scroll: int = 0


func _init(game_data: GameData, game_state: Gen5State) -> void:
	super(game_data)
	state = game_state
	_family = Gen5Layout.family(data.id)
	_texts = data.gen4_text(BANKS[_family])
	_set_up()


func _set_up() -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.clear()
		surface.colours.load(files, ARCHIVE, COLOURS.get(data.id, COLOURS_ELSEWHERE))
	paint(top, 3, ARCHIVE, 0, MAPS[_family].x)
	paint(bottom, 2, ARCHIVE, 0, MAPS[_family].y)
	top.layer(Gen5Talk.TALK_LAYER)
	top.set_priority(Gen5Talk.TALK_LAYER, 0)
	_talk = Gen5Talk.new(self, state.options)
	_talk.text_x = TEXT_X
	_professor = Gen5Sprite.on(top, _rig(JUNIPER[_family]), _spot(FEET[&"professor"]), 1, 1)
	_professor.puppet.eyes_shut = true
	_watch(_professor.puppet, true)


func _rig(members: Array) -> Gen5Rig:
	var bytes: Array = members.map(func(member: int) -> PackedByteArray: return files.unpacked(ARCHIVE, member))
	return Gen5Rig.from_bytes.callv(bytes)


static func _spot(at: Vector3) -> Vector2i:
	return Vector2i((Vector2(Gen4Surface.SIZE) / 2.0 + Vector2(at.x, 1.0 - at.y) * DOTS / (EYE - at.z)).round())


func step(now: Gen4Pad) -> void:
	_talk.step(now)
	super(now)
	if _mon != null and _rounds.get(_mon.puppet, false):
		_rest -= 2
		_mon.puppet.held = _rest > 0
		if _rest <= 0:
			_perform(_mon, IDLE, true)
	if _sparks != null:
		_sparks.step()
		_sparks.step()
		_sparks_seen.draw(Transform3D(Basis.IDENTITY, Vector3.BACK * 70.0))
	if _band != null:
		_scroll += 2
		_band.scroll.x = _scroll
	if _view != null:
		_view.step()


func _tell() -> void:
	await _greet()
	await _show_mon()
	await _ask_gender()
	await _say(16)
	await _dim()
	while true:
		state.player_name = await _type(Gen4NamingPage.Kind.PLAYER, state.player_name)
		_set_up()
		await _undim()
		await _say(17 if state.gender == MALE else 18, _professor)
		if await _agrees():
			break
		await _dim()
	await _say(21, _professor)
	if _family == Gen5Layout.FIRST:
		await _introduce_friends()
	else:
		await _ask_rival()
	await _say(26 if _family == Gen5Layout.FIRST else 32, _professor)
	if _family == Gen5Layout.SECOND:
		await _say(33, _professor)
		await _vanish(_professor)
	sounds.append({"kind": "fade_out_music", "frames": 60})
	shade(0, DARK, 6)
	await shaded()
	state.trainer_id = randi()
	state.random.value = randi()
	finish()


func _greet() -> void:
	shade(DARK, 0, SLOWNESS)
	await shaded()
	music(&"SEQ_BGM_STARTING2")
	await wait(90 if _family == Gen5Layout.SECOND else 2)
	await _say(6, _professor)
	await _say(7, _professor)


func _show_mon() -> void:
	_talk.close_box()
	await _slide(_professor, ASIDE)
	await _round_of(_professor)
	_perform(_professor, THROW, true)
	await wait(54)
	sound(&"SEQ_SE_NAGERU")
	await wait(62)
	sound(&"SEQ_SE_KON")
	await wait(28)
	_perform(_professor, THROWN, false)
	sound(&"SEQ_SE_BOWA2")
	_mon = Gen5Sprite.on(top, Gen5Pics.rig_of(data, SPECIES[_family]), _spot(FEET[&"mon"]), 1, 0)
	_mon.flip_x = true
	_mon.puppet.held = true
	_burst()
	shade(-DARK, 0, 6)
	await wait(6)
	var spot: Vector3 = FEET[&"mon"]
	while spot.y > FALLEN:
		spot.y = maxf(spot.y - 2.0, FALLEN)
		_mon.position = _spot(spot)
		await stepped
	sound(&"SEQ_SE_TOUJOU_INTRO")
	await shaded()
	while playing(&"effect"):
		await stepped
	_watch(_mon.puppet, true)
	_perform(_mon, IDLE, true)
	sounds.append({"kind": "cry", "species": SPECIES[_family], "form": 0})
	await stepped
	while playing(&"cry"):
		await stepped
	await _say(8, _professor)
	await _say(9, _professor)
	await _vanish(_mon)
	_mon = null
	await _slide(_professor, 0.0)
	_perform(_professor, THROWN, false)
	await _say(10, _professor)
	await _vanish(_professor)


func _burst() -> void:
	var file: NdsParticleFile = NdsParticleFile.open(files.unpacked(SPARKS, SPARKS_MEMBER))
	if file == null:
		return
	_sparks = NdsParticles.new(file, randi())
	_sparks_seen = NdsParticleView.new(_sparks)
	_open_view()
	_sparks_seen.look_through(Projection.create_orthogonal(-SPARKS_VIEW.x, SPARKS_VIEW.x, -SPARKS_VIEW.y, SPARKS_VIEW.y, 1.0, 1024.0), 0)
	_view.place(_sparks_seen)
	for kind: int in 3:
		_sparks.emit(kind, SPARKS_AT)


func _open_view() -> void:
	if _view != null:
		return
	_view = Gen5View.over(top, 1)
	_view.camera.set_orthogonal(HEIGHT, 1.0, 1024.0)
	_view.light(LIGHTS)
	_view.see_from(Transform3D(Basis.IDENTITY, Vector3.BACK))
	_view.still = true


func _ask_gender() -> void:
	_open_view()
	var row: Array = MODELS.get(data.id, MODELS[Gen5Layout.FIRST])
	var opening: Gen4ModelBody = _view.add(files, ARCHIVE, row[0], Array(row[1], TYPE_INT, &"", null))
	var turning: Gen4ModelBody = _view.add(files, ARCHIVE, row[0], Array(row[2], TYPE_INT, &"", null))
	turning.place.visible = false
	sound(&"SEQ_SE_OPEN2")
	for frame: int in range(0, Gen5View.length_of(opening), 2):
		Gen5View.pose(opening, frame)
		await stepped
	opening.place.visible = false
	turning.place.visible = true
	Gen5View.pose(turning, EVEN)
	while true:
		await _say(11)
		state.gender = await _choose_gender(turning)
		await _turn(turning, EVEN + (-TURNED if state.gender == MALE else TURNED))
		await _say(12 if state.gender == MALE else 13)
		if await _agrees():
			return
		await _turn(turning, EVEN)


func _choose_gender(body: Gen4ModelBody) -> int:
	var chosen: int = MALE
	await _turn(body, NEAR_BOY)
	while not pad.hit(PokeButton.A):
		var wanted: int = FEMALE if pad.hit(PokeButton.RIGHT) else MALE if pad.hit(PokeButton.LEFT) else chosen
		if wanted != chosen:
			chosen = wanted
			sound(&"SEQ_SE_SELECT1")
			await _turn(body, NEAR_BOY if chosen == MALE else NEAR_GIRL)
		await stepped
	sound(&"SEQ_SE_DECIDE2")
	await stepped
	return chosen


func _turn(body: Gen4ModelBody, to: int) -> void:
	while body.frame != to:
		Gen5View.pose(body, body.frame + clampi(to - body.frame, -2, 2))
		await stepped


func _introduce_friends() -> void:
	await _say(22, _professor)
	await _vanish(_professor)
	var cast: Array[Gen4Sprite] = _cast()
	await _open_band()
	for row: Array in [[CHEREN - 1, 23], [BIANCA - 1, 24], [0, 25]]:
		await _appear([cast[row[0]]], true)
		await _say(row[1])
	await _appear(cast, false)
	await _close_band()
	await _return_professor()


func _ask_rival() -> void:
	await _vanish(_professor)
	var cast: Array[Gen4Sprite] = _cast()
	await _open_band()
	await _appear(cast, true)
	await _say(23)
	await _say(24)
	state.rival_name = _texts[25]
	while true:
		await _dim()
		state.rival_name = await _type(Gen4NamingPage.Kind.RIVAL, state.rival_name)
		_set_up()
		_professor.visible = false
		cast = _cast()
		await _undim()
		await _open_band()
		await _appear(cast, true)
		await _say(29)
		if await _agrees():
			break
	await _appear(cast, false)
	await _close_band()
	await _return_professor()


func _return_professor() -> void:
	_professor.visible = true
	await _show_through(_professor, 1)


func _cast() -> Array[Gen4Sprite]: ## The player's place first; nobody shows yet.
	var out: Array[Gen4Sprite] = []
	var rows: Array = FRIENDS[_family].duplicate()
	if _family == Gen5Layout.FIRST:
		rows.remove_at(GIRL if state.gender == MALE else BOY)
	for row: Array in rows:
		var one: Gen4Sprite = top.sprite(Gen4Cells.open(files, ARCHIVE, row[0], row[1], row[2]), 0, Vector2i(row[4], FRIEND_Y), 1, out.size() + 2)
		one.palette = Gen4Palette.new(Gen4Palette.ROW)
		one.palette.load(files, ARCHIVE, row[3])
		one.visible = false
		out.append(one)
	return out


func _appear(cast: Array[Gen4Sprite], shown: bool) -> void:
	for part: int in range(0, LEVELS + 1, 2):
		for one: Gen4Sprite in cast:
			one.visible = one.visible or shown
			one.modulate.a = float(part if shown else LEVELS - part) / LEVELS
		await stepped
	for one: Gen4Sprite in cast:
		one.visible = shown


func _open_band() -> void: ## From its middle, two rows a frame.
	_band = top.layer(2)
	_band.visible = true
	_band.resize(BAND_WIDE, BLOCK)
	_band.load_tiles(files, ARCHIVE, BANDS[_family].x)
	var map: PackedInt32Array = Nds2d.screen(files.unpacked(ARCHIVE, BANDS[_family].y))["entries"]
	for half: int in range(1, (BAND_ROWS.y - BAND_ROWS.x) / 2 + 1):
		for row: int in [(BAND_ROWS.x + BAND_ROWS.y) / 2 - half, (BAND_ROWS.x + BAND_ROWS.y) / 2 + half - 1]:
			for block: int in 2:
				_band.copy_map(map, BLOCK, Rect2i(0, block * BLOCK + row, BLOCK, 1), Vector2i(block * BLOCK, row))
		if half % 2 == 0:
			await stepped
	await stepped


func _close_band() -> void: ## The rows that go do not all match those that came.
	for rows: Array in [[7, 16, 8, 15], [6, 14, 5, 13]]:
		for row: int in rows:
			_band.fill(Rect2i(0, row, BAND_WIDE, 1), 0)
		await stepped
	_band.visible = false
	_band = null


func _say(number: int, who: Gen5Sprite = null) -> void:
	_talk.tell(Gen4Text.filled(_texts[number], {0: state.player_name, 1: state.rival_name}))
	var past: int = 0
	while _talk.printing():
		past = 0 if _talk.waiting() else past + 2
		if who != null:
			who.puppet.eyes_shut = past % TALKING < TALKING / 2
		await stepped
	if who != null:
		who.puppet.eyes_shut = true


func _agrees() -> bool:
	_talk.choose([[_texts[19], 1], [_texts[20], 0]], {"area": MENU})
	while _talk.busy():
		await stepped
	return _talk.answer == 1


func _slide(who: Gen5Sprite, to: float) -> void:
	var at: float = ASIDE - to
	_rounds[who.puppet] = false
	while not is_equal_approx(at, to):
		at = move_toward(at, to, PACE)
		who.position.x = _spot(Vector3(at, 0.0, 0.0)).x
		if _rounds[who.puppet]:
			who.puppet.held = true
		await stepped


func _watch(puppet: Gen5Puppet, again: bool) -> void:
	puppet.ended = func() -> void:
		_rounds[puppet] = true
		if again:
			puppet.restart()


func _perform(who: Gen5Sprite, act: int, again: bool) -> void:
	who.puppet.held = false
	_watch(who.puppet, again)
	who.play(act)
	_rounds[who.puppet] = false
	_rest = REST.x + REST.y * (randi() % 5)


func _round_of(who: Gen5Sprite) -> void:
	while not _rounds.get(who.puppet, false):
		await stepped


func _vanish(who: Gen5Sprite) -> void:
	await _show_through(who, -1)
	who.visible = false


func _show_through(who: Gen5Sprite, way: int) -> void: ## In or out by its polygons' alpha.
	for part: int in range(0, OPAQUE, 4):
		who.modulate.a = float(part if way > 0 else OPAQUE - part) / OPAQUE
		await stepped
	who.modulate.a = 1.0


func _type(kind: Gen4NamingPage.Kind, first: String) -> String:
	var answer: Array[String] = []
	open(Gen5NamingPage.new(data, state, kind, first), func(given: Dictionary) -> void: answer.append(String(given.get("name", first))))
	while answer.is_empty():
		await stepped
	return answer[0]


func _dim() -> void:
	shade(0, DARK, SLOWNESS)
	await shaded()
	_view = null
	_sparks = null


func _undim() -> void:
	shade(DARK, 0, SLOWNESS)
	await shaded()
