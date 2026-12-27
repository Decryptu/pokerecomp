class_name Gen4TitleJohto
extends Gen4TitlePage

## HeartGold's and SoulSilver's title screen: the bird flies over the clouds or the sea while the
## camera goes round it, and the logo rises into the glowing sky above.

const BANK: int = 719
const BLINK: int = 45
const BLINK_ON: int = 30
const PROMPT := Rect2i(0, 18, 32, 2)
const INKS: Array[Color] = [Color(27.0 / 31.0, 8.0 / 31.0, 0.0), Color(0.0, 28.0 / 31.0, 1.0)]
const PATIENCE: int = 2340
const MODEL_AT := Vector3(30, 95, 0)
const TARGET := Vector3(-2, 124, -38)
const WAYS: Array[Vector3] = [Vector3(0, 1, 0), Vector3(0, 0.4768, 0)]
const CRY_VOLUME: int = 48
const PACE: float = 5.0 ## Of the camera, along each axis.
const LATE: int = 3 ## Steps before the logo starts to come.
const LOGO_STEPS: int = 31
const GLOW: int = 60
const GLOW_PAUSE: int = 20
const GLOW_WHOLE: int = 160 ## Steps the glow would take to be all [constant GLOW_COLOUR].
const GLOW_COLOUR: int = 12
const GLOW_ROWS := Vector2i(8, 16)
const MIC_TEST: Array[int] = [PokeButton.X, PokeButton.Y, PokeButton.DOWN]
const FLASH := Vector2i(5, 12) ## Steps to white and back.

## Members of the archive: the sky's tiles and map, the logo's, the colours of both; the bird and what moves it, then its glitter's. Then where the camera goes in turn, and after how many seconds.
const SCREENS: Dictionary = {
	RomRegistry.HEARTGOLD: {
		"sky": [34, 35], "logo": [3, 0], "colours": 4, "bird": 25, "bird_moves": [26, 27, 29, 28], "glitter": 38, "glitter_moves": [39, 40],
		"ink": 1, "species": 250, "from": Vector3(625, 152, 256),
		"path": [[Vector3(180, 177, 301), 10], [Vector3(335, -293, 296), 5], [Vector3(180, 177, 301), 5], [Vector3(625, 152, 256), 10]],
	},
	RomRegistry.SOULSILVER: {
		"sky": [36, 37], "logo": [1, 0], "colours": 2, "bird": 20, "bird_moves": [21, 22, 23, 24], "glitter": 41, "glitter_moves": [42, 43],
		"ink": 2, "species": 249, "from": Vector3(420, 87, 331),
		"path": [[Vector3(105, 162, 291), 10], [Vector3(395, 432, 191), 5], [Vector3(105, 162, 291), 5], [Vector3(420, 87, 331), 10]],
	},
}
const MAKER: Array[int] = [15, 17]

var _row: Dictionary
var _from: Vector3
var _stop: int = 0 ## The camera's next, in its path.
var _rested: int = 0
var _late: int = 0
var _logo: int = 0
var _glow: int = -1 ## Steps into one breath of the sky; the first only gets it ready.
var _plain := PackedByteArray() ## The upper screen's colours, before they glow.


func _init(game_data: GameData) -> void:
	super(game_data)
	song = &"SEQ_GS_POKEMON_THEME"
	_row = SCREENS[data.id]
	_from = _row["from"]
	top.colours.load(files, ARCHIVE, _row["colours"])
	top.colours.set_colour(0, Color.BLACK)
	_plain = top.colours.bytes.duplicate()
	_show(3, _row["sky"], 3)
	_show(2, _row["logo"], 0)
	_show(1, MAKER, 0)
	top.layer(2).add_up(0, LOGO_STEPS)
	bottom.colours.set_colour(0, Color.BLACK)
	for index: int in 2:
		bottom.colours.set_colour(PROMPT_ROW * Gen4Palette.ROW + 1 + index, INKS[index])
	_write_prompt(bottom, 3, PROMPT, BANK, _row["ink"])
	bottom.set_priority(3, 0)
	bottom.layer(3).visible = false
	view = Gen4TitleView.on(bottom, 1)
	for name: String in ["bird", "glitter"]:
		var moves: Array[int] = []
		moves.assign(_row[name + "_moves"])
		view.add(files, ARCHIVE, _row[name], moves, MODEL_AT)
	view.look(_from, TARGET)
	view.light(WAYS)
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = WHITE


