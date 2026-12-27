class_name NdsFieldPuzzle
extends RefCounted
## What moves on one map of a DS game and keeps a state of its own. These are the questions it is asked; a mechanism
## answers the ones it cares about.

const FREE: int = 0 ## Answers of [method stops].
const SHUT: int = 1
const UNSAID: int = -1 ## The ground decides.

var kept: Dictionary ## Saved with the game: numbers, texts, arrays and dictionaries of them.


func begin(_how: int) -> void: ## The init script's command, on a map entered anew: [member kept] is empty, the ground not laid yet.
	pass


func enter() -> void: ## The map and its people are there, just entered or read from a save: time for props and plates.
	pass


func leave() -> void: ## Another map is next.
	pass


func step() -> void: ## Every frame, once people have moved.
	pass


func stops(_x: int, _z: int, _height: int) -> int: ## The player, from walking onto a square from that height.
	return UNSAID


func jumps(_x: int, _z: int, _way: int) -> bool: ## The player leaps over that square.
	return false


func refuses(_to: Vector3i, _way: int) -> bool: ## A leap over that square, which the land allows.
	return false


func bumps(_x: int, _z: int) -> bool: ## They walk against that square, and the puzzle makes the sound itself.
	return false


func on_idle() -> bool: ## The player may act: whether something begins before they do.
	return false


func on_step() -> bool: ## They came to another square: whether something begins.
	return false


func on_way(_way: int) -> bool: ## They are about to go that way, or turn to it: whether something begins instead.
	return false


func on_push(_way: int) -> bool: ## They hold a way that is before them: whether something begins.
	return false


func way_through(_door: Vector2i, way: int) -> int: ## How the player stands behind a door they walk into.
	return way


func fought(_trainer: Gen4Object) -> bool: ## A trainer came up to the player, or was beaten: whether the puzzle says how they move from now on.
	return false


func talks(_who: Gen4Object) -> bool: ## A before somebody of the puzzle's own.
	return false


func told(_what: StringName, _value: int) -> void: ## What a script's command changes at once.
	pass


func come_back() -> void: ## From a battle or a full screen, after the map's own script.
	pass
