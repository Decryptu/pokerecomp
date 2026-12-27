class_name Gen5Battler
extends RefCounted

## A Pokémon in battle (`BattleMon`): what its record says when it comes out, and everything that
## changes until it goes back. Its number is six times its client's plus its place in the party.

const NO_TYPE: int = Gen5BattleIds.Type.NONE
const HIDDEN_FLAGS: Array[int] = [
	Gen5BattleIds.STAYS_FLYING, Gen5BattleIds.STAYS_DIGGING, Gen5BattleIds.STAYS_DIVING, Gen5BattleIds.STAYS_VANISHED,
]
const NOT_HIDDEN: int = 0x10
const GENDERLESS: int = 2
const CONDITIONS: int = 36
const LEVELS: int = 100
const RECORD_TURNS: int = 3
const RECORDS: int = 6


class Slot: ## A move as it is known, and as it is for now under Mimic or Transform.
	var id: int = 0
	var pp: int = 0
	var most: int = 0
	var used: bool = false ## Since it came out.
	var ever: bool = false

	func set_to(other: Slot) -> void:
		id = other.id
		pp = other.pp
		most = other.most
		used = other.used
		ever = other.ever


var data: GameData
var room: Callable = Callable() ## Whether Wonder Room is on.
var id: int = 0
var record: Dictionary = {} ## Of the party.
var disguise: Dictionary = {} ## Whom Illusion shows.
var species: int = 0
var level: int = 0
var experience: int = 0
var hp: int = 0
var max_hp: int = 0
var item: int = 0
var used_item: int = 0
var own_ability: int = 0
var own_form: int = 0
var base_attack: int = 0
var transformed: bool = false
var appeared: bool = false
var conditions: Array[int] = []
var counts: Array[int] = [] ## Turns each has lasted.
var faced: Array[int] = []

var stats: Array[int] = [0, 0, 0, 0, 0] ## From Attack to Speed as [enum Gen5BattleIds] has them: the specials first.
var stages: Array[int] = [6, 6, 6, 6, 6, 6, 6, 6]
var types: Array = [0, 0]
var gender: int = 0
var ability: int = 0
var form: int = 0
var weight: int = 1
var slots: Array[Slot] = [] ## For now.
var known: Array[Slot] = []
var linked: Array[bool] = [true, true, true, true] ## Whether a slot's two are one.
var move_count: int = 0
var critical: int = 0
var kinds_used: int = 0
var last_type: int = NO_TYPE
var last_move: int = 0
var last_used: int = 0
var last_target: int = 0
var in_a_row: int = 0
var turns_out: int = 0
var came_at: int = 10000
var turn_flags: int = 0
var flags: int = 0
var counters: Array[int] = [0, 0, 0, 0, 0]
var hits: Array = [[], [], []] ## Taken this turn, the last and the one before, `{move, damage, type, attacker, position}`.
var substitute: int = 0
var pledge: Array[int] = [] ## `[partner, move]`.


static func made(source: GameData, number: int, mon: Dictionary) -> Gen5Battler:
	var out := Gen5Battler.new()
	out.data = source
	out.id = number
	out._init_record(mon)
	return out


func _init_record(mon: Dictionary) -> void:
	record = mon
	species = int(mon["species"])
	level = int(mon["level"])
	item = int(mon["item"])
	own_ability = int(mon["ability"])
	own_form = int(mon["form"])
	base_attack = int((Gen5Mon.record(data, species, own_form)["stats"] as Dictionary)["attack"])
	clear_conditions(true)
	var status: int = Gen5MonCodec.status_number(int(mon["status"]))
	if status != 0:
		conditions[status] = Gen5Condition.permanent()
	_read(true, true)
	for index: int in 4:
		slots.append(Slot.new())
		known.append(Slot.new())
	read_moves()
	unlearn()


func _read(with_hp: bool, with_kind: bool) -> void:
	if with_hp:
		hp = int(record["hp"])
		max_hp = Gen5Mon.max_hp(record)
	experience = int(record["exp"])
	_read_stats(with_kind)
	if with_kind:
		ability = int(record["ability"])
	form = int(record["form"])
	weight = maxi(1, int(Gen5Mon.record(data, species, form).get("weight", 1)))


