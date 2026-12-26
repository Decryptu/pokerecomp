class_name Gen4Gifts
extends RefCounted
## The Mystery Gifts that wait for the delivery man of a mart, and the Wonder Cards that came with them
## (`mystery_gift.c`). `extra.gifts` keeps the cartridge's own block, as base64, once there is something in it.

enum Kind { NONE, POKEMON, EGG, ITEM, RULES, GOOD, COSMETIC, MANAPHY, MEMBER_CARD, OAKS_LETTER, AZURE_FLUTE, POKETCH_APP, SECRET_KEY, MOVIE, ROUTE, PHOTO }
enum Refusal { NONE, NOT_A_CARD, OTHER_GAME, HAD_BEFORE, NO_ROOM }
const REFUSALS: Dictionary = { ## What the save screen says of each.
	Refusal.NOT_A_CARD: "The file is no Generation 4 Wonder Card.", Refusal.OTHER_GAME: "It is not for this game.",
	Refusal.HAD_BEFORE: "This save had it before.", Refusal.NO_ROOM: "Too many gifts or cards are waiting.",
}
const KEY: String = "gifts"
const SIZES: Dictionary[StringName, int] = {&"diamond": 0x1354, &"platinum": 0x1328, &"heartgold": 0x1680}
const UNLOCKED: int = 2047 ## The last of the flags that say which cards were had says that the title's menu has them.
const MARKS_AT: int = 0x100 ## Diamond and Pearl put a word here for each gift and each card that is there; later games go by its kind.
const MARK: int = 0xEDB88320
const GIFTS: int = 8
const GIFT: int = 0x104
const DATA_AT: int = 4
const CARDS: int = 3
const CARD: int = 0x358
const GAMES_AT: int = 0x14C
const NUMBER_AT: int = 0x150
const WAYS_AT: int = 0x152
const SHARES_AT: int = 0x348
const SHARED_AT: int = 0x350
const DATE_AT: int = 0x354
const ONCE: int = 1
const IS_KEPT: int = 4
const IS_HANDED: int = 8
const IS_SHARED: int = 16
const LATER_GAMES: Vector2i = Vector2i(100, 152) ## Cards that say nothing of Platinum, HeartGold and SoulSilver, which take them.
const HERE: Dictionary[StringName, Array] = { ## What a delivery man has something to say of. A route needs the Pokéwalker.
	&"diamond": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13], &"platinum": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], &"heartgold": [1, 2, 3, 4, 6, 7, 13],
}

var bytes: PackedByteArray
var _data: GameData
var _family: StringName
var _is_marked: bool
var _gifts_at: int = MARKS_AT


func _init(data: GameData, extra: Dictionary) -> void:
	_data = data
	_family = Gen4Layout.family(data.id)
	bytes = Marshalls.base64_to_raw(String(extra.get(KEY, "")))
	bytes.resize(SIZES[_family])
	_is_marked = _family == &"diamond"
	if _is_marked:
		_gifts_at += (GIFTS + CARDS) * 4


func keep(extra: Dictionary) -> void:
	extra[KEY] = Marshalls.raw_to_base64(bytes)


func first() -> int: ## Of those that wait, or -1.
	for slot: int in GIFTS:
		if kind(slot) != Kind.NONE:
			return slot
	return -1


func kind(slot: int) -> Kind:
	return _kind_in(bytes, _gifts_at + slot * GIFT) if slot >= 0 and _is_there(slot) else Kind.NONE


func data(slot: int) -> PackedByteArray:
	return bytes.slice(_gifts_at + slot * GIFT + DATA_AT, _gifts_at + (slot + 1) * GIFT)


func free_slot(slot: int) -> void:
	bytes.encode_u32(_gifts_at + slot * GIFT, 0)
	_mark(slot, 0)


func pokemon(slot: int) -> Dictionary: ## Empty when it cannot be read.
	return _mon_in(data(slot))


