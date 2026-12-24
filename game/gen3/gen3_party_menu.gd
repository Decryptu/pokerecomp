class_name Gen3PartyMenu
extends Gen3MenuScreen # `party_menu.c`'s cursor, prompts and action windows, under what [Gen3PartyScreen] does with them.

const MOST_ACTIONS: int = 9 # Rows of [method actions] the screen has room for; the rest scroll.
const LAYOUTS: Dictionary = { # Windows in cells: the one-line prompt's corner and its widths, messages, and the menus over the party.
	&"ruby": {"prompt": Vector2i(1, 17), "widths": {"wide": 22, "mon": 17, "item": 21, "mail": 21, "which": 22}, "message": Rect2i(4, 15, 22, 4), "actions": Vector2i(20, 9), "battle": Vector2i(21, 8),
		"items": Vector2i(24, 5), "mail": Vector2i(21, 8), "moves": Rect2i(20, 11, 9, 8), "stats": Rect2i(12, 1, 17, 6), "holding": Rect2i(4, 15, 22, 4)},
	&"firered": {"prompt": Vector2i(1, 17), "widths": {"wide": 21, "mon": 16, "item": 19, "mail": 16, "which": 15}, "message": Rect2i(1, 15, 28, 4), "actions": Vector2i(19, 10), "battle": Vector2i(19, 10),
		"items": Vector2i(22, 7), "mail": Vector2i(19, 10), "moves": Rect2i(18, 11, 11, 8), "stats": Rect2i(19, 1, 10, 11), "holding": Rect2i(1, 15, 20, 4)},
	&"emerald": {"prompt": Vector2i(1, 17), "widths": {"wide": 21, "mon": 16, "item": 20, "mail": 18, "which": 16}, "message": Rect2i(1, 15, 28, 4), "actions": Vector2i(19, 10), "battle": Vector2i(19, 10),
		"items": Vector2i(23, 6), "mail": Vector2i(21, 8), "moves": Rect2i(19, 11, 10, 8), "stats": Rect2i(19, 1, 10, 11), "holding": Rect2i(1, 15, 20, 4)},
}
const PROMPT_WIDTHS: Dictionary = {"what_mon": "mon", "what_item": "item", "what_mail": "mail", "restore_which": "which", "boost_which": "which"}
const BUTTON_WORDS: Array[String] = ["cancel", "confirm", "able", "not_able", "learned", "first", "second", "third", "fourth", "no_use", "have", "dont_have"]
const SLIDE_FRAMES: int = 22 # A right slot's way from column 12 past column 33.

var view: Gen3PartyView
var order: Array[int] = [] # The party index each slot shows; a battle moves its own Pokémon to the front.
var _side: int = 0 # The right slot a LEFT press came from.
var _slide_step: int = 0


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	help_for = Gen3HelpTopics.Context.PARTY
	var labels: Dictionary = {}
	for name: String in BUTTON_WORDS:
		if has_words(name):
			labels[name] = words(name)
	view = Gen3PartyView.new(data, engine, font, labels)
	show_party()


func layout(name: String) -> Variant:
	return LAYOUTS[engine][name]


func show_party() -> void:
	if order.size() != team().size():
		order.assign(range(team().size()))
	view.party = order.map(func(index: int) -> Dictionary: return team()[index])


func team() -> Array: # The player's party, or with `team` the two halves of a battle beside a partner.
	return options.get("team", events.party)


func slot_of(index: int) -> int:
	return order.find(index)


func mon_at(slot: int) -> Dictionary:
	return team()[order[slot]]


func current() -> Dictionary:
	return mon_at(view.chosen)


func draw(canvas: Gen3Canvas) -> void:
	view.draw(canvas, clock)


func prompt(name: String, values: Dictionary = {}) -> void: # `DisplayPartyMenuStdMessage`.
	close(&"message")
	var width: int = layout("widths")[PROMPT_WIDTHS.get(name, "wide")]
	var window: Gen3MenuWindow = open(&"prompt", layout("holding") if name == "holds_one" else Rect2i(layout("prompt"), Vector2i(width, 2)), &"std", &"menu")
	window.text(Vector2i(0, metrics["top"]), words(name, values))


func notice(name: String, values: Dictionary, then: Callable) -> void: # `DisplayPartyMenuMessage`.
	close(&"prompt")
	say(words(name, values), then, layout("message"), &"user")


