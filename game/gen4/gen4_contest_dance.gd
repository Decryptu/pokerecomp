class_name Gen4ContestDance
extends RefCounted
## The dance round's rules (`ov17_0223DAD0`, `ov17_0224DE54`): the time of its song, who leads, and what a step is worth.
## Each leads once and shows steps for half of every measure; in the other half the three others repeat them. Time is counted
## in the screens' steps.

enum Way { NONE, UP, FRONT, LEFT, RIGHT }
enum Rating { EXCELLENT, GOOD, MISS }
enum Flourish { NONE, CLEAN, PERFECT }

const SONG_ROW: int = 12
const CHOICE_ROW: int = 8
const FINE: int = 10000 ## Parts of a step.
const MINUTE: int = 1800
const TICKS: int = 48 ## Of a song, in a beat.
const METRES: Array[Vector3i] = [Vector3i(14, 16, 32), Vector3i(15, 12, 30)] ## `Unk_ov17_02252FC4`: the timeline's screen, a measure's beats, the timeline's tiles.
const POINTS: Array[int] = [2, 1, 0]
const WINDOWS: int = 4 ## How many steps off the beat still count; the last two are only good.
const GOOD_FROM: int = 2
const FAR: int = 0xFF
const MOST_SHOWN: int = 8


class Step:
	var who: int = 0
	var time: int = 0 ## In the measure.
	var way: Way = Way.NONE
	var rating: Rating = Rating.MISS
	var beat: int = 0 ## The half beat it is the nearest to.
	var place: int = 0 ## 0 for whoever leads.
	var last: bool = false ## The last that its contestant has in the measure.
	var astray: bool = false ## On the beat, but another way than was shown.


var song: int = 0
var bpm: int = 0
var measures: int = 0 ## Of each leader.
var moves: int = 0 ## In each half of a measure.
var windows := PackedByteArray()
var metre: int = 0
var beat: int = 0 ## This and what follows in [constant FINE] parts of a step.
var intro: int = 0
var interlude: int = 0
var tick: int = 0
var measure: int = 0 ## Whole steps.
var turn: int = 0
var places: Array[int] = [3, 2, 1, 0] ## Who stands where, the leader first.
var scores := PackedInt32Array([0, 0, 0, 0])
var shown: Array[Step] = [] ## What was led in this measure.
var streaks := PackedInt32Array([0, 0, 0, 0]) ## Excellent steps in a row in this measure, by contestant.
var _missed := PackedInt32Array([0, 0, 0, 0])
var _followed := PackedInt32Array([0, 0, 0]) ## Of each rating, the three followers' together.


func _init(row: PackedByteArray, of_metre: int) -> void: ## `ov17_0223E9A4`
	song = row.decode_u16(0)
	bpm = row.decode_u16(2)
	measures = row[4]
	moves = row[5]
	windows = row.slice(8, 8 + WINDOWS)
	metre = of_metre
	beat = MINUTE * FINE / bpm
	measure = rounded(beat * METRES[metre].y)
	intro = beat * row[6]
	interlude = beat * row[7]
	tick = beat / TICKS


static func of(files: Gen4Files, rank: int, kind: int) -> Gen4ContestDance: ## `Unk_ov17_0225312C`; Diamond and Pearl have two songs, by the rank alone.
	var songs: PackedByteArray = Gen4Tables.of(files, &"contest_songs")
	var choices: PackedByteArray = Gen4Tables.of(files, &"contest_dances")
	var chosen := Vector2i(int(rank >= Gen4SuperContest.Rank.ULTRA), 0)
	if not choices.is_empty():
		var at: int = (rank * Gen4SuperContest.Kind.size() + kind) * CHOICE_ROW
		chosen = Vector2i(choices.decode_u32(at), choices.decode_u32(at + 4))
	return Gen4ContestDance.new(songs.slice(chosen.x * SONG_ROW, (chosen.x + 1) * SONG_ROW), chosen.y)


static func rounded(fine: int) -> int:
	return (fine + FINE / 2) / FINE


func half_beats() -> int: ## In a measure.
	return METRES[metre].y * 2


func starts_at() -> int: ## When this turn begins, counted from the song's start (`ov17_0224C660`).
	return measure * measures * turn + ((intro + interlude) * turn + intro) / FINE


func clock_of(ticks: int) -> int: ## Where the song has come to.
	return rounded(tick * ticks) + 1


func leader() -> int:
	return places[0]


func over() -> bool:
	return turn >= places.size()


func pass_lead() -> void: ## `ov17_0223ED9C`
	places.append(places.pop_front())
	turn += 1


func open_measure() -> void: ## `ov17_0224DF54`, `ov17_0224BC4C`
	shown.clear()
	for tally: PackedInt32Array in [streaks, _missed, _followed]:
		tally.fill(0)


func nearest(time: int) -> Vector2i: ## How far the nearest half beat is, and which it is, the earlier one of two as near (`ov17_0224DDE4`).
	var half: int = beat / 2
	var index: int = (time * FINE + half - 1) / half
	var after: int = absi(time - rounded(index * half))
	var before: int = absi(time - rounded(maxi(index - 1, 0) * half))
	return Vector2i(before, maxi(index - 1, 0)) if before <= after else Vector2i(after, index)


func rate(off: int) -> Rating: ## `ov17_0224DD90`
	for index: int in WINDOWS:
		if off <= windows[index]:
			return Rating.GOOD if index >= GOOD_FROM else Rating.EXCELLENT
	return Rating.MISS


## What [param who] in [param place] does with its step [param number] of the measure (`ov17_0224DE54`).
func judge(who: int, way: Way, time: int, place: int, number: int) -> Step:
	var out := Step.new()
	var near: Vector2i = nearest(time)
	out.who = who
	out.way = way
	out.time = time
	out.beat = near.y
	out.place = place
	out.last = number >= moves - 1
	out.rating = rate(near.x)
	if place == 0:
		return out
	var model: Step = _shown_at(near.y - half_beats() / 2)
	if model == null:
		out.rating = rate(FAR)
	elif out.rating != Rating.MISS and model.way != way:
		out.rating = Rating.MISS
		out.astray = true
	return out


func _shown_at(half_beat: int) -> Step:
	for step: Step in shown:
		if step.beat == half_beat:
			return step
	return null


func record(step: Step) -> void: ## `ov17_0224B20C`
	scores[step.who] += POINTS[step.rating]
	if step.place == 0:
		if shown.size() < MOST_SHOWN and _shown_at(step.beat) == null:
			shown.append(step)
	else:
		_followed[step.rating] += 1
	streaks[step.who] = streaks[step.who] + 1 if step.rating == Rating.EXCELLENT else 0
	if step.rating == Rating.MISS:
		_missed[step.who] += 1


func flourish(step: Step) -> Flourish: ## Whether the leader, or all the others together, did everything right by this step, just recorded.
	if not step.last:
		return Flourish.NONE
	if step.place == 0:
		if streaks[step.who] == moves:
			return Flourish.PERFECT
		return Flourish.CLEAN if _missed[step.who] == 0 else Flourish.NONE
	var all: int = moves * (places.size() - 1)
	if _followed[Rating.EXCELLENT] + _followed[Rating.GOOD] + _followed[Rating.MISS] != all or _followed[Rating.MISS] > 0:
		return Flourish.NONE
	return Flourish.PERFECT if _followed[Rating.EXCELLENT] == all else Flourish.CLEAN
