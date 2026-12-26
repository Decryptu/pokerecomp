class_name Gen4SlotsRules
extends RefCounted

## The odds and prices of the Game Corner's twelve slot machines, which are of six kinds. Everything
## is drawn in hundredths, a list of chances being tried one after another over the same draw.

enum Symbol { SEVEN, GALACTIC, REPLAY, CHERRY, STONE, PIKACHU, NONE }
const TABLE: StringName = &"slot_machine" ## All of `ov101_021D94D8.c`, one table behind another.
const HUNDRED: int = 100
const MACHINES: Array[int] = [0, 5, 1, 1, 4, 4, 2, 2, 2, 3, 3, 3] ## `sub_0203E484`: what is shuffled every day.
enum At {
	TELLS = 0x000, BONUS_PRICES = 0x018, RED = 0x030, WISH = 0x048, BONUS_WISH = 0x060, PRICES = 0x078, STAYS = 0x090, WHITE = 0x0A8,
	TIRES = 0x0C0, WISHES = 0x0F0, BONUS_WISHES = 0x150, STRIPS = 0x1B0, FRIENDS = 0x2AC, BONUSES = 0x45C, MOODS = 0x60C,
}
const FIRST_MOODS: int = 9
const EASIER: Array[int] = [Symbol.REPLAY, Symbol.STONE] ## Reached from anywhere on the reel when the reels are stopped in order.
const WISH_ORDER: Array[int] = [Symbol.CHERRY, Symbol.PIKACHU, Symbol.STONE, Symbol.REPLAY]
const WISH_BALLS: Dictionary[int, int] = {Symbol.CHERRY: 0, Symbol.REPLAY: 1, Symbol.STONE: 2, Symbol.PIKACHU: 3}
const PLAIN_BALL: int = 4 ## It could mean anything.
const GALACTIC_BONUS: int = 3 ## The first of the six kinds of bonus that wants the other jackpot.
const FULL_MOON: int = 10
const HALF_MOON: int = 5

var kind: int ## Of the machine: 0 is the meanest.
var random: Gen3Random
var stays: int = 0 ## The chance that another round follows this one.
var bonus: int = 0 ## One of six kinds.
var friend: int = 0 ## Who comes out of the ball: Clefairy, Ditto as Clefairy, or a shiny Clefairy.
var _table: PackedByteArray


func _init(table: PackedByteArray, machine_kind: int, draws: Gen3Random) -> void:
	_table = table
	kind = machine_kind
	random = draws


static func kind_of(machine: int, daily: int) -> int: ## The kinds are dealt anew with the day's number.
	var dealt: Array[int] = MACHINES.duplicate()
	var draws := Gen3Random.new()
	draws.value = daily
	for place: int in dealt.size():
		for _again: int in range(place + 1, dealt.size()):
			var other: int = draws.next() % dealt.size()
			var held: int = dealt[place]
			dealt[place] = dealt[other]
			dealt[other] = held
	return dealt[machine]


func _word(at: int, index: int) -> int:
	return _table.decode_u32(at + index * 4)


func _hundredth() -> int:
	return random.next() % HUNDRED


static func pick(chances: Array[int], drawn: int) -> int: ## -1 past the last.
	for index: int in chances.size():
		if drawn < chances[index]:
			return index
		drawn = maxi(drawn - chances[index], 0)
	return -1


func strips() -> PackedInt32Array: ## The symbols of the three reels, 21 each.
	return _table.slice(At.STRIPS, At.FRIENDS).to_int32_array()


func price(symbol: Symbol, in_bonus: bool) -> int:
	return _word(At.BONUS_PRICES if in_bonus else At.PRICES, symbol)


## What the machine lets the player have of the next spin, `{symbol, bonus}`: nothing at all most of the time.
func wish() -> Dictionary:
	if _word(At.WISH, kind) <= _hundredth():
		return {}
	var drawn: int = _hundredth()
	var chances: Array[int] = []
	for index: int in WISH_ORDER.size() * 2 - 1:
		chances.append(_table.decode_u16(At.WISHES + kind * 16 + index * 2))
	var chosen: int = pick(chances, drawn)
	if chosen < 0:
		return {"symbol": Symbol.REPLAY, "bonus": false}
	return {"symbol": WISH_ORDER[chosen / 2], "bonus": chosen % 2 == 0}


func bonus_wish() -> Dictionary: ## Once the friend is out: the jackpot, unless the draw is for something small.
	var drawn: int = _hundredth()
	if _hundredth() >= _word(At.BONUS_WISH, kind):
		return {"symbol": Symbol.GALACTIC if bonus >= GALACTIC_BONUS else Symbol.SEVEN, "jackpot": true}
	var few: int = _word(At.BONUS_WISHES, kind * 4)
	var some: int = _word(At.BONUS_WISHES, kind * 4 + 1)
	var chosen: int = pick([few, some, some], drawn)
	return {"symbol": WISH_ORDER[chosen] if chosen >= 0 else Symbol.REPLAY}


func tells() -> bool: ## Whether the ball that falls is the one its prize has.
	return _hundredth() < _word(At.TELLS, kind)


func draw_bonus() -> void: ## `ov101_021D4210` and `ov101_021D42D0`
	var drawn: int = _hundredth()
	var row: int = At.BONUSES + kind * 6 * 12
	var chances: Array[int] = []
	for index: int in 6:
		chances.append(_word(row, index * 3))
	var chosen: int = pick(chances, drawn)
	chosen = 5 if chosen < 0 else chosen
	bonus = _word(row, chosen * 3 + 1)
	stays = _word(At.STAYS, bonus)
	row = At.FRIENDS + (kind * 3 + _word(row, chosen * 3 + 2)) * 3 * 8
	chosen = pick([_word(row, 0), _word(row, 2), _word(row, 4)], _hundredth())
	friend = _word(row, chosen * 2 + 1) if chosen >= 0 else 1


func goes_on() -> bool:
	return _hundredth() < stays


func white_flash() -> bool: ## Another round for certain.
	return _hundredth() < _word(At.WHITE, kind)


func red_flash() -> bool: ## A game better lost: winning it tires the friend.
	return _hundredth() < _word(At.RED, kind)


func tire(won_red: bool) -> void: ## `ov101_021D44FC`
	var drawn: int = _hundredth()
	var chosen: int = 0 if won_red else pick([_word(At.TIRES, kind * 2), _word(At.TIRES, kind * 2 + 1)], drawn)
	stays = maxi(stays - [HALF_MOON * 2, HALF_MOON, 0][chosen], 0)


func mood() -> int: ## After a round: 0 the friend stays, 1 it goes and another comes, 2 the moon shines on it.
	var drawn: int = _hundredth()
	for index: int in FIRST_MOODS:
		var row: int = At.MOODS + (kind * FIRST_MOODS + index) * 16
		if stays >= _word(row, 0):
			return [1, 0, 2][pick([_word(row, 1), _word(row, 2)], drawn)]
	return 0
