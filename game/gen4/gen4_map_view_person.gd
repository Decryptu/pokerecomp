class_name Gen4MapViewPerson
extends RefCounted

## One [Gen4Object] on the map view: a [Gen4ObjectSprite] and the way it moves (`ov5_021EB1A0.c`; HeartGold's `overlay_01_021F72DC.s` and
## `overlay_01_021F8D80.s`). [method step] is the thirtieth of a second after the object's own.

## In the order of HeartGold's table of renderers, `ov01_02209A38`, then Sinnoh's others.
enum Style {
	PERSON, STILL, LOOP, PLAYER, BIKE, GESTURE, SPRAY, SURF, FISHING, REEL, HEAL, LOOK, NURSE, SLEEPER, BIRD, MODEL, BIG_FOLLOWER,
	FOLLOWER, TREE, SWAY, FLOUNDER, SPIRIT, DRAGON, ARRIVE, FLOAT, PATCH,
}

## Whose renderer, in `gObjectEventGfxRenderersTable`, stands for each style in Sinnoh.
const EXAMPLES: Dictionary[int, Style] = {
	0: Style.PLAYER, 1: Style.PERSON, 21: Style.BIKE, 26: Style.NURSE, 84: Style.STILL, 91: Style.MODEL, 100: Style.PATCH,
	151: Style.SPIRIT, 154: Style.DRAGON, 156: Style.LOOP, 173: Style.BIRD, 176: Style.GESTURE, 178: Style.SURF, 180: Style.SPRAY,
	188: Style.FISHING, 195: Style.FLOUNDER, 196: Style.LOOK, 200: Style.HEAL, 264: Style.ARRIVE, 265: Style.FLOAT,
}
const UNITS: float = 4096.0
const RUN: int = Gen4Object.Pace.RUN
const GEAR_THREE: int = Gen4Object.Pace.GEAR_THREE
## How far the pictures move in each step of a pace: standing, then the eight walks.
const BEATS: Array[Array] = [[0.0], [0.5], [0.5], [1.0], [2.0], [4.0], [1.0, 1.0, 2.0, 1.0, 1.0, 2.0], [3.0, 2.0, 3.0], [2.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]]
const POSE: int = 8 ## Frames a walking pose lasts, half as many when running.
const RUNNING: int = 4 ## The first running animation; the nurse's bow; on a bike, leaning forward.
const PEDALS: int = 6 ## The first animation of a bike that stands.
const LAST_CAST: float = 15.0
const PULL: float = 10.0
const REST: int = 30
const NEARER: float = 0.5 ## HeartGold draws people this much further south.
const NEARER_STYLES: Array[Style] = [Style.PERSON, Style.PLAYER, Style.GESTURE, Style.HEAL, Style.SWAY]
const CREATURES: Array[Style] = [Style.SLEEPER, Style.BIRD, Style.FLOUNDER, Style.SPIRIT, Style.DRAGON, Style.ARRIVE, Style.FLOAT]
const SPIRIT_HEIGHT: float = 24.0
const FLOATS: Array[float] = [0.0, 0.5, 1.0, 2.0, 4.0, 5.5, 7.0, 8.0, 7.5, 6.5, 5.0, 3.0, 2.0, 1.0, 0.5, 0.0]
const FULL: int = 31
const STRIDE: int = 20 ## Frames in one of a follower's four animations.
const BIG_CARD: float = 10.0 ## What a follower wider than its tile leans over sideways.
const BIG_SHADES: Array[Vector3] = [Vector3(0.0, 0.0, 2.0), Vector3(0.0, 0.0, -2.0), Vector3(6.0, 0.0, 0.0), Vector3(-6.0, 0.0, 0.0)] ## `ov01_021FD9CC`: how far aside its shadow lies, by the way it faces.
const PATCH: int = 100 ## A berry patch, which looks like what grows there.
const SNOWBALL: int = 118 ## In Snowpoint Gym: one of the effects from the start.

