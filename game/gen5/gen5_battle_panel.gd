class_name Gen5BattlePanel
extends RefCounted

## The touch panel of a battle of Generation 5 (`btlv_input.c`, `btlv_scd.c`): asks what [Gen5Battle]
## wants to know, by the pen or by a cursor that the pad leads, and rests as a closed Poké Ball.

enum Screen { REST, COMMAND, MOVES, TARGET, ANSWERS, TURNS }
enum Text { PP = 1, PP_LEFT, NAMED }

const NOWHERE: int = Gen5PanelButtons.NOWHERE
const COMMANDS: Array[String] = ["fight", "bag", "pokemon", "run"]
const STRUGGLE: int = 165
const MAPS := { ## Members of `batt_obj`, as the sequels number them.
	"plain": 361, "shift": 362, "later": 364, "later_shift": 365, "bag_or_run": 367, "turns": 368, "moves": 372, "two": 373, "three": 374, "answers": 375, "closing": 378, "opening": 379,
}
const NO_MOVE: int = 463
const MOVE_COLOURS: Array[int] = [464, 470, 473, 471, 472, 476, 475, 477, 479, 465, 466, 468, 467, 469, 478, 474, 480] ## By type.
const TARGET_COLOURS: Array[int] = [482, 481] ## The player's side and the foes'.
const OUTLINES: Array[Array] = [ ## By how many stand on a side, who asks, and [enum Gen5PanelButtons.Reach].
	[[418, 415, 414, 411, 416, 410, 412, 413, 409, 413, 409, 410, 412, 413], [419, 415, 413, 411, 417, 410, 412, 414, 409, 414, 409, 410, 412, 414]],
	[
		[404, 398, 407, 389, 401, 386, 393, 395, 384, 395, 384, 385, 393, 395], [403, 397, 406, 388, 400, 385, 393, 394, 384, 394, 384, 385, 393, 394],
		[405, 399, 408, 390, 402, 387, 393, 396, 384, 396, 384, 385, 393, 396],
	],
]
const FAR_OUTLINES: Array[int] = [391, 403, 392] ## Of a move that goes to anyone, where three stand.
const MOVES_SEEN := Vector2i(256, 512) ## Where the buttons end up, and the frame,
const FRAME_MOVED := Vector2i(256, 192)
const FRAME_LOW := Vector2i(0, 192)
const TURNS_SEEN: Array[Vector2i] = [Vector2i(256, 512), Vector2i(256, 256), Vector2i(0, 256)]
const NAMES_AT: Array[Vector2i] = [Vector2i(64, 10), Vector2i(192, 10), Vector2i(64, 58), Vector2i(192, 58)] ## Within the window.
const TYPES_AT: Array[Vector2i] = [Vector2i(34, 65), Vector2i(162, 65), Vector2i(34, 113), Vector2i(162, 113)]
const PP_AT := Vector2i(-11, 16) ## From the name; the figures are counted from their middle.
const PP_LEFT_AT := Vector2i(26, 16)
const ANSWERS_AT: Array[int] = [16, 64]
const TARGET_NAMES: Array[Array] = [
	[Vector2i(64, 68), Vector2i(192, 20), Vector2i(192, 68), Vector2i(64, 20)],
	[Vector2i(48, 68), Vector2i(208, 20), Vector2i(128, 68), Vector2i(128, 20), Vector2i(208, 68), Vector2i(48, 20)],
]
const INKS := Vector3i(1, 2, 0)
const HALF := Vector3i(3, 4, 0)
const QUARTER := Vector3i(5, 6, 0)
const NONE_LEFT := Vector3i(7, 8, 0)
const MOVE_ROWS: int = 0x3E00 ## Of the backgrounds' colours and of the sprites', what is darkened when no move can be used.
const TYPE_ROWS: int = 0x700
const MOVES_DARK: int = 8
const STRUGGLE_AT := Vector2i(128, 80)
const STRUGGLE_SEQUENCE: int = 20
const STRUGGLE_ROW: int = 1
const STRUGGLE_INKS := Vector3i(14, 10, 0)
const STRUGGLE_WORDS := Rect2i(9, 8, 14, 4)
const ICONS_AT: Array[Array] = [[], [104, 152], [88, 128, 168], []] ## By style.
const ICON_ROW_AT: int = 112
const ICON_DARK: int = 8
const HOLES_AFTER: int = 4
const AFTER_PRESS: int = 4
const PALE: int = 2
const ALL_ROWS: int = 0xFFFF
const LEFT_OR_RIGHT: Array[Array] = [[2, 1], [0, NOWHERE], [NOWHERE, 0]] ## Who of three is in front, and who comes there by either button.
const TURN_ZOOMS: Array[Array] = [[0x247, 0x246], [0x245, NOWHERE], [NOWHERE, 0x245]]
const MOVES_ZOOM: int = 0x244
const FINGER_ROW: int = 11
const LESSON: Dictionary[Screen, Array] = { ## Where the finger comes down, and on which button.
	Screen.COMMAND: [Vector2i(128, 72), Gen5PanelButtons.FIGHT], Screen.MOVES: [Vector2i(64, 48), 0],
}
const BAG_LESSON: Array = [Vector2i(40, 152), Gen5PanelButtons.BAG]

