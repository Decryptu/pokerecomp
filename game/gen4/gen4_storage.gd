class_name Gen4Storage
extends RefCounted

## The PC's eighteen boxes and what may be done with them (`pc_boxes.c` and the rules in the box
## application's `application_manager.c`): Pokémon and items going from the party and the boxes to the
## hand and back. Nothing here draws, so both regions' screens follow the same rules.

enum Mode { DEPOSIT, WITHDRAW, MOVE, ITEMS, COMPARE } ## As the scripts number them.
enum Says { ## Entries of [constant MESSAGES], the same in every family as far as each uses them.
	NOTHING = -1, SELECTED, MARK, RELEASE, RELEASED, GOODBYE, PARTY_FULL, LAST, WHAT, JUMP, THEME, WALLPAPER, EXIT, GO_ON, BOX_FULL, BAG_FULL, TOOK, NOW_HOLDS,
	HOLDING, WHICH, DEPOSIT, NO_ITEM, MALE, FEMALE, TAKE, KEEPS_MAIL, ITEM_SELECTED, PUT_AWAY, PUT_IN_BAG, GIVE, CAPSULE, MAIL, EGG_STAYS, CAME_BACK, WORRIED, EGG_ITEM,
	NATURE, LEVEL, HP, ATTACK, DEFENSE, SPECIAL_ATTACK, SPECIAL_DEFENSE, SPEED, MOVE, UNKNOWN, CANNOT_HOLD,
}
const PARTY: int = -1 ## The box number of a place in the party.
const HAND := Vector2i(-2, 0) ## The place of what the hand holds.
const COLUMNS: int = 6
const ROWS: int = 5
const TEXTS: Dictionary = {&"diamond": 14, &"platinum": 18, &"heartgold": 24} ## Box names, wallpapers and the menus' words.
const MESSAGES: Dictionary = {&"diamond": 15, &"platinum": 19, &"heartgold": 25}
const FIRST_NAME: int = 6
const WALLPAPERS: int = 16 ## That every player has; eight more are gifts.
const GIFTS: int = 8
const FIRST_GIFT: Dictionary = {&"diamond": 16, &"platinum": 24, &"heartgold": 32} ## How a gift is numbered in a save. Platinum leaves room for Diamond's.
const KEPT_MOVES: Array[int] = [57, 431, 127] ## `sReleaseBlockingMoves`: Surf, Rock Climb, Waterfall.
const FLY: int = 19 ## Johto keeps it as well.
const FIRST_MAIL: int = 137
const LAST_MAIL: int = 148
const POCKETS: Array = [ ## Of the bag something is given from: all but the letters'.
	Gen4Bag.Pocket.ITEMS, Gen4Bag.Pocket.MEDICINE, Gen4Bag.Pocket.BALLS, Gen4Bag.Pocket.MACHINES, Gen4Bag.Pocket.BERRIES, Gen4Bag.Pocket.BATTLE, Gen4Bag.Pocket.KEY_ITEMS,
]

var data: GameData
var state: Gen4State
var party: Array ## Whose Pokémon stand beside the boxes: the player's, but for Generation 5's Battle Box.
var used: bool = false ## Something was done here that the Journal tells of.
var hand: Dictionary = {}
var hand_from_party: bool = false
var hand_item: int = 0
var group: Array[Dictionary] = [] ## Several Pokémon in hand: `{mon, at}`, [code]at[/code] being their place in the rectangle that was lifted.
var _kept: Dictionary = {} ## The save's `{current, names, wallpapers, unlocked}`.


func _init(game_data: GameData, game_state: Gen4State) -> void:
	data = game_data
	state = game_state
	party = state.party
	while state.boxes.size() < state.box_total():
		state.boxes.append([])
	for box: Array in state.boxes:
		while box.size() < Gen4State.BOX_SLOTS:
			box.append({})
	_kept = state.extra.get_or_add("storage", {})
	_kept.merge({"current": 0, "names": [], "wallpapers": [], "unlocked": 0})
	_kept["names"] = names(data, state)
	for box: int in state.box_total():
		if box >= (_kept["wallpapers"] as Array).size():
			_kept["wallpapers"].append(box % WALLPAPERS)


