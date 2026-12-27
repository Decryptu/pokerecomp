class_name Gen5Condition
extends RefCounted

## How long a condition lasts (`BattleCondition`), packed in one number, 0 being none: for good, for some
## turns, for as long as another Pokémon stays, or for some turns of its stay.

enum { NONE, PERMANENT, TURNS, WITH_MON, WITH_MON_TURNS }

const BADLY_POISONED: int = 15 ## The turns of a poison that worsens.


static func permanent(count: int = 0, parameter: int = 0) -> int:
	return PERMANENT | count << 3 | parameter << 17


static func turns(count: int, parameter: int = 0) -> int:
	return TURNS | count << 3 | parameter << 17


static func with_mon(mon: int, parameter: int = 0) -> int:
	return WITH_MON | mon << 11 | parameter << 17


static func with_mon_turns(mon: int, count: int) -> int:
	return WITH_MON_TURNS | count << 3 | mon << 11


static func toxic() -> int:
	return permanent(BADLY_POISONED)


static func kind(value: int) -> int:
	return value & 7


static func is_toxic(value: int) -> bool:
	return kind(value) == PERMANENT and value >> 3 & 0xFF == BADLY_POISONED


static func count_of(value: int) -> int: ## Whatever its kind.
	return value >> 3 & 0xFF


static func turns_of(value: int) -> int: ## 0 for one that does not count them.
	return value >> 3 & 0xFF if kind(value) in [TURNS, WITH_MON_TURNS] else 0


static func mon_of(value: int) -> int:
	return value >> 11 & 0x3F if kind(value) in [WITH_MON, WITH_MON_TURNS] else Gen5BattleIds.NOBODY


static func param_of(value: int) -> int:
	return value >> 17 & 0xFFFF


static func with_param(value: int, parameter: int) -> int:
	return value & ~(0xFFFF << 17) | (parameter & 0xFFFF) << 17


static func with_owner(value: int, mon: int) -> int:
	return value & ~(0x3F << 11) | mon << 11 if kind(value) in [WITH_MON, WITH_MON_TURNS] else value


static func flag_of(value: int) -> bool:
	return value >> 33 & 1 != 0


static func with_flag(value: int, on: bool) -> int:
	return value & ~(1 << 33) | int(on) << 33


static func lengthened(value: int, by: int) -> int:
	return value + (by << 3) if turns_of(value) != 0 and turns_of(value) < 8 else value


static func with_turns(value: int, count: int) -> int:
	return value & ~(0xFF << 3) | count << 3 if turns_of(value) < 8 and kind(value) in [TURNS, WITH_MON_TURNS] else value
