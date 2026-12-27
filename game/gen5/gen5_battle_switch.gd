class_name Gen5BattleSwitch
extends Gen5BattleOrder

## Pokémon that come out, go back, change places or run away (`server_flow.c`).

const EFFECT_RECALL: int = 0x26C
const RUN_SOUND: int = 0x56A
const MOST_TRIES: int = 30
const TRY_WORTH: int = 30
const SENT_OUT_BELOW: Array[int] = [10 << 12, 0x20800, 55 << 12, 0x4D800] ## A foe's HP in percent, fixed point.
const FRONT_SLOTS: int = 3 ## A rotation's.

var pending_in: Dictionary = {} ## Those whose coming out the rules have yet to hear of.
var called_back: Array[int] = [0, 0, 0, 0] ## How often each client did it.
var leaving: bool = false ## Someone is on their way back, and Pursuit strikes twice as hard.
var pursuers: Array[int] = []
var asked_places: Array[int] = [] ## Those somebody has to fill.
var ran: Array[int] = [] ## The clients who left.
var tries: int = 0
var said_ran: bool = false
var revived: Array[int] = []

var _foe_hp: int = 0


func set_disguises(client: Client) -> void: ## `UpdatePartyIllusionDisguises`.
	var last: int = client.party.size() - 1
	while last > 0 and not client.party[last].can_battle():
		last -= 1
	for slot: int in range(bench_start(client.id), client.party.size()):
		var mon: Gen5Battler = client.party[slot]
		if mon.active_ability() == Ability.ILLUSION:
			mon.disguise = client.party[last].record if slot < last else {}


func come_out(client: int, at: int, slot: int) -> void: ## `ServerControl_SwitchInCore`: whoever is in [param slot] takes the place [param at].
	var party: Array[Gen5Battler] = clients[client].party
	set_disguises(clients[client])
	if at != slot:
		var held: Gen5Battler = party[at]
		party[at] = party[slot]
		party[slot] = held
	var mon: Gen5Battler = party[at]
	add_ability(mon)
	add_item(mon)
	mon.come_out(turn)
	mon.clear_for_entry()
	pending_in[mon.id] = true
	if style == ROTATION and at >= clients[client].cover:
		pending_in.erase(mon.id)
	put_at(client_place(client, at), mon.id)


func send_out(client: int, at: int, slot: int, says: bool) -> void:
	come_out(client, at, slot)
	var mon: Gen5Battler = clients[client].party[at]
	shown_hp[mon.id] = mon.hp
	if says:
		_say_sent_out(mon)
	put_out(client, [mon], false)
	remember_foe()


func put_out(client: int, out: Array[Gen5Battler], at_start: bool) -> void: ## [param at_start]: their trainer, there to be seen, throws the balls and leaves.
	put("send_out", {"client": client, "at_start": at_start, "mons": out.map(shown_at)})


func shown_at(mon: Gen5Battler) -> Dictionary:
	return {"battler": place_held(mon.id), "number": mon.id, "mon": look(mon), "panel": panel(mon)}


func _say_sent_out(mon: Gen5Battler) -> void:
	var client: int = mon.id / PARTY_SIZE
	if client == 0:
		say([STD, _cheer(), mon.id])
	else:
		say([STD, 0xE if client != 2 and type != LINK else 0x11, client, mon.id])


func _cheer() -> int: ## The less the foe has left, the bolder the player.
	var foe: Gen5Battler = clients[1].party[0]
	if style == SINGLE and not foe.is_fainted():
		for step: int in SENT_OUT_BELOW.size():
			if foe.hp_ratio() < SENT_OUT_BELOW[step]:
				return 0x18 - step
	return 0xB


func welcome() -> bool: ## `ServerControl_AfterSwitchIn`: the rules hear of those who came out; whether any answered.
	var new: Array[Gen5Battler] = by_speed(fighters().filter(func(mon: Gen5Battler) -> bool: return pending_in.has(mon.id)))
	pending_in.clear()
	var out: bool = _told(ON_MEMBER_IN_PREVIOUS, NOBODY)
	for mon: Gen5Battler in new:
		out = _told(ON_MEMBER_IN, mon.id) or out
	return _told(ON_MEMBER_IN_COMPLETE, NOBODY) or out


