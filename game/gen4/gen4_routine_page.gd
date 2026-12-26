class_name Gen4RoutinePage
extends Gen4Page

## A page told as one routine, [method _run], from its first step to [method Gen4Page.finish], which waits
## on [signal stepped].

signal stepped ## Another 30 Hz step has begun.

var _pad: Gen4Pad ## This step's.
var _begun: bool = false


func step(pad: Gen4Pad) -> void:
	_go_on(pad)
	bottom.step_sprites()


func _go_on(pad: Gen4Pad) -> void:
	_pad = pad
	if _begun:
		stepped.emit()
	else:
		_begun = true
		_run()


func _run() -> void:
	pass
