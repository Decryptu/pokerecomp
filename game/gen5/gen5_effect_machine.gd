class_name Gen5EffectMachine
extends RefCounted

## Plays the scripts of a battle's animations (`btlv_effvm.c`): a move's by its number, the view's own
## effects from [constant EFFECTS] on. One [method tick] is a sixtieth of a second.

enum Has { TARGET, VARIANT, POWER, SHAKES, CAUGHT, CRITICAL, ITEM } ## What it is played with, as a script's variables have it from [constant GIVEN] on.
enum Wait { ALL, CAMERA, PARTICLES, FIGHTERS, TRAINERS, BACKCLOTH, GROUNDS, SCENERY, STAGE, COLOURS, SOUNDS, SOUND_1, SOUND_2, SOUND_4, SOUND_3, SOUND_0, CRY, WINDOW, SHIMMER, WAVE }
enum Fades { GROUNDS, SCENERY, STAGE, BACKCLOTH, ALL }
enum Hides { STAGE, SCENERY, BACKCLOTH, FIRST_SIDE, SECOND_SIDE }
enum Veil { SHOW, HIDE, TURN, KEEP_AND_HIDE, GIVE_BACK, GIVE_ALL_BACK }
enum Hold { GO_ON, STOP, FREEZE, THAW }
enum Is { SAME, OTHER, LESS, MORE, NOT_MORE, NOT_LESS }
const MOVES: StringName = &"waza_seq"
const VIEWS: StringName = &"be_seq"
const EFFECTS: int = 0x231
const FIRST_VARIANT: int = 4
const VARIANT_SIZE: int = 0x38
const STEP_ASIDE: int = EFFECTS + 51 ## Of one behind its substitute,
const STEP_BACK: int = EFFECTS + 52 ## which these make for a while, the first until the second is played:
const HITS_BEGIN: int = 0x27E
const HITS_END: int = 0x291
const SHOW_AGAIN: int = 0x286
const RISES: Array[int] = [0x261, 0x262]
const CLEARS_MESSAGE: int = 0x256 ## Effects from here on.
const TRANSFORM: int = 144
const BATON_PASS: int = 226
const ALLY_SWITCH: int = 502
const BECOMES_ANOTHER: Array[int] = [TRANSFORM, 119, 267] ## Mirror Move and Nature Power too.
const FORESEEN: Array[int] = [248, 353]
const HUSHED: int = 0x6B ## The music, while a move is shown,
const LOUD: int = 0x7F
const HUSH_TICKS: int = 20
const BLACKER: int = 31 ## The alpha of a script that wants no picture before the battle.
const GIVEN: int = 9
const VALUE: int = 16
const BALL_OF_ATTACKER: int = 9
const NONE_BALL: int = 4
const LAST_BALL: int = 25
const FACTS: Dictionary[int, StringName] = {0: &"weight", 20: &"shiny", 29: &"floats", 44: &"stops", 58: &"of_n", 67: &"famous"} ## Eight positions' each, then the attacker's.
const POSITIONS: int = 8
const Who := Gen5EffectTargets.Who
const OPS: Array[Array] = [ ## Whose, which method, and how many words follow.
	[&"camera", &"go_to", 5], [&"camera", &"go", 10], [&"camera", &"turn", 6], [&"camera", &"shake", 6], [&"", &"_set_mode", 2], [&"camera", &"keep", 0],
	[&"emitters", &"load_file", 1], [&"emitters", &"add", 11], [&"emitters", &"add_there", 15], [&"emitters", &"add_on_screen", 11], [&"emitters", &"add_all", 10], [&"emitters", &"delete", 1],
	[&"emitters", &"send", 11], [&"emitters", &"send_from", 13], [&"emitters", &"send_on_screen", 11], [&"emitters", &"send_from_on_screen", 13], [&"emitters", &"circle", 10],
	[&"emitters", &"circle_on_screen", 10],
	[&"", &"_move", 7], [&"", &"_circle", 9], [&"", &"_shake", 6], [&"", &"_stretch", 7], [&"", &"_rotate", 6], [&"", &"_clear", 6], [&"", &"_coarsen", 6], [&"", &"_blink", 4], [&"", &"_hold", 2],
	[&"", &"_fade_fighters", 5], [&"", &"_veil", 2], [&"", &"_shade", 2], [&"", &"_stretch_shadow", 7],
	[&"", &"_remove", 1], [&"", &"_set_trainer", 5], [&"", &"_move_trainer", 8], [&"", &"_play_trainer", 2], [&"", &"_remove_trainer", 1],
	[&"", &"_hang", 1], [&"", &"_move_backcloth", 6], [&"", &"_ripple", 6], [&"", &"_shimmer", 2], [&"", &"_hang_before", 1], [&"", &"_see_through", 6], [&"", &"_fade", 5], [&"", &"_hide", 2],
	[&"", &"_open_window", 7],
	[&"actors", &"add", 7], [&"actors", &"move", 7], [&"actors", &"resize", 7], [&"actors", &"play", 2], [&"actors", &"fade", 5], [&"actors", &"remove", 1],
	[&"", &"_show_boxes", 2], [&"sounds", &"play", 9], [&"sounds", &"stop", 1], [&"sounds", &"pan", 8], [&"sounds", &"slide", 9],
	[&"", &"_wait", 1], [&"", &"_wait_ticks", 1], [&"", &"_set_yield", 1], [&"", &"_if", 4], [&"", &"_if_variable", 4], [&"", &"_if_standing", 3], [&"", &"_set_value", 1], [&"", &"_load_value", 1],
	[&"", &"_set_variable", 2], [&"", &"_set_doll", 3], [&"", &"_transform", 0], [&"sounds", &"cry", 7], [&"", &"_set_ball", 1], [&"actors", &"add_ball", 6],
	[&"", &"_call", 3], [&"", &"_return", 0], [&"", &"_jump", 1], [&"", &"_wait_outside", 0], [&"", &"_change", 1], [&"", &"_give_side_back", 1], [&"", &"_reverse", 1], [&"", &"_end", 0],
]

