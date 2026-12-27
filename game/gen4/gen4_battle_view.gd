class_name Gen4BattleView
extends RefCounted

## The top screen of a battle and all that stands on it, for whoever plays the engine's rows on it:
## [Gen4BattlePage], [Gen4MoveAnimation] and [Gen4BallThrow]. Everything is by battler: 0 the
## player's, 1 the foe's, 2 and 3 their partners.

## Ends a step, for a sequence written as a coroutine: `await view.stepped`.
signal stepped

enum Row { GROUND = 0, OUR_GAUGE = 1, THEIR_GAUGE = 2, TRAINERS = 3, EFFECTS = 7 } ## Of the sprites' sixteen palettes; the trainers have one each, effects and balls the rest.
const MESSAGES: int = 1 ## Backgrounds.
const EFFECTS: int = 2
const BLACK: int = 10 ## Of a message box's frame.
const SCENE_PRIORITY: int = 1
const PAN: int = 117 ## `BATTLE_SOUND_PAN_RIGHT`; the player's side is heard on the left.
const RISE: int = 54 ## How far the message box flies in, and in HeartGold.
const RISE_HEART_GOLD: int = 51
const RISE_PACE: int = 6
const DANGER: StringName = &"SEQ_SE_DP_HINSI"
const DANGER_WAIT: int = 4
const BATTLERS: int = 4
const WHOLE: int = 16
const CAUGHT := Vector2i(128, 72)

var page: Gen4Page
var data: GameData
var top: Gen4Surface
var setup: Dictionary ## What the engine was given.
var stage: Gen4Stage
var ground: Gen4BattleGround
var pairs: bool
var contest: bool = false ## In a Super Contest one Pokemon shows its moves to the judges, on the left, see [Gen4ContestView].
var mons: Array[Gen4BattleMon] = [null, null, null, null]
var boxes: Array[Gen4HealthBox] = [null, null, null, null]
var trainers: Array[Gen4BattleTrainer] = [null, null, null, null]
var balls: Array[Gen4BallThrow] = [null, null, null, null] ## The one each has thrown, or is about to.
var gauges: Array[Gen4PartyGauge] = [null, null]
var talk: Gen4Talk
var steps: int = 0 ## How many there were.
var hushed: bool = false ## No warning for low HP while a move is shown.
var _rise: int = RISE
var _danger: int = 0 ## Steps to the next warning.
var _warned: bool = false
var _tint: Dictionary = {}


func _init(over: Gen4Page, given: Dictionary, options: Dictionary) -> void:
	page = over
	data = page.data
	top = page.top
	setup = given
	pairs = int(given.get("type", 0)) & Gen4BattleIds.BATTLE_TYPE_DOUBLES != 0
	_furnish(options)


func _furnish(options: Dictionary) -> void:
	stage = Gen4Stage.on(top, SCENE_PRIORITY)
	ground = Gen4BattleGround.new(data, top, int(setup.get("background", 0)), int(setup.get("terrain", 0)), int(setup.get("time", 1)), Row.GROUND)
	top.set_priority(EFFECTS, SCENE_PRIORITY)
	top.set_priority(MESSAGES, 0)
	talk = Gen4Talk.new(page, options)
	talk.layer = MESSAGES
	talk.corners = BLACK
	talk.open_box()
	if Gen4Layout.family(data.id) == &"heartgold":
		_rise = RISE_HEART_GOLD
	top.layer(MESSAGES).position.y = _rise


func type_of(battler: int) -> int: ## `BATTLER_TYPE_*`.
	return battler + 2 if pairs else battler


static func theirs(battler: int) -> bool:
	return battler & 1 != 0


static func pan_of(battler: int) -> int:
	return PAN if theirs(battler) else -PAN


func sound(id: StringName, pan: int = 0) -> void:
	page.sounds.append({"kind": "sound", "id": id, "pan": pan})


func cry(battler: int, mon: Dictionary, way: Gen4AudioCries.Way = Gen4AudioCries.Way.NORMAL, delay: int = 0) -> void:
	page.sounds.append({"kind": "cry", "species": int(mon["species"]), "form": int(mon.get("form", 0)), "variation": way, "pan": pan_of(battler), "delay": delay, "own": says_own(battler, mon)})


func says_own(battler: int, mon: Dictionary) -> bool:
	return Gen4BattleSetup.says_own(setup, battler) and not setup.get("seen_again", false) and not mon.get("transformed", false)


func allow_two_cries(on: bool) -> void: ## So that those of a double battle do not cut each other short.
	page.sounds.append({"kind": "two_cries", "on": on})


func put_mon(battler: int, mon: Dictionary, home: bool = true) -> Gen4BattleMon: ## A new picture, where it fights or, not [param home], still off the screen.
	drop_mon(battler)
	var out := Gen4BattleMon.new(data, stage, type_of(battler), mon)
	if home:
		out.centre.x = Gen4BattleMon.ENDS[out.type]
		out.settle()
	mons[battler] = out
	return out


func drop_mon(battler: int) -> void:
	if mons[battler] != null:
		mons[battler].close()
	mons[battler] = null


func drop_ball(battler: int) -> void:
	if balls[battler] != null:
		balls[battler].close()
	balls[battler] = null


