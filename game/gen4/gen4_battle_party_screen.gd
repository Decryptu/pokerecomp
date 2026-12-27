class_name Gen4BattlePartyScreen
extends Gen4BattleSubScreen

## The party on the battle's bottom screen (`battle_party.c`): who goes out next, who an item is for, and which move
## makes room for a new one. Each of [method pick], [method use] and [method forget] opens it, asks and closes it.

const Text := Gen4BattlePartyLayout.Text
const NONE: int = 6 ## In place of a party's slot.
const CANCELLED := Vector2i(-1, 0)
const GIVE_UP: int = 4 ## In place of a move's slot: the new one is not learned.
const OPTION_AREA := Rect2i(2, 21, 22, 2)
const EMBARGO: int = 373 ## The move.
const FRAME_ACROSS: int = 16 ## Tiles from the frame of one that fights to the others'.
const HEAL_SOUND: StringName = &"SEQ_SE_DP_KAIFUKU"

var battle: Gen4Battle ## None in another generation's.
var battler: int
var party: Array
var order: Array ## The party's slots as the battle has them, whoever stands first.
var at: int = 0 ## In [member order].
var move: int = 0
var item: int = 0
var taught: int = 0
var contest: bool = false ## Moves are told as contests have them.
var screens: Dictionary = Gen4BattlePartyLayout.SCREENS
var _pages: Gen4BattlePartyPages
var _texts: PackedStringArray
var _own: PackedByteArray
var _screen: StringName
var _can_cancel: bool = true


func _init(over: Gen4Page, with: Gen4State, asked: int, slots: Array, keys: bool) -> void:
	super(over, with, keys)
	battler = asked
	order = slots
	_texts = data.gen4_names(&"battle_party")
	_join()


func _join() -> void: ## All that is this generation's.
	battle = (page as Gen4BattlePage).battle
	party = battle.party_of(battler)
	kinds = Gen4BattlePartyLayout.KINDS
	_load([Gen4BattlePartyLayout.Member.FIRST_SHEET, Gen4BattlePartyLayout.Member.SECOND_SHEET], Gen4BattlePartyLayout.Member.TILES)
	_load_colours()
	_pages = Gen4BattlePartyPages.new(self)


func _load(cut: Array[int], tiles: int) -> void:
	for sheet: int in cut:
		sheets.append(Nds2d.screen(files.unpacked(Gen4BattlePartyLayout.ARCHIVE, sheet)))
	for layer: Array in [[Layer.BUTTONS, 2], [Layer.BACK, 3]]:
		surface.layer(layer[0]).load_tiles(files, Gen4BattlePartyLayout.ARCHIVE, tiles)
		surface.set_priority(layer[0], layer[1])


func _load_colours() -> void: ## `LoadGraphicsData`: text marks from the screen's own colours among the font's.
	_own = _own_colours(Gen4BattlePartyLayout.Member.COLOURS)
	surface.colours.put(_own, 0, Gen4Palette.ROW * TEXT_ROW)
	surface.colours.load(files, &"font", Gen4BattleSkin.font_member(data), TEXT_ROW, 1)
	for pair: Array in [[7, 10], [3, 12]]:
		surface.colours.put(_own, TEXT_ROW * Gen4Palette.ROW + int(pair[0]), 2, Gen4BattlePartyPages.NAME_ROW * Gen4Palette.ROW + int(pair[1]))


func _own_colours(member: int) -> PackedByteArray:
	var own := Gen4Palette.new()
	own.load(files, Gen4BattlePartyLayout.ARCHIVE, member)
	return own.bytes


