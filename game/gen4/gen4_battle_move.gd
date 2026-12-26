class_name Gen4BattleMove
extends RefCounted

## One row of the move table (`MoveTable`) with typed fields: battles read it thousands of times a turn.

var effect: int = 0
var kind: int = 0 ## `CLASS_*`.
var power: int = 0
var type: int = 0
var accuracy: int = 0
var pp: int = 0
var effect_chance: int = 0
var range: int = 0 ## `RANGE_*`.
var priority: int = 0
var flags: int = 0 ## `MOVE_FLAG_*`.


static func from_record(row: Dictionary) -> Gen4BattleMove:
	var out := Gen4BattleMove.new()
	out.effect = int(row.get("effect", 0))
	out.kind = int(row.get("class", 0))
	out.power = int(row.get("power", 0))
	out.type = int(row.get("type", 0))
	out.accuracy = int(row.get("accuracy", 0))
	out.pp = int(row.get("pp", 0))
	out.effect_chance = int(row.get("effect_chance", 0))
	out.range = int(row.get("target", 0))
	out.priority = int(row.get("priority", 0))
	out.flags = int(row.get("flags", 0))
	return out
