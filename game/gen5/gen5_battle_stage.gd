class_name Gen5BattleStage
extends Gen5BattleThink

## How a battle opens and closes, what it is worth, and what the party keeps of it (`battle_main.c`).

const VICTORY: String = "won"
const DEFEAT: String = "lost"
const DRAW: String = "draw"
const FLED: String = "fled"
const FOE_FLED: String = "foe_fled"
const CAPTURE: String = "caught"
const FLAGS: Dictionary = {"legendary": 6, "roaming": 3, "of_n": 200, "ambush": 4, "dream": 5} ## The message each kind of meeting opens with.
const PLAIN_LINES: Dictionary[StringName, int] = {&"black": 200, &"black2": 201} ## How many openings and such there are.
const ZOROARK: int = 571
const BEASTS: Array[int] = [243, 244, 245] ## Each stands for the next.
const WON_AGAINST: int = 1 ## Occasions of a trainer's words.
const FACILITY_LINES: int = 3
const WIN_MUSIC: int = 1149 ## `SEQ_BGM_WIN2`.
const MOST_MONEY: int = 99999
const LOSS_BY_BADGE: Array[int] = [2, 4, 6, 9, 12, 16, 20, 25, 30]
const MOST_CAN_CHANGE_HANDS: int = 9999999

var brought: Array[int] = [] ## The items the player's Pokémon came with, by slot.
var outcome_is: String = ""


func is_trainer_battle() -> bool:
	return type in [TRAINER, FACILITY, LINK]


func open_battle() -> void: ## Everything until the first choice.
	note_items()
	for client: Client in clients:
		if client != null:
			set_disguises(client, 0)
			for mon: Gen5Battler in standing_of(client):
				shown_hp[mon.id] = mon.hp
	if type == WILD:
		_play_a_beast()
	if is_trainer_battle():
		_trainers_appear()
	else:
		_wild_appear()
	_send_ours()
	start_battle()


func note_items() -> void:
	brought.resize(clients[0].party.size())
	for mon: Gen5Battler in clients[0].party:
		brought[mon.id] = mon.item


func _play_a_beast() -> void: ## A wild Zoroark takes after the legendary beasts it smells on the player.
	for foe: Gen5Battler in clients[1].party:
		if foe.species != ZOROARK or foe.active_ability() != Ability.ILLUSION:
			continue
		for mon: Gen5Battler in clients[0].party:
			var at: int = BEASTS.find(mon.species)
			if at >= 0:
				foe.disguise = Gen5Mon.create(data, BEASTS[(at + 1) % BEASTS.size()], foe.level, clients[0].dice)
				break


func standing_of(client: Client) -> Array[Gen5Battler]: ## Those a battle begins with.
	return client.party.slice(0, bench_start(client.id)).filter(func(mon: Gen5Battler) -> bool: return mon.can_battle())


func _shown(some: Array[Gen5Battler]) -> Array:
	return some.map(shown_at)


func _named(entry: int, first: Array, out: Array[Gen5Battler]) -> Dictionary: ## A plain message about all of them.
	return worded(&"battle_plain", entry, first + out.map(func(mon: Gen5Battler) -> int: return mon.id))


func _wild_appear() -> void:
	var foes: Array[Gen5Battler] = standing_of(clients[1])
	var entry: int = 1 if foes.size() == 1 else 2
	for flag: String in FLAGS:
		if entry == 1 and FLAGS[flag] < PLAIN_LINES[Gen5Layout.family(data.id)] and bool(setup.get(flag, false)):
			entry = FLAGS[flag]
			break
	put("wild_appears", {"mons": _shown(foes), "text": _named(entry, [], foes)["text"]})


func _foes() -> Array[Client]:
	return clients.filter(func(client: Client) -> bool: return client != null and client.id & 1 != 0)


func _sent(client: Client) -> String:
	var out: Array[Gen5Battler] = standing_of(client)
	return _named((17 if type == LINK else 14) + out.size() - 1, [client.id], out)["text"]


func _side_balls(some: Array[Client]) -> Array: ## Two trainers show three each.
	return balls(some[0].id) if some.size() == 1 else balls(some[0].id).slice(0, 3) + balls(some[1].id).slice(0, 3)


