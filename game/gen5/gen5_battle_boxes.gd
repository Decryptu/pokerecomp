class_name Gen5BattleBoxes
extends RefCounted

## The boxes of everyone in a battle, by position, and the balls of the parties before it.

enum Move { AWAY, BACK, FAR, NEAR } ## What an animation's command does with them,
const WHOSE: Array[Gen5EffectTargets.Who] = [Gen5EffectTargets.Who.PLAYERS, Gen5EffectTargets.Who.ENEMIES, Gen5EffectTargets.Who.ALL,
	Gen5EffectTargets.Who.ATTACKER,
	Gen5EffectTargets.Who.DEFENDER] ## and to whose.
const EXP_SOUND: StringName = &"SEQ_SE_EXP"

var boxes: Array[Gen5BattleBox] = []
var gauges: Array[Gen5BallGauge] = [null, null]
var unseen: bool = false ## In a finished film.
var _page: Gen4Page


func _init(page: Gen4Page, style: int) -> void:
	_page = page
	for slot: int in Gen5BattleBox.PLACES[style].size():
		boxes.append(Gen5BattleBox.new(page, style, slot))


func of(position: int) -> Gen5BattleBox:
	for box: Gen5BattleBox in boxes:
		if box.position == position:
			return box
	return null


func set_visible(on: bool) -> void:
	for box: Gen5BattleBox in boxes:
		box.set_visible(on)


func move(how: Move, positions: Array[int]) -> void:
	for box: Gen5BattleBox in boxes:
		if not box.shown or box.position not in positions:
			continue
		match how:
			Move.AWAY, Move.BACK:
				box.set_visible(how == Move.BACK)
			Move.FAR:
				box.move(Gen5BattleBox.AWAY)
			Move.NEAR:
				box.move(-Gen5BattleBox.IN)


func turn_over() -> void:
	for box: Gen5BattleBox in boxes:
		box.turn_over()


func sway(positions: Array[int]) -> void: ## Those someone is choosing for.
	for box: Gen5BattleBox in boxes:
		box.sway(box.position in positions)


func busy() -> bool:
	for box: Gen5BattleBox in boxes:
		if box.busy():
			return true
	for gauge: Gen5BallGauge in gauges:
		if gauge != null and gauge.busy:
			return true
	return false


func in_danger() -> bool: ## One of the player's is in red.
	return boxes.any(func(box: Gen5BattleBox) -> bool: return box.in_danger())


func show_balls(side: int, balls: Array) -> void:
	hide_balls(side)
	if unseen:
		_sound(Gen5BallGauge.BEGINS)
	else:
		gauges[side] = Gen5BallGauge.new(_page, side, balls, _sound)


func hide_balls(side: int) -> void:
	if gauges[side] != null:
		gauges[side].close()
		gauges[side] = null


func _sound(name: StringName) -> void:
	if name == &"":
		_page.sounds.append({"kind": "stop_sound", "id": EXP_SOUND})
	else:
		_page.sound(name)


func tick() -> void:
	for box: Gen5BattleBox in boxes:
		box.tick(_sound)
	for gauge: Gen5BallGauge in gauges:
		if gauge != null:
			gauge.tick(_sound)
