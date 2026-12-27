class_name Gen5AbilityRules
extends Gen5BattleIds

## What each ability answers in battle, by [Gen5AbilityPowers], [Gen5AbilityGuards], [Gen5AbilityEntries] and
## [Gen5AbilityReplies].

const USUAL: int = 5
const PRIORITIES: Dictionary = {Ability.STALL: 7, Ability.POISON_TOUCH: 4}

static var _parts: Array[Dictionary] = [Gen5AbilityPowers.rules, Gen5AbilityGuards.rules, Gen5AbilityEntries.rules, Gen5AbilityReplies.rules]


static func of(ability: int) -> Array: ## `[moments, priority]`, or nothing.
	for part: Dictionary in _parts:
		if part.has(ability):
			return [part[ability], PRIORITIES.get(ability, USUAL)]
	return []
