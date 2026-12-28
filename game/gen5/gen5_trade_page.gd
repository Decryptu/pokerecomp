class_name Gen5TradePage
extends Gen5StoryPage
## [param given] leaves for [param trainer], who sends [param got]: how a trade with a character looks.

const BANK: Dictionary[StringName, int] = {Gen5Layout.FIRST: 159, Gen5Layout.SECOND: 177}
const SENDING: Dictionary[StringName, int] = {Gen5Layout.FIRST: 129, Gen5Layout.SECOND: 130}
enum Text { SENT_OVER = 48, TAKE_CARE }
enum Member { TILES, COLOURS, MAP }
enum Layer { TALK, GLOW }
const TALK := Rect2i(1, 1, 30, 4)
const INKS := Vector3i(1, 2, 15)
const STANDS_FOR: int = 44 ## Sixtieths of a second.
const TOLD_AFTER: int = 10
const TOLD_FOR: int = 191
const GLOWS: int = 4
const SONG_ENDS: int = 6
const SENT_FOR: int = 200
const FANFARE_ENDS: int = 70 ## After that.
const LAST_FOR: int = 150

var _given: Dictionary
var _got: Dictionary
var _trainer: String
var _view: Gen5TradeView
var _texts: PackedStringArray


func _init(game_data: GameData, given: Dictionary, got: Dictionary, trainer: String) -> void:
	super(game_data)
	_given = given
	_got = got
	_trainer = trainer
	_texts = data.gen4_text(BANK[Gen5Layout.family(data.id)])
	_view = Gen5TradeView.new(self, given, got)


func step(now: Gen4Pad) -> void:
	_view.step()
	super(now)


func _tell() -> void:
	sounds.append({"kind": "push_music", "id": &"SEQ_BGM_KOUKAN", "frames": SONG_ENDS})
	shade(DARK, 0, 2)
	await _view.wait(STANDS_FOR)
	_cry(_given)
	_view.turn_away()
	await _view.wait(TOLD_AFTER)
	var box: Gen5Window = _told(_texts[SENDING[Gen5Layout.family(data.id)]], _given["nickname"], _trainer)
	await _view.wait(TOLD_FOR)
	Gen4Talk.drop(box)
	_glow()
	await _view.pass_over()
	sounds.append({"kind": "push_music", "id": 0, "frames": SONG_ENDS})
	await _view.wait(SONG_ENDS)
	sounds.append({"kind": "fanfare", "id": &"SEQ_ME_POKEGET"})
	box = _told(_texts[Text.SENT_OVER], _trainer, _got["nickname"])
	await _view.wait(SENT_FOR)
	Gen4Talk.drop(box)
	_told(_texts[Text.TAKE_CARE], _trainer, _got["nickname"])
	await _view.wait(FANFARE_ENDS)
	sounds.append({"kind": "pop_music", "out": 0, "in": 24})
	await _view.wait(LAST_FOR)
	sounds.append({"kind": "pop_music", "out": 0, "in": 60})
	fade(0, DARK, SONG_ENDS / 2, 1)
	await shaded()
	finish({})


func _glow() -> void:
	bottom.colours.load(files, Gen5TradeView.ARCHIVE, Member.COLOURS, 0, Gen4Palette.ROW)
	paint(bottom, Layer.GLOW, Gen5TradeView.ARCHIVE, Member.TILES, Member.MAP, 3)


func _told(text: String, first: String, second: String) -> Gen5Window: ## All at once.
	var out: Gen5Window = Gen5Window.open(bottom, data, Layer.TALK, TALK)
	out.dress_up(data, Gen5Window.Edge.SYSTEM)
	out.colours(INKS.x, INKS.y, INKS.z)
	out.fill(INKS.z)
	out.write(Gen5Font.of(data), Gen4Text.filled(text, {0: first, 1: second}))
	return out


func _cry(mon: Dictionary) -> void:
	if not bool(mon.get("egg", false)):
		sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon.get("form", 0))})
