class_name Gen3TeachyTvScreen
extends Gen3MenuScreen # teachy_tv.c: the programme list, and the Poké Dude's show around each lesson. Option `lesson` comes back to the show after its battle or its bag.

enum Lesson { BATTLE, STATUS, MATCHUPS, CATCHING, TMS, REGISTER }

const FIGHTS: int = 4 # The lessons fought rather than shown in the bag.
const TM_CASE: int = 364
const MENU_MUSIC: int = 346
const SHOW_MUSIC: int = 272
const HOST: int = 90 # `OBJ_EVENT_GFX_TEACHY_TV_HOST`.
const GRASS: int = 4 # `FLDEFF_TALL_GRASS`.
const FACE_SOUTH: int = 0
const FACE_EAST: int = 3
const GO_NORTH: int = 5
const GO_WEST: int = 6
const GO_EAST: int = 7
const TELEVISION := Rect2i(2, 1, 26, 12) # What the set shows, in cells.
const LIT := Rect2i(28, 12, 184, 88) # `WIN0` behind the list, whose noise is five sixteenths darker.
const LIST_AT := Vector2i(32, 8)
const ROW: int = 14
const ROWS: int = 6
const TEXT_AREA := Rect2i(16, 120, 208, 32)
const BANK: int = 48 # The windows' colours in the set's palette.
const PAPER: int = 12
const NOISE_TILE: int = 0x1F
const ARROWS: Dictionary = {"up": Vector2i(120, 12), "down": Vector2i(120, 100)}
const CARD := Rect2i(20, 10, 8, 2) # THE END.
const ROUTE_1 := Vector2i(3, 19)
const MEADOW := Rect2i(8, 6, 16, 9) # The blocks of it he stands in.
const CENTER := Vector2i(120, 56)
const FAR_LEFT: int = 8
const INDOORS := Vector2i(-16, 40) # The meadow's scroll before he walks into it.
const IN_GRASS := Vector2i(32, -8)
const INTRODUCTION: Array[StringName] = [&"_tune", &"_show_title", &"_walk_in", &"_read", &"_read", &"_introduce", &"_read", &"_turn_page"]
const WALK: Array[StringName] = [&"_into_grass", &"_go_up", &"_go_right"]
const CONCLUSION: Array[StringName] = [&"_begin_lesson", &"_conclude", &"_read", &"_turn_page", &"_turn_left", &"_go_left", &"_show_card", &"_sign_off"]

var lesson: int = Lesson.BATTLE
var list: Gen3ListMenu
var _programmes: Array[int] = [0, 1, 2, 3, 4, 5]
var _script: Array[StringName] = []
var _at: int = 0
var _timer: int = 0
var _noise := PackedByteArray() # A flip for each cell of the noise, empty while the set shows something.
var _title_up: bool = false
var _card_up: bool = false
var _scroll: Vector2i = INDOORS
var _block := Vector2i(0, 3) # `grassAnimCounterLo` and `Hi`.
var _drift := Vector2i.ZERO # What the grass moves by as the meadow scrolls under him.
var _host := Gen3SpriteAnim.new()
var _host_at: Vector2i = Vector2i.ZERO
var _host_up: bool = false
var _tufts: Array[Dictionary] = []
var _text: Gen3Printer
var _assets: Gen3Assets
var _colors := PackedInt32Array()
var _pictures: Dictionary = {}


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	help_for = Gen3HelpTopics.Context.BAG
	_assets = data.gen3_assets(&"teachy_tv")
	_colors = Gen3Canvas.colors(_assets.bytes("palette"))
	_colors.resize(BANK + 16)
	_colors[0] = Gen3FieldVram.rgba(0)
	_host.anims = _graphics().get("anims", [])
	_host.images = _graphics().get("images", [])
	_text = Gen3Printer.new(font, TEXT_AREA.size, _colors.slice(BANK), [1, 3, PAPER], {"style": Gen3Font.MALE, "line": 15, "top": Vector2i(0, 1), "arrow": Gen3Printer.arrow_frames(data, engine, _colors.slice(BANK))})
	if not events.bag.has(TM_CASE, 1):
		_programmes = _programmes.slice(0, FIGHTS)
	list = Gen3ListMenu.new(_programmes.size() + 1, ROWS, options.get("place", Vector2i.ZERO))
	if options.has("lesson"):
		_come_back(int(options["lesson"]))
	else:
		sounds.append({"kind": "music", "id": MENU_MUSIC})
		_make_noise()
		fade_in(_choose)