func _show(number: int, members: Array, priority: int) -> void:
	var layer: Gen4Layer = top.layer(number)
	top.set_priority(number, priority)
	layer.load_tiles(files, ARCHIVE, members[0])
	layer.load_map(files, ARCHIVE, members[1])


func _strip() -> void:
	for layer: Gen4Layer in [top.layer(1), top.layer(2), bottom.layer(3)]:
		layer.visible = false


func _run() -> void:
	super()
	_breathe()


func _breathe() -> void: ## `TitleScreenAnim_RunTopScreenGlow`
	_glow = (_glow + 1) % (GLOW * 2 + GLOW_PAUSE + 4)
	var part: int = clampi(_glow if _glow <= GLOW + 1 else GLOW * 2 + 2 - _glow, 0, GLOW + 1)
	var glowing: PackedByteArray = _plain.slice(GLOW_ROWS.x * Gen4Palette.ROW * 4, GLOW_ROWS.y * Gen4Palette.ROW * 4)
	for index: int in glowing.size():
		if index & 3 != 3:
			var from: int = glowing[index] >> 3
			var value: int = from + (GLOW_COLOUR - from) * part / GLOW_WHOLE
			glowing[index] = value << 3 | value >> 2
	top.colours.put(glowing, GLOW_ROWS.x * Gen4Palette.ROW)


func _blink(on: bool) -> void:
	if not on:
		bottom.layer(3).visible = false
	elif _count == 0:
		bottom.layer(3).visible = true
	elif _count == BLINK_ON:
		bottom.layer(3).visible = false
	_count = (_count + 1) % BLINK


func _listen(pad: Gen4Pad) -> void:
	if _held < HOLD or _chosen(pad) or not MIC_TEST.all(pad.down):
		super(pad)
		return
	_action = &"mic_test"
	_left = FADE_OUT # Neither the music nor the bird goes on with it.
	_state = State.LEAVE
	_close()


func _chosen(pad: Gen4Pad) -> bool:
	return super(pad) or pad.touched


func _patience() -> int:
	return PATIENCE


func _idle() -> void:
	_fly()
	_raise_logo()


func _fly() -> void: ## `TitleScreenAnim_GetCameraNextPosition`: along each axis by itself, once it has rested.
	var stop: Array = _row["path"][_stop]
	_rested += 1
	if _rested <= int(stop[1]) * STEPS_PER_SECOND:
		return
	var way: Vector3 = (stop[0] as Vector3) - _from
	_from += way.sign() * PACE
	view.look(_from, TARGET)
	if way == Vector3.ZERO:
		_rested = 0
		_stop = (_stop + 1) % (_row["path"] as Array).size()


func _raise_logo() -> void: ## `TitleScreenAnim_FadeInGameTitleLayer`
	_late += 1
	if _late <= LATE:
		return
	top.layer(2).scroll.y = _logo / 2
	_logo = mini(_logo + 1, LOGO_STEPS)
	top.layer(2).add_up(_logo, LOGO_STEPS - _logo)


func _answer() -> void:
	if _action == &"start":
		sounds.append({"kind": "cry", "species": _row["species"], "volume": CRY_VOLUME})
		_asked = wipe.bind(true, 0, FLASH.x, 1, true, wipe.bind(false, 0, FLASH.y, 1, true))
	else:
		bottom.layer(3).visible = false


func _leave() -> void:
	_raise_logo()
	super()
