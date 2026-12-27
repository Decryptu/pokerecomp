class_name Gen4BagFlow
extends Gen4Page

## What both regions' bags do alike, whatever they look like: their texts, saying something and asking
## about it, using an item, the way to the party and back, throwing away and selling.

enum Entry { SELECTED = 42, MOVE_WHERE = 45, CANNOT_HOLD, THREW_AWAY = 53, THROW_AWAY, BOOTED_TM = 58, BOOTED_HM, CONTAINED, CANNOT_BUY = 74, SELL_HOW_MANY, CAN_PAY, TURNED_OVER } ## Of Sinnoh's texts, see [method line].
const FIRST_LATER: Array[int] = [20, 74] ## HeartGold has a line more before each of these.
const VERBS: Dictionary = { ## An action to its text, Sinnoh's and HeartGold's.
	&"use": [0, 0], &"trash": [1, 1], &"register": [2, 2], &"give": [3, 3], &"tag": [4, 4], &"confirm": [5, 5], &"walk": [6, 6], &"cancel": [8, 8], &"check": [16, 16], &"deselect": [18, 18],
	&"plant": [95, 98], &"open": [96, 99], &"move": [-1, 75], &"sell": [-1, 86], &"stop": [-1, 128],
}
const LOGGED_IN: int = 3 ## The texts' own `{WAIT n}` calls (`BagUITextPrinterCallback`).
const WAITS: Dictionary = {1: &"effect", 2: &"fanfare", 4: &"effect"}
const AMOUNT: StringName = &"SEQ_SE_DP_BAG_004"
const SOLD: StringName = &"SEQ_SE_DP_REGI"
const REPEAT: int = 3
const DOWNWARD: int = 3 ## `FADE_TYPE_DOWNWARD_IN`

var state: Gen4State
var how: Dictionary
var mode: Gen4BagRules.Mode
var texts: PackedStringArray
var pockets: Array
var pocket: int = 0 ## Index of the open one.
var item: int = 0 ## The chosen one, 0 for none.
var _heartgold: bool
var _memory: Dictionary ## `state.extra.bag`: `pocket` and the `places` of each, by type.
var _doing: Callable ## Takes the pad on every step.
var _printer: Gen4Printer
var _said := Callable()
var _count: int = 1
var _most: int = 1
var _sold: int = 0
var _slot: int = 0 ## Of the party, where the next use begins (`BagContext_SetSelectedMonSlot`).


func _init(game_data: GameData, game_state: Gen4State, request: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	how = request
	mode = how.get("mode", Gen4BagRules.Mode.FIELD)
	_slot = how.get("slot", 0)
	texts = _read_texts()
	_heartgold = Gen4BagRules.is_heartgold(data)
	_memory = state.extra.get_or_add("bag", {})


func _read_texts() -> PackedStringArray:
	return Gen4ItemUse.bag_texts(data)


func _first_later() -> Array[int]: ## Before each of these the texts have a line that Sinnoh's lack.
	return FIRST_LATER if _heartgold else [] as Array[int]


func line(entry: Entry, slots: Dictionary = {}) -> String:
	return Gen4Text.filled(texts[entry + _first_later().filter(func(first: int) -> bool: return entry >= first).size()], slots)


func verb(action: StringName) -> int: ## Its entry.
	return VERBS[action][1 if _heartgold else 0]


func contents() -> Array: ## Of the open pocket.
	return Gen4Bag.contents(state, pockets[pocket])


func _name(count: int = 1) -> String:
	return Gen4BagRules.name_of(data, item, count)


func _appear(first: Gen4Surface, second: Gen4Surface) -> void: ## `StartScreenFade` of one screen and then the other.
	wipe_in_turn(false, first, second, Vector2i(DOWNWARD, DOWNWARD))


func _disappear(then: Callable) -> void: ## `App_StartScreenFade`
	fade(0, DARK, 6, 1, then)


func _come_back() -> void: ## What is seen again after another page; the bag's program starts afresh.
	pass


func _back_to_list() -> void: ## From whatever stood over the items.
	pass


func _message_box() -> Gen4Window: ## The one everything is said in, emptied.
	return null


func _open_question() -> void: ## YES or NO, after what [method _say] printed.
	pass


func _hear_question(_pad: Gen4Pad) -> int: ## 1 for YES, 0 for NO, once either was chosen; it is gone then.
	return Gen4List.NOTHING


## The answer is `{}` when the bag was closed. Else it has the `item` and an `action`: `&"use"`, which the field does
## with [method Gen4ItemUse.use], `&"give"`, `&"tag"` (the berry's own page), or what the party page answered when
## that goes on in the field (`&"evolve"`, `&"write_mail"`, with its `slot`). After SELL it is `&"sell"`, with 0, 1
## or 2 in `sold` for nothing, one item, and more.
func _leave_with(action: StringName) -> void:
	_disappear(finish.bind({"action": action, "item": item}))


func _close_bag() -> void:
	_disappear(finish.bind({"action": &"sell", "sold": _sold} if mode == Gen4BagRules.Mode.SELL else {}))


# Messages.


func _say(text: String, then: Callable) -> void: ## [param then] takes the pad once it is all there.
	_printer = _open_printer(text)
	_said = then
	_doing = _print


func _open_printer(text: String) -> Gen4Printer:
	var out := Gen4Printer.new(_message_box(), Gen4Font.of(data, Gen4Font.MESSAGE), text)
	out.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]
	return out


