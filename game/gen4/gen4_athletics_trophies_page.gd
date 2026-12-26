class_name Gen4AthleticsTrophiesPage
extends Gen4AthleticsPage

## The Friendship Room's screen (overlay 99): the points of all records together, and the trophies they brought.

const TRAINER: Array[int] = [17, 16, 18, 19]
const TRAINER_AT := Vector2i(216, 40)
const EARNED_AT := Vector2i(232, 112)
const TOTAL_AT := Vector2i(176, 160)
const DIGIT_STEP: int = 32
const WINDOWS: Array[Array] = [
	[1, 0, 0, 24, 2], [1, 1, 2, 16, 2], [1, 1, 6, 16, 2], [1, 1, 10, 16, 2], [1, 1, 14, 16, 2], [1, 24, 18, 8, 2], [1, 1, 18, 22, 6], [1, 25, 21, 6, 2],
	[5, 1, 0, 20, 2], [5, 1, 2, 30, 2], [5, 1, 5, 31, 2], [5, 1, 8, 31, 2], [5, 1, 11, 30, 2], [5, 3, 14, 10, 2], [5, 24, 22, 8, 2],
]
const STARS_AT: Array[Vector2i] = [Vector2i(16, 40), Vector2i(16, 72), Vector2i(16, 104), Vector2i(16, 136)]
const FRIENDSHIP_AT := Vector2i(96, 120)
enum Entry { RETURN, POINTS, OWNER = 11, KINDS, TITLE = 16, NEXT, COURSES = 28, EVENTS, MEDALS, TOTAL, EARNED, PRAISE }


func _dress() -> void:
	bottom.colours.load(files, GRAPHICS, 56, 0, 2)
	top.colours.load(files, GRAPHICS, 59, 0, 2)
	ground(0, 3, 57, 58)
	ground(1, 0)
	ground(4, 3, 60, 61)
	ground(5, 0)
	windows(WINDOWS)
	var points: Array[int] = [0, 0, athletics.all_medals()]
	var stars: Array[int] = [0, Gen4Athletics.stars(athletics.medalists(), Gen4Athletics.MEDALIST_STEPS), 0, 0]
	for course: int in Gen4Athletics.COURSES:
		points[0] += athletics.total(course)
		stars[0] += athletics.grade(course)
	for event: int in Gen4Athletics.EVENTS:
		points[1] += athletics.firsts(event)
		stars[2] += int(athletics.has_trophy(event))
	var total: int = points[0] + points[1] + points[2]
	stars[3] = Gen4Athletics.stars(total, Gen4Athletics.POINT_STEPS)
	var earned: int = stars.reduce(func(sum: int, count: int) -> int: return sum + count)
	_write(points, stars[3], earned)
	var girl: int = athletics.state.gender
	piece(bottom, TRAINER, girl, TRAINER_AT, 0, 2, girl)
	digits(bottom, EARNED_AT, DIGIT_STEP, 2, earned)
	digits(top, TOTAL_AT, DIGIT_STEP, 4, total)
	for kind: int in STARS_AT.size():
		star_row(bottom, STARS_AT[kind], stars[kind])
	star_row(top, FRIENDSHIP_AT, stars[3])


func _write(points: Array[int], friendship: int, earned: int) -> void:
	put(0, say(Entry.OWNER, {0: athletics.state.player_name}), 1)
	for kind: int in 4:
		put(1 + kind, say(Entry.KINDS + kind))
	put(5, say(Entry.EARNED), 2)
	put(6, say(Entry.PRAISE + earned / 2))
	centre(7, say(Entry.RETURN), Gen4Font.BUTTONS)
	put(8, say(Entry.TITLE))
	put(9, say(Entry.NEXT + friendship))
	for kind: int in 3:
		put(10 + kind, say(Entry.COURSES + kind, {0: padded(points[kind], 4)}))
	put(13, say(Entry.TOTAL))
	put(14, say(Entry.POINTS))


func _answer(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.B) or pad.touched_in(RETURN_AREA):
		turn_back()
