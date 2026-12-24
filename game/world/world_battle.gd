class_name Gen2WorldBattleAdapter
extends RefCounted

## Scene-free preparation of overworld battle requests. The battle screen owns
## presentation and input; this boundary builds the existing battle model.

const LINK_TRAINER_CLASS: int = 12

const OUTCOME_WON: StringName = &"won"
const OUTCOME_LOST: StringName = &"lost"
const OUTCOME_CAUGHT: StringName = &"caught"
const OUTCOME_RAN: StringName = &"ran"
const OUTCOME_CANCELLED: StringName = &"cancelled"

## `CheckMagikarpArea`'s two `cp`s, the same numbers in both pins.
const GROUP_LAKE_OF_RAGE: int = 9
const MAP_LAKE_OF_RAGE: int = 6
## The four length bytes are read against feet and inches, reproducing the
## source's unit-conversion bug.
const MAGIKARP_HUGE_FEET: int = 6
const MAGIKARP_HUGE_INCHES: int = 80
const MAGIKARP_LARGE_INCHES: int = 64
const MAGIKARP_FLOOR_FEET: int = 4
const MAGIKARP_HUGE_SKIP: int = 12
const MAGIKARP_LARGE_SKIP: int = 50
const MAGIKARP_FLOOR_SKIP: int = 100
const WILD_ITEM_NONE_ROLL: int = 192
const WILD_ITEM_RARE_ROLL: int = 20


## [method prepare] off a save, for the battle screen and a mod's takeover alike.
## [param player_badges] below 0 reads the save's own.
static func prepare_world(
	data: GameData, request: Dictionary, save: Gen2SaveData,
	random: RandomNumberGenerator, player_badges: int, battle_rules: Gen2Rules
) -> Dictionary:
	var player_party: Gen2Party = Gen2SaveBattleAdapter.to_battle_party(data, save) \
		if save != null else fallback_party(data)
	var crystal: bool = Gen2WorldState.is_crystal_profile(data)
	var state: Gen2WorldState = save.world.world_state \
		if save != null and save.world != null else null
	var stamped: Dictionary = request.duplicate(true)
	var stamped_values: Variant = stamped.get("values", stamped)
	if state != null and stamped_values is Dictionary:
		(stamped_values as Dictionary)["unlocked_unowns"] = state.unlocked_unowns(crystal)
	var badges: int = player_badges
	if badges < 0:
		badges = maxi(state.badge_mask(crystal), 0) if state != null else 0
	return prepare(
		data, stamped, player_party, random, badges, battle_rules,
		save.player_id if save != null else -1
	)


## `.HandleEndOfBattle`'s write, prize and Pay Day included; none without a slot.
static func commit_battle(
	data: GameData, battle: Gen2Battle, source_save: Gen2SaveData, money: Dictionary
) -> Dictionary:
	if source_save == null or source_save.slot < 0:
		return {"ok": true}
	var save: Gen2SaveData = Gen2SaveBattleAdapter.from_world_battle(data, battle, source_save)
	if save != null and save.world != null:
		credit_earnings(save.world.world_state, money)
	var result: Dictionary = Gen2SaveStore.update(save, data)
	if bool(result["ok"]):
		Gen2WorldTransaction.copy_into(source_save, save)
	return result