func _read_stats(with_types: bool) -> void:
	if with_types:
		types = Gen5Mon.types(data, record).duplicate()
	gender = Gen5Mon.gender(data, record)
	var own: Array = record["stats"]
	stats = [int(own[1]), int(own[2]), int(own[4]), int(own[5]), int(own[3])]


func read_moves() -> void:
	var count: int = 0
	for index: int in 4:
		var slot: Slot = known[index]
		var move: int = int(record["moves"][index]) if index < (record["moves"] as Array).size() else 0
		if slot.id != move:
			slot.used = false
			slot.ever = false
		slot.id = move
		slot.pp = int(record["pp"][index]) if move != 0 else 0
		slot.most = Gen5Mon.slot_max_pp(data, record, index) if move != 0 else 0
		if linked[index]:
			slots[index].set_to(slot)
		count += int(move != 0)
	if not transformed:
		move_count = count


func unlearn() -> void: ## Back to its own moves.
	move_count = 0
	for index: int in 4:
		slots[index].set_to(known[index])
		linked[index] = true
		move_count += int(known[index].id != 0)


func write_moves() -> void:
	for index: int in mini(4, (record["moves"] as Array).size()):
		record["moves"][index] = known[index].id
		record["pp"][index] = known[index].pp


func stat(which: int) -> int: ## With its stage, for those that have one.
	which = in_room(which)
	if which < Gen5BattleIds.ATTACK:
		return stages[which]
	return staged(raw(which), stages[which - 7])


static func staged(value: int, stage: int) -> int:
	return (value * (stage - 4) & 0xFFFF) / 2 if stage > 6 else (value * 2 & 0xFFFF) / (8 - stage)


func in_room(which: int) -> int: ## Wonder Room trades the two defenses.
	if which not in [Gen5BattleIds.DEFENSE, Gen5BattleIds.SP_DEFENSE] or not (room.is_valid() and room.call()):
		return which
	return Gen5BattleIds.SP_DEFENSE if which == Gen5BattleIds.DEFENSE else Gen5BattleIds.DEFENSE


func raw(which: int) -> int:
	return stats[in_room(which) - Gen5BattleIds.ATTACK]


func set_raw(which: int, value: int) -> void:
	stats[in_room(which) - Gen5BattleIds.ATTACK] = value


func critical_stat(which: int) -> int: ## A critical hit sees no stage that would weaken it.
	var stage: int = stages[in_room(which) - 7]
	var attacks: bool = which in [Gen5BattleIds.ATTACK, Gen5BattleIds.SP_ATTACK]
	return raw(which) if (stage < 6 if attacks else stage > 6) else stat(which)


func active_ability() -> int:
	return 0 if has(Gen5BattleIds.GASTRO_ACID) else ability


func is_full() -> bool:
	return hp == max_hp


func is_fainted() -> bool:
	return hp == 0


func can_battle() -> bool:
	return hp != 0 and not bool(record.get("egg", false))


func hp_ratio() -> int: ## In percent, fixed point.
	return int(hp * 100 * 4096.0 / max_hp + 0.5)


func part_of_hp(divisor: int) -> int: ## At least one point.
	return maxi(1, max_hp / divisor)


func lose_hp(amount: int) -> void:
	hp = maxi(0, hp - amount)


func gain_hp(amount: int) -> void:
	hp = mini(max_hp, hp + amount)


func current_types() -> Array: ## Without Flying in a Roost.
	var out: Array = types
	if has(Gen5BattleIds.ROOST):
		out = types.map(func(type: int) -> int: return NO_TYPE if type == Gen5BattleIds.Type.FLYING else type)
	if int(out[0]) == NO_TYPE and int(out[1]) == NO_TYPE:
		return [0, 0]
	if int(out[0]) == NO_TYPE:
		return [out[1], out[1]]
	return [out[0], out[0]] if int(out[1]) == NO_TYPE else out


func is_type(type: int) -> bool:
	return type != NO_TYPE and type in current_types()


func shown() -> Dictionary: ## The record a screen draws it from.
	return record if disguise.is_empty() else disguise


func has(condition: int) -> bool:
	return conditions[condition] != 0


