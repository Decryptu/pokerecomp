class_name Gen5BattleExp
extends Gen5BattleMoves

## Experience, levels and the moves they bring (`server_flow_sub.c`): steps that may put others before the rest or ask something.

const MOST_EXP: int = 100000
const TRADED: int = X1_5
const TRADED_ABROAD: int = 0x1B33
const EFFECT_LEVEL_UP: int = 0x25D
const EFFORT_SHOWN: Array[int] = [0, 1, 2, 4, 5, 3] ## The level up window lists Speed last.
const WILD_VICTORY: int = 1148 ## `SEQ_BGM_WIN1`.
const LEVEL_UP_TUNE: int = 1301 ## `SEQ_ME_LVUP`.
const ONE: int = 0x1000

var request: Dictionary = {} ## What the player is asked, empty for nothing.

var _steps: Array[Callable] = []
var _answered: Callable = Callable()
var _sang: bool = false


static func fx_mul(first: int, second: int) -> int: ## `FX_Mul`: twelve bits after the point, rounded.
	return first * second + 0x800 >> 12


static func fx_div(first: int, second: int) -> int:
	return ((first << 32) / second + 0x80000) >> 20 if second != 0 else 0


static func fx_sqrt(value: int) -> int:
	var wide: int = value << 32
	var root: int = int(sqrt(float(wide)))
	while root * root > wide:
		root -= 1
	while (root + 1) * (root + 1) <= wide:
		root += 1
	return root + 0x200 >> 10


func put_question(row: Dictionary, then: Callable) -> void: ## [param then] gets the answer.
	request = row
	_answered = then


func ask_yes_no(text: Array, choices: Array, then: Callable) -> void: ## Each text as [method worded] takes them; true for the first.
	var row: Dictionary = worded.callv(text)
	row["kind"] = "yes_no"
	row["choices"] = choices.map(func(choice: Array) -> String: return worded.callv(choice)["text"])
	put_question(row, func(given: Dictionary) -> void: then.call(bool(given.get("yes", false))))


func ask_yes_no_at_once(first: Array, second: Array, then: Callable) -> void: ## Two buttons, and no words of its own.
	put_question({"kind": "yes_no", "text": "", "choices": [worded.callv(first)["text"], worded.callv(second)["text"]]},
		func(given: Dictionary) -> void: then.call(bool(given.get("yes", false))))


func do_steps() -> void: ## Until nothing is left or the player has to say something.
	while request.is_empty() and not _steps.is_empty():
		(_steps.pop_front() as Callable).call()


func next_steps(steps: Array[Callable]) -> void:
	_steps = steps + _steps


func gives_experience() -> bool:
	return type <= TRAINER and not bool(setup.get("no_experience", false))


func check_experience() -> bool: ## `ServerControl_CheckExpGain`: for those who fell since the last time; whether there is anything to see.
	var down: Array = fainted[0]
	var out: bool = false
	while paid < down.size() and gives_experience():
		var foe: Gen5Battler = mons[down[paid]]
		paid += 1
		if type == WILD and not _sang and is_over() and able_count(0) + (able_count(2) if clients[2] != null else 0) != 0:
			_sang = true
			put("music", {"id": setup.get("win_music", WILD_VICTORY)})
		var earners: Array[Gen5Battler] = _earners(foe)
		if earners.any(func(mon: Gen5Battler) -> bool: return mon.level < Gen5Battler.LEVELS):
			_steps.append(_share_out.bind(foe))
			out = true
		elif not earners.is_empty(): # Even the strongest still gain effort.
			_share_out(foe)
	return out


func _earners(foe: Gen5Battler) -> Array[Gen5Battler]:
	return clients[0].party.filter(func(mon: Gen5Battler) -> bool:
		return side_of(foe.id) == 1 and mon.can_battle() and (mon.item == Item.EXP_SHARE or mon.id in foe.faced))


