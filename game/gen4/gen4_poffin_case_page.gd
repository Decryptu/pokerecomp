class_name Gen4PoffinCasePage
extends Gen4Page

## The Poffin Case (`applications/poffin_case`), where a Poffin is thrown away or given to a Pokémon. Giving goes
## through the party, the summary and [Gen4PoffinFeedingPage], and comes back here.

enum Entry { HEADER = 0, GIVE, TRASH, BACK, SMOOTH, CLOSE = 6, DISCARD, THROWN_OUT, FLAVOR = 11, RAISES = 17, ROW = 22 }
const BANKS: Dictionary = {&"diamond": 412, &"platinum": 463}
const SHOWN: int = 6
const CLOSE: int = 0xFF
const NOBODY: int = -1
const MENU_AT := Vector2i(26, 17)
const YES_NO_AT := Vector2i(26, 13)
const CHOSEN: StringName = &"SEQ_SE_DP_SELECT"
const PRESSED: StringName = &"SEQ_SE_DP_BUTTON9"

var state: Gen4State
var view: Gen4PoffinCaseView
var talk: Gen4Talk
var flavor: int = Gen4PoffinCaseView.ALL ## The only one listed.
var _party_how: Dictionary
var _texts: PackedStringArray
var _list: Gen4List
var _menu: Gen4Menu
var _held: bool = false ## The pen is on the button of [member flavor].
var _now: Callable = _browse


func _init(game_data: GameData, game_state: Gen4State, party_how: Dictionary = {}) -> void: ## [param party_how] is what a party page has to know of the field.
	super(game_data)
	state = game_state
	_party_how = party_how
	_texts = data.gen4_text(BANKS[Gen4Layout.family(data.id)])
	view = Gen4PoffinCaseView.new(self, _texts)
	talk = Gen4Talk.new(self, state.options)
	talk.layer = 1
	talk.colours = Gen4Font.battle_colours(data)
	_open_list(Vector2i.ZERO)
	view.push(flavor, Gen4PoffinCaseView.Push.STAY)
	fade(DARK, 0)


func step(pad: Gen4Pad) -> void:
	if not fading():
		_now.call(pad)
	talk.step(pad)
	top.step_sprites()
	bottom.step_sprites()


func close() -> void:
	talk.close()
	super()


# --- The list -----------------------------------------------------------------------------------------------------

func _open_list(from: Vector2i) -> void: ## The newest first.
	var kept: Array = Gen4Poffins.of(state)
	var rows: Array = []
	for index: int in range(kept.size() - 1, -1, -1):
		var poffin: Dictionary = kept[index]
		if flavor == Gen4PoffinCaseView.ALL or int(poffin["flavors"][flavor]) > 0:
			rows.append([Gen4Text.filled(_texts[Entry.ROW], {0: Gen4Poffins.title(data, poffin["type"]), 1: "%02d" % Gen4Poffins.level(poffin)}), index])
	rows.append([_texts[Entry.CLOSE], CLOSE])
	_list = Gen4List.new(view.list, Gen4Font.of(data), rows, SHOWN, from)
	_list.pager = Gen4List.Pager.PAD
	_list.cursor = ""
	_list.text_x = 8
	_list.draw()
	_follow()


func _follow() -> void:
	view.show_row(_list.at, [_list.top > 0, _list.top < _list.rows.size() - SHOWN])
	view.show_poffin({} if _list.value() == CLOSE else Gen4Poffins.of(state)[_list.value()])


func _take_out() -> void: ## The chosen one, for good.
	Gen4Poffins.of(state).remove_at(_list.value())
	var from := Vector2i(_list.top, _list.at)
	var rows: int = _list.rows.size() - 1
	if from.x == 0 and from.y != 0 and from.y >= rows - 1:
		from.y -= 1
	elif from.x > 0 and from.x + SHOWN >= rows:
		from.x -= 1
	_open_list(from)


