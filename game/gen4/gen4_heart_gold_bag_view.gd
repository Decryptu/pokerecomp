class_name Gen4HeartGoldBagView
extends RefCounted

## The upper screen of HeartGold's bag (`application/bag/bag_app_window.c`): the player with the bag, the
## description of what the cursor is on, and what a machine teaches.

const ARCHIVE: StringName = &"bag_gra"
const TILES: int = 7
const COLOURS: int = 8
const FRONT: int = 54
const FRONT_FOR_MACHINES: int = 9
const BACKS: Array[int] = [94, 93] ## The boy's and the girl's.
const TEXT_ROW: int = 4
const DESCRIPTION := Rect2i(0, 18, 32, 6)
const DESCRIPTION_X: int = 20
const MACHINE := Rect2i(0, 13, 32, 4)
const LABELS: Array = [[101, 0, 0], [89, 0, 16], [92, 72, 0], [90, 168, 0], [91, 168, 16]] ## Entries of the bag's texts and where they stand.
const NOTHING: int = 25
const PP: int = 93
const VALUE: int = 94
const POCKETS: int = 120 ## The first pocket's description.
const PLATES_ROW: int = 4

var data: GameData
var surface: Gen4Surface
var texts: PackedStringArray
var model: Gen4HeartGoldBagModel
var description: Gen4Window
var _machine: Gen4Window
var _plates: Array[Gen4Sprite] = []


func _init(game_data: GameData, screen: Gen4Surface, gender: int, pocket: int) -> void:
	data = game_data
	surface = screen
	texts = Gen4ItemUse.bag_texts(data)
	var files: Gen4Files = data.gen4_files()
	surface.colours.load(files, ARCHIVE, COLOURS)
	for number: int in [2, 3]:
		surface.layer(number).load_tiles(files, ARCHIVE, TILES)
		surface.set_priority(number, number - 1)
	surface.layer(2).load_map(files, ARCHIVE, FRONT)
	surface.layer(3).load_map(files, ARCHIVE, BACKS[gender])
	surface.set_priority(1, 0)
	Gen4TypeIcons.load_colours(surface.sprite_colours, data, PLATES_ROW)
	description = surface.window(1, DESCRIPTION, TEXT_ROW)
	_machine = surface.window(1, MACHINE, TEXT_ROW)
	for window: Gen4Window in [description, _machine]:
		window.fill(0)
		window.colours(15, 14, 0)
	model = Gen4HeartGoldBagModel.on(surface, 2, data, gender, pocket)


func describe(text: String) -> void:
	description.fill(0)
	description.write(Gen4Font.of(data), text, DESCRIPTION_X, 0)


func describe_pocket(pocket: int) -> void: ## One of [enum Gen4Bag.Pocket].
	describe(texts[POCKETS + pocket])


func machine(item: int) -> void: ## `BagApp_PrintTMHMDetails`
	var font: Gen4Font = Gen4Font.of(data)
	var move: Dictionary = data.move(Gen4BagRules.machine_move(data, item))
	surface.layer(2).load_map(data.gen4_files(), ARCHIVE, FRONT_FOR_MACHINES)
	_machine.fill(0)
	for row: Array in LABELS:
		_machine.write(font, texts[row[0]], row[1], row[2])
	_machine.write(font, Gen4Text.filled(texts[PP], {0: Gen4SummaryText.padded(int(move["pp"]), 2)}), 48, 16)
	_machine.write(font, _value(int(move["power"]), 1), 232, 0)
	_machine.write(font, _value(int(move["accuracy"]), 0), 232, 16)
	_plate(Gen4TypeIcons.type(data, move["type"]), Gen4TypeIcons.row_of(data, move["type"]), 48)
	_plate(Gen4TypeIcons.class_of_move(data, move["class"]), Gen4TypeIcons.CLASS_ROWS[move["class"]], 144)


func _value(value: int, none: int) -> String:
	return texts[NOTHING] if value <= none else Gen4Text.filled(texts[VALUE], {0: str(value)})


func _plate(cells: Gen4Cells, row: int, x: int) -> void:
	_plates.append(surface.sprite(cells, 0, Vector2i(x, 112), 0))
	_plates[-1].row = PLATES_ROW + row


func close_machine() -> void:
	_machine.fill(0)
	surface.layer(2).load_map(data.gen4_files(), ARCHIVE, FRONT)
	for plate: Gen4Sprite in _plates:
		surface.remove_child(plate)
		plate.free()
	_plates.clear()
