class_name Gen3BattleShow
extends RefCounted # The controllers' use of [Gen3AnimVm], as steps for [Gen3BattleScreen]: moves, general and status animations, balls, and the ways out of and back into them.

enum Special { LEVEL_UP, SWITCH_OUT_PLAYER, SWITCH_OUT_OPPONENT, BALL, BALL_WITH_TRAINER, SUBSTITUTE_TO_MON, MON_TO_SUBSTITUTE } # `B_ANIM_*` of `gBattleAnims_Special`.

const CASTFORM_CHANGE: int = 0
const SUBSTITUTE_FADE: int = 2
const CASTFORM_SUBSTITUTE: int = 0x80
const THROUGH_SUBSTITUTE: Array[int] = [2, 10, 11, 12, 13, 17] # `ShouldAnimBeDoneRegardlessOfSubstitute`.
const NEEDED_MOVES: Array[int] = [144, 164] # Transform and Substitute change the sprite, so they play with the scenes off too.
const STATUSES: Array = [[0x20, 6], [0x88, 0], [0x10, 2], [0x07, 4], [0x40, 5]] # `STATUS1_*` masks and their `B_ANIM_STATUS_*`, in the order they are asked.
const VOLATILES: Array = [[0xF0000, 3], [0x07, 1], [0x10000000, 7], [0x8000000, 8], [0xE000, 9]] # `STATUS2_*`.
const CAUGHT: int = 4 # `BALL_3_SHAKES_SUCCESS`.
const BLOCKED: int = 5
const DODGED: int = 6
const THROW_DELAY: int = 31 # `Task_StartSendOutAnim`.
const STARS_TAG: int = 10233

var scene: Gen3BattleScene
var opening: Gen3BattleIntro
var vm: Gen3AnimVm
var animations: bool = true
var _hits: int = 0 # `gMultiHitCounter` of the last move shown.


func _init(battle_scene: Gen3BattleScene, intro: Gen3BattleIntro) -> void:
	scene = battle_scene
	opening = intro
	vm = scene.vm


func _view(battler: int) -> Gen3BattlerView:
	return scene.mons.views[clampi(battler, 0, 3)]


func _ball() -> Gen3AnimBall:
	return vm.of(&"ball") as Gen3AnimBall


func play(kind: StringName, index: int, event: Dictionary) -> Array[Callable]:
	return [func() -> bool:
		if vm.active:
			return false
		vm.launch(kind, index, event)
		return true, settled]


func settled() -> bool:
	return not vm.active


func _special(index: Special, battler: int) -> Array[Callable]:
	return play(&"special", index, {"attacker": battler, "target": battler})


func _can_act(battler: int) -> bool: # The Safari Zone's player acts through the trainer's own sprite.
	return _view(battler).present or battler == 0 and scene.trainers.has(Vector2i.ZERO)


func move(event: Dictionary) -> Array[Callable]: # `PlayerDoMoveAnimation`.
	var number: int = int(event.get("move", 0))
	_hits = int(event.get("hits", 0))
	if not _can_act(int(event.get("attacker", 0))) or not animations and number not in NEEDED_MOVES:
		return []
	var out: Array[Callable] = play(&"move", Gen3BattleAnimAssets.shown_as(scene.data, number), event)
	out.append(_copy_invisibilities)
	return out


func _copy_invisibilities() -> bool: # `CopyAllBattleSpritesInvisibilities`.
	for battler: int in scene.mons.count():
		if _view(battler).present:
			_view(battler).invisible = scene.mons.sprite(battler).invisible
	return true


func general(event: Dictionary) -> Array[Callable]: # `TryHandleLaunchBattleTableAnimation`.
	var id: int = int(event.get("id", -1))
	var battler: int = int(event.get("attacker", 0))
	var argument: int = int(event.get("argument", 0))
	var view: Gen3BattlerView = _view(battler)
	if not _can_act(battler) or view.behind_substitute and id not in THROUGH_SUBSTITUTE:
		return []
	if id == CASTFORM_CHANGE and argument & CASTFORM_SUBSTITUTE != 0:
		view.form = argument & ~CASTFORM_SUBSTITUTE
		return []
	if id == SUBSTITUTE_FADE and view.present and scene.mons.sprite(battler).invisible:
		return []
	return play(&"general", id, event)


func status(event: Dictionary) -> Array[Callable]: # `InitAndLaunchChosenStatusAnimation`.
	var battler: int = int(event.get("battler", 0))
	for row: Array in VOLATILES if bool(event.get("volatile", false)) else STATUSES:
		if _view(battler).present and int(event.get("status", 0)) & int(row[0]) != 0:
			return play(&"status", int(row[1]), {"attacker": battler, "target": battler})
	return []


func level_up(battler: int) -> Array[Callable]:
	return _special(Special.LEVEL_UP, battler)


