class_name Gen4BattleHallPage
extends Gen4Page
## `applications/frontier/battle_hall/main.c`: the type to battle next, from a grid of four by five with each one's
## rank. Answers `square`.

signal stepped

enum Entry { SURE = 24, MATRON = 31, MATRON_COMES }
enum Anim { ASKED, SQUARE, SUMMARY }
enum Look { PLAIN = 0, REFUSED = 3, CHOSEN = 5 } ## Palettes of a square.

const PICTURES: StringName = &"frontier_bg"
const TILES: int = 23
const MAP: int = 24
const COLOURS: Dictionary[StringName, Vector2i] = {&"platinum": Vector2i(134, 38), &"heartgold": Vector2i(153, 54)} ## Of the backgrounds and the sprites.
const CURSOR := Vector3i(12, 14, 13) ## Tiles, cells and animations.
const ROOM: int = 10 ## The [Gen4FrontierRoom] whose texts these are.
const TALK_LAYER: int = 0
const TEXT_LAYER: int = 1
const BACK_LAYER: int = 3
const WIDE: int = 4
const TALL: int = 5
const STEP := Vector2i(64, 36)
const FIRST := Vector2i(32, 16) ## The first square's middle.
const FOOT := Vector2i(128, 168) ## That of the two that open the summary.
const ICON := Vector2i(160, 160)
const ICON_ROW: int = 2
const RANKS := Rect2i(1, 0, 31, 22)
const NAME := Rect2i(10, 20, 9, 2)
const ANSWERS := Vector2i(24, 13)
const ROWS: Array[int] = [0, 5, 9, 14, 18, 23] ## Where each row of squares begins, in tiles.
const STRIPES: Array[int] = [2, 6, 11, 15, 20] ## The coloured edge of each row's.
const WAIT: int = 8
const MATRON: int = 19

var state: Gen4State
var rules: Gen4FrontierBattleHall
var at: int
var _pad: Gen4Pad
var _talk: Gen4Talk
var _name: Gen4Window
var _cursor: Gen4Sprite
var _icon: Gen4Sprite
var _before: int = 0 ## The last square that was not the summary's.
var _chosen: int = 0 ## Before she came: that type is the one whose rank goes up.
var _matron: bool = false


func _init(game_data: GameData, game_state: Gen4State, of: Gen4FrontierBattleHall) -> void:
	super(game_data)
	state = game_state
	rules = of
	at = rules.type_index()
	var family: StringName = Gen4Layout.family(data.id)
	top.colours.load(files, PICTURES, COLOURS[family].x, 0, 6)
	top.sprite_colours.load(files, &"frontier_obj", COLOURS[family].y, 0, ICON_ROW)
	top.sprite_colours.put(Gen4Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW)
	top.layer(BACK_LAYER).load_tiles(files, PICTURES, TILES)
	top.layer(BACK_LAYER).load_map(files, PICTURES, MAP)
	var lower: Vector3i = Gen4FrontierRoom.LOWER[family]
	bottom.colours.load(files, PICTURES, lower.z, 0, 1)
	bottom.layer(0).load_tiles(files, PICTURES, lower.x)
	bottom.layer(0).load_map(files, PICTURES, lower.y)
	_talk = Gen4Talk.new(self, state.options)
	_talk.layer = TALK_LAYER
	_write()
	_gray()
	_cursor = top.sprite(Gen4Cells.open(files, &"frontier_obj", CURSOR.x, CURSOR.y, CURSOR.z), Anim.SQUARE, _middle())
	_cursor.speed = 1.0
	var mon: Dictionary = rules.fighters()[0]
	_icon = top.sprite(Gen4Pics.icon(data, int(mon["species"]), int(mon.get("form", 0))), Gen4PartyPanels.Icon.FULL, ICON)
	_icon.row = ICON_ROW + Gen4Pics.icon_row(data, int(mon["species"]), int(mon.get("form", 0)))
	_icon.speed = 1.0
	_place()
	fade(DARK, 0, 6, 3)
	_run()


func step(pad: Gen4Pad) -> void:
	_pad = pad
	_talk.step(pad)
	top.step_sprites()
	stepped.emit()


func _write() -> void:
	var font: Gen4Font = Gen4Font.of(data, Gen4Font.SYSTEM)
	var window: Gen4Window = text_window(top, TEXT_LAYER, RANKS)
	window.colours(1, 2, 0)
	for square: int in WIDE * TALL:
		var type: int = Gen4FrontierBattleHall.GRID[square]
		if type == Gen4FrontierBattleHall.SUMMARY:
			continue
		var corner := Vector2i(square % WIDE, square / WIDE) * STEP
		window.write(font, data.gen4_names(&"type_names")[type], corner.x + 1, corner.y + 16)
		if square != MATRON:
			window.colours(15, 14, 0)
			Gen4Digits.number(window, data, _shown_rank(square), corner + Vector2i(18, 4))
			window.colours(1, 2, 0)
	_name = text_window(top, TALK_LAYER, NAME)
	_name.colours(1, 2, 0)
	_name.write(font, data.gen4_names(&"species_names")[int(rules.fighters()[0]["species"])])


