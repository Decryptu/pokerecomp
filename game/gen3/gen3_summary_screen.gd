class_name Gen3SummaryScreen
extends Gen3MenuScreen # `ShowPokemonSummaryScreen`: a Pokémon's pages, its moves' order, and which one a new move replaces.

const INFO: int = 0
const SKILLS: int = 1
const MOVES: int = 2
const LAST: int = 3 # The contest moves, or FireRed's page of one move's numbers.
const NONE: int = -1
const PAUSE: int = 10 # Frames a change of Pokémon takes to load.
const SLIDES: Dictionary = {&"ruby": 32, &"firered": 60, &"emerald": 32} # How far a page moves in a frame.
const PANEL_SPEEDS: Dictionary = {&"ruby": 2, &"firered": 10, &"emerald": 3}
const STATUS_SPEED: int = 2
const PANEL: int = 10 # The sliding panels' columns.
const WIDTHS: Dictionary = {&"ruby": 256, &"firered": 240, &"emerald": 256}

var mons: Array
var index: int = 0
var mon: Dictionary = {}
var page: int = INFO
var first_page: int = INFO
var last_page: int = LAST
var extra_pages: int = 0 # Those mods add, from [constant Gen3SummaryExtra.FIRST] on.
var choosing: bool = false
var slot: int = 0
var swapping: int = NONE # The slot the chosen move would go to.
var selecting: bool = false # The page only picks a move: `select_move` the one to delete, `forget_move` the one [member new_move] replaces.
var new_move: int = 0
var refused: bool = false # "HM moves can't be forgotten now."
var locked: bool = false
var status: int = 0
var status_columns: int = 0
var detail_columns: int = 0
var slide: Dictionary = {} # `page` moves over the one `under` it: `x` and its `step`.
var blink: int = 0
var seen: int = 0 # Frames this Pokémon has been up.
var facts: Gen3SummaryFacts
var _view: Gen3SummaryView
var _pause: int = 0
var _edits: int = 0


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	mons = options.get("party", events.party)
	new_move = int(options.get("forget_move", 0))
	selecting = new_move != 0 or String(options.get("mode", "view")) == "select_move"
	locked = bool(options.get("locked", false))
	facts = Gen3SummaryFacts.new(data, events)
	facts.borrowed = options.get("borrowed", [])
	_view = Gen3SummaryKanto.new(data, facts, font) if _kanto() else Gen3SummaryHoenn.new(data, facts, font)
	if _kanto():
		last_page = MOVES
	extra_pages = 0 if selecting else Gen3SummaryExtra.count()
	if selecting:
		first_page = LAST if _kanto() else MOVES
		last_page = LAST
		page = first_page
		choosing = true
	_show(int(options.get("index", 0)))
	status_columns = _status_target()
	detail_columns = _detail_target()
	fade_in(_pick if selecting else _browse)


func animate() -> void:
	blink += 1
	seen += 1
	status_columns = move_toward(status_columns, _status_target(), STATUS_SPEED)
	detail_columns = move_toward(detail_columns, _detail_target(), PANEL_SPEEDS[engine])


func draw(canvas: Gen3Canvas) -> void:
	_view.draw(canvas, self)


func _kanto() -> bool:
	return engine == &"firered"


func _status_target() -> int:
	return PANEL if status != 0 else 0


func _detail_target() -> int: # The moves pages' panel is away on CANCEL's row and under the HM message.
	return PANEL if choosing and not refused and shown_move() != 0 else 0


func layers() -> Array: # The pages over the background as [page, x], the lowest first.
	if slide.is_empty():
		return [[page, 0]]
	return [[int(slide["under"]), 0], [int(slide["page"]), int(slide["x"])]]


func printed() -> Array: # What the page's text depends on.
	return [index, page, choosing, shown_slot(), refused, detail_columns == PANEL, _edits]


func rows() -> int: # The fifth is CANCEL's, or the new move's.
	return Gen3Mon.MOVES + (1 if choosing else 0)


func move_at(row: int) -> int:
	if row >= Gen3Mon.MOVES:
		return new_move
	var moves: Array = mon["moves"]
	return int(moves[row]) if row < moves.size() else 0


func pp_at(row: int) -> Vector2i: # What is left and the most; a new move has all of its own.
	if row >= Gen3Mon.MOVES:
		var most: int = int(data.move(new_move)["pp"])
		return Vector2i(most, most)
	return Vector2i(int(mon["pp"][row]), Gen3Mon.slot_max_pp(data, mon, row))


func shown_slot() -> int:
	return swapping if swapping != NONE else slot


func shown_move() -> int:
	return move_at(shown_slot())


func _show(next: int) -> void:
	index = clampi(next, 0, maxi(mons.size() - 1, 0))
	mon = mons[index]
	if bool(options.get("box", false)):
		mon = mon.duplicate(true)
		mon.merge({"stats": [0, 0, 0, 0, 0, 0], "hp": 0, "status": 0}, true)
		Gen3Mon.calculate_stats(data, mon)
	status = 0 if bool(mon["egg"]) else facts.status(mon)
	seen = 0
	slot = 0
	_edits += 1
	if not bool(mon["egg"]):
		sounds.append({"kind": "cry", "species": int(mon["species"]), "mode": 0})


func _answer(chosen: int = NONE, audible: bool = true) -> void:
	if audible:
		effect("select")
	if selecting and new_move == 0:
		leave({"action": "cancel"} if chosen == NONE else {"action": "move", "index": chosen})
	else:
		leave({"index": index, "slot": chosen})


