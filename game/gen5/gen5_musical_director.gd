class_name Gen5MusicalDirector
extends RefCounted

## Runs the scripts of a Musical (`sta_act_script.c`, `script_command.c`), and the movements that they begin, on a [Gen5MusicalStage].

const MOST: int = 10
const ONE: float = 4096.0
const ITSELF: int = -1
const HELPERS := Vector2i(55, 75) ## Members of the archive `musical`: a performer's solo, by its points, and what several do together.
const SOLO_POINTS: Array[int] = [70, 40]
const HOP: int = 15
const HOP_HEIGHT: float = 8.0
const PLACE_WIDTH: float = 64.0
const COMMANDS: Array[Array] = [ ## By number: its method and how many words it reads. Those without a method are in none of the cartridges' shows.
	[&"_end", 0], [&"_wait", 1], [&"_wait_until", 1], [&"_wait_for_all", 1], [&"_open_curtain", 1], [&"_close_curtain", 1], [&"", 3],
	[&"", 3], [&"", 1], [&"_show", 2], [&"_flip", 2], [&"_move", 6], [&"_move_by", 6], [&"_rest", 1], [&"_play", 1], [&"", 2], [&"_hop", 5],
	[&"_choose", 4], [&"", 2], [&"", 1], [&"", 1], [&"", 1], [&"", 5], [&"", 2], [&"", 2], [&"", 5], [&"", 2], [&"", 10], [&"_add_light", 2],
	[&"_remove_light", 1], [&"", 5], [&"_follow", 6], [&"", 5], [&"", 2], [&"", 0], [&"", 3], [&"", 1], [&"", 0], [&"_turn", 5], [&"_face", 2],
	[&"_dress", 2], [&"_appeal", 1], [&"_focus", 1], [&"_focus_nobody", 0], [&"_offer_props", 0], [&"_take_props", 0], [&"_line_up", 2], [&"", 1],
	[&"_sing", 1], [&"_stop_singing", 0], [&"_begin_solo", 2], [&"_begin_together", 2], [&"", 3], [&"", 1],
]

var stage: Gen5MusicalStage
var _files: Gen4Files
var _scripts: Array[Part] = []
var _follows: Array[Callable] = [] ## Each true once it is done; these go before
var _moves: Array[Callable] = [] ## these.


class Part:
	extends RefCounted

	var bytes: PackedByteArray
	var at: int
	var wait: int = 0
	var frame: int = 0
	var together: bool ## It waits for the others of its kind,
	var held: bool = false ## and does so now.
	var mask: int = 0 ## Whom it is for.
	var stopped: bool = false ## For this frame,
	var over: bool = false ## for good.


	func _init(from: PackedByteArray, entry: int, with_others: bool, whom: int = 0) -> void:
		bytes = from
		at = from.decode_u32(entry * 4)
		together = with_others
		mask = whom


	func command() -> int:
		at += 2
		return bytes.decode_u16(at - 2)


	func words(count: int) -> Array[int]:
		var out: Array[int] = []
		for index: int in count:
			out.append(bytes.decode_s32(at + index * 4))
		at += count * 4
		return out


	func pause(frames: int) -> void:
		wait = frames
		stopped = true


func _init(of: Gen5MusicalStage, files: Gen4Files = null) -> void:
	stage = of
	_files = files
	_scripts.resize(MOST)


func begin(bytes: PackedByteArray) -> void: ## The show's own, and those of its four places.
	_add(Part.new(bytes, 0, true))
	for entry: int in range(2, 6):
		if bytes.decode_u32(entry * 4) != bytes.decode_u32(0):
			_add(Part.new(bytes, entry, true))


func _add(script: Part) -> void:
	var free: int = _scripts.find(null)
	if free >= 0:
		_scripts[free] = script


func done() -> bool:
	return _scripts.all(func(script: Part) -> bool: return script == null)


func tick() -> void:
	var all_held: bool = true
	for index: int in MOST:
		var script: Part = _scripts[index]
		if script == null:
			continue
		_run(script)
		if script.over:
			_scripts[index] = null
		elif script.together and not script.held:
			all_held = false
	if all_held:
		for script: Part in _scripts:
			if script != null:
				script.held = false
	_follows = _follows.filter(func(go_on: Callable) -> bool: return not go_on.call())
	_moves = _moves.filter(func(go_on: Callable) -> bool: return not go_on.call())


func _run(script: Part) -> void:
	script.wait = maxi(script.wait - 1, 0)
	script.stopped = script.wait > 0 or script.held
	while not script.stopped:
		var row: Array = COMMANDS[script.command()]
		var words: Array[int] = script.words(row[1])
		if row[0] != &"":
			call(row[0], script, words)
	script.frame += 1


