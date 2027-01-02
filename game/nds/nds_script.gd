class_name NdsScript
extends RefCounted
## How the bytes of a `scr_seq` member are read: its entry points, the commands by their number and the operands of each. The letters of a layout
## are `b` byte, `h` halfword, `w` word, `v` halfword read through a variable, `d` number of the variable that receives a result, `o` word counted
## from the end of the operand, and `*` for more operands that depend on the first one.

const ENTRIES_END: int = 0xFD13
const MOVEMENT_END: int = 0xFE
const WIDTHS: Dictionary = {"b": 1, "h": 2, "v": 2, "d": 2, "w": 4, "o": 4}

var names := PackedStringArray()
var layouts := PackedStringArray()


func _init(rows: PackedStringArray) -> void:
	for row: String in rows:
		names.append(row.get_slice(":", 0))
		layouts.append(row.get_slice(":", 1) if row.contains(":") else "")


## The operand kinds of a command once its first operand is known.
func kinds(opcode: int, first: int) -> String:
	var layout: String = layouts[opcode]
	return layout.trim_suffix("*") + extra_operands(names[opcode], first) if layout.ends_with("*") else layout


func extra_operands(_command: String, _action: int) -> String:
	return ""


## Reads the operands of [param opcode] that start at [param at] into [param values], as they are written,
## `o` operands made absolute. Returns the address after them, or -1 past the end of the member.
func operands(bytes: PackedByteArray, at: int, opcode: int, values: PackedInt32Array) -> int:
	values.clear()
	var layout: String = layouts[opcode]
	if layout.is_empty():
		return at
	if layout.ends_with("*"):
		var first_width: int = 2 if layout[0] == "h" else 1
		if at + first_width > bytes.size():
			return -1
		layout = kinds(opcode, bytes.decode_u16(at) if first_width == 2 else bytes[at])
	for kind: String in layout:
		var width: int = WIDTHS[kind]
		if at + width > bytes.size():
			return -1
		match width:
			1:
				values.append(bytes[at])
			2:
				values.append(bytes.decode_u16(at))
			4:
				values.append(bytes.decode_s32(at) + (at + 4 if kind == "o" else 0))
		at += width
	return at


## Where each script of a member starts. A few members leave the end mark out and start the first script there.
static func entries(bytes: PackedByteArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	var at: int = 0
	var limit: int = bytes.size()
	while at + 4 <= limit and bytes.decode_u16(at) != ENTRIES_END:
		out.append(at + 4 + bytes.decode_s32(at))
		at += 4
		limit = mini(limit, out[-1])
	return out