var view: Gen5BattleView
var targets: Gen5EffectTargets
var camera: Gen5EffectCamera
var emitters: Gen5EffectEmitters
var actors: Gen5EffectActors
var sounds: Gen5EffectSounds
var number: int = -1 ## Of the script it was asked for.
var is_move: bool = false
var attacker: int = Gen5EffectTargets.NONE
var defender: int = Gen5EffectTargets.NONE
var given := PackedInt32Array([0, 0, 0, 0, 0, 0, 0]) ## By [enum Has].
var deep: bool = true ## Whether those who fight are as large as they are near while the camera moves.
var scaled: bool = false
var idles: int = 0 ## `messageIdleNeedsRestore`, for the scripts.
var _script := PackedByteArray()
var _at: int = -1 ## In it, or none.
var _value: int = 0
var _ball_of: int = Gen5EffectTargets.NONE ## Whose, or the item's.
var _yields: bool = true
var _awaited := Callable() ## True once the script goes on, a tick later.
var _outside: bool = false
var _calls: Array[Array] = []
var _first: Array = [] ## The script and place that wait for the step aside to be over.
var _aside: bool = false
var _hits: bool = false
var _last := Vector2i(-1, -1)
var _sides: Array[Vector2i] = [] ## Side and who has been given back.


func _init(shown: Gen5BattleView) -> void:
	view = shown
	targets = Gen5EffectTargets.new(self)
	camera = Gen5EffectCamera.new(self)
	emitters = Gen5EffectEmitters.new(self)
	actors = Gen5EffectActors.new(self)
	sounds = Gen5EffectSounds.new(self)


# --- Its flow -------------------------------------------------------------------------------------------------------

func running() -> bool:
	return not _script.is_empty()


func waits_outside() -> bool: ## For [method go_on].
	return _outside


func go_on() -> void:
	_outside = false