var who: Gen4Object
var sprite: Gen4ObjectSprite
var way: int = -1 ## The way it faced a step ago.
var seat := Vector3.ZERO ## Where a mount puts it, in DS units.
var rod: int = 0 ## What its fishing rod does: put away, out, tugged at, coming in.
var gone: bool = false
var _heartgold: bool = false
var _style: Style = Style.PERSON
var _pace: int = 0
var _beat: int = 0
var _phase: int = 0
var _rod: int = 0
var _ran: bool = false ## It stopped running, and its walking picture is still to come.
var _offset := Vector3.ZERO


func _init(view: Gen4MapView, object: Gen4Object, look: int) -> void: ## [param look]: a graphics id.
	who = object
	_heartgold = view.family == &"heartgold"
	sprite = _make_sprite(view, look)
	view.add_child(sprite)
	_dress()


func _make_sprite(view: Gen4MapView, look: int) -> Gen4ObjectSprite:
	return Gen4ObjectSprite.new(view, look)


func drop() -> void:
	gone = true
	sprite.queue_free()


func follows() -> bool:
	return _style in [Style.FOLLOWER, Style.BIG_FOLLOWER]


func swims() -> bool:
	return _style == Style.SURF


func stand() -> Vector3: ## Where its feet belong, in DS units.
	return Vector3(who.position) / UNITS


func head() -> Vector3: ## `ov5_021ECDA0`: where its card is, jumps and all.
	return Vector3(who.position + who.jump + who.nudge + Vector3i(0, who.sink, 0)) / UNITS + seat


func _dress() -> void:
	_style = sprite.sheet.style as Style if sprite.sheet != null else Style.PERSON
	if who.gfx == PATCH and not _heartgold:
		_style = Style.PATCH
	way = -1
	_pace = 0
	_beat = randi() % 16 if _style == Style.FLOUNDER else 0
	_phase = 0
	_ran = false
	_offset = Vector3(0.0, SPIRIT_HEIGHT if _style == Style.SPIRIT else 0.0, 0.0)
	if _heartgold and NEARER_STYLES.has(_style):
		_offset.z = NEARER
	sprite.shiny = follows() and who.data[2] & 1 != 0
	if who.gilt:
		sprite.white = NdsModelAtlas.GILT


static func passes_over(style: Style, object: Gen4Object) -> bool: ## `MapObject_Draw`: a creature holds its pose while everybody is paused.
	return object.paused and not object.held and CREATURES.has(style)


func step(look: int, unseen: bool) -> void: ## [param unseen]: the ground it needs is not there.
	if sprite.graphics != look:
		sprite.wear(look)
		_dress()
	if sprite.sheet != null and sprite.sheet.flat:
		if not passes_over(_style, who):
			_animate(who.frozen or who.gilt or who.paused and not who.held)
			way = who.facing
			_pace = who.pace
	sprite.visible = not who.hidden and not unseen
	sprite.casts = sprite.visible and not who.no_shadow
	sprite.place(stand() / Gen4MapView.TILE)
	sprite.lift = head() - stand() + _offset
	sprite.tilt = who.tilt


func _animate(still: bool) -> void:
	match _style:
		Style.PLAYER:
			_ride_or_walk(still, who.pace == RUN)
		Style.BIKE:
			_cycle(still)
		Style.PERSON, Style.NURSE:
			_walk(still)
		Style.STILL, Style.MODEL:
			pass
		Style.SURF:
			_start(who.facing)
		Style.LOOP, Style.ARRIVE, Style.FLOAT, Style.PATCH:
			_turn_over(still)
		Style.FISHING:
			_fish()
		Style.FOLLOWER, Style.BIG_FOLLOWER:
			_trot(still)
		Style.FLOUNDER:
			_flounder()
		Style.BIRD:
			_hop()
		_:
			_act()


func _start(animation: int) -> void:
	sprite.play(animation)
	_beat = 0


