class_name Gen4HeartGoldTowerRecordsPage
extends Gen4HeartGoldRecordsPage
## Johto's `overlay_67.s`, of which only the Wi-Fi room's results can be reached; see [Gen4TowerRecordsPage].

enum Line { TITLE = 2, RANK = 5, STREAK = 8, PREV, CURRENT, RECORD, RANK_LABEL, RANK_NUMBER = 14, WINS, CLOSE = 24 }

const TOWER_TEXTS: int = 28
const TOWER_ARCHIVE: StringName = &"a/1/1/8"
const TOWER_TABLET := Vector3i(4, 6, 7)
const TOWER_CELLS := Vector4i(0, 1, 2, 3)
const TOWER_LAYER: int = 1
const TOWER_BUTTON: int = 0
const TOWER_MARK: int = 2
const TITLE := Vector2i(128, 8)
const RANK_AT: Array[Vector2i] = [Vector2i(8, 48), Vector2i(88, 56), Vector2i(176, 56)] ## Its title, its label, and the number's right end.
const STREAK_AT := Vector2i(8, 104)
const WINS: Array[Vector2i] = [Vector2i(88, 104), Vector2i(88, 128)]
const WINS_MIDDLE: int = 192


func _furnish() -> void:
	_texts = data.gen4_text(TOWER_TEXTS)
	_lay_out(TOWER_ARCHIVE, TOWER_TABLET, TOWER_ARCHIVE, TOWER_CELLS, TOWER_LAYER)
	_button.play(TOWER_BUTTON)
	_mark.play(TOWER_MARK)
	write_sheet()


func write_sheet() -> void:
	sheet.fill(0)
	sheet.colours(Gen4Font.PAPER, Gen4Font.INK, 0)
	put(_texts[Line.CLOSE], CLOSE_AT, Align.MIDDLE, _large)
	sheet.colours(Gen4Font.PAPER, Gen4Font.SHADOW, 0)
	put(_texts[Line.TITLE], TITLE, Align.MIDDLE)
	_plain(_texts[Line.RANK], RANK_AT[0])
	_plain(_texts[Line.RANK_LABEL], RANK_AT[1])
	_plain(Gen4Text.filled(_texts[Line.RANK_NUMBER], {0: str(Gen4TowerRecordsPage.FIRST_RANK)}), RANK_AT[2], Align.RIGHT)
	_plain(_texts[Line.STREAK], STREAK_AT)
	var stands: bool = int(_memory.get("flags", 0)) >> (Gen4FrontierTower.STREAK_FLAG + Gen4FrontierTower.Mode.WIFI) & 1 == 1
	for best: int in WINS.size():
		_plain(_texts[Line.RECORD if best == 1 else Line.CURRENT if stands else Line.PREV], WINS[best])
		_plain(Gen4Text.filled(_texts[Line.WINS], {0: Gen4SummaryText.padded(_halls.stat(Gen4FrontierTower.Mode.WIFI * 2 + 1 - best), 4)}), Vector2i(WINS_MIDDLE, WINS[best].y), Align.MIDDLE)


func _plain(text: String, at: Vector2i, side: Align = Align.LEFT) -> void: ## A text's own colours last until its end.
	sheet.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	put(text, at, side)


func _come_in() -> void:
	fade(DARK, 0)
