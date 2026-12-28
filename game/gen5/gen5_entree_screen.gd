class_name Gen5EntreeScreen
extends Gen5StoryPage
## What the pages of the Entree share (`monolith_tool.c`): the backdrops, the buttons of text and the light of what is chosen.

const ARCHIVE: StringName = &"monolith"
const BANKS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 69, Gen5Layout.SECOND: 89}
enum Member {
	SPRITES, CELLS, MOTIONS, SPRITE_COLOURS, LOWER_BACK, RECORDS, ROWS = 7, FRAME = 9, UPPER_BACK = 11, STATUS, POWER = 14, MISSION, LOWER_TILES, UPPER_TILES,
	UPPER_COLOURS, LOWER_COLOURS,
}
enum Layer { TALK, FRAME, PICTURE, BACK }
enum Look { WIDE, MEDIUM, BACK = 6, NARROW = 8, MORE_ABOVE, MORE_BELOW, CLEARED = 12, NEW = 15, LEVEL }
enum Line {
	ENTREE, POWERS, MISSIONS, RECORDS, RECORDS_TITLE, TOTAL_LEVEL = 7, WHITE_LEVEL, BLACK_LEVEL, POWER_COUNT, COMPLETED, HOSTED, JOINED, MOST_PLAYERS,
	TOP_SCORES, NUMBER, YES = 32, NO, RECEIVE_ASKED, POWERS_TITLE, RECEIVED, RECEIVE, POWERS_HELP, HELD_TITLE, NONE_HELD, PRICE, WHITE_NEEDED,
	BLACK_NEEDED, MISSIONS_TITLE, MISSIONS_HELP, BEGIN, BEGIN_ASKED, BEGINS, MISSION = 55, TIME, GOAL, SECONDS = 60, LEVEL_NUMBER = 63, MINUTES,
	BEST_COUNT = 69, BEST_SCORE, BEST, FULL, EXCHANGED, CANCEL,
}
const BACK_COLOURS: int = 14 ## Rows.
const TEXT_ROW: int = 13
const BAR_ROW: int = 12
const SPRITE_TEXT_ROW: int = 5
const BACK_GLOW: int = 0x32
const SPRITE_GLOW: int = 0x12
const BLEND: int = 15 ## Sixteenths of the picture, and of the backdrop under it.
const INKS := Vector2i(15, 2)
const DEAD_INKS := Vector2i(2, 1)
const TALK_INKS := Vector3i(1, 2, 15)
const TALK := Rect2i(1, 19, 30, 4)
const WIDTHS: Dictionary[Look, int] = {Look.WIDE: 22, Look.MEDIUM: 18, Look.NARROW: 12} ## Of the buttons' texts, in tiles.
const BACK_AT := Vector2i(240, 180)
const BACK_AREA := Rect2i(232, 172, 17, 17)
const BACK_TURN: int = 5 ## Vertical blanks of each of the three times that it changes its colours.
const LIT: int = 1 ## The row of colours of a button under the cursor.

var state: Gen5State
var texts: PackedStringArray
var by_pen: bool = false ## The last thing chosen was, so that no cursor is shown.
var _cells: Gen4Cells
var _back: Gen4Sprite
var _rows_glow: Gen5EntreeGlow
var _buttons_glow: Gen5EntreeGlow


func _init(game_data: GameData, game_state: Gen5State) -> void:
	super(game_data)
	state = game_state
	texts = data.gen4_text(BANKS[Gen5Layout.family(data.id)])
	top.colours.load(files, ARCHIVE, Member.UPPER_COLOURS, 0, BACK_COLOURS)
	bottom.colours.load(files, ARCHIVE, Member.LOWER_COLOURS, 0, BACK_COLOURS)
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = 0
		surface.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW)
	paint(top, Layer.BACK, ARCHIVE, Member.UPPER_TILES, Member.UPPER_BACK)
	bottom.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS)
	bottom.sprite_colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), SPRITE_TEXT_ROW * Gen4Palette.ROW)
	_cells = Gen4Cells.open(files, ARCHIVE, Member.SPRITES, Member.CELLS, Member.MOTIONS)
	_back = _object(Look.BACK, BACK_AT, 2, 0)
	bottom.set_priority(Layer.PICTURE, 3)
	Gen5Common.load_bar(bottom, data, Layer.FRAME, BAR_ROW)
	bottom.set_priority(Layer.FRAME, 2)
	paint(bottom, Layer.BACK, ARCHIVE, Member.LOWER_TILES, Member.LOWER_BACK)
	_rows_glow = Gen5EntreeGlow.new(bottom.colours, BACK_GLOW)
	_buttons_glow = Gen5EntreeGlow.new(bottom.sprite_colours, SPRITE_GLOW)


