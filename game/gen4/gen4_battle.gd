class_name Gen4Battle
extends Gen4BattleTurn

## One battle of a Generation 4 cartridge, with nothing drawn: [method run] plays on to the next
## question or the end and returns what happened as rows for a screen to show at its own pace;
## [method answer] replies to [member request]. The cartridge's own scripts drive it.
##
## A battler is 0 for the player's right, 1 for the foe's, 2 and 3 for their partners. A `mon` in a row is
## `{species, form, shiny, gender, personality, transformed, substitute, ball, slot, weak, nickname, seals}`, a
## `panel` `{name, level, hp, max, gender, condition, exp, exp_next, caught, safari_balls}`.

const STEP_LIMIT: int = 20000 ## Far more steps than lie between two questions; reaching it means a battle that never ends.
const CONTROLS: Array[StringName] = [ ## `sBattleControlCommands`.
	&"get_battle_mon", &"start_encounter", &"trainer_message", &"show_battle_mon", &"init_command_selection", &"command_selection_input", &"calc_turn_order",
	&"check_pre_move_actions", &"branch_actions", &"check_field_conditions", &"check_mon_conditions", &"check_side_conditions", &"turn_end", &"fight", &"item",
	&"party", &"run", &"safari_ball", &"safari_bait", &"safari_rock", &"safari_wait", &"exec_script", &"before_move", &"try_move", &"primary_effect",
	&"move_failed", &"use_move", &"update_hp", &"after_move_message", &"", &"after_move_effect", &"loop_multi_hit", &"", &"loop_fainted", &"loop_spread_moves",
	&"faint_after_selfdestruct", &"trigger_after_hit_effects", &"", &"update_move_buffers", &"move_end", &"check_any_fainted", &"result", &"fight_end", &"fight_end",
]
const LEADERS: Dictionary[StringName, Array] = { ## `TrainerIsGymLeaderE4OrChampion`.
	&"diamond": [62, 64, 65, 66, 67, 68, 69, 74, 75, 76, 77, 78, 79], &"platinum": [62, 64, 65, 66, 67, 68, 69, 74, 75, 76, 77, 78, 79],
	&"heartgold": [66, 67, 70, 72, 73, 74, 75, 76, 86, 87, 88, 89, 98, 103, 104, 105, 106, 107, 108, 110, 112],
}
const BURMY: int = 412
const SANDY_TERRAINS: Array[int] = [0, 1, 4, 5, 17, 23] ## `TERRAIN_*` that leave Burmy in sand; what is under a roof makes it a trash cloak.
const TRASH_TERRAINS: Array[int] = [9, 11, 12, 13, 14, 15, 16, 18, 19, 20, 21, 22]
const RESULTS: int = BATTLE_RESULT_TRY_FLEE - 1 & ~BATTLE_RESULT_TRY_FLEE_WAIT

var control_names: Array[StringName] = []
var answers: Array[Array] = [] ## All that were given, each `[kind of the question, battler, answer]`, for a [Gen4BattleRecording].


## [param given] is what [Gen4BattleSetup] makes: `type` (`BATTLE_TYPE_*`), `status`, `player` (its records are changed in
## place), `enemy`, `enemy_b`, `partner {trainer, party}`, `trainer_a`, `trainer_b`, `trainers {battler: record}` in place of the
## cartridge's, `player_name`, `player_gender`, `ot_id`, `badges`, `money`, `options {battle_scene, battle_style}`, `terrain`,
## `weather`, `map_header`, `time`, `evolution_place` (a method of [enum Gen4Mon.Evolve]), `safari_balls`, `storage_full`, `box`,
## `free_box`, `box_names`, `met_bebe`, `date`, `language`, `chatter` 0 to 2, `caught {species: true}`, `fishing`, `ruleset`, `random`.
func _init(source: GameData, given: Dictionary) -> void:
	data = source
	files = source.gen4_files()
	family = Gen4Layout.family(source.id)
	setup = given
	random = given["random"] if given.get("random") != null else Gen3Random.new()
	battle_type = int(given.get("type", 0))
	battle_status = int(given.get("status", 0))
	battler_count = BATTLERS if battle_type & BATTLE_TYPE_DOUBLES != 0 else 2
	var options: Dictionary = given.get("options", {})
	animations_on = int(options.get("battle_scene", 0)) == 0
	battle_style = int(options.get("battle_style", 0))
	terrain = int(given.get("terrain", 0))
	map_header = int(given.get("map_header", 0))
	time_of_day = int(given.get("time", 0))
	ruleset = int(given.get("ruleset", 0))
	safari_balls = int(given.get("safari_balls", 0))
	badge_mask = int(given.get("badges", 0))
	for bit: int in Gen4BattleSetup.BADGES:
		badges += badge_mask >> bit & 1
	for control: StringName in CONTROLS:
		control_names.append(StringName("_control_" + control))
	for battler: int in BATTLERS:
		mons.append(Gen4Battler.new())
		mons[battler].index = battler
	_setup_tables()
	_setup_commands()
	_setup_ai()
	_context_init()
	_init_counters()
	_seat_trainers()
	_seat_parties()
	_rouse_party()


