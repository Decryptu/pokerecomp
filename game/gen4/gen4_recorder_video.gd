class_name Gen4RecorderVideo
extends RefCounted

## One battle of the Vs. Recorder: looked at and played again (`ov62_02235E64.c`), or deleted (`ov62_02247D74.c`).

const TILES: int = 62
const VIEW_MAP: int = 6
const QUESTION_MAP: int = 84
const EXIT_CELLS: Array[int] = [49, 26, 27]
const EXIT_AT := Vector2i(80, 168)
const LABEL := Rect2i(8, 3, 16, 2)
const ANSWERS: Array[Rect2i] = [Rect2i(4, 6, 10, 2), Rect2i(18, 6, 10, 2)]
const FIRST_PRIORITIES: Array[int] = [0, 3, 0, 2]
const SECOND_PRIORITIES: Array[int] = [0, 3, 1, 2]
enum Touch { SIDES, PLAY, EXIT }
const VIEWED: Array[Rect2i] = [Rect2i(0x40, 0x10, 0x88, 0x20), Rect2i(0x58, 0x40, 0x50, 0x30), Rect2i(0x50, 0x98, 0x60, 0x20)]
const ANSWERED: Array[Rect2i] = [Rect2i(0x20, 0x28, 0x58, 0x20), Rect2i(0x90, 0x28, 0x58, 0x20)]
enum Said { EXIT = 3, PROFILE = 121, YES = 130, SURE = 282, REALLY = 283, GONE = 285 }
const LOADING: int = 5 ## Steps that the cartridge is busy
const DELETING: int = 15
const BRAINS: Array[int] = [97, 99, 100, 101, 102] ## The trainers of `sub_0208BE80`, whose song is another.
const SEEN: int = 8 ## Steps, and so many sixteenths of the pages' background, over as much less than 31 of the bars.
const UNDER := Vector2i(31, 3)

var _page: Gen4RecorderPage
var _slot: int
var _windows: Array[Gen4Window] = []
var _exit: Gen4RecorderButton
var _sides: Gen4RecorderSides
var _in_profile: bool = false


func _init(page: Gen4RecorderPage, slot: int) -> void:
	_page = page
	_slot = slot
	_sides = Gen4RecorderSides.new(page)


func watch() -> void:
	await _begin()
	_exit = _page.exit_button(EXIT_CELLS, EXIT_AT, Said.EXIT)
	_page.second.layer(3).load_map(_page.files, Gen4Recorder.ARCHIVE, VIEW_MAP)
	await _page.clock.steps(LOADING)
	await _show()
	while true:
		await _page.clock.steps(1)
		var touched: int = _touched(VIEWED)
		if touched == Touch.EXIT:
			break
		if touched == Touch.SIDES:
			await _turn()
		elif touched == Touch.PLAY:
			await _play()
	_drop_windows()
	_sides.clear()
	await _blend(false, [_page.first, _page.second], true)
	_exit.discard()
	await _page.clock.steps(1)
	await _end()


func erase() -> void:
	await _begin()
	_page.second.layer(3).load_map(_page.files, Gen4Recorder.ARCHIVE, QUESTION_MAP)
	_page.second.layer(3).visible = true
	for index: int in ANSWERS.size():
		_write(ANSWERS[index], Said.YES + index)
	await _blend(true, [_page.second], true)
	await _page.clock.steps(1)
	_page.second.layer(2).visible = true
	_page.say(_page.first, _page.text(Said.SURE, {0: _page.recorder.profile(_page.recorder.video(_slot))["name"]}))
	var sure: bool = await _answer()
	if sure:
		_page.say(_page.first, _page.text(Said.REALLY))
		sure = await _answer()
	if not sure:
		_page.unsay(_page.first)
	_drop_windows()
	await _blend(false, [_page.second], true)
	if sure:
		await _page.clock.steps(DELETING)
		_page.recorder.erase(_slot)
		_page.say(_page.first, _page.text(Said.GONE))
		await _page.clock.until(func() -> bool: return _page.pad.touched)
		_page.unsay(_page.first)
	await _page.clock.steps(2)
	await _end()


func _answer() -> bool:
	var out: Array[int] = [-1]
	await _page.clock.until(func() -> bool:
		out[0] = _touched(ANSWERED)
		return out[0] >= 0)
	return out[0] == 0


func _touched(areas: Array[Rect2i]) -> int:
	var out: int = areas.find_custom(func(area: Rect2i) -> bool: return _page.pad.touched_in(area))
	if out >= 0:
		_page.ring()
		_page.sound(Gen4RecorderPage.ACCEPT)
	return out


# --- To and from the menu -------------------------------------------------------------------------------------------

func _begin() -> void: ## The menu goes, and the screens change places.
	for sixteenths: int in range(2, Gen4RecorderPage.WHOLE + 1, 2):
		await _page.clock.steps(1)
		_page.pale_menu(sixteenths)
	await _page.clock.steps(2)
	_page.show_buttons(false)
	for screen: Gen4Surface in [_page.first, _page.second]:
		for number: int in FIRST_PRIORITIES.size():
			screen.set_priority(number, (FIRST_PRIORITIES if screen == _page.first else SECOND_PRIORITIES)[number])
		screen.layer(3).load_tiles(_page.files, Gen4Recorder.ARCHIVE, TILES)
		screen.layer(3).visible = false
	await _page.clock.steps(1)
	_page.swapped = false
	await _page.clock.steps(1)


