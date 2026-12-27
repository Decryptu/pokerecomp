class_name Gen5EndingPage
extends Gen5StoryPage

## The single screens around the credits and after a lost battle: `the_end.c`, `gameclear_save.c` and `lose_mes.c`. White and White 2 fade to white
## at the end of the story.

enum Kind { THE_END, SAVE, DEFEAT }
const ARCHIVE: StringName = &"the_end"
const SAVE_TEXTS: Dictionary = {Gen5Layout.FIRST: 36, Gen5Layout.SECOND: 41}
const DEFEAT_TEXTS: Dictionary = {Gen5Layout.FIRST: 37, Gen5Layout.SECOND: 42}
enum Saving { BEGUN = 3, DONE, REFUSED }
const TO_CENTER: int = 2
const HOME: int = 3
const READ: int = 121 ## Frames that the last text stays.
const DEFEAT_BOX := Rect2i(2, 7, 27, 15)
const DEFEAT_X: int = 6
const FIRST_TIME: int = 2 ## Two of [Gen5Counts].
const VICTORIES: int = 71
const TEAMS: int = 15 ## That the Hall of Fame has room for.

var state: Gen5State
var kind: Kind
var keep: Callable ## Answers whether the game was saved.
var home: bool = false ## Where a defeat leads.
var _white: bool = false
var _talk: Gen5Talk


func _init(game_data: GameData, game_state: Gen5State, which: Kind) -> void:
	super(game_data)
	state = game_state
	kind = which
	_white = kind != Kind.DEFEAT and data.id in Gen5CreditsPage.WHITES
	_talk = Gen5Talk.new(self, state.options)


func _tell() -> void:
	var blank: Color = Color.WHITE if _white else Color.BLACK
	if kind == Kind.THE_END:
		top.colours.load(files, ARCHIVE, 2)
		paint(top, 1, ARCHIVE, 3, 5).repaint(Rect2i(0, 0, 32, 24), 1 if _white else 0)
	else:
		top.colours.set_colour(0, blank)
	bottom.colours.set_colour(0, blank)
	if kind == Kind.DEFEAT:
		_write_defeat()
	await _shade(false)
	match kind:
		Kind.SAVE:
			await _save()
		Kind.THE_END:
			while not (pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.hit(PokeButton.START)):
				await stepped
		Kind.DEFEAT:
			while not (pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
				await stepped
	await _shade(true)
	finish()


func _shade(out: bool) -> void:
	var dark: int = WHITE if _white else DARK
	shade(0 if out else dark, dark if out else 0, 0)
	await shaded()


func _write_defeat() -> void:
	var texts: PackedStringArray = data.gen4_text(DEFEAT_TEXTS[Gen5Layout.family(data.id)])
	var window: Gen5Window = Gen5Window.open(top, data, 0, DEFEAT_BOX, Gen5Font.Colours.WINDOW)
	window.write(Gen5Font.of(data), Gen4Text.filled(texts[HOME if home else TO_CENTER], {1: state.player_name}), DEFEAT_X)


func _save() -> void:
	var texts: PackedStringArray = data.gen4_text(SAVE_TEXTS[Gen5Layout.family(data.id)])
	sound(&"SEQ_SE_DECIDE1")
	await _say(texts[Saving.BEGUN])
	_talk.wait_mark(true)
	await stepped
	var kept: bool = keep.is_valid() and keep.call()
	_talk.wait_mark(false)
	if kept:
		sound(&"SEQ_SE_SAVE")
	await _say(Gen4Text.filled(texts[Saving.DONE if kept else Saving.REFUSED], {0: state.player_name}))
	await wait(READ)


func _say(text: String) -> void:
	_talk.tell(text, true, Gen5Window.Edge.SYSTEM)
	while _talk.printing():
		await stepped


func step(now: Gen4Pad) -> void:
	_talk.step(now)
	super(now)


## A Champion's team goes to the Hall of Fame. The team that ends Black's and White's first adventure is no Champion's yet, and is kept apart.
static func crown(state: Gen5State, family: StringName, date: Array, again: bool) -> void:
	var team: Array = state.party.filter(func(mon: Dictionary) -> bool: return not mon.egg).map(func(mon: Dictionary) -> Dictionary: return mon.duplicate(true))
	if not again:
		var time: int = state.play_seconds / 3600 * 10000 + state.play_seconds / 60 % 60 * 100 + state.play_seconds % 60
		Gen5Counts.raise(family, state, FIRST_TIME, time)
		if family == Gen5Layout.FIRST:
			state.extra["first_team"] = {"date": date.slice(0, 3), "team": team}
			return
	if Gen5Counts.of(state, VICTORIES) == 0:
		state.extra["completed"] = date.duplicate()
	Gen5Counts.add(family, state, VICTORIES)
	var hall: Array = state.extra.get_or_add("hall_of_fame", [])
	hall.append({"number": Gen5Counts.of(state, VICTORIES), "date": date.slice(0, 3), "team": team})
	if hall.size() > TEAMS:
		hall.pop_front()
