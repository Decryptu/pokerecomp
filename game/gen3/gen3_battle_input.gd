class_name Gen3BattleInput
extends RefCounted # The player's half of `battle_controller_player.c`: one request in, one answer out, through the box's menus or a nested page.

const ACTIONS: Array[String] = ["fight", "bag", "pokemon", "run"]
const SAFARI_ACTIONS: Dictionary = {&"emerald": ["ball", "block", "go_near", "run"], &"firered": ["ball", "bait", "rock", "run"], &"ruby": ["ball", "block", "go_near", "run"]}
const LABELS: Array[String] = ["FIGHT", "BAG", "POKéMON", "RUN"]
const SAFARI_LABELS: Dictionary = {&"emerald": ["BALL", "<POKEBLOCK>", "GO NEAR", "RUN"], &"firered": ["BALL", "BAIT", "ROCK", "RUN"], &"ruby": ["BALL", "<POKEBLOCK>", "GO NEAR", "RUN"]}
const TURNS: Dictionary = {PokeButton.LEFT: [1, true], PokeButton.RIGHT: [1, false], PokeButton.UP: [2, true], PokeButton.DOWN: [2, false]} # The cursor's bit, and whether it must be set to move.
const ORDER: Array[int] = [0, 2, 3, 1] # `sTargetIdentities`.
const USER_OR_SELECTED: int = 2 # `MOVE_TARGET_*`.
const USER: int = 16
const SELF_PICKED: int = 1 | 4 | 8 | USER | 32 | 64
const CURSE: int = 174
const GHOST: int = 7
const MEDICINE: int = 1 # `battleUsage`: the item wants a Pokémon.
const ONE_MOVE_ITEMS: Array[int] = [34, 35, 138]
const BLINK: int = 8
const SELECT_SOUND: int = 5
const LESSON_MOVE: int = 32 # When the Poké Dude's cursor moves, and when he picks.
const LESSON_PICK: int = 64
const MARK_ROOM: int = 50 # Pixels of a move's name that [method mark_cells] never goes under.

var scene: Gen3BattleScene
var engine: Object
var open_screen := Callable()
var nested: Gen3Screen
var _box: Gen3BattleBox
var _request: Dictionary = {}
var _page := Callable()
var _answer: Variant = null
var _answered := Callable() # What maps [member nested]'s result.
var _action_cursor: Array[int] = [0, 0, 0, 0] # `gActionSelectionCursor`.
var _move_cursor: Array[int] = [0, 0, 0, 0]
var _swaps: Dictionary = {} # By battler: the slot each row of the move menu stands for.
var _cursor: int = 0
var _held_row: int = -1
var _target: int = 0
var _clock: int = 0


func _init(battle_scene: Gen3BattleScene, battle: Object) -> void:
	scene = battle_scene
	engine = battle
	_box = scene.box


func begin(request: Dictionary) -> void:
	_request = request
	_answer = null
	_clock = 0
	var pages: Dictionary = {"action": _open_action, "move": _open_move, "item": _open_item, "switch": _open_switch, "yes_no": _open_yes_no, "forget_move": _open_forget, "nickname": _open_nickname, "block": _open_block}
	var open: Callable = pages.get(String(request.get("kind", "")), Callable())
	if open.is_valid():
		open.call()
	else:
		_answer = {}


func demonstrate(event: Dictionary) -> void: # `PokedudeSimulateInputChooseAction` and its twin for moves, whose menu keeps the PP and type it opened with.
	_request = event
	_answer = null
	_clock = 0
	_held_row = -1
	_bounce(_battler())
	if event["menu"] == "action":
		_draw_action()
	else:
		_swaps[_battler()] = range(_moves().size())
		_cursor = _move_cursor[_battler()]
		_draw_moves()
	_page = _press_alone


func _press_alone(_pressed: Array[int]) -> void:
	var fights: bool = _request["menu"] == "move"
	var cursors: Array[int] = _move_cursor if fights else _action_cursor
	if _clock > LESSON_PICK:
		_select()
		_reply({})
	elif _clock == LESSON_MOVE + 1 and cursors[_battler()] != int(_request["cursor"]):
		_select()
		cursors[_battler()] = int(_request["cursor"])
		if fights:
			_draw_moves(_cursor)
		else:
			_draw_action()


func forget(battler: int) -> void: # `PlayerHandleSwitchInAnim`: a new Pokémon's menus open on their first cells.
	_action_cursor[battler] = 0
	_move_cursor[battler] = 0