static var by_keys: bool = false ## The cursor was used last, in this battle or in the one before.

var art: Gen5PanelArt
var _page: Gen4Page
var _data: GameData
var _view: Gen5BattleView
var _screen: Screen = Screen.REST
var _pad := Gen4Pad.new()
var _icons: Array = []
var _sprites: Array = []
var _asked: int = 0 ## The battler it is for,
var _number: Dictionary[int, int] = {} ## and which Pokémon it was the last time.
var _last: Dictionary[Vector2i, int] = {} ## The cursor's stop by battler and screen.
var _aimed: Dictionary[int, Vector2i] = {} ## The target's, with the move it was for.
var _later: bool = false
var _waits: bool = false
var _moves: Array = []
var _looks: bool = false ## The move pressed is only to be read about.
var _finger: Gen5BattleFinger ## Who chooses in the lesson,
var _shown: Array[Screen] = [] ## and on which screens it did.
var _open_screen: Gen4BattleSubScreen ## The party or the bag, in the panel's place.


func _init(page: Gen4Page) -> void: ## One that shows no battle can only ask for yes or no.
	_page = page
	_data = page.data
	var battle := page as Gen5BattlePage
	_view = battle.view if battle != null else null
	_dress()


func _dress() -> void: ## At rest.
	art = Gen5PanelArt.new(_page.bottom, _data, _view != null and (_page as Gen5BattlePage).battle.shoot != null)
	art.hold_ball(Gen5PanelArt.SMALL, Gen5PanelArt.CLOSED_AT)
	art.let_see(false, false, true)
	art.fade(Gen5PanelArt.BALL_ROWS, Gen5PanelArt.DIM, Gen5PanelArt.DIM, 0, Gen5PanelArt.DARK)


func tick(pad: Gen4Pad) -> void:
	_pad = pad
	if _open_screen != null:
		_open_screen.step(pad)
	else:
		art.tick()
		if _finger != null:
			_finger.step()


func show_how(request: Dictionary) -> void: ## `FingerDemoMain`: asks, and a finger answers.
	var keys: bool = by_keys
	by_keys = false
	if _finger == null:
		_finger = Gen5BattleFinger.new(_page, FINGER_ROW, Gen5BattleFinger.ON_PANEL)
	await ask(request)
	by_keys = keys


func ask(request: Dictionary) -> Dictionary:
	_asked = int(request.get("battler", 0))
	match String(request["kind"]):
		"action":
			return await _ask_action(request)
		"move":
			return await _ask_move(request)
		"rotation":
			return await _ask_turn(request)
		"target":
			return await _ask_target(request)
		"yes_no":
			return await _ask_yes_no(request)
		"switch":
			return await _ask_switch(request)
		"item":
			return await _ask_item(request)
		"forget_move":
			return await _ask_forget_move(request)
		"line":
			return await _ask_line(request)
	push_warning("Nothing asks for a %s." % request["kind"])
	return {}


func waiting() -> bool: ## For a button or the pen.
	return _waits and not art.fading()


func close() -> void:
	art.close()
	Parts.release(self)


# --- Questions -------------------------------------------------------------------------------------------------------