func throw_ball(event: Dictionary) -> Array[Callable]: # `PlayerHandleBallThrowAnim`, or a trainer's who stands on the field.
	var with_trainer: bool = not _view(0).present and scene.trainers.has(Vector2i.ZERO)
	return [func() -> bool:
		if vm.active:
			return false
		vm.throw_case = _throw_case(event)
		vm.doing = vm.launch(&"special", Special.BALL_WITH_TRAINER if with_trainer else Special.BALL, {"attacker": 0, "target": int(event.get("target", 1)), "item": int(event.get("item", 0))})
		return true, func() -> bool:
			vm.doing = vm.doing and vm.active
			return not vm.doing]


static func _throw_case(event: Dictionary) -> int:
	if bool(event.get("dodged", false)):
		return DODGED
	return BLOCKED if bool(event.get("blocked", false)) else clampi(int(event.get("shakes", 0)), 0, CAUGHT)


func substitute(event: Dictionary) -> Array[Callable]: # Its owner steps out for a move and back, once for all the hits of one.
	var battler: int = int(event["battler"])
	var shown: bool = bool(event.get("shown", true))
	var behind: bool = shown or bool(event.get("behind", false))
	var view: Gen3BattlerView = _view(battler)
	if not view.present or shown and _hits >= 2:
		return []
	var out: Array[Callable] = []
	if view.substitute_sprite != shown and behind:
		out.append_array(_special(Special.MON_TO_SUBSTITUTE if shown else Special.SUBSTITUTE_TO_MON, battler))
	out.append(func() -> bool:
		view.behind_substitute = behind
		view.faded = false
		if view.substitute_sprite != shown:
			scene.mons.set_substitute(battler, shown)
		return true)
	return out


func send_out(event: Dictionary, show_healthbox: Callable) -> Array[Callable]: # `PlayerHandleIntroTrainerBallThrow` to `SwitchIn_CleanShinyAnimShowSubstitute`.
	var battler: int = int(event["battler"])
	var side: int = battler & 1
	var index: int = battler >> 1 if scene.trainers.has(Vector2i(side, battler >> 1)) else 0
	var throws: bool = scene.trainers.has(Vector2i(side, index))
	var clock: Array[int] = [THROW_DELAY if throws else 0]
	return [func() -> bool:
		opening.hide_summary(side)
		opening.leave_trainer(side, index, true)
		return true, func() -> bool:
			clock[0] -= 1
			return clock[0] < 0, func() -> bool:
				vm.intro_active = vm.intro_active or throws and scene.is_double()
				_hits = 0
				scene.mons.enter(battler, event["mon"])
				vm.refresh()
				_ball().do_pokeball_send_out_animation(battler)
				return true, func() -> bool: return not _view(battler).ball_anim_active, _landed.bind(battler, show_healthbox),
			func() -> bool: return _view(battler).finished_shiny and not scene.healthboxes_sliding() and not opening.trainer_moving(side, index) and scene.mons.sprite(battler).anim.ended, _end_shiny.bind(battler)]


func _landed(battler: int, show_healthbox: Callable) -> bool:
	var sprite: Gen3BattleSprite = scene.mons.sprite(battler)
	_view(battler).ball_anim_active = false
	sprite.invisible = false
	sprite.y2 = 0
	if scene.mons.enters_moving(battler):
		sprite.start_anim(1)
	if not scene.mons.views.any(func(view: Gen3BattlerView) -> bool: return view.present and view.ball_anim_active):
		vm.intro_active = false
	_ball().try_shiny_animation(battler)
	show_healthbox.call(battler)
	return true


func shiny(battler: int) -> Array[Callable]: # `TryShinyAnimAfterMonAnim`, which a ghost keeps to itself.
	if scene.mons.is_veiled(battler):
		return []
	return [func() -> bool:
		vm.refresh()
		_ball().try_shiny_animation(battler)
		return true, func() -> bool: return _view(battler).finished_shiny, _end_shiny.bind(battler)]


func _end_shiny(battler: int) -> bool:
	_view(battler).tried_shiny = false
	_view(battler).finished_shiny = false
	if not scene.mons.views.any(func(view: Gen3BattlerView) -> bool: return view.tried_shiny):
		vm.free_gfx(STARS_TAG)
	return true


func step_out(battler: int) -> Array[Callable]: # A Pokémon leaves the field as itself.
	if not _view(battler).present or not _view(battler).substitute_sprite:
		return []
	return _special(Special.SUBSTITUTE_TO_MON, battler)


func recall(battler: int) -> Array[Callable]: # `DoSwitchOutAnimation`.
	if not _view(battler).present:
		return []
	var out: Array[Callable] = step_out(battler)
	out.append_array(_special(Special.SWITCH_OUT_PLAYER if battler & 1 == 0 else Special.SWITCH_OUT_OPPONENT, battler))
	return out
