class_name Gen5Storage
extends Gen4Storage
## Unova's PC: twenty-four boxes of which eight are open at first, and the Battle Box.

const BATTLE_BOX: int = 4 ## The mode after [enum Gen4Storage.Mode]'s, but that its last is this generation's Battle Box.
const BOX_WORDS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 9, Gen5Layout.SECOND: 13}
const BOX_MESSAGES: Dictionary[StringName, int] = {Gen5Layout.FIRST: 10, Gen5Layout.SECOND: 14}
const FUSED: int = -29 ## The sequels' own message, about a fused Kyurem, which moves those after it by one.
const PAPERS: int = 16
const SPECIAL_PAPERS: int = 8
const LINES: Dictionary[Says, int] = { ## Of the messages that refuse something.
	Says.LAST: 6, Says.PARTY_FULL: 5, Says.BOX_FULL: 12, Says.BAG_FULL: 13, Says.MAIL: 27, Says.KEEPS_MAIL: 22, Says.EGG_STAYS: 28, Says.EGG_ITEM: 31,
}
const PARTY_GRID := Vector2i(2, 3)
const BOX_GRID := Vector2i(COLUMNS, 5)
const PUTTING: Dictionary[Says, int] = {Says.MAIL: 45, Says.LAST: 46, Says.EGG_STAYS: 49} ## Where a Pokémon is put down.

var battle: bool = false ## The Battle Box is beside the boxes, not the party.


func _init(game_data: GameData, game_state: Gen4State, for_battle: bool = false) -> void:
	super(game_data, game_state)
	battle = for_battle
	if battle:
		party = state.extra.get_or_add("battle_box", [])
	if range(total()).all(func(box: int) -> bool: return count(box) > 0):
		(state as Gen5State).open_boxes()


func words() -> PackedStringArray: ## Of the menus as well.
	return words_of(data)


func total() -> int:
	return (state as Gen5State).open_box_total()


func line(number: int) -> int: ## Of a message as the first pair counts them.
	return -number if number < 0 else number + int(number >= -FUSED and Gen5Layout.family(data.id) == Gen5Layout.SECOND)


func refusal(what: Says, putting: bool = false) -> int: ## For [method line].
	return FUSED if what == Says.CANNOT_HOLD else PUTTING[what] if putting else LINES[what]


func wallpaper(box: int) -> int:
	return clampi(int(_kept["wallpapers"][box]), 0, PAPERS + SPECIAL_PAPERS - 1)


func paper(box: int, choice: int) -> void:
	_kept["wallpapers"][box] = choice


func special_papers(second: bool) -> bool: ## Whether the player was given the first four, or the other four.
	return int(_kept["unlocked"]) >> int(second) & 1 != 0


func is_last(slot: int) -> bool:
	return not battle and super(slot)


func refuses_release(place: Vector2i) -> Says:
	var row: Dictionary = mon(place)
	if place.x == PARTY and is_last(place.y):
		return Says.LAST
	if place.x == PARTY and is_mail(int(row["item"])):
		return Says.MAIL
	if bool(row["egg"]):
		return Says.EGG_STAYS
	return Says.CANNOT_HOLD if int(row["species"]) == Gen5Mon.KYUREM and int(row["form"]) != 0 else Says.NOTHING


func comes_back(_place: Vector2i) -> bool: ## No move of this generation keeps one from being let go.
	return false


func refuses_move(from: Vector2i, to: Vector2i) -> Says:
	var comes: Vector2i = from if to.x == PARTY else to
	if battle and from.x != to.x and bool(mon(comes).get("egg", false)):
		return Says.EGG_STAYS
	return super(from, to)


func refuses_sending(from: Vector2i, box: int) -> Says: ## Whether the one at [param from] may go to any free place of [param box].
	if box == from.x or free_slot(box) < 0:
		return Says.BOX_FULL
	return refuses_store(from) if from.x == PARTY else Says.NOTHING


# Several at once, by the sequels' third hand.


static func across(members: bool) -> int: ## Columns of the party, or of a box.
	return PARTY_GRID.x if members else BOX_GRID.x


func spread(corner: Vector2i, cells: Array[Vector2i]) -> Array[Vector2i]: ## The places of [param cells] from [param corner] on; none if any is outside.
	var size: Vector2i = PARTY_GRID if corner.x == PARTY else BOX_GRID
	var out: Array[Vector2i] = []
	for cell: Vector2i in cells:
		var at: Vector2i = Vector2i(corner.y % size.x, corner.y / size.x) + cell
		if at.x >= size.x or at.y >= size.y:
			return []
		out.append(Vector2i(corner.x, at.y * size.x + at.x))
	return out


func fits(from: Array[Vector2i], to: Array[Vector2i], corner: Vector2i) -> bool: ## `Box2Main_RangePutCheck`
	if to.is_empty() or corner.x == PARTY and not mon(corner).is_empty():
		return false
	if corner.x == PARTY and from[0].x != PARTY and party.size() + from.size() > Gen4State.MOST_PARTY:
		return false
	return to.all(func(place: Vector2i) -> bool: return place in from or mon(place).is_empty())


func free_places(box: int, many: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for slot: int in Gen4State.BOX_SLOTS:
		if out.size() < many and mon(Vector2i(box, slot)).is_empty():
			out.append(Vector2i(box, slot))
	return out


func refuses_many(from: Array[Vector2i], to: Array[Vector2i]) -> Says:
	if from[0].x == to[0].x or from[0].x != PARTY and to[0].x != PARTY:
		return Says.NOTHING
	if from[0].x != PARTY:
		return Says.EGG_STAYS if battle and from.any(func(place: Vector2i) -> bool: return bool(mon(place)["egg"])) else Says.NOTHING
	if not battle and not range(party.size()).any(func(slot: int) -> bool: return can_fight(party[slot]) and Vector2i(PARTY, slot) not in from):
		return Says.LAST
	return Says.MAIL if from.any(func(place: Vector2i) -> bool: return is_mail(int(mon(place)["item"]))) else Says.NOTHING


func move_many(from: Array[Vector2i], to: Array[Vector2i]) -> void: ## In the party they go after all the others.
	var rows: Array = from.map(mon)
	used = true
	for index: int in range(from.size() - 1, -1, -1):
		_empty(from[index])
	for index: int in to.size():
		var row: Dictionary = _fit(rows[index], from[index], to[index])
		if to[index].x == PARTY:
			party.append(row)
		else:
			_write_at(to[index], row)


func refuses_item(place: Vector2i, _item: int) -> Says: ## The Griseous Orb is anyone's in this generation.
	return super(place, 0)


func trades_items(from: Vector2i, to: Vector2i) -> bool: ## `Box2Main_PokemonItemMoveCheck`
	var row: Dictionary = mon(to)
	return not row.is_empty() and not bool(row["egg"]) and not is_mail(int(row["item"])) and not is_mail(int(mon(from)["item"]))


func _follow_item(row: Dictionary) -> void:
	Gen5Mon.update_held_form(data, row)