func _ask_action(request: Dictionary) -> Dictionary:
	_later = request.get("can_cancel", false)
	_forget_other(request)
	if String(request.get("text", "")) != "":
		_view.talk.show(request["text"])
	_view.boxes.sway([_position(_asked)])
	_view.watch()
	(_page as Gen5BattlePage).staging.zoom(_position(_asked))
	if request.get("dream", false):
		await _show_dream()
		return {"action": ["bag", "run"][await _choose(Gen5PanelButtons.dreamt())]}
	var shoot: Gen5Shoot = (_page as Gen5BattlePage).battle.shoot
	var pressed: int = Gen5PanelButtons.BAG
	while pressed == Gen5PanelButtons.BAG:
		await _show_command(shoot != null or bool(request.get("bag", true)))
		var buttons: Gen5PanelButtons = Gen5PanelButtons.command(_later)
		buttons.enabled[Gen5PanelButtons.BAG] = shoot != null or request.get("bag", true)
		pressed = await _choose(buttons)
		if shoot == null:
			break
		if pressed == Gen5PanelButtons.BAG:
			await _read_script(shoot)
	return {"action": "cancel" if _later and pressed == Gen5PanelButtons.RUN else COMMANDS[pressed]}


func _read_script(shoot: Gen5Shoot) -> void:
	await _cover()
	var screen := Gen5BattleScriptScreen.new(_page, (_page as Gen5BattlePage).state, by_keys)
	_open_screen = screen
	await screen.read(shoot, (_page as Gen5BattlePage).battle.clients[1].party.map(func(actor: Gen5Battler) -> Dictionary: return actor.record))
	await _uncover()


func _ask_move(request: Dictionary) -> Dictionary:
	var battle: Gen5Battle = (_page as Gen5BattlePage).battle
	var out: Dictionary = await _pick_move(request)
	while _looks:
		await _look_at(battle.places[_asked], out["slot"])
		out = await _pick_move(request)
	return out


func _look_at(slot: int, known: int) -> void: ## At the page about a move, and back.
	var order: Array = (_page as Gen5BattlePage).battle.party_order()
	await _cover()
	await _open_party(order).look(order.find(slot), known)
	await _uncover()


func _pick_move(request: Dictionary) -> Dictionary:
	_moves = request["moves"]
	var shift: bool = request.get("can_shift", false)
	if _screen != Screen.MOVES:
		if ICONS_AT[_view.arena.style].size() > 0:
			_view.watch()
			_view.play(MOVES_ZOOM)
		await _show_moves(shift)
	var more: Array[int] = []
	if shift:
		more.append(Gen5PanelButtons.TURN_LEFT)
	var buttons: Gen5PanelButtons = Gen5PanelButtons.moves(more, false, shift)
	for index: int in 4:
		buttons.enabled[index] = index < _moves.size() and int(_moves[index]["pp"]) != 0
	var pressed: int = await _choose(buttons)
	if pressed == Gen5PanelButtons.TURN_LEFT:
		return {"shift": true}
	return {"slot": pressed if pressed < Gen5PanelButtons.BACK else -1}


func _ask_turn(request: Dictionary) -> Dictionary: ## The moves of three, whoever is brought to the front.
	var trio: Array = request["mons"]
	var front: int = 0
	var from: Screen = _screen
	while true:
		var mon: Dictionary = trio[front]
		var struggle: bool = mon["able"] and mon["struggles"]
		_moves = mon["moves"]
		await _show_turn(front, mon, from)
		from = Screen.TURNS
		var more: Array[int] = []
		for index: int in 2:
			if LEFT_OR_RIGHT[front][index] != NOWHERE and LEFT_OR_RIGHT[front][index] < trio.size():
				more.append(Gen5PanelButtons.TURN_LEFT + index)
		var buttons: Gen5PanelButtons = Gen5PanelButtons.moves(more, struggle)
		for index: int in 4:
			buttons.enabled[index] = struggle or mon["able"] and index < _moves.size() and int(_moves[index]["pp"]) != 0
		var pressed: int = await _choose(buttons)
		if _looks:
			await _look_at(mon["slot"], pressed)
			from = _screen
			continue
		if pressed <= Gen5PanelButtons.BACK:
			return {"turned": mon["turned"], "slot": -1 if pressed == Gen5PanelButtons.BACK else 0 if struggle else pressed}
		_page.sound(&"SEQ_SE_ROTATION_S")
		_view.watch()
		_view.play(TURN_ZOOMS[front][pressed - Gen5PanelButtons.TURN_LEFT])
		front = LEFT_OR_RIGHT[front][pressed - Gen5PanelButtons.TURN_LEFT]
		_last[Vector2i(_asked, Screen.TURNS)] = 0
	return {}


