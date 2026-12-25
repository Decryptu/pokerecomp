class_name Gen4IntroOak
extends Gen4IntroPage

## Professor Oak's (`oaks_speech.c`), who does not ask for the rival's name.

enum { CONTROL_INFO, ADVENTURE_INFO, NO_INFO }
enum Text {
	MORNING = 1, WELCOME = 6, TOPICS, CONTROLS = 9, MOVE = 14, WITH_BUTTONS, BUTTONS, MORE_BUTTONS, MARK = 23, MARK_BOX = 25, UNDERSTOOD, ADVENTURE = 28,
	INHABITED = 34, ALONGSIDE, YOURSELF, BOY_OR_GIRL, A_BOY, NAME = 40, NAMED, GO_ON = 43, TOPIC_ROW, YES_ROW = 47, NO_ROW, TOUCH = 60, YES_BUTTON, NO_BUTTON,
}

const BANK: int = 219
const ARCHIVE: StringName = &"intro"
const COLOURS: Dictionary = {RomRegistry.HEARTGOLD: [1, 30], RomRegistry.SOULSILVER: [2, 31]}
const TOP_TILES: int = 0
const BOTTOM_TILES: int = 32
const WHOLE := Rect2i(0, 0, 32, 24)
enum Upper { ROOM, CONTROLS, PAD, BUTTONS, MORE_BUTTONS, ADVENTURE }
const UPPER: Array[int] = [3, 4, 5, 6, 7, 8]
enum Lower { ROOM, CONTROLS, ADVENTURE, UNUSED, GENDERS }
const LOWER: Array[int] = [44, 43, 43, 45, 51]
const LOWER_ROWS: Dictionary = {Lower.CONTROLS: 3, Lower.ADVENTURE: 2}
const PICTURE_MAP: int = 9
const PICTURE_ROW: int = 7
const OAK: Array[int] = [10, 11] ## Tiles and colours.
const PLAYERS: Array = [[12, 16], [17, 21]]
const SHRINKING: Array = [[22, 23, 24, 25], [26, 27, 28, 29]]
const SHRINK_EVERY: int = 9
const ASIDE: int = 52
const PACE: int = 2
const HOURS: Array[int] = [4, 11, 16, 19] ## When each greeting starts; the last one is for the hours before.
const MARILL: int = 183
const MARILL_PICTURE: Array[int] = [64, 65, 66] ## Characters, cells, animations.
const MARILL_COLOURS: int = 63
const MARILL_ROW: int = 4
const MARILL_AT := Vector2i(160, 80)
enum Pose { OUT = 1, STANDING, BALL }
const FLASHES: Array[int] = [16, 12, 8, 4] ## Whiteness a step.
const PAGES: Array = [ ## A text of the buttons, its left, and the picture that comes after it.
	[Text.MOVE, 8, Upper.CONTROLS], [Text.WITH_BUTTONS, 4, Upper.BUTTONS], [Text.BUTTONS, 8, Upper.MORE_BUTTONS], [Text.MORE_BUTTONS, 8, Upper.CONTROLS],
]

var _advance: Gen4IntroAdvance
var _genders: Gen4IntroGenders
var _lower: Array[Gen4Surface] = [bottom]


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state, BANK)
	for number: int in 3:
		bottom.set_priority(number, 0)
	bottom.set_priority(3, 3)
	_load()
	top.layer(3).load_tiles(files, ARCHIVE, TOP_TILES)
	bottom.layer(3).load_tiles(files, ARCHIVE, BOTTOM_TILES)
	_advance = Gen4IntroAdvance.new(bottom, data, _texts[Text.TOUCH])
	_genders = Gen4IntroGenders.new(bottom, data)


func step(pad: Gen4Pad) -> void:
	top.step_sprites()
	bottom.step_sprites()
	_advance.step(pad)
	super(pad)