func _seat_trainers() -> void: ## With `BattleControllerPlayer_InitAI`.
	trainer_ids.assign([0, int(setup.get("trainer_a", 0)), int((setup.get("partner", {}) as Dictionary).get("trainer", 0)), int(setup.get("trainer_b", 0))])
	var own: Dictionary = setup.get("trainers", {})
	for battler: int in BATTLERS:
		trainers[battler] = own.get(battler, Gen4BattleSetup.trainer(data, setup, trainer_ids[battler]) if trainer_ids[battler] != 0 else {})
	trainers[0] = {"name": String(setup.get("player_name", "")), "class": int(setup.get("player_gender", 0)), "female": int(setup.get("player_gender", 0)) != 0}
	if battle_type & BATTLE_TYPE_TRAINER == 0 or battle_type & BATTLE_TYPE_NO_AI_ITEMS != 0:
		return
	for battler: int in [1, 3]:
		var place: int = battler >> 1
		for item: Variant in trainers[battler].get("items", []):
			if int(item) != 0:
				trainer_items[place][trainer_item_counts[place]] = int(item)
				trainer_item_counts[place] += 1


func _seat_parties() -> void: ## The first Pokémon able to fight, or the next one for a second battler that shares the party.
	parties = [setup["player"], setup["enemy"], (setup.get("partner", {}) as Dictionary).get("party", []), setup.get("enemy_b", [])]
	if battle_type & BATTLE_TYPE_PAL_PARK != 0:
		trainers[1] = {"name": String(parties[1][0]["ot_name"])}
	for battler: int in battler_count:
		var party: Array = _party(battler)
		var taken: int = mons[battler ^ 2].party_slot if battler > 1 and _seat(battler) != battler else NO_SLOT
		var able: Array = range(party.size()).filter(func(slot: int) -> bool: return slot != taken and _is_mon(party[slot]) and int(party[slot]["hp"]) != 0)
		mons[battler].party_slot = able[0] if not able.is_empty() else NO_SLOT
		if able.is_empty():
			switching_mask |= 1 << battler
	_init_party_order()


func _rouse_party() -> void: ## Facing a leader, the Elite Four or the champion draws both parties of the player's side closer.
	if battle_type & BATTLE_TYPE_TRAINER == 0 or trainer_class(1) not in LEADERS[family]:
		return
	for battler: int in [0, 2]:
		for mon: Dictionary in parties[battler]:
			Gen4Mon.adjust_friendship(data, mon, Gen4Mon.Friendship.BEAT_LEADER, map_header, random)


## Everything up to the next question or the end. Each row has a `kind`. Rows start together until a `sync`, which waits for all that
## runs; a `wait` only holds back what follows it. The last rows before a question or the `end` may have no `sync`:[br]
## `intro`, `encounter {battler, mon}`, `appear {battler, mon, from_ball}`, `send_out {battler, mon}`, `recall {battler, mon}`,
## `delete {battler}`, `faint {battler, mon}`, `vanish {battler, on, mon}`, `form {battler, mon}`, `sprite_kind {battler, object}`;
## `trainer {battler, class, name, class_name, female}`, `trainer_throw {battler, manner, ball}`, `trainer_slide {battler, out, position}`;
## `panel {battler, panel}`, `healthbox {battler, shown, delay, panel}`, `healthbox_refresh {battler, panel}`, `hp {battler, from, to, max}`,
## `status {battler, condition}`, `party_gauge {battler, shown, starting, balls}` with 0 none, 1 well, 2 fainted, 3 ailing a slot.
func run() -> Array[Dictionary]:
	events = []
	var steps: int = 0
	while not finished and request.is_empty():
		_tick()
		steps += 1
		if steps > STEP_LIMIT:
			push_error("%s: the battle never leaves step %d (script %s, word %d)." % [data.id, command, script_words.slice(0, 8), script_at])
			result_mask = BATTLE_RESULT_DRAW
			_finish()
	return events


## One step of the controller, for a debugger. The other kinds of row:[br]
## `message {text, bank, entry, trainer, alert}`, `clear_message`, `wait {frames, skippable}`, `sound {battler, id}`, `music {battler, id}`,
## `hit_sound {battler, strength}` with 0 normal, 1 weak, 2 strong, `victory_music {trainer_class}`, `fade_out`, `blackout {clear}`;
## `animation {move, effect, attacker, defender, damage, power, friendship, weather, chance, terrain, mons}` where a move of 0 plays the
## `BATTLE_ANIMATION_*` of `effect`, `flicker {battler}`, `mosaic {battler, size, wait}`, `background {terrain}`;
## `exp {battler, from, to, next}`, `level_up_flash {battler}`, `level_up {battler, slot, level, old, new}`, `ball_throw {battler, target, item,
## safari, shakes, caught, blocked}`, `ball_vanish {battler}`, `dex_page` and `caught_page {battler, species, mon}`, `money {change}`,
## `bag {item, change, ball}`, `refused {battler, item, reason}`, `record {battler, record}`, `end {outcome}`; for mods, `exp_gained {slot, amount, exp, bystander}` and `caught {mon, new, destination, tutorial}`.
func step() -> Array[Dictionary]:
	events = []
	if not finished and request.is_empty():
		_tick()
	return events