func _trainers_appear() -> void:
	var foes: Array[Client] = _foes()
	var ids: Array = foes.map(func(client: Client) -> int: return client.id)
	var shown: Array = ids.map(func(id: int) -> Dictionary: return {"client": id, "class": int(clients[id].trainer.get("class", 0))})
	var entry: int = (8 if type == LINK else 7) + (2 if foes.size() > 1 else 0)
	put("trainers_appear", {"clients": shown, "balls": _side_balls(foes), "text": worded(&"battle_plain", entry, ids)["text"]})
	var out: Array = []
	for client: Client in foes:
		out.append_array(_shown(standing_of(client)))
	put("foes_sent", {"mons": out, "texts": foes.map(_sent)})


func _send_ours() -> void:
	var ours: Array[Gen5Battler] = standing_of(clients[0])
	var row: Dictionary = {"mons": _shown(ours), "text": _named(10 + ours.size(), [], ours)["text"]}
	var side: Array[Client] = [clients[0]]
	if clients[2] != null:
		side.append(clients[2])
		row["mons"] = row["mons"] + _shown(standing_of(clients[2]))
		row["partner"] = {"class": int(clients[2].trainer.get("class", 0)), "text": _sent(clients[2])}
	if is_trainer_battle():
		row["balls"] = _side_balls(side)
	put("mine_sent", row)


func decide() -> String: ## `BattleMain_DetermineResult`.
	if result == CAUGHT:
		return CAPTURE
	if not ran.is_empty():
		var sides_gone: Array = [0, 1].filter(func(side: int) -> bool: return ran.any(func(client: int) -> bool: return client & 1 == side))
		if sides_gone.size() == 2:
			return FLED if type <= TRAINER else DRAW
		return FLED if sides_gone[0] == 0 else FOE_FLED
	var left: Array[int] = [0, 0]
	for client: Client in clients:
		if client != null:
			left[client.id & 1] += able_count(client.id)
	return DRAW if left[0] == 0 and left[1] == 0 else DEFEAT if left[0] == 0 else VICTORY


func settle(how: String, seen: Array, grown: Array) -> void: ## A battle fought elsewhere over these records: [param seen] are the foe's slots that came out, [param grown] the player's that rose a level.
	note_items()
	for slot: int in seen:
		if slot in range(clients[1].party.size()):
			clients[1].party[slot].appeared = true
	results["leveled"] = grown
	close_battle(how)


func close_battle(how: String = decide()) -> void:
	outcome_is = how
	results["outcome"] = outcome_is
	results["result"] = Gen5BattleSetup.OUTCOMES.get(outcome_is, Gen5FieldBattles.Result.NONE)
	match type:
		TRAINER:
			_leave_trainers()
		FACILITY, LINK:
			_leave_facility()
		WILD:
			_leave_wild()
	_keep_party()
	Gen5BattleReturn.apply(self as Gen5Battle)
	put("end", {"outcome": outcome_is})


func _leave_wild() -> void:
	if outcome_is == VICTORY:
		if not bool(setup.get("silent_faints", false)):
			_give_bonus()
	elif outcome_is in [DEFEAT, DRAW]:
		_pay_for_losing(0x37)


func _pay_for_losing(entry: int) -> void:
	say([STD, 0x36, 0])
	var lost: int = _loss()
	if lost != 0:
		say([STD, entry, 0, lost])
		results["money"] = -lost
		results["money_lost"] = lost
	say([STD, 0x39, 0])
	put("blackout")


func _loss() -> int:
	var highest: int = 0
	for mon: Gen5Battler in clients[0].party:
		highest = maxi(highest, mon.level)
	return mini(highest * 4 * LOSS_BY_BADGE[clampi(int(setup.get("badges", 0)), 0, LOSS_BY_BADGE.size() - 1)], int(setup.get("money", 0)))


func _give_bonus() -> void:
	var bonus: int = bonus_money
	if money_doubled:
		bonus = mini(MOST_MONEY, bonus * 2)
	if bonus != 0:
		results["money"] = int(results["money"]) + bonus
		say([STD, 0x3B, 0, bonus])


func _prize() -> int:
	var out: int = 0
	for client: Client in _foes():
		var last: Gen5Battler = mons[client.id * PARTY_SIZE + client.party.size() - 1]
		out += last.level * int(client.trainer.get("money", 0)) * 4
	if money_doubled:
		out *= 2
	return out * int(setup.get("prize_power", 100)) / 100


