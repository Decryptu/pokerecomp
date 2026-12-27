class_name Gen4FieldShowsTalk
extends RefCounted

## What HeartGold's Pokémon behind the player does when it is spoken to (`Task_FollowMonInteract`). Rules tell what
## goes with its state and with where it stands, each with a chance; the first that holds names a reaction: up to
## five steps of a motion, a feeling, a line and a wait, and then what comes of it.

const RULES: StringName = &"a/2/2/0" ## Those of any place, then a member for each place name.
const REACTIONS: StringName = &"a/2/2/1"
const MOTIONS: StringName = &"a/2/2/2"
const SIZES: StringName = &"a/2/3/1" ## A byte for each species.
const RULE: int = 20 ## Bytes.
const FIRST: int = 12 ## Of the rules of any place, those that go before the place's own.
const STEPS: int = 5
const STEP: int = 8
const AFTER: int = STEPS * STEP
const NO_MOTION: int = 0xFFFF
const ENDS: int = 0xFF
const CRY: int = 2379 ## `SEQ_SE_END` and one; the next is the cry of a weak one.
const LINES: int = 265 ## The bank of what it does, and that of what it gives.
const GIFTS: int = 40
enum Gift { FOUND = 0x20, LEFT_BEHIND = 0x5F, LEAF = 0x61, SPARE_LEAF = 0x62 }
const LEAF_FLAG: int = 0x99C
const FEELINGS: int = 14
const DEEP: Array[int] = [0x46, 0x71, 0x72] ## `sub_0205BB04`: where no feeling is seen.
const BOULDER: int = 0x54 ## The first of three things that are nobody.
const NOTHING_HELD: int = 8
const ANYTHING_HELD: int = 9
const ILL: int = 7

# How the rules count what is told of the Pokémon.
const NATURES: Array[int] = [4, 5, 4, 4, 1, 4, 3, 2, 1, 2, 5, 6, 3, 1, 1, 3, 6, 3, 5, 6, 2, 2, 1, 3, 6]
const TYPES: Array[int] = [1, 7, 10, 8, 9, 13, 12, 14, 17, 0, 2, 3, 5, 4, 11, 6, 15, 16]
const POCKETS: Array[int] = [4, 2, 1, 7, 6, 5, 3]
const HEALTH: Array[int] = [100, 75, 50, 25] ## Percent, at least.
const ILLS: Array[Vector2i] = [Vector2i(0x88, 5), Vector2i(7, 8), Vector2i(0x10, 2), Vector2i(0x20, 3), Vector2i(0x40, 4)] ## The bits of its status.
const ATHLETES: Array[Vector2i] = [
	Vector2i(Gen4Performance.Stat.POWER, 1), Vector2i(Gen4Performance.Stat.SPEED, 2), Vector2i(Gen4Performance.Stat.JUMP, 4), Vector2i(Gen4Performance.Stat.STAMINA, 3),
	Vector2i(Gen4Performance.Stat.SKILL, 5),
]
const WAYS: Array[int] = [3, 4, 2, 1] ## By [enum Gen4Object.Way].
const WEATHERS: Dictionary[int, int] = {0: 1, 1: 3}
const MOODS: Array[Vector2i] = [ ## `ov02_02250628`: from and to, by a rule's number from 1.
	Vector2i(127, 127), Vector2i(100, 126), Vector2i(50, 99), Vector2i(30, 49), Vector2i(-29, 29), Vector2i(-49, -30), Vector2i(-126, -50), Vector2i(-127, -127),
	Vector2i(0, 127), Vector2i(-127, -1),
]
const FRIENDSHIPS: Array[Vector2i] = [ ## `ov02_02250594`
	Vector2i(255, 255), Vector2i(200, 254), Vector2i(150, 199), Vector2i(90, 149), Vector2i(60, 89), Vector2i(30, 59), Vector2i(1, 29), Vector2i(0, 0),
	Vector2i(90, 255), Vector2i(0, 59),
]
const SPANS: Array[Vector2i] = [Vector2i(0, 19), Vector2i(0, 130), Vector2i(140, 149), Vector2i(160, 255), Vector2i(220, 255)] ## `ov02_022506D4`: sizes, for the numbers from 250.
const FIRST_SPAN: int = 250