static func words_of(game_data: GameData) -> PackedStringArray:
	var unova: StringName = Gen5Layout.family(game_data.id)
	return game_data.gen4_text(TEXTS[Gen4Layout.family(game_data.id)] if unova.is_empty() else Gen5Storage.BOX_WORDS[unova])


static func names(game_data: GameData, game_state: Gen4State) -> Array: ## Of all boxes: the player's own, and the cartridge's for the rest.
	var words: PackedStringArray = words_of(game_data)
	var out: Array = (game_state.extra.get("storage", {}) as Dictionary).get("names", []).duplicate()
	for box: int in range(out.size(), game_state.box_total()):
		out.append(words[FIRST_NAME + box] if FIRST_NAME + box < words.size() else "")
	return out


var current: int:
	get:
		return int(_kept["current"])
	set(value):
		_kept["current"] = posmod(value, total())


func total() -> int: ## How many boxes can be gone to.
	return state.box_total()


func name_of(box: int) -> String:
	return _kept["names"][box]


func rename(box: int, name: String) -> void:
	_kept["names"][box] = name


func wallpaper(box: int) -> int: ## The number of its picture, a gift's following the sixteen; Platinum still has Diamond's eight between.
	var number: int = int(_kept["wallpapers"][box])
	return number - WALLPAPERS if number >= FIRST_GIFT[&"heartgold"] else number


func colour_of(box: int) -> int: ## Of its small picture: 0 to 23.
	var number: int = wallpaper(box)
	return number - GIFTS if number >= WALLPAPERS + GIFTS else number


func paper(box: int, choice: int) -> void: ## [param choice] 0 to 23, the gifts last: `PCBoxes_SetWallpaper`.
	_kept["wallpapers"][box] = choice if choice < WALLPAPERS else choice - WALLPAPERS + int(FIRST_GIFT[Gen4Layout.family(data.id)])


func gifts() -> Array[int]: ## The wallpapers the player was given, as choices for [method paper].
	var out: Array[int] = []
	for gift: int in GIFTS:
		if int(_kept["unlocked"]) >> gift & 1 != 0:
			out.append(WALLPAPERS + gift)
	return out


static func direction(from: int, to: int, boxes: int = Gen4State.BOXES) -> int: ## `BoxGraphics_GetBoxMoveDirection`: the shorter way round, 1 to the right.
	var right: int = posmod(to - from, boxes)
	return 1 if right > 0 and right < boxes - right else -1


func mon(place: Vector2i) -> Dictionary: ## At [param place], a box and a slot in it; `{}` where nobody is.
	if place == HAND:
		return hand
	var list: Array = party if place.x == PARTY else state.boxes[place.x]
	return list[place.y] if place.y >= 0 and place.y < list.size() else {}


func count(box: int) -> int:
	return (state.boxes[box] as Array).filter(func(row: Dictionary) -> bool: return not row.is_empty()).size()


func free_slot(box: int) -> int: ## The first, or -1.
	return (state.boxes[box] as Array).find_custom(func(row: Dictionary) -> bool: return row.is_empty())


static func is_mail(item: int) -> bool:
	return item >= FIRST_MAIL and item <= LAST_MAIL


static func can_fight(row: Dictionary) -> bool:
	return not row.is_empty() and not bool(row.get("egg", false)) and int(row.get("hp", 0)) > 0


func is_last(slot: int) -> bool: ## `BoxAppMan_OnLastAliveMon`: nobody else of the party can fight, and this one can.
	return can_fight(mon(Vector2i(PARTY, slot))) and party.filter(can_fight).size() < 2


static func _attached(row: Dictionary) -> Says: ## What cannot follow a Pokémon into a box.
	if is_mail(int(row.get("item", 0))):
		return Says.MAIL
	return Says.CAPSULE if int(row.get("capsule", 0)) != 0 else Says.NOTHING


func refuses_lift(place: Vector2i) -> Says:
	return Says.LAST if place.x == PARTY and is_last(place.y) else Says.NOTHING


func refuses_swap(place: Vector2i) -> Says: ## The hand's for the one at [param place].
	var useless: bool = bool(hand.get("egg", false)) or hand_from_party and int(hand.get("hp", 0)) == 0
	return Says.LAST if place.x == PARTY and is_last(place.y) and useless else Says.NOTHING


