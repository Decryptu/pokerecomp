class_name Gen4ContestDressPage
extends Gen4ContestPage
## Dressing up against the clock (`VisualCompetition_Main`, `ov22_02255D44.c`).

const DRESS_SCENE: int = 7 ## `SOUND_SCENE_7`
const DRESS_SONG: String = "SEQ_CO_DRESS"
const TEXT := Rect2i(2, 19, 27, 4) ## Tiles.
const HOW_MANY: Vector2i = Vector2i(26, 28) ## Texts: in a contest and in practice,
const THEMES: int = 29
const BEGIN: Vector2i = Vector2i(42, 41)
const SECONDS: int = 60
const FADE_TO: int = 42 ## Of 127, the song's.
const FADE: int = 30
const SHAPES_IN := Vector2i(17, 19) ## The lower screen first.
const SHAPES_OUT := Vector2i(26, 26)

var table: Gen4DressUpTable
var board: Gen4DressUpBoard
var _texts: PackedStringArray
var _open: bool = false ## The clock runs,
var _busy: bool = false ## and the pen counts.
var _done: bool = false


func _init(of: Gen4SuperContest) -> void:
	super(of)
	_texts = data.gen4_text(Gen4DressUpTable.TEXTS[of.family])
	box = bottom.window(Gen4DressUpTable.Layer.STAGE, TEXT)
	box.palette.put(Gen4Font.battle_colours(data))
	box.fill(Gen4Font.PAPER)
	box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	top.brightness = DARK
	sounds.append({"kind": "fade_out_music", "frames": FADE, "volume": FADE_TO})
	_run()


func _run() -> void:
	await wait()
	await until(func() -> bool: return not playing(&"music"))
	var practice: int = int(contest.practice())
	var most: int = Gen4DressUp.CONTEST_MOST[contest.rank]
	for line: int in [HOW_MANY[practice], THEMES + contest.theme, BEGIN[practice]]:
		await say(Gen4Text.filled(_texts[line], {0: str(most)}))
	_set_table(most)
	sound(&"SEQ_SE_DP_CON_016")
	wipe_in_turn(false, bottom, top, SHAPES_IN)
	await until(func() -> bool: return not fading())
	sounds.append({"kind": "scene", "scene": DRESS_SCENE, "id": DRESS_SONG})
	await wait()
	_open = true
	_busy = true
	await until(func() -> bool: return _done or board.left == 0)
	_busy = false
	if _done:
		await wait()
		board.run_out()
	await until(func() -> bool: return board.left == 0)
	sound(&"SEQ_SE_DP_MAZYO")
	await until(func() -> bool: return board.rests())
	await until(func() -> bool: return not playing(&"effect"))
	sound(&"SEQ_SE_DP_CON_017")
	_photograph()
	wipe_in_turn(true, bottom, top, SHAPES_OUT, finish)


func _set_table(most: int) -> void:
	box.queue_free()
	bottom.drop(Gen4DressUpTable.Layer.STAGE)
	table = Gen4DressUpTable.new(self, state, contest.entrants[Gen4SuperContest.PLAYER]["mon"], contest.rank)
	board = Gen4DressUpBoard.new(self, state, most)
	board.set_task(state, _texts, contest.theme, SECONDS)
	table.told.connect(board.tell)


func _animate() -> void:
	if not _open:
		return
	_done = table.step(pad, _busy and not fading()) or _done
	board.count(table.up.count)
	board.step()


func _photograph() -> void: ## `ov22_02256FD8`
	table.up.photograph(contest.photos[Gen4SuperContest.PLAYER], table.up.held_fast())
