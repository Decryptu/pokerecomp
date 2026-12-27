class_name Gen5FieldPuzzleStadium
extends Gen5FieldPuzzle
## The arena of the Pokémon World Tournament (`world_tournament_stadium_gimmick.c`): the big screen with the portraits
## and names of who fights, the lights, the show at the entrance and the scenes the leaders come with. A thing's
## `painted` says what goes on its textures.

enum Part { FACES, NAMES, FACE, NAME, SCREEN, INTRO, INTRO_REST, LIGHTS, CROWD = 11, OWN_SCENE = 15 }
enum Shown { BOTH, PLAYER, OPPONENT, NOBODY }

const MODELS: StringName = &"wbt_stadium_gimmick_models"
const PORTRAITS: StringName = &"wbt_stadium_gimmick" ## Tiles and colours by trainer class.
const SCREEN_PLACE := Vector3(368, 0, 160)
const WEST := Vector3(256, 0, 256)
const EAST := Vector3(768, 0, 256)
const EAST_LIGHTS: Array[int] = [8, 10]
const CROWDS: Array[Array] = [[11], [12], [11, 12, 13], [14]]
const FACE_ON: Array[String] = ["wbt_v_kao1", "wbt_v_kao2"]
const PORTRAIT_ACROSS: int = 32 ## Tiles.
const PORTRAIT := Rect2i(28, 0, 4, 4)
const PLATE_TILES: int = 16
const MIDDLE: int = 31 ## Of a name among two,
const MIDDLE_ALONE: int = 38 ## and of one alone.
const NAME_ON: Array[String] = ["wbt_name01", "wbt_name02", "wbt_name03"]
const FIRST_SCENE: int = 0x22
const SCENE_FILES: int = 4
const SCENE_SIDES: int = 2
const ALONE: int = 20 ## The champion's scene comes in two parts.
const ALONE_FIRST: int = 0xC2
const ALONE_SECOND: int = 0xC6

var _faces: Array[int] = [0, 0]
var _names: Array[String] = ["", ""]
var _awaited: Dictionary[StringName, Gen5Thing.Motion] = {} ## What is called once that animation is over.


func enter() -> void:
	lay(MODELS)
	for index: int in things.size():
		place(index, SCREEN_PLACE if index < Part.INTRO else EAST if index in EAST_LIGHTS else WEST, false)


func step() -> void:
	super()
	for then: StringName in _awaited.keys():
		if _awaited[then].ended:
			_awaited.erase(then)
			call(then)


func _start(index: int, loops: bool = false) -> Gen5Thing:
	things[index].shown = true
	things[index].play_all(loops)
	return things[index]


func _hide_screen() -> void:
	for index: int in Part.SCREEN:
		things[index].shown = false


# The screen.


func tournament_set_name_plates(values: PackedInt32Array) -> void:
	var games: Gen5Tournament = (field.host.helper(Gen5ScriptTournament) as Gen5ScriptTournament).games
	var own: Dictionary = games.entrants[games.player_seat()]
	var both: Array[Dictionary] = [own if values[0] == Shown.PLAYER else games.opponent(), own]
	_hide_screen()
	for index: int in 2:
		_faces[index] = both[index]["class"]
		_names[index] = both[index]["name"]
	if values[0] == Shown.BOTH:
		things[Part.NAMES].painted = {NAME_ON[0]: _plate(0, MIDDLE), NAME_ON[1]: _plate(1, MIDDLE)}
	else:
		things[Part.NAME].painted = {NAME_ON[2]: _plate(0, MIDDLE_ALONE)}


func _plate(index: int, middle: int) -> Dictionary:
	var font: Gen4Font = Gen5Font.of(field.data)
	var at := Vector2i(middle - font.text_width(_names[index]) / 2, 0)
	return Gen5Plate.lettered(font, _names[index], PLATE_TILES, Vector2i(Gen4Font.INK, Gen4Font.SHADOW), at)


func _portrait(index: int) -> Dictionary:
	return Gen5Plate.pictured(field.files, PORTRAITS, Vector2i(_faces[index] * 2, _faces[index] * 2 + 1), PORTRAIT_ACROSS, PORTRAIT)


func tournament_show_portraits(values: PackedInt32Array) -> void:
	_hide_screen()
	_awaited.erase(&"_show_names")
	_awaited.erase(&"_show_name")
	if values[0] == Shown.NOBODY:
		_start(Part.SCREEN, true)
		return
	var pair: bool = values[0] == Shown.BOTH
	var faces: Gen5Thing = _start(Part.FACES if pair else Part.FACE)
	faces.painted = {FACE_ON[0]: _portrait(0)}
	if pair:
		faces.painted[FACE_ON[1]] = _portrait(1)
	else:
		things[Part.SCREEN].shown = false
	faces.play(0, true)
	_awaited[&"_show_names" if pair else &"_show_name"] = faces.motions[1]


func _show_names() -> void:
	things[Part.SCREEN].shown = false
	things[Part.NAMES].shown = true


func _show_name() -> void:
	things[Part.NAME].shown = true


# The show.


func tournament_play_stadium_intro(_values: PackedInt32Array) -> void:
	things[Part.INTRO_REST].shown = false
	_awaited[&"_rest_intro"] = _start(Part.INTRO).motions[0]


func _rest_intro() -> void:
	things[Part.INTRO].shown = false
	_start(Part.INTRO_REST, true)


func tournament_switch_lights(values: PackedInt32Array) -> void:
	var side: int = Part.LIGHTS + int(values[1] != 0)
	things[side].shown = values[0] != 0
	things[side + 2].shown = values[0] == 0


func tournament_play_crowd(values: PackedInt32Array) -> void:
	for index: int in CROWDS[values[0]]:
		_start(index)


func tournament_load_portrait_scene(values: PackedInt32Array) -> void: ## Of a leader, on the west or east side.
	things.resize(Part.OWN_SCENE)
	_awaited.erase(&"_go_on")
	var place_of: int = values[0]
	var side: int = values[1]
	if place_of == ALONE:
		_add_scene(ALONE_FIRST + side * 2, 1, side)
		_add_scene(ALONE_SECOND + side * SCENE_FILES, SCENE_FILES - 1, side)
		things[Part.OWN_SCENE + 1].shown = false
		_awaited[&"_go_on"] = _start(Part.OWN_SCENE).motions[0]
		return
	_add_scene(FIRST_SCENE + (place_of * SCENE_SIDES + side) * SCENE_FILES, SCENE_FILES - 1, side)
	_start(Part.OWN_SCENE)


func _add_scene(first: int, motions: int, side: int) -> void:
	build(MODELS, first, range(first + 1, first + motions + 1)).at = EAST if side == 1 else WEST


func _go_on() -> void:
	_start(Part.OWN_SCENE + 1)