func _ask_target(request: Dictionary) -> Dictionary:
	var count: int = _view.arena.style + 1
	var one: bool = not (request["choices"] as Array).is_empty()
	var reach: int = request["range"]
	var among: Array[int] = []
	for battler: int in Gen5PanelButtons.in_order(count):
		if battler in request["choices"] if one else battler in Gen5PanelButtons.reached(count, _asked, reach):
			among.append(battler)
	var far: bool = one and count == 3 and among.any(func(battler: int) -> bool: return battler & 1 != 0 and absi(2 - battler / 2 - _asked / 2) > 1)
	_show_targets(count, among, FAR_OUTLINES[_asked / 2] if far else OUTLINES[count - 2][_asked / 2][reach])
	var pressed: int = await _choose(Gen5PanelButtons.targets(count, among, one))
	return {"target": pressed if pressed < count * 2 else -1}


func _ask_yes_no(request: Dictionary) -> Dictionary:
	if String(request.get("text", "")) != "":
		await (_page as Gen5BattlePage).tell(request["text"], 0)
	await _show_answers(request["choices"])
	var pressed: int = await _choose(Gen5PanelButtons.answers(request.get("can_cancel", true)))
	await rest()
	return {"yes": pressed == 0}


func _cover() -> void: ## The panel darkens and leaves the screen.
	_waits = false
	var from: int = Gen5PanelArt.DIM if _screen == Screen.REST else 0
	for sprites: bool in [false, true]:
		art.fade(ALL_ROWS, from, Gen5Fade.WHOLE, 1, Vector3i.ZERO, sprites)
	await art.still()
	_clear()
	art.drop(_icons)
	_icons.clear()
	_finger = null
	art.close()


func _uncover() -> void: ## It is back at rest.
	by_keys = _open_screen.cursor.shown
	_open_screen = null
	_screen = Screen.REST
	_dress()
	for level: int in range(Gen4Page.DARK, 1):
		_page.bottom.brightness = level
		await art.stepped


func _open_party(order: Array) -> Gen5BattlePartyScreen:
	var out := Gen5BattlePartyScreen.new(_page, (_page as Gen5BattlePage).state, _asked, order, by_keys)
	_open_screen = out
	return out


func _ask_switch(request: Dictionary) -> Dictionary:
	await _cover()
	var chosen: int = await _open_party(request["order"]).pick(request)
	await _uncover()
	return {"party": chosen if chosen != Gen5BattlePartyScreen.NONE else -1}


func _ask_item(request: Dictionary) -> Dictionary: ## Leaving the party leaves the bag as well.
	await _cover()
	var bag := Gen5BattleBagScreen.new(_page, (_page as Gen5BattlePage).state, request, by_keys)
	_open_screen = bag
	var item: int = await bag.pick()
	var aim := Vector2i((_page as Gen5BattlePage).battle.places[_asked], 0)
	if item != 0 and bag.aims(item):
		by_keys = bag.cursor.shown
		aim = await _open_party(request["order"]).use(item)
	if aim == Gen5BattlePartyScreen.CANCELLED:
		item = 0
	elif item != 0:
		bag.used(item)
	await _uncover()
	return {"item": item, "party": aim.x, "slot": aim.y}


func _ask_forget_move(request: Dictionary) -> Dictionary:
	await _cover()
	var slot: int = await _open_party((_page as Gen5BattlePage).battle.party_order()).forget(request["slot"], request["move"])
	await _uncover()
	return {"slot": slot}


func _ask_line(request: Dictionary) -> Dictionary: ## The player's in a scene of a shoot.
	await _cover()
	var screen := Gen5BattleLineScreen.new(_page, (_page as Gen5BattlePage).state, by_keys)
	_open_screen = screen
	var chosen: int = await screen.pick(request["choices"])
	await _uncover()
	return {"choice": chosen}


func _position(battler: int) -> int:
	return (_page as Gen5BattlePage).place(battler)


func _forget_other(request: Dictionary) -> void: ## `ForgetCursorOnPokemonChange`
	var number: int = request.get("number", request.get("slot", 0))
	if _number.get(_asked, -1) != number:
		_number[_asked] = number
		for screen: int in Screen.size():
			_last.erase(Vector2i(_asked, screen))
		_aimed.erase(_asked)


