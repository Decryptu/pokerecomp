class_name Gen4FieldIceBlocks
extends RefCounted
## Mahogany Gym's blocks of ice (`unk_0206D494.c`): whoever slides into one sends it off the same way until something
## stops it. Two that meet freeze together, which they show by facing north, and stay for good.

const BLOCK: int = 406 ## `SPRITE_ICE`
const HOLD_WAY: int = 71 ## Of [Gen4ObjectAction].
const LET_TURN: int = 72

var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func shove() -> bool: ## `sub_0206D494`, when a slide ends against something.
	var player: Gen4FieldPlayer = _field.player
	var body: Gen4Object = player.body
	if not _field.is_heartgold() or player.skips_tile or body.under != Gen4FieldTiles.ICE or not body.ready():
		return false
	var block: Gen4Object = _field.crowd.at(body.ahead(body.moving), body)
	if block == null or block.gfx != BLOCK or block.facing != Gen4Object.Way.SOUTH:
		return false
	player.skips_tile = true
	player.move_state = Gen4FieldPlayer.Move.NONE
	_field.sound(&"SEQ_SE_GS_HYOUKAI_HIT")
	_field.run_task(_send.bind(block, body.moving))
	return true


func _send(block: Gen4Object, way: int) -> void: ## `sub_0206D4E4`
	await _field.ticked
	_field.sound(&"SEQ_SE_GS_HYOUKAI_SUBERU")
	await _field.ticked
	while _slides_on(block, way):
		await _does(block, HOLD_WAY)
		await _does(block, Gen4ObjectAction.WALK + way)
	var struck: Gen4Object = _field.crowd.at(block.ahead(way), block)
	if struck != null:
		await _does(block, LET_TURN)
		_field.sound(&"SEQ_SE_GS_HYOUKAI_KETUGOU")
		if struck.gfx == BLOCK:
			struck.order(Gen4ObjectAction.FACE + Gen4Object.Way.NORTH)
		block.order(Gen4ObjectAction.FACE + Gen4Object.Way.NORTH)
	_field.put({"kind": "stop_sound", "id": &"SEQ_SE_GS_HYOUKAI_SUBERU"})
	await _field.ticked
	while not block.finished() or struck != null and not struck.finished():
		await _field.ticked
	block.release()
	_field.player.let_go()


func _slides_on(block: Gen4Object, way: int) -> bool:
	var to: Vector3i = block.ahead(way)
	return _field.ground.behaviour(to.x, to.z) == Gen4FieldTiles.ICE and block.collision(_field.ground, _field.crowd.list, way) & ~Gen4Object.OUT_OF_RANGE == 0


func _does(who: Gen4Object, action: int) -> void:
	who.order(action)
	await _field.ticked
	while not who.finished():
		await _field.ticked