static func prepare(
	data: GameData,
	request: Dictionary,
	player_party: Gen2Party,
	random: RandomNumberGenerator = null,
	player_badges: int = 0,
	battle_rules: Gen2Rules = null,
	player_id: int = -1,
) -> Dictionary:
	if data == null:
		return _failure(&"missing_player_party")

	var raw_values: Variant = request.get("values", request)
	if not raw_values is Dictionary:
		return _failure(&"invalid_battle_request")
	var values: Dictionary = (raw_values as Dictionary).duplicate(true)
	var kind: StringName = StringName(values.get("kind", &""))
	player_party = _tutor_stand_in(data, values, player_party)
	if player_party == null:
		return _failure(&"missing_player_party")
	if kind == &"battle_tower":
		for member: Gen2BattleMon in player_party.mons:
			member.restore_health()
	if player_party.is_wiped():
		return _failure(&"missing_player_party")
	var enemy_party: Gen2Party = null
	var trainer_class: int = 0
	var trainer_index: int = 0
	# wBattleType, read before the party is built: `LoadEnemyMon` branches on it.
	var battle_type: int = int(values.get("battle_type", Gen2Battle.BATTLETYPE_NORMAL))
	# `BattleRandom`, so a wild's DVs come out of the run's own sequence and a
	# replay of the same seed meets the same Pokemon.
	var generator := random if random != null else RandomNumberGenerator.new()

	match kind:
		&"wild":
			var wild: Dictionary = _wild_party(data, values, battle_type, generator)
			if not wild["ok"]:
				return wild
			enemy_party = wild["party"]
		&"trainer":
			trainer_class = int(values.get("trainer_group", 0))
			trainer_index = int(values.get("trainer_id", 0))
			enemy_party = Gen2TrainerParty.build(
				data, trainer_class, trainer_index, battle_rules, {
					"lone_attack": int(values.get("lone_attack", 0)),
					"rival_starter": int(values.get("rival_starter", 0)),
				}
			)
			if enemy_party == null:
				return _failure(&"invalid_trainer", {
					"trainer_class": trainer_class, "trainer_index": trainer_index,
				})
		&"battle_tower", &"link_battle":
			trainer_class = int(values.get("trainer_class", LINK_TRAINER_CLASS if kind == &"link_battle" else 0))
			enemy_party = _recorded_party(data, values)
		_:
			return _failure(&"unsupported_battle_kind", {"kind": kind})

	if enemy_party == null or enemy_party.is_wiped():
		return _failure(&"missing_enemy_party")
	## `BadgeStatBoosts` and `DoBadgeTypeBoosts` both `ret nz` on `wLinkMode` and
	## on `wInBattleTowerBattle`: no badge bonus outside a single-player fight.
	var badges: int = 0 if kind in [&"battle_tower", &"link_battle"] else player_badges
	var battle: Gen2Battle = Gen2Battle.create_parties(
		data, player_party, enemy_party, generator,
		kind in [&"trainer", &"battle_tower", &"link_battle"], badges, battle_rules
	)
	if battle == null:
		return _failure(&"battle_setup_failed")
	battle.battle_type = battle_type
	battle.in_battle_tower = kind == &"battle_tower"
	battle.is_link_battle = kind == &"link_battle"
	battle.gen1_stadium_cup = bool(values.get("stadium_cup", false))
	battle.gen1_ghost = StringName(values.get("gen1_ghost", &"")) == Gen1Layout.GHOST_UNIDENTIFIED
	battle.player_id = player_id
	## `InitEnemyTrainer` belongs to setting the opponent up rather than to
	## whoever draws the fight, so every host gets the class's two items, its
	## gym-leader happiness and `ComputeTrainerReward` from one place. Only a
	## `kind` of `trainer` reaches `ComputeTrainerReward`: `ReadTrainerParty`
	## returns in front of it for the Battle Tower and for a link partner.
	if trainer_class > 0:
		battle.init_enemy_trainer(trainer_class, kind == &"trainer")

	return {
		"ok": true,
		"request": values,
		"battle": battle,
		"player_party": player_party,
		"enemy_party": enemy_party,
		"trainer_class": trainer_class,
		"trainer_index": trainer_index,
		"trainer_battle": battle.is_trainer_battle,
	}


## Yellow's `.checkAnyPartyAlive` skips `AnyPartyAlive` for the Pikachu battle,
## fought before the player owns a Pokemon; a tutor sends nobody out.
static func _tutor_stand_in(data: GameData, values: Dictionary, party: Gen2Party) -> Gen2Party:
	if bool(values.get("tutorial", false)) and (party == null or party.is_wiped()):
		return fallback_party(data)
	return party


static func _recorded_party(data: GameData, values: Dictionary) -> Gen2Party:
	var members: Array = []
	for raw_mon: Variant in values.get("enemy_party", []) as Array:
		if not raw_mon is Dictionary:
			return null
		var saved: Gen2SaveMon = Gen2SaveMon.from_dict(raw_mon)
		var member: Gen2BattleMon = Gen2SaveBattleAdapter.to_battle_mon(data, saved)
		if member == null:
			return null
		members.append(member)
	return Gen2Party.create(members)