func _share_out(foe: Gen5Battler) -> void: ## `AddExpAndEVs`.
	var steps: Array[Callable] = []
	var level: int = foe.level + maxi(0, -int(setup.get("level_difference", 0)))
	var shares: Dictionary = _shares(foe, level)
	for mon: Gen5Battler in clients[0].party:
		if shares.has(mon.id):
			var gained: Array = _scaled(mon, shares[mon.id], level)
			mon.record["item"] = mon.item
			Gen5Mon.gain_evs(data, mon.record, foe.species, foe.form)
			if mon.level < Gen5Battler.LEVELS:
				steps.append(_earn.bind(mon, gained[0], gained[1], mon.id not in foe.faced and mon.item != Item.EXP_SHARE))
	next_steps(steps)


func _shares(foe: Gen5Battler, level: int) -> Dictionary: ## What each earns before its own level counts.
	var able: Array[Gen5Battler] = clients[0].party.filter(func(mon: Gen5Battler) -> bool: return mon.can_battle())
	var sharing: Array[Gen5Battler] = able.filter(func(mon: Gen5Battler) -> bool: return mon.item == Item.EXP_SHARE)
	var fought: Array = foe.faced.filter(func(mon: int) -> bool: return mons[mon].can_battle())
	var slots: Callable = func(some: Array) -> Array: return some.map(func(mon: Gen5Battler) -> int: return mon.id % PARTY_SIZE)
	var bystander: float = Gen2ModHost.experience_bystander_share({
		"participants": fought, "exp_share_holders": slots.call(sharing), "living": slots.call(able), "is_trainer_battle": type == TRAINER})
	var base: int = int(Gen5Mon.record(data, foe.species, foe.form)["base_exp"]) * level / 5
	if type == TRAINER:
		base = base * 15 / 10
	var whole: int = base
	var out: Dictionary = {}
	if not sharing.is_empty():
		var shared: int = base / 2 if bystander <= 0.0 else base
		base -= shared if bystander <= 0.0 else 0
		for mon: Gen5Battler in sharing:
			out[mon.id] = maxi(1, shared / sharing.size())
	for mon: Gen5Battler in able:
		if mon.id in fought:
			out[mon.id] = int(out.get(mon.id, 0)) + maxi(1, base / fought.size())
		elif bystander > 0.0 and not out.has(mon.id):
			out[mon.id] = maxi(1, int(whole * bystander))
	return out


func _scaled(mon: Gen5Battler, amount: int, level: int) -> Array: ## `[experience, whether something raises it]`, more for one below the foe's level.
	var above: int = level * 2 + 10
	var below: int = level + mon.level + 10
	var product: int = amount * (fx_sqrt(above << 12) * above * above >> 12)
	var overflows: bool = Gen5Layout.family(data.id) == Gen5Layout.FIRST
	var out: int = (product & 0xFFFFFFFF if overflows else product) / (fx_sqrt(below << 12) * below * below >> 12) + 1
	out = mini(out, Gen5Mon.exp_for_level(data, mon.species, Gen5Battler.LEVELS))
	var raised: bool = false
	if not Gen5Mon.is_owned_by(mon.record, setup):
		out = fixed_round(out, TRADED if mon.record.get("language", 0) == setup.get("language", mon.record.get("language", 0)) else TRADED_ABROAD)
		raised = true
	if mon.item == Item.LUCKY_EGG:
		out = fixed_round(out, X1_5)
		raised = true
	out = out * int(setup.get("experience_power", 100)) / 100
	if not overflows:
		out = mini(out, MOST_EXP)
	return [maxi(int(out * Gen2ModHost.experience_scale()), 0), raised]


func _earn(mon: Gen5Battler, amount: int, raised: bool, bystander: bool) -> void:
	if amount == 0 or mon.level >= Gen5Battler.LEVELS:
		return
	say([STD, 0x2B if raised else 0x2A, mon.id, amount])
	tally(Count.EXPERIENCE, amount)
	put("exp_gained", {"slot": mon.id % PARTY_SIZE, "number": mon.id, "amount": amount, "exp": mon.experience + amount, "bystander": bystander})
	next_steps([_rise.bind(mon, amount)])