func answer() -> Variant: # Null until the player has answered.
	return _answer


func close() -> void:
	_page = Callable()
	_answered = Callable()
	open_screen = Callable()
	nested = null


func frame(held: Array[int], pressed: Array[int]) -> void:
	if nested != null:
		nested.frame(held, pressed)
		scene.sounds.append_array(nested.take_sounds())
		if nested.finished:
			var result: Dictionary = nested.result
			nested = null
			_answered.call(result)
		return
	_clock += 1
	if _answer == null and _page.is_valid():
		_page.call(pressed)


func battler() -> int:
	return _battler()


func stage() -> String: # Which of the battle's own menus is open: `main`, `move` or none.
	if _answer != null or nested != null:
		return ""
	return "main" if _page == _action else "move" if _page in [_move, _swap] else ""


func cursor() -> int:
	return (_move_cursor if stage() == "move" else _action_cursor)[_battler()]


func shown_moves() -> Array: # The move menu's rows in the order they stand in.
	return range(_moves().size()).map(_row) if stage() == "move" else []


func mark_cells() -> Array: # The cell beside each name of [method shown_moves], in eights of a pixel.
	var out: Array = []
	for index: int in shown_moves().size():
		var at: Vector2i = _box.layout["moves"] + Gen3BattleBox.ACTION_CELLS[index] * (_box.layout["move_step"] as Vector2i)
		out.append(Vector2i((at.x + maxi(MARK_ROOM, _box.font.width(String(scene.data.move(int(_row(index)["move"]))["name"]), _box.layout["move_font"])) + 7) / 8, at.y / 8))
	return out


func _battler() -> int:
	return int(_request.get("battler", 0))


func _select() -> void:
	scene.sound(SELECT_SOUND)


func _reply(value: Dictionary) -> void:
	for battler: int in scene.mons.count():
		scene.end_bounce(battler, &"box")
		scene.end_bounce(battler, &"mon")
	_answer = value
	_box.clear_popups()
	_box.blank()


func _bounce(battler: int) -> void:
	if scene.mons.views[battler].healthbox != null and scene.mons.views[battler].present:
		scene.bounce(battler, &"box", 7, 1)
		scene.bounce(battler, &"mon", 7, 1)


static func _turned(cursor: int, pressed: Array[int], count: int) -> int: # The new cell, or -1 when no arrow moves the cursor.
	for button: int in TURNS:
		if button in pressed:
			var bit: int = TURNS[button][0]
			if (cursor & bit != 0) == bool(TURNS[button][1]) and cursor ^ bit < count:
				return cursor ^ bit
			return -1
	return -1


func _safari() -> bool:
	return scene.flags & Gen3BattleScene.SAFARI != 0


func _open_action() -> void:
	_page = _action
	_bounce(_battler())
	_draw_action()


func _draw_action() -> void:
	var prompt: String = "What will\n%s do?" % String(scene.mons.views[_battler()].mon.get("nickname", ""))
	if _safari():
		var named: String = String(scene.setup.get("player_name", ""))
		prompt = "What will %s\nthrow?" % named if scene.engine == &"firered" else "What will\n%s do?" % named
	elif scene.flags & Gen3BattleScene.WALLY_TUTORIAL != 0:
		prompt = "What will the\nold man do?" if scene.engine == &"firered" else "What will\nWALLY do?"
	_box.action_menu(prompt, SAFARI_LABELS[scene.engine] if _safari() else LABELS, _action_cursor[_battler()])


func _action(pressed: Array[int]) -> void: # `HandleInputChooseAction`.
	var battler: int = _battler()
	if PokeButton.A in pressed:
		_select()
		_reply({"action": (SAFARI_ACTIONS[scene.engine] if _safari() else ACTIONS)[_action_cursor[battler]]})
		return
	var turned: int = _turned(_action_cursor[battler], pressed, 4)
	if turned >= 0:
		_select()
		_action_cursor[battler] = turned
		_draw_action()
	elif PokeButton.B in pressed and bool(_request.get("can_cancel_partner", false)):
		_select()
		_reply({"action": "cancel_partner"})
	elif PokeButton.START in pressed:
		scene.toggle_numbers()


func _open_move() -> void:
	var battler: int = _battler()
	_page = _move
	_held_row = -1
	_bounce(battler)
	var count: int = _moves().size()
	var order: Array = _swaps.get(battler, [])
	if order.size() != count:
		_swaps[battler] = range(count)
	_move_cursor[battler] = clampi(_move_cursor[battler], 0, maxi(count - 1, 0))
	if count == 0:
		_reply({"slot": 0, "target": battler ^ 1})
	else:
		_draw_moves()