func step(now: Gen4Pad) -> void:
	super(now)
	_rows_glow.step()
	_buttons_glow.step()


func _over_back(surface: Gen4Surface, tiles: Member, map: Member) -> Gen4Layer: ## The backdrop shines through it.
	var layer: Gen4Layer = paint(surface, Layer.PICTURE, ARCHIVE, tiles, map, 3)
	layer.mix(BLEND, BLEND)
	return layer


func _object(look: Look, at: Vector2i, priority: int, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(_cells, look, at, priority, order)
	out.speed = Gen4Sprite.SPEED
	return out


## [param at] is its corner; without [param x], centred.
func _caption(text: String, tiles: int, at: Vector2i, inks: Vector2i, priority: int, x: int = -1, letters: int = Gen5Font.NORMAL) -> Gen4Sprite:
	var font: Gen4Font = Gen5Font.of(data, letters)
	var from: int = x if x >= 0 else tiles * Nds2d.TILE / 2 - font.text_width(text) / 2
	var size := Vector2i(tiles, 2)
	var out: Gen4Sprite = bottom.sprite(Gen5Common.text_cells(font, size, [[text, from, 0]], inks), 0, at + size * Nds2d.TILE / 2, priority, 10)
	out.row = SPRITE_TEXT_ROW
	return out


func _button(look: Look, at: Vector2i, line: Line, alive: bool, x: int = -1) -> Array[Gen4Sprite]: ## Its frame and its text.
	var corner: Vector2i = at - Vector2i(WIDTHS[look] * Nds2d.TILE / 2, Nds2d.TILE)
	return [_object(look, at, 1, 11), _caption(texts[line], WIDTHS[look], corner, INKS if alive else DEAD_INKS, 1, x)]


func _window(surface: Gen4Surface, area: Rect2i) -> Gen5Window:
	var out: Gen5Window = Gen5Window.open(surface, data, Layer.TALK, area)
	out.colours(INKS.x, INKS.y, 0)
	out.fill(0)
	return out


func _write(area: Rect2i, text: String, at: Vector2i = Vector2i.ZERO) -> Gen5Window: ## On the upper screen.
	var out: Gen5Window = _window(top, area)
	out.write(Gen5Font.of(data), text, at.x, at.y)
	return out


func _filled(line: Line, words: Dictionary) -> String:
	return Gen4Text.filled(texts[line], words)


func _flashed() -> void: ## Once what was chosen has.
	while _rows_glow.mode == Gen5EntreeGlow.Mode.FLASH or _buttons_glow.mode == Gen5EntreeGlow.Mode.FLASH:
		await stepped


func _wants_back() -> bool: ## Whether the button was pressed, or B.
	if not pad.hit(PokeButton.B) and not pad.touched_in(BACK_AREA):
		return false
	by_pen = pad.touched
	return true


func _go_back() -> void:
	sound(&"SEQ_SE_CANCEL1")
	for turn: int in [LIT, 0, LIT]:
		_back.row = turn
		await wait(BACK_TURN)
	_back.row = 0


func _say(text: String) -> Gen5Window: ## At the player's pace.
	var out: Gen5Window = Gen5Window.open(bottom, data, Layer.TALK, TALK)
	out.dress_up(data, Gen5Window.Edge.SYSTEM)
	out.colours(TALK_INKS.x, TALK_INKS.y, TALK_INKS.z)
	out.fill(TALK_INKS.z)
	await read_out(out, text, int(state.options.get("text_speed", 1)))
	return out


func _answered(marked: Gen5Window = null) -> void: ## Until the player has read it; [param marked] wears the arrow that asks for it.
	var turn: int = 0
	while not (pad.touched or pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		if marked != null:
			marked.cursor(turn * FRAMES / Gen5Printer.CURSOR_PACE % Gen5Printer.ARROW_PLACES)
		turn += 1
		await stepped
	by_pen = pad.touched
	sound(&"SEQ_SE_MESSAGE")


func _agrees() -> bool:
	return await _picked([[texts[Line.YES], 1], [texts[Line.NO], 0]], Vector2i(24, 12), 8) == 1


func _picked(rows: Array, at: Vector2i, wide: int) -> int:
	var menu := Gen5Buttons.new(bottom, data, Layer.TALK, rows, at, wide, true)
	menu.by_pen = by_pen
	menu.point(0)
	return await ask(menu)
