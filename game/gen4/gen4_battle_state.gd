class_name Gen4BattleState
extends Gen4BattleIds

## `BattleSystem` and `BattleContext`: everything one battle keeps, the cartridge records it reads,
## and the small accessors the rest of the engine is written with.

const BATTLERS: int = 4
const PARTY_SIZE: int = 6
const NO_SLOT: int = 6
const NEUTRAL: int = 6 ## A stat stage that changes nothing.
const STAT_STAGES: Array = [[10, 40], [10, 35], [10, 30], [10, 25], [10, 20], [10, 15], [10, 10], [15, 10], [20, 10], [25, 10], [30, 10], [35, 10], [40, 10]] ## `sStatStageBoosts`.

var data: GameData
var files: Gen4Files
var family: StringName = &"platinum"
var setup: Dictionary = {}
var random: Gen3Random

var events: Array[Dictionary] = []
var request: Dictionary = {} ## What the engine waits for; see [Gen4Battle].
var reply: Variant = null
var finished: bool = false
var results: Dictionary = {"outcome": 0, "money": 0, "money_lost": 0, "leveled": [], "caught": {}, "caught_slot": -1, "to_box": false, "seen": [], "own_forms": [], "items_used": [],
	"balls_thrown": 0, "participants": 0, "turns": 0, "pokerus": false, "records": {}}

var battle_type: int = 0 ## `BATTLE_TYPE_*`.
var battle_status: int = 0 ## `BATTLE_STATUS_*`.
var battle_style: int = 0 ## `BATTLE_STYLE_*`.
var animations_on: bool = true
var terrain: int = 0
var map_header: int = 0
var time_of_day: int = 0
var ruleset: int = 0 ## `rulesetMask`, of the Battle Tower and link clubs.
var badges: int = 0 ## How many the player has.
var badge_mask: int = 0
var safari_balls: int = 0
var parties: Array = [[], [], [], []] ## Whose Pokémon a battler sends out; see [method _party].
var trainers: Array[Dictionary] = [{}, {}, {}, {}] ## `trdata` records of whoever is no player.
var trainer_ids: Array[int] = [0, 0, 0, 0]
var trainer_items: Array = [[0, 0, 0, 0], [0, 0, 0, 0]] ## What each foe has left to use.
var trainer_item_counts: Array[int] = [0, 0] ## How many each had at first.
var mons: Array[Gen4Battler] = []
var sides: Array[Gen4Battler.Side] = [Gen4Battler.Side.new(), Gen4Battler.Side.new()]
var battler_count: int = 2

var command: int = 0 ## `CONTROL_*`.
var command_next: int = 0
var field_check_state: int = 0
var field_check_temp: int = 0
var mon_check_state: int = 0
var mon_check_temp: int = 0
var side_check_state: int = 0
var side_check_temp: int = 0
var turn_start_state: int = 0
var turn_start_temp: int = 0
var after_hit_state: int = 0
var after_message_type: int = 0
var after_message_state: int = 0
var after_effect_state: int = 0
var after_effect_temp: int = 0
var before_move_state: int = 0
var try_move_state: int = 0
var status_check_state: int = 0
var ability_check_state: int = 0
var switch_in_state: int = 0
var vanished_check: int = 0

var attacker: int = 0
var attacker_temp: int = 0
var defender: int = 0
var defender_temp: int = 0
var fainted_mon: int = 0
var switched_mon: int = 0
var switched_mon_temp: int = 0
var ability_mon: int = 0
var magic_coat_mon: int = 0
var side_effect_type: int = 0
var side_effect_param: int = 0
var side_effect_flags: int = 0
var side_effect_mon: int = 0
var last_battler: int = 0
var gained_exp: int = 0
var shared_exp: int = 0
var exp_bystander: float = 0.0 ## What part of it a mod gives those that did not fight.
var exp_masks: Array[int] = [0, 0] ## `sideGetExpMask`.

var turn_counter: int = 0 ## `turnOrderCounter`.
var wait_counter: int = 0
var msg_buffer: Dictionary = {"id": 0, "tags": 0, "params": []}
var msg_battler: int = 0
var msg_attacker: int = 0
var msg_defender: int = 0
var msg_move: int = 0
var msg_item: int = 0
var msg_ability: int = 0
var msg_temp: int = 0
var calc_temp: int = 0
var script_temp: int = 0
var pay_day: int = 0
var total_turns: int = 0
var me_first_turn_order: int = 0
var field_mask: int = 0
var weather_turns: int = 0
var status_mask: int = 0 ## `battleStatusMask`.
var status_mask_2: int = 0
var damage: int = 0
var hit_damage: int = 0
var critical_boosts: int = 0
var critical_mul: int = 1
var move_power: int = 0
var power_mul: int = 10
var hp_calc: int = 0
var move_type: int = 0
var move_effect_chance: int = 0
var prize_mul: int = 1
var move_status: int = 0 ## `moveStatusFlags`.
var direct_flags: int = 0 ## `sideEffectDirectFlags`.
var indirect_flags: int = 0
var ability_flags: int = 0
var multi_hit_counter: int = 0
var multi_hit_hits: int = 0
var multi_hit_loop: bool = false
var multi_hit_checks: int = 0
var multi_hit_accuracy: int = 0
var battler_counter: int = 0
var beat_up_counter: int = 0
var action_order: Array[int] = [0, 1, 2, 3]
var speed_order: Array[int] = [0, 1, 2, 3]
var move_temp: int = 0
var move_cur: int = 0
var move_prev: int = 0
var speed_temp: int = 0
var switching_mask: int = 0 ## `battlersSwitchingMask`: the places nobody stands on.
var level_up_mons: int = 0
var fling_temp: int = 0
var fling_script: int = 0
var safari_catch_stage: int = 0
var safari_escape_count: int = 0
var run_attempts: int = 0
var battle_ended: bool = false
var magnitude: int = 0
var weather_checked: bool = false
var hp_temp: int = 0
var result_mask: int = 0 ## `BATTLE_RESULT_*`.