var _field: Gen4Field
var _mon: Dictionary
var _now: Dictionary = {} ## What the rules ask about, in their own numbers.


func _init(field: Gen4Field) -> void:
	_field = field
	_mon = field.follower.who_leads()


func talk() -> void:
	if _field.follower.body() == null:
		return
	_look_at_it()
	_look_around()
	var number: int = _choose()
	await _field.ticked
	while number > 0:
		number = await _react(_field.files.member(REACTIONS, number - 1))


func _look_at_it() -> void: ## `ov02_0224F324`
	var item: int = int(_mon.get("item", 0))
	var share: int = 100 * int(_mon.hp) / maxi(int(_mon.stats[0]), 1)
	var status: int = int(_mon.get("status", 0))
	var ills: Array = ILLS.filter(func(ill: Vector2i) -> bool: return status & ill.x != 0)
	_now = {
		"held": NOTHING_HELD if item == 0 else POCKETS[mini(int(_field.data.item(item).get("pocket", 0)), POCKETS.size() - 1)],
		"health": 1 + HEALTH.filter(func(least: int) -> bool: return share < least).size(), "status": 1 if ills.is_empty() else ills[0].y,
		"types": Gen4Mon.types(_field.data, _mon).map(func(type: int) -> int: return TYPES[_field.data.type_like(type)]), "nature": NATURES[Gen4Mon.nature(_mon)],
		"gender": 1 if Gen4Mon.gender(_field.data, _mon) == 0 else 2, "friendship": int(_mon.get("friendship", 0)), "mood": int(_mon.get("mood", 0)),
		"leaves": int(_mon.get("leaves", 0)), "size": _field.files.member(SIZES)[int(_mon.species) - 1], "athlete": _best_at(),
	}


func _best_at() -> int: ## `ov02_0224F6AC`
	var stars: Array[Dictionary] = Gen4Performance.stars(_field.data, _mon, int(_field.clock.now.call().get("day", 1)), _mon.get("aprijuice", []))
	var best: Vector2i = ATHLETES[0]
	for stat: Vector2i in ATHLETES:
		if int(stars[stat.x].stars) > int(stars[best.x].stars):
			best = stat
	return best.y


func _look_around() -> void: ## `ov02_0224F4BC` to `ov02_0224F728`
	var here: Gen4Object = _field.follower.body()
	var tile: int = _field.ground.behaviour(here.tile.x, here.tile.z)
	_now.merge({
		"tile": tile, "wild": 1 if _field.ground.tiles.wild(tile) else 2, "people": mini(_field.crowd.list.filter(_is_near).size(), 5),
		"hidden": mini(_field.events.signs.filter(_is_hidden).size(), 4), "weather": WEATHERS.get(_field.weather, 0), "time": _field.clock.part() + 1,
		"map": _field.map + 1, "way": WAYS[here.facing],
	})


func _is_near(who: Gen4Object) -> bool:
	var apart: Vector3i = (who.tile - _field.player.body.tile).abs()
	return apart.x <= 1 and apart.z <= 1 and not who.id in [Gen4Object.PLAYER, Gen4Object.MATE] and not who.gfx in range(BOULDER, BOULDER + 3)


func _is_hidden(row: Dictionary) -> bool:
	return row.kind == Gen4Events.SignKind.HIDDEN_ITEM and not _field.state.flag(_field.scripts.hidden_item_flag(row.script))


