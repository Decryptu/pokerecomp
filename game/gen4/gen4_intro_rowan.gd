class_name Gen4IntroRowan
extends Gen4IntroPage

## Professor Rowan's (`rowan_intro_app.c`; Diamond and Pearl's own is `ov59_Intro.c`). Member
## numbers are Platinum's: the older archive lacks a palette of either screen.

enum { CONTROL_INFO = 1, ADVENTURE_INFO, NO_INFO }
enum Text {
	HELLO, ROWAN, CONTROLS, CONTROLS_X, CONTROLS_TOUCH, CONTROLS_MARK, MARK, UNDERSTOOD, USE_PEN, ANYTHING_ELSE, ADVENTURE, INHABITED = 16,
	HAVE_BALL, USE_PEN_ON_BALL, ALONGSIDE, YOURSELF, BOY_OR_GIRL, A_BOY, A_GIRL, NAME, A_BOY_NAMED, A_GIRL_NAMED, SO_YOURE, RIVAL, RIVAL_NAMED,
	GO_ON, CONTROL_ROW, YES_ROW = 34, NO_ROW, NEW_NAME,
}

const ARCHIVE: StringName = &"intro"
const BANKS: Dictionary = {&"diamond": 341, &"platinum": 389}
const COLOURS: Dictionary = {RomRegistry.DIAMOND: [1, 24], RomRegistry.PEARL: [2, 25], RomRegistry.PLATINUM: [3, 27]} ## Each archive's own numbers.
const TOP_TILES: int = 0
const BOTTOM_TILES: int = 24
const TOP_MAPS: Array[int] = [4, 5, 6, 7, 8] ## The room, the controls' three pictures, the adventure's.
const BOTTOM_MAPS: Array[int] = [28, 29, 29, 30, 31] ## The room, the controls, the adventure, an answer by pen, the ball.
const BOTTOM_ROWS: Dictionary = {1: 3, 2: 2}
const WHOLE := Rect2i(0, 0, 32, 24)
const PICTURE_MAP: int = 23
const PICTURE_ROW: int = 6 ## Before background 1's.
const ROWAN: Array[int] = [19, 20]
const RIVAL_PICTURE: Array[int] = [21, 22]
const PLAYERS: Array = [[[9, 10, 11, 12], 13], [[14, 15, 16, 17], 18]] ## Four tile sets of a run, and the colours.
const SHRINKING: Array = [[42, 43, 44, 45], [46, 47, 48, 49]]
const SHRINK_EVERY: int = 9
const RUN_EVERY: int = 5
const ASIDE: int = 48
const PACE: int = 4
const DIM: int = 6
const BALL_MAP: int = 40
const BALL_COLOURS: int = 41
const BALL_TILES: Array[int] = [32, 33, 34]
const BALL_FIRST: int = 0x20
const BALL_AT := Vector2i(128, 100)
const BALL_RADIUS: int = 16
const BALL_EVERY: int = 5
const BALL_SOUNDS: Dictionary = {&"diamond": &"SEQ_SE_DP_BOWA2", &"platinum": &"SEQ_SE_DP_SLOT01"}
const FLASHES: Array[int] = [0, 16, 0, 4, 8, 12, 16] ## Whiteness a step.
const ANSWER_AT := Vector2i(12, 8)
const ANSWER_ROW: int = 12
const INFO_AREA := Rect2i(1, 3, 16, 6)
const YES_NO_AREA := Rect2i(2, 3, 6, 4)
const NAMES_AREA := Rect2i(2, 3, 14, 10)
const RIVAL_NAMES: Dictionary = {RomRegistry.DIAMOND: 37, RomRegistry.PLATINUM: 37, RomRegistry.PEARL: 41} ## The first of four.
const CONTROL_LEFT: int = 8
const ADVENTURE_LEFT: int = 4
const TEXT_WIDE: int = 24

var _family: StringName
var _whites: Array[ColorRect] = []


func _init(game_data: GameData, game_state: Gen4State) -> void:
	_family = Gen4Layout.family(game_data.id)
	super(game_data, game_state, BANKS[_family])
	top.layer(3).load_tiles(files, ARCHIVE, _member(TOP_TILES))
	bottom.layer(3).load_tiles(files, ARCHIVE, _member(BOTTOM_TILES))
	top.colours.load(files, ARCHIVE, COLOURS[data.id][0], 0, 3)
	bottom.colours.load(files, ARCHIVE, COLOURS[data.id][1], 0, 5)
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.set_colour(0, Color.BLACK)
	_set_room(0, 0)