static func _over(frames: int, put: Callable) -> Callable: ## [param put] is told how many of [param frames] have gone.
	var gone: Array[int] = [0]
	return func() -> bool:
		gone[0] += 1
		put.call(mini(gone[0], frames))
		return gone[0] >= frames


static func _between(from: Variant, to: Variant, gone: int, frames: int) -> Variant:
	return to if gone >= frames else from + (to - from) * gone / frames


static func _place(words: Array[int], first: int) -> Vector3:
	return Vector3(words[first], words[first + 1], words[first + 2]) / ONE


func _meant(script: Part, whom: int) -> Array[int]:
	var mask: int = script.mask if whom == ITSELF else 1 << whom
	var out: Array[int] = []
	out.assign(range(Gen5MusicalShow.STAGE).filter(func(place: int) -> bool: return mask >> place & 1 != 0))
	return out


func _each(script: Part, whom: int, tell: Callable) -> void:
	for place: int in _meant(script, whom):
		tell.call(stage.performers[place])


func _end(script: Part, _words: Array[int]) -> void:
	script.over = true
	script.stopped = true


func _wait(script: Part, words: Array[int]) -> void:
	script.pause(words[0])


func _wait_until(script: Part, words: Array[int]) -> void:
	if script.frame < words[0]:
		script.pause(words[0] - script.frame)


func _wait_for_all(script: Part, _words: Array[int]) -> void:
	script.held = script.together
	script.stopped = true


func _open_curtain(script: Part, words: Array[int]) -> void:
	_draw_curtain(script, absi(Gen5MusicalStage.OPEN - stage.curtain) / 2, Gen5MusicalStage.OPEN, words[0])


func _close_curtain(script: Part, words: Array[int]) -> void:
	_draw_curtain(script, stage.curtain / 2, 0, words[0])
	stage.applaud()


func _draw_curtain(script: Part, frames: int, to: int, waits: int) -> void:
	var from: int = stage.curtain
	_moves.append(_over(frames, func(gone: int) -> void: stage.curtain = _between(from, to, gone, frames)))
	if waits == 1 and frames > 0:
		script.pause(frames)


func _scroll_to(frames: int, to: int) -> void:
	var from: int = stage.scroll
	_moves.append(_over(frames, func(gone: int) -> void:
		stage.heads_for = _between(from, to, gone, frames)
		stage.led = stage.led and gone < frames))


func _show(script: Part, words: Array[int]) -> void:
	_each(script, words[0], func(who: Gen5MusicalPerformer) -> void: who.shown = words[1] != 0)


func _flip(script: Part, words: Array[int]) -> void:
	_each(script, words[0], func(who: Gen5MusicalPerformer) -> void: who.flipped = words[1] != 0 and not who.one_way)


func _face(script: Part, words: Array[int]) -> void:
	_each(script, words[0], func(who: Gen5MusicalPerformer) -> void: who.front = words[1] != 0)


func _dress(script: Part, words: Array[int]) -> void:
	_each(script, words[0], func(who: Gen5MusicalPerformer) -> void: who.dressed = words[1] != 0)


func _rest(script: Part, words: Array[int]) -> void:
	_each(script, words[0], func(who: Gen5MusicalPerformer) -> void: who.rest(true))


func _play(script: Part, words: Array[int]) -> void:
	_each(script, words[0], func(who: Gen5MusicalPerformer) -> void: who.rest(false))


func _move(script: Part, words: Array[int]) -> void:
	_move_each(script, words, func(_from: Vector3) -> Vector3: return _place(words, 2))


func _move_by(script: Part, words: Array[int]) -> void:
	_move_each(script, words, func(from: Vector3) -> Vector3: return from + _place(words, 2))


func _move_each(script: Part, words: Array[int], where: Callable) -> void:
	_each(script, words[0], func(who: Gen5MusicalPerformer) -> void:
		if words[1] == 0:
			who.at = where.call(who.at)
		else:
			_walk(who, where.call(who.at), words[1]))
	if words[5] == 1:
		script.pause(words[1])


func _walk(who: Gen5MusicalPerformer, to: Vector3, frames: int) -> void:
	var from: Vector3 = who.at
	_moves.append(_over(frames, func(gone: int) -> void: who.at = _between(from, to, gone, frames)))


func _hop(script: Part, words: Array[int]) -> void:
	_each(script, words[0], func(who: Gen5MusicalPerformer) -> void: _hop_on(who, words[1], words[2], words[3] / ONE))
	if words[4] == 1:
		script.pause(words[1] * words[2])


