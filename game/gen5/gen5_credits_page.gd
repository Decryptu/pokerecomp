class_name Gen5CreditsPage
extends Gen5StoryPage

## The credits (`staff_roll.c`): a list of names that go up both screens and of titles that fade, over the land in Black and White and between
## pictures of the journey in the sequels.

const ARCHIVE: StringName = &"the_end"
const LOGO: StringName = &"titledemo"
const NOTICES: StringName = &"copyright"
const LIST: int = 1
const LINE: int = 16 ## Bytes: a text, a wait or a height, what to do, its argument, a colour, a font, how it is aligned, and two parts of its x.
const NO_TEXT: int = 0xFFFF
const WHITES: Array[StringName] = [RomRegistry.WHITE, RomRegistry.WHITE2] ## Theirs are on white.
const SONG: int = 1016 ## Black and White's; in the sequels it plays already.
const SONG_FADE: int = 64
enum Do { LINE, TITLE, CLEAR, GO, STOP, END, YIELD }
enum First { SCENE = 7, NO_SCENE, SEE, LINE_AT } ## What follows, in Black and White
enum Second { LINE_AT = 7, PICTURE, LAST_PICTURE } ## and in the sequels.
enum { READ, WAIT, FADE_IN, FADE_OUT, OVER }
const FADING: int = 4 ## Sixteenths a frame.
const CUT: int = 6 ## Frames of a wipe.

const SCENE: Dictionary[StringName, Array] = {RomRegistry.BLACK: [6, 7, 8], RomRegistry.WHITE: [9, 10, 11]}
const SCENE_VIEW: float = 19.96
const SCENE_LIT: float = 1.0 / 16.0 ## Sixteenths of its light a frame.
const VIEWS: Dictionary[StringName, Array] = { ## Where the camera goes, and at what it looks.
	RomRegistry.BLACK: [
		[Vector3(0.8987, 23.166, 10.3315), Vector3(0.0, 30.4553, 0.0)], [Vector3(0.3994, 23.3657, 15.4241), Vector3(0.0, 30.4553, 0.0)],
		[Vector3(-1.2981, 27.26, 19.1187), Vector3(0.0, 30.4553, 0.0)], [Vector3(-1.7974, 39.0427, 31.3008), Vector3(7.8884, 30.4553, 0.0)],
		[Vector3(-15.7769, 36.8459, 19.9175), Vector3(60.012, 26.561, 31.5537)], [Vector3(-4.1938, 38.144, 22.1143), Vector3(48.6287, 24.1646, -10.1851)],
		[Vector3(-4.4934, 46.332, 22.8132), Vector3(234.2563, 37.7446, 0.0)],
	],
	RomRegistry.WHITE: [
		[Vector3(1.7974, 19.072, 0.5459), Vector3(0.0, 30.4553, 0.0)], [Vector3(0.3994, 29.4568, 11.8293), Vector3(0.0, 30.4553, 0.0)],
		[Vector3(-9.5859, 37.0457, 13.0276), Vector3(43.9355, 30.4553, 0.0)], [Vector3(-2.1968, 37.5449, 33.5974), Vector3(11.6829, 30.4553, 0.0)],
		[Vector3(-15.7769, 39.0427, 19.9175), Vector3(60.012, 26.561, 31.5537)], [Vector3(-4.6931, 37.8445, 22.8132), Vector3(48.6287, 24.1646, -10.1851)],
		[Vector3(-5.2922, 36.2468, 45.2803), Vector3(466.0164, 29.5566, -10.1851)],
	],
}

const PICTURES: int = 21 ## The first of the pictures' files: colours, tiles and map for a boy, then for a girl, then the other version's.
const PICTURE_FILES: int = 3
const PICTURE_STRIDE: int = 12
const LOADING: int = 10 ## Frames from the command to the picture.
const LAST_PICTURES: Dictionary[StringName, Array] = { ## Colours, tiles and map; then tiles, cells, movement and colours of who comes with it.
	RomRegistry.BLACK2: [[10, 11, 12], [7, 8, 9, 6]], RomRegistry.WHITE2: [[17, 18, 19], [14, 15, 16, 13]],
}
const PICTURE_TOP: int = 3
const NOTICE_PAGES: Array[Vector2i] = [Vector2i(7, 8), Vector2i(1, 2)]
const NOTICE_SHOWN: int = 200