## `LoadEnemyMon` for a wild, on the run's own generator.
static func _wild_party(
	data: GameData, values: Dictionary, battle_type: int,
	generator: RandomNumberGenerator
) -> Dictionary:
	var species: int = int(values.get("pokemon", 0))
	var level: int = int(values.get("level", 0))
	if not _valid_species(data, species):
		return _failure(&"invalid_wild_species", {"species": species})
	if level < 1 or level > Gen2Experience.MAX_LEVEL:
		return _failure(&"invalid_wild_level", {"level": level})
	var species_data: Dictionary = data.species(species)
	var held_item: int = _wild_held_item(species_data, battle_type, generator)
	var wild_mon: Gen2BattleMon = Gen2BattleMon.create(
		data, species, level, data.moves_at_level(species, level),
		wild_dvs(values, battle_type, species, generator), {}, held_item
	)
	# LoadEnemyMon's .TreeMon branch: a headbutt encounter whose species is in
	# CheckSleepingTreeMon's list for the current time of day enters asleep for
	# TREEMON_SLEEP_TURNS, as any of four on Gold and Silver; the caller answers.
	if wild_mon != null and bool(values.get("asleep", false)):
		wild_mon.status = Gen2WorldTreemon.SLEEP_TURNS
	## `LoadEnemyMon`'s roaming branch, and a mod's wild: a stored `hp` and `status`.
	if wild_mon != null and int(values.get("hp", 0)) > 0:
		wild_mon.hp = clampi(int(values["hp"]), 1, wild_mon.max_hp())
	if wild_mon != null and values.has("status"):
		wild_mon.status = int(values["status"])
	return {"ok": true, "party": Gen2Party.of(wild_mon)}


## A mod's wild, a substitute's answer or an actor's request: `refused`, or `values`.
static func mod_wild(data: GameData, answer: Dictionary) -> Dictionary:
	var level: int = int(answer.get("level", 0))
	var refused: StringName = &""
	if not _valid_species(data, int(answer.get("species", 0))):
		refused = &"unknown_wild_species"
	elif level < 1 or level > Gen2Experience.MAX_LEVEL:
		refused = &"invalid_wild_level"
	elif answer.has("dvs") and (int(answer["dvs"]) < 0 or int(answer["dvs"]) > 0xFFFF):
		refused = &"invalid_wild_dvs"
	elif (answer.has("personality") or answer.has("ivs")) and PokeWildIdentity.read({"trainer_id": 0}, answer).is_empty():
		refused = &"invalid_wild_personality"
	elif answer.has("hp") and int(answer["hp"]) < 1:
		refused = &"invalid_wild_hp"
	elif answer.has("status") and not Gen2SaveValidator.is_valid_status(int(answer["status"])):
		refused = &"invalid_wild_status"
	if not refused.is_empty():
		return {"refused": refused}
	var values: Dictionary = {"pokemon": int(answer["species"]), "level": level}
	for key: String in ["dvs", "hp", "status"]:
		if answer.has(key):
			values[key] = int(answer[key])
	if answer.has("personality") or answer.has("ivs"):
		values.merge(PokeWildIdentity.read({"trainer_id": 0}, answer))
	return {"values": values}


## `BattleEnd_HandleRoamMons`' `wEnemyMon` read, plus the level and status a mod keeps.
static func enemy_record(battle: Gen2Battle) -> Dictionary:
	var enemy: Gen2BattleMon = battle.party(Gen2Battle.ENEMY).active_mon() \
		if battle != null else null
	if enemy == null:
		return {}
	return {
		"species": enemy.base_species(), "hp": enemy.hp, "dvs": enemy.dvs,
		"level": enemy.level, "status": enemy.status,
	}


## `LoadEnemyMon.WildItem`: 75% none, 23% common and 2% rare, before the DV
## bytes. A force-item encounter takes the common slot without a roll.
static func _wild_held_item(
	species_data: Dictionary, battle_type: int, generator: RandomNumberGenerator
) -> int:
	var held: Array = species_data.get("held_items", []) as Array
	var common: int = int(held[0]) if held.size() > 0 else 0
	if battle_type == Gen2Battle.BATTLETYPE_FORCEITEM:
		return common
	if generator.randi_range(0, 255) < WILD_ITEM_NONE_ROLL:
		return 0
	var rare: int = int(held[1]) if held.size() > 1 else 0
	return rare if generator.randi_range(0, 255) < WILD_ITEM_RARE_ROLL else common