func had(card: int) -> bool:
	return bytes[card / 8] >> card % 8 & 1 != 0


func receive(file: PackedByteArray, day: int) -> Refusal: ## A gift alone or a whole card, on the [param day]th since 2000.
	if file.size() not in [GIFT, CARD] or _kind_in(file, 0) == Kind.NONE or _is_mon(file) and _mon_in(file.slice(DATA_AT, GIFT)).is_empty():
		return Refusal.NOT_A_CARD
	if _kind_in(file, 0) not in HERE[_family]:
		return Refusal.OTHER_GAME
	if file.size() == GIFT:
		return _hand(file)
	var number: int = file.decode_u16(NUMBER_AT)
	var ways: int = file[WAYS_AT]
	var games: int = file.decode_u32(GAMES_AT)
	var is_later: bool = _family != &"diamond" and number >= LATER_GAMES.x and number <= LATER_GAMES.y
	if games != 0 and not is_later and games >> int(Gen4ScriptFlow.VERSIONS[StringName(_data.id)]) & 1 == 0:
		return Refusal.OTHER_GAME
	number &= UNLOCKED
	if ways & ONCE != 0 and had(number):
		return Refusal.HAD_BEFORE
	var refusal: Refusal = _put_card(file, day) if ways & IS_KEPT != 0 else _hand(file)
	if refusal == Refusal.NONE:
		bytes[number / 8] |= 1 << number % 8
	return refusal


func _put_card(file: PackedByteArray, day: int) -> Refusal:
	var cards_at: int = _gifts_at + GIFTS * GIFT
	var place: int = range(CARDS).find_custom(func(card: int) -> bool: return not _is_there(GIFTS + card) or _kind_in(bytes, cards_at + card * CARD) == Kind.NONE)
	if place < 0 or file[WAYS_AT] & IS_HANDED != 0 and _hand(file, place) != Refusal.NONE:
		return Refusal.NO_ROOM
	var at: int = cards_at + place * CARD
	_copy(file, at)
	_mark(GIFTS + place, MARK)
	bytes[at + SHARED_AT] = 0
	bytes.encode_s32(at + DATE_AT, day)
	if file[WAYS_AT] & IS_SHARED == 0:
		bytes[at + SHARES_AT] = 0
	return Refusal.NONE


func _hand(file: PackedByteArray, card: int = -1) -> Refusal: ## [param card] is the one it came with, whose number each layout tells its own way.
	for slot: int in GIFTS:
		if kind(slot) == Kind.NONE:
			var at: int = _gifts_at + slot * GIFT
			var told: int = card + 1 if _is_marked else posmod(card, CARDS + 1)
			_copy(file.slice(0, GIFT), at)
			bytes.encode_u16(at + 2, file.decode_u16(2) & ~3 | told)
			_mark(slot, MARK)
			return Refusal.NONE
	return Refusal.NO_ROOM


func _is_there(slot: int) -> bool:
	return not _is_marked or bytes.decode_u32(MARKS_AT + slot * 4) == MARK


func _mark(slot: int, word: int) -> void:
	if _is_marked:
		bytes.encode_u32(MARKS_AT + slot * 4, word)


func _copy(from: PackedByteArray, at: int) -> void:
	for index: int in from.size():
		bytes[at + index] = from[index]


func _kind_in(from: PackedByteArray, at: int) -> Kind:
	var said: int = from.decode_u16(at)
	return said as Kind if said <= (Kind.PHOTO if _family == &"heartgold" else Kind.MOVIE) else Kind.NONE


func _is_mon(from: PackedByteArray) -> bool:
	return _kind_in(from, 0) in [Kind.POKEMON, Kind.EGG, Kind.MOVIE]


func _mon_in(told: PackedByteArray) -> Dictionary:
	var mon: Variant = Gen4SramMons.new(_data, _family, false).boxed(Gen4SramBlock.new(_data, told, false), 4, Gen4MonCodec.PARTY_SIZE)
	return mon if mon is Dictionary else {}