func _told(moment: int, mon: int) -> bool:
	var before: int = open()
	tell(moment, Gen5BattleEvent.of(mon))
	var out: bool = outcome() != 0
	close(before)
	return out


func swap_for(mon: Gen5Battler, slot: int) -> void: ## `ServerControl_ChangePokemon`: its client calls it back for another.
	_say_come_back(mon)
	if _go_back(mon, false):
		var client: Client = client_of(mon.id)
		called_back[client.id] = mini(255, called_back[client.id] + 1)
		send_out(client.id, client.party.find(mon), slot, true)


func _say_come_back(mon: Gen5Battler) -> void:
	var client: int = mon.id / PARTY_SIZE
	if client != 0:
		say([STD, 0x1E if client != 2 and type != LINK else 0x1F, client, mon.id])
		return
	var foe: Gen5Battler = clients[1].party[0]
	var lost: int = maxi(0, _foe_hp - foe.hp) * 100 / maxi(1, foe.hp)
	var entry: int = 0x1A
	if style == SINGLE and type != LINK:
		entry = 0x19 + int(lost != 0) + int(lost > 25) + int(lost > 50) + int(lost >= 75)
	say([STD, entry, mon.id])


func remember_foe() -> void: ## To tell how well the one that goes back did.
	_foe_hp = clients[1].party[0].hp


func _go_back(mon: Gen5Battler, at_once: bool) -> bool:
	if not at_once:
		_be_pursued(mon)
	if mon.is_fainted():
		return false
	take_back(mon, EFFECT_RECALL)
	return true


func _be_pursued(mon: Gen5Battler) -> void:
	var lent: Array[Action] = []
	for act: Action in acts:
		if act.mon != mon and not act.done and act.kind == ACT_FIGHT and act.move == Move.PURSUIT and add_move(act.mon, act.move, act.mon.stat(SPEED)):
			lent.append(act)
	pursuers = []
	var event := Gen5BattleEvent.new()
	event.targets = [mon.id]
	tell(ON_INTERRUPT_SWITCH, event)
	for act: Action in lent:
		remove_move(act.mon, act.move)
	var all: Array[int] = pursuers
	leaving = not all.is_empty()
	for pursuer: int in all:
		_cut_in(pursuer, mon.id)
		if mon.is_fainted():
			break
	leaving = false


func _cut_in(mon: int, target: int) -> void: ## `ActionOrder_InterruptProc`.
	for act: Action in acts:
		if act.mon.id != mon or act.done and act.kind == ACT_ROTATE:
			continue
		if not act.done and act.kind != ACT_ROTATE and encored(act.mon, act.move) == 0:
			act.place = place_of(target)
			_perform(act)
		return


func _perform(_act: Action) -> int:
	return ACT_NONE


static func encored(mon: Gen5Battler, number: int) -> int: ## The move Encore has it use in the stead of another, or 0.
	if not mon.has(ENCORE) or number == Move.STRUGGLE:
		return 0
	var forced: int = Gen5Condition.param_of(mon.conditions[ENCORE])
	return forced if forced != number and mon.pp_of_move(forced) != 0 else 0


func take_back(mon: Gen5Battler, effect: int) -> void: ## `ServerControl_SwitchOutCore`.
	if is_out(mon.id):
		put("recall", {"battler": place_held(mon.id), "number": mon.id, "effect": effect})
	_give_up_turn(mon.id)
	_tell_apart(ON_SWITCH_OUT, Gen5BattleEvent.of(mon.id))
	break_ties(mon, false)
	mon.leave(false)
	take_away(mon.id)


func go_back(mon: int, text: Array, later_text: Array, at_once: bool) -> bool: ## `BattleHandler_Switch`: its own move calls it back, and its client chooses who follows.
	var leaver: Gen5Battler = mons[mon]
	if is_over() or is_in_sky_drop(leaver) or result != GOES_ON:
		return done(false)
	say(text)
	var place: int = place_held(mon)
	if not _go_back(leaver, at_once):
		return done(false)
	asked_places = [place]
	say(later_text)
	result = ASKS_SWITCH
	return done(true)


func revive(mon: int, amount: int, text: Array = []) -> bool:
	var target: Gen5Battler = mons[mon]
	target.gain_hp(amount)
	rise_again(mon)
	say(text)
	var client: Client = client_of(mon)
	var slot: int = client.party.find(target)
	if client_place(client.id, slot) != NOWHERE:
		send_out(client.id, slot, slot, true)
		welcome()
	return done(true)


