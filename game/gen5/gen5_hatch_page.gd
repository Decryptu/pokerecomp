class_name Gen5HatchPage
extends Gen5StoryPage

## `egg_demo.c`: [param egg] hatches as [param born], who may then be named.

const BANK: Dictionary[StringName, int] = {Gen5Layout.FIRST: 260, Gen5Layout.SECOND: 408} ## Of the scripts' texts.
enum Text { HATCHED = 1, NICKNAME }
const DARK_FOR: int = 6
const SONG_ENDS: int = 60
const CHOICE_ROW: int = 13

var state: Gen4State
var _born: Dictionary
var _view: Gen5HatchView
var _talk: Gen5Talk
var _texts: PackedStringArray


func _init(game_data: GameData, game_state: Gen4State, egg: Dictionary, born: Dictionary) -> void:
	super(game_data)
	state = game_state
	_born = born
	_texts = data.gen4_text(GameData.GEN5_SCRIPT_TEXTS + BANK[Gen5Layout.family(data.id)])
	_view = Gen5HatchView.new(self, egg)
	_view.draw_curtain()
	_talk = Gen5Talk.new(self, state.options)
	_talk.ticks = Gen5View.FRAMES
	_talk.text_x = 0
	top.set_priority(Gen5Talk.TALK_LAYER, 0)


func step(now: Gen4Pad) -> void:
	_talk.step(now)
	_view.step()
	super(now)


func _tell() -> void:
	sounds.append({"kind": "push_music", "id": 0, "frames": 30})
	await wait(DARK_FOR)
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = 0
	await _view.open_curtain()
	music(&"SEQ_BGM_SHINKA")
	while playing(&"music"):
		await stepped
	music(&"SEQ_BGM_KOUKAN")
	await _view.shake()
	sounds.append({"kind": "push_music", "id": 0, "frames": 0})
	await _view.show_born(_born)
	sounds.append({"kind": "fanfare", "id": &"SEQ_ME_SHINKAOME"})
	await _say(Text.HATCHED)
	while playing(&"fanfare"):
		await stepped
	sounds.append({"kind": "pop_music", "out": 0, "in": 6})
	await _say(Text.NICKNAME)
	if await _wants_name():
		await _name()
	sounds.append({"kind": "fade_out_music", "frames": SONG_ENDS})
	while playing(&"music"):
		await stepped
	sounds.append({"kind": "pop_music", "out": 0, "in": SONG_ENDS})
	finish({})


func _say(entry: Text) -> void:
	_talk.tell(Gen4Text.filled(_texts[entry], {0: data.species(int(_born["species"]))["name"]}), true, Gen5Window.Edge.SYSTEM)
	while _talk.printing():
		await stepped


func _wants_name() -> bool:
	_talk.confirm(CHOICE_ROW)
	while _talk.answer == Gen5Talk.NOTHING:
		await stepped
	var wanted: bool = _talk.answer == 0
	shade(0, DARK, 0 if wanted else 2)
	await shaded()
	return wanted


func _name() -> void:
	var answers: Array[Dictionary] = []
	open(Gen5NamingPage.new(data, state, Gen5NamingPage.Kind.MON, {"mon": _born}), func(answer: Dictionary) -> void: answers.append(answer))
	while answers.is_empty():
		await stepped
	if answers[0].get("changed", false):
		_born["nickname"] = answers[0]["name"]
		Gen5Counts.add(Gen5Layout.family(data.id), state, Gen5Counts.Id.NAMED)


func close() -> void:
	_talk.close()
	super()