func _tell() -> void:
	sounds.append({"kind": "music", "id": &"SEQ_OPENING", "scene": Gen4AudioEngine.Scene.INTRO})
	sounds.append({"kind": "stop_music"})
	top.layer(0).visible = true
	bottom.layer(3).visible = true
	await _shade(DARK, 0)
	await _wait(39)
	await _say(Text.HELLO, true)
	music(&"SEQ_OPENING")
	_stand(1, ROWAN)
	top.brightness = DARK
	top.layer(3).visible = true
	top.layer(1).visible = true
	await _shade(DARK, 0, [top] as Array[Gen4Surface], 16, 4)
	await _say(Text.ROWAN)
	await _give_info()
	await _show_ball()
	while not await _ask_who():
		pass
	await _ask_rival()
	await _send_off()
	open(Gen4IntroTv.new(data), func(_answer: Dictionary) -> void: _enrol())


func _member(number: int) -> int:
	return number if _family == &"platinum" else number - int(number > 3) - int(number > 27)


func _set_room(upper: int, lower: int) -> void:
	top.layer(3).load_map(files, ARCHIVE, _member(TOP_MAPS[upper]))
	bottom.layer(3).load_map(files, ARCHIVE, _member(BOTTOM_MAPS[lower]))
	if BOTTOM_ROWS.has(lower):
		bottom.layer(3).repaint(WHOLE, BOTTOM_ROWS[lower])


func _stand(number: int, picture: Array[int]) -> void: ## `RowanIntro_LoadTilemap`: tiles and colours, on a background of the top screen.
	var layer: Gen4Layer = top.layer(number)
	layer.load_tiles(files, ARCHIVE, _member(picture[0]))
	top.colours.load(files, ARCHIVE, _member(picture[1]), PICTURE_ROW + number, 1)
	layer.load_map(files, ARCHIVE, _member(PICTURE_MAP))
	layer.repaint(WHOLE, PICTURE_ROW + number)


func _player_picture(gender: int) -> Array[int]:
	return [PLAYERS[gender][0][0], PLAYERS[gender][1]]


func _yes_no(last: Array = []) -> bool:
	return await _choose([[_texts[Text.YES_ROW], YES], [_texts[Text.NO_ROW], NO]], YES_NO_AREA, last) == YES


func _give_info() -> void:
	var rows: Array = []
	for index: int in 3:
		rows.append([_texts[Text.CONTROL_ROW + index], CONTROL_INFO + index])
	while true:
		await _slide(top.layer(1), -ASIDE, PACE)
		var wanted: int = await _choose(rows, INFO_AREA, [ADVENTURE_INFO], false)
		if wanted == NO_INFO:
			break
		await _shade(0, DARK)
		_clear()
		top.layer(1).visible = false
		if wanted == CONTROL_INFO:
			await _explain_controls()
		else:
			await _explain_adventure()
		_clear()
		top.layer(0).visible = true
		_set_room(0, 0)
		top.layer(1).visible = true
		top.layer(1).scroll.x = 0
		await _shade(DARK, 0)
		await _say(Text.ANYTHING_ELSE)
	await _slide(top.layer(1), 0, PACE)


func _explain_controls() -> void:
	_set_room(1, 1)
	await _shade(DARK, 0)
	while true:
		await _show_text(Text.CONTROLS, Rect2i(CONTROL_LEFT, 3, TEXT_WIDE, 18))
		top.layer(3).load_map(files, ARCHIVE, _member(TOP_MAPS[2]))
		await stepped
		await _show_text(Text.CONTROLS_X, Rect2i(CONTROL_LEFT, 7, TEXT_WIDE, 12))
		top.layer(3).load_map(files, ARCHIVE, _member(TOP_MAPS[3]))
		await stepped
		await _show_text(Text.CONTROLS_TOUCH, _middle(Text.CONTROLS_TOUCH, 4, 12))
		await _say(Text.MARK)
		await _show_text(Text.CONTROLS_MARK, _middle(Text.CONTROLS_MARK, 4, 10))
		top.layer(0).visible = true
		await stepped
		await _say(Text.UNDERSTOOD)
		var understood: bool = await _ask_by_pen()
		await _blend(bottom.layer(2), false)
		bottom.layer(2).clear()
		if understood:
			break
		_clear()
		_set_room(1, 1)
	await _shade(0, DARK)