func _hop_on(who: Gen5MusicalPerformer, period: int, times: int, height: float) -> void:
	_moves.append(_over(period * times, func(gone: int) -> void: who.hop(sin(PI * (gone % period) / period) * height)))


func _turn(script: Part, words: Array[int]) -> void: ## In degrees.
	_each(script, words[0], func(who: Gen5MusicalPerformer) -> void:
		_moves.append(_over(words[1], func(gone: int) -> void: who.lean(_between(words[2], words[2] + words[3], gone, words[1])))))
	if words[4] == 1:
		script.pause(words[1])


func _choose(script: Part, words: Array[int]) -> void:
	script.mask = 0
	for place: int in words.size():
		script.mask |= int(words[place] == 1) << place


func _add_light(_script: Part, words: Array[int]) -> void:
	stage.light(words[0], Vector3.ZERO)


func _remove_light(_script: Part, words: Array[int]) -> void:
	stage.put_out(words[0])


func _follow(script: Part, words: Array[int]) -> void:
	var light: int = words[0]
	_each(script, words[1], func(who: Gen5MusicalPerformer) -> void:
		if words[2] == 0:
			_shine(light, who.at + _place(words, 3))
		else:
			_follows.append(_over(words[2], func(_gone: int) -> void: _shine(light, who.at + _place(words, 3)))))


func _shine(light: int, at: Vector3) -> void: ## One that is out stays so.
	if stage.lights.has(light):
		stage.lights[light] = at


func _appeal(script: Part, words: Array[int]) -> void:
	for place: int in _meant(script, words[0]):
		stage.appeal(place)


func _focus(script: Part, words: Array[int]) -> void:
	for place: int in _meant(script, words[0]):
		stage.focus(place)


func _focus_nobody(_script: Part, _words: Array[int]) -> void:
	stage.focus(Gen5MusicalStage.NOBODY)


func _offer_props(_script: Part, _words: Array[int]) -> void:
	stage.props_offered.emit(true)
	stage.tempt(Gen5MusicalStage.When.AT_ITS_TIME)


func _take_props(_script: Part, _words: Array[int]) -> void:
	stage.props_offered.emit(false)


func _line_up(script: Part, words: Array[int]) -> void: ## About the one with the most points, hopping.
	var best: int = stage.best()
	var ranks: Array[int] = ranks_about(best, stage.performers.map(func(who: Gen5MusicalPerformer) -> float: return who.at.x))
	var middle: Vector3 = stage.performers[best].at
	var farthest: int = ranks.map(func(rank: int) -> int: return absi(rank)).max()
	var sum: float = 0.0
	for place: int in ranks.size():
		var who: Gen5MusicalPerformer = stage.performers[place]
		var to := Vector3(middle.x + ranks[place] * PLACE_WIDTH, who.at.y, who.at.z)
		var frames: int = absi(ranks[place]) * words[0] / maxi(farthest, 1)
		_walk(who, to, frames)
		if frames > 0:
			_hop_on(who, HOP, ceili(float(frames) / HOP), HOP_HEIGHT)
		sum += to.x
	_scroll_to(words[0], int(sum / ranks.size() - Gen4Surface.SIZE.x / 2.0))
	stage.led = true
	stage.fixed = true
	if words[1] == 1:
		script.pause(words[0])


static func ranks_about(best: int, stands: Array) -> Array[int]: ## How many places from the best each comes, on its own side.
	var out: Array[int] = []
	for place: int in stands.size():
		var away: float = stands[place] - stands[best]
		var nearer: Callable = func(other: float) -> bool: return (other - stands[best]) * signf(away) >= 0.0 and absf(other - stands[best]) < absf(away)
		out.append(int(signf(away)) * stands.filter(nearer).size())
	return out


func _sing(_script: Part, words: Array[int]) -> void:
	stage.sang.emit(words[0])


func _stop_singing(_script: Part, _words: Array[int]) -> void:
	stage.sang.emit(0)


func _begin_solo(_script: Part, words: Array[int]) -> void:
	var entry: int = SOLO_POINTS.filter(func(least: int) -> bool: return stage.performers[words[0]].points < least).size()
	_add(Part.new(_files.unpacked(&"musical", HELPERS.x + words[1]), entry, false, 1 << words[0]))
	stage.tempt(Gen5MusicalStage.When.IN_ITS_SOLO, words[0])


func _begin_together(script: Part, words: Array[int]) -> void:
	var mask: int = _meant(script, words[0]).reduce(func(sum: int, place: int) -> int: return sum | 1 << place, 0)
	_add(Part.new(_files.unpacked(&"musical", HELPERS.y + words[1]), 0, false, mask))