## A takeover's answer in the battle screen's result shape, committed its way.
## A member above its [param levels] entry is one `EvolveAfterBattle` walks.
static func takeover_result(
	data: GameData, battle: Gen2Battle, request: Dictionary, outcome: StringName,
	levels: Array, source_save: Gen2SaveData
) -> Dictionary:
	if not outcome in [OUTCOME_WON, OUTCOME_LOST]:
		outcome = OUTCOME_RAN
	var won: bool = outcome == OUTCOME_WON
	var state: Gen2WorldState = source_save.world.world_state \
		if source_save != null and source_save.world != null else null
	var money: Dictionary = earnings(battle, state, won)["money"]
	var committed: Dictionary = commit_battle(data, battle, source_save, money)
	if not bool(committed["ok"]):
		return {"ok": false, "reason": &"battle_save_failed", "details": committed}
	var winner: Variant = null
	if outcome != OUTCOME_RAN:
		winner = Gen2Battle.PLAYER if won else Gen2Battle.ENEMY
	var result: Dictionary = {
		"ok": true, "outcome": outcome, "request": request.duplicate(true),
		"winner": winner,
		"save_written": source_save != null and source_save.slot >= 0,
		"roamers_move": battle.roamers_move_on(false),
		"enemy": enemy_record(battle),
	}
	var player: Gen2Party = battle.party(Gen2Battle.PLAYER)
	if not money.is_empty():
		result["money_awarded"] = money
	if battle.is_gen1():
		result["battle_result"] = battle.gen1_battle_result()
	if won:
		var grew: Array[int] = []
		for index: int in mini(levels.size(), player.size()):
			if player.at(index) != null and player.at(index).level > int(levels[index]):
				grew.append(index)
		result["evolvable"] = grew
		result["player_active"] = player.active_mon().species if player.active_mon() != null else 0
	elif outcome == OUTCOME_LOST:
		result["recovery"] = {"ok": true, "source": &"development"} if source_save == null \
			else {"ok": true, "source": &"save", "slot": source_save.slot}
	return result


## [constant Gen2Battle.ENDED] off a finished battle's result, or `{}`.
static func ended_event(result: Dictionary, map: Vector2i) -> Dictionary:
	if not bool(result.get("ok", false)):
		return {}
	var raw_request: Variant = result.get("request", {})
	var request: Dictionary = raw_request if raw_request is Dictionary else {}
	var raw_enemy: Variant = result.get("enemy", {})
	var enemy: Dictionary = raw_enemy if raw_enemy is Dictionary else {}
	return {
		"type": Gen2Battle.ENDED,
		"outcome": StringName(result.get("outcome", OUTCOME_CANCELLED)),
		"battle_kind": StringName(request.get("kind", &"")),
		"battle_type": int(request.get("battle_type", Gen2Battle.BATTLETYPE_NORMAL)),
		"trainer_class": int(request.get("trainer_group", 0)),
		"trainer_index": int(request.get("trainer_id", 0)),
		"species": int(enemy.get("species", 0)),
		"level": int(enemy.get("level", 0)),
		"hp": int(enemy.get("hp", 0)),
		"dvs": int(enemy.get("dvs", 0)),
		"status": int(enemy.get("status", 0)),
		"map_group": map.x,
		"map_number": map.y,
		"tag": StringName(request.get("mod_tag", &"")),
	}


