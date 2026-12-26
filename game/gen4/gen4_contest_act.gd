class_name Gen4ContestAct
extends RefCounted
## What one contestant's performance came to in one turn of the acting round (`UnkStruct_ov17_022444BC`).

const NOTHING_SAID: int = 0

var move: int = 0
var effect: int = 0
var judge: int = 0
var others: int = 0 ## How many more chose the same judge.
var score: int = 0
var before: int = 0 ## The score as the last step began.
var settled: int = 0 ## And as the pity points looked at everyone.
var extra: int = 0
var burst: int = 0 ## What a judge at full voltage gave.
var said: int = NOTHING_SAID ## The effect whose line is told in this step, of its variants [member variant].
var variant: int = 0
var words: Dictionary[StringName, int] = {} ## `{who, other, move, number, judge}`
var keeps_low: bool = false ## The voltage no longer rises for this one,
var keeps_high: bool = false ## or no longer falls.
var lowered: bool = false
var turn_kind: int = 0 ## How the next place was won, a [enum Gen4ContestActing.Turn].
var turn_rank: int = 0
var carried: int = 0 ## The effect that doubles the next turn's score.


func say(line: int, with: Dictionary) -> void: ## `ov17_02245F14`
	said = effect
	variant = line
	words.merge(with, true)