func _shown_rank(square: int) -> int:
	return mini(rules.rank(mini(square, Gen4FrontierBattleHall.TYPES - 1)) + 1, Gen4FrontierBattleHall.MOST_RANK)


func _gray() -> void: ## `GrayOutUnselectableCells`
	if _matron:
		_paint(MATRON, Look.PLAIN)
		for square: int in MATRON - 2:
			_paint(square, Look.REFUSED)
		return
	for square: int in Gen4FrontierBattleHall.TYPES - 1:
		if _refused(square):
			_paint(square, Look.REFUSED)
	_paint(MATRON, Look.REFUSED)


func _refused(square: int) -> bool:
	if _matron:
		return square != MATRON
	return square == MATRON or rules.rank(mini(square, Gen4FrontierBattleHall.TYPES - 1)) >= Gen4FrontierBattleHall.MOST_RANK


func _paint(square: int, look: Look) -> void: ## `ChangeCellBackground`
	var row: int = square / WIDE
	var layer: Gen4Layer = top.layer(BACK_LAYER)
	layer.repaint(Rect2i(square % WIDE * 8, ROWS[row], 8, ROWS[row + 1] - ROWS[row]), look)
	if look == Look.PLAIN:
		layer.repaint(Rect2i(square % WIDE * 8, STRIPES[row], 1, 2 if square % (2 * WIDE) < 4 else 3), 1 if square < 9 else 2)


func _middle() -> Vector2i:
	return FOOT if _on_summary() else FIRST + Vector2i(at % WIDE, at / WIDE) * STEP


func _on_summary() -> bool:
	return Gen4FrontierBattleHall.GRID[at] == Gen4FrontierBattleHall.SUMMARY


func _place() -> void:
	_cursor.play(Anim.SUMMARY if _on_summary() else Anim.SQUARE)
	_cursor.position = Vector2(_middle())


func _run() -> void:
	await stepped
	while fading():
		await stepped
	while true:
		if _move():
			sound(&"SEQ_SE_DP_SELECT")
			_place()
		if _pad.hit(PokeButton.A):
			if _on_summary():
				sound(&"SEQ_SE_DP_DECIDE")
				await _summary()
			elif _refused(at):
				sound(&"SEQ_SE_DP_BOX03")
			elif await _agree():
				break
		await stepped
	leave({"square": _chosen if _matron else at})


func _move() -> bool: ## `UpdateCursorPosition`
	var from: int = at
	var summary: bool = _on_summary()
	if not summary:
		_before = at
	if _pad.hit(PokeButton.LEFT):
		at = WIDE * (TALL - 1) if summary else at - 1 if at % WIDE > 0 else at + WIDE - 1
	elif _pad.hit(PokeButton.RIGHT):
		at = MATRON if summary else at + 1 if at % WIDE < WIDE - 1 else at - WIDE + 1
	elif _pad.hit(PokeButton.UP):
		at = (13 if _before % WIDE < 2 else 14) if summary else posmod(at - WIDE, WIDE * TALL)
	elif _pad.hit(PokeButton.DOWN):
		at = (1 if _before % WIDE < 2 else 2) if summary else (at + WIDE) % (WIDE * TALL)
	return at != from


func _agree() -> bool:
	var chosen: int = at
	sound(&"SEQ_SE_DP_DECIDE")
	_paint(at, Look.CHOSEN)
	for wait: int in WAIT:
		await stepped
	var texts: PackedStringArray = data.gen4_text(Gen4Tables.of(files, &"frontier_scenes").decode_u16(ROOM * Gen4FrontierRoom.ROW_SIZE + Gen4FrontierRoom.Row.TEXTS))
	_name.visible = false
	_icon.visible = false
	_talk.say(Gen4Text.filled(texts[Entry.MATRON if _matron else Entry.SURE], {0: data.gen4_names(&"type_names")[Gen4FrontierBattleHall.GRID[at]], 1: str(_shown_rank(at))}), {"instant": true})
	_cursor.play(Anim.ASKED)
	_talk.yes_no(ANSWERS, 7)
	while _talk.answer == Gen4List.NOTHING:
		await stepped
	if _talk.answer != 1:
		_close_talk()
		_paint(at, Look.PLAIN)
		return false
	if rules.head() == Gen4FrontierBattleHall.Kind.NORMAL or _matron:
		sound(&"SEQ_SE_DP_UG_020")
		return true
	await _matron_comes(texts)
	_paint(chosen, Look.REFUSED)
	_chosen = chosen
	return false


func _matron_comes(texts: PackedStringArray) -> void: ## Whatever was chosen, she is the next to battle.
	_talk.say(texts[Entry.MATRON_COMES])
	while _talk.printing():
		await stepped
	_matron = true
	_gray()
	at = MATRON
	_close_talk()


func _close_talk() -> void:
	_talk.close_box()
	_name.visible = true
	_icon.visible = true
	_place()


func _summary() -> void:
	var done: Array[bool] = [false]
	fade(0, DARK, 6, 1, func() -> void:
		open(Gen4SummaryPage.open_for(data, state, {"list": rules.fighters(), "locked": true}), func(_answer: Dictionary) -> void:
			fade(DARK, 0, 6, 3, func() -> void: done[0] = true)))
	while not done[0]:
		await stepped