func _end() -> void:
	await _page.clock.steps(2)
	_page.swapped = true
	_page.restore_menu()
	for screen: Gen4Surface in [_page.first, _page.second]:
		screen.drop(3)
		screen.drop(2)
		for number: int in Gen4RecorderPage.PRIORITIES.size():
			screen.set_priority(number, Gen4RecorderPage.PRIORITIES[number])
			screen.layer(number).visible = number == 1
	for sixteenths: int in range(Gen4RecorderPage.WHOLE - 2, -1, -2):
		await _page.clock.steps(1)
		_page.pale_menu(sixteenths)
	await _page.clock.steps(1)


func _blend(seen: bool, screens: Array[Gen4Surface], buttons: bool) -> void: ## `ov62_022315E0`: the pages' backgrounds come, or go, by steps.
	for gone: int in range(1, SEEN + 1):
		await _page.clock.steps(1)
		var own: int = gone if seen else SEEN - gone
		for screen: Gen4Surface in screens:
			screen.layer(3).mix(own, UNDER.x - own * UNDER.y)
		if buttons:
			_page.shade(Gen4RecorderPage.Part.SECOND_SPRITES, Gen4RecorderPage.BUTTONS_LIT, (SEEN - own) * 2, _page.light)
	await _page.clock.steps(1)


# --- What is on the pages -------------------------------------------------------------------------------------------

func _show() -> void: ## All of a battle, the teams first.
	_in_profile = false
	_fill_side()
	for screen: Gen4Surface in [_page.first, _page.second]:
		screen.layer(3).mix(0, UNDER.x)
		screen.layer(3).visible = true
		screen.layer(2).visible = false
	await _blend(true, [_page.first, _page.second], true)
	_sides.reveal()
	_label()
	for screen: Gen4Surface in [_page.first, _page.second]:
		screen.layer(2).visible = true
	await _page.clock.steps(1)


func _fill_side() -> void:
	_sides.clear()
	var video: Dictionary = _page.recorder.video(_slot)
	_page.first.layer(3).load_map(_page.files, Gen4Recorder.ARCHIVE, _sides.profile(video) if _in_profile else _sides.teams(video))


func _turn() -> void: ## `ov62_0223618C`
	_sides.clear()
	_page.first.layer(2).visible = false
	await _blend(false, [_page.first], false)
	await _page.clock.steps(LOADING + 1)
	_in_profile = not _in_profile
	_fill_side()
	await _blend(true, [_page.first], false)
	_sides.reveal()
	_page.first.layer(2).visible = true
	await _page.clock.steps(1)
	_label()


func _label() -> void:
	_drop_windows()
	_write(LABEL, Said.PROFILE + int(_in_profile))


func _write(area: Rect2i, entry: int) -> void:
	var out: Gen4Window = _page.second.window(2, area, Gen4RecorderPage.PAPER_ROW)
	out.colours(Gen4RecorderSides.INKS.x, Gen4RecorderSides.INKS.y, 0)
	out.write_centred(Gen4Font.of(_page.data), _page.text(entry))
	_windows.append(out)


func _drop_windows() -> void:
	for window: Gen4Window in _windows:
		_page.discard(window)
	_windows.clear()


func _play() -> void: ## `ov62_022366D4`. The console's own recordings are of another machine's inputs, and are not played.
	var recording: Gen4BattleRecording = Gen4BattleRecording.unpacked(String(_page.recorder.video(_slot).get(Gen4Recorder.BATTLE, "")))
	if recording == null:
		await _refuse()
		return
	_page.fade(0, Gen4Page.DARK)
	await _page.clock.until(func() -> bool: return not _page.fading())
	_song(recording)
	var seen: Array[bool] = [false]
	_page.open(Gen4RecordedBattlePage.new(_page.data, _page.state, recording), func(_result: Dictionary) -> void: seen[0] = true)
	await _page.clock.until(func() -> bool: return seen[0])
	_page.field_song()
	_in_profile = false
	_fill_side()
	_sides.reveal()
	_label()
	_page.fade(Gen4Page.DARK, 0)
	await _page.clock.until(func() -> bool: return not _page.fading())


func _refuse() -> void:
	_page.sound(Gen4RecorderPage.REFUSE)
	_page.say(_page.first, _page.text(Gen4RecorderPage.NOTHING))
	await _page.clock.until(func() -> bool: return _page.pad.touched)
	_sides.clear() # Their words are on the message's background, which goes with it.
	_page.unsay(_page.first)
	_page.first.set_priority(2, FIRST_PRIORITIES[2])
	_page.first.layer(2).visible = true
	_fill_side()
	_sides.reveal()


func _song(recording: Gen4BattleRecording) -> void:
	var brain: bool = int(((recording.setup.get("trainers", {}) as Dictionary).get(1, {}) as Dictionary).get("class", 0)) in BRAINS
	_page.song_volume(Gen4Audio.VOLUME_MAX)
	_page.sounds.append({"kind": "scene", "scene": Gen4AudioEngine.Scene.BATTLE, "id": Gen4FieldChallenge.frontier_song(_page.files, Gen4Layout.family(_page.data.id), brain)})
