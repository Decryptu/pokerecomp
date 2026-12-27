class_name Gen5TitlePage
extends Gen5StoryPage

## The title screen of a cartridge of Unova (`title.c`): its name above, its dragon below. After a while the dragon takes the upper screen, seen from
## nearer. The result's `action` is `start`, or `restart` for the films again when nobody pressed anything.

const ARCHIVE: StringName = &"titledemo"
const MODELS: StringName = &"demo3d_resource"
const TITLE_PART := Vector2i(128, 96)
const SLOWNESS: int = 2
const FLASH: int = 3
const FADE_OUT: int = 16 ## Frames of the music.
enum When { LOOKED, WAITED, LOOP, LEAVE } ## Frames till the dragon goes up, till the page gives up; then of the camera's path, where it goes on from.
enum Shown { NAME, DRAGON, BOTH }

## The path of the camera, then each model and what moves it; the legendary's cry; [enum When]'s; and which way the pattern behind the name drifts.
const ROWS: Dictionary[StringName, Dictionary] = {
	RomRegistry.BLACK: {"path": 233, "models": [[227, 226, 228], [230, 229], [232, 231]], "cry": [643, 0], "times": [666, 4680, 5301, 5001], "way": 1},
	RomRegistry.WHITE: {"path": 241, "models": [[235, 234, 236], [238, 237], [240, 239]], "cry": [644, 0], "times": [666, 4680, 5301, 5001], "way": -1},
	RomRegistry.BLACK2: {"path": 453, "models": [[447, 446], [449, 448], [451, 452, 450]], "cry": [646, 2], "times": [1740, 6780, 7300, 7001], "way": 1},
	RomRegistry.WHITE2: {"path": 461, "models": [[455, 454], [457, 456], [459, 460, 458]], "cry": [646, 1], "times": [1740, 6780, 7300, 7001], "way": -1},
}
const SONGS: Dictionary[StringName, Variant] = {Gen5Layout.FIRST: 1007, Gen5Layout.SECOND: null} ## The sequels' is recorded.

var song: Variant
var view: Gen5View
var _row: Dictionary
var _shown: Shown = Shown.NAME
var _frame: int = 0
var _prompt: Gen4Sprite
var _backdrop: bool = false


static func backdrop(game_data: GameData) -> Gen5TitlePage: ## The launcher's: settled, never over, and without its lettering.
	var out := Gen5TitlePage.new(game_data)
	out._backdrop = true
	out.bottom.layer(3).visible = false
	for surface: Gen4Surface in [out.top, out.bottom]:
		surface.brightness = 0
	for _step: int in 2:
		out.step(Gen4Pad.new())
	return out


func _init(game_data: GameData) -> void:
	super(game_data)
	song = SONGS[Gen5Layout.family(data.id)]
	_row = ROWS[data.id]
	top.colours.load(files, ARCHIVE, 2)
	paint(top, 3, ARCHIVE, 0, 1, 2)
	paint(top, 2, ARCHIVE, 0, 3, 3)
	top.sprite_colours.load(files, ARCHIVE, 4)
	_prompt = top.sprite(Gen4Cells.open(files, ARCHIVE, 5, 6, 7), 0, TITLE_PART)
	_prompt.speed = Gen5View.FRAMES
	bottom.colours.load(files, ARCHIVE, 8)
	paint(bottom, 3, ARCHIVE, 9, 10, 0)
	view = Gen5View.over(bottom, 1)
	for row: Array in _row["models"]:
		var moves: Array[int] = []
		moves.assign(row.slice(1))
		view.add(files, MODELS, row[0], moves)
	view.follow(files.unpacked(MODELS, _row["path"]))


func step(now: Gen4Pad) -> void:
	super(now)
	view.step()
	top.layer(2).scroll.x += int(_row["way"])
	if _backdrop and view.curve.over() or _shown == Shown.BOTH and view.curve.frame >= view.curve.frames - Gen5View.FRAMES:
		view.seek(_time(When.LOOP) if _shown == Shown.BOTH else 0)


func _time(which: When) -> int:
	return _row["times"][which]


func _tell() -> void:
	if _backdrop:
		return
	if song == null:
		sounds.append({"kind": "recording", "id": 0})
	else:
		title_music(song)
	shade(DARK, 0, SLOWNESS)
	await shaded()
	while true:
		await stepped
		_frame += Gen5View.FRAMES
		if _shown == Shown.DRAGON and (_chosen() or pad.hit(PokeButton.B)):
			_show(Shown.BOTH)
			view.seek(_time(When.LOOP))
		elif _chosen():
			await _start()
			return
		elif _frame >= _time(When.WAITED):
			await _leave(&"restart")
			return
		elif _shown == Shown.NAME and _frame >= _time(When.LOOKED):
			shade(WHITE, 0, FLASH)
			_show(Shown.DRAGON)


func _chosen() -> bool:
	return pad.hit(PokeButton.A) or pad.hit(PokeButton.START) or pad.touched


func _show(what: Shown) -> void:
	_shown = what
	swapped = what == Shown.DRAGON
	top.layer(2).visible = what != Shown.DRAGON
	bottom.layer(3).visible = what != Shown.DRAGON
	_prompt.visible = what != Shown.DRAGON


func _start() -> void: ## It cries, and is over when it has.
	_show(Shown.BOTH)
	_prompt.visible = false
	view.seek(_time(When.LEAVE))
	shade(WHITE, 0, FLASH)
	_hush(4)
	sounds.append({"kind": "cry", "species": _row["cry"][0], "form": _row["cry"][1]})
	await stepped
	while playing(&"cry") or fading():
		await stepped
	await _leave(&"start")


func _hush(frames: int) -> void:
	sounds.append({"kind": "stop_recording", "frames": frames} if song == null else {"kind": "stop_music", "frames": frames})


func _leave(action: StringName) -> void:
	shade(0, DARK, SLOWNESS)
	_hush(FADE_OUT)
	await shaded()
	finish({"action": action})


func close() -> void:
	view = null
	super()