func play(script: int, from: int, to: int, with: Dictionary[Has, int] = {}) -> void:
	sounds.forget()
	for index: int in given.size():
		given[index] = with.get(index as Has, 0)
	attacker = from
	defender = to
	deep = true
	number = script
	if script in RISES and _last == Vector2i(script, from):
		return
	_last = Vector2i(script, from)
	is_move = script < EFFECTS
	_script = _file(script)
	if _script.size() < FIRST_VARIANT: # A number that no file has.
		_script = PackedByteArray()
		return
	if is_move:
		if script not in BECOMES_ANOTHER:
			view.show_boxes(false)
		view.show_layers(false)
		view.hush(LOUD, HUSHED, HUSH_TICKS)
	elif script >= CLEARS_MESSAGE:
		view.clear_faded_message()
	if _script[0] <= given[Has.VARIANT]:
		given[Has.VARIANT] = 0
	var start: int = _start(given[Has.VARIANT])
	if script == HITS_BEGIN:
		_hits = true
	elif script == HITS_END:
		_hits = false
	if _behind_doll() and (script == HITS_BEGIN or is_move and script != TRANSFORM and not _aside):
		_aside = script == HITS_BEGIN
		_first = [_script, start]
		_script = _file(STEP_ASIDE)
		is_move = false
		start = _start(0)
	_begin(start)


func _file(script: int) -> PackedByteArray:
	return view.files.member(MOVES if script < EFFECTS else VIEWS, script if script < EFFECTS else script - EFFECTS)


func _start(variant: int) -> int:
	return _script.decode_u32(FIRST_VARIANT + variant * VARIANT_SIZE)


func _begin(place: int) -> void:
	_at = place
	_value = 0
	_yields = true
	_awaited = Callable()
	_outside = false
	_ball_of = Gen5EffectTargets.NONE
	sounds.played = false


func _behind_doll() -> bool:
	if view.standing(attacker) == null or number in BECOMES_ANOTHER or number in FORESEEN and given[Has.VARIANT] == 1:
		return false
	return view.facts[attacker].get("substitute", false)


func tick() -> void:
	if not running():
		return
	if _awaited.is_valid():
		if _awaited.call():
			_awaited = Callable()
	elif _at < 0:
		_finish()
	else:
		while not _step():
			pass


func _finish() -> void:
	view.show_boxes(true)
	if is_move:
		view.hush(HUSHED, LOUD, HUSH_TICKS)
	_script = PackedByteArray()


func _step() -> bool: ## Whether the script rests until the next tick.
	var op: Array = OPS[_script.decode_u16(_at)]
	var count: int = op[2]
	var with: PackedInt32Array = _script.slice(_at + 2, _at + 2 + count * 4).to_int32_array()
	_at += 2 + count * 4
	var whose: Object = self if op[0] == &"" else get(op[0])
	whose.call(op[1], with) if count > 0 or op[0] != &"" else whose.call(op[1])
	return _yields or _awaited.is_valid() or _at < 0


func wait_once() -> void: ## For what is sent to the picture memory between two frames.
	_awaited = func() -> bool: return true


func tick_effects() -> void: ## What the scripts have set going, besides the particles.
	sounds.tick()
	actors.tick()
	view.backcloth.tick()
	_sides = _sides.filter(_step_side)


func _wait(with: PackedInt32Array) -> void:
	_yields = true
	_awaited = _over.bind(with[0])


func _wait_ticks(with: PackedInt32Array) -> void:
	_yields = true
	var left: Array[int] = [with[0]]
	_awaited = func() -> bool:
		left[0] -= 1
		return left[0] <= 0


func _wait_outside() -> void:
	_yields = true
	_outside = true
	_awaited = func() -> bool: return not _outside