func _leave_trainers() -> void:
	if outcome_is != VICTORY:
		if not bool(setup.get("no_blackout", false)):
			_pay_for_losing(0x38)
		return
	put("music", {"id": setup.get("win_music", WIN_MUSIC)})
	var foes: Array[Client] = _foes()
	say([STD, 0x2C + foes.size() - 1] + foes.map(func(client: Client) -> int: return client.id))
	for client: Client in foes:
		slide_trainer(client.id, true)
		say_words(client.id, WON_AGAINST)
		if client != foes.back():
			slide_trainer(client.id, false)
	var prize: int = _prize()
	if prize != 0:
		results["money"] = prize
		say([STD, 0x3A, 0, prize])
	_give_bonus()


func _leave_facility() -> void:
	if outcome_is == VICTORY:
		put("music", {"id": setup.get("win_music", WIN_MUSIC)})
	if outcome_is not in [VICTORY, DEFEAT]:
		return
	var foes: Array[Client] = _foes()
	for client: Client in foes:
		slide_trainer(client.id, true)
		var line: String = str(client.trainer.get("words_lost" if outcome_is == VICTORY else "words_won", ""))
		if line.is_empty():
			var entry: int = (int(client.trainer.get("id", 1)) - 1) * FACILITY_LINES + (2 if outcome_is == VICTORY else 1)
			var lines: PackedStringArray = data.gen4_names(&"facility_messages")
			line = lines[entry] if entry in range(lines.size()) else ""
		if not line.is_empty():
			put("message", {"text": line, "trainer": client.id})
		if client != foes.back():
			slide_trainer(client.id, false)


func _keep_party() -> void: ## `BattleMain_StorePartiesToSetup`, and how everyone came out of it.
	results["turns"] = turn
	if type == TUTORIAL:
		return
	if type <= TRAINER:
		_note_seen()
		for mon: Gen5Battler in clients[0].party:
			mon.write_back(true)
			if mon.appeared:
				(results["appeared"] as Array).append(mon.id)
			if type == TRAINER:
				_keep_item(mon)
		if type == TRAINER and str(clients[1].trainer.get("group", "")) in ["leader", "elite", "champion"]:
			for mon: Gen5Battler in clients[0].party:
				befriend(mon, Gen5Mon.Friendship.BEAT_LEADER)
	if type == WILD:
		for mon: Gen5Battler in clients[1].party:
			mon.write_back(true)
	if type == FACILITY:
		for mon: Gen5Battler in clients[0].party:
			mon.record["hp"] = mon.hp
	if bool(setup.get("tally", false)):
		results["tally"] = _tally()


func _tally() -> Dictionary: ## `BattleMain_StoreResultStats`: how well the player fought.
	var own: Array[Gen5Battler] = clients[0].party
	var sum: Callable = func(of: Callable) -> int: return own.map(of).reduce(func(so_far: int, one: int) -> int: return so_far + one, 0)
	var foes: Array = _foes().map(func(client: Client) -> int: return client.party.size() - able_count(client.id))
	return {
		"turns": turn + 1, "switches": called_back[0], "no_effect": worths[0], "super_effective": worths[1], "not_very_effective": worths[2],
		"foe_no_effect": worths[3], "foe_not_very_effective": worths[5],
		"foes_fainted": foes.reduce(func(so_far: int, one: int) -> int: return so_far + one, 0),
		"own_fainted": own.size() - able_count(0), "moves_used": sum.call(func(mon: Gen5Battler) -> int: return mon.kinds_used),
		"health": sum.call(func(mon: Gen5Battler) -> int: return mon.hp) * 100 / maxi(1, sum.call(func(mon: Gen5Battler) -> int: return mon.max_hp)),
	}


func _note_seen() -> void: ## `RegisterDexMon`: whoever came out, but the player's own.
	if bool(setup.get("unregistered", false)):
		return
	for mon: Gen5Battler in mons.slice(PARTY_SIZE):
		var out: bool = mon != null and (mon.appeared or style == ROTATION and mon.id % PARTY_SIZE < HELD[ROTATION])
		var species: int = int(mon.record["species"]) if out else 0
		if species != 0 and species not in results["seen"]:
			(results["seen"] as Array).append(species)
		if species != 0:
			(results["met"] as Array).append(mon.record)


func _keep_item(mon: Gen5Battler) -> void: ## What a trainer battle takes away comes back, unless it was eaten or used up.
	var had: int = brought[mon.id]
	if had == 0 or not bool(item(had).get("consumable", false)):
		mon.record["item"] = had
	elif mon.item != had:
		mon.record["item"] = 0