# --- Screens ---------------------------------------------------------------------------------------------------------

func _clear() -> void: ## `ClearScreen`
	art.words.fill(0)
	art.drop(_sprites)
	art.drop_badge()
	_sprites.clear()
	art.fade(MOVE_ROWS, 0, 0)
	art.fade(TYPE_ROWS, 0, 0, 0, Vector3i.ZERO, true)


func stays(request: Dictionary) -> bool: ## A move that cannot be used is asked for again on the same screen.
	return request.get("kind", "") == "move" and _screen == Screen.MOVES or request.get("kind", "") == "rotation" and _screen == Screen.TURNS


func _command_map() -> int:
	var side: bool = _view.arena.style == Gen5Arena.Style.TRIPLE and _asked != 2
	return MAPS[("later_shift" if side else "later") if _later else "shift" if side else "plain"]


func _open(buttons: int, frame: int) -> void: ## The ball comes near, with a frame that is not seen yet.
	art.show_map(Gen5PanelArt.BUTTONS, buttons)
	art.show_map(Gen5PanelArt.FRAME, frame)
	art.scroll(Gen5PanelArt.FRAME, Vector2i.ZERO)
	_page.sound(&"SEQ_SE_OPEN2")
	art.open_ball(true)
	art.light(true)


func _show_command(bag: bool) -> void:
	_clear()
	_show_icons()
	art.show_badge(_weather())
	if _screen in [Screen.MOVES, Screen.TURNS]:
		art.show_map(Gen5PanelArt.BUTTONS, _command_map())
		art.show_map(Gen5PanelArt.FRAME, MAPS["moves"])
		_light_bag(bag)
		art.scroll(Gen5PanelArt.FRAME, FRAME_LOW)
		await art.wait(1)
		art.pierce(false)
		await art.wait(HOLES_AFTER)
		art.raise(Vector2i(0, MOVES_SEEN.y))
		art.slide(Gen5PanelArt.Slide.COMMAND)
	else:
		_show_balls()
		_open(_command_map(), MAPS["moves"])
		_light_bag(bag)
		art.let_see(true, false, true)
		art.raise(Vector2i(0, MOVES_SEEN.y))
	await art.still()
	art.let_see(true, true, false)
	_see_icons(true)
	_screen = Screen.COMMAND


func _show_dream() -> void:
	_clear()
	_open(MAPS["bag_or_run"], MAPS["answers"])
	_light_bag(true)
	art.let_see(true, false, true)
	art.raise(Vector2i(0, MOVES_SEEN.y))
	await art.still()
	art.let_see(true, true, false)
	_screen = Screen.COMMAND


func _show_moves(shift: bool) -> void:
	_clear()
	_write_moves()
	if _screen == Screen.TARGET:
		art.show_map(Gen5PanelArt.BUTTONS, MAPS["shift" if shift else "plain"])
		art.scroll(Gen5PanelArt.FRAME, FRAME_LOW)
		await art.wait(1)
		art.show_map(Gen5PanelArt.FRAME, MAPS["moves"])
	else:
		await _to_moves(MAPS["shift" if shift else "plain"], MOVES_SEEN)
	_reveal(Screen.MOVES)


func _reveal(screen: Screen) -> void: ## What was written while the holes grew.
	art.scroll(Gen5PanelArt.FRAME, FRAME_MOVED)
	art.words.visible = true
	for sprite: CanvasItem in _sprites:
		sprite.visible = true
	_screen = screen


func _to_moves(map: int, seen: Vector2i) -> void:
	art.words.visible = false
	for sprite: CanvasItem in _sprites:
		sprite.visible = false
	if _screen == Screen.REST:
		_show_balls()
		_open(MAPS["plain"], MAPS["opening"])
		art.let_see(false, false, true)
		await art.still()
	art.show_map(Gen5PanelArt.BUTTONS, map)
	_see_icons(false)
	_light_bag(true)
	art.let_see(true, true, false)
	art.raise(seen)
	art.slide(Gen5PanelArt.Slide.MOVES)
	await art.wait(HOLES_AFTER)
	art.pierce(true)
	await art.still()


