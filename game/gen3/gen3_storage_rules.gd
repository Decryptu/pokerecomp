class_name Gen3StorageRules
extends RefCounted # Which Pokémon the PC may take out of the party or let go.

const FIRST_MAIL: int = 121
const LAST_MAIL: int = 132
const SURF: int = 57
const DIVE: int = 291
const STRENGTH: int = 70
const ROCK_SMASH: int = 249
const LEAGUE_MOVES: Dictionary = {[16, 10]: [STRENGTH, ROCK_SMASH], [16, 14]: [STRENGTH, ROCK_SMASH]} # `sRestrictedReleaseMoves`' two Emerald floors.
const FEWEST_LEFT: int = 3


static func is_mail(item: int) -> bool:
	return item >= FIRST_MAIL and item <= LAST_MAIL


static func can_fight(mon: Dictionary) -> bool:
	return not mon.is_empty() and not bool(mon.get("egg", false)) and int(mon.get("hp", 0)) > 0


static func others_can_fight(party: Array[Dictionary], but: int) -> bool: # `CountPartyAliveNonEggMonsExcept`.
	return range(party.size()).any(func(slot: int) -> bool: return slot != but and can_fight(party[slot]))


static func _usable(held: Dictionary, party: Array[Dictionary], storage: Gen3Storage) -> int: # `AtLeastThreeUsableMons`: an egg counts in the party but not in a box.
	var count: int = party.size() + int(not held.is_empty())
	for box: Array in storage.boxes:
		count += box.filter(func(mon: Dictionary) -> bool: return not mon.is_empty() and not bool(mon.get("egg", false))).size()
	return count


static func can_release(mon: Dictionary, engine: StringName, held: Dictionary, party: Array[Dictionary], storage: Gen3Storage, map: Array) -> bool: # `InitCanReleaseMonVars` and `RunCanReleaseMon`: the last Pokémon knowing a move the player may be stranded without comes back.
	var all: Array = [held] + party
	for box: Array in storage.boxes:
		all.append_array(box)
	all = all.filter(func(other: Dictionary) -> bool: return not other.is_empty())
	if engine == &"emerald" and _usable(held, party, storage) < FEWEST_LEFT:
		return false
	var needed: Array = [SURF, DIVE]
	if engine == &"emerald":
		needed += LEAGUE_MOVES.get(map.map(func(part: Variant) -> int: return int(part)), [])
	needed = needed.filter(func(move: int) -> bool: return move in (mon["moves"] as Array))
	for other: Dictionary in all:
		if not is_same(other, mon):
			needed = needed.filter(func(move: int) -> bool: return not move in (other["moves"] as Array))
	return needed.is_empty()