func _graphics() -> Dictionary:
	return data.world_object_graphics(HOST)


func _come_back(watched: int) -> void: # `TeachyTvSetupPostBattleWindowAndObj`.
	lesson = watched
	_script = _scenes()
	_at = _script.find(&"_conclude")
	_place_host(CENTER, FACE_SOUTH)
	if lesson < FIGHTS:
		_scroll = IN_GRASS
		_block = Vector2i(3, 0)
		sounds.append({"kind": "music", "id": SHOW_MUSIC})
	_rustle(CENTER, true)
	fade_in(_play)


func _scenes() -> Array[StringName]:
	return INTRODUCTION + WALK + CONCLUSION if lesson < FIGHTS else INTRODUCTION + CONCLUSION


func _make_noise() -> void: # `TeachyTvBg2AnimController`.
	_noise.resize(TELEVISION.size.x * TELEVISION.size.y)
	for cell: int in _noise.size():
		_noise[cell] = events.random.next() & 3


func animate() -> void:
	if not _noise.is_empty():
		_make_noise()


func frame(held_keys: Array[int], pressed_keys: Array[int]) -> void: # The sprites run after the tasks.
	super(held_keys, pressed_keys)
	if finished:
		return
	_host.animate()
	for tuft: Dictionary in _tufts:
		_sway(tuft)
	_tufts = _tufts.filter(func(tuft: Dictionary) -> bool: return not bool(tuft.get("gone", false)))


func _choose() -> void: # `TeachyTvOptionListController`.
	if PokeButton.SELECT in pressed and bool(options.get("registered", false)) or PokeButton.B in pressed:
		_switch_off()
	elif PokeButton.A in pressed:
		if list.at() == _programmes.size():
			_switch_off()
			return
		sound("select")
		lesson = _programmes[list.at()]
		_script = _scenes()
		_at = 0
		_timer = 0
		task(_play)
	else:
		_move_cursor()


func _switch_off() -> void:
	sound("select")
	leave({"action": "cancel"})


func _move_cursor() -> void: # LEFT and RIGHT go a whole window.
	var step: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
	var side: int = int(PokeButton.RIGHT in repeated) - int(PokeButton.LEFT in repeated)
	var moved: bool = step != 0 and list.move(step)
	if step == 0 and side != 0:
		for row: int in list.shown:
			moved = list.move(side) or moved
	if moved:
		sound("select")


func _play() -> void: # `TeachyTvRenderMsgAndSwitchClusterFuncs`.
	if PokeButton.B not in pressed:
		call(_script[_at])
		return
	_tufts.clear()
	_place_host(Vector2i.ZERO, FACE_SOUTH)
	_text.start("")
	_card_up = false
	_timer = 0
	task(_sign_off)


func _next() -> void:
	_timer = 0
	_at += 1


func _tune() -> void:
	_timer += 1
	if _timer > 63:
		_noise = PackedByteArray()
		_title_up = true
		_place_host(Vector2i(FAR_LEFT, CENTER.y), GO_EAST)
		sounds.append({"kind": "music", "id": SHOW_MUSIC})
		_next()


func _show_title() -> void:
	_timer += 1
	if _timer == 134:
		_title_up = false
		_next()


func _walk_in() -> void:
	if _timer != 35:
		_timer += 1
	elif _host_at.x != CENTER.x:
		_host_at.x += 1
	else:
		_host.start(FACE_SOUTH)
		_print("teachy_hello")
		_next()


func _print(text: String) -> void:
	_text.start(words(text), Gen3Printer.SPEEDS[engine][setting("text_speed")])


func _read() -> void:
	if _text.frame(PokeButton.A in held or PokeButton.B in held, PokeButton.A in pressed):
		sound("select")
	if _text.done():
		_next()


func _introduce() -> void:
	_print("teachy_before_%d" % lesson)
	_next()


func _conclude() -> void:
	_print("teachy_after_%d" % lesson)
	_next()


func _turn_page() -> void:
	if PokeButton.A in pressed:
		_text.start("")
		_next()


func _into_grass() -> void:
	_host.start(GO_NORTH)
	_drift = Vector2i(0, 1)
	_next()


func _go_up() -> void:
	_scroll.y -= 1
	_timer += 1
	if _timer % 16 == 0:
		_block.y -= 1
		_rustle(_host_at)
	if _timer == 48:
		_drift = Vector2i(-1, 0)
		_host.start(GO_EAST)
		_next()


