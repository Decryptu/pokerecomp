class_name Gen4PoffinHob
extends RefCounted

## The pot on its fire (`poffin_cooking`), on the screen that is touched: the batter as [Gen4PoffinPot] has it, what
## flies out of it, the arrows and the warnings. Heard through [signal called].

signal called(sound: StringName)

enum Drawn { FLAME, POT = 3, CLOTH, BATTER } ## In [member _actors], each stage having its flame and batter.
const ARCHIVE: StringName = &"nutmixer"
const ACTORS: Array[Vector3i] = [ ## Characters, colours and depth.
	Vector3i(34, 35, 3), Vector3i(34, 36, 2), Vector3i(34, 37, 1), Vector3i(38, 39, 7), Vector3i(40, 41, 0), Vector3i(42, 43, 6), Vector3i(44, 45, 5), Vector3i(46, 47, 4),
]
const STAGES: int = 3
const FLICKER: Array[float] = [0.98, 0.95, 0.92]
const FLICKERS: Array[int] = [4, 3, 2]
const PUFF_COLOURS: int = 2 ## Rows of the sprites' colours, two to a stage.
const ARROW_COLOURS: int = 8
const BEHIND: int = 2 ## Priority of what windows cover.
const MOST_PUFFS: int = 8
const WARNING: Dictionary = {"look": 1, "near": 32, "spread": 64, "steps": 32}
const SPILT: Dictionary = {"look": 0, "near": 32, "spread": 64, "far": 32, "reach": 64, "steps": 16}
const STUCK: Dictionary = {"look": 2, "near": 0, "spread": 8, "reach": 24, "steps": 16, "stays": true}
const TURN_SOUNDS: Array[StringName] = [&"SEQ_SE_DP_NM01", &"SEQ_SE_DP_NM04_2", &"SEQ_SE_DP_NM07_2"]
const SPILT_SOUNDS: Array[StringName] = [&"SEQ_SE_DP_NM02", &"SEQ_SE_DP_NM05", &"SEQ_SE_DP_NM05"]
const BURNT_SOUNDS: Array[StringName] = [&"SEQ_SE_DP_NM03", &"SEQ_SE_DP_NM03", &"SEQ_SE_DP_NM08"]
const ARROW_SOUND: StringName = &"SEQ_SE_DP_NM12_2"
const BLINK: int = 8
const BLINKS: int = 3
const SPILT_TEXTS: Array[int] = [4, 6, 3] ## Entries, by stage.
const BURN_TEXTS: Array[int] = [3, 5, 7]
const READ: int = 30

var surface: Gen4Surface
var stage: Gen4Stage
var _files: Gen4Files
var _data: GameData
var _texts: PackedStringArray
var _actors: Array[Gen4Actor] = []
var _flickering: Dictionary = {"from": 1.0, "to": FLICKER[0], "steps": FLICKERS[0], "step": 0}
var _angle: int = 0
var _heard_at: int = 0
var _puffs: Array[Puff] = []
var _arrows: Array[Gen4Sprite] = []
var _blinking: PackedInt32Array = [-1, -1] ## Steps into a blink of each arrow, or none.
var _calls: int = 0 ## Blinks left of an arrow that says the way has changed; otherwise it shows that the batter goes wrong.
var _wrong: int = 0
var _text: Gen4Window
var _reading: int = 0 ## Steps left of the warning,
var _spilling: bool = false ## which is of a batter too fast.


func _init(on: Gen4Surface, data: GameData, texts: PackedStringArray) -> void:
	surface = on
	_data = data
	_files = data.gen4_files()
	_texts = texts
	stage = Gen4Stage.on(surface, BEHIND)
	for row: Vector3i in ACTORS:
		_actors.append(_actor(row))
	for index: int in STAGES:
		_actors[Drawn.FLAME + index].shown = false
	_actors[Drawn.BATTER + STAGES - 1].shown = false
	for index: int in STAGES:
		surface.sprite_colours.load(_files, ARCHIVE, 9 + index, PUFF_COLOURS * (index + 1), 2)
	surface.sprite_colours.load(_files, ARCHIVE, 33, ARROW_COLOURS, 2)
	for way: int in 2:
		_arrows.append(sprite(Gen4Cells.open(_files, ARCHIVE, 32, 31, 30), ARROW_COLOURS, way))
	_open_box()


func _actor(row: Vector3i) -> Gen4Actor:
	var drawn: Dictionary = Nds2d.characters(_files.unpacked(ARCHIVE, row.x))
	var wide: int = int(drawn["width"]) * Nds2d.TILE
	var tall: int = mini(int(drawn["height"]) * Nds2d.TILE, Gen4Surface.SIZE.y)
	var pixels: PackedByteArray = drawn["pixels"]
	if tall == Gen4Surface.SIZE.y:
		pixels = pixels.slice(0, wide) + pixels.slice(0, wide * (tall - 1)) # Cut at the screen's edge, it is read a row late.
	var palette := Gen4Palette.new(Gen4Palette.ROW)
	palette.load(_files, ARCHIVE, row.y, 0, 1)
	var out: Gen4Actor = stage.add(Gen4Actor.new(Gen4Cells.picture(pixels, wide, tall), palette))
	out.position = Gen4PoffinPot.MIDDLE
	out.depth = row.z
	return out


