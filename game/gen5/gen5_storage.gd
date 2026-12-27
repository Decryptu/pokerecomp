class_name Gen5Storage
extends Gen4Storage

## Unova's PC: twenty-four boxes of which eight are open at first, and the Battle Box, whose six stand
## where the party does while it is being filled. What it says is another list of messages.

const BATTLE_BOX: int = 4 ## The mode after [enum Gen4Storage.Mode]'s, but that its last is this generation's Battle Box.
const BOX_WORDS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 9, Gen5Layout.SECOND: 13}
const BOX_MESSAGES: Dictionary[StringName, int] = {Gen5Layout.FIRST: 10, Gen5Layout.SECOND: 14}
const FUSED: int = -29 ## The sequels' own message, about a fused Kyurem, which moves those after it by one.
const OPENED_AT_ONCE: int = 8
const PAPERS: int = 16
const SPECIAL_PAPERS: int = 8
const LINES: Dictionary[Says, int] = { ## Of the messages that refuse something.
	Says.LAST: 6, Says.PARTY_FULL: 5, Says.BOX_FULL: 12, Says.BAG_FULL: 13, Says.MAIL: 27, Says.KEEPS_MAIL: 22, Says.EGG_STAYS: 28, Says.EGG_ITEM: 31,
}
const PUTTING: Dictionary[Says, int] = {Says.MAIL: 45, Says.LAST: 46, Says.EGG_STAYS: 49} ## Where a Pokémon is put down.

var battle: bool = false ## The Battle Box is beside the boxes, not the party.


func _init(game_data: GameData, game_state: Gen4State, for_battle: bool = false) -> void:
	super(game_data, game_state)
	battle = for_battle
	if battle:
		party = state.extra.get_or_add("battle_box", [])
	if range(total()).all(func(box: int) -> bool: return count(box) > 0):
		(state as Gen5State).open_boxes()


func _words() -> PackedStringArray:
	return data.gen4_text(BOX_WORDS[Gen5Layout.family(data.id)])


static func called(game_data: GameData, game_state: Gen4State) -> Array: ## All the boxes' names.
	return names(game_data, game_state, game_data.gen4_text(BOX_WORDS[Gen5Layout.family(game_data.id)]))


func words() -> PackedStringArray: ## Of the menus as well.
	return _words()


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


func refuses_item(place: Vector2i, _item: int) -> Says: ## The Griseous Orb is anyone's in this generation.
	return super(place, 0)


func trades_items(from: Vector2i, to: Vector2i) -> bool: ## `Box2Main_PokemonItemMoveCheck`
	var row: Dictionary = mon(to)
	return not row.is_empty() and not bool(row["egg"]) and not is_mail(int(row["item"])) and not is_mail(int(mon(from)["item"]))


func _follow_item(row: Dictionary) -> void:
	Gen5Mon.update_held_form(data, row)
