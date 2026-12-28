class_name Gen5MedalInfoPage
extends Gen5StoryPage
## What the player's trainer card tells of their medals (`medal_info_viewer.c`). It answers `{"to": &"back" | &"closed"}`.

enum Layer { BAR, TEXT, PANEL, BACK }
enum Text { TITLE, RECEIVED, FAVORITE, OBTAINED = 4, DATE, NUMBER, NONE }

const ARCHIVE: StringName = &"medal_info_viewer"
const TEXTS: int = 82
const TILES: int = 1
const BACK_MAP: int = 2
const PANEL_MAP: int = 3
const EMPTY_MAP: int = 4
const TOP_MAP: int = 6
const BAR_ROW: int = 1
const TEXT_ROW: int = 2
const TEXT_COLOURS: int = 6 ## The row they come from.
const MEDAL_ROWS: int = 6
const MEDAL_AT := Vector2i(24, 64)
const TOUCH := {Gen5TouchBar.Round.CLOSE: Vector2i(200, 168), Gen5TouchBar.Round.RETURN: Vector2i(232, 168)}
const INKS := Vector2i(1, 2)
const LABEL_INKS := Vector2i(3, 4)
const SMALL: int = 2 ## The font of the labels.

var state: Gen4State
var _bar: Gen5TouchBar


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	var there: bool = Gen5Medals.favorite(state) != Gen5Medals.NO_MEDAL
	var shade_row: int = Gen5Medals.shade(data, mini(Gen5Medals.rank(state), Gen5Medals.TOP_RANK))
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.load(files, ARCHIVE, 0, 0, 1, shade_row)
	paint(top, 0, ARCHIVE, TILES, TOP_MAP)
	paint(bottom, Layer.BACK, ARCHIVE, TILES, BACK_MAP)
	paint(bottom, Layer.PANEL, ARCHIVE, TILES, PANEL_MAP if there else EMPTY_MAP).mix(16, 5)
	Gen5Common.load_bar(bottom, data, Layer.BAR, BAR_ROW)
	bottom.colours.load(files, ARCHIVE, 0, TEXT_ROW, 1, TEXT_COLOURS)
	_bar = Gen5TouchBar.new(bottom, data, MEDAL_ROWS, TOUCH)
	_write(there)


func _write(there: bool) -> void:
	var window: Gen4Window = bottom.window(Layer.TEXT, Rect2i(0, 0, 32, 24), TEXT_ROW)
	var texts: PackedStringArray = data.gen4_text(TEXTS)
	var medal: int = Gen5Medals.favorite(state)
	var down: int = 0 if there else 28
	var left: int = 48 if there else 8
	var plain := func(text: String, at: Vector2i) -> void: _print(window, Gen5Font.NORMAL, INKS, text, at)
	var label := func(text: Text, at: Vector2i) -> void: _print(window, SMALL, LABEL_INKS, texts[text], at)
	window.fill(0)
	plain.call(Gen4Text.filled(texts[Text.TITLE], {0: state.player_name}), Vector2i(8, 8))
	label.call(Text.RECEIVED, Vector2i(128, 29 + down))
	plain.call("%3d" % Gen5Medals.how_many(state, Gen5Medals.Status.OBTAINED), Vector2i(216, 28 + down))
	label.call(Text.FAVORITE, Vector2i(left, 49 + down))
	if not there:
		plain.call(texts[Text.NONE], Vector2i(left, 92))
		return
	var day: Array = Gen5Medals.date(state, medal)
	bottom.sprite_colours.load(files, Gen5MedalBoxView.MEDALS, 0, 0, MEDAL_ROWS)
	bottom.sprite(Gen4Cells.open(files, Gen5MedalBoxView.MEDALS, 1, 2, 3), files.member(&"medal_def", medal)[Gen5Medals.TYPE], MEDAL_AT, 1, 0)
	plain.call(data.gen4_text(Gen5MedalCase.NAMES)[medal], Vector2i(left, 64))
	label.call(Text.OBTAINED, Vector2i(left, 85))
	plain.call(Gen4Text.filled(texts[Text.DATE], {0: "%02d" % (int(day[0]) % 100), 1: str(int(day[1])), 2: str(int(day[2]))}), Vector2i(152, 84))
	plain.call(data.gen4_text(Gen5MedalBoxView.DESCRIPTIONS)[medal], Vector2i(16, 108))


func _print(window: Gen4Window, font: int, inks: Vector2i, text: String, at: Vector2i) -> void:
	window.colours(inks.x, inks.y, 0)
	window.write(Gen5Font.of(data, font), text, at.x, at.y)


func _tell() -> void:
	shade(DARK, 0, 0)
	await shaded()
	var leaves: Gen5TouchBar.Round = Gen5TouchBar.Round.NONE
	while leaves == Gen5TouchBar.Round.NONE:
		await stepped
		leaves = _bar.step(pad)
		if _bar.heard != &"":
			sound(_bar.heard)
		for back: Gen4Layer in [bottom.layer(Layer.BACK), top.layer(0)]:
			back.scroll.x = -posmod(1 - back.scroll.x, Gen4Surface.SIZE.x)
	shade(0, DARK, 0)
	await shaded()
	finish({"to": &"closed" if leaves == Gen5TouchBar.Round.CLOSE else &"back"})
