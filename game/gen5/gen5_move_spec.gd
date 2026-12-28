class_name Gen5MoveSpec
extends RefCounted

## A move's data as the battle engine reads it, from its record.

const SURE: int = 101 ## The accuracy of what never misses.
const ALWAYS_CRITICAL: int = 6

var number: int = 0
var type: int = 0
var quality: int = 0
var category: int = 0
var power: int = 0
var accuracy: int = 0
var sure: bool = false
var pp: int = 0
var priority: int = 0
var most_hits: int = 0
var condition: int = 0
var chance: int = 0 ## Of [member condition].
var duration: int = 0 ## A kind of [Gen5Condition].
var least_turns: int = 0
var most_turns: int = 0
var critical: int = 0
var always_critical: bool = false
var flinch: int = 0
var drain: int = 0
var recoil: int = 0
var heal: int = 0
var cost: int = 0 ## In HP.
var target: int = 0
var changes: Array = [] ## `[stat, stages]` each.
var change_chance: int = 0
var flags: int = 0
var effect: int = 0 ## What the trainers' scripts know it by.


static func of(record: Dictionary) -> Gen5MoveSpec:
	var out := Gen5MoveSpec.new()
	if record.is_empty():
		return out
	out._read_damage(record)
	out.number = int(record["number"])
	out.pp = int(record["pp"])
	out.priority = int(record["priority"])
	out.condition = int(record["condition"])
	out.chance = int(record["effect_chance"])
	out.duration = int(record["duration"])
	out.least_turns = int(record["turns"][0])
	out.most_turns = int(record["turns"][1])
	out.heal = maxi(0, int(record["heal"]))
	out.cost = maxi(0, -int(record["heal"]))
	out.target = int(record["target"])
	for change: Dictionary in record["stat_changes"]:
		out.changes.append([int(change["stat"]), int(change["stages"])])
		if out.changes.size() == 1:
			out.change_chance = int(change["chance"])
	out.flags = int(record["flags"])
	out.effect = int(record["effect"])
	return out


func _read_damage(record: Dictionary) -> void:
	type = int(record["type"])
	quality = int(record["quality"])
	category = int(record["class"])
	power = int(record["power"])
	sure = int(record["accuracy"]) == SURE
	accuracy = 100 if sure else int(record["accuracy"])
	most_hits = int(record["hits"][1])
	always_critical = int(record["critical"]) == ALWAYS_CRITICAL
	critical = 0 if always_critical else int(record["critical"])
	flinch = int(record["flinch"])
	drain = maxi(0, int(record["drain"]))
	recoil = maxi(0, -int(record["drain"]))


func has(flag: int) -> bool:
	return flags >> flag & 1 != 0