func _show_turn(front: int, mon: Dictionary, from: Screen) -> void:
	_clear()
	_write_moves()
	if mon["able"] and mon["struggles"]:
		_write_struggle()
	if not mon["able"] or mon["struggles"]:
		art.fade(MOVE_ROWS, MOVES_DARK, MOVES_DARK)
		art.fade(TYPE_ROWS, MOVES_DARK, MOVES_DARK, 0, Vector3i.ZERO, true)
	if from == Screen.TURNS:
		art.raise(TURNS_SEEN[front])
		await art.still()
	else:
		await _to_moves(MAPS["turns"], TURNS_SEEN[front])
	_reveal(Screen.TURNS)


func _show_targets(count: int, among: Array[int], outline: int) -> void: ## All at once.
	_clear()
	for index: int in count * 2:
		art.load_row(Gen5PanelButtons.FIRST_ROW + index, TARGET_COLOURS[1 if index < count else 0])
	for battler: int in among:
		var box: Gen5BattleBox = _view.boxes.of(_position(battler))
		if box != null and box.shown and int(box.panel["hp"]) > 0:
			var text: String = Gen4Text.filled(_text(Text.NAMED + clampi(int(box.panel["gender"]), 0, 2)), {0: box.panel["name"]})
			art.write(art.words, text, TARGET_NAMES[count - 2][battler], INKS)
	art.show_map(Gen5PanelArt.BUTTONS, MAPS["plain"])
	art.outline(outline)
	art.show_map(Gen5PanelArt.FRAME, MAPS["two" if count == 2 else "three"])
	_screen = Screen.TARGET


func _show_answers(texts: Array) -> void:
	_clear()
	for index: int in texts.size():
		art.write(art.words, texts[index], Vector2i(Gen4Surface.SIZE.x / 2, ANSWERS_AT[index]), INKS)
	art.words.visible = false
	_open(MAPS["plain"], MAPS["answers"])
	art.let_see(false, false, true)
	await art.still()
	_light_bag(true)
	art.slide(Gen5PanelArt.Slide.MOVES)
	art.let_see(false, true, false)
	await art.still()
	_reveal(Screen.ANSWERS)


func rest() -> void: ## The ball closes, once nothing more is asked.
	if _view != null:
		_view.boxes.sway([])
		_view.stop_idle()
	if _screen == Screen.REST: # The bag and the party leave it so.
		return
	var from: Screen = _screen
	_screen = Screen.REST
	_clear()
	art.drop(_icons)
	_icons.clear()
	art.drop_balls()
	if from not in [Screen.COMMAND, Screen.ANSWERS]:
		await _close_moves(from)
	art.open_ball(false)
	art.light(false)
	await art.wait(1)
	art.let_see(false, false, true)
	await art.still()


func _close_moves(from: Screen) -> void:
	art.show_map(Gen5PanelArt.BUTTONS, MAPS["plain"])
	art.show_map(Gen5PanelArt.FRAME, MAPS["closing"])
	art.scroll(Gen5PanelArt.FRAME, FRAME_LOW)
	await art.wait(1)
	if from != Screen.TARGET:
		art.pierce(false)
	await art.wait(HOLES_AFTER)
	art.slide(Gen5PanelArt.Slide.COMMAND)
	await art.still()


# --- What is on them -------------------------------------------------------------------------------------------------

func _text(entry: int) -> String:
	return _data.gen4_names(&"battle_input")[entry]


func _weather() -> int:
	return int((_page as Gen5BattlePage).battle.weather)


func _light_bag(on: bool) -> void:
	art.shade_row(Gen5PanelArt.BAG_ROW, 0 if on else MOVES_DARK)


func _show_balls() -> void:
	art.drop_balls()
	var battle: Gen5Battle = (_page as Gen5BattlePage).battle
	for side: int in 1 if _view.wild else 2:
		var clients: Array = [side, side + 2].filter(func(client: int) -> bool: return battle.clients[client] != null)
		var balls: Array = []
		for client: int in clients:
			balls.append_array(battle.balls(client).slice(0, Gen5PanelArt.BALLS / clients.size()))
		art.show_balls(side, balls)