var _moves: Dictionary = {}
var _hold_effects: Dictionary = {}


func _next() -> int: ## `BattleSystem_RandNext`.
	return random.next()


func _emit(kind: String, row: Dictionary = {}) -> void:
	row["kind"] = kind
	events.append(row)


func _sync() -> void: ## `BattleIO_QueueIsEmpty`: the rows since the last one start together and end before the next begins.
	var last: int = events.size() - 1
	if last >= 0 and events[last].get("silent", false):
		last -= 1
	if last >= 0 and events[last]["kind"] != "sync":
		_emit("sync")


func _pass(before: int) -> void: ## A run of the script or the battle's own course that shows nothing takes its time too. [param before] is how many rows there were.
	if events.size() > before and events[-1]["kind"] in ["sync", "wait"]:
		return
	if not events.is_empty() and events[-1].get("silent", false):
		events[-1]["frames"] += 1
	else:
		_emit("wait", {"frames": 0, "skippable": false, "silent": true})


func _user() -> Gen4Battler:
	return mons[attacker]


func _target() -> Gen4Battler:
	return mons[defender & 3]


func _move(number: int) -> Gen4BattleMove:
	var found: Gen4BattleMove = _moves.get(number)
	if found == null:
		found = Gen4BattleMove.from_record(data.move(number))
		_moves[number] = found
	return found


func _effect_of(number: int) -> int:
	return _move(number).effect


func _hold_effect_of(item: int) -> Vector2i: ## An item's `HOLD_EFFECT_*` and its parameter.
	if not _hold_effects.has(item):
		var row: Dictionary = data.item(item) if item != 0 else {}
		_hold_effects[item] = Vector2i(int(row.get("hold_effect", 0)), int(row.get("hold_effect_parameter", 0)))
	return _hold_effects[item]


func _own_number(hold_effect: int) -> int: ## How this cartridge's own scripts number a `HOLD_EFFECT_*`, see [method Gen4Records.items].
	return hold_effect - int(family == &"diamond" and hold_effect > HOLD_EFFECT_GIRATINA_BOOST)


func _side(battler: int) -> int:
	return battler & 1


func _battler_type(battler: int) -> int: ## `BATTLER_TYPE_*`.
	return battler + BATTLER_TYPE_PLAYER_SIDE_SLOT_1 if battle_type & BATTLE_TYPE_DOUBLES != 0 else battler


func _has_own_party(battler: int) -> bool:
	return battle_type & BATTLE_TYPE_2VS2 != 0 or battle_type & BATTLE_TYPE_TAG != 0 and _side(battler) != 0


func _seat(battler: int) -> int: ## Whose party, name and items [param battler] goes by.
	return battler if _has_own_party(battler) or battle_type & BATTLE_TYPE_DOUBLES == 0 else battler & 1


func _party(battler: int) -> Array:
	return parties[_seat(battler)]


func _party_mon(battler: int, slot: int) -> Dictionary:
	var party: Array = _party(battler)
	return party[slot] if slot >= 0 and slot < party.size() else {}


static func _is_mon(mon: Dictionary) -> bool:
	return int(mon.get("species", 0)) != 0 and not bool(mon.get("egg", false))


func trainer_class(battler: int) -> int:
	return int(trainers[_seat(battler)].get("class", 0))


func _is_player(battler: int) -> bool: ## Whether the player picks this battler's commands.
	if battle_type & BATTLE_TYPE_AI != 0:
		return battler == 0
	return _side(battler) == 0


func _partner(battler: int) -> int:
	return battler ^ 2 if battle_type & BATTLE_TYPE_DOUBLES != 0 else battler


func _side_to_battler(side: int) -> int: ## `BattleSystem_SideToBattler`.
	return side


func _foe_in_slot(battler: int, slot: int) -> int: ## `BattleSystem_GetEnemyInSlot`: 0 is the one on the right, 2 on the left.
	if battle_type & BATTLE_TYPE_DOUBLES == 0:
		return battler ^ 1
	for other: int in battler_count:
		if other != battler and _battler_type(other) & 2 == slot and _side(other) != _side(battler):
			return other
	return battler_count


func _record(battler: int, kind: int, record: int) -> void: ## `BattleController_EmitIncrementRecord`: of the player's own for the first kind, of anybody else's for the other.
	if record != NOT_COUNTED and _is_player(battler) == (kind == BATTLER_TYPE_SOLO_PLAYER):
		results["records"][record] = int(results["records"].get(record, 0)) + 1


static func _divide(value: int, by: int) -> int: ## `BattleSystem_Divide`: never less than one point either way.
	if value == 0:
		return 0
	var out: int = value / by
	return out if out != 0 else (-1 if value < 0 else 1)


static func _lowest_bit(mask: int) -> int:
	var bit: int = 0
	while mask != 0 and mask & 1 == 0:
		mask >>= 1
		bit += 1
	return bit