func _over(what: int) -> bool: ## `BattleViewEffectVM_WaitNative`.
	if what <= Wait.CAMERA and not camera.still():
		return false
	if what >= Wait.SOUND_1 and what <= Wait.SOUND_0:
		return sounds.quiet([1, 2, 4, 3, 0][what - Wait.SOUND_1])
	match what:
		Wait.ALL:
			return [Wait.FIGHTERS, Wait.PARTICLES, Wait.BACKCLOTH, Wait.STAGE, Wait.COLOURS, Wait.WINDOW, Wait.SHIMMER, Wait.WAVE].all(_over)
		Wait.PARTICLES:
			return emitters.quiet()
		Wait.FIGHTERS:
			return not view.arena.fighters.any(func(fighter: Gen5Fighter) -> bool: return fighter != null and fighter.busy())
		Wait.TRAINERS:
			return not view.trainers_play()
		Wait.BACKCLOTH:
			return not view.backcloth.moving()
		Wait.GROUNDS, Wait.SCENERY:
			return not view.arena.fades[what - Wait.GROUNDS].running
		Wait.STAGE:
			return not view.arena.fades[0].running and not view.arena.fades[1].running
		Wait.COLOURS:
			return not view.backcloth.fading()
		Wait.SOUNDS:
			return sounds.quiet()
		Wait.CRY:
			return sounds.cried()
		Wait.WINDOW:
			return not view.backcloth.opening()
		Wait.SHIMMER:
			return not view.backcloth.shimmering()
		Wait.WAVE:
			return not view.backcloth.waving()
	return true


func _set_yield(with: PackedInt32Array) -> void:
	_yields = with[0] != 0


func _jump(with: PackedInt32Array) -> void:
	_at += with[0]


func _if(with: PackedInt32Array) -> void:
	_jump_if(_variable(with[0]), with[1], with[2], with[3])


func _if_variable(with: PackedInt32Array) -> void:
	_jump_if(_variable(with[0]), with[1], _variable(with[2]), with[3])


func _if_standing(with: PackedInt32Array) -> void:
	_jump_if(int(view.standing(with[0]) != null), Is.SAME, with[1], with[2])


func _jump_if(value: int, is_so: int, other: int, by: int) -> void:
	if [value == other, value != other, value < other, value > other, value <= other, value >= other][is_so]:
		_at += by


func _set_value(with: PackedInt32Array) -> void:
	_value = with[0]


func _load_value(with: PackedInt32Array) -> void:
	_value = _variable(with[0])


func _variable(id: int) -> int:
	for first: int in FACTS:
		if id >= first and id <= first + POSITIONS and id != GIVEN:
			return view.fact(attacker if id == first + POSITIONS else id - first, FACTS[first])
	if id >= GIVEN and id < GIVEN + given.size():
		return given[id - GIVEN]
	if id >= 40 and id < 44:
		return view.trainer_classes[id - 40]
	match id:
		VALUE: return _value
		17: return attacker
		18: return int(view.hidden(attacker))
		19: return attacker & 1
		38: return int(view.multi)
		39: return view.arena.style
		53: return int(scaled)
		54: return int(camera.kept)
		55: return idles
		56: return int(camera.locked)
		57: return defender
	return 0


func _set_variable(with: PackedInt32Array) -> void:
	if with[0] >= GIVEN and with[0] < GIVEN + given.size():
		given[with[0] - GIVEN] = with[1]
	match with[0]:
		53: scaled = with[1] != 0
		54: camera.kept = with[1] != 0
		55: idles = with[1]
		56: camera.locked = with[1] != 0


func _call(with: PackedInt32Array) -> void:
	_calls.append([attacker, defender, _script, _value, _at])
	if with[1] != Who.ATTACKER:
		attacker = with[1]
	if with[2] != Who.DEFENDER:
		defender = with[2]
	_change(with)


func _return() -> void: ## Some scripts are only there to be called.
	if _calls.is_empty():
		_end()
		return
	var back: Array = _calls.pop_back()
	attacker = back[0]
	defender = back[1]
	_script = back[2]
	_value = back[3]
	_at = back[4]


func _change(with: PackedInt32Array) -> void:
	_script = _file(with[0])
	_value = 0
	_at = _start(0)


func _end() -> void:
	stop()
	view.reset_fighters()
	_at = -1
	if not _first.is_empty():
		_script = _first[0]
		is_move = true
		view.show_layers(false)
		_begin(_first[1])
		_first = []
	elif _aside and number == HITS_END:
		_aside = false
		_step_back()
	elif (is_move or number == SHOW_AGAIN) and number not in [TRANSFORM, BATON_PASS] and not _aside and _behind_doll():
		if number == ALLY_SWITCH:
			view.standing(attacker).visible = true
		_step_back()
	elif not _hits:
		view.show_layers(true)
	_yields = true