func _show_icons() -> void: ## Who stands on the player's side, all but the one that is asked for in the shade.
	art.drop(_icons)
	_icons.clear()
	for index: int in ICONS_AT[_view.arena.style].size():
		var facts: Dictionary = _view.facts[_position(index * 2)]
		if _view.standing(_position(index * 2)) == null or facts.is_empty():
			continue
		var species: int = facts["species"]
		var form: int = facts.get("form", 0)
		var gender: int = facts.get("gender", 0)
		var at := Vector2i(ICONS_AT[_view.arena.style][index], ICON_ROW_AT)
		var icon: Gen4Sprite = _page.bottom.sprite(Gen5Pics.icon(_data, species, gender, form), 1 if index * 2 == _asked else 0, at, 0, 1)
		var colours := Gen4Palette.new()
		colours.put(Gen5Pics.icon_colours(_data))
		if index * 2 != _asked:
			colours.dim(0, Gen4Palette.ROW * 3, ICON_DARK, colours.bytes.duplicate())
		icon.palette = colours
		icon.row = Gen5Pics.icon_row(_data, species, gender, form)
		icon.speed = 1.0
		icon.visible = false
		_icons.append(icon)


func _see_icons(on: bool) -> void:
	for icon: Gen4Sprite in _icons:
		icon.visible = on


func _write_moves() -> void:
	for index: int in NAMES_AT.size():
		if index >= _moves.size():
			art.load_row(Gen5PanelButtons.FIRST_ROW + 2 + index, NO_MOVE)
			continue
		var move: Dictionary = _moves[index]
		art.load_row(Gen5PanelButtons.FIRST_ROW + 2 + index, MOVE_COLOURS[int(move["type"])])
		art.write(art.words, _data.gen4_names(&"move_names")[int(move["move"])], NAMES_AT[index], INKS)
		var inks: Vector3i = _inks_of(move["pp"], move["max_pp"])
		art.words.colours(inks.x, inks.y, inks.z)
		art.words.write(Gen5Font.of(_data), _text(Text.PP), NAMES_AT[index].x + PP_AT.x, NAMES_AT[index].y + PP_AT.y)
		art.write(art.words, Gen4Text.filled(_text(Text.PP_LEFT), {0: "%2d" % move["pp"], 1: "%2d" % move["max_pp"]}), NAMES_AT[index] + PP_LEFT_AT, inks)
		var icon: Gen4Sprite = _page.bottom.sprite(Gen5Common.cells(_data, Gen5Common.Icons.TYPE, move["type"]), 0, TYPES_AT[index])
		icon.row = Gen5PanelArt.TYPE_ROW + Gen5Common.TYPE_ROWS[int(move["type"])]
		_sprites.append(icon)


static func _inks_of(pp: int, most: int) -> Vector3i: ## `GetPPColor`
	if pp == 0:
		return NONE_LEFT
	if pp == most:
		return INKS
	if most <= 2:
		return QUARTER
	if most <= 7:
		return [QUARTER, HALF, INKS][mini(pp, 3) - 1]
	return QUARTER if pp <= most / 4 else HALF if pp <= most / 2 else INKS


func _write_struggle() -> void:
	_sprites.append(_page.bottom.sprite(art.cells, STRUGGLE_SEQUENCE, STRUGGLE_AT))
	var window: Gen4Window = _page.bottom.window(Gen5PanelArt.WORDS, STRUGGLE_WORDS)
	window.palette = _page.bottom.sprite_colours
	window.row = STRUGGLE_ROW
	window.z_index = Gen4Surface.PLANE
	art.write(window, _data.gen4_names(&"move_names")[STRUGGLE], Vector2i(STRUGGLE_WORDS.size.x * 4, 8), STRUGGLE_INKS)
	_sprites.append(window)


# --- The pen and the cursor ------------------------------------------------------------------------------------------