var state: Gen5State
var _skippable: bool
var _white: bool
var _list: PackedByteArray
var _texts: PackedStringArray
var _rolls: Array[Gen5CreditsRoll] = []
var _lines: Array[Gen5CreditsRoll.Line] = []
var _palette := Gen4Palette.new(Gen4Palette.ROW)
var _at: int = 0
var _doing: int = READ
var _left: int = 0
var _light: int = 0
var _titled: Array[int] = [] ## The screens whose titles fade.
var _going: bool = false
var _speed: int = 1

var _view: Gen5View
var _lit: float = 0.0
var _from: int = 0
var _way: Array[Vector2i] = [] ## Each to a view, in so many frames.
var _gone: int = 0
var _picture: Picture


class Picture extends RefCounted: ## One that comes, stays and goes.
	var parts: Array[CanvasItem] = []
	var frame: int = -LOADING
	var fading: int
	var staying: int


func _init(game_data: GameData, game_state: Gen5State, skippable: bool = false) -> void: ## [param skippable]: seen before.
	super(game_data)
	state = game_state
	_skippable = skippable
	_white = data.id in WHITES
	var second: bool = Gen5Layout.family(data.id) == Gen5Layout.SECOND
	_list = files.unpacked(ARCHIVE, LIST)
	_texts = data.gen4_names(&"credits")
	_palette.load(files, ARCHIVE, 20 if second else 12)
	for screen: int in 2:
		var surface: Gen4Surface = [top, bottom][screen]
		_plain(surface)
		_rolls.append(Gen5CreditsRoll.new(_lines, screen, _palette))
		surface.add_child(_rolls[screen])


func _plain(surface: Gen4Surface) -> void:
	surface.colours.set_colour(0, Color.WHITE if _white else Color.BLACK)


func _tell() -> void:
	var second: bool = Gen5Layout.family(data.id) == Gen5Layout.SECOND
	if not second:
		music(SONG)
	await wait(20 if second else 41)
	top.colours.load(files, LOGO, 2)
	var logo: Gen4Layer = paint(top, 3, LOGO, 0, 1)
	_plain(top)
	logo.modulate.a = 0.0
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = 0
	if second:
		await _show_logo(logo)
		await wait(130)
	else:
		await _throw_logo(logo)
	top.drop(3)
	while _doing != OVER:
		if second and _skippable and pad.hit(PokeButton.START):
			break
		if not second and _skippable:
			_speed = 4 if pad.down(PokeButton.A) or pad.down(PokeButton.B) else 1
		for _frame: int in 2:
			_tick()
			if _doing == OVER:
				break
		await stepped
	if not second:
		sounds.append({"kind": "fade_out_music", "frames": SONG_FADE})
	await _wipe(true)
	if second and _doing == OVER:
		for page: Vector2i in NOTICE_PAGES:
			await _notice(page)
	finish()


func _show_logo(logo: Gen4Layer) -> void:
	for frame: int in range(0, 138, 2):
		logo.modulate.a = float(frame * LEVELS / 138) / LEVELS
		await stepped
	logo.modulate.a = 1.0
	await wait(200)
	for frame: int in range(0, 138, 2):
		logo.modulate.a = 1.0 - float(frame * LEVELS / 138) / LEVELS
		await stepped


func _throw_logo(logo: Gen4Layer) -> void: ## It falls into place, and comes out again.
	for part: int in range(2, LEVELS, 4):
		logo.modulate.a = float(part) / LEVELS
		top.stretch(3, Vector2.ONE * (8 - part / 2))
		await stepped
	logo.modulate.a = 1.0
	top.stretch(3, Vector2.ONE)
	await wait(166)
	for part: int in range(2, LEVELS, 4):
		logo.modulate.a = 1.0 - float(part) / LEVELS
		top.stretch(3, Vector2.ONE * (part / 2 + 1))
		await stepped