func _tell() -> void:
	state.gender = 0
	sounds.append({"kind": "music", "id": &"SEQ_GS_POKEMON_THEME", "scene": Gen4AudioEngine.Scene.INTRO})
	sounds.append({"kind": "stop_music"})
	music(&"SEQ_GS_STARTING")
	await stepped
	var topic: int = await _ask_topic()
	while topic != NO_INFO:
		if topic == CONTROL_INFO:
			await _explain_controls()
		else:
			await _explain_adventure()
		topic = await _ask_topic()
	await _greet()
	await _show_marill()
	await _say(Text.YOURSELF)
	while not await _ask_who():
		pass
	await _send_off()
	_enrol()


func _load() -> void: ## The bottom screen's colours and the first map of the top one, as after every return to the speech.
	top.colours.load(files, ARCHIVE, COLOURS[data.id][0], 0, 3)
	bottom.colours.load(files, ARCHIVE, COLOURS[data.id][1], 0, 5)
	bottom.colours.put(Gen4Font.text_colours(data), Gen4IntroButtons.TEXT_ROW * Gen4Palette.ROW)
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.set_colour(0, Color.BLACK)
	_set_upper(Upper.CONTROLS)


func _set_upper(picture: Upper) -> void:
	top.layer(3).load_map(files, ARCHIVE, UPPER[picture])


func _set_lower(picture: Lower) -> void:
	bottom.layer(3).load_map(files, ARCHIVE, LOWER[picture])
	if LOWER_ROWS.has(picture):
		bottom.layer(3).repaint(WHOLE, LOWER_ROWS[picture])


func _show_layers(screen: Gen4Surface, numbers: Array, on: bool = true) -> void:
	for number: int in numbers:
		screen.layer(number).visible = on


func _stand(picture: Array) -> void: ## `OakSpeech_DrawPicOnBgLayer`.
	var layer: Gen4Layer = top.layer(1)
	layer.load_tiles(files, ARCHIVE, picture[0])
	top.colours.load(files, ARCHIVE, picture[1], PICTURE_ROW, 1)
	layer.load_map(files, ARCHIVE, PICTURE_MAP)
	layer.repaint(WHOLE, PICTURE_ROW)


func _middle(number: int, left: int = 4) -> Rect2i: ## The window of a text about the middle of the screen.
	var lines: int = _texts[number].count("\n") + 1
	return Rect2i(left, 12 - lines, 24, lines * 2)


func _until_chosen(menu: RefCounted) -> int: ## A [Gen4IntroButtons]'s, [Gen4IntroYesNo]'s or [Gen4IntroGenders]' answer, back on the step it gives it.
	while true:
		var answer: int = menu.call(&"step", _pad)
		if menu.get(&"pressed"):
			sound(&"SEQ_SE_DP_SELECT")
		if answer != Gen4List.NOTHING:
			return answer
		await stepped
	return Gen4List.NOTHING


func _ask_topic() -> int:
	var topics := Gen4IntroButtons.new(bottom, data, Gen4IntroButtons.Kind.TOPICS)
	_set_upper(Upper.CONTROLS)
	_set_lower(Lower.ROOM)
	_show_layers(top, [0, 3])
	_show_layers(bottom, [0, 3])
	await _shade(DARK, 0)
	await _wait(39)
	await _bring_text(Text.TOPICS, _middle(Text.TOPICS))
	_show_layers(bottom, [2])
	topics.write(_texts.slice(Text.TOPIC_ROW, Text.TOPIC_ROW + 3))
	await stepped
	var topic: int = await _until_chosen(topics)
	await stepped
	await _take_text()
	topics.erase()
	_show_layers(bottom, [0, 1, 2], false)
	await stepped
	await _shade(0, DARK)
	return topic


func _explain_controls() -> void:
	var understood: bool = false
	while not understood:
		_set_upper(Upper.CONTROLS)
		_set_lower(Lower.CONTROLS)
		_advance.show()
		_show_layers(bottom, [0, 3])
		await _shade(DARK, 0)
		for index: int in 4:
			await _show_text(Text.CONTROLS + index, _middle(Text.CONTROLS + index))
		await _show_mark()
		for page: Array in PAGES:
			await _read(page[0], _middle(page[0], page[1]))
			_set_upper(page[2])
			await stepped
		understood = await _ask_understood()
	await _shade(0, DARK)
	_clear()