func _middle(number: int, from: int, rows: int) -> Rect2i: ## A text's window about the middle of [param rows]; Diamond and Pearl write from the top.
	var lines: int = _texts[number].count("\n") + 1
	return Rect2i(CONTROL_LEFT, from, TEXT_WIDE, rows) if _family == &"diamond" else Rect2i(CONTROL_LEFT, from + rows / 2 - lines, TEXT_WIDE, lines * 2)


func _ask_by_pen() -> bool:
	var buttons := Gen4TouchYesNo.new(bottom, data, 2, ANSWER_AT, 1, ANSWER_ROW)
	bottom.layer(2).visible = true
	bottom.layer(3).load_map(files, ARCHIVE, _member(BOTTOM_MAPS[3]))
	await stepped
	var begun: bool = false
	var told: bool = false ## Whoever goes on pressing has no pen: A is yes, and B no.
	while true:
		if told and not begun and _hit_either():
			var agreed: bool = _pad.hit(PokeButton.A)
			await stepped
			return agreed
		if not begun and not _pad.pressed.is_empty():
			await stepped
			await _say(Text.USE_PEN)
			told = true
			continue
		var answer: int = buttons.step(_pad)
		if buttons.pressed:
			begun = true
			sound(&"SEQ_SE_DP_BUTTON9")
		await stepped
		if answer != Gen4List.NOTHING:
			return answer == YES
	return false


func _explain_adventure() -> void:
	_set_room(4, 2)
	await _shade(DARK, 0)
	for number: int in range(Text.ADVENTURE, Text.INHABITED):
		var lines: int = _texts[number].count("\n") + 1
		await _show_text(number, Rect2i(ADVENTURE_LEFT, 12 - lines, TEXT_WIDE, lines * 2), Gen4Font.INK)
	await _shade(0, DARK)


func _show_ball() -> void:
	await _say(Text.INHABITED)
	var lower: Array[Gen4Surface] = [bottom]
	await _shade(0, DARK, lower)
	var ball: Gen4Layer = bottom.layer(2)
	ball.load_map(files, ARCHIVE, _member(BALL_MAP))
	ball.repaint(WHOLE, 9)
	bottom.colours.load(files, ARCHIVE, _member(BALL_COLOURS), 7, 3)
	ball.put_tiles(PackedByteArray(), 0)
	ball.load_tiles(files, ARCHIVE, _member(BALL_TILES[0]), BALL_FIRST)
	ball.visible = true
	bottom.layer(3).load_map(files, ARCHIVE, _member(BOTTOM_MAPS[4]))
	await _shade(DARK, 0, lower)
	await _say(Text.HAVE_BALL)
	var told: bool = false ## The next A opens it, for whoever has no pen.
	while not (told and _pad.hit(PokeButton.A) or _pad.touched and Vector2i(_pad.touch - BALL_AT).length_squared() <= BALL_RADIUS * BALL_RADIUS):
		var pressed: bool = not _pad.pressed.is_empty()
		await stepped
		if pressed:
			await _say(Text.USE_PEN_ON_BALL)
			told = true
	_clear()
	await stepped
	for index: int in range(1, BALL_TILES.size()):
		ball.load_tiles(files, ARCHIVE, _member(BALL_TILES[index]), BALL_FIRST)
		await _wait(BALL_EVERY - 1)
	sound(BALL_SOUNDS[_family])
	await stepped
	for white: int in FLASHES:
		_whiten(white)
		await stepped
	await _let_out()
	await _wait(40)
	await _say(Text.ALONGSIDE, true)
	await _blend(top.layer(2), false)
	top.set_priority(2, 1)
	await _wait(30)
	await _say(Text.YOURSELF)
	await _blend(top.layer(1), false)


func _let_out() -> void:
	var jump := Gen4IntroJump.new(data, [top, bottom] as Array[Gen4Surface])
	bottom.layer(2).visible = false
	bottom.layer(3).load_map(files, ARCHIVE, _member(BOTTOM_MAPS[0]))
	var rows: Array = Gen4IntroJump.path(_family)
	for index: int in rows.size():
		jump.show(rows[index], index)
		_whiten(maxi(BLEND - index, 0))
		await stepped
	sounds.append({"kind": "cry", "species": jump.species})
	jump.settle()
	await stepped