func sprite(cells: Gen4Cells, row: int, sequence: int, at: Vector2i = Gen4PoffinPot.MIDDLE, priority: int = 0, order: int = 0) -> Gen4Sprite: ## Hidden at first.
	var out: Gen4Sprite = surface.sprite(cells, sequence, at, priority, order)
	out.row = row
	out.speed = Gen4Sprite.SPEED
	out.visible = false
	return out


func _open_box() -> void:
	surface.colours.load(_files, ARCHIVE, 6, 4, 1)
	surface.layer(1).load_tiles(_files, ARCHIVE, 5)
	surface.layer(1).load_map(_files, ARCHIVE, 7)
	surface.layer(1).repaint(Rect2i(0, 0, 32, 24), 4)
	surface.set_priority(2, 0)
	_text = surface.window(2, Rect2i(8, 11, 16, 4))
	_text.palette.put(Gen4Font.battle_colours(_data))
	_show_box(false)


func _show_box(on: bool) -> void:
	surface.layer(1).visible = on
	_text.visible = on


func step(pot: Gen4PoffinPot) -> void: ## `ov83_0223C3E8`
	_hear_turn(pot)
	_show_batter(pot)
	_flicker(pot.stage)
	_call(pot)
	_show_wrong(pot)
	_warn(pot)
	_throw(pot)


func still(pot: Gen4PoffinPot) -> void: ## What goes on when nothing is stirred any more.
	for puff: Puff in _puffs.duplicate():
		puff.step(pot.spin)
		if puff.over:
			_drop(puff)


func clear() -> void:
	stage.visible = false
	for puff: Puff in _puffs.duplicate():
		_drop(puff)


func _drop(puff: Puff) -> void:
	_puffs.erase(puff)
	surface.remove_child(puff.sprite)
	puff.sprite.queue_free()


func put_out() -> void:
	for index: int in STAGES:
		_actors[Drawn.FLAME + index].shown = false
	_blinking.fill(-1)
	for arrow: Gen4Sprite in _arrows:
		arrow.visible = false
	_reading = 0
	_show_box(false)


func _hear_turn(pot: Gen4PoffinPot) -> void:
	if pot.spin >= 0 and _heard_at > pot.angle or pot.spin < 0 and _heard_at < pot.angle:
		called.emit(TURN_SOUNDS[pot.stage])
	_heard_at = pot.angle


func _show_batter(pot: Gen4PoffinPot) -> void:
	_angle = (_angle + pot.spin) & 0xFFFF
	for index: int in STAGES:
		var batter: Gen4Actor = _actors[Drawn.BATTER + index]
		batter.shown = index == pot.stage or index == pot.stage + 1
		batter.solid = pot.solid if index == pot.stage and index < STAGES - 1 else Gen4Actor.FULL
		batter.rotation = _angle * TAU / 0x10000
		batter.scale = Vector2.ONE * pot.size()
		_actors[Drawn.FLAME + index].shown = index == pot.stage


func _flicker(at: int) -> void:
	if int(_flickering["step"]) > int(_flickering["steps"]):
		_flickering = {"from": FLICKER[at], "to": 1.0, "steps": FLICKERS[at], "step": 0}
	var size: float = lerpf(_flickering["from"], _flickering["to"], int(_flickering["step"]) / float(_flickering["steps"]))
	for index: int in STAGES:
		_actors[Drawn.FLAME + index].scale = Vector2.ONE * size
	_flickering["step"] += 1


# --- Which way ----------------------------------------------------------------------------------------------------

func _call(pot: Gen4PoffinPot) -> void:
	if pot.called:
		_calls = BLINKS
		_blinking[int(not pot.leftwards)] = -1
		_blinking[int(pot.leftwards)] = 0
		called.emit(ARROW_SOUND)


func _show_wrong(pot: Gen4PoffinPot) -> void:
	if _calls > 0:
		_wrong = 0
	elif not pot.backwards():
		_wrong = 0
		_blinking.fill(-1)
	elif _wrong != 1 + int(pot.leftwards):
		_wrong = 1 + int(pot.leftwards)
		_blinking[int(not pot.leftwards)] = -1
		_blinking[int(pot.leftwards)] = 0
		called.emit(ARROW_SOUND)


func blink() -> void: ## `ov83_0223F378`
	for way: int in 2:
		if _blinking[way] < 0:
			_arrows[way].visible = false
			continue
		if _blinking[way] % BLINK == 0 and _blinking[way] < BLINK * 2:
			_arrows[way].visible = _blinking[way] == 0
		_blinking[way] += 1
		if _blinking[way] > BLINK * 2:
			_blinking[way] = 0
			_calls = maxi(_calls - 1, 0)
			if _calls == 0 and _wrong == 0:
				_blinking[way] = -1