func _go_right() -> void:
	_scroll.x += 1
	_timer += 1
	if _timer % 16 == 0:
		_block.x += 1
	if (_timer + 8) % 16 == 0:
		_rustle(_host_at + Vector2i(8, 0))
	if _timer == 48:
		_drift = Vector2i.ZERO
		_host.start(FACE_EAST)
		_next()


func _begin_lesson() -> void:
	var answer: Dictionary = {"action": "battle" if lesson < FIGHTS else "bag", "lesson": lesson, "place": list.place(), "picture": picture()}
	if lesson < FIGHTS:
		finish(answer)
	else:
		leave(answer)


func _turn_left() -> void:
	_host.start(GO_WEST)
	_drift = Vector2i.ZERO
	_rustle(_host_at)
	_next()


func _go_left() -> void:
	if _host_at.x % 16 == 0:
		_rustle(_host_at - Vector2i(8, 0))
	if _host_at.x == FAR_LEFT:
		_next()
	else:
		_host_at.x -= 1


func _show_card() -> void:
	_card_up = true
	_timer += 1
	if _timer > 126:
		_card_up = false
		_next()


func _sign_off() -> void: # `TTVcmd_End`.
	if _timer == 0:
		sounds.append({"kind": "music", "id": MENU_MUSIC})
		_make_noise()
	_timer += 1
	if _timer > 63:
		_scroll = INDOORS
		_block = Vector2i(0, 3)
		_script = []
		task(_choose)


func _place_host(at: Vector2i, pose: int) -> void:
	_host_at = at
	_host_up = true
	_host.start(pose)


func _rustle(at: Vector2i, settled: bool = false) -> void: # `TeachyTvGrassAnimationMain`: a tuft where his feet are, on a block that has any.
	var info: Dictionary = data.world_grass_graphics(GRASS)
	var block: int = ((at.y >> 4) + _block.y) * 16 + (at.x - 16 >> 4) + _block.x
	if info.is_empty() or at.x < 16 or block < 0 or block >= _assets.bytes("grass").size() or _assets.bytes("grass")[block] == 0:
		return
	var anim := Gen3SpriteAnim.new()
	anim.anims = info["anims"]
	anim.images = info["images"]
	if settled:
		anim.seek(4)
	_tufts.append({"anim": anim, "at": at + Vector2i(0, 8), "settled": settled, "split": false})


func _sway(tuft: Dictionary) -> void: # `TeachyTvGrassAnimationObjCallback`: while it parts, its upper half is behind him.
	var anim: Gen3SpriteAnim = tuft["anim"]
	tuft["split"] = anim.cmd_index == 0 and not tuft["settled"]
	tuft["at"] += _drift
	if anim.ended:
		var away: Vector2i = tuft["at"] - _host_at
		tuft["gone"] = absi(away.x) >= 16 or away.y <= -16 or away.y >= 24
	anim.animate()


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_picture(&"meadow", _paint_meadow), -_scroll)
	for tuft: Dictionary in _tufts:
		if tuft["split"]:
			canvas.draw(_tuft_picture(tuft), tuft["at"] - Vector2i(8, 8), Rect2i(0, 0, 16, 8))
	_draw_set(canvas)
	if _host_up and not _host.tiles.is_empty():
		canvas.draw(_host_picture(), _host_at - Vector2i(8, 16))
	for tuft: Dictionary in _tufts:
		var top: int = 8 if tuft["split"] else 0
		canvas.draw(_tuft_picture(tuft), tuft["at"] - Vector2i(8, 8 - top), Rect2i(0, top, 16, 16 - top))
	if _script.is_empty():
		_draw_list(canvas)
	canvas.draw(_picture(&"screen", _paint_map.bind("screen")), Vector2i.ZERO)
	canvas.draw(_text.image, TEXT_AREA.position)
	if _card_up:
		canvas.draw(_picture(&"card", _paint_card), CARD.position * 8)
	if _script.is_empty() and _programmes.size() > FIGHTS:
		_draw_arrows(canvas)


func _draw_set(canvas: Gen3Canvas) -> void: # What is on the air besides him: noise, darker behind the list, or the title.
	if _title_up:
		canvas.draw(_picture(&"title", _paint_map.bind("title")), Vector2i.ZERO)
	for cell: int in _noise.size():
		canvas.draw(_picture(&"noise", _paint_noise), (TELEVISION.position + Vector2i(cell % TELEVISION.size.x, cell / TELEVISION.size.x)) * 8, Rect2i(_noise[cell] * 8, 0, 8, 8))
	if _script.is_empty():
		canvas.fill(LIT, 80 << 24)


