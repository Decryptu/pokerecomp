class_name Gen4HeartGoldCreditsDancers
extends RefCounted

## What frames both screens of HeartGold's credits: a coloured column, and six of a Pokémon down its sides. Now and then
## a puff hides them all while they change (`HandleSceneTransition`).

const CHANGES: Array[int] = [890, 1780, 2615, 3030, 4295] ## `sSceneTransitionTimings`, which are `sScreenFlipTimings` too.
const NEAR_MAPS: Array[int] = [7, 17, 9, 15, 13, 11]
const FAR_MAPS: Array[int] = [8, 18, 10, 16, 14, 12]
const TILES: int = 5
const COLOURS: int = 4
const ROWS: int = 7
const NEAR: int = 2
const FAR: int = 3
const NEAR_PRIORITIES: Array[int] = [1, 2] ## On the screen with the names, and on the other.
const FILES := Vector4i(1, 2, 3, 0) ## Characters, cells, sequences and colours.
const DANCES: Array[int] = [6, 1, 2, 4, 3, 5] ## `sPokemonSpriteSeqNos`
const PUFF: int = 7
const PUFF_LASTS: int = 31 ## Steps after it has come.
const COLUMNS := Vector2i(16, 240)
const EACH_SIDE: int = 3
const FIRST_Y: int = 16
const APART: int = 80
const PRIORITY: int = 1

var _files: Gen4Files
var _surfaces: Array[Gen4Surface] = []
var _dancers: Array[Gen4Sprite] = []
var _puffs: Array[Gen4Sprite] = []
var _next: int = 0 ## Of [constant CHANGES].


func _init(files: Gen4Files, surfaces: Array[Gen4Surface]) -> void:
	_files = files
	_surfaces = surfaces
	var cells: Gen4Cells = Gen4Cells.open(files, Gen4HeartGoldCreditsPage.ARCHIVE, FILES.x, FILES.y, FILES.z)
	for index: int in surfaces.size():
		var surface: Gen4Surface = surfaces[index]
		surface.colours.load(files, Gen4HeartGoldCreditsPage.ARCHIVE, COLOURS, 0, ROWS)
		surface.sprite_colours.load(files, Gen4HeartGoldCreditsPage.ARCHIVE, FILES.w, 0, ROWS)
		for number: int in [NEAR, FAR]:
			surface.layer(number).load_tiles(files, Gen4HeartGoldCreditsPage.ARCHIVE, TILES)
		surface.set_priority(NEAR, NEAR_PRIORITIES[index])
		for place: int in EACH_SIDE * 2:
			var at := Vector2i(COLUMNS[place / EACH_SIDE], FIRST_Y + place % EACH_SIDE * APART)
			_dancers.append(surface.sprite(cells, DANCES[0], at, PRIORITY, 1))
			_puffs.append(surface.sprite(cells, PUFF, at, PRIORITY, 0))
	for sprite: Gen4Sprite in _dancers + _puffs:
		sprite.speed = Gen4Sprite.SPEED
	_show_puffs(false)
	_dress(0)


func _show_puffs(shown: bool) -> void:
	for puff: Gen4Sprite in _puffs:
		puff.visible = shown


func _dress(scene: int) -> void:
	for surface: Gen4Surface in _surfaces:
		surface.layer(NEAR).load_map(_files, Gen4HeartGoldCreditsPage.ARCHIVE, NEAR_MAPS[scene])
		surface.layer(FAR).load_map(_files, Gen4HeartGoldCreditsPage.ARCHIVE, FAR_MAPS[scene])


func change(timer: int) -> bool: ## Whether the screens change places on this step.
	if _next >= CHANGES.size():
		return false
	match timer - CHANGES[_next]:
		0:
			for puff: Gen4Sprite in _puffs:
				puff.play(PUFF, true)
			_show_puffs(true)
			return true
		1:
			_dress(_next + 1)
			for dancer: Gen4Sprite in _dancers:
				dancer.play(DANCES[_next + 1], true)
		PUFF_LASTS:
			_show_puffs(false)
			_next += 1
	return false


func step() -> void:
	for index: int in _dancers.size():
		_dancers[index].step()
		_puffs[index].step()


func close() -> void:
	for sprite: Gen4Sprite in _dancers + _puffs:
		sprite.queue_free()
	for surface: Gen4Surface in _surfaces:
		surface.drop(NEAR)
		surface.drop(FAR)
