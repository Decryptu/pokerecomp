class_name Gen4FieldPuzzleVeilstoneDp
extends Gen4FieldPuzzle
## Diamond's and Pearl's Veilstone Gym (`ov06_022425C8`): twelve blocks on rails, each pushed to and fro between two places.

const ROW: int = 8 ## Bytes of a block, and of its walls: a pair of stretches for each place.
const STARTS: int = 7 ## Of a block's row: whether it is found at its second place.
const PUSH: int = 4
const COUNT: int = 12
const SPEED: int = 2 ## Units a frame.
const OFF_RAILS := Vector3(32, -16, 8)
const NOISE: StringName = &"SEQ_SE_DP_TV_NOISE"

var _blocks: PackedByteArray
var _walls: PackedByteArray
var _pushes: PackedByteArray


func begin(_how: int) -> void:
	var blocks: PackedByteArray = Gen4Tables.of(field.data.gen4_files(), &"veilstone_blocks")
	var moved: int = 0
	for block: int in COUNT:
		moved |= blocks[block * ROW + STARTS] << block
	kept["moved"] = moved


func enter() -> void:
	_blocks = Gen4Tables.of(field.data.gen4_files(), &"veilstone_blocks")
	_walls = Gen4Tables.of(field.data.gen4_files(), &"veilstone_block_walls")
	_pushes = Gen4Tables.of(field.data.gen4_files(), &"veilstone_pushes")
	for block: int in COUNT:
		field.props.add(block, _blocks.decode_u32(block * ROW), _spot(block))


func _is_moved(block: int) -> bool: ## Stands at the second of its places.
	return int(kept["moved"]) >> block & 1 != 0


func _spot(block: int) -> Vector3:
	return Vector3(_blocks[block * ROW + (6 if _is_moved(block) else 5)] * 16, 0, _blocks[block * ROW + 4] * 16) + OFF_RAILS


func stops(x: int, z: int, _height: int) -> int: ## `ov06_022426F4`
	for block: int in COUNT:
		if _blocks[block * ROW + 4] != z:
			continue
		for stretch: int in 2:
			var from: int = block * ROW + (PUSH if _is_moved(block) else 0) + stretch * 2
			if x >= _walls[from] and x < _walls[from] + _walls[from + 1]:
				return SHUT
	return UNSAID


func on_push(way: int) -> bool: ## `ov06_022426AC`
	var tile: Vector3i = field.player.body.tile
	for push: int in range(0, _pushes.size(), PUSH):
		if _pushes[push] != tile.x or _pushes[push + 1] != tile.z:
			continue
		var west: bool = _pushes[push + 2] != 0
		var block: int = _pushes[push + 3]
		if west == _is_moved(block) and way == (Gen4Object.Way.WEST if west else Gen4Object.Way.EAST):
			kept["moved"] = int(kept["moved"]) ^ 1 << block
			field.run_task(_slide.bind(block, way))
			return true
	return false


func _slide(block: int, way: int) -> void: ## `ov06_02242744`: the player takes one step behind it.
	var body: Gen4Object = field.player.body
	field.sound(NOISE)
	body.order(Gen4ObjectAction.WALK + way)
	var at: Vector3 = field.props.place_of(block)
	var goal: Vector3 = _spot(block)
	while at.x != goal.x:
		await field.ticked
		at.x = move_toward(at.x, goal.x, SPEED)
		field.props.move(block, at)
	await field.ticked
	while not body.finished():
		await field.ticked
	body.release()
	field.put({"kind": "stop_sound", "id": NOISE})
	await field.ticked
