class_name Gen4TitleEntrance
extends RefCounted

## What Sinnoh's cartridges show between their movie and their title (`TitleScreen_ShowIntro`): the camera comes to where
## the title has it, and meanwhile everything else is done once at a fixed step.

const FLASH: int = 10 ## Steps.

var _page: Gen4TitleDiamond
var _stand: Vector3 ## Where the title's own camera comes to,
var _target: Vector3 ## and what it looks at.
var _acts: Array[Array] = [] ## `[count, Callable]`
var _count: int = 0
var _last: int = 0 ## Its last step.
var _flash := Vector2i.ZERO ## Its first step, and which way it goes.


func _init(page: Gen4TitleDiamond, stand: Vector3, target: Vector3) -> void:
	_page = page
	_stand = stand
	_target = target
	for layer: Gen4Layer in _layers():
		layer.visible = false


func _layers() -> Array[Gen4Layer]: ## The title's, that are not there yet.
	return []


func step() -> bool: ## Whether it is over.
	_move()
	if not _acts.is_empty() and int(_acts[0][0]) == _count:
		(_acts.pop_front()[1] as Callable).call()
	_shine()
	_approach()
	_count += 1
	return _count > _last


func _move() -> void: ## What goes on by itself.
	pass


func _approach() -> void: ## The title's own models, already.
	pass


func _flares(from: int) -> Array[Array]: ## Acts: twice brighter and back, then all is white.
	return [[from, _flare.bind(1)], [from + FLASH, _flare.bind(-1)], [from + FLASH * 2, _flare.bind(1)], [from + FLASH * 3, _flare.bind(-1)],
		[from + FLASH * 4 + 2, _wipe.bind(true, 5, 2, true, [_page.top, _page.bottom] as Array[Gen4Surface])]]


func _flare(way: int) -> void:
	_flash = Vector2i(_count, way)


func _shine() -> void: ## `BrightnessController_StepTransition`
	var since: int = _count - _flash.x
	if _flash.y == 0 or since > FLASH:
		return
	var bright: int = Gen4Page.WHITE * since / FLASH
	_light(bright if _flash.y > 0 else Gen4Page.WHITE - bright)


func _light(_bright: int) -> void: ## What there is, in sixteenths of white.
	pass


func _wipe(out: bool, steps: int, every: int, white: bool, screens: Array[Gen4Surface]) -> void:
	_page.ask(_page.wipe.bind(out, 0, steps, every, white, Callable(), screens))


func settle() -> void: ## All there is of the title's backgrounds shows.
	for layer: Gen4Layer in _layers():
		layer.visible = true


func drop() -> void: ## What it still has of its own.
	pass
