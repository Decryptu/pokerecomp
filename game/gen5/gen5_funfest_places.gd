class_name Gen5FunfestPlaces
extends RefCounted
## What a Funfest Mission lays out in the zones (`funfest_mission_*.c`): people, things that sparkle and Pokémon in Hidden Grottoes.

enum Task { LOST_CHILD, WANTS_ITEM, EXCHANGE, SALE, JANKEN, QUIZ, BATTLE, GIFT, NAME }

const ANY_PLACE: int = 4 ## Kinds of sign: for things and people,
const PEOPLE_PLACE: int = 5 ## or for people alone.
const MOST_PLACES: int = 20
const STAGES: int = 6
const REMEMBERED: int = 6 ## Zones.
const FIRST_ID: int = 236
const MOST_PEOPLE: int = 4
const SPARKLE_SCRIPT: int = 0x2A21
const PEOPLE_SCRIPT: int = 0x2A22
const TURNS_ABOUT: int = 2
const CROWDS_AT: int = 0xA8 ## In `funfest_people`: by pattern and a draw of 8.
const PERSON: int = 4
const SETS_AT: int = 0x11C
const LAST_SET: int = 8 ## Whose people come first.
const SALE_WEIGHTS_AT: int = 0x30
const FIGHTS_AT: int = 0x54
const GIFTS_AT: int = 0x78
const WANTED_AT: int = 0xE0
const WANTED: int = 30
const EXCHANGES_AT: int = 0x164
const SALES_AT: int = 0x1F4
const RARE_LIST: int = 3
const SPARKLES: int = 17 ## Lists of six things, after the numbers by pattern.
const SPARKLES_AT: int = 56
const GROTTOES: int = 20
const QUIZ_FILE: int = 20
const MOST_SPECIES: int = 0x500 ## Bytes.

var zones: Array[Dictionary] = [] ## `{zone, gone}`: where the player was last, and which of the things there are no more.
var lying: Array[Dictionary] = [] ## Here: a sign with `item` and `index`.
var grottoes: Array[Dictionary] = [] ## `{which, species, form, female, here, open}`
var _field: Gen5Field
var _missions: WeakRef


func _init(field: Gen5Field, missions: RefCounted) -> void:
	_field = field
	_missions = weakref(missions)


func _on() -> Dictionary:
	return (_missions.get_ref() as Gen5Funfest).on


func forget() -> void: ## Another mission begins.
	zones.clear()
	lying.clear()
	grottoes.clear()
	if _on().kind == Gen5Funfest.Kind.ERRANDS and _on().target == Gen5Funfest.Event.GROTTO - Gen5Funfest.Event.BELL and _on().variant != 0:
		_fill_grottoes()


static func random(seed_value: int, skip: int) -> Gen5Random: ## `FunfestMission_InitRand`
	var out := Gen5Random.new()
	out.value = seed_value << 32 | seed_value
	for _turn: int in skip % 256:
		out.next()
	return out


static func draw(dice: Gen5Random, limit: int, but: Array[int] = []) -> int:
	var out: int = dice.below(limit)
	while out in but:
		out = dice.below(limit)
	return out


func _dice() -> Gen5Random: ## A zone and its twin of another season or version have the same.
	var twins: PackedByteArray = Gen5Tables.of(_field.files, &"funfest_twins")
	var zone: int = _field.zone
	for at: int in range(0, twins.size(), 4):
		if twins.decode_u16(at) == _field.zone:
			zone = twins.decode_u16(at + 2)
	return random(_on().seed, zone)


func enter_zone() -> void:
	lying.clear()
	match _on().kind:
		Gen5Funfest.Kind.SPARKLES:
			_lay_out()
		Gen5Funfest.Kind.PEOPLE:
			_send_people()


func _here() -> Dictionary:
	for known: Dictionary in zones:
		if known.zone == _field.zone:
			return known
	if not zones.is_empty() and zones.back().gone.is_empty():
		zones.pop_back()
	elif zones.size() == REMEMBERED:
		zones.pop_front()
	zones.append({"zone": _field.zone, "gone": []})
	return zones.back()


func _places(kinds: Array[int]) -> Array[Dictionary]:
	var out: Array[Dictionary] = _field.events.signs.filter(func(row: Dictionary) -> bool: return row.kind in kinds)
	return out.slice(0, MOST_PLACES)


func _amount(dice: Gen5Random, counts: PackedByteArray, from: int, most: int) -> int: ## By the mission's pattern for zones as far on as this one.
	var stage: int = _field.header.wild_slot
	if most == 0 or stage >= STAGES:
		return 0
	return mini(counts[from + (_on().stages >> stage * 3 & 7) * 8 + draw(dice, 8)], most)