func status() -> int: ## Its lasting ailment.
	for index: int in range(1, 6):
		if conditions[index] != 0:
			return index
	return 0


func set_condition(condition: int, value: int) -> void:
	if condition < 6:
		cure_status()
	conditions[condition] = value
	counts[condition] = 0


func cure_status() -> void:
	for index: int in range(1, 6):
		conditions[index] = 0
		counts[index] = 0
	conditions[Gen5BattleIds.NIGHTMARE] = 0
	counts[Gen5BattleIds.NIGHTMARE] = 0


func cure(condition: int) -> void:
	if condition < 6:
		cure_status()
		return
	conditions[condition] = 0
	counts[condition] = 0


func cure_bonds(mon: int) -> void: ## What lasts as long as [param mon] stays.
	for index: int in CONDITIONS:
		if conditions[index] != 0 and Gen5Condition.mon_of(conditions[index]) == mon:
			conditions[index] = 0


func condition_param(condition: int) -> int: ## The move, or whom it hangs on.
	var value: int = conditions[condition]
	match Gen5Condition.kind(value):
		Gen5Condition.PERMANENT, Gen5Condition.TURNS:
			return Gen5Condition.param_of(value)
		Gen5Condition.WITH_MON, Gen5Condition.WITH_MON_TURNS:
			return Gen5Condition.mon_of(value)
	return 0


func tick(condition: int) -> bool: ## A turn's end of any but sleep and confusion; whether it ended.
	var value: int = conditions[condition]
	var ended: bool = condition == Gen5BattleIds.CHOICE_LOCK and not knows(Gen5Condition.param_of(value))
	var limit: int = Gen5Condition.turns_of(value)
	if limit != 0:
		counts[condition] += 1
		ended = ended or counts[condition] >= limit
	elif Gen5Condition.kind(value) == Gen5Condition.PERMANENT and counts[condition] < Gen5Condition.count_of(value):
		counts[condition] += 1
	if ended:
		conditions[condition] = 0
		counts[condition] = 0
	return ended


func tick_down(condition: int, by: int = 1) -> bool: ## Sleep and confusion, as it acts; whether it is over.
	var limit: int = Gen5Condition.turns_of(conditions[condition])
	if limit == 0:
		return false
	counts[condition] += by
	if counts[condition] < limit:
		return false
	cure(condition)
	return true


func residual_damage(condition: int) -> int:
	if not has(condition):
		return 0
	match condition:
		Gen5BattleIds.POISON:
			return part_of_hp(16) * counts[condition] if Gen5Condition.is_toxic(conditions[condition]) else part_of_hp(8)
		Gen5BattleIds.BURN:
			return part_of_hp(8)
		Gen5BattleIds.NIGHTMARE:
			return part_of_hp(4) if has(Gen5BattleIds.SLEEP) else 0
		Gen5BattleIds.CURSE:
			return part_of_hp(4)
	return 0


func clear_conditions(all: bool) -> void:
	conditions.resize(CONDITIONS)
	counts.resize(CONDITIONS)
	for index: int in CONDITIONS:
		if all or index >= 6:
			conditions[index] = 0
		counts[index] = 0


func has_turn_flag(flag: int) -> bool:
	return turn_flags >> flag & 1 != 0


func set_turn_flag(flag: int, on: bool = true) -> void:
	turn_flags = turn_flags | 1 << flag if on else turn_flags & ~(1 << flag)


func has_flag(flag: int) -> bool:
	return flags >> flag & 1 != 0


func set_flag(flag: int, on: bool = true) -> void:
	flags = flags | 1 << flag if on else flags & ~(1 << flag)


func hidden_flag() -> int: ## Of the two-turn move that has it out of reach, or [constant NOT_HIDDEN].
	for flag: int in HIDDEN_FLAGS:
		if has_flag(flag):
			return flag
	return NOT_HIDDEN


func is_hidden() -> bool:
	return hidden_flag() != NOT_HIDDEN


func can_change(which: int, change: int) -> bool:
	return stages[which] < 12 if change > 0 else stages[which] > 0


func change_stage(which: int, change: int) -> int: ## By how much it moved.
	var before: int = stages[which]
	stages[which] = clampi(before + change, 0, 12)
	return absi(stages[which] - before)