func _random_reserve(client: int) -> int:
	var able: Array[int] = []
	for slot: int in range(bench_start(client), clients[client].party.size()):
		if clients[client].party[slot].can_battle():
			able.append(slot)
	return -1 if able.is_empty() else able[random.below(able.size())]


## Sends one away for another its client does not choose, or ends a wild battle (`ServerControl_ForceSwitchCore`):
## `[whether it did, whether something has said why not]`.
func drive_away(by: Gen5Battler, target: Gen5Battler, effect: int, whatever_level: bool = false, text: Array = [], always: bool = false) -> Array:
	if not is_out(target.id) or target.is_fainted() or is_in_sky_drop(target):
		return [false, false]
	var event := Gen5BattleEvent.by(NOBODY, target.id)
	var before: int = open()
	tell(ON_CHECK_FORCE_SWITCH_BLOCKED, event)
	if target.has(INGRAIN) and event.claim(&"fail"):
		announce([SET, 0x2E6, target.id])
	var explained: bool = outcome() != 0
	close(before)
	if event.fail != 0:
		return [false, explained]
	if not always and style == SINGLE and type == WILD:
		if not whatever_level and target.level > by.level:
			return [false, false]
		_run_off(by.id / PARTY_SIZE)
		take_back(target, effect)
		result = ESCAPED
		return [true, false]
	return [_replace_at_random(target, effect, text), false]


func _replace_at_random(target: Gen5Battler, effect: int, text: Array) -> bool:
	var client: Client = client_of(target.id)
	var slot: int = _random_reserve(client.id)
	if slot < 0:
		return false
	var at: int = client.party.find(target)
	take_back(target, effect)
	say(text)
	send_out(client.id, at, slot, false)
	say([SET, 0x34D, client.party[at].id])
	welcome()
	return true


func force_out(by: int, target: int, effect: int, whatever_level: bool = false, text: Array = [], always: bool = false) -> bool:
	return done(drive_away(mons[by], mons[target], effect, whatever_level, text, always)[0])


func trade_places(client: int, first: int, second: int, quietly: bool = false) -> void: ## `ServerControl_MoveCore`, by slots.
	var party: Array[Gen5Battler] = clients[client].party
	var from: int = client_place(client, first)
	var to: int = client_place(client, second)
	var held: Gen5Battler = party[first]
	party[first] = party[second]
	party[second] = held
	var standing_there: int = places[from]
	places[from] = places[to]
	places[to] = standing_there
	for place: int in [from, to]:
		if places[place] != NOBODY:
			last_places[places[place]] = place
	if not quietly:
		put("swap", {"battler": from, "target": to})
		for mon: Gen5Battler in [party[first], party[second]]:
			if not mon.is_fainted():
				mon.set_turn_flag(TURN_SHIFTED)


func _tell_moved(client: int, first: int, second: int) -> void:
	for slot: int in [first, second]:
		var mon: Gen5Battler = clients[client].party[slot]
		if not mon.is_fainted():
			_tell_apart(ON_AFTER_MOVE, Gen5BattleEvent.of(mon.id))


func change_places(mon: int, other: int, text: Array = []) -> bool: ## Ally Switch.
	if mon == other or mon / PARTY_SIZE != other / PARTY_SIZE or mons[mon].is_fainted() or mons[other].is_fainted():
		return done(false)
	var client: Client = client_of(mon)
	var first: int = client.party.find(mons[mon])
	var second: int = client.party.find(mons[other])
	trade_places(client.id, first, second)
	say(text)
	_tell_moved(client.id, first, second)
	return done(true)


func shift(mon: Gen5Battler) -> void: ## To the middle of a triple battle.
	var client: Client = client_of(mon.id)
	var slot: int = client.party.find(mon)
	if slot in [0, 2]:
		trade_places(client.id, slot, 1)
		say([SET, 0xE7, mon.id])
		_tell_moved(client.id, slot, 1)


