class_name Gen4HeartGoldCreationPage
extends Gen4EndingPage

## Arceus making an egg at the Sinjoh Ruins (`ScriptCinematic_Arceus`): pictures that fade into one another,
## as a list of commands in the overlay says.

enum Command {
	WAIT, FROM_BLACK, TO_BLACK, FROM_WHITE, TO_WHITE, FADED, PICTURE, LAYER, PRIORITY, PLANE, BLEND, STOP_BLEND,
	KEEP_MUSIC, STOP_MUSIC, MUSIC, SHOW, PLACE, SPRITE_PRIORITY, MARK, END,
}
const WORDS: Array[int] = [2, 3, 3, 3, 3, 1, 3, 3, 3, 4, 3, 1, 1, 1, 2, 2, 3, 2, 2, 1] ## A command and what it is told.
const ARCHIVE: StringName = &"a/2/4/5"
const CHARACTERS: int = 68 ## From a picture's map to its characters, and from these to its colours.
const COLOURS: int = 4096
const LAYERS: int = 3
const FULL: int = 15
const SPRITE: Array[int] = [204, 205, 206] ## Characters, cells and sequence of the one sprite.
const MODELS: int = 297 ## `MMODEL_FOLLOWER_MON_BULBASAUR`
const ARCEUS: int = 493

var _words: PackedInt32Array
var _priorities: Array[int] = [0, 1, 2]
var _from: Array[int] = [0, 0] ## How strong each of the two is before they are blended.
var _planes: Array[int] = [0, 0] ## The layers to blend, each a bit,
var _blended: Array[int] = [0, 0] ## and those the screen blends now,
var _own: int = 0 ## the first of them this strong.
var _sprite: Gen4Sprite


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	_words = files.member(&"table/creation_scene").to_int32_array()
	for number: int in LAYERS:
		top.layer(number).palette = Gen4Palette.new(COLOURS)
		top.layer(number).step = Gen4Palette.WIDTH
	_sprite = _stand()


func _stand() -> Gen4Sprite: ## `ov106_021E66FC`: in the looks of the Arceus that leads the party.
	var mon: Dictionary = {"species": ARCEUS, "form": 0}
	var shiny: bool = false
	if not state.party.is_empty() and int(state.party[0]["species"]) == ARCEUS:
		mon = state.party[0]
		shiny = Gen4Mon.is_shiny(mon)
	var looks: NdsTexture = NdsTexture.open(files.member(&"mmodel", MODELS + Gen4FieldFollower.picture(data, mon)))
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, SPRITE[0], SPRITE[1], SPRITE[2])
	cells.pixels = PackedByteArray()
	for index: int in looks.count():
		var area: Vector2i = looks.size(index)
		cells.pixels.append_array(Nds2d.image_to_tiles(Image.create_from_data(area.x, area.y, false, Image.FORMAT_R8, looks.indices(index))))
	var out: Gen4Sprite = stand([cells, looks.colours(int(shiny), NdsTexture.COLOURS_16, false)], Vector2i.ZERO, 0, 0)
	out.visible = false
	return out


func _play() -> void: ## `ov106_021E6988`
	var at: int = 0
	while _words[at] != Command.END:
		var told: PackedInt32Array = _words.slice(at + 1, at + WORDS[_words[at]])
		if _words[at] in [Command.WAIT, Command.FADED, Command.PICTURE, Command.BLEND]:
			await _pass(_words[at], told)
		elif _words[at] <= Command.TO_WHITE:
			_begin(_words[at], told)
		else:
			_do(_words[at], told)
		at += WORDS[_words[at]]
	finish()


func _pass(command: int, told: PackedInt32Array) -> void: ## What takes its time, and one step more: a picture's is what the cartridge takes to read it.
	if command == Command.WAIT:
		await wait(told[0])
	elif command == Command.FADED:
		await stepped
		await lit()
	elif command == Command.PICTURE:
		_put(told[0], told[1])
	else:
		await _blend(told[0], told[1])
	await stepped


func _blend(to: int, steps: int) -> void: ## `ov106_021E68F4`: the first of the two from its strength to [param to], the second all that it leaves.
	var each: int = (absi(_from[0] - to) << 8) / steps
	for count: int in steps:
		await stepped
		_blended.assign(_planes)
		_own = _from[0] + (count * each >> 8) * signi(to - _from[0])
	await stepped
	_own = to


func _begin(command: int, told: PackedInt32Array) -> void:
	match command:
		Command.FROM_BLACK:
			fade(DARK, 0, told[0], told[1])
		Command.TO_BLACK:
			fade(0, DARK, told[0], told[1])
		Command.FROM_WHITE:
			fade(WHITE, 0, told[0], told[1])
		Command.TO_WHITE:
			fade(0, WHITE, told[0], told[1])


func _do(command: int, told: PackedInt32Array) -> void: ## A mark does nothing, and no command plays the music that was kept.
	match command:
		Command.LAYER:
			top.layer(told[0]).visible = told[1] != 0
		Command.PRIORITY:
			_priorities[told[0]] = told[1]
			top.set_priority(told[0], told[1])
		Command.PLANE:
			_planes[told[0]] = told[1]
			_from[told[0]] = told[2]
		Command.STOP_BLEND:
			_planes.fill(0)
			_blended.fill(0)
		Command.STOP_MUSIC:
			sounds.append({"kind": "stop_music"})
		Command.MUSIC:
			music(told[0])
		Command.SHOW:
			_sprite.visible = told[0] != 0
		Command.PLACE:
			_sprite.position = Vector2(told[0], told[1])


func _put(number: int, picture: int) -> void:
	var layer: Gen4Layer = top.layer(number)
	layer.palette.put(Nds2d.palette(files.unpacked(ARCHIVE, picture + CHARACTERS * 2)))
	layer.palette.flush()
	layer.load_tiles(files, ARCHIVE, picture + CHARACTERS)
	layer.load_map(files, ARCHIVE, picture)


func _step_scene() -> void: ## A layer blends only over the other of the two.
	for number: int in LAYERS:
		var under: int = _blended[1] >> 1
		if _blended[0] == 1 << number and _priorities[number] < _priorities[under]:
			top.layer(number).add_up(_own, FULL - _own)
		else:
			top.layer(number).add_up(Gen4Layer.WHOLE, 0)