func _lay_out() -> void: ## `FunfestSparklePlace_PickPlaces`
	var table: PackedByteArray = Gen5Tables.of(_field.files, &"funfest_sparkles")
	var free: Array[Dictionary] = _places([ANY_PLACE])
	var dice: Gen5Random = _dice()
	var taken: Array[int] = []
	var list: int = SPARKLES_AT + (_on().target if _on().target < SPARKLES else 0) * 24
	for index: int in _amount(dice, table, 0, free.size()):
		var which: int = draw(dice, free.size(), taken)
		taken.append(which)
		lying.append(free[which].merged({"item": _weighted(table, list, draw(dice, 100000) / 1000), "index": index}))
	if free.is_empty():
		return
	var gone: Array = _here().gone
	for sparkle: Dictionary in lying.duplicate():
		if sparkle.index in gone or _is_blocked(sparkle):
			lying.erase(sparkle)
	_show()


static func _weighted(table: PackedByteArray, from: int, roll: int) -> int: ## Of six pairs of a value and its share of a hundred.
	for at: int in range(from, from + 24, 4):
		roll -= table.decode_u16(at + 2)
		if roll < 0:
			return table.decode_u16(at)
	return table.decode_u16(from)


func _show() -> void:
	_field.put({"kind": "sparkles", "at": lying.duplicate(true)})


func _is_blocked(place: Dictionary) -> bool: ## Somebody stands there, or something would happen to whoever came.
	if place.rail:
		var on := Vector3i(place.line, place.front, place.side)
		return _field.rails.at(on) != null or _field.events.script_at(on, true) >= 0
	var square := Vector3i(place.x, place.y >> 4, place.z)
	var who: Gen4Object = _field.crowd.at(square, _field.player.body)
	return who != null and absi((who.position.y >> 12) - int(place.y)) <= MOST_PLACES or _field.events.trigger_at(square, -1)


func lies_at(place: Vector3i) -> bool: ## `FunfestGimmick_IsSparkleOnTile`
	return lying.any(func(sparkle: Dictionary) -> bool: return Gen5Events.is_on(sparkle, place, false))


func pick_up() -> bool: ## `FunfestSparkle_CheckPickUpGrid`: whether its script begins.
	var body: Gen5Actor = _field.player.body
	for sparkle: Dictionary in lying:
		var found: Array[int] = [sparkle.item]
		if not Gen5Events.is_on(sparkle, _field.rail_of(body) if body.rail else body.position, body.rail):
			continue
		lying.erase(sparkle)
		_here().gone.append(sparkle.index)
		_show()
		_field.run_script(SPARKLE_SCRIPT)
		_field.host.give(found)
		return true
	return false


func _set_of(task: int) -> Vector2i: ## Of `funfest_people`: how many kinds of people a task has, and where they are.
	var table: PackedByteArray = Gen5Tables.of(_field.files, &"funfest_people")
	var start: int = table.decode_u32(SETS_AT + LAST_SET * 8 + 4)
	return Vector2i(table[SETS_AT + task * 8], table.decode_u32(SETS_AT + task * 8 + 4) - start)


func _person() -> int: ## Where whom the mission has is in `funfest_people`: `{look: u16, words}`.
	var kinds: Vector2i = _set_of(_on().target)
	return kinds.y + (_on().variant if _on().variant < kinds.x else 0) * PERSON


func other_words() -> int: ## Some people say the same things their own way.
	return Gen5Tables.of(_field.files, &"funfest_people")[_person() + 2] if is_about(-1) else 0


func is_about(task: int) -> bool: ## The mission is about people, and about that task unless it is -1.
	return not _on().is_empty() and _on().kind == Gen5Funfest.Kind.PEOPLE and task in [-1, _on().target]


func species() -> PackedByteArray: ## Of the mission's quiz.
	var file: int = QUIZ_FILE if _on().target == Task.QUIZ else _on().variant + 2
	return _field.files.member(&"fmission_data", file).slice(0, MOST_SPECIES)


func _send_people() -> void: ## `FunfestMissionPeople_PickPlaces`
	var table: PackedByteArray = Gen5Tables.of(_field.files, &"funfest_people")
	var free: Array[Dictionary] = _places([ANY_PLACE, PEOPLE_PLACE])
	var dice: Gen5Random = _dice()
	var taken: Array[int] = []
	var told: Array[int] = []
	var rows: Array[Dictionary] = []
	for index: int in _amount(dice, table, CROWDS_AT, free.size()):
		var which: int = draw(dice, free.size(), taken)
		taken.append(which)
		var place: Dictionary = free[which].duplicate()
		place["y"] = int(place.get("y", 0)) << 12
		rows.append(place.merged({"x": 0, "z": 0}).merged({
			"id": FIRST_ID + index, "gfx": table.decode_u16(_person()), "movement": TURNS_ABOUT, "trainer": 0, "flag": 0, "facing": Gen4Object.Way.SOUTH,
			"script": PEOPLE_SCRIPT + _on().target, "data": _given(table, dice, told), "range_x": 0, "range_z": 0,
		}, true))
	var gone: Array = _here().gone if not free.is_empty() else []
	for row: Dictionary in rows:
		if row.id - FIRST_ID in gone:
			continue
		if _is_blocked(row.merged({"y": row.y >> 12}, true)):
			gone.append(row.id - FIRST_ID)
		else:
			_field.crowd.add_row(row)


