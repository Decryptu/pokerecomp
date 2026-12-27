class_name Gen5ItemRules
extends Gen5BattleIds

## What each held item answers in battle, by [Gen5ItemBoosts] and [Gen5ItemUses].


static func of(item: int) -> Dictionary:
	return Gen5ItemBoosts.rules.get(item, Gen5ItemUses.rules.get(item, {}))