func refuses_store(place: Vector2i) -> Says: ## Of the party or in hand.
	return Says.LAST if place.x == PARTY and is_last(place.y) else _attached(mon(place))


func refuses_leaving_party() -> Says: ## With what the hand holds.
	return _attached(hand)


func refuses_release(place: Vector2i) -> Says:
	var row: Dictionary = mon(place)
	if bool(row.get("egg", false)):
		return Says.EGG_STAYS
	var held: Says = _attached(row)
	return held if held != Says.NOTHING else refuses_lift(place)


func comes_back(place: Vector2i) -> bool: ## `CheckLastMonWithReleaseBlockingMove`: it alone knows a move the player could be stranded without.
	var kept: Array = KEPT_MOVES + ([FLY] if Gen4Layout.family(data.id) == &"heartgold" else [])
	var needed: Array = kept.filter(func(move: int) -> bool: return _knows(mon(place), move))
	if needed.is_empty():
		return false
	var all: Array = [hand] + Array(party)
	for box: Array in state.boxes:
		all.append_array(box)
	return needed.any(func(move: int) -> bool: return all.filter(func(row: Dictionary) -> bool: return _knows(row, move)).size() == 1)


static func _knows(row: Dictionary, move: int) -> bool:
	return not row.is_empty() and not bool(row.get("egg", false)) and move in (row["moves"] as Array)


## What a box keeps of [param row]: neither its wounds nor what is only the party's, its PP restored and Shaymin back on land.
func boxed(row: Dictionary) -> Dictionary:
	if int(row["species"]) == Gen4Mon.SHAYMIN and int(row.get("form", 0)) != 0:
		Gen4Mon.set_form(data, row, 0)
	for slot: int in (row["moves"] as Array).size():
		row["pp"][slot] = Gen4Mon.slot_max_pp(data, row, slot)
	row.merge({"capsule": 0, "seals": [], "mail": ""}, true)
	return rested(row)


func rested(row: Dictionary) -> Dictionary: ## `Pokemon_FromBoxPokemon`: its level and its stats are made anew, and it is well.
	row.merge({"status": 0, "hp": 0, "stats": [0, 0, 0, 0, 0, 0]} if data.has_species(int(row["species"])) else {"status": 0, "hp": int(row["stats"][0])}, true)
	row.erase("aprijuice")
	Gen4Mon.calculate_stats(data, row)
	return row


func _empty(place: Vector2i) -> void:
	if place == HAND:
		hand = {}
	elif place.x == PARTY:
		party.remove_at(place.y)
	else:
		state.boxes[place.x][place.y] = {}


func lift(place: Vector2i) -> void:
	hand = mon(place)
	hand_from_party = place.x == PARTY
	_empty(place)


func put_down(place: Vector2i) -> Vector2i: ## Answers where it is: in the party it goes after the others.
	var row: Dictionary = hand
	used = true
	hand = {}
	if place.x != PARTY:
		state.boxes[place.x][place.y] = boxed(_calmed(row) if hand_from_party else row)
		return place
	party.append(row if hand_from_party else rested(row))
	return Vector2i(PARTY, party.size() - 1)


func swap(place: Vector2i) -> void:
	var row: Dictionary = hand
	used = true
	hand = mon(place)
	if place.x == PARTY:
		party[place.y] = row if hand_from_party else rested(row)
	else:
		state.boxes[place.x][place.y] = boxed(row)
	hand_from_party = place.x == PARTY


func refuses_move(from: Vector2i, to: Vector2i) -> Says: ## Whether the one at [param from] may go to [param to] in one go, as Johto's do, changing places with who is there.
	var row: Dictionary = mon(from)
	var other: Dictionary = mon(to)
	if from.x == to.x:
		return Says.NOTHING
	var member: Vector2i = from if from.x == PARTY else to
	if member.x != PARTY or mon(member).is_empty():
		return Says.NOTHING
	var comes: Dictionary = other if member == from else row
	if is_last(member.y) and (comes.is_empty() or bool(comes.get("egg", false))):
		return Says.LAST
	return _attached(mon(member))


