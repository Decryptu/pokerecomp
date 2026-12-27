class_name Gen4PokedexArt
extends RefCounted

## What the pages of Sinnoh's Pokédex are drawn with (`pokedex_graphics.c`, `pokedex_text_manager.c`): the
## backgrounds and sprites of `zukan`, text that rides on sprites, a species' name tag and its picture.

const ARCHIVE: StringName = &"zukan"
const TAGS: Array[int] = [81, 79, 80] ## Characters, cells and animations of each set of sprites.
const NAME_TAG: Array[int] = [78, 76, 77]
const SCROLL_BUTTONS: Array[int] = [84, 82, 83]
const TYPES: Array[int] = [90, 88, 89]
const SIZE_ICONS: Array[int] = [93, 91, 92]
const TABS: Array[int] = [96, 94, 95]
const LANGUAGES: Array[int] = [99, 97, 98]
const NEXT_BUTTONS: Array[int] = [102, 100, 101]
const TIMES: Array[int] = [105, 103, 104]
const DUNGEONS: Array[int] = [108, 106, 107]
const UNSEEN: Array[int] = [111, 109, 110]
const DIALS: Array[int] = [113, 114, 112]
const BARS: Array[int] = [116, 117, 115]
const CURSOR: Array[int] = [119, 120, 118]
const FORM_BOX: Array[int] = [122, 123, 121]
const SEARCH_BUTTONS: Array[int] = [125, 126, 124]
const SEARCH_FORMS: Array[int] = [128, 129, 127]
const FEET: StringName = &"pokefoot"
const FIRST_FOOT: int = 3
const LABEL := Vector2i(172, 32)
const BALL: int = -54 ## Beside the middle of its tag.
const CATEGORY: int = 17 ## Among the sprites of types.
const TYPE_PLATES: Array[int] = [0, 6, 14, 10, 8, 5, 11, 7, 9, 7, 1, 3, 2, 4, 15, 13, 16, 12] ## `PokedexGraphics_GetAnimIDfromType`
const NEAR: int = 0

var data: GameData
var files: Gen4Files
var surface: Gen4Surface
var archive: StringName = ARCHIVE
var _cells: Dictionary = {}
var _colours: Dictionary = {}


func _init(game_data: GameData, screen: Gen4Surface) -> void:
	data = game_data
	files = data.gen4_files()
	surface = screen


func clear() -> void:
	surface.clear()


func cells(kind: Array[int]) -> Gen4Cells:
	if not _cells.has(kind[0]):
		_cells[kind[0]] = Gen4Cells.open(files, archive, kind[0], kind[1], kind[2])
	return _cells[kind[0]]


func whole(member: int, size: Vector2i) -> Gen4Cells: ## A picture that has no cells of its own.
	var source: Dictionary = Nds2d.characters(files.unpacked(archive, member))
	var pixels: PackedByteArray = source["pixels"]
	if not source["bitmap"]:
		pixels = Nds2d.tiles_to_image(pixels, size.x / Nds2d.TILE).get_data()
	pixels.resize(size.x * size.y)
	return Gen4Cells.picture(pixels, size.x, size.y)


func colours(member: int) -> Gen4Palette:
	if not _colours.has(member):
		_colours[member] = Gen4Palette.new()
		(_colours[member] as Gen4Palette).load(files, archive, member)
	return _colours[member]


func background(number: int, characters: int, map: int, priority: int = -1) -> Gen4Layer:
	var out: Gen4Layer = surface.layer(number)
	out.load_tiles(files, archive, characters)
	if map >= 0:
		out.load_map(files, archive, map)
	if priority >= 0:
		surface.set_priority(number, priority)
	return out


func put_map(number: int, member: int, at: Vector2i) -> void: ## `Bg_LoadToTilemapRect`
	var map: Dictionary = Nds2d.screen(files.unpacked(archive, member))
	var size := Vector2i(map["width"], map["height"])
	surface.layer(number).copy_map(map["entries"], size.x, Rect2i(Vector2i.ZERO, size), at)


func sprite(kind: Array[int], member: int, sequence: int, at: Vector2i, order: int = 0, priority: int = NEAR) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(cells(kind), sequence, at, priority, order)
	out.palette = colours(member)
	return out


func words(member: int, row: int, size: Vector2i, order: int = 0, priority: int = NEAR) -> Gen4Window: ## `PokedexTextManager_NextTextData`: text among the sprites, [param size] in tiles.
	var out := Gen4Window.new(size)
	out.palette = colours(member)
	out.row = row
	out.z_index = Gen4Surface.depth(priority, order)
	out.colours(3, 2, 1)
	surface.add_child(out)
	return out