func text(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Text.filled(_texts[entry], slots)


func mon_at(place: int) -> Dictionary: ## Empty where nobody is.
	return party[order[place]] if place < order.size() and int(order[place]) < party.size() else {}


func mon() -> Dictionary:
	return mon_at(at)


func move_at(slot: int) -> int: ## 0 where none is known.
	var moves: Array = mon()["moves"]
	return int(moves[slot]) if slot < moves.size() else 0


func wanted() -> int: ## The move being spoken of while one is to be forgotten.
	return taught if move == GIVE_UP else move_at(move)


func fills_all() -> bool: ## An item for the PP of every move.
	return bool(Gen4MonItems.params(data, item).get(&"pp_restore_all", false))


func set_tile(spot: Vector2i, tile: int) -> void: ## Behind the buttons, in the colours there.
	var back: Gen4Layer = surface.layer(Layer.BACK)
	back.put_entry(spot.x, spot.y, back.entries[spot.y * back.size.x + spot.x] & 0xF000 | tile)


func option(entry: int) -> void: ## What is asked, at the bottom.
	print_in(message_box(OPTION_AREA), text(entry), Vector3i(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER), -1, Vector2i.ZERO, Gen4Font.MESSAGE)


func _open(which: StringName, from: int = 0) -> void: ## `ChangeBattlePartyScreen`.
	_screen = which
	var row: Dictionary = screens[which]
	var maps: Array = Gen4BattlePartyLayout.CONTEST_MAPS[which] if contest else row["maps"]
	for number: int in 2:
		var map: Dictionary = Nds2d.screen(files.unpacked(Gen4BattlePartyLayout.ARCHIVE, maps[number]))
		surface.layer([Layer.BUTTONS, Layer.BACK][number]).put_map(map["entries"], int(map["width"]))
	_colour(which)
	off = _dead_buttons(which)
	absent = [] if _tells_of_contests() else [row["buttons"].find_custom(func(button: Array) -> bool: return button[Part.KIND] == &"contest")]
	show_buttons(row["buttons"], row["ways"], from)
	_pages.draw(which)


func _colour(which: StringName) -> void:
	surface.colours.put(_own, 12 * Gen4Palette.ROW, Gen4Palette.ROW, (13 if which == &"moves" else 12) * Gen4Palette.ROW)


func _tells_of_contests() -> bool:
	return state.flag(Gen4SummaryRules.CONTEST_HALL) and Gen4Layout.family(data.id) != &"heartgold"


func _dead_buttons(which: StringName) -> Array:
	match which:
		&"party": return range(NONE).filter(func(place: int) -> bool: return mon_at(place).is_empty()) + ([] if _can_cancel else [NONE])
		&"select": return [1, 2] if bool(mon()["egg"]) else []
		&"summary": return [0, 1] if _other(1) == at else []
		&"moves": return _unknown_moves() + ([4, 5] if _other(1) == at else [])
		&"about", &"restore": return _unknown_moves()
	return []


func _unknown_moves() -> Array:
	return range(Gen4Mon.MOVES).filter(func(slot: int) -> bool: return move_at(slot) == 0)


func look_of(button: int) -> Look:
	return look_on(_screen, button, move, off)


static func look_on(which: StringName, button: int, chosen: int, dead: Array) -> Look: ## The places of the page about a move look alike, with a move or without.
	if which == &"about":
		return Look.LOW if button == chosen else Look.UP
	return Look.OFF if button in dead else Look.UP


func row_of(button: int, _look: Look) -> int: ## `GetPartyPokemonButtonPalette`.
	if _screen == &"party" and button < NONE and not button in off:
		return 2 if int(mon_at(button)["hp"]) == 0 else NOTHING
	return 10 if _screen == &"learn" and button == GIVE_UP else NOTHING


func retouch(button: int, spot: Vector2i) -> Vector2i: ## An egg's button has no place for HP; a partner that shares the party stands in a frame of its own.
	if _screen == &"party" and button < NONE and not button in off:
		if bool(mon_at(button)["egg"]) and Rect2i(6, 2, 9, 2).has_point(spot):
			spot.x = 5
		if button > 0 and _is_out(button):
			spot.x -= FRAME_ACROSS
	return spot


# --- Who goes out ---------------------------------------------------------------------------------------------

func pick(request: Dictionary) -> int: ## For the engine's `switch`: a slot of the party, or [constant NONE].
	_can_cancel = request["can_cancel"]
	_open(&"party")
	await fade(true)
	var chosen: int = NONE
	while true:
		var button: int = await choose()
		if button == NONE:
			break
		at = button
		if await _consider(request):
			chosen = order[at]
			break
		_open(&"party", at)
	await shut()
	return chosen


func _consider(request: Dictionary) -> bool: ## Whether it goes.
	var from: int = 0
	move = 0
	while true:
		_open(&"select", from)
		match await choose():
			0:
				var refusal: String = _refusal(request)
				if refusal == "":
					return true
				await tell(refusal)
				from = 0
			1: from = await _browse(&"summary")
			2: from = await _browse(&"moves")
			_: return false
	return false


func _refusal(request: Dictionary) -> String: ## `CheckCanSwitchPokemon`
	var chosen: Dictionary = mon()
	var name: Dictionary = {0: chosen["nickname"]}
	if int(chosen["hp"]) == 0:
		return text(Text.NO_ENERGY, name)
	if _is_out(at):
		return text(Text.IN_BATTLE, name)
	if bool(chosen["egg"]):
		return text(Text.EGG)
	if order[at] in request["blocked"]:
		return text(Text.ALREADY_CHOSEN, name)
	return _held_back(request)


func _held_back(request: Dictionary) -> String: ## The one on the field cannot go.
	return text(Text.TRAPPED, {0: battle.mons[battler].nickname}) if bool(request.get("trapped", false)) else ""


func _is_out(place: int) -> bool: ## On the field.
	return place == 0 or place == 1 and _shares_party()


func _shares_party() -> bool:
	return battle.shares_party(battler)


func _other(way: int) -> int: ## The next Pokémon with pages, eggs passed over.
	var place: int = at
	for count: int in NONE:
		place = posmod(place + way, NONE)
		if not mon_at(place).is_empty() and not bool(mon_at(place)["egg"]):
			break
	return place


func _browse(page_name: StringName) -> int: ## Its pages, until Cancel: the button the last one was opened with.
	var from: int = 0
	while true:
		_open(page_name, from)
		var button: int = await choose()
		if page_name == &"moves" and button < Gen4Mon.MOVES:
			move = button
			await _read_moves()
			from = move
			continue
		var pressed: int = button - (Gen4Mon.MOVES if page_name == &"moves" else 0)
		from = button
		match pressed:
			0: at = _other(-1)
			1: at = _other(1)
			2:
				page_name = &"summary" if page_name == &"moves" else &"moves"
				from = move if page_name == &"moves" else 0
			_: break
	return 1 if page_name == &"summary" else 2


func _read_moves() -> void: ## The page about one of them.
	while true:
		_open(&"about", move)
		var button: int = await choose()
		if button >= Gen4Mon.MOVES:
			return
		move = button


# --- What an item does ----------------------------------------------------------------------------------------

## For the engine's `item`: the slot of the party [param used] goes to and that of the move, or [constant CANCELLED].
## What it does to one that is not on the field shows here; the battle shows the rest.
func use(used: int) -> Vector2i:
	item = used
	_open(&"party")
	await fade(true)
	var out: Vector2i = CANCELLED
	while true:
		var button: int = await choose()
		if button == NONE:
			break
		at = button
		move = 0
		if _picks_move():
			_open(&"restore")
			move = await choose()
			if move >= Gen4Mon.MOVES:
				_open(&"party")
				continue
		if await _treat():
			out = Vector2i(order[at], move)
		break
	await shut()
	return out


func _picks_move() -> bool:
	return battle.refusal_of(battler, item, order[at]) != "embargo" and bool(Gen4MonItems.params(data, item)[&"pp_restore"]) and not fills_all() and not bool(mon()["egg"])


func _treat() -> bool: ## Whether the item is used.
	var refusal: String = battle.refusal_of(battler, item, order[at], move)
	if refusal != "":
		await tell(text(Text.NO_EFFECT) if refusal != "embargo" else text(Text.EMBARGO, {0: mon()["nickname"], 1: Gen4Records.move_name(data, EMBARGO)}), true)
		return false
	var does: Dictionary = Gen4MonItems.params(data, item)
	var fills: bool = does[&"pp_restore"] or does[&"pp_restore_all"]
	if _is_out(at) and not fills and not bool(does[&"revive"]):
		return true
	var after: Dictionary = mon().duplicate(true)
	Gen4MonItems.use(data, after, item, move)
	if fills_all():
		_open(&"restore")
	page.sound(HEAL_SOUND)
	if fills:
		await _grow_pp(after)
	else:
		await _grow_hp(after)
	await tell(_told(does, after), true)
	return true


func _grow_hp(after: Dictionary) -> void: ## A point a step.
	var shown: Dictionary = after.duplicate()
	if Gen4PartyPanels.status_icon(after) == Gen4PartyPanels.Status.NONE:
		_pages.heal_slot(at)
	for hp: int in range(int(mon()["hp"]), int(after["hp"]) + 1):
		shown["hp"] = hp
		_pages.write_slot(at, shown)
		await stepped


func _grow_pp(after: Dictionary) -> void:
	var shown: Array = (mon()["pp"] as Array).duplicate()
	while shown != after["pp"]:
		for slot: int in shown.size():
			if int(shown[slot]) < int(after["pp"][slot]):
				shown[slot] += 1
				_pages.write_move(slot, move_at(slot), shown[slot], Gen4Mon.slot_max_pp(data, mon(), slot))
		await stepped


func _told(does: Dictionary, after: Dictionary) -> String: ## `BattlePartyText_PrintUseItemEffect`.
	var slots: Dictionary = {0: after["nickname"], 1: Gen4Records.move_name(data, maxi(move_at(move), 0))}
	if does[&"pp_restore"] or does[&"pp_restore_all"]:
		return text(Text.PP_RESTORED, slots)
	if does[&"revive"]:
		return text(Text.REVIVED, slots)
	var healed: int = int(after["hp"]) - int(mon()["hp"])
	if healed != 0:
		return text(Text.HP_RESTORED, {0: after["nickname"], 1: str(healed)})
	var cures: Array = Gen4BattlePartyLayout.CURES.keys().filter(func(cure: StringName) -> bool: return bool(does[cure]))
	return text(Gen4BattlePartyLayout.CURES[cures[0]] if cures.size() == 1 else Text.HEALTHY, slots)


# --- Which move goes ------------------------------------------------------------------------------------------

func forget(slot: int, new_move: int) -> int: ## For the engine's `forget_move`: a slot of the moves, or [constant GIVE_UP].
	at = maxi(order.find(slot), 0)
	taught = new_move
	_open(&"learn")
	await fade(true)
	var from: int = 0
	while true:
		move = await choose()
		from = move
		if move == GIVE_UP + 1:
			contest = not contest
		elif move > GIVE_UP:
			move = GIVE_UP
			break
		elif await _agree():
			break
		_open(&"learn", from)
	await shut()
	return move


func _stays_known(which: int) -> bool:
	return Gen4SummaryRules.is_hidden_move(data, which)


func _agree() -> bool: ## Whether this one goes, or is not learned.
	_open(&"confirm")
	while true:
		match await choose():
			0:
				if not _stays_known(wanted()):
					return true
				await _pages.refuse_hidden()
			1:
				contest = not contest
				_open(&"confirm", 1)
			_: return false
	return false