func _moves() -> Array:
	return _request.get("moves", [])


func _row(cell: int) -> Dictionary:
	return _moves()[int(_swaps[_battler()][cell])]


func _draw_moves(told: int = _move_cursor[_battler()]) -> void: # [param told] is the cell whose PP and type show.
	var names: Array = []
	for cell: int in _moves().size():
		names.append(String(scene.data.move(int(_row(cell)["move"])).get("name", "")))
	var row: Dictionary = _row(told)
	_box.move_menu(names, _move_cursor[_battler()], Vector2i(int(row["pp"]), int(row["max_pp"])), scene.data.type_name(int(row["type"])), "Switch\nwhich?" if _held_row >= 0 else "", _held_row)


func _move(pressed: Array[int]) -> void: # `HandleInputChooseMove`.
	var battler: int = _battler()
	if PokeButton.A in pressed:
		_select()
		_choose_target()
	elif PokeButton.B in pressed:
		_select()
		_reply({"cancel": true})
	elif PokeButton.SELECT in pressed and _moves().size() > 1:
		_held_row = _move_cursor[battler]
		_cursor = 0 if _held_row != 0 else 1
		_page = _swap
		_draw_swap()
	else:
		_turn_moves(pressed)


func _turn_moves(pressed: Array[int]) -> void:
	var turned: int = _turned(_move_cursor[_battler()], pressed, _moves().size())
	if turned >= 0:
		_select()
		_move_cursor[_battler()] = turned
		_draw_moves()


func _draw_swap() -> void:
	var kept: int = _move_cursor[_battler()]
	_move_cursor[_battler()] = _cursor
	_draw_moves()
	_move_cursor[_battler()] = kept


func _swap(pressed: Array[int]) -> void: # `HandleMoveSwitching`: the engine hears of it as `swaps` beside the move at last chosen.
	var battler: int = _battler()
	if PokeButton.A in pressed or PokeButton.SELECT in pressed or PokeButton.B in pressed:
		_select()
		if PokeButton.B not in pressed:
			var order: Array = _swaps[battler]
			var kept: int = order[_held_row]
			order[_held_row] = order[_cursor]
			order[_cursor] = kept
			_move_cursor[battler] = _cursor
		_held_row = -1
		_page = _move
		_draw_moves()
		return
	var turned: int = _turned(_cursor, pressed, _moves().size())
	if turned >= 0:
		_select()
		_cursor = turned
		_draw_swap()


func _choose_target() -> void:
	var battler: int = _battler()
	var row: Dictionary = _row(_move_cursor[battler])
	var target: int = int(row.get("target", 0))
	if int(row["move"]) == CURSE:
		target = 0 if GHOST in _types(battler) else USER
	var foes: Array = _standing().filter(func(other: int) -> bool: return other & 1 != battler & 1)
	_target = battler if target & (USER | USER_OR_SELECTED) != 0 else (int(foes[0]) if not foes.is_empty() else battler ^ 1)
	var picks: bool = target & SELF_PICKED == 0 and scene.is_double() and int(row["pp"]) > 0 and bool(row.get("usable", true))
	if not picks or target & USER_OR_SELECTED == 0 and _standing().size() <= 2:
		_answer_move()
		return
	_clock = 0
	_page = _aim


func _types(battler: int) -> Array:
	return (scene.mons.views[battler].mon.get("types", []) as Array).map(func(type: Variant) -> int: return int(type))


func _standing() -> Array:
	return range(scene.mons.count()).filter(func(battler: int) -> bool: return scene.mons.is_present(battler))


func _answer_move() -> void:
	var battler: int = _battler()
	var order: Array = _swaps[battler]
	var out: Dictionary = {"slot": int(order[_move_cursor[battler]]), "target": _target}
	if order != range(order.size()):
		out["swaps"] = order.duplicate()
		_swaps[battler] = range(order.size())
	_reply(out)


func _aim(pressed: Array[int]) -> void: # `HandleInputChooseTarget`.
	var shown: Gen3BattleSprite = scene.mons.sprite(_target)
	if PokeButton.A in pressed or PokeButton.B in pressed:
		_select()
		_unaim(shown)
		if PokeButton.A in pressed:
			_answer_move()
		else:
			_page = _move
			_bounce(_battler())
		return
	var way: int = int(PokeButton.RIGHT in pressed or PokeButton.DOWN in pressed) - int(PokeButton.LEFT in pressed or PokeButton.UP in pressed)
	if way != 0:
		_select()
		_unaim(shown)
		_target = _next_target(way)
		_clock = 0
		return
	scene.bounce(_target, &"box", 15, 1)
	shown.invisible = _clock / BLINK & 1 == 1


