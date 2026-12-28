class_name Gen4Game
extends RefCounted

## One Generation 4 game in progress: the pages that own the two screens, the one shown last, and
## the state they all share. The opening, the field and everything opened from it are pages alike.

const MOST_SECONDS: int = 999 * 3600 + 59 * 60 + 59 ## `PlayTime_Increment`'s ceiling.

var data: GameData
var state: Gen4State
var audio: Object ## A [Gen4Audio], or null where nothing is heard.
var save := Callable() ## `func(state: Gen4State) -> bool`; without one nothing can be saved.
var around := Callable() ## `func(games: Array[StringName]) -> Array[Gen4Peer]`: the consoles within reach of the wireless, with one of the games or any.
var has_save: bool = false
var ended: bool = false ## The credits have run: the save screen follows.
var left: bool = false ## The player chose HOME: the launcher follows, and nothing is saved.
var problems: Array[Dictionary] = [] ## What was asked for and this port has no answer to.
var _pages: Array = [] ## `[Gen4Page, Callable]`, the one shown last.
var _counts_time: bool = false
var _part_second: int = 0


func _init(game_data: GameData, game_state: Gen4State, speaker: Object = null) -> void:
	data = game_data
	state = game_state
	audio = speaker


func step(pad: Gen4Pad) -> void: ## One 30 Hz step, for the page on top alone.
	_count_time()
	if _pages.is_empty():
		return
	var row: Array = _pages.back()
	var shown: Gen4Page = row[0]
	pad.mode = int(state.options.get("button_mode", Gen4Pad.Mode.NORMAL))
	if audio != null:
		audio.game_options["stereo"] = int(state.options.get("sound", 0)) == 0
		audio.chatot_cry = String(state.extra.get(Gen4ChatotCry.KEY, ""))
	shown.advance(pad)
	_hear(shown)
	for over: Array in shown.opened:
		push(over[0], over[1])
	shown.opened = []
	if shown.finished:
		_pages.erase(row)
		if (row[1] as Callable).is_valid():
			(row[1] as Callable).call(shown.result)
		shown.close()


func page() -> Gen4Page: ## The one shown, or null.
	return null if _pages.is_empty() else _pages.back()[0]


func push(shown: Gen4Page, then: Callable = Callable()) -> void: ## [param then] is given the page's result, or `{}` at once for a page this port lacks.
	if shown != null:
		shown.speaker = audio
		_pages.append([shown, Gen3Game.kept(then)])
	elif then.is_valid():
		then.call({})


func peers(games: Array[StringName] = []) -> Array[Gen4Peer]:
	return around.call(games) if around.is_valid() else ([] as Array[Gen4Peer])


func enter_field() -> void: ## Where the state stands, or where a new game starts; after days away the Journal is read first.
	if Gen4Journal.new(state).overdue(Gen4Journal.today()):
		push(Gen4JournalPage.new(data, state), func(_result: Dictionary) -> void: _open_field())
	else:
		_open_field()


func _open_field() -> void:
	push(Gen4FieldPage.new(self))
	count_time()


func count_time(on: bool = true) -> void: ## `PlayTime_Start`: nothing is counted before the field first opens.
	_counts_time = on


func store() -> bool:
	if not save.is_valid() or not save.call(state):
		return false
	has_save = true
	return true


func close() -> void:
	for row: Array in _pages:
		(row[0] as Gen4Page).close()
	_pages.clear()


func _hear(shown: Gen4Page) -> void:
	for row: Dictionary in shown.take_sounds():
		if audio != null:
			audio.call(&"take", row)


func _count_time() -> void:
	if not _counts_time or state.play_seconds >= MOST_SECONDS:
		return
	_part_second += 1
	if _part_second == Gen4Page.STEPS_PER_SECOND:
		_part_second = 0
		state.play_seconds += 1