func _show_mark() -> void: ## The text under it goes with the box, and the first of the buttons' pictures comes.
	await _bring_text(Text.MARK, _middle(Text.MARK))
	await stepped
	await _speak(Text.MARK_BOX)
	while not _pad.hit(PokeButton.A):
		await stepped
	sound(&"SEQ_SE_DP_SELECT")
	await stepped
	await _take_text()
	_set_upper(Upper.PAD)
	await stepped


func _ask_understood() -> bool: ## Back on the step the menu has gone.
	top.layer(0).visible = true
	await _say(Text.UNDERSTOOD)
	_advance.hide()
	var menu := Gen4IntroYesNo.new(bottom, data, [_texts[Text.YES_BUTTON], _texts[Text.NO_BUTTON]])
	await stepped
	var answer: int = await _until_chosen(menu)
	await stepped
	await _mix(bottom.layer(2), false)
	if answer != 0:
		_clear()
		await stepped
	return answer == 0


func _explain_adventure() -> void:
	_set_upper(Upper.ADVENTURE)
	_set_lower(Lower.ADVENTURE)
	_advance.show()
	_show_layers(bottom, [0, 3])
	await _shade(DARK, 0)
	for number: int in range(Text.ADVENTURE, Text.INHABITED):
		await _show_text(number, _middle(number), Gen4Font.INK)
	await _shade(0, DARK)
	_advance.hide()


func _greet() -> void:
	_advance.show()
	_set_upper(Upper.ROOM)
	bottom.layer(1).clear()
	_show_layers(top, [0])
	_show_layers(top, [3], false)
	_show_layers(bottom, [0, 3])
	await _shade(DARK, 0)
	await _wait(39)
	await _speak(Text.MORNING + greeting(Time.get_time_dict_from_system()["hour"]))
	sounds.append({"kind": "fade_out_music", "frames": 6})
	await _wait(5)
	sounds.append({"kind": "stop_music"})
	music(&"SEQ_GS_STARTING2")
	_stand(OAK)
	_show_layers(top, [1, 3])
	var veil: ColorRect = _veil(top, 1)
	for left: int in range(BLEND, 0, -1):
		veil.color = Color(0.0, 0.0, 0.0, float(left) / BLEND)
		await stepped
	top.remove_child(veil)
	veil.free()
	await stepped
	await _say(Text.WELCOME)


static func greeting(hour: int) -> int: ## `OakSpeech_GetTimeOfDayIntroMsg`, counted from the morning's.
	return posmod(HOURS.bsearch(hour, false) - 1, HOURS.size() + 1)


func _show_marill() -> void:
	top.sprite_colours.load(files, ARCHIVE, MARILL_COLOURS, MARILL_ROW, 2)
	var own: PackedByteArray = top.sprite_colours.bytes.duplicate()
	await stepped
	await _slide(top.layer(1), -ASIDE, PACE)
	await _speak(Text.INHABITED)
	var marill: Gen4Sprite = top.sprite(Gen4Cells.open(files, ARCHIVE, MARILL_PICTURE[0], MARILL_PICTURE[1], MARILL_PICTURE[2]), Pose.BALL, MARILL_AT)
	marill.row = MARILL_ROW
	marill.speed = Gen4Sprite.SPEED
	await _wait(30)
	sound(&"SEQ_SE_DP_BOWA2")
	for white: int in FLASHES:
		for surface: Gen4Surface in [top, bottom]:
			surface.brightness = white
		await stepped
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = 0
	marill.play(Pose.OUT)
	top.sprite_colours.blend(MARILL_ROW * Gen4Palette.ROW, Gen4Palette.ROW, Color.WHITE, BLEND, own)
	await stepped
	while not marill.finished():
		await stepped
	for white: int in range(BLEND - 1, -1, -1):
		top.sprite_colours.blend(MARILL_ROW * Gen4Palette.ROW, Gen4Palette.ROW, Color.WHITE, white, own)
		if white == 0:
			marill.play(Pose.STANDING)
			sounds.append({"kind": "cry", "species": MARILL})
		await stepped
	await _wait(40)
	await _say(Text.ALONGSIDE)
	await _blend(marill, false)
	top.remove_child(marill)
	marill.free()
	await _wait(30)
	await stepped
	await _slide(top.layer(1), 0, PACE)


