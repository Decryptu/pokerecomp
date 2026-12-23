class_name Gen3OakSpeech
extends Gen3Scene # oak_speech.c: the controls guide, Pikachu's three pages, then Oak. Options: `text_speed`. [member result] is `{"player_name", "gender", "rival_name"}`.

const MUS_GUIDE: int = 323 # `MUS_NEW_GAME_INSTRUCT`.
const MUS_PIKACHU: int = 324
const MUS_EXIT: int = 325
const MUS_ROUTE24: int = 292
const SE_WARP_IN: int = 39
const NIDORAN: int = 29
const GUIDE_PAGES: int = 3
const GUIDE_TOPS: Array = [[7], [3, 10, 15], [3, 8, 13]] # Each page's windows, in cells.
const PIKACHU_PAGES: int = 3
const BAR_TEXT_END: int = 236
const GUIDE_CURSOR := Vector2i(230, 149)
const PIKACHU_CURSOR := Vector2i(226, 145)
const CURSOR_DELAY: int = 8
const CURSOR_SHIFT: Array[int] = [0, 1, 2, 1]
const PIKACHU_FRAME: int = 30
const EARS: Array = [[360, 0], [12, 1], [12, 0], [12, 1], [180, 0], [12, 1], [12, 0], [12, 1]] # `sPikachuIntro_PikachuEars_Anim`: frames and which picture.
const EYES: Array = [[300, 0], [8, 1], [8, 0], [8, 1], [180, 0], [8, 1], [8, 0], [8, 1]]
const BALL_AT := Vector2i(100, 66)
const NIDORAN_AT := Vector2i(96, 96)
const SHIFT: int = 60
const PICTURE_AT := Vector2i(88, 16)
const PICTURE_MIDDLE := Vector2i(120, 84) # What the last affine shrink holds still.
const PICTURE_CELLS := Vector2i(8, 12)
const PEOPLE: Dictionary = {"boy": ["boy_tiles", "boy_palette", 64], "girl": ["girl_tiles", "girl_palette", 64], "oak": ["oak_picture", "oak_palette", 96], "rival": ["rival_tiles", "rival_palette", 96]}
const SHRINK_EVERY: int = 20
const SHRINK_LAST: int = 96

var player_name: Variant = ""
var rival_name: Variant = ""
var gender: int = 0
var _assets: Gen3Assets
var _speed: int
var _task: Callable = _begin
var _timer: int = 0
var _page: int = 0
var _step_by: int = 0
var _guide: bool = true
var _pikachu: bool = false
var _words := Gen3Ramp.new() # The Pikachu page's text, in sixteenths.
var _box: Gen3SceneBox
var _menu: Gen3SceneMenu
var _naming: Gen3NamingScreen
var _ball: Gen3BallRelease
var _nidoran: bool = false
var _person: String = ""
var _alpha := Gen3Ramp.new()
var _shift: int = 0 # `gSpriteCoordOffsetX`: how far the picture and its platform stand aside.
var _platform: bool = false
var _named: bool = false # The player is; the rival is next.
var _only: StringName = &"" # What the fade reaches: everything, `page`, `back`, `box` or `person`.
var _delta: int = 256
var _white := 0
var _white_timer: int = 8
var _white_delay: int = 8
var _scale := Vector2i(256, 256)


func _init(game_data: GameData, options: Dictionary = {}) -> void:
	super(game_data)
	_assets = data.gen3_assets(&"new_game")
	_speed = text_speed(options)
	_words.value = 16
	_alpha.value = 16
	var male := Gen3Assets.from_runs({"font_normal": _assets.bytes("font_normal"), "font_normal_widths": _assets.bytes("font_normal_widths")})
	_box = Gen3SceneBox.dialogue(self, {"font": Gen3Font.new(male, engine)})
	_box.visible = false