func _choose() -> int: ## `ov02_0224EF94`: the reaction's number, 0 when no rule holds.
	var any: PackedByteArray = _field.files.member(RULES)
	var own: PackedByteArray = _field.files.member(RULES, int(_field.header["label"]) + 1)
	for rules: PackedByteArray in [any.slice(0, FIRST * RULE), own, any.slice(FIRST * RULE)]:
		for at: int in range(0, rules.size() - RULE + 1, RULE):
			var rule: PackedByteArray = rules.slice(at, at + RULE)
			if rule.decode_u16(10) >> 6 != 0 and _holds(rule):
				return rule.decode_u16(10) >> 6
	return 0


func _holds(rule: PackedByteArray) -> bool: ## `ov02_0224F108`; 0 asks for nothing.
	if _field.state.random.next() % 100 >= rule[17]:
		return false
	var flag: int = rule.decode_u16(18)
	return (flag == 0 or _field.state.flag(flag)) and _is_so(rule) and _may_be(rule)


func _is_so(rule: PackedByteArray) -> bool:
	var asked: Dictionary[String, int] = {
		"health": rule[0], "nature": rule[2] & 7, "gender": rule[2] >> 3 & 3, "athlete": rule[4] >> 5, "wild": rule[5], "weather": rule.decode_u16(8) & 7,
		"way": rule.decode_u16(8) >> 13, "people": rule[10] & 7, "time": rule[10] >> 3 & 7, "map": rule.decode_u16(12), "tile": rule.decode_u16(14), "hidden": rule[16] >> 5,
	}
	return asked.keys().all(func(what: String) -> bool: return asked[what] in [0, _now[what]])


func _may_be(rule: PackedByteArray) -> bool: ## What a rule can ask for in more than one way. Two bits it has for a level never hold.
	var held: int = rule[3] & 31
	var status: int = rule[2] >> 5
	var type: int = rule[4] & 31
	return (
		(held in [0, _now.held] or held == ANYTHING_HELD and _now.held != NOTHING_HELD)
		and (status in [0, _now.status] or status == ILL and _now.status > 1)
		and (type == 0 or type in _now.types)
		and rule[16] & 0x1E == 0
		and _within(MOODS, rule[1] & 15, _now.mood)
		and _within(FRIENDSHIPS, rule[1] >> 4, _now.friendship)
		and (rule[6] in [0, _now.size] if rule[6] < FIRST_SPAN else _within(SPANS, rule[6] - FIRST_SPAN + 1, _now.size))
		and (rule[7] == 0 or _now.leaves >> rule[7] - 1 & 1 == 0)
	)


static func _within(spans: Array[Vector2i], number: int, value: int) -> bool:
	return number == 0 or number <= spans.size() and value >= spans[number - 1].x and value <= spans[number - 1].y


func _react(row: PackedByteArray) -> int: ## `ov02_0224F8FC`: the reaction to what the player answers, 0 for none.
	var steps: Array = range(0, AFTER, STEP)
	var end: int = steps.find_custom(func(at: int) -> bool: return row.decode_u16(at) == NO_MOTION)
	steps = steps if end < 0 else steps.slice(0, end)
	var asks: bool = row.decode_u32(AFTER) != 0
	for at: int in steps:
		if row.decode_u16(at) != 0:
			await _move(_field.files.member(MOTIONS, row.decode_u16(at) - 1), row.decode_u16(at + 4))
		if row[at + 6] in range(1, FEELINGS + 1) and not _now.tile in DEEP:
			await _field.follower.feel(row[at + 6] - 1)
		if row.decode_u16(at + 2) != 0:
			await _tell(_field.line(LINES, row.decode_u16(at + 2) - 1), _names(), asks and at == steps[-1])
		if row[at + 7] != 0:
			await _field.wait(row[at + 7])
		await _field.ticked
	_field.follower.please(row.decode_s8(AFTER + 9))
	_mon["friendship"] = clampi(int(_mon.get("friendship", 0)) + row.decode_s8(AFTER + 8), 0, 255)
	if asks:
		var yes: bool = await _field.ask({"kind": "yes_no"}) == 1
		_field.put({"kind": "close_box"})
		return row.decode_u16(AFTER + (4 if yes else 6))
	if row[AFTER + 10] != 0:
		await _give(row[AFTER + 10] - 1)
	elif row[AFTER + 11] != 0:
		await _give_leaf(1 << row[AFTER + 11] - 1)
	return 0