func has_lowered_stats() -> bool:
	return stages.any(func(stage: int) -> bool: return stage < 6)


func restore_stats() -> bool:
	var out: bool = has_lowered_stats()
	for index: int in stages.size():
		stages[index] = maxi(6, stages[index])
	return out


func reset_stats() -> void:
	stages.fill(6)


func critical_stage() -> int:
	return mini(4, critical + 2) if has_flag(Gen5BattleIds.STAYS_FOCUSED) else critical


func add_critical(amount: int) -> bool:
	var before: int = critical
	critical = clampi(critical + amount, 0, 4)
	return critical != before


func knows(move: int) -> bool:
	return slots.any(func(slot: Slot) -> bool: return slot.id == move)


func slot_of(move: int) -> int:
	for index: int in 4:
		if move != 0 and slots[index].id == move:
			return index
	return Gen5BattleIds.NO_SLOT


func pp_of(index: int) -> int:
	return slots[index].pp if index < move_count else 0


func pp_of_move(move: int) -> int:
	var index: int = slot_of(move)
	return slots[index].pp if index < move_count else 0


func change_pp(index: int, by: int, own: bool = false) -> void: ## [param own] for the move it knows, whatever stands in its place.
	var slot: Slot = known[index] if own else slots[index]
	slot.pp = clampi(slot.pp + by, 0, slot.most)
	if linked[index]:
		(slots[index] if own else known[index]).pp = slot.pp
	if index < (record["pp"] as Array).size():
		record["pp"][index] = known[index].pp


func set_move(index: int, move: int, most: int, for_good: bool) -> void:
	var slot: Slot = known[index] if for_good else slots[index]
	slot.id = move
	slot.used = false
	slot.ever = false
	slot.most = Gen5Mon.max_pp(data, move, 0) if move != 0 else 0
	if most != 0:
		slot.most = mini(slot.most, most)
	slot.pp = slot.most
	if not for_good:
		linked[index] = false
	elif linked[index]:
		slots[index].set_to(slot)


func use_slot(index: int) -> void:
	kinds_used += int(not slots[index].ever)
	slots[index].ever = true
	slots[index].used = true
	if linked[index]:
		known[index].set_to(slots[index])


func used_slots() -> int:
	return slots.slice(0, move_count).filter(func(slot: Slot) -> bool: return slot.used).size()


func _forget_uses() -> void:
	for index: int in 4:
		slots[index].used = false
		known[index].used = false
	last_used = 0
	last_move = 0
	last_type = NO_TYPE
	in_a_row = 0


func remember_move(target: int, worked: bool, type: int, move: int, used: int) -> void:
	in_a_row = (in_a_row + 1 if last_move == move else 1) if worked else 0
	last_used = used
	last_move = move
	last_target = target
	last_type = type


func come_out(turn: int) -> void:
	came_at = turn
	turns_out = 0
	appeared = true
	hits = [[], [], []]


func end_turn() -> void:
	turn_flags = 0
	turns_out = mini(turns_out + 1, 9999)
	hits.push_front([])
	hits.resize(RECORD_TURNS)


func take_hit(hit: Dictionary) -> void:
	hits[0].push_front(hit)
	if (hits[0] as Array).size() > RECORDS:
		hits[0].pop_back()


func last_hit(turns_ago: int = 0, index: int = 0) -> Dictionary: ## The newest first; empty for none.
	return hits[turns_ago][index] if index < (hits[turns_ago] as Array).size() else {}


func _undo_transform() -> void:
	if transformed:
		_read(false, true)
		transformed = false
	unlearn()


func leave(fainted: bool) -> void: ## `Clear_ForFainted` and `Clear_ForSwitch`.
	turn_flags = 0
	_undo_transform()
	_forget_uses()
	counters.fill(0)
	pledge = []
	disguise = {}
	if fainted or not has_flag(Gen5BattleIds.STAYS_BATON_PASS):
		substitute = 0
		clear_conditions(fainted)
		reset_stats()
		flags = 0
	form = own_form
	ability = own_ability
	_set_record_form(own_form)