func _browse() -> void: # `Task_HandleInput`.
	if _pause > 0:
		_pause -= 1
	elif PokeButton.UP in pressed:
		_change_mon(-1)
	elif PokeButton.DOWN in pressed:
		_change_mon(1)
	elif PokeButton.LEFT in pressed or events.shoulder(pressed) < 0:
		_turn(-1)
	elif PokeButton.RIGHT in pressed or events.shoulder(pressed) > 0:
		_turn(1)
	elif PokeButton.A in pressed:
		_confirm()
	elif PokeButton.B in pressed:
		_answer()


func _change_mon(step: int) -> void: # `AdvanceMonIndex`: Eggs have no page but the first.
	var next: int = index + step
	while next >= 0 and next < mons.size():
		var row: Dictionary = mons[next]
		if not row.is_empty() and (page == INFO or not bool(row["egg"])):
			effect("select")
			_show(next)
			status_columns = 0
			_pause = PAUSE
			return
		next += step


func _turn(step: int) -> void: # `ChangePage`.
	var turned: Array = range(first_page, last_page + 1) + range(Gen3SummaryExtra.FIRST, Gen3SummaryExtra.FIRST + extra_pages)
	var at: int = turned.find(page) + step
	if bool(mon["egg"]) or at < 0 or at >= turned.size():
		return
	effect("select")
	_slide_to(turned[at])


func _slide_to(next: int) -> void: # Hoenn's pages lie on top of the ones before them; FireRed's under, but for its last.
	var forward: bool = next > page
	var over: bool = not forward if _kanto() and LAST not in [page, next] else forward
	var speed: int = SLIDES[engine]
	var width: int = WIDTHS[engine]
	slide = {"page": next if over else page, "under": page if over else next, "x": width if over else 0, "step": -speed if over else speed}
	page = next
	task(_slide.bind(_pick if choosing else _browse))


func _slide(then: Callable) -> void:
	slide["x"] = int(slide["x"]) + int(slide["step"])
	if int(slide["x"]) <= 0 or int(slide["x"]) >= int(WIDTHS[engine]):
		slide = {}
		task(then)


func _confirm() -> void:
	if page == INFO:
		_answer()
	elif page == MOVES and _kanto():
		effect("select")
		choosing = true
		_slide_to(LAST)
	elif page in [MOVES, LAST]:
		effect("select")
		slot = 0
		blink = 0
		choosing = true
		task(_pick)


func _stop_picking() -> void: # `CloseMoveSelectMode`, or back to FireRed's list.
	effect("select")
	choosing = false
	refused = false
	if _kanto():
		slot = 0 if slot == Gen3Mon.MOVES else slot
		_slide_to(MOVES)
	else:
		task(_browse)


func help_context() -> int: # `PokeSum_SetHelpContext`.
	return [Gen3HelpTopics.Context.SUMMARY_INFO, Gen3HelpTopics.Context.SUMMARY_SKILLS, Gen3HelpTopics.Context.SUMMARY_MOVES, Gen3HelpTopics.Context.SUMMARY_MOVES][mini(page, LAST)]


func _pick() -> void: # `Task_HandleInput_MoveSelect` and `Task_HandleReplaceMoveInput`.
	if PokeButton.UP in pressed or PokeButton.DOWN in pressed:
		slot = _next_slot(slot, -1 if PokeButton.UP in pressed else 1, Gen3Mon.MOVES)
	elif selecting and (PokeButton.LEFT in pressed or PokeButton.RIGHT in pressed or events.shoulder(pressed) != 0):
		refused = false
		_turn(-1 if PokeButton.LEFT in pressed or events.shoulder(pressed) < 0 else 1)
	elif refused:
		refused = not (PokeButton.A in pressed or PokeButton.B in pressed)
	elif PokeButton.A in pressed:
		_pick_move()
	elif PokeButton.B in pressed and selecting:
		_answer(NONE, not _kanto())
	elif PokeButton.B in pressed:
		_stop_picking()


func _next_slot(from: int, step: int, last: int) -> int: # `ChangeSelectedMove` passes empty slots, but for the last row.
	effect("select")
	refused = false
	blink = 0
	var next: int = from
	for tried: int in last + 1:
		next = posmod(next + step, last + 1)
		if next == Gen3Mon.MOVES or move_at(next) != 0:
			break
	return next


func _pick_move() -> void:
	if selecting:
		if new_move != 0 and slot < Gen3Mon.MOVES and move_at(slot) in Gen3SummaryFacts.HMS:
			effect("failure")
			refused = true
		else:
			_answer(slot if slot < Gen3Mon.MOVES else NONE)
	elif slot == Gen3Mon.MOVES or locked and not _kanto():
		_stop_picking()
	elif move_at(1) == 0 and not _kanto():
		effect("failure")
	else:
		effect("select")
		if not locked:
			swapping = slot
			blink = 0
			task(_swap)


func _swap() -> void: # `Task_HandleInput_MovePositionSwitch`.
	if PokeButton.UP in pressed or PokeButton.DOWN in pressed:
		swapping = _next_slot(swapping, -1 if PokeButton.UP in pressed else 1, Gen3Mon.MOVES - 1)
	elif PokeButton.A in pressed or PokeButton.B in pressed:
		effect("select")
		if PokeButton.A in pressed and swapping != slot:
			Gen3Mon.swap_moves(mon, slot, swapping)
			if bool(options.get("box", false)):
				Gen3Mon.swap_moves(mons[index], slot, swapping)
			_edits += 1
		if PokeButton.A in pressed or _kanto():
			slot = swapping
		swapping = NONE
		blink = 0
		task(_pick)