func frame(held_buttons: Array[int], pressed_buttons: Array[int]) -> void:
	if _naming == null:
		super(held_buttons, pressed_buttons)
		return
	_naming.frame(held_buttons, pressed_buttons)
	sounds.append_array(_naming.take_sounds())
	if _naming.finished:
		_take_name(_naming.result["name"])
		_naming = null
		_shift = SHIFT
		_platform = true
		fade(0, 16, 0)
		_task = _confirm


func _step() -> void:
	if _box.visible:
		_box.frame(PokeButton.A in held or PokeButton.B in held, hit(PokeButton.A) or hit(PokeButton.B))
	_task.call()
	if _ball != null:
		_ball.step()
		_only = &"scene"
		shade = _ball.white
		shade_color = WHITE
	_words.tick()
	_step_alpha()


func _step_alpha() -> void: # `Task_SlowFadeIn` and `Task_SlowFadeOut`, which switch the platform halfway.
	if _alpha.done:
		return
	var before: int = _alpha.value
	_alpha.tick()
	if _alpha.value == 8 and before != 8:
		_platform = not _platform
	if _alpha.done and _alpha.value == 0:
		_platform = false


func _say(name: String, speed: int = -1) -> void:
	_box.start(filled(_assets.bytes(name), {1: player_name, 6: rival_name}), _speed if speed < 0 else speed)


func _wait() -> bool:
	_timer -= 1
	return _timer >= 0


func _begin() -> void:
	fade(0, 16, 0)
	music(MUS_GUIDE)
	_task = _read_guide


func _read_guide() -> void:
	if fading():
		return
	_step_by = 1 if hit(PokeButton.A) else -1 if hit(PokeButton.B) and _page > 0 else 0
	if _step_by == 0:
		return
	sound("select")
	if _page + _step_by < GUIDE_PAGES:
		_only = &"page"
		fade(-1, 0, 16, _paper())
	_task = _turn_guide


func _turn_guide() -> void:
	if fading():
		return
	if _page + _step_by < GUIDE_PAGES:
		_page += _step_by
		fade(-1, 16, 0, _paper())
		_task = _read_guide
	else:
		_only = &""
		fade(2, 0, 16)
		_task = _close_guide


func _close_guide() -> void:
	if not fading():
		_guide = false
		_timer = 32
		_task = _open_pikachu


func _open_pikachu() -> void:
	if _wait():
		return
	music(MUS_PIKACHU)
	_pikachu = true
	_page = 0
	clock = 0
	fade(2, 16, 0)
	_task = _read_pikachu


func _read_pikachu() -> void:
	if fading() or not _words.done:
		return
	var by: int = 1 if hit(PokeButton.A) else -1 if hit(PokeButton.B) and _page > 0 else 0
	if by == 0:
		return
	sound("select")
	_step_by = by
	if _page + by == PIKACHU_PAGES:
		music(MUS_EXIT)
		_timer = 24
		_task = _close_pikachu
	else:
		_words.start(16, 0, 0, 0, 2)
		_task = _turn_pikachu


func _turn_pikachu() -> void:
	if _words.done:
		_page += _step_by
		_words.start(0, 16, 0, 0, 2)
		_task = _read_pikachu


func _close_pikachu() -> void:
	if _timer > 0:
		_timer -= 1
		if _timer == 0:
			fade(2, 0, 16)
	elif not fading():
		_pikachu = false
		_timer = 80
		_task = _open_oak


func _open_oak() -> void:
	if _wait():
		return
	music(MUS_ROUTE24)
	_person = "oak"
	_platform = true
	fade(5, 16, 0)
	_timer = 80
	_task = _welcome


func _welcome() -> void:
	if not fading() and not _wait():
		_say("welcome")
		_task = _this_world


func _this_world() -> void:
	if _box.done():
		_say("this_is")
		_task = _release


func _release() -> void:
	if _box.done():
		_ball = Gen3BallRelease.new(self, _nidoran_picture(), BALL_AT, NIDORAN_AT)
		_task = _inhabited