func _choose(buttons: Gen5PanelButtons) -> int:
	if _finger != null:
		return await _pointed_at()
	var at: int = _remembered(buttons)
	var before: int = NOWHERE
	_light_corners(buttons, at)
	_waits = true
	while true:
		await art.stepped
		if art.fading():
			continue
		if _pad.hit(PokeButton.START) and _screen in [Screen.COMMAND, Screen.MOVES, Screen.TARGET, Screen.TURNS]:
			_view.boxes.turn_over()
		var pressed: int = NOWHERE
		for index: int in buttons.areas.size():
			if pressed == NOWHERE and _pad.touched_in(buttons.areas[index]):
				pressed = index
		if pressed != NOWHERE:
			by_keys = false
			at = 0
			before = NOWHERE
			_light_corners(buttons, at)
			if _can_look(pressed):
				return await _press(buttons, pressed)
			if not buttons.enabled[pressed]:
				if _screen in [Screen.MOVES, Screen.TURNS] and pressed < _moves.size():
					_page.sound(&"SEQ_SE_BEEP")
				continue
			return await _press(buttons, pressed)
		var hit: int = _button_hit()
		if hit < 0 or hit == PokeButton.B and buttons.back == NOWHERE:
			continue
		if not by_keys:
			by_keys = true
			at = _remembered(buttons)
			_page.sound(&"SEQ_SE_SELECT1")
		elif hit == PokeButton.A:
			if buttons.enabled[buttons.stops[at].button] or _can_look(buttons.stops[at].button):
				return await _press(buttons, buttons.stops[at].button)
		elif hit == PokeButton.B:
			return await _press(buttons, buttons.back)
		else:
			var to: int = _led(buttons, at, before, hit)
			if to != NOWHERE:
				_page.sound(&"SEQ_SE_SELECT1")
				before = at
				at = to
		_light_corners(buttons, at)
	return NOWHERE


func _can_look(button: int) -> bool: ## With L held, at a move of one that knows its own.
	return _pad.down(PokeButton.L) and _screen in [Screen.MOVES, Screen.TURNS] and button < _moves.size() \
			and int(_moves[button]["move"]) != STRUGGLE and not _view.facts[_position(_asked)].get("transformed", false)


func _button_hit() -> int:
	for button: int in [PokeButton.A, PokeButton.B, PokeButton.X, PokeButton.Y, PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]:
		if _pad.hit(button):
			return button
	return -1


static func _led(buttons: Gen5PanelButtons, at: int, before: int, hit: int) -> int:
	var way: int = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT].find(hit)
	var to: int = buttons.stops[at].ways[way] if way >= 0 else NOWHERE
	if to == NOWHERE:
		return NOWHERE
	if to == Gen5PanelButtons.LAST_TURN:
		return before if before > Gen5PanelButtons.BACK else Gen5PanelButtons.TURN_LEFT
	if to < 0:
		return before if before != NOWHERE and before != -to else -to
	return to


func _pointed_at() -> int: ## The panel does not go down under it.
	while art.fading() or _finger.busy():
		await art.stepped
	var press: Array = LESSON[_screen] if not _shown.has(_screen) else BAG_LESSON
	_shown.append(_screen)
	_finger.show(press[0])
	while not _finger.pressed:
		await art.stepped
	_page.sound(&"SEQ_SE_DECIDE2")
	return press[1]


func _press(buttons: Gen5PanelButtons, button: int) -> int:
	_waits = false
	_looks = _can_look(button)
	var leaves: bool = button == buttons.leaves
	_page.sound(&"SEQ_SE_CANCEL2" if leaves or _screen == Screen.ANSWERS and button == buttons.back else &"SEQ_SE_DECIDE2")
	if not leaves and button <= Gen5PanelButtons.BACK:
		_remember(buttons, button)
	elif leaves and _screen == Screen.COMMAND:
		_last.erase(Vector2i(_asked, _screen))
	art.hide_corners()
	var struggle: bool = buttons.rows[button] == 0
	await art.flash(1 << STRUGGLE_ROW if struggle else buttons.rows[button], struggle, PALE if buttons.rows[button] == Gen5PanelArt.BALL_ROWS else 0)
	await art.wait(AFTER_PRESS)
	return button


func _remember(buttons: Gen5PanelButtons, button: int) -> void:
	for index: int in buttons.stops.size():
		if buttons.stops[index].button == button:
			if _screen == Screen.TARGET:
				_aimed[_asked] = Vector2i(_last.get(Vector2i(_asked, Screen.MOVES), 0), index)
			else:
				_last[Vector2i(_asked, _screen)] = index


func _remembered(buttons: Gen5PanelButtons) -> int:
	var at: int = _last.get(Vector2i(_asked, _screen), 0)
	if _screen == Screen.TARGET:
		var aimed: Vector2i = _aimed.get(_asked, Vector2i.ZERO)
		at = aimed.y if aimed.x == _last.get(Vector2i(_asked, Screen.MOVES), 0) else 0
	return at if at < buttons.stops.size() else 0


func _light_corners(buttons: Gen5PanelButtons, at: int) -> void:
	if by_keys:
		art.show_corners(buttons.stops[at].corners)
	else:
		art.hide_corners()
