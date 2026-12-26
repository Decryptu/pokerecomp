class_name Gen4SuperContestPage
extends Gen4Page
## What a Super Contest shows between leaving its hall's map and coming back to it (`FieldTask_RunFullContest`,
## `FieldTask_RunPracticeCompetition`): one round after the other, each on a page of its own.

const Competition := Gen4SuperContest.Competition

var _contest: Gen4SuperContest
var _left: Array[GDScript]


func _init(of: Gen4SuperContest) -> void:
	super(of.data)
	_contest = of
	_left = _rounds(of.competition)
	top.brightness = DARK
	bottom.brightness = DARK


func step(_pad: Gen4Pad) -> void:
	if finished:
		return
	if not _left.is_empty():
		open(_left.pop_front().new(_contest))
		return
	if _contest.single():
		_contest.close_single()
	else:
		_contest.close_full()
	finish()


static func _rounds(of: Competition) -> Array[GDScript]:
	match of:
		Competition.PRACTICE_ACTING, Competition.ACTING:
			return [Gen4ContestActingPage]
		Competition.PRACTICE_DANCE, Competition.DANCE:
			return [Gen4ContestDancePage]
		Competition.PRACTICE_VISUAL, Competition.VISUAL:
			return [Gen4ContestDressPage, Gen4ContestVisualPage]
	return [Gen4ContestDressPage, Gen4ContestVisualPage, Gen4ContestDancePage, Gen4ContestActingPage]