func _whiten(sixteenths: int) -> void: ## The brightness of all but the backgrounds the Pokémon jumps on.
	if _whites.is_empty():
		_whites = [_veil(top, 0), _veil(bottom, 2)]
	for white: ColorRect in _whites:
		white.color = Color(1.0, 1.0, 1.0, float(sixteenths) / BLEND)


func _ask_who() -> bool: ## False to be asked again.
	for gender: int in 2:
		_stand(gender + 1, _player_picture(gender))
		top.layer(gender + 1).scroll.x = ASIDE * (gender * 2 - 1)
	await stepped
	await _blend(top.layer(1), true)
	await _blend(top.layer(2), true)
	await _say(Text.BOY_OR_GIRL)
	await _ask_gender()
	var chosen: Gen4Layer = top.layer(1 + state.gender)
	await _blend(top.layer(2 - state.gender), false, DIM)
	await _slide(chosen, 0, PACE)
	await _say(Text.A_BOY + state.gender)
	if not await _yes_no([NO, Gen4List.CANCEL]):
		await _blend(chosen, false)
		return false
	await _say(Text.NAME)
	await stepped
	state.player_name = await _ask_name(Gen4NamingPage.Kind.PLAYER)
	_stand(1 + state.gender, _player_picture(state.gender))
	await stepped
	await _shade(DARK, 0)
	await _say(Text.A_BOY_NAMED + state.gender)
	var sure: bool = await _yes_no([YES, NO, Gen4List.CANCEL])
	await _blend(chosen, false)
	return sure


func _ask_gender() -> void: ## The one the cursor is on runs, the other is dim.
	state.gender = 0
	var frames: Array[int] = [0, 0]
	var waits: Array[int] = [0, 0]
	while not _pad.hit(PokeButton.A):
		if _pad.hit(PokeButton.LEFT) or _pad.hit(PokeButton.RIGHT):
			state.gender ^= 1
			sound(&"SEQ_SE_DP_SELECT")
		var gender: int = state.gender
		top.layer(1 + gender).modulate.a = 1.0
		top.layer(2 - gender).modulate.a = float(DIM) / BLEND
		if waits[gender] > 0:
			waits[gender] -= 1
		else:
			frames[gender] = (frames[gender] + 1) % 4
			waits[gender] = RUN_EVERY - 1
			top.layer(1 + gender).load_tiles(files, ARCHIVE, _member(PLAYERS[gender][0][frames[gender]]))
		await stepped
	await stepped


func _ask_rival() -> void:
	var stage: Gen4Layer = top.layer(1)
	_stand(1, ROWAN)
	stage.scroll.x = 0
	await stepped
	await _blend(stage, true)
	await _say(Text.SO_YOURE)
	await _blend(stage, false)
	_stand(1, RIVAL_PICTURE)
	await stepped
	await _blend(stage, true)
	var rows: Array = [[_texts[Text.NEW_NAME], 0]]
	for index: int in 4:
		rows.append([_texts[int(RIVAL_NAMES[data.id]) + index], index + 1])
	while true:
		await _say(Text.RIVAL)
		await _slide(stage, -ASIDE, PACE)
		var chosen: int = await _choose(rows, NAMES_AREA, [], false)
		if chosen > 0:
			state.rival_name = rows[chosen][0]
			await _slide(stage, 0, PACE)
		else:
			await stepped
			state.rival_name = await _ask_name(Gen4NamingPage.Kind.RIVAL)
			stage.scroll.x = 0
			await _shade(DARK, 0)
		await _say(Text.RIVAL_NAMED)
		if await _yes_no([YES]):
			break
	await _blend(stage, false)


func _send_off() -> void:
	var stage: Gen4Layer = top.layer(1)
	_stand(1, ROWAN)
	await stepped
	await _blend(stage, true)
	await _wait(30)
	await _say(Text.GO_ON)
	sounds.append({"kind": "fade_out_music", "frames": 50})
	await _blend(stage, false)
	_clear()
	await _wait(30)
	_stand(1, _player_picture(state.gender))
	await stepped
	await _blend(stage, true)
	await _wait(30)
	for tiles: int in SHRINKING[state.gender]:
		stage.load_tiles(files, ARCHIVE, _member(tiles))
		await _wait(SHRINK_EVERY - 1)
	await stepped
	await _shade(0, DARK)