func move(from: Vector2i, to: Vector2i) -> Vector2i: ## Answers where it is then; what [method refuses_move] says is up to the caller.
	if from == to:
		return to
	var other: Dictionary = mon(to)
	if other.is_empty():
		lift(from)
		return put_down(to)
	var row: Dictionary = mon(from)
	_write_at(to, _fit(row, from, to))
	_write_at(from, _fit(other, to, from))
	return to


func _fit(row: Dictionary, from: Vector2i, to: Vector2i) -> Dictionary: ## As it is where it goes.
	if to.x != PARTY:
		return boxed(_calmed(row) if from.x == PARTY else row)
	return row if from.x == PARTY else rested(row)


static func _calmed(row: Dictionary) -> Dictionary: ## `ov14_021E61BC`: a mood stays behind with the party, but not that of one who is stored elsewhere (`ov14_021E6318`).
	row["mood"] = 0
	return row


func _write_at(place: Vector2i, row: Dictionary) -> void:
	if place.x == PARTY:
		party[place.y] = row
	else:
		state.boxes[place.x][place.y] = row


func store(place: Vector2i, box: int) -> int: ## The one at [param place] into the first free slot of [param box], which it answers; -1 when there is none.
	var slot: int = free_slot(box)
	if slot >= 0:
		used = true
		var row: Dictionary = mon(place)
		_empty(place)
		state.boxes[box][slot] = boxed(row)
	return slot


func release(place: Vector2i) -> void:
	used = true
	_empty(place)


func lift_group(box: int, area: Rect2i) -> void: ## Everyone in [param area] of the box, in columns and rows.
	for y: int in area.size.y:
		for x: int in area.size.x:
			var place := Vector2i(box, slot_at(area.position + Vector2i(x, y)))
			if not mon(place).is_empty():
				group.append({"mon": mon(place), "at": Vector2i(x, y)})
				_empty(place)


func group_fits(box: int, corner: Vector2i) -> bool:
	return group.all(func(row: Dictionary) -> bool: return mon(Vector2i(box, slot_at(corner + (row["at"] as Vector2i)))).is_empty())


func put_down_group(box: int, corner: Vector2i) -> void:
	used = true
	for row: Dictionary in group:
		state.boxes[box][slot_at(corner + (row["at"] as Vector2i))] = boxed(row["mon"])
	group = []


static func slot_at(spot: Vector2i) -> int:
	return spot.y * COLUMNS + spot.x


func refuses_item(place: Vector2i, item: int) -> Says: ## Whether the one at [param place] can be given it in place of what it holds.
	var row: Dictionary = mon(place)
	if bool(row.get("egg", false)):
		return Says.EGG_ITEM
	if is_mail(int(row["item"])):
		return Says.KEEPS_MAIL
	var foreign: bool = item == Gen4Mon.GRISEOUS_ORB and int(row["species"]) != Gen4Mon.GIRATINA and Gen4Layout.family(data.id) != &"diamond"
	return Says.CANNOT_HOLD if foreign else Says.NOTHING


func hold(place: Vector2i, item: int) -> int: ## Makes it hold [param item]; answers what it held.
	var row: Dictionary = mon(place)
	var before: int = int(row["item"])
	used = true
	row["item"] = item
	_follow_item(row)
	return before


func _follow_item(row: Dictionary) -> void:
	Gen4Mon.update_held_form(data, row)


func exchange_items(place: Vector2i) -> void: ## With the hand's, either of which may be nothing.
	hand_item = hold(place, hand_item)


func give_from_bag(place: Vector2i, item: int) -> Says:
	var refused: Says = refuses_item(place, item)
	if refused == Says.NOTHING and Gen4Bag.remove(data, state, item):
		hold(place, item)
	return refused


func to_bag(place: Vector2i) -> Says: ## The hand's item, or else the one held at [param place].
	var item: int = hand_item if hand_item != 0 else int(mon(place)["item"])
	if is_mail(item):
		return Says.KEEPS_MAIL
	if not Gen4Bag.add(data, state, item):
		return Says.BAG_FULL
	if hand_item != 0:
		hand_item = 0
	else:
		hold(place, 0)
	return Says.NOTHING


func mark(place: Vector2i, markings: int) -> void:
	mon(place)["markings"] = markings