func _draw_list(canvas: Gen3Canvas) -> void:
	var ink := PackedInt32Array([_colors[BANK + 1], _colors[BANK + 2]])
	var top: int = 6 if _programmes.size() > FIGHTS else 14
	for row: int in list.shown:
		var number: int = list.scroll + row
		font.draw(canvas.image, LIST_AT + Vector2i(8, top + row * ROW), words("teachy_%d" % _programmes[number] if number < _programmes.size() else "teachy_cancel"), ink)
	font.draw(canvas.image, LIST_AT + Vector2i(0, top + list.row * ROW), PackedByteArray([CURSOR, Gen3Text.EOS]), ink)


func _draw_arrows(canvas: Gen3Canvas) -> void:
	var sway := Vector2i(0, Gen3BagView.arrow_sway(clock, engine))
	for name: String in ARROWS:
		if list.above() if name == "up" else list.below():
			var arrow: Image = _picture(name, Gen3BagView.arrow_image.bind(data.gen3_assets(&"bag_ui"), name))
			canvas.draw(arrow, ARROWS[name] - arrow.get_size() / 2 + (sway if name == "up" else -sway))


func _picture(key: Variant, paint: Callable) -> Image:
	if not _pictures.has(key):
		_pictures[key] = paint.call()
	return _pictures[key]


func _paint_map(name: String) -> Image:
	return Gen3Canvas.tilemap(_assets.bytes("tiles"), _assets.bytes(name), _colors, Vector2i(30, 20), {"stride": 32})


func _paint_card() -> Image:
	return Gen3Canvas.tilemap(_assets.bytes("tiles"), _assets.bytes("end_card"), _colors, CARD.size)


func _paint_noise() -> Image: # The tile under each pair of flips.
	var map := PackedByteArray()
	map.resize(8)
	for flips: int in 4:
		map.encode_u16(flips * 2, 0x3000 | flips << 10 | NOISE_TILE)
	return Gen3Canvas.tilemap(_assets.bytes("tiles"), map, _colors, Vector2i(4, 1))


func _paint_meadow() -> Image: # `TeachyTvLoadBg3Map`, which lays both layers of a block in the lower one's colours.
	var out: Image = Image.create_empty(MEADOW.size.x * 16, MEADOW.size.y * 16, false, Image.FORMAT_RGBA8)
	var grid: Gen3MapGrid = Gen3MapGrid.open(data, ROUTE_1.x, ROUTE_1.y)
	if grid == null:
		return out
	var vram: Gen3FieldVram = Gen3FieldVram.load(grid.primary, grid.secondary)
	for block: int in MEADOW.size.x * MEADOW.size.y:
		var cell := Vector2i(block % MEADOW.size.x, block / MEADOW.size.x)
		var from: Vector2i = MEADOW.position + cell + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
		var tiles: Array = grid.metatile(grid.metatile_id_at(from.x, from.y)).get("tiles", [])
		for slot: int in mini(tiles.size(), 4):
			var under: int = Gen3FieldVram.entry(tiles[slot])
			var over: int = Gen3FieldVram.entry(tiles[slot + 4]) & 0xFFF | under & 0xF000
			for word: int in [under, over]:
				out.blend_rect(vram.tile_image(word), Rect2i(0, 0, 8, 8), cell * 16 + Vector2i(slot % 2, slot / 2) * 8)
	return out


func _host_picture() -> Image:
	return _sprite_picture(_host, data.world_object_palette(int(_graphics()["palette_tag"])))


func _tuft_picture(tuft: Dictionary) -> Image:
	return _sprite_picture(tuft["anim"], data.world_grass_graphics(GRASS)["palette_bytes"])


func _sprite_picture(anim: Gen3SpriteAnim, colors_of: PackedByteArray) -> Image:
	if anim.tiles.is_empty():
		return Gen3Canvas.solid(Vector2i(16, 16), 0)
	var drawn: Image = _picture([anim.tiles, false], func() -> Image: return Gen3Canvas.tiles(data.world_sprite_image(int(anim.tiles[0]), int(anim.tiles[1])), Gen3Canvas.colors(colors_of), 2))
	return _picture([anim.tiles, true], Gen3Canvas.flipped.bind(drawn)) if anim.h_flip else drawn