func put_box(battler: int, panel: Dictionary) -> Gen4HealthBox:
	if boxes[battler] == null:
		var kind: int = type_of(battler)
		if battler == 0 and int(setup.get("type", 0)) & (Gen4BattleIds.BATTLE_TYPE_SAFARI | Gen4BattleIds.BATTLE_TYPE_PAL_PARK) != 0:
			kind = Gen4HealthBox.Kind.SAFARI if int(setup["type"]) & Gen4BattleIds.BATTLE_TYPE_SAFARI != 0 else Gen4HealthBox.Kind.PARK
		boxes[battler] = Gen4HealthBox.on(top, data, kind)
	boxes[battler].show_panel(panel)
	return boxes[battler]


func show_boxes(shown: bool) -> void: ## All at once, for a move that needs the room.
	for box: Gen4HealthBox in boxes:
		if box != null and (shown or not box.away()):
			box.visible = shown


func show_caught(battler: int, mon: Dictionary) -> void: ## `BattleSystem_HideBattleScreen` and what follows it: its picture alone before the backdrop.
	for other: int in BATTLERS:
		drop_ball(other)
		drop_mon(other)
	show_boxes(false)
	ground.clear()
	talk.say("", {"instant": true})
	var shown: Gen4BattleMon = put_mon(battler, mon)
	shown.centre = CAUGHT
	shown.lift = 0
	shown.shadowless = true
	shown.settle()


func make_way(on: bool) -> void: ## Everything one step back, for a window on background [constant EFFECTS].
	top.set_priority(EFFECTS, int(not on))
	top.set_priority(MESSAGES, int(on))
	stage.z_index = Gen4Surface.plane(SCENE_PRIORITY + int(on), Gen4Surface.LAYERS - 1)
	for box: Gen4HealthBox in boxes:
		if box != null:
			box.set_priority(2 if on else 0)


## The two screens' colours but the message box's, from one mix with [param colour] to another in sixteenths, one
## step each [param every] more. The battlefield's Pokémon take part when [param mons_too].
func tint(from: int, to: int, colour: Color, every: int = 0, mons_too: bool = true, pace: int = 1) -> void:
	if _tint.is_empty():
		_tint = {"back": top.colours.bytes.duplicate(), "front": top.sprite_colours.bytes.duplicate()}
	_tint.merge({"now": from, "to": to, "every": every, "wait": 0, "pace": pace, "colour": colour}, true)
	if mons_too:
		for mon: Gen4BattleMon in mons:
			if mon != null:
				mon.fade(from, to, every, colour)
	_show_tint()


func tinting() -> bool:
	return not _tint.is_empty() and int(_tint["now"]) != int(_tint["to"])


func _show_tint() -> void:
	top.colours.blend(0, Gen4Palette.WIDTH, _tint["colour"], _tint["now"], _tint["back"])
	top.sprite_colours.blend(0, Gen4Palette.WIDTH, _tint["colour"], _tint["now"], _tint["front"])
	for box: Gen4HealthBox in boxes:
		if box != null:
			box.tint(_tint["colour"], _tint["now"])


func _step_tint() -> void:
	if int(_tint["wait"]) > 0:
		_tint["wait"] -= 1
		return
	_tint["wait"] = _tint["every"]
	if tinting():
		_tint["now"] = int(move_toward(_tint["now"], _tint["to"], _tint["pace"]))
		_show_tint()
	elif int(_tint["now"]) == 0:
		_tint = {}


func step(pad: Gen4Pad) -> void:
	if _rise > 0:
		_rise = maxi(_rise - RISE_PACE, 0)
		top.layer(MESSAGES).position.y = _rise
	if not _tint.is_empty():
		_step_tint()
	ground.step()
	for part: Array in [boxes, trainers]:
		for one: Object in part:
			if one != null:
				one.call(&"step")
	for side: int in gauges.size():
		if gauges[side] != null:
			gauges[side].step()
			if gauges[side].gone():
				gauges[side] = null
	stage.step()
	top.step_sprites()
	talk.step(pad)
	_warn()
	steps += 1
	stepped.emit()
	for mon: Gen4BattleMon in mons: # `SysTask_DrawSprites`: after everything the step does with them.
		if mon != null:
			mon.step()


func _warn() -> void: ## `SysTask_UpdateRedHPSound`.
	var low: bool = not hushed
	if low:
		low = [0, 2].any(func(battler: int) -> bool: return boxes[battler] != null and boxes[battler].kind < Gen4HealthBox.Kind.SAFARI and boxes[battler].in_danger())
	if low and not _warned:
		sound(DANGER)
		_danger = DANGER_WAIT
	elif _warned and not low:
		page.sounds.append({"kind": "stop_sound", "id": DANGER})
	elif low and (page.speaker == null or not bool(page.speaker.call(&"is_effect_playing", DANGER))):
		_danger -= 1
		if _danger == 0:
			sound(DANGER)
			_danger = DANGER_WAIT
	_warned = low


func close() -> void:
	talk.close()
	for battler: int in BATTLERS:
		drop_mon(battler)
		drop_ball(battler)
	if _warned:
		page.sounds.append({"kind": "stop_sound", "id": DANGER})
	Parts.release(self)