func _inhabited() -> void:
	if _ball != null and _ball.done:
		_drop_ball(true)
	_timer += 1
	if _ball != null and _ball.clock == 31:
		_say("inhabited")
		cry(NIDORAN)
		_timer = 32
	if _nidoran and _timer >= 96 and _box.done():
		_say("study")
		_task = _recall


func _drop_ball(stays: bool) -> void:
	_nidoran = stays
	_ball = null
	_only = &""
	shade = 0


func _recall() -> void:
	if _box.done():
		_box.visible = false
		_nidoran = false
		_ball = Gen3BallRelease.new(self, _nidoran_picture(), BALL_AT, NIDORAN_AT, {"recall": true})
		_timer = 112
		_task = _about_yourself


func _about_yourself() -> void: # `Task_OakSpeech_TellMeALittleAboutYourself`'s two timers.
	if _timer == 48:
		_drop_ball(false)
	if not _wait():
		_say("and_you")
		_task = _oak_leaves


func _oak_leaves() -> void:
	if _box.done():
		_hide_person()
		_timer = 48
		_task = _ask_gender


func _hide_person() -> void:
	_box.visible = false
	_alpha.start(16, 0, 2)


func _show_person(name: String) -> void:
	_person = name
	_shift = 0
	_alpha.start(0, 16, 2, 0, 2)


func _ask_gender() -> void:
	if _alpha.done and not _wait():
		_person = ""
		_say("gender_question")
		_task = _open_gender_menu


func _open_gender_menu() -> void:
	if _box.done():
		_menu = Gen3SceneMenu.new(self, Rect2i(18, 9, 9, 4), [_assets.bytes("boy"), _assets.bytes("girl")])
		_task = _choose_gender


func _choose_gender() -> void:
	var choice: int = _menu.step()
	if choice < 0:
		return
	gender = choice
	_menu = null
	_box.visible = false
	_show_person(_player())
	_timer = 32
	_task = _ask_name


func _player() -> String:
	return "girl" if gender == 1 else "boy"


func _ask_name() -> void:
	if _alpha.done and not _wait():
		_say("name_question")
		_task = _leave_to_name


func _leave_to_name() -> void:
	if _box.done():
		fade(0, 0, 16)
		_task = _open_naming


func _open_naming() -> void:
	if fading():
		return
	_menu = null
	_box.visible = false
	if _named:
		rival_name = _assets.bytes("rival_0")
		_naming = Gen3NamingScreen.new(data, {"kind": "rival"})
	else:
		var row: String = "female_%d" if gender == 1 else "male_%d"
		var count: int = 0
		while _assets.has(row % count):
			count += 1
		player_name = _assets.bytes(row % (randi() % maxi(count, 1)))
		_naming = Gen3NamingScreen.new(data, {"kind": "player", "gender": gender})


func _take_name(typed: String) -> void:
	if typed == "":
		return
	if _named:
		rival_name = typed
	else:
		player_name = typed


func _confirm() -> void:
	if not fading():
		_say("rival_confirm" if _named else "so_its")
		_timer = 25
		_task = _open_confirm


func _open_confirm() -> void:
	if _box.done() and not _wait():
		_menu = Gen3SceneMenu.yes_no(self, Vector2i(2, 2))
		_task = _answer_confirm


func _answer_confirm() -> void:
	var choice: int = _menu.step()
	if choice == Gen3SceneMenu.NOTHING:
		return
	_menu = null
	if choice == Gen3SceneMenu.CANCEL:
		sound("select")
	if choice != 0:
		_task = _ask_rival_again if _named else _leave_to_name
		return
	_timer = 40
	if _named:
		_say("rival_remember")
		_task = _rival_leaves
	else:
		_hide_person()
		_task = _player_leaves


func _player_leaves() -> void:
	if not _alpha.done:
		return
	_person = ""
	if not _wait():
		_show_person("rival")
		_task = _ask_rival


func _ask_rival() -> void:
	if _alpha.done:
		_say("rival_question")
		_named = true
		_task = _move_rival