## [param won] is the fight won or, in Generation 2, a ball landed (`ExitBattle`'s
## `and $f / ret nz`). Generation 1's `EndOfBattle` asks
## [method Gen2Battle.gen1_battle_result] for zero instead: a wild mon that left
## still pays Pay Day, a run or ball ([param caught]) never does. A link battle
## reaches neither `CheckPayDay`.
static func earnings(
	battle: Gen2Battle, state: Gen2WorldState, won: bool, caught: bool = false
) -> Dictionary:
	var result: Dictionary = {
		"money": {}, "prize_shown": 0, "prize_line": &"", "pay_day": 0,
	}
	if battle == null:
		return result
	var pays_day: bool = not battle.is_link_battle and (
		(battle.gen1_battle_result() == 0 and not caught) if battle.is_gen1() else won
	)
	var wallet: int = 0
	var to_mom: int = 0
	## Generation 1 has no `.CheckMomSavings`: `wAmountMoneyWon` is the whole
	## prize and `AddBCDPredef` pays it into `wPlayerMoney` as it stands.
	if won and battle.battle_reward > 0 and battle.data != null \
		and battle.data.generation == RomRegistry.GEN1:
		wallet = battle.battle_reward
		result["prize_shown"] = wallet
		result["prize_line"] = Gen2Battle.PRIZE_KEPT_IT_ALL
	elif won and battle.battle_reward > 0:
		var split: Dictionary = Gen2Battle.prize_money_split(
			battle.battle_reward,
			battle.amulet_coin,
			state.mom_savings_flags() if state != null else 0,
			state.money(Gen2WorldScriptRunner.ACCOUNT_MOMS_MONEY) if state != null else 0,
			Gen2WorldInventory.MAX_MONEY,
		)
		wallet += int(split["wallet"])
		to_mom += int(split["mom"])
		result["prize_shown"] = int(split["shown"])
		result["prize_line"] = split["line"]
	## `CheckPayDay` doubles the coins with the same Amulet Coin the prize used,
	## and does it whether or not there was a trainer to pay a prize.
	if pays_day and battle.pay_day_money > 0:
		var coins: int = battle.pay_day_money
		if battle.amulet_coin:
			coins = Gen2Battle.double_reward(coins)
		result["pay_day"] = coins
		wallet += coins
	if wallet > 0:
		(result["money"] as Dictionary)[Gen2WorldScriptRunner.ACCOUNT_YOUR_MONEY] = wallet
	if to_mom > 0:
		(result["money"] as Dictionary)[Gen2WorldScriptRunner.ACCOUNT_MOMS_MONEY] = to_mom
	return result


## `AddBattleMoneyToAccount`, which caps each account at `MAX_MONEY` on its own.
## [param money] is [method earnings]' own dictionary.
static func credit_earnings(state: Gen2WorldState, money: Dictionary) -> void:
	if state == null or money.is_empty():
		return
	var balances: Dictionary = {}
	for account: int in money:
		balances[account] = mini(
			state.money(account) + int(money[account]), Gen2WorldInventory.MAX_MONEY
		)
	state.apply_changes({}, {}, {"money": balances})


## `LoadEnemyMon`'s `.InitDVs` for a wild, which decides whether the Pokemon in
## the grass is shiny, has a bad stat or answers a different Hidden Power. Rolled
## here rather than in each of the nine callers, on the battle's own generator.
## Two cases keep an answer of their own, in the source's order: a request
## carrying `dvs` keeps it, and BATTLETYPE_FORCESHINY writes the shiny word.
static func wild_dvs(
	values: Dictionary, battle_type: int, species: int, generator: RandomNumberGenerator
) -> int:
	if values.has("dvs"):
		return int(values["dvs"])
	if battle_type == Gen2Battle.BATTLETYPE_FORCESHINY:
		return Gen2Stats.SHINY_DVS
	var rolls: int = Gen2ModHost.shiny_roll_count({
		"species": species,
		"level": int(values.get("level", 0)),
		"method": StringName(values.get("method", &"")),
		"map_group": int(values.get("map_group", -1)),
		"map_number": int(values.get("map_number", -1)),
	})
	## -1 is an unstamped request: no gate, so a preview tool or a test keeps the
	## letter it rolled.
	var unlocked: int = int(values.get("unlocked_unowns", -1))
	var word: int = _roll_dvs(generator, species, unlocked, values)
	## The charm's extra rolls sit past the source, which takes one: the first
	## shiny is kept and otherwise the last stands, so 0 and 1 are both vanilla.
	for _extra: int in maxi(0, rolls - 1):
		if Gen2Stats.is_shiny(word):
			break
		word = _roll_dvs(generator, species, unlocked, values)
	return word