## Replies to [member request]; an empty answer is the B button. By the `kind` it asked with:[br]
## `action {battler, mon, safari, can_cancel_partner, balls}`: `{action}` of fight, bag, pokemon, run or cancel_partner, in a Safari ball, bait, rock, run;[br]
## `move {battler, moves}`: `{slot}`, with `target` to skip the next one; `target {battler, move, range, choices}`: `{target}`;[br]
## `item {battler, order}`: `{item, party, slot}`, the slot of a move for an Ether; `refused` rows say why it asks again;[br]
## `switch {battler, reason, can_cancel, trapped, blocked, order}`: `{party}`; `yes_no {text, bank, entry, type}`: `{yes}`;[br]
## `forget_move {battler, slot, move}`: `{slot}` of the move to forget; `nickname {battler, species, mon, to_box}`: `{nickname}`.
func answer(given: Dictionary) -> void:
	answers.append(question(request) + [given])
	reply = given if not given.is_empty() else {"cancel": true}
	request = {}


static func question(asked: Dictionary) -> Array:
	return [String(asked.get("kind", "")), int(asked.get("battler", 0))]


func party_of(battler: int) -> Array: ## The records of the party it fights from.
	return _party(battler)


func party_in_order(battler: int) -> Array: ## Those able to fight one day, in the order the player sees them in.
	var party: Array = _party(battler)
	return _party_order(battler).filter(func(slot: int) -> bool: return slot < party.size() and _is_mon(party[slot])).map(func(slot: int) -> Dictionary: return party[slot])


func shares_party(battler: int) -> bool: ## With its partner.
	return battler_count > 2 and _seat(battler) == _seat(battler ^ 2)


func _tick() -> void: ## `BattleContext_Main`.
	if not battle_ended and result_mask != 0 and result_mask & BATTLE_RESULT_TRY_FLEE_WAIT == 0:
		command = CONTROL_RESULT
	var before: int = events.size()
	var script: bool = command == CONTROL_EXEC_SCRIPT
	if command == CONTROL_CONTEST_BALL:
		_control_contest_ball()
	else:
		call(control_names[command])
	if request.is_empty():
		if not script:
			_pass(before)
		_sync()
	if command == CONTROL_END_WAIT:
		_finish()


func _finish() -> void: ## `outcome` is a `BATTLE_RESULT_*`; `evolutions` are for the field to play, in party order.
	finished = true
	if battle_type & BATTLE_TYPE_LINK == 0:
		results["pokerus"] = Gen4Mon.apply_pokerus(parties[0], random)
		Gen4Mon.spread_pokerus(parties[0], random)
	_cloak_burmy()
	var outcome: int = result_mask & RESULTS
	results["outcome"] = outcome
	results["turns"] = total_turns
	results["safari_balls"] = safari_balls
	results["evolutions"] = [] if outcome in [BATTLE_RESULT_LOSE, BATTLE_RESULT_DRAW] else _evolutions()
	_emit("end", {"outcome": outcome})


func settle(outcome: int, seen: Array, grown: Array) -> void: ## A battle fought elsewhere over these parties: its money, the Pokédex's news and who may evolve.
	result_mask = outcome
	for slot: int in grown:
		level_up_mons |= 1 << slot
	for index: int in seen:
		if index >= 0 and index < (parties[1] as Array).size() and not parties[1][index] in results["seen"]:
			(results["seen"] as Array).append(parties[1][index])
	if outcome == BATTLE_RESULT_WIN and battle_type & BATTLE_TYPE_TRAINER != 0 or outcome == BATTLE_RESULT_LOSE:
		_cmd_pay_prize_money()
	_finish()


func _cloak_burmy() -> void: ## A Burmy that fought dresses in what lies around.
	if battle_type & BATTLE_TYPE_NO_EXPERIENCE != 0:
		return
	for slot: int in parties[0].size():
		if int(parties[0][slot]["species"]) == BURMY and int(results["participants"]) & 1 << slot != 0:
			parties[0][slot]["form"] = 1 if terrain in SANDY_TERRAINS else (2 if terrain in TRASH_TERRAINS else 0)


func _evolutions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot: int in parties[0].size():
		if level_up_mons & 1 << slot == 0:
			continue
		var row: Dictionary = Gen4Mon.level_evolution_row(data, parties[0][slot], time_of_day < NIGHT, parties[0], int(setup.get("evolution_place", 0)))
		if not row.is_empty():
			out.append({"slot": slot, "species": int(row["target"]), "method": int(row["method"])})
	return out
