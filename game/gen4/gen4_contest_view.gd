class_name Gen4ContestView
extends Gen4BattleView
## The acting round's stage as [Gen4MoveAnimation] sees it: the performer on the right, looking at the judges, and in
## the defender's place nobody (`ov17_022444BC`).

const PLANE: int = 2 ## Of the 3D scene, behind the panels.
const FIRST_TYPE: int = 6 ## `BATTLER_TYPE_MAX`: a contest's two places come after a battle's six.
const PERFORMER: int = 0
const ASYMMETRIC: Array[int] = [99, 120, 125, 159, 201, 215, 315, 335, 359, 389, 406, 407, 467, 468] ## `IsFormSymmetrical`: never turned round.
const SHAYMIN: int = 492 ## Nor is its second form.

var performer: int = 0 ## The entrant's number.


func _init(over: Gen4Page) -> void:
	super(over, {}, {})


func _furnish(_options: Dictionary) -> void:
	contest = true
	stage = Gen4Stage.on(top, PLANE)


func says_own(_battler: int, _mon: Dictionary) -> bool:
	return performer == Gen4SuperContest.PLAYER


func type_of(battler: int) -> int:
	return FIRST_TYPE + (battler & 1)


static func turns_round(mon: Dictionary) -> bool:
	return int(mon["species"]) not in ASYMMETRIC and not (int(mon["species"]) == SHAYMIN and int(mon.get("form", 0)) == 1)


func put_mon(battler: int, mon: Dictionary, home: bool = true) -> Gen4BattleMon:
	var out: Gen4BattleMon = super(battler, mon, home)
	out.actor.flip_x = turns_round(mon)
	return out


func step(_pad: Gen4Pad) -> void:
	for mon: Gen4BattleMon in mons:
		if mon != null:
			mon.step()
	stage.step()
	top.step_sprites()
	stepped.emit()


func close() -> void:
	drop_mon(PERFORMER)
