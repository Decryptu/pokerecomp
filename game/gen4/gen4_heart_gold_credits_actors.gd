class_name Gen4HeartGoldCreditsActors
extends RefCounted

## The people and Pokémon who play the journey once more in HeartGold's credits (`HandleCutscenes`), sixteen scenes long.
## Every actor has one sequence that moves it too, and a scene is over when all of them are.

const SCENES: int = 16
const SCENE_BYTES: int = 200
const FILES_FROM: int = 2 ## In a scene: the numbers of the files it needs.
const ACTORS_FROM: int = 8
const ACTOR_BYTES: int = 12 ## A number, which of the files, the sequence, where, and from when.
const FILE_ROW: int = 16 ## Bytes: colours, characters, cells and sequences.
const BOY: int = 5
const GIRL: int = 7 ## Each stands in for the other when the player is a girl.
const PRIORITY: int = 3


class Actor extends RefCounted:
	var sprite: Gen4Sprite
	var enters: int


var _files: Gen4Files
var _surface: Gen4Surface
var _girl: bool
var _scenes: PackedByteArray
var _who: PackedByteArray
var _scene: int = 0
var _actors: Array[Actor] = []


func _init(files: Gen4Files, surface: Gen4Surface, gender: int) -> void:
	_files = files
	_surface = surface
	_girl = gender == Gen4Mon.GENDER_FEMALE
	_scenes = files.member(&"table/credits_scenes")
	_who = files.member(&"table/credits_files")
	_cast()


func _cast() -> void: ## `InitCutsceneSprites`
	if _scene >= SCENES:
		return
	var row: int = _scene * SCENE_BYTES
	for index: int in _scenes[row + 1]:
		var at: int = row + ACTORS_FROM + index * ACTOR_BYTES
		var file: int = _scenes[row + FILES_FROM + _scenes[at + 2]]
		var actor := Actor.new()
		actor.enters = _scenes.decode_u32(at + 8)
		actor.sprite = _surface.sprite(_cells(file), _scenes[at + 3], Vector2i(_scenes.decode_s16(at + 4), _scenes.decode_s16(at + 6)), PRIORITY, index + 1)
		actor.sprite.palette = _colours(file)
		actor.sprite.visible = false
		_actors.append(actor)


func _looks(file: int) -> int: ## Whose colours and characters it has.
	if _girl and (file == BOY or file == GIRL):
		return BOY + GIRL - file
	return file


func _cells(file: int) -> Gen4Cells:
	return Gen4Cells.open(_files, Gen4HeartGoldCreditsPage.ARCHIVE, _who.decode_u32(_looks(file) * FILE_ROW + 4), _who.decode_u32(file * FILE_ROW + 8), _who.decode_u32(file * FILE_ROW + 12))


func _colours(file: int) -> Gen4Palette:
	var out := Gen4Palette.new(Gen4Palette.ROW)
	out.load(_files, Gen4HeartGoldCreditsPage.ARCHIVE, _who.decode_u32(_looks(file) * FILE_ROW), 0, 1)
	return out


func play(timer: int) -> void:
	if _scene >= SCENES:
		return
	var over: bool = true
	for actor: Actor in _actors:
		if timer == actor.enters:
			actor.sprite.visible = true
			actor.sprite.speed = Gen4Sprite.SPEED
		over = over and actor.sprite.finished()
	if over:
		close()
		_scene += 1
		_cast()


func step() -> void:
	for actor: Actor in _actors:
		actor.sprite.step()


func close() -> void:
	for actor: Actor in _actors:
		actor.sprite.queue_free()
	_actors.clear()
