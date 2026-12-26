class_name Gen4DiamondCreditsScene
extends RefCounted

## A scene of Diamond and Pearl's credits: pictures on both screens, each a map and tiles of `ending`. The names have
## background 1 of the cartridge, the ground background 0.

const ARCHIVE: StringName = Gen4CreditsPage.ARCHIVE
const NEAR: int = 2
const FAR: int = 3
const MELT_STEP: int = 0x10000 / 90 ## 4096ths of a sixteenth.
const MELTED: int = 93 ## Steps until the scene knows of it.
const OUT: int = 32

var page: Gen4DiamondCreditsPage: ## Which owns the scene, so that the scene must not keep it.
	get:
		return _owner.get_ref()
var _owner: WeakRef
var _state: int = 0
var _time: int = 0
var _coming: int = 0 ## The background that melts in, over [member _going].
var _going: int = 0


func _init(owner: Gen4DiamondCreditsPage) -> void:
	_owner = weakref(owner)


func move() -> void: ## What goes on by itself, before the scene has begun too.
	pass


func run() -> bool: ## Whether it is over.
	return true


func close() -> void:
	for surface: Gen4Surface in [page.top, page.bottom]:
		surface.drop(NEAR)
		surface.drop(FAR)


func _lay(number: int, below: int, above: int) -> void: ## On background [param number], the map [param below] on the bottom screen and [param above] on the top one, the tiles of each coming after it.
	for screen: int in 2:
		var map: int = [above, below][screen]
		var layer: Gen4Layer = ([page.top, page.bottom][screen] as Gen4Surface).layer(number)
		var entries: Dictionary = Nds2d.screen(page.files.unpacked(ARCHIVE, map))
		layer.load_tiles(page.files, ARCHIVE, map + 1)
		layer.resize(entries["width"], entries["height"])
		layer.put_map(entries["entries"], entries["width"])


func _scroll(across: int) -> void:
	for surface: Gen4Surface in [page.top, page.bottom]:
		for number: int in [NEAR, FAR]:
			surface.layer(number).scroll = Vector2i(across, 0)


func _next() -> void:
	_state += 1
	_time = 0


func _passed(steps: int) -> bool:
	_time += 1
	return _time >= steps


func _seen(number: int, sixteenths: int) -> void:
	for surface: Gen4Surface in [page.top, page.bottom]:
		surface.layer(number).modulate.a = sixteenths / 16.0


func _melt(coming: int, going: int) -> void: ## `ov84_021D801C`
	_coming = coming
	_going = going
	_seen(coming, 0)
	_next()


func _melted() -> bool: ## `ov84_021D8150`
	_time += 1
	if _time == 1:
		for surface: Gen4Surface in [page.top, page.bottom]:
			surface.set_priority(_coming, NEAR)
			surface.set_priority(_going, FAR)
	_seen(_coming, clampi((_time - 1) * MELT_STEP >> NdsFixed.SHIFT, 0, 16))
	return _time >= MELTED


func _go_dark() -> void:
	page.darken(Gen4CreditsPage.NORMAL, Gen4CreditsPage.BLACK, OUT)
	_next()


func _light_up(steps: int) -> void:
	page.darken(Gen4CreditsPage.BLACK, Gen4CreditsPage.NORMAL, steps)
	_next()