func _rise(mon: Gen5Battler, amount: int) -> void:
	var base: int = Gen5Mon.exp_for_level(data, mon.species, mon.level)
	var row: Dictionary = {
		"battler": place_held(mon.id), "number": mon.id, "from": mon.experience - base,
		"next": Gen5Mon.exp_for_level(data, mon.species, mini(Gen5Battler.LEVELS, mon.level + 1)) - base}
	var out: Array = mon.add_exp(amount)
	var rises: bool = out.size() > 1
	row["to"] = row["next"] if rises else mon.experience - base
	if is_out(mon.id):
		put("exp", row)
	if rises:
		_grow(mon, out[1], out[0])


func _grow(mon: Gen5Battler, change: Dictionary, left: int) -> void:
	if is_out(mon.id):
		shown_hp[mon.id] = mon.hp
		put("panel", {"battler": place_held(mon.id), "panel": panel(mon)})
		show_effect(EFFECT_LEVEL_UP, place_of(mon.id))
	say_with_sound([STD, 0x3C, mon.id, mon.level], LEVEL_UP_TUNE)
	befriend(mon, Gen5Mon.Friendship.LEVEL_UP)
	if mon.id % PARTY_SIZE not in results["leveled"]:
		(results["leveled"] as Array).append(mon.id % PARTY_SIZE)
	put("level_up", {
		"battler": place_held(mon.id) if is_out(mon.id) else -1, "number": mon.id, "slot": mon.id % PARTY_SIZE, "level": mon.level,
		"old": EFFORT_SHOWN.map(func(stat: int) -> int: return change["old"][stat]),
		"new": EFFORT_SHOWN.map(func(stat: int) -> int: return change["new"][stat]),
	})
	var steps: Array[Callable] = []
	for number: int in Gen5Mon.moves_at_level(data, mon.species, mon.level, mon.own_form):
		steps.append(_learn.bind(mon, number))
	if left > 0:
		steps.append(_rise.bind(mon, left))
	next_steps(steps)


func _learn(mon: Gen5Battler, number: int) -> void:
	if number in (mon.record["moves"] as Array):
		return
	if Gen5Mon.add_move(data, mon.record, number):
		_say_learned(mon, number)
	else:
		_ask_to_forget(mon, number)


func _say_learned(mon: Gen5Battler, number: int) -> void:
	Gen5Mon.update_moves_form(data, mon.record)
	mon.reread()
	put("message", worded(&"battle_learning", 3, [mon.id, number]).merged({"sound": LEVEL_UP_TUNE}))


func _ask_to_forget(mon: Gen5Battler, number: int) -> void:
	ask_yes_no([&"battle_learning", 4, [mon.id, number]], [[&"battle_choices", 2, []], [&"battle_choices", 3, []]], func(yes: bool) -> void:
		if yes:
			put_question({"kind": "forget_move", "battler": place_held(mon.id), "slot": mon.id % PARTY_SIZE, "number": mon.id, "move": number},
				func(given: Dictionary) -> void: _forget(mon, number, int(given.get("slot", -1))))
		else:
			_ask_to_give_up(mon, number))


func _forget(mon: Gen5Battler, number: int, slot: int) -> void:
	if slot not in range((mon.record["moves"] as Array).size()):
		_ask_to_forget(mon, number)
		return
	put("message", worded(&"battle_learning", 5, [mon.id, int(mon.record["moves"][slot])]))
	mon.record["pp_ups"][slot] = 0
	Gen5Mon.replace_move(data, mon.record, slot, number)
	_say_learned(mon, number)


func _ask_to_give_up(mon: Gen5Battler, number: int) -> void:
	ask_yes_no([&"battle_learning", 7, [mon.id, number]], [[&"battle_choices", 4, [number]], [&"battle_choices", 5, [number]]], func(yes: bool) -> void:
		if yes:
			put("message", worded(&"battle_learning", 8, [mon.id, number]))
		else:
			_ask_to_forget(mon, number))
