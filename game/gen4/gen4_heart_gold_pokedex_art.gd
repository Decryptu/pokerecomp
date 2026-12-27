class_name Gen4HeartGoldPokedexArt
extends Gen4PokedexArt

## What the pages of Johto's Pokédex are drawn with: `zukan_gra`, whose windows, sprites and strips of
## buttons stand in the tables of overlay 18.

const GRAPHICS: StringName = &"zukan_gra"
const BUTTONS: Array[int] = [12, 13, 14] ## Characters, cells and animations; their colours are [constant BUTTON_COLOURS].
const FLAGS: Array[int] = [53, 54, 55]
const QUESTION: Array[int] = [26, 27, 28]
const CAUGHT: Array[int] = [29, 30, 31]
const PLATES := Vector2i(33, 34) ## Cells and animations of the types.
enum Colours { TOUCH = 2, BUTTONS = 15, UPPER = 18, CAUGHT = 32, PLATES = 35, FLAGS = 56 }
const PLATE_MEMBERS: Array[int] = [36, 42, 50, 46, 44, 41, 47, 43, 45, 36, 37, 39, 38, 40, 51, 49, 52, 48] ## By type.
const PLATE_INKS := Vector2i(14, 15)
const PLATE_ROWS: Array[int] = [0, 2, 0, 3, 1, 1, 3, 2, 0, 0, 2, 2, 1, 1, 1, 0, 2, 3]
const PLATE := Vector2i(168, 72)
const PLATE_STEP: int = 49


func _init(game_data: GameData, screen: Gen4Surface) -> void:
	super(game_data, screen)
	archive = GRAPHICS


func font() -> Gen4Font:
	return Gen4Font.of(data, Gen4Font.BUTTONS)


func say(entry: int) -> String: ## Out of the bank [Gen4PokedexText] knows, in Johto's own numbers.
	return Gen4PokedexText.texts(data)[entry]


## `AddWindow` of a row of the overlay's tables: background, corner and size in tiles, row of colours.
func window(row: Array) -> Gen4Window:
	var out: Gen4Window = surface.window(row[0], Rect2i(row[1], row[2], row[3], row[4]), row[5])
	out.colours(2, 1, 0)
	return out


func button(sequence: int, at: Vector2i, order: int, priority: int = 3, row: int = 1) -> Gen4Sprite: ## One of the touch screen's shapes.
	var out: Gen4Sprite = surface.sprite(cells(BUTTONS).one_row(), sequence, at, priority, order)
	out.palette = colours(Colours.BUTTONS)
	out.row = row
	out.speed = 1.0
	return out


## `ov18_021F9648`: [param text] in a [method window] of [param inks], centred about line [param about] of it.
func print_in(row: Array, text: String, about: int, inks: Vector2i = Vector2i(2, 1), small: bool = false, y: int = 0) -> Gen4Window:
	var out: Gen4Window = window(row)
	var used: Gen4Font = font() if small else Gen4Font.of(data)
	out.colours(inks.x, inks.y, 0)
	out.write(used, text, about - used.text_width(text) / 2, y)
	return out


func icon(species: int, form: int, at: Vector2i, order: int = 0, priority: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(Gen4Pics.icon(data, species, form), 0, at, priority, order)
	out.palette = Gen4Palette.new()
	out.palette.put(Gen4Pics.icon_colours(data))
	out.row = Gen4Pics.icon_row(data, species, form)
	return out


func strip(number: int, member: int, at: int, wide: int = 32) -> void: ## `sub_020196E8`: a strip of the map from line [param at] on, as far as the screen goes.
	var map: Dictionary = Nds2d.screen(files.unpacked(archive, member))
	surface.layer(number).copy_map(map["entries"], int(map["width"]), Rect2i(0, 0, wide, int(map["height"])), Vector2i(0, at))


func plates(species: int, form: int) -> void:
	var both: Array = Gen4Mon.types(data, {"species": species, "form": form})
	for index: int in both.size():
		var type: int = both[index]
		if index == 0 or type != both[0]:
			var like: int = data.type_like(type)
			var plate: Gen4Cells = Gen4Cells.open(files, archive, PLATE_MEMBERS[like], PLATES.x, PLATES.y).one_row()
			var out: Gen4Sprite = surface.sprite(plate if like == type else Gen4TypeIcons.named(data, plate, 0, type, PLATE_INKS), 0, PLATE + Vector2i(PLATE_STEP * index, 0), 3, 10)
			out.palette = colours(Colours.PLATES)
			out.row = PLATE_ROWS[like]
