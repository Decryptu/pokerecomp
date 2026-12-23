class_name Gen3BattleRecordsScreen
extends Gen3MenuScreen # FireRed's battle_records.c: the Trainer Tower's TIME BOARD for option `tower`, else the results of link battles, of which there are none here.

const AT := Vector2i(16, 8) # The window's corner.
const INK: Array[int] = [2, 3]
const WINDOW_WIDTH: int = 208
const CHALLENGES: Array[String] = ["board_single", "board_double", "board_knockout", "board_mixed"]
const TITLE_X: int = 74
const NAMES_X: int = 24
const TIMES_X: int = 96
const FIRST_Y: int = 36
const ROW: int = 20
const RIVALS: int = 5 # `LINK_B_RECORDS_COUNT`.
const COLUMNS: Array[int] = [84, 132, 180]
const TOTAL_AT := Vector2i(12, 24)
const COLUMNS_Y: int = 48
const RIVALS_Y: int = 61
const RIVAL_ROW: int = 14
const STAT_WON: int = 23 # `GAME_STAT_LINK_BATTLE_WINS`, then the losses and the draws.

var _page: Image


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	var assets: Gen3Assets = data.gen3_assets(&"trainer_tower")
	var page := Gen3Canvas.new()
	page.draw(Gen3Canvas.tilemap(assets.bytes("board_tiles"), assets.bytes("board_map"), Gen3Canvas.colors(assets.bytes("board_palette")), Vector2i(30, 20), {"stride": 32}), Vector2i.ZERO)
	_page = page.image
	if bool(options.get("tower", false)):
		_write_times()
	else:
		_write_results()
	fade_in(_run)


func _run() -> void: # `Task_WaitButton`.
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		leave({})


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_page, Vector2i.ZERO)


func _write(at: Vector2i, text: String) -> void:
	var palette: PackedInt32Array = Gen3Canvas.colors(data.gen3_assets(&"ui").bytes("text_palette"))
	font.draw(_page, AT + at, text, PackedInt32Array([palette[INK[0]], palette[INK[1]]]))


func _write_times() -> void: # `PrintTrainerTowerRecords`.
	Gen3TrainerTower.validate(events, data.gen3_assets(&"trainer_tower"))
	_write(Vector2i(TITLE_X, 0), words("board_title"))
	for challenge: int in CHALLENGES.size():
		var time: Array[String] = Gen3TrainerTower.time_words(int(Gen3TrainerTower.record(events, challenge)["best"]))
		_write(Vector2i(NAMES_X, FIRST_Y + ROW * challenge), words(CHALLENGES[challenge]))
		_write(Vector2i(TIMES_X, FIRST_Y + ROW * challenge), words("board_time", {1: time[0], 2: time[1], 3: time[2]}))


func _write_results() -> void: # `PrintBattleRecords`.
	var title: String = words("link_title")
	_write(Vector2i((WINDOW_WIDTH - font.width(title)) / 2, 4), title)
	var totals: Dictionary = {}
	for index: int in 3:
		totals[index + 1] = str(mini(int(events.stats.get(STAT_WON + index, 0)), 9999)).rpad(4)
	_write(TOTAL_AT, words("link_total", totals))
	_write(Vector2i(COLUMNS[0], COLUMNS_Y), words("link_columns"))
	for rival: int in RIVALS:
		_write(Vector2i(0, RIVALS_Y + RIVAL_ROW * rival), words("link_nobody"))
		for x: int in COLUMNS:
			_write(Vector2i(x, RIVALS_Y + RIVAL_ROW * rival), words("link_none"))
