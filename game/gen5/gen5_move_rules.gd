class_name Gen5MoveRules
extends Gen5BattleIds

## What a move answers to, looked for in the files that share them out.


static func of(move: int) -> Dictionary:
	for rules: Dictionary in [Gen5MovePowers.rules, Gen5MoveEffects.rules, Gen5MoveGoods.rules, Gen5MoveWaits.rules, Gen5MovePlaces.rules, Gen5MoveCalls.rules]:
		if rules.has(move):
			return rules[move]
	return {}