func _set_record_form(to: int) -> void:
	if int(record["form"]) == to:
		return
	record["form"] = to
	Gen5Mon.calculate_stats(data, record)


func clear_for_entry() -> void:
	_read(false, true)
	flags = 0
	turn_flags = 0
	substitute = 0
	_forget_uses()
	clear_conditions(false)
	reset_stats()


func take_baton(from: Gen5Battler) -> void:
	stages = from.stages.duplicate()
	substitute = from.substitute
	for index: int in CONDITIONS:
		if from.conditions[index] != 0 and Gen5ConditionRules.is_passed(index):
			conditions[index] = from.conditions[index]
			counts[index] = from.counts[index]
	if from.has_flag(Gen5BattleIds.STAYS_POWER_TRICK):
		set_flag(Gen5BattleIds.STAYS_POWER_TRICK)
		var attack: int = raw(Gen5BattleIds.ATTACK)
		set_raw(Gen5BattleIds.ATTACK, raw(Gen5BattleIds.DEFENSE))
		set_raw(Gen5BattleIds.DEFENSE, attack)
	if from.has_flag(Gen5BattleIds.STAYS_FOCUSED):
		set_flag(Gen5BattleIds.STAYS_FOCUSED)
	from.substitute = 0
	from.clear_conditions(false)
	from.reset_stats()
	from.flags = 0


func change_form(to: int) -> void:
	form = to
	record["form"] = to
	Gen5Mon.calculate_ability(data, record)
	Gen5Mon.calculate_stats(data, record)
	_read_stats(true)
	if species == Gen5Mon.SHAYMIN and to == 0:
		own_form = 0
		ability = int(record["ability"])


func consume_item(which: int) -> void:
	used_item = which
	item = 0


func transform(target: Gen5Battler) -> bool:
	if transformed or target.transformed or target.substitute != 0:
		return false
	stats = target.stats.duplicate()
	stages = target.stages.duplicate()
	types = target.types.duplicate()
	gender = target.gender
	ability = target.ability
	form = target.form
	weight = target.weight
	move_count = target.move_count
	critical = target.critical
	kinds_used = target.kinds_used
	last_target = target.last_target
	counters = target.counters.duplicate()
	hits = target.hits.duplicate(true)
	pledge = target.pledge.duplicate()
	for index: int in 4:
		set_move(index, target.slots[index].id, 5, false)
	turn_flags = 0
	flags = 0
	came_at = 10000
	turns_out = 0
	last_used = 0
	last_move = 0
	last_type = NO_TYPE
	in_a_row = 0
	transformed = true
	return true


func set_substitute(points: int) -> void:
	substitute = points
	cure(Gen5BattleIds.BIND)


func hurt_substitute(damage: int) -> int: ## What it took of it.
	var taken: int = mini(damage, substitute)
	substitute -= taken
	return taken


func face(mon: int) -> void:
	if mon not in faced:
		faced.append(mon)


## Adds what of [param amount] leads to the next level: `[what is left, {level, gains}]`, with no second when none was reached.
func add_exp(amount: int) -> Array:
	if level >= LEVELS:
		return [0]
	var next: int = Gen5Mon.exp_for_level(data, species, level + 1)
	if experience + amount < next:
		experience += amount
		record["exp"] = experience
		return [0]
	var left: int = experience + amount - next
	var before: Array = (record["stats"] as Array).duplicate()
	experience = next
	record["exp"] = next
	Gen5Mon.calculate_stats(data, record)
	level = int(record["level"])
	hp += int(record["stats"][0]) - max_hp
	max_hp = int(record["stats"][0])
	record["hp"] = hp
	if not transformed:
		_read_stats(false)
	write_moves()
	return [left, {"level": level, "old": before, "new": (record["stats"] as Array).duplicate()}]


func write_back(with_own_form: bool) -> void:
	record["exp"] = experience
	write_moves()
	record["form"] = own_form if transformed or with_own_form else form
	Gen5Mon.calculate_stats(data, record)
	record["hp"] = hp
	var now: int = status()
	record["status"] = Gen5MonCodec.STATUSES[now] if hp != 0 else 0
	record["item"] = item


func reread() -> void: ## After its record changed.
	if not transformed:
		_read(true, false)
	read_moves()