# --- Warnings and puffs -------------------------------------------------------------------------------------------

func _warn(pot: Gen4PoffinPot) -> void: ## An arrow is more urgent.
	if _wrong != 0 or _calls > 0:
		_reading = 0
	else:
		if pot.spilt and (_reading == 0 or not _spilling):
			_say(SPILT_TEXTS[pot.stage], true)
		if pot.burning != Gen4PoffinPot.Burn.NONE and (_reading == 0 or _spilling):
			_say(BURN_TEXTS[pot.stage], false)
	_show_box(_reading > 0)
	_reading = maxi(_reading - 1, 0)


func _say(entry: int, spilling: bool) -> void:
	_spilling = spilling
	_reading = READ
	_text.fill(0)
	_text.write_centred(Gen4Font.of(_data, Gen4Font.MESSAGE), _texts[entry])


func _throw(pot: Gen4PoffinPot) -> void:
	if pot.spilt:
		_puff(pot, SPILT.merged({"push": 4.0 if pot.stage == 1 else 2.0}))
		called.emit(SPILT_SOUNDS[pot.stage])
	if pot.burning == Gen4PoffinPot.Burn.BURNT:
		_puff(pot, STUCK if pot.stage < Gen4PoffinPot.LAST else WARNING)
		called.emit(BURNT_SOUNDS[pot.stage])
	elif pot.burning == Gen4PoffinPot.Burn.SOON:
		_puff(pot, WARNING if pot.stage < Gen4PoffinPot.LAST else WARNING.merged({"look": 0}, true))
	if not pot.slow():
		for puff: Puff in _puffs:
			puff.let_go()


func _puff(pot: Gen4PoffinPot, how: Dictionary) -> void: ## The oldest makes room.
	if _puffs.size() == MOST_PUFFS:
		_drop(_puffs[0])
	var member: int = 18 + 3 * pot.stage
	var drawn: Gen4Sprite = sprite(Gen4Cells.open(_files, ARCHIVE, member + 2, member + 1, member), PUFF_COLOURS * (pot.stage + 1), how["look"], Gen4PoffinPot.MIDDLE, BEHIND, 10 if how.has("stays") else 5)
	drawn.visible = true
	_puffs.append(Puff.new(drawn, how, pot.random))


class Puff:
	const LEAST: float = 0.1
	const LAST: float = 0.05
	const SHRINKING: int = 8

	var sprite: Gen4Sprite
	var over: bool = false
	var _from: Vector2
	var _to: Vector2
	var _push: Vector2
	var _steps: int
	var _step: int = 0
	var _landed: bool = false
	var _stays: bool
	var _sizes: Vector2 ## From one to the other,
	var _sized: Vector2i ## in so many steps, from this one on.
	var _turned: int = 0

	func _init(drawn: Gen4Sprite, how: Dictionary, random: RandomNumberGenerator) -> void:
		sprite = drawn
		var way: float = (random.randi() & 0xFFFF) * TAU / 0x10000
		var near: int = int(how["near"]) + random.randi() % int(how["spread"])
		var far: int = near + int(how.get("far", 0)) + (random.randi() % int(how["reach"]) if how.has("reach") else 0)
		var towards := Vector2(sin(way), cos(way))
		_from = Vector2(Gen4PoffinPot.MIDDLE) + towards * near
		_to = Vector2(Gen4PoffinPot.MIDDLE) + towards * far
		_push = towards * float(how.get("push", 0.0))
		_steps = how["steps"]
		_stays = how.get("stays", false)
		_sizes = Vector2(LEAST, 0.5 + random.randf()) if _stays else Vector2.ONE
		_sized = Vector2i(_steps, 0)
		sprite.position = _from
		sprite.scale = Vector2.ONE * _sizes.x

	func step(spin: int) -> void:
		if not _landed:
			sprite.position = Gen4PoffinHob.glide(_from, _to, _push, _step, _steps)
			var at: float = minf((_step - _sized.y) / float(_sized.x), 1.0)
			sprite.scale = Vector2.ONE * lerpf(_sizes.x, _sizes.y, at * at)
			_landed = _step == _steps
			_step += 1
		if _landed and sprite.finished():
			over = not _stays
			_turned += spin
			var away: Vector2 = _to - Vector2(Gen4PoffinPot.MIDDLE)
			sprite.position = Vector2(Gen4PoffinPot.MIDDLE) + away.rotated(_turned * TAU / 0x10000).normalized() * floorf(away.length())

	func let_go() -> void: ## It comes off the bottom.
		if _stays:
			_stays = false
			_sizes = Vector2(sprite.scale.x, LAST)
			_sized = Vector2i(SHRINKING, _step)


static func glide(from: Vector2, to: Vector2, push: Vector2, step_now: int, steps: int) -> Vector2: ## `ov83_0223DA34`: away at [param push] a step, and there with an even acceleration.
	var part: float = step_now / float(steps)
	return (from + push * step_now + (to - from - push * steps) * part * part).floor()