func _wipe(out: bool) -> void:
	var dark: int = WHITE if _white else DARK
	fade(0 if out else dark, dark if out else 0, CUT / 2, 1)
	await shaded()


func _notice(page: Vector2i) -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.clear()
		_plain(surface)
	top.colours.load(files, NOTICES, 0)
	var layer: Gen4Layer = paint(top, 1, NOTICES, page.x, page.y)
	layer.repaint(Rect2i(0, 0, 32, 24), 2 if _white else 1)
	_plain(top)
	await _wipe(false)
	await wait(NOTICE_SHOWN)
	await _wipe(true)


func _tick() -> void: ## A frame.
	if _doing == READ:
		while not _obey():
			_at += 1
		_at += 1
	match _doing:
		WAIT:
			if _left <= 0:
				_left = 0
				_doing = READ
			else:
				_left -= _speed
		FADE_IN, FADE_OUT:
			_fade_titles()
	if _going:
		for line: Gen5CreditsRoll.Line in _lines:
			line.down -= _speed
		while not _lines.is_empty() and _lines[0].down <= -Gen5CreditsRoll.TALL:
			_lines.pop_front()
	for roll: Gen5CreditsRoll in _rolls:
		roll.queue_redraw()
	if _view != null:
		_move_scene()
	if _picture != null:
		_move_picture()


func _field(line: int, at: int) -> int:
	return _list.decode_u16(line * LINE + at)


func _command(line: int) -> int:
	return _list[line * LINE + 6]


func _wait_for(frames: int) -> void:
	_left = frames
	_doing = WAIT


func _obey() -> bool: ## Whether that is all for this frame.
	var line: int = _at
	var argument: int = _list[line * LINE + 7]
	match _command(line):
		Do.LINE:
			if _field(line, 0) == NO_TEXT:
				_wait_for(_field(line, 4))
				return true
			_left = _field(line, 4) if _left == 0 else _left
			_write(line, Gen5CreditsRoll.BELOW)
			if _command(line + 1) == Do.LINE and _field(line + 1, 4) == 0:
				return false
			_doing = WAIT
			return true
		Do.TITLE:
			var down: int = _field(line, 4)
			_write(line, down if down < 256 else down - 256 + Gen5CreditsRoll.UPPER)
			_doing = FADE_IN
			_titled.append(0 if down < 256 else 1)
			return _command(line + 1) != Do.TITLE
		Do.CLEAR:
			_doing = FADE_OUT
			return true
		Do.GO, Do.STOP:
			_going = _command(line) == Do.GO
			return false
		Do.END:
			_doing = OVER
			return true
		Do.YIELD:
			return true
	return _obey_first(line, argument) if Gen5Layout.family(data.id) == Gen5Layout.FIRST else _obey_second(line, argument)


func _obey_first(line: int, argument: int) -> bool:
	match _command(line):
		First.SCENE:
			if not _skippable:
				_open_scene()
		First.NO_SCENE:
			_view = null
		First.SEE:
			_way.append(Vector2i(argument, _field(line, 4)))
		First.LINE_AT:
			_write_at(line + argument)
	return true


func _obey_second(line: int, argument: int) -> bool:
	match _command(line):
		Second.LINE_AT:
			_write_at(line + argument)
			return true
		Second.PICTURE, Second.LAST_PICTURE:
			if not _skippable:
				_open_picture(line, argument)
	return false


func _write_at(line: int) -> void: ## The version's own name, one of two beyond the end.
	line += 1 if _white else 0
	_write(line, Gen5CreditsRoll.BELOW)
	_wait_for(_field(line, 4))


func _write(line: int, down: int) -> void:
	var x: int = _list.decode_s16(line * LINE + 12) + _list.decode_s16(line * LINE + 14)
	var colour: int = _list[line * LINE + 8]
	if _white and colour < 2:
		colour += 2
	var small: bool = _list[line * LINE + 9] != 0
	var font: Gen4Font = Gen5Font.of(data, Gen5Font.MEDIUM if small else Gen5Font.NORMAL)
	_lines.append(Gen5CreditsRoll.Line.new(font, _texts[_field(line, 0)], colour, _field(line, 10), x, down + (2 if small and down == Gen5CreditsRoll.BELOW else 0)))