func meet_in_the_middle() -> void: ## The last one of each side, when they stand face to face at an end.
	if style != TRIPLE or able_count(0) != 1 or able_count(1) != 1:
		return
	var slots: Array = [0, 1].map(func(client: int) -> int:
		return clients[client].party.find_custom(func(mon: Gen5Battler) -> bool: return mon.can_battle()))
	if slots[0] != slots[1] or slots[0] not in [0, 2] or not [0, 1].all(func(client: int) -> bool:
		return is_out(clients[client].party[slots[client]].id)):
		return
	put("to_centre", {"battlers": [client_place(0, slots[0]), client_place(1, slots[1])]})
	for client: int in 2:
		trade_places(client, slots[client], 1, true)
	for client: int in 2:
		_tell_moved(client, slots[client], 1)


func rotate(client: int, turned: int) -> void: ## [param turned] is 2 or 3, the side that comes to the front.
	if turned not in [2, 3]:
		return
	var party: Array[Gen5Battler] = clients[client].party
	var from: Gen5Battler = party[0]
	put("rotation", {"client": client, "turned": turned})
	var front: Array[Gen5Battler] = party.slice(0, FRONT_SLOTS)
	var step: int = ROTATION_IN[turned]
	for slot: int in front.size():
		party[slot] = front[(slot + step) % front.size()]
	var to: Gen5Battler = party[0]
	if not from.is_fainted():
		break_ties(from, true)
	if not to.is_fainted():
		if has_field(GRAVITY):
			for condition: int in [TELEKINESIS, MAGNET_RISE]:
				if to.has(condition):
					end_condition(to, condition)
		wake_ability(to)
		wake_item(to)
	for slot: int in front.size():
		var place: int = client_place(client, slot)
		places[place] = NOBODY if party[slot].is_fainted() else party[slot].id
		last_places[party[slot].id] = place
	if not to.is_fainted():
		put_at(client_place(client, 0), to.id)


func _run_off(client: int) -> void:
	if client not in ran:
		ran.append(client)


func can_run() -> bool: ## `BATTLE_RUN_MODE_ESCAPE`: from wild Pokémon only.
	return type == WILD


func try_to_run(mon: Gen5Battler) -> bool: ## `ServerControl_Escape`.
	var client: int = mon.id / PARTY_SIZE
	if _run(mon, false):
		return true
	say([STD, 0x49] if client == 0 else [SET, 0x36B, mon.id])
	if client == 0:
		tries = mini(MOST_TRIES, tries + 1)
	return false


func _run(mon: Gen5Battler, surely: bool) -> bool:
	var free: bool = false
	if can_run():
		if mon.id < PARTY_SIZE:
			free = not mon.is_fainted() and ask(ON_CHECK_SURE_ESCAPE, Gen5BattleEvent.of(mon.id)) != 0
			surely = surely or free
		else:
			surely = true
	else:
		surely = true
		free = true
	if not surely and not _outruns(mon):
		return false
	return run_away(mon, free)


func _outruns(mon: Gen5Battler) -> bool:
	var speed: int = mon.raw(SPEED)
	var foe: int = clients[1].party[0].raw(SPEED)
	return speed > foe or random.below(256) < ((speed << 12) / foe * 128 >> 12) + tries * TRY_WORTH


func run_away(mon: Gen5Battler, free: bool, quietly: bool = false) -> bool: ## `ServerControl_EscapeCore`.
	if can_run():
		if not free and not mon.is_fainted() and _is_held(mon):
			return false
		if not said_ran:
			_say_ran(mon, quietly)
			said_ran = true
	elif type == LINK and not said_ran:
		say([STD, 0xC6])
		said_ran = true
	_run_off(mon.id / PARTY_SIZE)
	return true


func _is_held(mon: Gen5Battler) -> bool: ## Something keeps it from running.
	var event := Gen5BattleEvent.of(mon.id)
	event.fail = int(Gen5ConditionRules.is_trapped(mon))
	_tell_apart(ON_CHECK_ESCAPE_BLOCKED, event)
	return event.fail != 0


func _say_ran(mon: Gen5Battler, quietly: bool) -> void:
	if not quietly:
		var event := Gen5BattleEvent.of(mon.id)
		_tell_apart(ON_ESCAPE_MESSAGE, event)
		if event.flag != 0:
			return
	if side_of(mon.id) == 1:
		say_with_sound([STD, 0x4B, mon.id], RUN_SOUND)
	else:
		say_with_sound([STD, 0x48], RUN_SOUND)


func quit(mon: int) -> bool: ## `BattleHandler_QuitBattle`: Teleport.
	if not _run(mons[mon], true):
		return done(false)
	result = ESCAPED
	return done(true)