func _keep(animation: int, pose: int = POSE) -> void: ## `ov5_021EC674`: another animation, in the pose this one was in.
	var at: float = int(sprite.progress()) / pose * pose
	sprite.animation = animation
	sprite.seek(at)


func _advance(still: bool) -> void: ## By the beat of its pace.
	if who.pace != _pace:
		_beat = 0
	if still:
		return
	var beats: Array = BEATS[mini(who.pace, BEATS.size() - 1)]
	sprite.advance(beats[_beat])
	_beat = (_beat + 1) % beats.size()


func _walk(still: bool) -> void: ## `Unk_ov5_021FF3D4`, and the nurse's `Unk_ov5_021FF420`.
	if _style == Style.NURSE and who.pace == RUN:
		if _pace != RUN:
			_start(RUNNING)
		sprite.advance(1.0)
		return
	if who.facing != way or _style == Style.NURSE and _pace == RUN and who.pace == Gen4Object.Pace.STILL:
		_start(who.facing)
	elif who.pace == Gen4Object.Pace.STILL:
		_keep(sprite.animation)
	_advance(still)


## `Unk_ov5_021FF3F8`: out of a run the last picture stays for one more step, as the pace has already changed by then.
func _ride_or_walk(still: bool, running: bool) -> void:
	if running:
		_run(still)
		return
	var slow: bool = who.pace <= Gen4Object.Pace.SLOW
	if who.facing != way:
		_start(who.facing)
		_ran = _ran and who.pace != Gen4Object.Pace.STILL
	elif slow and _pace == RUN:
		_ran = true
		return
	elif slow and _ran or not slow and _pace == RUN:
		_keep(who.facing)
		_ran = false
	elif who.pace == Gen4Object.Pace.STILL:
		_keep(sprite.animation)
	_advance(still)


func _run(still: bool) -> void:
	if who.facing != way:
		_start(RUNNING + who.facing)
	elif _pace != RUN:
		_keep(RUNNING + who.facing, POSE / 2)
	if not still:
		sprite.advance(1.0)


func _cycle(still: bool) -> void: ## `Unk_ov5_021FF448`, HeartGold's `ov01_02208AE4`.
	var leaps: int = who.pace - (Gen4Object.Pace.GEAR_MIDDLE if _heartgold else RUN)
	if _pace == Gen4Object.Pace.STILL and who.pace != _pace and not _ran:
		way = -1
	if who.pace == Gen4Object.Pace.STILL:
		_stand_on_bike()
	elif leaps >= 0:
		if _heartgold or leaps == 0 or _pace != who.pace or sprite.animation != RUNNING + who.facing % 2:
			_start(RUNNING + who.facing % 2)
		if not still:
			sprite.advance(0.5 if leaps == 0 else 1.0)
	elif _heartgold and who.pace in [Gen4Object.Pace.FASTER, Gen4Object.Pace.GEAR_FOUR]:
		if who.facing != way:
			_start(who.facing)
		if not still:
			sprite.advance(1.0)
	else:
		_ride_or_walk(still, false)


func _stand_on_bike() -> void:
	if who.facing != way or _pace == Gen4Object.Pace.STILL and _ran:
		_start(PEDALS + who.facing)
		_ran = false
	elif _pace != Gen4Object.Pace.STILL:
		_ran = true
	else:
		sprite.advance(1.0)


func _turn_over(still: bool) -> void:
	if not still:
		sprite.advance(1.0)
	if _style == Style.ARRIVE and _phase < FULL:
		_phase += 1
		sprite.set_alpha(_phase)
	elif _style == Style.FLOAT:
		_offset.y = FLOATS[_phase >> 1]
		_phase = (_phase + 1) % (FLOATS.size() * 2)