func _unaim(shown: Gen3BattleSprite) -> void: # `SpriteCB_HideAsMoveTarget`.
	shown.invisible = scene.mons.views[_target].invisible
	scene.end_bounce(_target, &"box")


func _next_target(way: int) -> int:
	var place: int = ORDER.find(_target)
	var self_too: bool = int(_row(_move_cursor[_battler()]).get("target", 0)) & USER_OR_SELECTED != 0
	for step: int in ORDER.size():
		place = posmod(place + way, ORDER.size())
		if scene.mons.is_present(ORDER[place]) and (ORDER[place] != _battler() or self_too):
			return ORDER[place]
	return _target


func _open_yes_no() -> void:
	_cursor = 0
	_page = _yes_no
	_box.ask(0)


func _yes_no(pressed: Array[int]) -> void: # `HandleBattleWindow(YESNOBOX_X_Y)`.
	if PokeButton.A in pressed or PokeButton.B in pressed:
		_select()
		var picked: bool = PokeButton.A in pressed and _cursor == 0
		_answer = {"yes": picked}
		_box.clear_popups()
	elif PokeButton.UP in pressed and _cursor == 1 or PokeButton.DOWN in pressed and _cursor == 0:
		_select()
		_cursor = 1 - _cursor
		_box.ask(_cursor)


func _open(page: StringName, options: Dictionary, answered: Callable) -> bool: # Through the host's hook; false without one.
	var opened: Variant = open_screen.call(page, options) if open_screen.is_valid() else null
	if not opened is Gen3Screen:
		return false
	_page = Callable()
	nested = opened
	_answered = answered
	return true


func show_page(page: StringName, options: Dictionary, then: Callable = func(_result: Dictionary) -> void: pass) -> void: # A page the engine asked nothing of, where the host has one.
	_open(page, options, then)


func _list(title: String, rows: Array, cancel: bool, answered: Callable) -> void:
	_page = Callable()
	nested = Gen3BattleList.new(scene.data, {"title": title, "rows": rows, "cancel": cancel})
	_answered = answered


func _party() -> Array:
	var own: Array = scene.setup.get("player", [])
	return Gen3Battle.halves(own, scene.setup["partner"]["party"]) if _beside_partner() else own


func _beside_partner() -> bool:
	return not (scene.setup.get("partner", {}) as Dictionary).is_empty()


func _active() -> Array:
	var out: Array = []
	for battler: int in [0, 2]:
		if battler < scene.mons.count() and scene.mons.views[battler].present:
			out.append(int(scene.mons.views[battler].mon.get("party_index", battler >> 1)))
	return out


func _party_options(more: Dictionary) -> Dictionary:
	var out: Dictionary = {"mode": "battle", "battler": _battler()}
	out.merge(_line_up())
	out.merge(more, true)
	return out


func _line_up() -> Dictionary: # Who the party page puts first: also those that have fainted, which `active` leaves out.
	var second: int = Gen3Battle.PARTNER_START if _beside_partner() else 1
	var front: Array = [int(scene.mons.views[0].mon.get("party_index", 0))]
	if scene.is_double():
		front.append(int(scene.mons.views[2].mon.get("party_index", second)))
	var out: Dictionary = {"active": _active(), "double": scene.is_double(), "front": front}
	if _beside_partner():
		out["team"] = _party()
	return out


func _party_rows(usable: Callable) -> Array:
	var out: Array = []
	for index: int in _party().size():
		var mon: Dictionary = _party()[index]
		if mon.is_empty():
			out.append({"text": "-", "usable": false})
			continue
		var named: String = String(mon.get("nickname", ""))
		out.append({"text": named if not named.is_empty() else String(scene.data.species(int(mon["species"])).get("name", "")), "note": "Lv%d %d/%d" % [int(mon["level"]), int(mon["hp"]), Gen3Mon.max_hp(mon)], "usable": usable.call(index, mon)})
	return out