func _move_rival() -> void:
	if not _box.done():
		return
	if _shift < SHIFT:
		_shift += 2
	else:
		_open_names()


func _open_names() -> void: # `PrintNameChoiceOptions`.
	var names: Array = [_assets.bytes("new_name")]
	while _assets.has("rival_%d" % (names.size() - 1)):
		names.append(_assets.bytes("rival_%d" % (names.size() - 1)))
	_menu = Gen3SceneMenu.new(self, Rect2i(2, 2, 12, 10), names, {"wrap": true})
	_task = _choose_rival


func _ask_rival_again() -> void:
	_open_names()
	_say("rival_again", 0)


func _choose_rival() -> void:
	var choice: int = _menu.step()
	if choice == 0:
		fade(0, 0, 16)
		_task = _open_naming
	elif choice > 0:
		_menu = null
		rival_name = _assets.bytes("rival_%d" % (choice - 1))
		_task = _confirm


func _rival_leaves() -> void:
	if _box.done():
		_hide_person()
		_task = _player_returns


func _player_returns() -> void:
	if not _alpha.done:
		return
	_person = ""
	if not _wait():
		_show_person(_player())
		_task = _lets_go


func _lets_go() -> void:
	if _alpha.done:
		_say("ready")
		_timer = 30
		_task = _start_shrink


func _start_shrink() -> void:
	if _box.done() and not _wait():
		fade_music(4)
		_only = &"back"
		fade(4, 0, 16)
		_timer = 0
		_task = _shrink


func _shrink() -> void: # `Task_OakSpeech_ShrinkPlayerPic`, with the two fades and the whitening beside it.
	_step_white()
	if _only == &"back" and not fading():
		_only = &"box"
		fade(0, 0, 16)
	_timer += 1
	if _timer % SHRINK_EVERY != 0:
		return
	if _timer == SHRINK_EVERY * 2:
		play(SE_WARP_IN)
	_scale = Vector2i(_delta - 8, _delta - 32 - 16)
	_delta -= 32
	if _delta <= SHRINK_LAST:
		_timer = 36
		_task = _darken


func _step_white() -> void: # `Task_OakSpeech_FadePlayerPicWhite`.
	if _white_timer > 0:
		_white_timer -= 1
	elif _white < 16:
		_white_delay = maxi(_white_delay - 1, 0)
		_white_timer = _white_delay
		_white = _white + 1 if _white < 14 else 16


func _darken() -> void:
	_step_white()
	if _timer > 0:
		_timer -= 1
		if _timer == 0:
			_only = &"person"
			fade(2, 0, 16)
	elif not fading():
		finish({"player_name": plain(player_name), "gender": gender, "rival_name": plain(rival_name)})


func _paper() -> int:
	var palettes: PackedByteArray = shared.bytes("window_palettes")
	return palettes.decode_u16(0x5E) if palettes.size() > 0x5E else WHITE


func _nidoran_picture() -> Image:
	return Gen3Pictures.mon(data, {"species": NIDORAN})


func picture() -> Image:
	if _naming != null:
		return _naming.picture()
	if _guide:
		return _draw_guide()
	if _pikachu:
		return _draw_pikachu()
	return _draw_oak(Gen3Canvas.new())


func _text_colors() -> PackedInt32Array:
	return colors_of("text_palette", ui)


func _draw_guide() -> Image:
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(_paper()))
	canvas.draw(cached(["guide", _page], _guide_page), Vector2i.ZERO)
	if _only == &"page":
		canvas.fade(shade, shade_color)
	canvas.draw(cached(["bar", _page], func() -> Image: return _bar("controls" if _page == 0 else "", "next" if _page == 0 else "next_back", true)), Vector2i.ZERO)
	_draw_cursor(canvas, GUIDE_CURSOR, shade if _only == &"page" else 0)
	return canvas.image if _only == &"page" else shaded(canvas)