func page_text(number: int = 1, row: int = 0) -> Gen4Window: ## The window all over background [param number].
	var out: Gen4Window = surface.window(number, Rect2i(0, 0, 32, 24), row)
	out.colours(2, 1, 0)
	return out


func font() -> Gen4Font: ## Of what stands on sprites.
	return Gen4Font.of(data, Gen4Font.SUBSCREEN)


func remove(nodes: Array) -> void:
	for node: Variant in nodes:
		if is_instance_valid(node):
			(node as Node).get_parent().remove_child(node)
			(node as Node).free()


## `PokedexMain_EntryNameNumber`: tag, ball and text of [param species], `[tag, ball, words]`.
func label(species: int, national: bool, caught: bool, at: Vector2i = LABEL) -> Array:
	var tag: Gen4Sprite = sprite(NAME_TAG, 3, 0, at, 2)
	var ball: Gen4Sprite = sprite(NAME_TAG, 3, 1, at + Vector2i(BALL, 0), 1)
	ball.visible = caught
	var text: Gen4Window = words(3, 0, Vector2i(15, 2), 0)
	write_name(text, Gen4PokedexText.number(data, species, national), Gen4PokedexText.name(data, species))
	text.position = at - Vector2i(64, 8)
	return [tag, ball, text]


func move_label(parts: Array, at: Vector2i) -> void:
	(parts[0] as Node2D).position = at
	(parts[1] as Node2D).position = at + Vector2i(BALL, 0)
	(parts[2] as Node2D).position = at - Vector2i(64, 8)


func write_name(window: Gen4Window, number: int, name: String) -> void: ## `PokedexMain_DisplayNameNumberText`
	window.fill(0)
	window.write(font(), "%03d" % number if number > 0 else Gen4PokedexText.say(data, Gen4PokedexText.Entry.NO_NUMBER), 22, 0)
	window.write(font(), name, 49, 0)


## `PokedexGraphics_LoadPokemonSprite`: the first frame of a species' picture, [param shown] being `{gender, face, form, personality}`.
func picture(species: int, at: Vector2i, shown: Dictionary, order: int = 10, priority: int = NEAR) -> Gen4Sprite:
	var face: int = int(shown.get("face", Gen4Pics.Face.FRONT))
	var made: Array = Gen4Pics.of(data, species, int(shown.get("gender", 0)), face, bool(shown.get("shiny", false)), int(shown.get("form", 0)), int(shown.get("personality", 0)))
	var out: Gen4Sprite = surface.sprite(made[0], 0, at, priority, order)
	out.palette = Gen4Palette.new(Gen4Palette.ROW)
	out.palette.put(made[1])
	out.playing = false
	return out


static func shown_as(game_data: GameData, state: Gen4State, species: int) -> Dictionary: ## As it was first met.
	return {
		"gender": maxi(Gen4PokedexRecords.gender(game_data, state, species), 0), "form": Gen4PokedexRecords.first_form(game_data.id, state, species),
		"personality": Gen4PokedexRecords.spinda(state) if species == Gen4PokedexRecords.SPINDA else 0,
	}


func foot(species: int, form: int, at: Vector2i) -> Gen4Sprite: ## Giratina's other form has none, and shows Metapod's.
	var number: int = 11 if species == Gen4PokedexText.GIRATINA and form > 0 else species
	var out: Gen4Sprite = surface.sprite(Gen4Cells.open(files, FEET, FIRST_FOOT + number, 2, 1), 0, at, NEAR, 32)
	out.palette = Gen4Palette.new()
	out.palette.load(files, FEET, 0)
	return out


func types_of(species: int, form: int, at: Vector2i = Vector2i(170, 72)) -> Array[Gen4Sprite]:
	var out: Array[Gen4Sprite] = []
	var both: Array = Gen4Mon.types(data, {"species": species, "form": form})
	for index: int in both.size():
		if index == 0 or both[index] != both[0]:
			var like: int = data.type_like(both[index])
			out.append(sprite(TYPES, 13, TYPE_PLATES[like], at + Vector2i(50 * index, 0), 32))
			if like != both[index]:
				out[-1].show_cells(Gen4TypeIcons.named(data, cells(TYPES), int(cells(TYPES).sequences[TYPE_PLATES[like]]["frames"][0]["cell"]), both[index], Gen4HeartGoldPokedexArt.PLATE_INKS))
	return out


func category(text: String) -> Array: ## Its box and its words.
	var box: Gen4Sprite = sprite(TYPES, 13, CATEGORY, Vector2i(192, 52), 32)
	var window: Gen4Window = words(3, 0, Vector2i(18, 2), 31)
	window.position = Vector2(192 - 78, 52 - 8)
	window.write(font(), text, maxi((136 - font().text_width(text)) / 2, 0), 0)
	return [box, window]
