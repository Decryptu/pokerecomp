class_name Gen5MoveGoods
extends Gen5BattleIds

## The moves that move held items about (`hand_waza.c`).

static var rules: Dictionary = {
	Move.KNOCK_OFF: {ON_DAMAGE_END_2: _knock_off}, Move.THIEF: {ON_DAMAGE_PROCESS_START: _thief_looks, ON_DAMAGE_END_2: _thief},
	Move.COVET: {ON_DAMAGE_PROCESS_START: _thief_looks, ON_DAMAGE_END_2: _thief}, Move.TRICK: {ON_UNCATEGORIZED_MOVE: _trick},
	Move.SWITCHEROO: {ON_UNCATEGORIZED_MOVE: _trick}, Move.RECYCLE: {ON_UNCATEGORIZED_MOVE: _recycle}, Move.PLUCK: {ON_DAMAGE_END_2: _pluck},
	Move.BUG_BITE: {ON_DAMAGE_END_2: _pluck}, Move.INCINERATE: {ON_DAMAGE_REACTION: _incinerate}, Move.BESTOW: {ON_UNCATEGORIZED_MOVE: _bestow},
	Move.NATURAL_GIFT: {
		ON_CHECK_MOVE_FAIL_LATE: _natural_gift_fails, ON_GET_MOVE_PARAM: _natural_gift, ON_MOVE_BASE_POWER: _natural_gift_power,
		ON_MOVE_EXECUTE_END: _natural_gift_eats,
	},
	Move.FLING: {
		ON_CHECK_MOVE_FAIL_LATE: _fling_fails, ON_MOVE_BASE_POWER: _fling_power, ON_DAMAGE_PROCESS_START: _fling, ON_DAMAGE_REACTION: _fling_lands,
		ON_MOVE_EXECUTE_END: _fling_ends,
	},
}


static func _knock_off(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[e.targets[0]].item != 0 and not b.cannot_trade(mon, e.targets[0]):
		b.set_item(mon, e.targets[0], 0, [b.SET, 0x41A, mon, e.targets[0], b.mons[e.targets[0]].item])


static func _thief_looks(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		hook.work[0] = int(b.mons[mon].item != 0)


static func _thief(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.mons[mon].item != 0 or hook.work[0] != 0 or e.targets[0] == NOBODY:
		return
	var target: int = e.targets[0]
	if b.mons[target].item != 0 and not b.cannot_trade(mon, target):
		if b.swap_items(mon, target, [[b.SET, 0x421, mon, target, b.mons[target].item]]):
			b.set_anim_index(1)


static func _trick(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.is_wild_foe(mon):
		return
	var own: Gen5Battler = b.mons[mon]
	var target: Gen5Battler = b.mons[e.targets[0]]
	if own.item == 0 and target.item == 0 or _is_bound(b, own, target):
		return
	var texts: Array = [[b.SET, 0x2AA, mon]]
	if own.item != 0:
		texts.append([b.SET, 0x2AD, target.id, own.item])
	if target.item != 0:
		texts.append([b.SET, 0x2AD, mon, target.item])
	b.swap_items(mon, target.id, texts)


static func _is_bound(b: Gen5Battle, own: Gen5Battler, target: Gen5Battler) -> bool: ## Whether either holds a mail, or what a form of one of them comes from.
	for number: int in [own.item, target.item]:
		if number != 0 and (Gen4Bag.is_mail(b.data, number) or b.must_keep(own, number) or b.must_keep(target, number)):
			return true
	return false


static func _recycle(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var item: int = b.mons[mon].used_item
	if e.attacker == mon and b.mons[mon].item == 0 and item != 0:
		b.set_item(mon, mon, item, [b.SET, 0x2DD, mon, item], NOBODY, [mon])


static func _pluck(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var berry: int = b.mons[e.targets[0]].item if e.attacker == mon and e.targets[0] != NOBODY else 0
	if b.is_berry(berry) and b.set_item(mon, e.targets[0], 0, [b.SET, 0x308, mon, berry]):
		b.use_as_own(mon, berry, mon)


static func _incinerate(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.substitute == 0 and b.is_berry(b.mons[e.defender].item):
		b.set_item(mon, e.defender, 0, [b.SET, 0x454, e.defender, b.mons[e.defender].item])


static func _bestow(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var item: int = b.mons[mon].item
	var target: Gen5Battler = b.mons[e.targets[0]]
	if item != 0 and target.item == 0 and not _is_bound(b, b.mons[mon], target):
		b.set_item(mon, mon, 0)
		b.set_item(mon, target.id, item, [b.SET, 0x457, target.id, mon, item])


static func _worth(b: Gen5Battle, mon: int, what: String) -> int: ## Of what it holds.
	return b.item(b.mons[mon].item)[what] if b.mons[mon].item != 0 else 0


static func _natural_gift_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and (not b.can_use_item(b.mons[mon]) or _worth(b, mon, "natural_gift_power") == 0):
		e.claim(&"cause", b.NO_REASON)


static func _natural_gift(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].item != 0:
		e.claim(&"type", mini(_worth(b, mon, "natural_gift_type"), Type.NONE))


static func _natural_gift_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"power", _worth(b, mon, "natural_gift_power"))


static func _natural_gift_eats(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.consume_item(mon, [], true)


static func _fling_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and (_worth(b, mon, "fling_power") == 0 or not b.can_use_item(b.mons[mon]) or b.must_keep(b.mons[mon], b.mons[mon].item)):
		e.claim(&"cause", b.NO_REASON)


static func _fling_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"power", _worth(b, mon, "fling_power"))


static func _fling(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].item != 0:
		b.announce([b.SET, 0x30B, mon, b.mons[mon].item])


static func _fling_lands(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	var item: int = b.mons[mon].item
	if e.attacker != mon or item == 0:
		return
	var does: bool = _worth(b, mon, "fling_effect") != 0
	b.consume_item(mon, [], true)
	hook.work[0] = 1
	if e.substitute == 0 and e.blocked == 0 and does:
		b.use_as_own(e.defender, item, mon)


static func _fling_ends(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] == 0 and b.mons[mon].item != 0:
		b.consume_item(mon, [], true)