func _step_back() -> void:
	number = STEP_BACK
	is_move = false
	_script = _file(STEP_BACK)
	_begin(_start(0))


func abandon() -> void: ## `BattleViewEffect_Stop`
	if running():
		stop()
		view.reset_fighters()
		_first = []
		_script = PackedByteArray()
		_at = -1


func stop() -> void: ## All it had set going.
	emitters.clear()
	actors.clear()
	sounds.end()
	_calls.clear()
	_sides.clear()
	view.backcloth.take_down()


# --- Those who fight ------------------------------------------------------------------------------------------------

func ball() -> int:
	var out: int = view.ball_of(given[Has.ITEM]) if _ball_of < 0 else view.fact(_ball_of, &"ball")
	return out if out > 0 and out <= LAST_BALL else NONE_BALL


func _set_ball(with: PackedInt32Array) -> void:
	_ball_of = attacker if with[0] == BALL_OF_ATTACKER else with[0] if with[0] < POSITIONS else Gen5EffectTargets.NONE


func set_depth() -> void: ## As the camera sets out for anywhere but home.
	view.flatten(not deep)


func _set_mode(with: PackedInt32Array) -> void:
	if with[1] == 0:
		deep = with[0] == 1
		set_depth()
		return
	for position: int in targets.several(Who.ATTACKER):
		view.arena.flatten(position, with[0] != 1)


func _each(who: int, does: Callable) -> void:
	for position: int in targets.several(who):
		does.call(view.standing(position))


func _move(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void: fighter.move(with[1], Vector3i(with[2], with[3], 0), with[4], with[5], with[6]))


func _circle(with: PackedInt32Array) -> void:
	if with[7] >> NdsFixed.SHIFT == 0:
		return
	_each(with[0], func(fighter: Gen5Fighter) -> void:
		fighter.circle(with[1], with[2], with[3], with[4], with[5] >> NdsFixed.SHIFT, with[6] >> NdsFixed.SHIFT, with[7] >> NdsFixed.SHIFT, with[8]))


func _shake(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void: fighter.shake(with[1] != 0, with[2], with[3], with[4], with[5]))


func _stretch(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void: fighter.stretch(with[1], Vector3i(with[2], with[3], NdsFixed.ONE), with[4], with[5], with[6]))


func _stretch_shadow(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void: fighter.stretch_shadow(with[1], Vector3i(with[2], with[3], NdsFixed.ONE), with[4], with[5], with[6]))


func _rotate(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void: fighter.rotate_by(with[1], with[2], with[3], with[4], with[5]))


func _clear(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void: fighter.clear_to(with[1], with[2], with[3], with[4], with[5]))


func _coarsen(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void: fighter.coarsen(with[1], with[2], with[3], with[4], with[5]))


func _blink(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void: fighter.blink(with[2], maxi(with[3], 1)))


func _hold(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void:
		if with[1] in [Hold.FREEZE, Hold.THAW]:
			fighter.puppet.frozen = with[1] == Hold.FREEZE
		else:
			fighter.puppet.held = with[1] == Hold.STOP)


func _fade_fighters(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void: fighter.fade(with[1], with[2], with[3], Gen5Fade.colour_of(with[4])))


func _shade(with: PackedInt32Array) -> void:
	_each(with[0], func(fighter: Gen5Fighter) -> void: fighter.shaded = with[1] == 0)


func _veil(with: PackedInt32Array) -> void:
	if with[1] == Veil.GIVE_ALL_BACK: # After waiting for another player only.
		return
	for position: int in targets.several(with[0]):
		var fighter: Gen5Fighter = view.standing(position)
		match with[1]:
			Veil.SHOW, Veil.HIDE:
				fighter.visible = with[1] == Veil.SHOW
			Veil.TURN:
				fighter.visible = not fighter.visible
			Veil.KEEP_AND_HIDE:
				view.facts[position]["veiled"] = not fighter.visible
				fighter.visible = false
			Veil.GIVE_BACK:
				fighter.visible = fighter.visible or not view.facts[position].get("veiled", false)
				view.facts[position]["veiled"] = false