func _ask_who() -> bool: ## False to be asked again.
	await _speak(Text.BOY_OR_GIRL)
	await _shade(0, DARK, _lower)
	_advance.hide()
	_show_layers(bottom, [0], false)
	_set_lower(Lower.GENDERS)
	_genders.show(Gen4IntroGenders.BOTH)
	bottom.layer(2).clear()
	await _shade(DARK, 0, _lower)
	_genders.begin(state.gender)
	state.gender = await _until_chosen(_genders)
	await stepped
	_leave_one()
	await stepped
	await _say(Text.A_BOY + state.gender)
	var sure: Gen4IntroButtons = _put_yes_no()
	await stepped
	_show_layers(bottom, [0, 2])
	if not await _is_sure(sure):
		await _go_back(sure)
		return false
	await stepped
	await _say(Text.NAME)
	await _wait(40)
	sure.erase()
	state.player_name = await _ask_name(Gen4NamingPage.Kind.PLAYER)
	return await _confirm_name()


func _leave_one() -> void: ## Of the two frames.
	bottom.layer(3).fill(Rect2i(16 * (state.gender ^ 1), 0, 16, 23), 1)
	_genders.show(state.gender)


func _put_yes_no() -> Gen4IntroButtons:
	var out := Gen4IntroButtons.new(bottom, data, Gen4IntroButtons.Kind.BOY + state.gender)
	out.write([_texts[Text.YES_ROW], _texts[Text.NO_ROW]])
	return out


func _is_sure(menu: Gen4IntroButtons) -> bool:
	var answer: int = await _until_chosen(menu)
	_clear()
	await stepped
	return answer == 0


func _go_back(menu: Gen4IntroButtons) -> void: ## To the question before.
	await _drop_yes_no(menu)
	_genders.settle()
	await _dim(DARK, 0, _lower)
	_advance.show()
	await stepped


func _drop_yes_no(menu: Gen4IntroButtons) -> void:
	await _dim(0, DARK, _lower)
	_show_layers(bottom, [1, 2], false)
	_genders.show(Gen4IntroGenders.NEITHER)
	_set_lower(Lower.CONTROLS)
	menu.erase()


func _confirm_name() -> bool:
	_load()
	var sure: Gen4IntroButtons = _put_yes_no()
	_set_lower(Lower.GENDERS)
	_leave_one()
	_show_layers(top, [0, 1, 3])
	_show_layers(bottom, [0, 2, 3])
	fade(DARK, 0)
	await stepped
	await _say(Text.NAMED + state.gender)
	if not await _is_sure(sure):
		await _go_back(sure)
		return false
	await stepped
	await _drop_yes_no(sure)
	_advance.show()
	await _shade(DARK, 0, _lower)
	return true


func _send_off() -> void:
	await _say(Text.GO_ON)
	await _shade(0, DARK)
	_stand(PLAYERS[state.gender])
	_show_layers(top, [0], false)
	fade(DARK, 0)
	await _wait(1)
	_advance.hide()
	await _wait(30)
	sound(&"SEQ_SE_GS_HERO_SHUKUSHOU")
	await stepped
	for tiles: int in SHRINKING[state.gender]:
		top.layer(1).load_tiles(files, ARCHIVE, tiles)
		await _wait(SHRINK_EVERY - 1)
	await _shade(0, DARK)