func _move(motion: PackedByteArray, sound: int) -> void: ## `ov02_02250004`: the picture goes by so many pixels from where it was, and is back at the end.
	var here: Gen4Object = _field.follower.body()
	var way: int = here.facing
	await _field.ticked
	for at: int in range(0, motion.size(), STEP):
		if motion[at + 1] == ENDS:
			break
		var up: int = 0 if here.data[0] in Gen4FieldFollower.DIGGERS else motion.decode_s8(at + 3)
		here.nudge += Vector3i(motion.decode_s8(at + 2), up, motion.decode_s8(at + 4)) * Gen4Object.UNIT
		if motion[at + 5] != 0:
			_sound(sound)
		if motion[at] != 0:
			here.face(motion[at] - 1)
		await _field.wait(maxi(motion[at + 1], 1))
	here.nudge = Vector3i.ZERO
	here.face(way)
	await _field.ticked


func _sound(id: int) -> void: ## `ov02_0224FDF8`
	if id >= CRY:
		var how: Gen4AudioCries.Way = Gen4AudioCries.Way.NORMAL if id == CRY else Gen4AudioCries.Way.PINCH
		_field.put({"kind": "cry", "species": int(_mon.species), "form": int(_mon.form), "variation": how})
	elif id != 0:
		_field.sound(id)


func _tell(line: String, names: Dictionary, stays: bool = false) -> void:
	_field.put({"kind": "open_box"})
	await _field.ask({"kind": "say", "text": Gen4Text.filled(line, names)})
	if stays:
		return
	while _field.sounds(&"fanfare") or not (_field.pad.hit(PokeButton.A) or _field.pad.hit(PokeButton.B)):
		await _field.ticked
	_field.put({"kind": "close_box"})


func _names() -> Dictionary: ## `FollowMon_PlaceholdersSet`
	return {
		0: _mon.get("nickname", ""), 1: _field.data.species(int(_mon.species)).get("name", ""), 2: _field.state.player_name,
		3: _named(&"locations", int(_field.header["label"])), 4: _field.data.item_name(int(_mon.get("item", 0))),
	}


func _named(what: StringName, number: int) -> String:
	return (_field.scripts.helper(Gen4ScriptNames) as Gen4ScriptNames).of(what, number)


func _give(accessory: int) -> void: ## For the Fashion Case, unless it holds one already.
	var goods: Gen4ScriptGoods = _field.scripts.helper(Gen4ScriptGoods) as Gen4ScriptGoods
	if not goods.fits(accessory, 1):
		await _tell(_field.line(GIFTS, Gift.LEFT_BEHIND), {0: _field.state.player_name, 1: _named(&"accessories_with_articles", accessory)})
		return
	goods.cmd_add_accessory(null, [accessory, 1])
	_field.put({"kind": "fanfare", "id": &"SEQ_ME_ACCE"})
	await _tell(_field.line(GIFTS, Gift.FOUND), {0: _field.state.player_name, 1: _named(&"accessories", accessory)})


func _give_leaf(leaf: int) -> void:
	var has: bool = _now.leaves & leaf != 0
	if not has:
		_field.state.set_flag(LEAF_FLAG, true)
		_mon["leaves"] = _now.leaves | leaf
		_field.put({"kind": "fanfare", "id": &"SEQ_ME_ACCE"})
	await _tell(_field.line(GIFTS, Gift.SPARE_LEAF if has else Gift.LEAF), {0: _field.state.player_name, 1: _mon.get("nickname", "")})
