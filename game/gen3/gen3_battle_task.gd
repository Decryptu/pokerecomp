class_name Gen3BattleTask
extends RefCounted # `struct Task`: [Gen3BattleStage] runs them by priority once a frame.

const NONE: int = 0xFF

var active: bool = false
var priority: int = 0xFF
var previous: int = NONE
var next: int = NONE
var run := Callable()
var follow_up := Callable() # `SetTaskFuncWithFollowupFunc`.
var data := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
var links: Dictionary = {} # What the cartridge packs in pointers.