func _give_side_back(with: PackedInt32Array) -> void:
	_sides.append(Vector2i(int(with[0] != 0), 0))


func _step_side(waiting: Vector2i) -> bool: ## Whether some of them are still busy.
	var over: bool = true
	for position: int in range(waiting.x, POSITIONS, 2):
		var fighter: Gen5Fighter = view.standing(position)
		if fighter == null:
			continue
		if fighter.busy():
			over = false
		else:
			fighter.puppet.held = false
			fighter.shaded = true
	return not over


func _remove(with: PackedInt32Array) -> void:
	for position: int in targets.several(with[0]):
		view.remove(position)


func _set_doll(with: PackedInt32Array) -> void:
	for position: int in targets.several(with[1]):
		view.set_doll(position, with[0] != 0, with[2] != 0)


func _transform() -> void:
	view.transform(attacker, defender)


func _reverse(_with: PackedInt32Array) -> void: ## `BattleViewEffect_SetPokemonReverse`: only the order the hardware draws its parts in.
	pass


func _show_boxes(with: PackedInt32Array) -> void:
	view.move_boxes(with[0], with[1])


# --- Trainers -------------------------------------------------------------------------------------------------------

func _set_trainer(with: PackedInt32Array) -> void:
	view.put_trainer(targets.one(with[1]), _value if with[0] == -1 else with[0], Vector3i(with[2], with[3], with[4]))


func _move_trainer(with: PackedInt32Array) -> void:
	var fighter: Gen5Fighter = view.standing(with[0])
	if fighter != null:
		view.play_trainer(with[0], 1)
		fighter.move(with[1], Vector3i(with[2], with[3], with[4]), with[5], with[6], with[7])


func _play_trainer(with: PackedInt32Array) -> void:
	view.play_trainer(with[0], with[1])


func _remove_trainer(with: PackedInt32Array) -> void:
	view.remove(with[0])


# --- The stage and what hangs behind it ------------------------------------------------------------------------------

func _hang(with: PackedInt32Array) -> void:
	view.backcloth.show_file(with[0])
	view.backcloth.visible = view.page.top.layer(3).visible


func _move_backcloth(with: PackedInt32Array) -> void:
	view.backcloth.move(with[0], Vector2i(with[1], with[2]), with[3], with[4], with[5], targets.one(Who.ATTACKER) & 1 != 0)


func _ripple(with: PackedInt32Array) -> void:
	view.backcloth.ripple(with[0] != 0, with[1], with[2], with[3], with[4], with[5])


func _shimmer(with: PackedInt32Array) -> void:
	view.backcloth.shimmer(with[0], with[1])


func _hang_before(with: PackedInt32Array) -> void:
	view.backcloth.hang(with[0])


func _see_through(with: PackedInt32Array) -> void:
	view.backcloth.under = with[2] if with[2] != BLACKER else Gen5Backcloth.UNDER


func _open_window(with: PackedInt32Array) -> void:
	view.show_layers(false)
	view.backcloth.open_window(with)


func _fade(with: PackedInt32Array) -> void:
	var colour: Vector3i = Gen5Fade.colour_of(with[4])
	for index: int in 2:
		if with[0] in [index, Fades.STAGE, Fades.ALL]:
			view.arena.fades[index].start(with[1], with[2], with[3], colour)
	if with[0] in [Fades.BACKCLOTH, Fades.ALL]:
		view.backcloth.fade(with[1], with[2], with[3], colour)


func _hide(with: PackedInt32Array) -> void:
	var on: bool = with[1] != 0
	match with[0]:
		Hides.STAGE:
			view.arena.hide_ground(0, on)
			view.arena.hide_ground(1, on)
		Hides.SCENERY:
			view.arena.hide_scenery(on)
		Hides.BACKCLOTH:
			view.backcloth.visible = not on
		Hides.FIRST_SIDE, Hides.SECOND_SIDE:
			view.arena.hide_ground(with[0] - Hides.FIRST_SIDE, on)
