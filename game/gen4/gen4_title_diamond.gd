class_name Gen4TitleDiamond
extends Gen4TitlePage

## Diamond's and Pearl's title screen (overlay 63): the dragon stands still, and only the light on it
## moves. After the movie it comes in by a [Gen4TitleEntrance]. [Gen4TitlePlatinum] has another picture on the same screens.

const BANK: int = 551
const BLINK: int = 32
const PROMPT := Rect2i(2, 19, 28, 2)
const RED := Color(21.0 / 31.0, 0.0, 0.0)
const SECOND_WAY := Vector3(-0.5534, 0.4768, -0.6828) ## The second light's; the first comes from the camera.

## Members of the archive: the tiles, map and colours of either border, of the logo and of the maker's name, the model and what moves it. Then where the camera is and looks.
const SCREENS: Dictionary = {
	RomRegistry.DIAMOND: {
		"above": [7, 8, 9], "below": [11, 12, 13], "logo": [1, 0, 2], "maker": [15, 17, 16], "model": 6, "moves": [19],
		"from": Vector3(195, 32, 246), "to": Vector3(-2, 124, -38), "second": SECOND_WAY,
	},
	RomRegistry.PEARL: {
		"above": [7, 8, 10], "below": [11, 12, 14], "logo": [3, 0, 4], "maker": [15, 17, 16], "model": 5, "moves": [18],
		"from": Vector3(-148, 58, 190), "to": Vector3(8, -5, 1), "second": Vector3(0.5691, -0.2888, 0.7695),
	},
	RomRegistry.PLATINUM: {
		"above": [23, 24, 7], "below": [26, 27, 6], "logo": [12, 22, 11], "maker": [5, 3, 4], "model": 1, "moves": [0, 2],
		"from": Vector3(-64, 192, 484), "to": Vector3(0, 100, -18), "second": SECOND_WAY,
	},
}

var _logo_colours := Gen4Palette.new()
var _entrance: Gen4TitleEntrance


func _init(game_data: GameData) -> void:
	super(game_data)
	var row: Dictionary = SCREENS[data.id]
	_put(top, 3, row["above"], 3)
	_put(bottom, 3, row["below"], 3)
	_put(bottom, 1, row["maker"], 0, 1, 3)
	var logo: Gen4Layer = top.layer(2)
	logo.palette = _logo_colours
	_logo_colours.load(files, ARCHIVE, row["logo"][2])
	_logo_colours.flush()
	_show(top, 2, row["logo"], 0)
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.set_colour(0, Color.BLACK)
	for index: int in [1, 2]:
		top.colours.set_colour(PROMPT_ROW * Gen4Palette.ROW + index, RED)
	_write_prompt(top, 0, PROMPT, _bank(), 1)
	top.layer(0).visible = false
	view = Gen4TitleView.on(bottom, 1)
	var moves: Array[int] = []
	moves.assign(row["moves"])
	view.add(files, ARCHIVE, row["model"], moves)
	view.look(row["from"], row["to"])
	view.light(_ways())


func _ground() -> int:
	return WHITE


func enter() -> void:
	_entrance = _way_in(SCREENS[data.id]["from"], SCREENS[data.id]["to"])
	_state = State.ENTER
	_held = HOLD


func _way_in(stand: Vector3, target: Vector3) -> Gen4TitleEntrance:
	return Gen4TitleGem.new(self, stand, target, _ways())


func advance(pad: Gen4Pad) -> void: ## No fade keeps a button from ending the entrance, whose last picture stays until the title is there.
	if _state == State.ENTER and (_chosen(pad) or pad.hit(PokeButton.SELECT)):
		_fade_steps = 0
		_asked = Callable()
		_state = State.SOUND
		return
	super(pad)


func _enter() -> void:
	if _entrance.step():
		_state = State.SOUND


func ask(what: Callable) -> void: ## Of the entrance, for the next step.
	_asked = what


func close() -> void:
	_entrance = null
	super()


func _run() -> void: ## What an entrance drew last is seen for one step more than the rest of it.
	var first: bool = not _begun
	if _entrance != null and first:
		_entrance.settle()
		view.look(SCREENS[data.id]["from"], SCREENS[data.id]["to"])
	super()
	if _entrance != null and not first:
		_entrance.drop()
		_entrance = null


func _ways() -> Array[Vector3]: ## Of its lights.
	var row: Dictionary = SCREENS[data.id]
	return [((row["to"] as Vector3) - (row["from"] as Vector3)).normalized(), row["second"]]


func _put(surface: Gen4Surface, number: int, members: Array, priority: int, to_row: int = 0, rows: int = -1) -> void:
	surface.colours.load(files, ARCHIVE, members[2], to_row, rows)
	_show(surface, number, members, priority)


func _show(surface: Gen4Surface, number: int, members: Array, priority: int) -> void:
	surface.set_priority(number, priority)
	_draw(surface.layer(number), members)


func _draw(layer: Gen4Layer, members: Array) -> void:
	layer.load_tiles(files, ARCHIVE, members[0])
	layer.load_map(files, ARCHIVE, members[1])


func _bank() -> int:
	return BANK


func _strip() -> void:
	for layer: Gen4Layer in [top.layer(0), top.layer(2), bottom.layer(1)]:
		layer.visible = false


func _blink(on: bool) -> void:
	if not on:
		top.layer(0).visible = false
	elif _count == 0:
		top.layer(0).visible = true
	elif _count == BLINK / 2:
		top.layer(0).visible = false
	_count = (_count + 1) % BLINK


func _answer() -> void:
	if _action == &"start":
		sound(&"SEQ_SE_DP_START")


func _close(_white: bool = false) -> void:
	super(_action != &"start")