func _guide_page() -> Image:
	var canvas := Gen3Canvas.new(0)
	var colors: PackedInt32Array = colors_of("oak_palettes", _assets)
	if _page == 0:
		canvas.draw(Gen3Canvas.tilemap(_assets.bytes("guide_tiles"), _filled_map(5, 16, 0x3000), colors, Vector2i(5, 16)), Vector2i(8, 24))
	else:
		canvas.draw(Gen3Canvas.tilemap(_assets.bytes("guide_tiles"), _assets.bytes("guide_map_%d" % _page), colors, Vector2i(5, 16)), Vector2i(8, 24))
	for index: int in GUIDE_TOPS[_page].size():
		var name: String = "guide_intro" if _page == 0 else "guide_%d" % (index + (_page - 1) * 3)
		write(canvas.image, Vector2i(2 if _page == 0 else 54, int(GUIDE_TOPS[_page][index]) * 8), _assets.bytes(name), _text_colors(), [1, 2], {"line": 15})
	return canvas.image


func _filled_map(columns: int, rows: int, entry: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(columns * rows * 2)
	for index: int in columns * rows:
		out.encode_u16(index * 2, entry)
	return out


func _bar(title: String, right: String, rules: bool) -> Image: # `CreateTopBarWindowLoadPalette`, and the guide's rules in the same palette.
	var canvas := Gen3Canvas.new(0)
	var colors: PackedInt32Array = Gen3Canvas.colors(shared.bytes("window_palettes").slice(0x40, 0x60))
	canvas.fill(Rect2i(0, 0, 240, 16), colors[15])
	if rules:
		for row: Array in [[2, 0xD002], [19, 0xD00E]]:
			canvas.draw(Gen3Canvas.tilemap(_assets.bytes("guide_tiles"), _filled_map(30, 1, int(row[1]) & 0x3FF), colors, Vector2i(30, 1)), Vector2i(0, int(row[0]) * 8))
	if title != "":
		write(canvas.image, Vector2i(4, 1), _assets.bytes(title), colors, [1, 2], {"style": Gen3Font.NARROW})
	var words := Gen3Canvas.new(0)
	var width: int = write(words.image, Vector2i.ZERO, _assets.bytes(right), colors, [1, 2], {"style": Gen3Font.SMALL})
	canvas.draw(words.image, Vector2i(BAR_TEXT_END - width, 1))
	return canvas.image


func _draw_cursor(canvas: Gen3Canvas, at: Vector2i, faded: int = 0) -> void: # `CreateTextCursorSprite`.
	var sheet: Image = cached("cursor", func() -> Image: return Gen3Canvas.tiles(shared.bytes("cursor_tiles"), colors_of("cursor_palette"), 2))
	centered(canvas, tinted("cursor", sheet, faded, shade_color), at + Vector2i(3, 4 + CURSOR_SHIFT[clock / (CURSOR_DELAY + 1) & 3]))


func _draw_pikachu() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(map_image("pikachu_map", "guide_tiles", colors_of("oak_palettes", _assets), Vector2i(30, 18), {"assets": _assets}), Vector2i(0, 16))
	canvas.draw(cached(["bar_pikachu", _page], func() -> Image: return _bar("", "next" if _page == 0 else "next_back", false)), Vector2i.ZERO)
	var words: Image = cached(["pikachu", _page], func() -> Image:
		var page: Image = Image.create_empty(224, 120, false, Image.FORMAT_RGBA8)
		write(page, Vector2i(3, 5), _assets.bytes("pikachu_%d" % _page), _text_colors(), [2, 3], {"line": 14})
		return page)
	canvas.draw(thinned(["pikachu", _page], words, _words.value), Vector2i(8, 32))
	_draw_cursor(canvas, PIKACHU_CURSOR)
	var bob: int = clock / PIKACHU_FRAME & 1
	for part: Array in [["pikachu_ears", Vector2i(0, 1 + bob), _scripted(EARS), Vector2i(32, 16)], ["pikachu_body", Vector2i(0, 1), bob, Vector2i(32, 32)], ["pikachu_eyes", Vector2i(16, 9 + bob), _scripted(EYES), Vector2i(16, 8)]]:
		var size: Vector2i = part[3]
		var sheet: Image = cached(part[0], func() -> Image: return Gen3Canvas.tiles(_assets.bytes(part[0]), colors_of("pikachu_palette", _assets), size.x / 8))
		canvas.draw(sheet, part[1], Rect2i(0, int(part[2]) * size.y, size.x, size.y))
	return shaded(canvas)


func _scripted(script: Array) -> int:
	var total: int = 0
	for row: Array in script:
		total += int(row[0])
	var at: int = clock % total
	for row: Array in script:
		at -= int(row[0])
		if at < 0:
			return int(row[1])
	return 0


func _draw_oak(canvas: Gen3Canvas) -> Image:
	canvas.draw(map_image("oak_map", "oak_tiles", colors_of("oak_palettes", _assets), Vector2i(30, 20), {"assets": _assets, "stride": 32}), Vector2i.ZERO)
	if _platform:
		var platform: Image = cached("platform", _platform_picture)
		canvas.draw(thinned("platform", platform, _alpha.value), Vector2i(72 + _shift, 96))
	if _only == &"back":
		canvas.fade(shade, shade_color)
	elif _only in [&"box", &"person"]:
		canvas.fill(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Gen3FieldVram.rgba(BLACK))
	if _person != "":
		_draw_person(canvas)
	if _only == &"scene":
		canvas.fade(shade, shade_color)
	if _nidoran:
		centered(canvas, _nidoran_picture(), NIDORAN_AT)
	if _ball != null:
		_ball.draw(canvas)
	return _draw_windows(canvas)


func _draw_windows(canvas: Gen3Canvas) -> Image:
	if _only == &"person":
		return canvas.image
	if _only != &"box":
		_box.draw(canvas)
	elif shade < 16:
		var layer := Gen3Canvas.new(0)
		_box.draw(layer)
		canvas.draw(tinted("box", layer.image, shade, BLACK), Vector2i.ZERO)
	if _menu != null:
		_menu.draw(canvas)
	return shaded(canvas) if _only == &"" else canvas.image


func _platform_picture() -> Image: # Three 32x32 sprites side by side.
	var out: Image = Image.create_empty(96, 32, false, Image.FORMAT_RGBA8)
	var sheet: Image = Gen3Canvas.tiles(_assets.bytes("platform"), colors_of("platform_palette", _assets), 4)
	for index: int in 3:
		out.blit_rect(sheet, Rect2i(0, index * 32, 32, 32), Vector2i(index * 32, 0))
	return out


func _draw_person(canvas: Gen3Canvas) -> void:
	var image: Image = cached(["person", _person], func() -> Image:
		var row: Array = PEOPLE[_person]
		var palette := PackedByteArray()
		palette.resize(0x200)
		for at: int in 0x40:
			palette[int(row[2]) * 2 + at] = _assets.bytes(row[1])[at]
		var map := PackedByteArray(range(PICTURE_CELLS.x * PICTURE_CELLS.y))
		return Gen3Canvas.tilemap8(_assets.bytes(row[0]), map, Gen3Canvas.colors(palette), PICTURE_CELLS))
	if _alpha.value < 16:
		image = thinned(["person", _person], image, _alpha.value)
	if _white > 0:
		image = tinted(["person", _person], image, _white, WHITE)
	if _only == &"person":
		image = tinted(["dark", _person], image, shade, BLACK)
	var at: Vector2i = PICTURE_AT
	if _scale.x < 256:
		image = Gen3Canvas.scaled(image, image.get_size() * _scale / 256)
		at = PICTURE_MIDDLE + (PICTURE_AT - PICTURE_MIDDLE) * _scale / 256
	canvas.draw(image, at + Vector2i(_shift, 0))
