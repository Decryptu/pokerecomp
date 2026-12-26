class_name Gen4ScriptMovement
extends RefCounted
## A list of actions a script gives somebody (`MapObject_DoAnimation`).

var who: Gen4Object
var ended: bool = false
var _list := PackedInt32Array() ## An action and how often, in turn.
var _at: int = 0
var _done: int = 0
var _ordered: bool = false


func _init(object: Gen4Object, bytes: PackedByteArray, from: int) -> void:
	who = object
	while from + 4 <= bytes.size() and bytes.decode_u16(from) != Gen4Script.MOVEMENT_END:
		_list.append(bytes.decode_u16(from))
		_list.append(bytes.decode_u16(from + 2))
		from += 4


static func of(object: Gen4Object, actions: PackedInt32Array) -> Gen4ScriptMovement: ## The same from a list of the field's own.
	var out := Gen4ScriptMovement.new(object, PackedByteArray(), 0)
	out._list = actions
	return out


func step() -> void:
	while not ended:
		if _ordered:
			if not who.finished():
				return
			_ordered = false
			_done += 1
			if _done >= _list[_at + 1]:
				_at += 2
				_done = 0
		if _at >= _list.size():
			ended = true
		elif who.ready():
			who.order(_list[_at])
			_ordered = true
			return
		else:
			return
