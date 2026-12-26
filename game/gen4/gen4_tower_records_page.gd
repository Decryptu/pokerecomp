class_name Gen4TowerRecordsPage
extends Gen4FrontierRecordsPage
## `frontier/tower_records.c`: the streaks of the Battle Tower's rooms as its own machines show them. Diamond and Pearl
## have one for each [enum Kind]; elsewhere only the Wi-Fi room's is left. Its list of leaders has none to show.

enum Kind { SOLO, MULTI, WIFI }
enum Line { TITLES, FIRST = 3, SECOND = 6, PREV = 9, CURRENT, RECORD, RANK, STREAK, RANK_NUMBER }

const TOWER_TEXTS: Dictionary[StringName, int] = {&"diamond": 17, &"platinum": 22}
const TOWER_ARCHIVE: StringName = &"btower"
const TILES: int = 5
const COLOURS: int = 4
const SOLO_MAP: int = 6
const WIFI_MAP: int = 8
const ROOM_ROW: int = 1 ## The colours of the text, but for the title.
const TITLE := Vector2i(128, 16)
const LABELS: Array[Vector2i] = [Vector2i(8, 72), Vector2i(8, 139)]
const STREAKS_AT: Array[Vector2i] = [Vector2i(84, 72), Vector2i(84, 139)]
const STREAKS_END: int = 244
const BEST_BELOW: int = 24
const RANK_AT := Vector2i(84, 82)
const RANK_MIDDLE: int = 176
const RANK_INK: int = 5
const LABEL_INK: int = 3
const FIRST_RANK: int = 1 ## Nobody is met by Wi-Fi to rise above it.


static func open_kind(game_data: GameData, game_state: Gen4State, kind: Kind) -> Gen4FrontierRecordsPage:
	var page: GDScript = Gen4HeartGoldTowerRecordsPage if Gen4Layout.family(game_data.id) == &"heartgold" else Gen4TowerRecordsPage
	return page.new(game_data, game_state, kind, Hall.TOWER)


func _furnish() -> void:
	var family: StringName = Gen4Layout.family(data.id)
	_halls = Gen4FrontierTower.new(data, state)
	_texts = data.gen4_text(TOWER_TEXTS[family])
	paint_backdrop(top, BACK_LAYER, TOWER_ARCHIVE, Vector3i(TILES, WIFI_MAP if mode == Kind.WIFI else SOLO_MAP, COLOURS))
	sheet = text_window(top, TEXT_LAYER, Rect2i(0, 0, 32, 24))
	sheet.colours(Gen4Font.PAPER, Gen4Font.SHADOW, 0)
	put(_texts[Line.TITLES + mode], TITLE, Align.MIDDLE)
	sheet = top.window(TEXT_LAYER, Rect2i(0, 0, 32, 24), ROOM_ROW)
	for index: int in LABELS.size():
		_write(_texts[(Line.FIRST if index == 0 else Line.SECOND) + mode], LABELS[index], LABEL_INK)
	if mode == Kind.WIFI:
		_write(_texts[Line.RANK], RANK_AT, LABEL_INK)
		_write(Gen4Text.filled(_texts[Line.RANK_NUMBER], {0: str(FIRST_RANK)}), Vector2i(RANK_MIDDLE, RANK_AT.y), RANK_INK, Align.MIDDLE)
		_write_streaks(Gen4FrontierTower.Mode.WIFI, STREAKS_AT[1])
		return
	for index: int in STREAKS_AT.size():
		_write_streaks(mode * 2 + index, STREAKS_AT[index])


func _write(text: String, at: Vector2i, ink: int, side: Align = Align.LEFT) -> void:
	sheet.colours(ink, ink + 1, 0)
	put(text, at, side)


func _write_streaks(of: int, at: Vector2i) -> void: ## `PrintLabeledWinStreak`: the latest, over the best.
	var stands: bool = int(_memory.get("flags", 0)) >> (Gen4FrontierTower.STREAK_FLAG + of) & 1 == 1
	for best: int in 2:
		var row := Vector2i(at.x, at.y + best * BEST_BELOW)
		_write(_texts[Line.RECORD if best == 1 else Line.CURRENT if stands else Line.PREV], row, LABEL_INK)
		_write(Gen4Text.filled(_texts[Line.STREAK], {0: Gen4SummaryText.padded(_halls.stat(of * 2 + 1 - best), 4)}), Vector2i(STREAKS_END, row.y), Gen4Font.INK, Align.RIGHT)


func _come_in() -> void:
	fade(DARK, 0, 6, 1, Callable(), [top])
	bottom.brightness = DARK


func step(pad: Gen4Pad) -> void:
	if not fading() and (pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		sound(&"SEQ_SE_DP_SELECT")
		leave()