func _fade_titles() -> void:
	_light += FADING * _speed
	for screen: int in _titled:
		var part: float = minf(_light, LEVELS) / LEVELS
		_rolls[screen].modulate.a = part if _doing == FADE_IN else 1.0 - part
	if _light < LEVELS:
		return
	if _doing == FADE_OUT:
		for index: int in range(_lines.size() - 1, -1, -1):
			if _lines[index].screen() in _titled:
				_lines.remove_at(index)
		for screen: int in _titled:
			_rolls[screen].modulate.a = 1.0
		_titled.clear()
	_light = 0
	_doing = READ


func _open_scene() -> void:
	var members: Array = SCENE[data.id]
	_view = Gen5View.over(top, 2, SCENE_VIEW)
	_view.light(Gen5View.CROSSED)
	_view.camera.near = 1.0
	_view.camera.far = 1024.0
	_view.add(files, ARCHIVE, members[0], [members[1], members[2]] as Array[int])
	_view.look(VIEWS[data.id][0][0], VIEWS[data.id][0][1])
	_shine()


func _shine() -> void: ## Out of the colour the names are on.
	_view.modulate.a = clampf(_lit, 0.0, LEVELS) / LEVELS


func _move_scene() -> void:
	if _lit < LEVELS:
		_lit += SCENE_LIT * _speed
		_shine()
	if _way.is_empty():
		return
	var part: float = minf(float(_gone) / maxi(_way[0].y, 1), 1.0)
	var from: Array = VIEWS[data.id][_from]
	var to: Array = VIEWS[data.id][_way[0].x]
	_view.look(from[0].lerp(to[0], part), from[1].lerp(to[1], part))
	_gone += _speed
	if part >= 1.0:
		_from = _way.pop_front().x
		_gone = 0


func _open_picture(line: int, number: int) -> void:
	_picture = Picture.new()
	_picture.fading = _list.decode_s16(line * LINE + 12)
	_picture.staying = _field(line, 4)
	var last: bool = _command(line) == Second.LAST_PICTURE
	var first: int = PICTURES + number * PICTURE_STRIDE + (PICTURE_FILES * 2 if _white else 0) + (PICTURE_FILES if state.gender == 1 else 0)
	var members: Array = LAST_PICTURES[data.id][0] if last else [first, first + 1, first + 2]
	var surface: Gen4Surface = top if last or _field(line, 10) == PICTURE_TOP else bottom
	surface.colours.load(files, ARCHIVE, members[0])
	_plain(surface)
	var ground: Gen4Layer = paint(surface, 0, ARCHIVE, members[1], members[2], 2)
	ground.visible = true
	_picture.parts.append(ground)
	if last:
		var who: Array = LAST_PICTURES[data.id][1]
		var actor: Gen4Sprite = surface.sprite(Gen4Cells.open(files, ARCHIVE, who[0], who[1], who[2]), 0, Gen4Surface.SIZE / 2, 1)
		actor.palette = Gen4Palette.new(Gen4Palette.ROW)
		actor.palette.load(files, ARCHIVE, who[3])
		actor.speed = Gen5View.FRAMES
		_picture.parts.append(actor)
	_move_picture()


func _move_picture() -> void:
	_picture.frame += 1
	var out: int = _picture.frame - _picture.fading - _picture.staying
	var part: int = clampi(_picture.frame * LEVELS / _picture.fading if out <= 0 else LEVELS - out * LEVELS / _picture.fading, 0, LEVELS)
	for thing: CanvasItem in _picture.parts:
		thing.modulate.a = float(part) / LEVELS
	if out > _picture.fading:
		for thing: CanvasItem in _picture.parts:
			thing.visible = false
		_picture = null


func step(now: Gen4Pad) -> void:
	super(now)
	if _view != null:
		_view.step()


func close() -> void:
	_view = null
	super()
