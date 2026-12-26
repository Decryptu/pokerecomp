class_name Gen4EndingSavePage
extends Gen4EndingPage

## The black screen between the Hall of Fame and the credits, where a Champion's game is saved
## (`FieldTask_ClearGame`, `Task_GameClear`).

const BANK: Dictionary = {&"diamond": 199, &"platinum": 213, &"heartgold": 40}
enum Entry { SAVING = 15, SAVED, FAILED = 18 }
const FADE: int = 8
const HOLD: int = 18
const HOLD_IN_JOHTO: int = 32
const QUIET: int = 127 ## Steps the music takes to die away in HeartGold, a level each.

var _talk: Gen4Talk
var _save: Callable


func _init(game_data: GameData, game_state: Gen4State, save: Callable) -> void: ## [param save] answers whether the game was saved.
	super(game_data, game_state)
	_save = save
	_talk = Gen4Talk.new(self, state.options)


func _step_scene() -> void:
	_talk.step(pad)


func _play() -> void:
	var family: StringName = Gen4Layout.family(data.id)
	var texts: PackedStringArray = data.gen4_text(BANK[family])
	fade(DARK, 0, FADE, 1, Callable(), [top])
	await lit()
	_talk.say(texts[Entry.SAVING])
	_talk.wait_mark(true)
	while _talk.printing():
		await stepped
	await stepped
	var kept: bool = _save.call()
	_talk.wait_mark(false)
	_talk.say(Gen4Text.filled(texts[Entry.SAVED if kept else Entry.FAILED], {0: state.player_name}))
	while _talk.printing():
		await stepped
	sound(&"SEQ_SE_DP_SAVE")
	await wait((HOLD_IN_JOHTO if family == &"heartgold" else HOLD) + 1)
	fade(0, DARK, FADE, 1, Callable(), [top])
	if family == &"heartgold":
		sounds.append({"kind": "fade_out_music", "frames": QUIET})
		await wait(QUIET)
		sounds.append({"kind": "stop_music"})
		await wait(HOLD_IN_JOHTO)
	await lit()
	finish()
