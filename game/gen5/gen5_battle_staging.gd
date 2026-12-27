class_name Gen5BattleStaging
extends RefCounted

## What a battle does to its Pokémon without a script of its own: one becomes another, two change
## places, three turn around (`btlv_effect.c`, `btlv_mcss.c`), and the camera goes to whoever is to act.

enum Way { SECOND, THIRD } ## Who of three comes to the front.

const CHANGE_BEGINS: int = 0x253
const CHANGE_ENDS: int = 0x254
const DOLL_LEAVES: int = 0x264
const DOLL_COMES: int = 0x265
const CHANGE_CLEAR: int = 16
const CHANGE_COARSE: int = 8
const CHANGE_TICKS: int = 8
const CHANGE_SOUND: Array[int] = [0x5AA, 1, 0, 0, -500, 127, 0, 0] ## As a script has it,
const CHANGE_SLIDE: Array[int] = [1, 0, 1, 127, 0, 30, 10, 0, 0] ## and how it dies away.
const TURN_TICKS: int = 60
const TURN_SPEED: int = 0x16C
const TURN_WIDE: float = 5.0
const TURN_HIGH: int = 0x666
const TURN_AT: Array[float] = [12.0, -13.0]
const TURN_FROM: Array[Array] = [[0x8000, 0xD555, 0x2AAB], [0, 0x5555, 0xAAAA]]
const TURN_TO: Array[Array] = [[2, 0, 1], [1, 2, 0]] ## By [enum Way]: where each of the three ends.
const TURN_SOUND: StringName = &"SEQ_SE_FLD_59"
const TURNED_SOUND: StringName = &"SEQ_SE_ROTATION_B"
const SWAP_SOUND: StringName = &"SEQ_SE_TRIPLE_S"
const FIRST: int = 2 ## Position of the player's first where there are several.
const ZOOMS: Array[Array] = [[0x23F], [0x240, 0x241], [0x242, 0x23F, 0x243], [0x245]] ## By style and place.
const FOE_ZOOM := Vector3i(0x4B33, 0x2299, 0x99CD)
const FOE_ABOVE: int = 0x2000

var _view: Gen5BattleView


func _init(view: Gen5BattleView) -> void:
	_view = view


func change(position: int, looks: Dictionary) -> void: ## `BattleViewEffect_SubstituteTask`
	var fighter: Gen5Fighter = _view.standing(position)
	if fighter == null:
		return
	_view.tasks += 1
	var doll: bool = _view.facts[position].get("substitute", false)
	await _effect(CHANGE_BEGINS, position)
	if doll:
		await _effect(DOLL_LEAVES, position)
	fighter.clear_to(Gen5Drift.Way.JUMP, CHANGE_CLEAR, 0, 0, 0)
	fighter.coarsen(Gen5Drift.Way.STEP, CHANGE_COARSE, CHANGE_TICKS, 1, 0)
	_view.machine.attacker = position
	_view.machine.sounds.play(PackedInt32Array(CHANGE_SOUND))
	_view.machine.sounds.slide(PackedInt32Array(CHANGE_SLIDE))
	await _still(fighter)
	_view.know(position, looks.merged({"substitute": doll, "status": _view.facts[position].get("status", &"")}, true))
	fighter.show_rig(_view.rig(position))
	fighter.coarsen(Gen5Drift.Way.STEP, 0, CHANGE_TICKS, 1, 0)
	await _still(fighter)
	fighter.clear_to(Gen5Drift.Way.JUMP, Gen5Fighter.FULL, 0, 0, 0)
	if doll:
		await _effect(DOLL_COMES, position)
	await _effect(CHANGE_ENDS, position)
	_view.tasks -= 1


func _effect(number: int, position: int) -> void:
	_view.machine.play(number, position, Gen5BattleView.NOBODY)
	while _view.machine.running():
		await _view.stepped


func _still(fighter: Gen5Fighter) -> void:
	await _view.stepped
	while fighter.busy():
		await _view.stepped


func swap(one: int, other: int) -> void: ## `BattleViewCore_ProcSwapPokemon`
	_view.page.sound(SWAP_SOUND)
	_settle({one: other, other: one})
	await _view.stepped


func turn(side: int, way: Way) -> void: ## `BattleViewMultiCellSprite_RotationTask`
	_view.tasks += 1
	var trio: Array[int] = [side + FIRST, side + FIRST + 2, side + FIRST + 4]
	var speed: int = TURN_SPEED if way == Way.THIRD else -TURN_SPEED
	_view.arena.turn_ground(side, signi(speed), TURN_TICKS)
	_view.page.sound(TURN_SOUND)
	for tick: int in TURN_TICKS:
		for index: int in trio.size():
			if _view.standing(trio[index]) != null:
				_view.standing(trio[index]).at = _around(side, int(TURN_FROM[side][index]) + speed * tick)
		await _view.stepped
	_view.page.sounds.append({"kind": "stop_sound", "id": TURN_SOUND})
	_view.page.sound(TURNED_SOUND)
	var to: Dictionary[int, int] = {}
	for index: int in trio.size():
		to[trio[index]] = trio[(TURN_TO[way] as Array).find(index)]
	_settle(to)
	_view.tasks -= 1
	await _view.stepped


static func _around(side: int, angle: int) -> Vector3i:
	var turned: float = float(angle & 0xFFFF) / 0x10000 * TAU
	return Vector3i(roundi(sin(turned) * TURN_WIDE * NdsFixed.ONE), TURN_HIGH, roundi((TURN_AT[side] + cos(turned) * TURN_WIDE) * NdsFixed.ONE))


func _settle(to: Dictionary[int, int]) -> void: ## Everyone at one of the keys goes to its value, with what is known of it.
	var panels: Dictionary[int, Dictionary] = {}
	var facts: Dictionary[int, Dictionary] = {}
	for from: int in to:
		facts[to[from]] = _view.facts[from]
		var box: Gen5BattleBox = _view.boxes.of(from)
		panels[to[from]] = box.panel if box != null and box.shown else {}
	_view.arena.move(to)
	for position: int in facts:
		_view.facts[position] = facts[position]
		var fighter: Gen5Fighter = _view.standing(position)
		if fighter != null and not fighter.visible and facts[position].get("veiled", false):
			fighter.visible = true
		_view.show_box(position, panels[position])


func zoom(position: int) -> void: ## `BattleViewEffect_SetCommandZoom`: on whoever is to act, or on one of the foes.
	if position & 1 != 0:
		var at: Vector3i = _view.arena.home_of(position)
		_view.arena.camera.set_at(at + FOE_ZOOM, at + Vector3i(0, FOE_ABOVE, 0))
		return
	var styles: Array = ZOOMS[_view.arena.style]
	_view.play(styles[mini(maxi(position - FIRST, 0) / 2, styles.size() - 1)])
