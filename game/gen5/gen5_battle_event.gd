class_name Gen5BattleEvent
extends RefCounted

## What one moment of a battle tells the rules that answer it, and what they make of it (`BattleEventVar_*`).
## Only the fields the moment has are set.

var mon: int = 0 ## Whom it is about.
var attacker: int = 0
var defender: int = 0
var targets: Array[int] = []
var action: int = 0
var move: int = 0
var original_move: int = 0 ## The one that called [member move], or itself.
var anim_move: int = 0
var type: int = 0
var category: int = 0
var target_type: int = 0
var user_types: Array = []
var defender_type: int = 0
var slot: int = 0
var priority: int = 0
var special_priority: int = 1 ## 2 to act first among equals, 0 last.
var position: int = 0
var original_position: int = 0
var old_ability: int = 0
var new_ability: int = 0
var serial: int = 0 ## Of all the stat changes of one move.
var condition: int = 0
var param: int = 0
var stat: int = 0
var amount: int = 0
var hidden: int = 0 ## The flag of whoever is out of reach.
var cause: int = 0
var turns: int = 0
var flinch: int = 0
var chance: int = 0
var accuracy_stage: int = 0
var evasion_stage: int = 0
var ignores_evasion: int = 0
var accuracy: int = 0
var max_hits: int = 0
var hits: int = 0
var each_hit: int = 0
var crit_stage: int = 0
var item: int = 0
var reaction: int = 0
var speed: int = 0
var power: int = 0
var damage: int = 0
var attack: int = 0
var defense: int = 0
var fixed: int = 0
var effectiveness: int = 0
var weather: int = 0
var endure: int = 0
var stat_mon: int = 0
var defense_stat: int = 0
var swaps: int = 0
var side: int = 0
var effect: int = 0
var result: int = 0
var text: Array = [] ## A message to show, `[bank, entry, arguments...]`.
var no_effect: int = 0
var fail: int = 0
var flag: int = 0
var same_type: int = 0
var critical: int = 0
var substitute: int = 0
var blocked: int = 0
var skip: int = 0
var trick_room: int = 0
var avoided: int = 0
var ignored: int = 0
var force_normal: int = 0
var delayed: int = 0
var reflected: int = 0
var explained: int = 0
var ratio: int = 0x1000
var ratio_min: int = 0x19A
var ratio_max: int = 0x20000

var _claimed: Dictionary = {}


## Sets a value that only the first rule may set; whether it was this one.
func claim(field: StringName, value: int = 1) -> bool:
	if _claimed.has(field):
		return false
	_claimed[field] = true
	set(field, value)
	return true


func scale(by: int) -> void: ## Multiplies [member ratio].
	ratio = clampi(ratio * by + 0x800 >> 12, ratio_min, ratio_max)


static func of(whom: int) -> Gen5BattleEvent:
	var out := Gen5BattleEvent.new()
	out.mon = whom
	return out


static func by(attacker_id: int, defender_id: int, number: int = 0) -> Gen5BattleEvent:
	var out := Gen5BattleEvent.new()
	out.attacker = attacker_id
	out.defender = defender_id
	out.move = number
	return out