func _browse(pad: Gen4Pad) -> void: ## `State_SelectPoffin`: a held button is deaf to the pen.
	var spot: int = Gen4PoffinCaseView.SPOTS.find_custom(func(area: Rect2i) -> bool: return pad.touched_in(area))
	if spot < 0 and _held and not Gen4PoffinCaseView.SPOTS.any(func(area: Rect2i) -> bool: return area.has_point(pad.touch)):
		_held = false
		view.push(flavor, Gen4PoffinCaseView.Push.RELEASE)
	if pad.held.is_empty():
		if spot >= 0:
			_filter(spot)
		return
	if _held:
		return
	var chosen: int = _list.step(pad)
	if _list.moved:
		sound(CHOSEN)
		_follow()
	if chosen == Gen4List.NOTHING:
		return
	sound(CHOSEN)
	if chosen == Gen4List.CANCEL or chosen == CLOSE:
		leave()
	else:
		_open_menu()


func _filter(to: int) -> void: ## `PoffinManager_UpdatePoffinFilter`
	sound(PRESSED)
	_held = true
	if to == flavor:
		view.push(to, Gen4PoffinCaseView.Push.PRESS_AGAIN)
		return
	view.push(flavor, Gen4PoffinCaseView.Push.LEAVE)
	view.push(to, Gen4PoffinCaseView.Push.PRESS)
	flavor = to
	_open_list(Vector2i.ZERO)
	view.describe(flavor)


# --- What to do with one ------------------------------------------------------------------------------------------

func _open_menu() -> void:
	view.hold(true)
	_menu = Gen4Menu.open(top, data, 1, [[_texts[Entry.GIVE], Entry.GIVE], [_texts[Entry.TRASH], Entry.TRASH], [_texts[Entry.BACK], Entry.BACK]], MENU_AT, 5)
	_menu.text_x = 8
	_menu.draw()
	_now = _choose


func _choose(pad: Gen4Pad) -> void:
	var chosen: int = _menu.step(pad)
	if _menu.heard:
		sound(CHOSEN)
	match chosen:
		Gen4Menu.NOTHING:
			return
		Entry.GIVE:
			fade(0, DARK, 6, 1, _give)
			return
		Entry.TRASH:
			_menu.close()
			talk.say(_named(Entry.DISCARD))
			_now = _ask
		_:
			_menu.close()
			view.hold(false)
			_now = _browse


func _named(entry: Entry) -> String:
	return Gen4Text.filled(_texts[entry], {0: Gen4Poffins.title(data, Gen4Poffins.of(state)[_list.value()]["type"])})


func _ask(_pad: Gen4Pad) -> void:
	if not talk.printing():
		_menu = Gen4Menu.yes_no(top, data, 1, YES_NO_AT, 5)
		_now = _answer


func _answer(pad: Gen4Pad) -> void:
	var chosen: int = _menu.step(pad)
	if _menu.heard:
		sound(CHOSEN)
	if chosen == Gen4Menu.NOTHING:
		return
	_menu.close()
	if chosen == 1:
		talk.say(_named(Entry.THROWN_OUT))
		_now = _thrown_out
	else:
		talk.close_box()
		_open_menu()


func _thrown_out(pad: Gen4Pad) -> void:
	if talk.printing() or not (pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		return
	talk.close_box()
	_take_out()
	view.hold(false)
	_now = _browse


# --- Giving it ----------------------------------------------------------------------------------------------------

func _give() -> void:
	_menu.close()
	view.hold(false)
	_now = _browse
	open(Gen4PartyPage.for_game(data, state, _party_how.merged({"mode": Gen4PartyPage.Mode.CHOOSE_NO_EGG}, true)), _show_mon)


func _show_mon(answer: Dictionary) -> void:
	var slot: int = int(answer.get("slot", NOBODY)) if answer.get("action", &"") != &"none" else NOBODY
	if slot == NOBODY:
		fade(DARK, 0)
	else:
		open(Gen4SummaryPage.open_for(data, state, {"feed": true, "at": slot}), _feed)


func _feed(answer: Dictionary) -> void:
	if not answer.get("fed", false):
		fade(DARK, 0)
		return
	var poffin: Dictionary = Gen4Poffins.of(state)[_list.value()]
	var slot: int = answer["at"]
	open(Gen4PoffinFeedingPage.new(data, state, state.party[slot], poffin), func(_told: Dictionary) -> void:
		open(Gen4SummaryPage.open_for(data, state, {"poffin": Gen4Poffins.attributes(poffin), "at": slot}), func(_shown: Dictionary) -> void:
			_take_out()
			fade(DARK, 0)))
