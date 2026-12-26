class_name Gen4StarterPage
extends Gen4Page

## Where the first Pokémon is chosen: Rowan's briefcase or Elm's machine, made by [method for_game]. Opens dark, leaves
## dark, and answers `{"species": int}`; there is no other way out. What the two scenes share is here.

const BANKS: Dictionary = {&"diamond": 320, &"platinum": 360, &"heartgold": 190}
const CHOICES: int = 3
const COLOURS := Vector3i(1, 2, 15) ## Of the texts: ink, shadow and paper.
const FADED: int = 7 ## Steps from the one that starts a fade of six before the scenes go on.
const SELECT: String = "SEQ_SE_DP_SELECT"

var state: Gen4State
var view: Gen4StarterView
var texts: PackedStringArray
var at: int = 0 ## Of the three Poké Balls.
var stage: int = 0
var _rest: int = 0 ## Steps before the stage does anything.
var _printer: Gen4Printer


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	texts = data.gen4_text(BANKS[Gen4Layout.family(data.id)])


static func for_game(game_data: GameData, game_state: Gen4State) -> Gen4Page:
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4StarterMachine.new(game_data, game_state)
	return Gen4StarterBriefcase.new(game_data, game_state)


func _box(screen: Gen4Surface, layer: int, area: Rect2i, colours: int) -> Gen4Window: ## A message box, with the member of the scene's archive that has its text's colours.
	var out: Gen4Window = screen.window(layer, area)
	out.palette.load(files, Gen4StarterView.ARCHIVE, colours)
	out.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	out.fill(COLOURS.z)
	return out


func _go(to: int, rest: int = 0) -> void:
	stage = to
	_rest = rest


func _say(window: Gen4Window, entry: int) -> void: ## Letter by letter, in [member _printer].
	_printer = _printing_in(window, entry, COLOURS)
	_printer.by_touch = false


func _write(window: Gen4Window, entry: int, colours: Vector3i = COLOURS) -> void: ## At once.
	_printing_in(window, entry, colours).finish()


func _printing_in(window: Gen4Window, entry: int, colours: Vector3i) -> Gen4Printer:
	window.colours(colours.x, colours.y, colours.z)
	window.fill(colours.z)
	return Gen4Printer.new(window, Gen4Font.of(data, Gen4Font.MESSAGE), texts[entry])


func _print(pad: Gen4Pad) -> void:
	if _printing():
		_printer.step(pad)
		if _printer.pressed:
			sound(SELECT)


func _printing() -> bool:
	return _printer != null and not _printer.done


## What is in the Poké Ball of one of the cartridge's three; the page still answers with that one, which the story reads.
func _inside(species: int) -> int:
	return int(Gen4WorldCatalog.starter(data, species).get("species", species))


func _cry(species: int) -> void:
	sounds.append({"kind": "cry", "species": species})
