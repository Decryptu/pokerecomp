class_name Gen5PassPowers
extends RefCounted
## The Pass Powers at work, one for each effect. They last some minutes of play and no save keeps them.

enum Effect {
	MORE_WILD, FEWER_WILD, HATCH, BEFRIEND, BARGAIN, HEAL, RESTORE_PP, MORE_EXP, LESS_EXP, PRIZE_MONEY, CAPTURE, UNUSED_11, UNUSED_12, EXPLORING, GROTTO, LUCKY
}
enum Access { NONE, NEAR, OPEN } ## To receiving a power from the Entree.
const NEAR_LEVELS: int = 3 ## How many more it may ask for and still be listed.
const DOWNLOADED: int = 0xFE ## Such a level, or the one after it, no Entree reaches.
const HELD: String = "powers" ## In [member Gen4State.extra].
const MOST_HELD: int = 3
const ROW: int = 12 ## `{levels: u8 × 2, price, name, text, value: u16, effect, minutes: u8}`
const STEPS_A_MINUTE: int = 1800
const OPPOSITES: Dictionary[Effect, Effect] = {
	Effect.MORE_WILD: Effect.FEWER_WILD, Effect.FEWER_WILD: Effect.MORE_WILD, Effect.MORE_EXP: Effect.LESS_EXP, Effect.LESS_EXP: Effect.MORE_EXP,
}
const EXPLORING: Array[int] = [10, 15, 20] ## Per cent more, by the power's level.
const GROTTO: Array[int] = [10, 20, 30, 50]
const EVERYTHING: int = 999
const LUCKIEST: int = 3
const SCRIPTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 10425, Gen5Layout.SECOND: 10435}
const PASS_ORB: int = 575
const LAST: int = 0x27
const ALL_HEALED: int = 16 ## The words that the sequels have for [constant LAST].

var active: Dictionary[int, Dictionary] = {} ## Effect to `{number, left, value}`; one with nothing left stays until [method take_spent].
var _rows: PackedByteArray


func _init(files: Gen4Files) -> void:
	_rows = files.member(&"pass_powers")


func count() -> int:
	return _rows.size() / ROW


func row(number: int) -> Dictionary:
	var at: int = number * ROW
	return {
		"levels": [_rows[at], _rows[at + 1]], "price": _rows.decode_u16(at + 2), "name": _rows.decode_u16(at + 4), "text": _rows.decode_u16(at + 6),
		"value": _rows.decode_u16(at + 8), "effect": _rows[at + 10], "minutes": _rows[at + 11],
	}


func access(number: int, levels: Array) -> Access: ## `CheckPassPowerUnlocked`
	var asks: Array = row(number).levels
	var short := Vector2i(maxi(int(asks[0]) - int(levels[0]), 0), maxi(int(asks[1]) - int(levels[1]), 0))
	if int(asks[0]) >= DOWNLOADED or mini(short.x, short.y) > 0 or maxi(short.x, short.y) > NEAR_LEVELS:
		return Access.NONE
	return Access.OPEN if short == Vector2i.ZERO else Access.NEAR


static func held(state: Gen4State) -> Array: ## The numbers of those received.
	return state.extra.get_or_add(HELD, [])


func open_ones(levels: Array) -> Array:
	return range(count()).filter(func(number: int) -> bool: return access(number, levels) == Access.OPEN)


func start(number: int) -> void:
	if number < 0 or number >= count():
		return
	var power: Dictionary = row(number)
	active[power.effect] = {"number": number, "left": int(power.minutes) * STEPS_A_MINUTE, "value": power.value}
	if OPPOSITES.has(power.effect):
		active.erase(OPPOSITES[power.effect])


func use(field: Gen5Field, number: int, bought: bool = true) -> void: ## `EventPassPowerActivate_Create`
	start(number)
	Gen5Counts.tally(field, Gen5Counts.Id.POWERS)
	var power: Dictionary = row(number)
	var healed: int = heal(field.data, field.state.party)
	if bought:
		Gen4Bag.remove(field.data, field.state, PASS_ORB, int(power.price))
	field.run_script(SCRIPTS[field.family])
	field.host.give([number, ALL_HEALED if number == LAST and field.family == Gen5Layout.SECOND else int(power.effect), int(bought)] as Array[int])
	if healed >= 0:
		field.host.names[1] = String(field.state.party[healed].nickname)


func step() -> void:
	for power: Dictionary in active.values():
		power.left = maxi(int(power.left) - 1, 0)


func take_spent() -> int: ## A power whose time is over, which ends now, or -1.
	for effect: int in active:
		if active[effect].left == 0:
			var number: int = active[effect].number
			active.erase(effect)
			return number
	return -1


func value(effect: Effect) -> int: ## -1 without such a power.
	return int(active[effect].value) if active.has(effect) else -1


func share(effect: Effect, amount: int) -> int: ## [param amount] by the power's percentage.
	return amount * int(active[effect].value) / 100 if active.has(effect) else amount


func wild_rate(rate: int) -> int:
	return mini(share(Effect.FEWER_WILD, share(Effect.MORE_WILD, rate)), 100) if active.has(Effect.MORE_WILD) or active.has(Effect.FEWER_WILD) else rate


func experience(amount: int) -> int:
	return share(Effect.LESS_EXP, share(Effect.MORE_EXP, amount))


func friendship() -> int: ## What it adds to every gain.
	return int(active[Effect.BEFRIEND].value) if active.has(Effect.BEFRIEND) else 0


func phenomenon_chance(chance: int) -> int:
	return _more(chance, Effect.EXPLORING, EXPLORING)


func phenomenon_steps(steps: int) -> int: ## Between two tries.
	return steps / 2 if value(Effect.EXPLORING) == EXPLORING.size() - 1 else steps


func grotto_chance(chance: int) -> int:
	return _more(chance, Effect.GROTTO, GROTTO)


func grotto_rolls() -> int: ## Until one has a Pokémon.
	return 3 if value(Effect.GROTTO) in range(GROTTO.size()) else 1


func _more(chance: int, effect: Effect, by_level: Array[int]) -> int:
	var level: int = value(effect)
	return mini(chance + by_level[level], 100) if level >= 0 and level < by_level.size() else chance


func luck() -> int: ## 0 to 3.
	var level: int = value(Effect.LUCKY)
	return level if level in range(LUCKIEST + 1) else 0


func shiny_rolls(rolls: int) -> int:
	return rolls + int(value(Effect.LUCKY) == LUCKIEST)


func heal(data: GameData, party: Array[Dictionary]) -> int: ## The healing powers are used up at once. Returns the place of the Pokémon they healed, or -1.
	var place: int = party.find_custom(func(mon: Dictionary) -> bool: return not mon.get("egg", false) and int(mon.hp) > 0)
	if place < 0:
		return -1
	if active.has(Effect.HEAL):
		if value(Effect.HEAL) == EVERYTHING:
			for mon: Dictionary in party:
				Gen5Mon.heal(data, mon)
		else:
			party[place].hp = mini(int(party[place].hp) + value(Effect.HEAL), int(party[place].stats[0]))
		active.erase(Effect.HEAL)
		return place
	if active.has(Effect.RESTORE_PP):
		for slot: int in party[place].moves.size():
			party[place].pp[slot] = mini(int(party[place].pp[slot]) + value(Effect.RESTORE_PP), Gen5Mon.slot_max_pp(data, party[place], slot))
		active.erase(Effect.RESTORE_PP)
		return place
	return -1