func _open_switch() -> void:
	var blocked: Dictionary = _request.get("blocked", {})
	var reason: String = String(_request.get("reason", "choice"))
	var must: bool = reason in ["fainted", "baton_pass"]
	if _open(&"party", _party_options({"reason": reason, "blocked": blocked}), _switched.bind(must)):
		return
	var usable: Callable = func(index: int, mon: Dictionary) -> bool: return int(mon["hp"]) > 0 and index not in _active() and not blocked.has(index) and not bool(mon.get("egg", false))
	_list("Choose a POKéMON.", _party_rows(usable), not must, func(result: Dictionary) -> void: _switched({"party": result["index"]} if result.has("index") else {}, must))


func _switched(result: Dictionary, must: bool) -> void:
	if result.has("party"):
		_reply({"party": int(result["party"])})
	elif must:
		_open_switch()
	else:
		_reply({"cancel": true})


func _open_item() -> void:
	if _open(&"bag", {"mode": "battle", "target": _line_up()}, _picked_item):
		return
	var bag: Gen3Bag = scene.setup.get("bag")
	var items: Array = []
	var rows: Array = []
	for item: int in range(1, scene.data.item_count()):
		var row: Dictionary = scene.data.item(item)
		if bag != null and int(row.get("battle_usage", 0)) != 0 and bag.has(item, 1):
			items.append(item)
			rows.append({"text": row["name"]})
	_list("BAG", rows, true, func(result: Dictionary) -> void: _picked_item({"item": items[result["index"]]} if result.has("index") else {}))


func _picked_item(result: Dictionary) -> void:
	var item: int = int(result.get("item", 0))
	if item == 0:
		_reply({"cancel": true})
	elif result.has("party") or int(scene.data.item(item).get("battle_usage", 0)) != MEDICINE:
		_reply({"item": item, "party": int(result.get("party", 0)), "slot": int(result.get("slot", 0))})
	else:
		_aim_item(item)


func _aim_item(item: int) -> void:
	var answered: Callable = func(result: Dictionary) -> void:
		if result.has("party"):
			_reply({"item": item, "party": int(result["party"]), "slot": int(result.get("slot", 0))})
		else:
			_open_item()
	if _open(&"party", _party_options({"mode": "battle_item", "item": item}), answered):
		return
	var picked: Callable = func(result: Dictionary) -> void:
		if result.has("index") and item in ONE_MOVE_ITEMS:
			_list("Restore which move?", _move_rows(int(result["index"]), 0), true, func(move: Dictionary) -> void: answered.call({"party": result["index"], "slot": move["index"]} if move.has("index") else {}))
		else:
			answered.call({"party": result["index"]} if result.has("index") else {})
	_list("Use on which POKéMON?", _party_rows(func(_index: int, mon: Dictionary) -> bool: return not bool(mon.get("egg", false))), true, picked)


func _move_rows(index: int, new_move: int) -> Array:
	var mon: Dictionary = _party()[index] if index < _party().size() else {}
	var out: Array = []
	for slot: int in 4:
		var move: int = int((mon.get("moves", []) as Array)[slot]) if slot < (mon.get("moves", []) as Array).size() else 0
		if move != 0:
			out.append({"text": scene.data.move(move).get("name", ""), "note": "PP %d" % int((mon.get("pp", [0, 0, 0, 0]) as Array)[slot])})
	if new_move != 0:
		out.append({"text": scene.data.move(new_move).get("name", ""), "note": "new", "usable": false})
	return out


func _open_forget() -> void:
	var index: int = int(_request.get("party_index", 0))
	var move: int = int(_request.get("move", 0))
	var answered: Callable = func(result: Dictionary) -> void: _reply({"slot": int(result["slot"])} if int(result.get("slot", -1)) in range(4) else {"cancel": true})
	if not _open(&"summary", {"forget_move": move, "index": index, "party": _party()}, answered):
		_list("Which move should be forgotten?", _move_rows(index, move), true, func(result: Dictionary) -> void: answered.call({"slot": result["index"]} if result.has("index") else {}))


func _open_nickname() -> void:
	var named: Callable = func(result: Dictionary) -> void: _reply({"nickname": String(result.get("name", ""))})
	if not _open(&"naming", {"kind": "pokemon", "mon": _request.get("mon", {})}, named):
		_reply({"nickname": ""})


func _open_block() -> void: # The Pokéblock case answers `name` and five `flavors`; nothing chosen is the menu again.
	var thrown: Callable = func(result: Dictionary) -> void: _reply(result if result.has("flavors") else {"cancel": true})
	if not _open(&"pokeblock_case", {"mode": "battle"}, thrown):
		_reply({"cancel": true})
