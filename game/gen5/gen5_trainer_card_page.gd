class_name Gen5TrainerCardPage
extends Gen4SequencePage
## The trainer card and its badge case, one after the other (`trainer_card_system.c`). It answers `{"action": &"back" | &"closed"}`.

enum Start { MENU, FRONT, BACK, BADGES }

var state: Gen4State
var _dex: Gen5Dex
var _start: Start


## [param how]: `start`, a [enum Start].
func _init(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	_dex = Gen5Dex.new(files, state)
	_start = how.get("start", Start.MENU)
	top.brightness = DARK
	bottom.brightness = DARK


func _live() -> void:
	var badges: bool = _start == Start.BADGES or _start == Start.MENU and Gen5Layout.family(data.id) == Gen5Layout.FIRST
	var to: StringName = &"badges" if badges else &"card"
	var side: Gen5CardPage.Face = Gen5CardPage.Face.BACK if _start == Start.BACK else Gen5CardPage.Face.FRONT
	while to not in [&"back", &"closed"]:
		var from: StringName = to
		to = (await visit(_page_of(to, side))).to
		if to == &"phrases":
			_greet((await visit(Gen5PhrasesPage.new(data, state, true))).get("sentence"))
			to = &"card"
		if to == &"back" and from == &"medals":
			to = &"card"
		side = Gen5CardPage.Face.FRONT
	finish({"action": to})


func _greet(phrase: Gen5Sentence) -> void:
	if phrase != null:
		phrase.keep(state, Gen5Sentence.GREETING)


func _page_of(to: StringName, side: Gen5CardPage.Face) -> Gen4Page:
	match to:
		&"card":
			return Gen5CardPage.new(data, state, _dex, side)
		&"medals":
			return Gen5MedalInfoPage.new(data, state)
	return Gen5BadgeCasePage.new(data, state) if Gen5Layout.family(data.id) == Gen5Layout.FIRST else Gen5BadgeViewPage.new(data, state)
