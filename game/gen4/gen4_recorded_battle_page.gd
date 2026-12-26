class_name Gen4RecordedBattlePage
extends Gen4BattlePage

## A battle seen again from a [Gen4BattleRecording]. Nobody is asked anything, and the bottom screen has a single
## button, which stops it (`stop_recording_task_data.c`).

enum Said { STOP = 1260, PAUSED = 1261, CORRUPTED = 1263 } ## Of `battle_strings`; a second line follows the last two.
const HELD: int = 9 ## Steps from the press to the message.
const BOX := Rect2i(2, 7, 28, 4)
const LINES: Array[Vector2i] = [Vector2i(16, 64), Vector2i(16, 80)]
const INKS := Vector3i(1, 2, 0)
const INKS_ROW: int = 4
const PAPER: int = 15

var _recording: Gen4BattleRecording
var _pressed: int = 0 ## Steps since the button was.
var _stopped: bool = false


func _init(game_data: GameData, who: Gen4State, recording: Gen4BattleRecording) -> void:
	_recording = recording
	var setup: Dictionary = recording.again(who)
	var onlooker := Gen4State.new(who.game) # So that nothing the battle does reaches the game.
	onlooker.options = setup["options"]
	onlooker.dex_seen = who.dex_seen
	super(game_data, onlooker, setup)


func step(pad: Gen4Pad) -> void:
	super(pad)
	if _asked and not _stopped:
		_step_button(pad)
	elif _stopped:
		sounds.assign(sounds.filter(func(row: Dictionary) -> bool: return row["kind"] == "silence"))


func _go_on(_pad_now: Gen4Pad) -> void:
	if _stopped:
		if not fading():
			_end()
		return
	if not battle.request.is_empty():
		if not _asked:
			panel.menu.open(&"stop", [panel.text(Said.STOP)])
			_asked = true # The panel is left alone from here on.
		if not _recording.answers_to(battle.request):
			_stop(Said.CORRUPTED)
			return
		battle.answer(_recording.next())
	_rows = battle.run()
	if _rows.is_empty() and battle.finished:
		_end()


func _step_button(pad: Gen4Pad) -> void:
	panel.menu.animate()
	if fading(): # The battle ends by itself.
		return
	if _pressed == 0:
		panel.menu.step(pad)
		_pressed = int(panel.menu.going_down())
	else:
		panel.menu.step(Gen4Pad.new())
		_pressed += 1
		if _pressed > HELD:
			_stop(Said.PAUSED)


func _stop(entry: int) -> void: ## `BattleSubscreen_ShowStopRecordingMessage`. The battle goes on unseen until its turn is over.
	_stopped = true
	var menu: Gen4BattlePanelMenu = panel.menu
	bottom.layer(Gen4BattlePanelMenu.SHADES).clear()
	bottom.layer(Gen4BattlePanelMenu.SHADES).visible = true
	var box: Gen4Window = text_window(bottom, Gen4BattlePanelMenu.SHADES, BOX)
	box.frame(data, Gen4Window.Frame.SYSTEM)
	box.fill(PAPER)
	for index: int in LINES.size():
		menu.write(menu.loose(), panel.text(entry + index), LINES[index], INKS, INKS_ROW, Gen4Font.SYSTEM, false)
	sounds.append({"kind": "silence"})
	fade(0, DARK, FADE, 2, Callable(), [top])


func _play_bag(_row: Dictionary) -> void:
	pass
