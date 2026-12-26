class_name Gen4HeartGoldPokegearCard
extends RefCounted

## What every card of the Pokégear is to [Gen4HeartGoldPokegearPage]: the pictures between its clock
## and its row of buttons, on backgrounds 1 to 3 of both screens, and what the pen and the pad do there.

const SPRITE_ROW: int = 4 ## The first four rows of the sprites' colours are the Pokégear's own.
const DECIDE: StringName = &"SEQ_SE_GS_GEARDECIDE"
const CURSOR: StringName = &"SEQ_SE_GS_GEARCURSOR"
const CANCEL: StringName = &"SEQ_SE_GS_GEARCANCEL"

var data: GameData
var files: Gen4Files
var state: Gen4State
var top: Gen4Surface
var bottom: Gen4Surface
var heard: Array[StringName] = []
var skin: int = 0
var new_skin: int = -1 ## One the player has just chosen.


func _init(page: Gen4Page, game_state: Gen4State, with_skin: int) -> void:
	data = page.data
	files = page.files
	top = page.top
	bottom = page.bottom
	state = game_state
	skin = with_skin


func colour(archive: StringName, lower: int, upper: int) -> void: ## The two screens' colours, below the Pokégear's own.
	bottom.colours.load(files, archive, lower, 0, Gen4HeartGoldPokegearPage.LOWER_ROW)
	top.colours.load(files, archive, upper, 0, Gen4HeartGoldPokegearPage.UPPER_ROW)


func touch(_pad: Gen4Pad) -> bool: ## Whether the pen did something here.
	return false


func press(_pad: Gen4Pad) -> bool: ## Whether the pad goes back to the row of buttons.
	return false


func busy() -> bool: ## Neither the row of buttons nor the pad's way back is heard.
	return false


func wake(_awake: bool) -> void: ## The pad comes to this card, or leaves it.
	pass


func slide(_step: int) -> void: ## Steps to go until the card is in its place.
	pass


func step(_pad: Gen4Pad) -> void:
	pass


func close() -> void:
	for number: int in range(1, Gen4Surface.LAYERS):
		top.drop(number)
		bottom.drop(number)