func _act() -> void: ## The ones that choose an animation and let it run.
	var now: int = who.pace
	var changed: bool = now != _pace or who.facing != way
	match _style:
		Style.GESTURE:
			_loop(0, sprite.animation != 0)
		Style.SPRAY:
			_loop(1 if now == 0 else 0, sprite.animation != (1 if now == 0 else 0))
		Style.LOOK:
			_loop(who.facing, who.facing != way)
		Style.HEAL:
			_loop(mini(now, 1), now != _pace)
		Style.SLEEPER, Style.TREE:
			_loop(now, now != _pace)
		Style.SWAY, Style.REEL:
			_loop(who.facing, changed)
		Style.SPIRIT:
			sprite.advance(1.0)
		Style.DRAGON:
			sprite.advance(2.0)
	if _style == Style.REEL:
		_offset = _fishing_offset()


func _loop(animation: int, anew: bool) -> void:
	if anew:
		_start(animation)
	sprite.advance(1.0)


func _fish() -> void: ## `Unk_ov5_021FF31C`: out, held, tugged at, in.
	var changed: bool = who.facing != way or rod != _rod
	_rod = rod
	if changed:
		_start(who.facing)
		_phase = 0
	if rod == 1:
		sprite.advance(1.0)
	else:
		var at: float = LAST_CAST if changed else sprite.progress()
		sprite.seek(_tug(at) if rod == 2 else maxf(at - 1.0, 0.0))
	_offset = _fishing_offset()


func _tug(at: float) -> float:
	match _phase:
		0:
			_phase = 1 if at - 1.0 <= PULL else 0
			return at - 1.0
		1:
			_phase = 2 if at + 1.0 >= LAST_CAST else 1
			return at + 1.0
	_beat += 1
	if _beat >= REST:
		_beat = 0
		_phase = 0
	return at


func _fishing_offset() -> Vector3: ## `ov5_021EC374`: the wide pictures are not drawn around the feet.
	var at: int = int(sprite.frame)
	match who.facing:
		Gen4Object.Way.SOUTH:
			return Vector3(0.0, 0.0, 6.0 if at >= 24 else 0.0)
		Gen4Object.Way.WEST:
			return Vector3(1.0 if at < 40 else -5.0, 0.0, 0.0)
		Gen4Object.Way.EAST:
			return Vector3(-1.0 if at < 56 else 5.0, 0.0, 0.0)
	return Vector3.ZERO


func _flounder() -> void: ## A Magikarp: a leap, then up to half a second of nothing.
	if _beat > 0:
		_beat -= 1
		return
	sprite.advance(1.0)
	_phase += 1
	if _phase >= 32:
		_phase = 0
		_beat = randi() % 16


func _hop() -> void: ## A Starly has one animation to go up and down with and one for sideways.
	var animation: int = who.facing >> 1
	if sprite.animation != animation or who.pace == 0 and _pace == 0:
		_start(animation)
	sprite.advance(0.0 if who.pace == 0 else 1.0)


## `ov01_021F8D80`. The second byte of its event says how it bobs: see [method _low].
func _trot(still: bool) -> void:
	var side: float = BIG_CARD if _style == Style.BIG_FOLLOWER else 2.0
	_offset = Vector3.ZERO
	match who.facing:
		Gen4Object.Way.WEST:
			_offset.x = side
		Gen4Object.Way.EAST:
			_offset.x = -side
		_:
			_offset.z = (1.0 if who.facing == Gen4Object.Way.NORTH else -1.0) if _style == Style.BIG_FOLLOWER else 0.0
	sprite.shade_aside = BIG_SHADES[who.facing] if _style == Style.BIG_FOLLOWER else Vector3.ZERO
	if who.facing != way:
		_start(who.facing)
	if still:
		return
	sprite.advance(1.0)
	if not who.held and _low(int(sprite.frame) - STRIDE * who.facing):
		_offset.y = -2.0


func _low(at: int) -> bool: ## `ov01_021F8FC0`: a heavy one sinks once a stride, the others at each step.
	if who.id == Gen4Object.MATE and who.data[1] & 15 != 0:
		return at < 5 or at >= 15 if who.facing == Gen4Object.Way.SOUTH else at < 10
	return at >= 5 and at < 10 or at >= 15