## Two `BattleRandom` bytes, high byte first, rerolled while `CheckUnownLetter`
## or the Magikarp filters refuse them. Unbounded the way the source's is, and
## safe for the same reason: the mask is narrowed to the four real sets, every
## one holds letters, and a wild Unown is refused outright on an empty mask.
static func _roll_dvs(
	generator: RandomNumberGenerator, species: int, unlocked_unowns: int,
	values: Dictionary = {}
) -> int:
	var gated: bool = species == Gen2Layout.UNOWN_SPECIES and unlocked_unowns > 0
	var mask: int = unlocked_unowns & ((1 << Gen2WorldState.UNOWN_LETTER_SETS.size()) - 1)
	while true:
		var word: int = (generator.randi_range(0, 255) << 8) | generator.randi_range(0, 255)
		if gated and mask != 0 \
			and not Gen2WorldState.unown_letter_unlocked(Gen2Stats.unown_letter(word), mask):
			continue
		if _magikarp_accepted(word, species, generator, values):
			return word
	return 0


## `LoadEnemyMon.Magikarp` and `.CheckMagikarpArea`, which make a very long wild
## Magikarp rarer and a short one rarer still. False is `jr .GenerateDVs`.
static func _magikarp_accepted(
	dvs: int, species: int, generator: RandomNumberGenerator, values: Dictionary
) -> bool:
	if species != Gen2WorldPartyHost.SPECIES_MAGIKARP:
		return true
	var length: Vector2i = Gen2WorldPartyHost.magikarp_length(
		PackedByteArray([(dvs >> 8) & 0xFF, dvs & 0xFF]),
		int(values.get("player_id", 0))
	)
	if length.x == MAGIKARP_HUGE_FEET \
		and generator.randi_range(0, 255) >= MAGIKARP_HUGE_SKIP:
		if length.y >= MAGIKARP_HUGE_INCHES:
			return false
		if generator.randi_range(0, 255) >= MAGIKARP_LARGE_SKIP \
			and length.y >= MAGIKARP_LARGE_INCHES:
			return false
	if int(values.get("map_group", -1)) == GROUP_LAKE_OF_RAGE \
		or int(values.get("map_number", -1)) == MAP_LAKE_OF_RAGE:
		return true
	if generator.randi_range(0, 255) < MAGIKARP_FLOOR_SKIP:
		return true
	return length.x >= MAGIKARP_FLOOR_FEET


## `FindFirstAliveMonAndStartBattle` plays this request's track before the
## transition. The world and battle screens ask for the same track, so the
## driver continues it across the handoff.
static func music_for(
	request: Dictionary, landmark_id: int, day_period: int, crystal: bool = true
) -> int:
	var raw: Variant = request.get("values", request)
	if not raw is Dictionary:
		return Gen2Battle.MUSIC_NONE
	var values: Dictionary = raw as Dictionary
	var trainer: bool = StringName(values.get("kind", &"")) == &"trainer"
	return Gen2Battle.battle_music(
		int(values.get("battle_type", Gen2Battle.BATTLETYPE_NORMAL)),
		int(values.get("trainer_group", 0)) if trainer else 0,
		int(values.get("trainer_id", 0)) if trainer else 0,
		landmark_id, day_period, crystal,
	)


## [param first_species] of -1 takes the cache's own starter: 155 wrapped into
## Generation 1's 151 species lands on Charmander.
static func fallback_party(
	data: GameData, first_species: int = -1, level: int = 5, size: int = 2
) -> Gen2Party:
	if data == null or data.species_count() <= 0 or size < 1 or size > Gen2Party.MAX_SIZE:
		return null
	if first_species < 0:
		first_species = int((Gen2SaveStore.DEVELOPMENT_PARTY.get(
			data.generation, Gen2SaveStore.DEVELOPMENT_PARTY_GEN2
		) as Array)[0])
	var members: Array = []
	for offset: int in size:
		var species: int = wrapi(first_species + offset, 1, data.species_count() + 1)
		members.append(
			Gen2BattleMon.create(data, species, level, data.moves_at_level(species, level))
		)
	return Gen2Party.create(members)


static func _valid_species(data: GameData, species: int) -> bool:
	return species > 0 and not data.species(species).is_empty()


static func _failure(reason: StringName, details: Dictionary = {}) -> Dictionary:
	return {"ok": false, "reason": reason, "details": details.duplicate(true)}