func _given(table: PackedByteArray, dice: Gen5Random, told: Array[int]) -> PackedInt32Array: ## `FunfestMissionPeople_SetParams`: what one is about.
	var variant: int = _on().variant
	match _on().target:
		Task.WANTS_ITEM:
			return [table.decode_u16(WANTED_AT + draw(dice, WANTED) * 2), 0, 0]
		Task.EXCHANGE:
			return _lists(dice, variant if variant < 3 else 0)
		Task.SALE:
			return _sale(table, variant, draw(dice, 100))
		Task.BATTLE:
			told.append(draw(dice, 6, told))
			return [table.decode_u16(FIGHTS_AT + (variant if variant < 3 else 0) * 12 + told.back() * 2), 0, 0]
		Task.GIFT:
			return [_weighted(table, GIFTS_AT + variant * 24, draw(dice, 100)), 0, 0]
		Task.NAME:
			var list: PackedByteArray = species()
			told.append(draw(dice, list.size() / 2, told))
			return [list.decode_u16(told.back() * 2), 0, 0]
	return [0, 0, 0]


func _lists(dice: Gen5Random, variant: int) -> PackedInt32Array: ## Which of its lists one takes from and gives from.
	var first: int = draw(dice, 3) + 1
	var turned: int = draw(dice, 2)
	var out := PackedInt32Array([0, 0, variant])
	for index: int in 2:
		out[(index + turned) % 2] = (first + index) % 3
	if draw(dice, 100) < 5:
		out[draw(dice, 2)] = RARE_LIST
	return out


func _sale(table: PackedByteArray, variant: int, roll: int) -> PackedInt32Array:
	var which: int = 0
	while which < 15 and roll >= table[SALE_WEIGHTS_AT + which]:
		roll -= table[SALE_WEIGHTS_AT + which]
		which += 1
	var at: int = SALES_AT + (variant * 16 + which) * 4
	return [table.decode_u16(at), 0, table.decode_u16(at + 2)]


func exchange(who: Gen5Actor, wanted: int, given: int) -> Array: ## The item one asks for and the one they would give.
	var table: PackedByteArray = Gen5Tables.of(_field.files, &"funfest_people")
	var at: int = EXCHANGES_AT + _on().variant * 48
	return [table.decode_u16(at + (who.data[0] * 6 + wanted) * 2), table.decode_u16(at + (who.data[1] * 6 + given) * 2)]


func send_away(who: Gen5Actor) -> void: ## `FunfestMissionGimmick_RemovePerson`
	if who != null and who.id >= FIRST_ID and who.id < FIRST_ID + MOST_PEOPLE:
		_here().gone.append(who.id - FIRST_ID)
		_field.crowd.remove(who, true)


func clear() -> void: ## The mission is over, or was when the game was saved.
	for who: Gen4Object in _field.crowd.list.duplicate():
		if who.id >= FIRST_ID and who.id < FIRST_ID + MOST_PEOPLE and who.script_id >= PEOPLE_SCRIPT and who.script_id <= PEOPLE_SCRIPT + LAST_SET:
			_field.crowd.remove(who, true)
	if not grottoes.is_empty() and _field.zone == Gen5Grottoes.ZONE and grotto(_field.grottoes.here()).get("here", false):
		var waiting: Gen5Actor = _field.actor(Gen5Grottoes.BODY)
		if waiting != null:
			_field.crowd.remove(waiting, true)
	zones.clear()
	lying.clear()
	grottoes.clear()
	_show()


func _fill_grottoes() -> void: ## `FunfestMissionHollow_Setup`: half of them, two with a female.
	var rows: PackedByteArray = Gen5Tables.of(_field.files, &"funfest_grottoes")
	var dice: Gen5Random = random(_on().seed, 0)
	var order: Array[int] = _shuffled(range(GROTTOES), dice)
	for index: int in GROTTOES / 2:
		grottoes.append({
			"which": order[index], "species": rows.decode_u16(_on().variant * 4), "form": rows[_on().variant * 4 + 2], "female": 0, "here": true,
		})
	_shuffled(order, dice)
	var females: Array[int] = _shuffled(range(GROTTOES / 2), dice)
	for index: int in 2:
		grottoes[females[index]].female = 1


static func _shuffled(numbers: Array, dice: Gen5Random) -> Array[int]:
	var out: Array[int] = []
	out.assign(numbers)
	for index: int in out.size():
		var other: int = dice.below(out.size())
		var kept: int = out[other]
		out[other] = out[index]
		out[index] = kept
	return out


func grotto(which: int) -> Dictionary: ## What the mission makes of a Hidden Grotto, or `{}` for one that has its own.
	for row: Dictionary in grottoes:
		if row.which == which:
			return row
	return {}


func empty_grotto(row: Dictionary) -> void: ## `RivalSelect_SelectOtherRandom`: another has somebody again.
	var others: Array[Dictionary] = grottoes.filter(func(other: Dictionary) -> bool: return other != row)
	row.here = false
	others[_field.below(others.size())].here = true