func _print(pad: Gen4Pad) -> void:
	if WAITS.has(_printer.call) and playing(WAITS[_printer.call]):
		return
	_printer.step(pad)
	if _printer.call == LOGGED_IN:
		sound(&"SEQ_SE_DP_PC_LOGIN")
	if _printer.done:
		_doing = _said


func _tell(text: String, then: Callable) -> void: ## [method _say], and a press.
	_say(text, _await_press.bind(then))


func _await_press(pad: Gen4Pad, then: Callable) -> void:
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched:
		then.call()


func _ask(text: String, yes: Callable, no: Callable) -> void:
	_say(text, func(_pad: Gen4Pad) -> void:
		_open_question()
		_doing = _answer.bind(yes, no))


func _answer(pad: Gen4Pad, yes: Callable, no: Callable) -> void:
	var chosen: int = _hear_question(pad)
	if chosen != Gen4List.NOTHING:
		(yes if chosen == 1 else no).call()


# Using.


func _use() -> void: ## `ItemActionFunc_Use`
	var why: Gen4ItemUse.Refusal = Gen4BagRules.refusal(data, item, how)
	if why != Gen4ItemUse.Refusal.NONE:
		_tell(Gen4ItemUse.refusal_text(data, state, why), _back_to_list)
		return
	if pockets[pocket] == Gen4Bag.Pocket.MACHINES:
		var move: String = data.move(Gen4BagRules.machine_move(data, item))["name"]
		_tell(line(Entry.BOOTED_HM if Gen4BagRules.is_hidden_machine(item) else Entry.BOOTED_TM), _ask.bind(line(Entry.CONTAINED, {0: move}), _use_on_party, _back_to_list))
		return
	var counted: String = Gen4ItemUse.counter_text(data, state, item)
	if counted != "":
		_tell(counted, _back_to_list)
		return
	var here: Dictionary = Gen4BagRules.use_here(data, state, item)
	if not here.is_empty():
		if here.has("sound"):
			sound(here["sound"])
		_tell(here["text"], _used_here.bind(here["spent"]))
	elif Gen4BagRules.wants_party(data, item, how):
		_use_on_party()
	else:
		_leave_with(&"use")


func _used_here(spent: bool) -> void:
	if spent:
		Gen4Bag.remove(data, state, item)
	_back_to_list()


func _use_on_party() -> void:
	_open_party({"at": _slot}.merged(Gen4ItemUse.party_how(data, item)))


func _give_to_party() -> void:
	_open_party({"mode": Gen4PartyPage.Mode.GIVE, "item": item})


func _open_party(request: Dictionary) -> void:
	var whole: Dictionary = (how.get("party", {}) as Dictionary).merged(request, true)
	_disappear(func() -> void: open(_party_page(whole), _party_left.bind(request.has("at"))))


func _party_page(request: Dictionary) -> Gen4Page:
	return Gen4PartyPage.for_game(data, state, request)


func _party_left(answer: Dictionary, used: bool) -> void:
	_slot = maxi(int(answer.get("slot", 0)), 0) if used else 0
	if answer.get("action", &"") in [&"evolve", &"write_mail"]:
		finish({"item": item}.merged(answer))
	else:
		_back_to_list()
		_come_back()


# Throwing away and selling, once it is known how many.


func _confirm_trash() -> void:
	_ask(line(Entry.THROW_AWAY, {0: _name(_count), 1: str(_count)}), _trash, _back_to_list)


func _trash() -> void: ## `ResolveTrash`
	_say(line(Entry.THREW_AWAY, {0: _name(_count), 1: str(_count)}), _trashed)


func _trashed(_pad: Gen4Pad) -> void:
	Gen4Bag.remove(data, state, item, _count)
	_doing = _await_press.bind(_back_to_list)


func _offer() -> void:
	_ask(line(Entry.CAN_PAY, {0: str(Gen4BagRules.price(data, item) * _count)}), _sell, _back_to_list)


func _sell() -> void: ## `ResolveSale`
	_say(line(Entry.TURNED_OVER, {0: _name(_count), 1: str(Gen4BagRules.price(data, item) * _count)}), _handed_over)


func _sold_sound() -> StringName:
	return SOLD


func _handed_over(_pad: Gen4Pad) -> void:
	sound(_sold_sound())
	Gen4BagRules.sell(data, state, item, _count)
	_sold = mini(_sold + _count, 2)
	_doing = _await_press.bind(_back_to_list)