func actions(corner: String, labels: Array, then: Callable, settings: Dictionary = {}) -> void: # A menu whose last row ends above the screen's bottom edge.
	var place: Vector2i = layout(corner)
	var shown: int = mini(labels.size(), MOST_ACTIONS)
	choose(&"menu", Rect2i(place.x, 19 - shown * 2, place.y, shown * 2), labels, func(row: int) -> void:
		close(&"menu")
		close(&"help")
		then.call(row), settings.merged({"shown": shown}))


func pick(then: Callable, on_confirm: Callable = Callable()) -> void: # `Task_HandleChooseMonInput`: [param then] gets the slot, or -1 for CANCEL and B.
	close(&"message")
	task(_run_pick.bind(then, on_confirm))


func _run_pick(then: Callable, on_confirm: Callable) -> void:
	if PokeButton.A in pressed or PokeButton.B in pressed:
		if PokeButton.A in pressed and view.chosen == Gen3PartyView.CONFIRM:
			on_confirm.call()
		else:
			then.call(view.chosen if PokeButton.A in pressed and view.chosen < Gen3Mon.PARTY_SIZE else CANCELLED)
		return
	if PokeButton.START in pressed and view.many and view.chosen != Gen3PartyView.CONFIRM:
		sound("select")
		view.chosen = Gen3PartyView.CONFIRM
		return
	var next: int = _moved_cursor()
	if next != view.chosen:
		sound("select")
		view.chosen = next


func _moved_cursor() -> int: # `UpdatePartySelectionSingleLayout` and its double twin.
	var at: int = view.chosen
	var last: int = range(view.party.size()).filter(view.has_mon).back()
	var low: int = Gen3PartyView.CONFIRM if view.many else Gen3PartyView.CANCEL
	if PokeButton.UP in repeated or events.shoulder(repeated) < 0:
		_side = 0
		if at == 0:
			return Gen3PartyView.CANCEL
		if at == low:
			return last
		return at - 1 if at > last else _beside(at, -1)
	if PokeButton.DOWN in repeated or events.shoulder(repeated) > 0:
		_side = 0
		if at == Gen3PartyView.CANCEL:
			return 0
		return low if at == last else (at + 1 if at > last else _beside(at, 1))
	if PokeButton.RIGHT in repeated:
		return _right_of(at, last)
	if PokeButton.LEFT in repeated and at <= last:
		return _left_of(at)
	return at


func _beside(at: int, step: int) -> int: # `GetNewSlotDoubleLayout`.
	at += step
	while not view.has_mon(at):
		at += step
	return at


func _right_of(at: int, last: int) -> int:
	if view.layout == &"single":
		return (_side if _side > 0 and _side <= last else 1) if at == 0 and last > 0 else at
	var first: int = at * 2 + 2
	if at > 1:
		return at
	var to: int = _side if _side in [first, first + 1] and _side <= last else first
	return to if view.has_mon(to) else at


func _left_of(at: int) -> int:
	if at < (1 if view.layout == &"single" else 2):
		return at
	_side = at
	return 0 if view.layout == &"single" else at / 2 - 1


func field_message(name: String, then: Callable) -> void: # A refused field move's line, which A or B puts away.
	prompt(name)
	press(then)


func press(then: Callable) -> void:
	task(func() -> void:
		if PokeButton.A in pressed or PokeButton.B in pressed:
			sound("select")
			then.call())


func wait(frames: int, then: Callable) -> void:
	var until: int = clock + frames
	task(func() -> void:
		if clock >= until:
			then.call())


func swap_slots(first: int, second: int, then: Callable) -> void: # `SwitchPartyMon`: both slots leave by their own side, trade places and come back.
	view.moving = true
	_slide_step = 0
	task(_run_slide.bind(first, second, 1, then))


func _run_slide(first: int, second: int, way: int, then: Callable) -> void:
	_slide_step += way
	for slot: int in [first, second]:
		view.slides[slot] = _slide_step * (-8 if view.is_main(slot) else 8)
	if way > 0 and _slide_step == SLIDE_FRAMES:
		var moved: Dictionary = mon_at(first)
		events.party[order[first]] = mon_at(second)
		events.party[order[second]] = moved
		show_party()
		task(_run_slide.bind(first, second, -1, then))
	elif way < 0 and _slide_step == 0:
		view.slides = {}
		view.moving = false
		then.call()
